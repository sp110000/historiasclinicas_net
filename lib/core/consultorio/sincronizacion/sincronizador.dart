// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
/// Pone al día este equipo con los demás a través de un [EspacioCompartido].
///
/// Cada equipo escribe solo archivos propios (`<equipo>-<n>.hcsinc`), así que
/// dos equipos nunca escriben el mismo. `consultorio.json` lleva el llavero
/// (la llave envuelta con la frase, como en un respaldo) para que un equipo
/// nuevo pueda abrirlo con la misma frase.
library;

import 'dart:convert';
import 'dart:typed_data';

import '../almacen/almacen.dart';
import '../repositorio/migraciones.dart';
import '../repositorio/repositorio.dart';
import '../seguridad/boveda.dart';
import '../seguridad/llavero.dart';
import 'combinador.dart';
import 'espacio.dart';
import 'segmento.dart';
import 'version.dart';

const nombreConsultorio = 'consultorio.json';
const extensionSegmento = '.hcsinc';
const _aadSello = 'hcc1|sincronizacion|consultorio';
const _aadIndice = 'hcc1|sincronizacion|indice';

/// La carpeta o el Drive ya es de otro consultorio (otra llave).
class EspacioDeOtroConsultorio implements Exception {
  const EspacioDeOtroConsultorio();

  @override
  String toString() =>
      'Ahí ya hay otro consultorio, con otra llave. Elige una carpeta vacía '
      'o la cuenta que usas en tus otros equipos.';
}

/// `consultorio.json` abierto por un equipo nuevo, antes de tener la llave.
class ConsultorioCompartido {
  const ConsultorioCompartido(this.llavero, this.esquema);

  final Llavero llavero;
  final int esquema;

  static const formato = 'historiasclinicas.net/sincronizacion';

  static Future<Uint8List> crear(Boveda boveda, int esquema) async =>
      Uint8List.fromList(
        utf8.encode(
          jsonEncode({
            'formato': formato,
            'version': 1,
            'esquema': esquema,
            'llavero': (await boveda.leerLlavero())!.aMapa(),
            'sello': base64Encode(
              await boveda.cifrado.cifrar(
                Uint8List.fromList(utf8.encode('historiasclinicas.net')),
                _aadSello,
              ),
            ),
          }),
        ),
      );

  static Map<String, Object?> _leer(Uint8List bytes) {
    final Map<String, Object?> m;
    try {
      m = (jsonDecode(utf8.decode(bytes)) as Map).cast();
    } on Object {
      throw const FormatException('No es un consultorio compartido.');
    }
    if (m['formato'] != formato) {
      throw const FormatException('No es un consultorio compartido.');
    }
    if ((m['version'] as int? ?? 0) > 1) throw const AppDesactualizada();
    return m;
  }

  static ConsultorioCompartido desde(Uint8List bytes) {
    final m = _leer(bytes);
    final esquema = m['esquema']! as int;
    if (esquema > versionEsquemaActual) throw const AppDesactualizada();
    return ConsultorioCompartido(
      Llavero.desdeMapa((m['llavero']! as Map).cast()),
      esquema,
    );
  }

  /// Comprueba que es de esta misma llave; devuelve su llavero.
  static Future<Llavero> comprobar(Uint8List bytes, Boveda boveda) async {
    final m = _leer(bytes);
    try {
      await boveda.cifrado.descifrar(
        base64Decode(m['sello']! as String),
        _aadSello,
      );
    } on Object {
      throw const EspacioDeOtroConsultorio();
    }
    return Llavero.desdeMapa((m['llavero']! as Map).cast());
  }
}

class ResultadoSincronizacion {
  const ResultadoSincronizacion({
    this.recibidos = 0,
    this.enviados = 0,
    this.porRevisar = 0,
    this.incompletos = 0,
    this.faltanPorUnir = false,
  });

  final int recibidos;
  final int enviados;
  final int porRevisar;

  /// Archivos que todavía no llegan completos (la nube los está bajando).
  final int incompletos;

  /// Hay cambios de otros equipos esperando un momento seguro para unirse.
  final bool faltanPorUnir;
}

/// Lo que este equipo sabe de un espacio (cifrado en `meta`).
class _Indice {
  final leidos = <String>{};
  final propios = <String, List<String>>{};
  final vistos = <String, List<VersionRegistro>>{};
  var ultimo = 0;

