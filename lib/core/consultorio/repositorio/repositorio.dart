// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import '../almacen/almacen.dart';
import '../seguridad/boveda.dart';
import '../sincronizacion/version.dart';

/// Escribir ([datos]) o borrar (`datos == null`) un registro.
class Escritura {
  const Escritura(this.coleccion, this.id, this.datos);

  final String coleccion;
  final String id;
  final Map<String, Object?>? datos;
}

/// Registros (JSON) y binarios del consultorio, cifrados con la llave de la
/// [Boveda]. Las escrituras van en cola, una tras otra, y cada llamada es
/// atómica: o se guardan todos sus registros o ninguno.
class RepositorioConsultorio {
  RepositorioConsultorio(this.boveda);

  final Boveda boveda;

  AlmacenConsultorio get _almacen => boveda.almacen;

  /// Id de este equipo. Con él, cada escritura deja su versión (y cada
  /// borrado, una marca sin datos) para poder unir los cambios de varios
  /// equipos. `null`: sin versiones.
  String? equipo;

  /// Reloj de las versiones, en milisegundos.
  int Function() instante = () => DateTime.now().millisecondsSinceEpoch;

  /// Marcas de lo borrado: `borrados/<colección>/<id>`.
  static const coleccionBorrados = 'borrados';

  /// Versión de cada binario: `versiones/<tipo>/<id>`.
  static const coleccionVersiones = 'versiones';

  /// Lo que es de este equipo y no viaja: el borrador y la receta que se
  /// están escribiendo ahora.
  static const coleccionesLocales = {'enCurso'};

  /// Cambia con cada escritura propia: hay algo que sincronizar.
  int get escriturasPropias => _escrituras;
  int _escrituras = 0;

  /// Versiones conocidas por clave lógica (`r:` registros, `b:` binarios);
  /// `null` hasta que se piden. Se olvida al bloquear.
  Map<String, VersionRegistro>? _versiones;

  void olvidarVersiones() => _versiones = null;

  Future<void> _cola = Future.value();

  static String claveRegistro(String coleccion, String id) {
    if (coleccion.contains('/') || coleccion.isEmpty || id.isEmpty) {
      throw ArgumentError('Colección o id no válidos: $coleccion/$id');
    }
    return '$coleccion/$id';
  }

  static String aadRegistro(String clave) => 'hcc1|$clave';

  static String aadBinario(String clave) => 'hcc1|bin|$clave';

  Future<T> _enCola<T>(Future<T> Function() operacion) {
    final resultado = _cola.then((_) => operacion());
    _cola = resultado.then((_) {}, onError: (_) {});
    return resultado;
  }

  Future<Uint8List> _cifrarRegistro(String clave, Map<String, Object?> datos) =>
      boveda.cifrado.cifrar(
        Uint8List.fromList(utf8.encode(jsonEncode(datos))),
        aadRegistro(clave),
      );

  Future<Map<String, Object?>> _descifrarRegistro(
    String clave,
    Uint8List sobre,
  ) async => sinVersion(await abrirSobre(clave, sobre));

  /// El registro con su versión.
  Future<Map<String, Object?>> abrirSobre(String clave, Uint8List sobre) async {
    final claro = await boveda.cifrado.descifrar(sobre, aadRegistro(clave));
    return (jsonDecode(utf8.decode(claro)) as Map).cast<String, Object?>();
  }

  /// Descifra un registro ya leído del almacén (p. ej. de un paquete).
  Future<Map<String, Object?>> descifrarSobre(String clave, Uint8List sobre) =>
      _descifrarRegistro(clave, sobre);

  Future<Map<String, Object?>?> leer(String coleccion, String id) async {
    final clave = claveRegistro(coleccion, id);
    final sobre = await _almacen.leer(Deposito.registros, clave);
    return sobre == null ? null : _descifrarRegistro(clave, sobre);
  }

  /// Todos los registros de [coleccion], por id.
  Future<Map<String, Map<String, Object?>>> leerColeccion(
    String coleccion,
  ) async {
    final prefijo = '$coleccion/';
    final todos = await _almacen.leerTodo(Deposito.registros, prefijo: prefijo);
    return {
      for (final e in todos.entries)
        e.key.substring(prefijo.length): await _descifrarRegistro(
          e.key,
          e.value,
        ),
    };
  }