  void ver(String clave, VersionRegistro v) {
    final l = vistos[clave] ?? const <VersionRegistro>[];
    if (l.any((x) => v.frenteA(x) == OrdenVersion.anterior)) return;
    vistos[clave] = [
      for (final x in l)
        if (x.frenteA(v) == OrdenVersion.simultanea) x,
      v,
    ];
  }

  Map<String, Object?> aMapa() => {
    'leidos': leidos.toList(),
    'propios': propios,
    'ultimo': ultimo,
    'vistos': {
      for (final e in vistos.entries)
        e.key: [for (final v in e.value) v.aMapa()],
    },
  };

  static _Indice desde(Map<String, Object?> m) {
    final i = _Indice()..ultimo = m['ultimo'] as int? ?? 0;
    i.leidos.addAll(((m['leidos'] as List?) ?? const []).cast());
    ((m['propios'] as Map?) ?? const {}).forEach(
      (k, v) => i.propios['$k'] = (v as List).cast<String>().toList(),
    );
    ((m['vistos'] as Map?) ?? const {}).forEach(
      (k, v) => i.vistos['$k'] = [
        for (final x in v as List) VersionRegistro.de((x as Map).cast()),
      ],
    );
    return i;
  }
}

/// Cuántos archivos propios de registros se dejan juntar antes de
/// reescribirlos en uno solo con lo vigente.
const _maximoPropios = 40;

class Sincronizador {
  Sincronizador(this.repo, {this.maximoPropios = _maximoPropios});

  final RepositorioConsultorio repo;
  final int maximoPropios;

  Boveda get _boveda => repo.boveda;
  AlmacenConsultorio get _almacen => _boveda.almacen;

  static String _claveIndice(String espacio) => 'sinc/$espacio';

  Future<_Indice> _leerIndice(String espacio) async {
    final b = await _almacen.leer(Deposito.meta, _claveIndice(espacio));
    if (b == null) return _Indice();
    try {
      final claro = await _boveda.cifrado.descifrar(b, _aadIndice);
      return _Indice.desde((jsonDecode(utf8.decode(claro)) as Map).cast());
    } on Object {
      return _Indice(); // Se vuelve a leer todo: unir dos veces no cambia nada.
    }
  }

  Future<void> _guardarIndice(String espacio, _Indice i) async =>
      _almacen.aplicar([
        Cambio(
          Deposito.meta,
          _claveIndice(espacio),
          await _boveda.cifrado.cifrar(
            Uint8List.fromList(utf8.encode(jsonEncode(i.aMapa()))),
            _aadIndice,
          ),
        ),
      ]);

  /// Lee lo de los otros equipos, lo une y publica lo de este.
  ///
  /// Con [unir] en `false` solo publica (hay algo abierto en pantalla que se
  /// guardaría encima). [antesDeUnir] se pregunta con todo ya descargado: si
  /// dice que no, se une en otra ocasión. [alUnir] corre con lo unido ya en el almacén y antes
  /// de publicar.
  Future<ResultadoSincronizacion> sincronizar(
    EspacioCompartido espacio, {
    bool unir = true,
    bool Function()? antesDeUnir,
    Future<void> Function(ResultadoCombinar r)? alUnir,
  }) async {
    final esquema = await leerVersionEsquema(_almacen);
    var nombres = (await espacio.listar()).toSet();
    Llavero? publicado;
    if (nombres.contains(nombreConsultorio)) {
      final b = await espacio.leer(nombreConsultorio);
      if (b != null) {
        publicado = await ConsultorioCompartido.comprobar(b, _boveda);
      }
    }
    var i = await _leerIndice(espacio.id);
    // Vaciaron la carpeta (o es otra con el mismo nombre): se empieza de cero.
    if (i.propios.keys.any((n) => !nombres.contains(n))) {
      i = _Indice()..ultimo = i.ultimo;
    }
    i.leidos.removeWhere((n) => !nombres.contains(n));
    final segmentos = nombres.where((n) => n.endsWith(extensionSegmento));
    final nuevos = [
      for (final n in segmentos)
        if (!i.leidos.contains(n) && !i.propios.containsKey(n)) n,
    ]..sort();

    var recibidos = 0;
    var porRevisar = 0;
    var incompletos = 0;
    var unido = false;
    if (unir) {
      final elementos = <ElementoSincronizado>[];
      final leidos = <String>[];
      for (final n in nuevos) {
        final b = await espacio.leer(n);
        if (b == null) continue;
        try {
          elementos.addAll(
            await Segmento.abrir(_boveda.cifrado, b, esquema: esquema),
          );
          leidos.add(n);
        } on AppDesactualizada {
          rethrow;
        } on Object {
          incompletos++;
        }
      }
      if (elementos.isEmpty || (antesDeUnir?.call() ?? true)) {
        unido = true;
        final r = elementos.isEmpty
            ? const ResultadoCombinar()
            : await repo.combinar(elementos);
        for (final e in elementos) {
          i.ver(e.clave, e.version);
        }
        i.leidos.addAll(leidos);
        recibidos = contar(r.claves);
        porRevisar = r.porRevisar;
        if (elementos.isNotEmpty) await _guardarIndice(espacio.id, i);
        await alUnir?.call(r);
      }
    }

    final faltan = await repo.clavesQueFaltan(i.vistos);
    await _publicar(espacio, i, faltan, esquema);
    // Falta, o cambió la frase (ya unida con la de los demás): un equipo
    // nuevo tiene que poder entrar con la vigente.
    final mio = (await _boveda.leerLlavero())!.aMapa();
    if (publicado == null ||
        (unido && jsonEncode(publicado.aMapa()) != jsonEncode(mio))) {
      await publicarLlavero(espacio);
    }
    await _compactar(espacio, i, esquema);
    await _guardarIndice(espacio.id, i);
    return ResultadoSincronizacion(
      recibidos: recibidos,
      enviados: contar(faltan),
      porRevisar: porRevisar,
      incompletos: incompletos,
      faltanPorUnir: !unido && nuevos.isNotEmpty,
    );
  }