  /// Como [leerColeccion], pero un registro que no se puede descifrar (dañado
  /// o alterado) no detiene la lectura: su id va en `ilegibles`.
  Future<
    ({Map<String, Map<String, Object?>> registros, List<String> ilegibles})
  >
  leerColeccionTolerante(String coleccion) async {
    final prefijo = '$coleccion/';
    final todos = await _almacen.leerTodo(Deposito.registros, prefijo: prefijo);
    final registros = <String, Map<String, Object?>>{};
    final ilegibles = <String>[];
    for (final e in todos.entries) {
      final id = e.key.substring(prefijo.length);
      try {
        registros[id] = await _descifrarRegistro(e.key, e.value);
      } on Object {
        ilegibles.add(id);
      }
    }
    return (registros: registros, ilegibles: ilegibles);
  }

  Future<void> guardar(
    String coleccion,
    String id,
    Map<String, Object?> datos,
  ) => guardarVarios([Escritura(coleccion, id, datos)]);

  /// Corre [f] sin que ninguna escritura se cruce.
  Future<T> enExclusiva<T>(Future<T> Function() f) => _enCola(f);

  Future<Uint8List> cifrarConVersion(
    String clave,
    Map<String, Object?> datos,
    VersionRegistro v,
  ) => _cifrarRegistro(clave, {...datos, ...v.aMapa()});

  Future<VersionRegistro?> _versionEn(String clave) async {
    final sobre = await _almacen.leer(Deposito.registros, clave);
    return sobre == null
        ? null
        : VersionRegistro.de(await abrirSobre(clave, sobre));
  }

  static String _marca(String clave) => '$coleccionBorrados/$clave';
  static String _versionBinario(String clave) => '$coleccionVersiones/$clave';

  Future<void> guardarVarios(List<Escritura> escrituras) => _enCola(() async {
    final cambios = <Cambio>[];
    final nuevas = <String, VersionRegistro>{};
    final quien = equipo;
    for (final e in escrituras) {
      final clave = claveRegistro(e.coleccion, e.id);
      final datos = e.datos;
      if (quien == null || coleccionesLocales.contains(e.coleccion)) {
        cambios.add(
          datos == null
              ? Cambio.borrar(Deposito.registros, clave)
              : Cambio(
                  Deposito.registros,
                  clave,
                  await _cifrarRegistro(clave, datos),
                ),
        );
        continue;
      }
      final k = 'r:$clave';
      final actual = nuevas[k] ?? await _versionEn(clave);
      final borrado = actual == null ? await _versionEn(_marca(clave)) : null;
      if (datos == null && actual == null) continue;
      final v = (actual ?? borrado ?? VersionRegistro.cero).siguiente(
        quien,
        instante(),
      );
      nuevas[k] = v;
      if (datos == null) {
        cambios
          ..add(Cambio.borrar(Deposito.registros, clave))
          ..add(
            Cambio(
              Deposito.registros,
              _marca(clave),
              await cifrarConVersion(_marca(clave), const {}, v),
            ),
          );
      } else {
        cambios.add(
          Cambio(
            Deposito.registros,
            clave,
            await cifrarConVersion(clave, datos, v),
          ),
        );
        if (borrado != null) {
          cambios.add(Cambio.borrar(Deposito.registros, _marca(clave)));
        }
      }
    }
    await _almacen.aplicar(cambios);
    _anotar(nuevas);
  });

  void _anotar(Map<String, VersionRegistro> nuevas) {
    _versiones?.addAll(nuevas);
    if (nuevas.isNotEmpty) _escrituras++;
  }

  Future<void> guardarBinario(String tipo, String id, Uint8List bytes) =>
      _enCola(() async {
        final clave = claveRegistro(tipo, id);
        final version = await _nuevaVersionBinario(clave, borrado: false);
        await _almacen.aplicar([
          Cambio(
            Deposito.binarios,
            clave,
            await boveda.cifrado.cifrar(bytes, aadBinario(clave)),
          ),
          ?version?.cambio,
        ]);
        if (version != null) _anotar({'b:$clave': version.version});
      });