  /// Vuelve a escribir `consultorio.json` (cambió la frase).
  Future<void> publicarLlavero(EspacioCompartido espacio) async =>
      espacio.escribir(
        nombreConsultorio,
        await ConsultorioCompartido.crear(
          _boveda,
          await leerVersionEsquema(_almacen),
        ),
      );

  static int contar(Iterable<String> claves) => claves
      .where(
        (c) =>
            c.startsWith('r:') &&
            !c.startsWith('r:bitacora/') &&
            !c.startsWith('r:equipos/'),
      )
      .length;

  /// Registros y binarios van en archivos aparte: los registros se compactan
  /// y los binarios (fotos, PDF), que casi no cambian, no se reescriben.
  Future<void> _publicar(
    EspacioCompartido espacio,
    _Indice i,
    List<String> claves,
    int esquema,
  ) async {
    for (final prefijo in ['b:', 'r:']) {
      await for (final lote in lotes(
        claves.where((c) => c.startsWith(prefijo)),
      )) {
        final nombre =
            '${repo.equipo}-${(++i.ultimo).toString().padLeft(8, '0')}'
            '${prefijo[0]}$extensionSegmento';
        await espacio.escribir(
          nombre,
          await Segmento.cerrar(_boveda.cifrado, lote, esquema: esquema),
        );
        i.propios[nombre] = [for (final e in lote) e.clave];
        for (final e in lote) {
          i.ver(e.clave, e.version);
        }
        await _guardarIndice(espacio.id, i);
      }
    }
  }

  /// Los elementos de [claves] en lotes del tamaño de un segmento.
  Stream<List<ElementoSincronizado>> lotes(Iterable<String> claves) async* {
    var lote = <ElementoSincronizado>[];
    var tamano = 0;
    for (final c in claves) {
      final e = await repo.elemento(c);
      if (e == null) continue;
      if (lote.isNotEmpty && tamano + e.tamano > Segmento.tamanoIdeal) {
        yield lote;
        lote = [];
        tamano = 0;
      }
      lote.add(e);
      tamano += e.tamano;
    }
    if (lote.isNotEmpty) yield lote;
  }

  Future<void> _compactar(
    EspacioCompartido espacio,
    _Indice i,
    int esquema,
  ) async {
    final viejos = [
      for (final n in i.propios.keys)
        if (n.endsWith('r$extensionSegmento')) n,
    ];
    if (viejos.length <= maximoPropios) return;
    final claves = {for (final n in viejos) ...i.propios[n]!};
    // Primero lo nuevo, completo; solo después se quita lo viejo.
    await _publicar(espacio, i, claves.toList(), esquema);
    for (final n in viejos) {
      await espacio.borrar(n);
      i.propios.remove(n);
      await _guardarIndice(espacio.id, i);
    }
  }
}