  Future<({Cambio cambio, VersionRegistro version})?> _nuevaVersionBinario(
    String clave, {
    required bool borrado,
  }) async {
    final quien = equipo;
    if (quien == null) return null;
    final cv = _versionBinario(clave);
    final v = (await _versionEn(cv) ?? VersionRegistro.cero).siguiente(
      quien,
      instante(),
    );
    return (
      cambio: Cambio(
        Deposito.registros,
        cv,
        await cifrarConVersion(cv, {if (borrado) 'borrado': true}, v),
      ),
      version: v,
    );
  }

  /// Borra binarios (`(tipo, id)`) en una sola transacción.
  Future<void> borrarBinarios(List<(String, String)> binarios) =>
      _enCola(() async {
        final cambios = <Cambio>[];
        final nuevas = <String, VersionRegistro>{};
        for (final (tipo, id) in binarios) {
          final clave = claveRegistro(tipo, id);
          if (await _almacen.leer(Deposito.binarios, clave) == null) continue;
          cambios.add(Cambio.borrar(Deposito.binarios, clave));
          final v = await _nuevaVersionBinario(clave, borrado: true);
          if (v == null) continue;
          cambios.add(v.cambio);
          nuevas['b:$clave'] = v.version;
        }
        await _almacen.aplicar(cambios);
        _anotar(nuevas);
      });

  /// La versión de todo lo guardado, por clave lógica. Lo que se guardó
  /// antes de que existieran las versiones sale en [VersionRegistro.cero].
  /// Hay que llamarlo dentro de [enExclusiva].
  Future<Map<String, VersionRegistro>> versiones() async {
    final ya = _versiones;
    if (ya != null) return ya;
    final r = <String, VersionRegistro>{
      for (final c in await _almacen.leerClaves(Deposito.binarios))
        'b:$c': VersionRegistro.cero,
    };
    final todos = await _almacen.leerTodo(Deposito.registros);
    for (final e in todos.entries) {
      if (coleccionesLocales.contains(e.key.split('/').first)) continue;
      final VersionRegistro v;
      try {
        v = VersionRegistro.de(await abrirSobre(e.key, e.value));
      } on Object {
        continue; // Dañado: no se comparte.
      }
      r[claveLogica(e.key)] = v;
    }
    return _versiones = r;
  }

  /// `borrados/x/1` y `x/1` son lo mismo (`r:x/1`); `versiones/foto/1` es la
  /// versión del binario `b:foto/1`.
  static String claveLogica(String claveDeRegistro) {
    const b = '$coleccionBorrados/';
    const v = '$coleccionVersiones/';
    if (claveDeRegistro.startsWith(b)) {
      return 'r:${claveDeRegistro.substring(b.length)}';
    }
    if (claveDeRegistro.startsWith(v)) {
      return 'b:${claveDeRegistro.substring(v.length)}';
    }
    return 'r:$claveDeRegistro';
  }

  Future<Uint8List?> leerBinario(String tipo, String id) async {
    final clave = claveRegistro(tipo, id);
    final sobre = await _almacen.leer(Deposito.binarios, clave);
    return sobre == null
        ? null
        : boveda.cifrado.descifrar(sobre, aadBinario(clave));
  }

  /// Espera a que terminen las escrituras pendientes.
  Future<void> esperarEscrituras() => _cola;
}

/// Colección con su caché en memoria. Los índices se calculan sobre la
/// caché: con unos miles de registros, buscar en memoria es inmediato.
class Coleccion<T> {
  Coleccion(
    this._repositorio,
    this.nombre, {
    required this.idDe,
    required this.aMapa,
    required this.desdeMapa,
  });

  final RepositorioConsultorio _repositorio;
  final String nombre;
  final String Function(T) idDe;
  final Map<String, Object?> Function(T) aMapa;
  final T Function(Map<String, Object?>) desdeMapa;

  final _items = <String, T>{};
  bool _cargada = false;

  bool get cargada => _cargada;

  Iterable<T> get todos => _items.values;

  T? porId(String id) => _items[id];

  Future<void> cargar() async {
    final datos = await _repositorio.leerColeccion(nombre);
    _items
      ..clear()
      ..addAll({for (final e in datos.entries) e.key: desdeMapa(e.value)});
    _cargada = true;
  }

  Future<void> guardar(T item) async {
    await _repositorio.guardar(nombre, idDe(item), aMapa(item));
    _items[idDe(item)] = item;
  }

  /// Descarta la caché (al bloquear).
  void olvidar() {
    _items.clear();
    _cargada = false;
  }
}
