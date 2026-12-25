// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
/// Aplica en este equipo lo que hicieron los otros, sin perder nada.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../almacen/almacen.dart';
import '../modelos/registro_historia.dart';
import '../repositorio/repositorio.dart';
import 'reglas_union.dart';
import 'segmento.dart';
import 'version.dart';

/// Un dato que dos equipos cambiaron distinto: queda uno y el otro se guarda
/// aquí hasta que el médico lo revise.
class CambioPorRevisar {
  const CambioPorRevisar({
    required this.id,
    required this.clave,
    required this.otra,
    required this.fecha,
    this.resuelto = false,
  });

  static const coleccion = 'porRevisar';

  final String id;

  /// `colección/id` del registro.
  final String clave;
  final Map<String, Object?> otra;
  final DateTime fecha;
  final bool resuelto;

  String get coleccionDato => clave.substring(0, clave.indexOf('/'));
  String get idDato => clave.substring(clave.indexOf('/') + 1);

  Map<String, Object?> aMapa() => {
    'clave': clave,
    'otra': otra,
    'fecha': fecha.toUtc().toIso8601String(),
    if (resuelto) 'resuelto': true,
  };

  static CambioPorRevisar desdeMapa(String id, Map<String, Object?> m) =>
      CambioPorRevisar(
        id: id,
        clave: m['clave']! as String,
        otra: (m['otra']! as Map).cast(),
        fecha: DateTime.parse(m['fecha']! as String).toLocal(),
        resuelto: m['resuelto'] == true,
      );
}

class ResultadoCombinar {
  const ResultadoCombinar({this.claves = const {}, this.porRevisar = 0});

  /// Claves lógicas que cambiaron aquí.
  final Set<String> claves;
  final int porRevisar;
}

String _huella(List<int> b) => sha256.convert(b).toString().substring(0, 32);

extension CombinarCambios on RepositorioConsultorio {
  /// Lo que hay que mandarle a quien tiene [vistas] (por clave lógica, las
  /// versiones que ya conoce).
  Future<List<String>> clavesQueFaltan(
    Map<String, List<VersionRegistro>> vistas,
  ) => enExclusiva(() async {
    final mias = await versiones();
    return [
      for (final e in mias.entries)
        if (!(vistas[e.key] ?? const []).any((v) {
          final o = e.value.frenteA(v);
          return o == OrdenVersion.anterior ||
              (o == OrdenVersion.igual && e.value.instante <= v.instante);
        }))
          e.key,
    ];
  });

  /// Los sobres de [clave], listos para viajar; `null` si ya no está.
  Future<ElementoSincronizado?> elemento(String clave) => enExclusiva(() async {
    final version = (await versiones())[clave];
    if (version == null) return null;
    final almacen = boveda.almacen;
    final c = clave.substring(2);
    final partes = <Cambio>[];
    Future<void> poner(Deposito d, String k) async {
      final b = await almacen.leer(d, k);
      if (b != null) partes.add(Cambio(d, k, b));
    }

    if (clave.startsWith('r:')) {
      await poner(Deposito.registros, c);
      if (partes.isEmpty) {
        await poner(
          Deposito.registros,
          '${RepositorioConsultorio.coleccionBorrados}/$c',
        );
      }
    } else {
      await poner(
        Deposito.registros,
        '${RepositorioConsultorio.coleccionVersiones}/$c',
      );
      await poner(Deposito.binarios, c);
    }
    return partes.isEmpty ? null : ElementoSincronizado(clave, version, partes);
  });

  /// La primera vez que este equipo comparte: le pone versión a lo que se
  /// guardó antes de que existieran, para que nada parezca más viejo de lo
  /// que es. Devuelve cuántos.
  Future<int> versionarLoAnterior() => enExclusiva(() async {
    final quien = equipo!;
    final todas = await versiones();
    final almacen = boveda.almacen;
    var n = 0;
    final cambios = <Cambio>[];
    final nuevas = <String, VersionRegistro>{};
    for (final e in todas.entries.where((e) => e.value.vector.isEmpty)) {
      final c = e.key.substring(2);
      if (e.key.startsWith('r:')) {
        final sobre = await almacen.leer(Deposito.registros, c);
        if (sobre == null) continue;
        final m = await abrirSobre(c, sobre);
        final fecha = DateTime.tryParse(
          '${m['actualizado'] ?? m['creado'] ?? m['fecha']}',
        );
        final v = VersionRegistro({
          quien: 1,
        }, fecha?.millisecondsSinceEpoch ?? 1);
        cambios.add(
          Cambio(Deposito.registros, c, await cifrarConVersion(c, m, v)),
        );
        nuevas[e.key] = v;
      } else {
        final cv = '${RepositorioConsultorio.coleccionVersiones}/$c';
        final v = VersionRegistro({quien: 1}, 1);
        cambios.add(
          Cambio(Deposito.registros, cv, await cifrarConVersion(cv, {}, v)),
        );
        nuevas[e.key] = v;
      }
      n++;
    }
    await almacen.aplicar(cambios);
    todas.addAll(nuevas);
    return n;
  });

  /// Une [recibidos] con lo de aquí en una sola transacción.
  Future<ResultadoCombinar> combinar(List<ElementoSincronizado> recibidos) =>
      enExclusiva(() async {
        final u = _Union(this, await versiones());
        // Primero los registros: los binarios siguen a su registro.
        for (final registros in [true, false]) {
          for (final e in recibidos) {
            if (e.clave.startsWith('r:') != registros) continue;
            await (registros ? u.registro(e) : u.binario(e));
          }
        }
        await boveda.almacen.aplicar(u.cambios.values.toList());
        (await versiones()).addAll(u.versiones);
        return ResultadoCombinar(claves: u.tocadas, porRevisar: u.porRevisar);
      });
}

class _Union {
  _Union(this.repo, this.actuales);

  final RepositorioConsultorio repo;
  final Map<String, VersionRegistro> actuales;

  final cambios = <String, Cambio>{};
  final versiones = <String, VersionRegistro>{};
  final tocadas = <String>{};
  var porRevisar = 0;

  /// Registro → si en él quedó la versión de este equipo.
  final _ganoLocal = <String, bool>{};

  static const _b = RepositorioConsultorio.coleccionBorrados;
  static const _v = RepositorioConsultorio.coleccionVersiones;

  void _poner(Cambio c) => cambios['${c.deposito.name}|${c.clave}'] = c;

  /// Lo que hay aquí, contando lo ya decidido en esta unión.
  Future<Uint8List?> _leer(Deposito d, String clave) async {
    final k = '${d.name}|$clave';
    return cambios.containsKey(k)
        ? cambios[k]!.valor
        : repo.boveda.almacen.leer(d, clave);
  }

  VersionRegistro? _local(String clave) => versiones[clave] ?? actuales[clave];

  void _queda(String clave, VersionRegistro v, {bool tocada = true}) {
    versiones[clave] = v;
    if (tocada) tocadas.add(clave);
  }

  /// `true` si hay que mirar el contenido; si no, ya quedó decidido.
  bool _simultaneas(ElementoSincronizado e, VersionRegistro local) {
    final o = local.frenteA(e.version);
    return o == OrdenVersion.simultanea ||
        (o == OrdenVersion.igual && local.instante != e.version.instante);
  }

  Future<void> registro(ElementoSincronizado e) async {
    final c = e.clave.substring(2);
    final parte = e.partes.single;
    final marca = parte.clave.startsWith('$_b/');
    final local = _local(e.clave);
    void tomar(VersionRegistro v) {
      _poner(parte);
      _poner(Cambio.borrar(Deposito.registros, marca ? c : '$_b/$c'));
      _queda(e.clave, v);
    }

    if (local == null || local.frenteA(e.version) == OrdenVersion.anterior) {
      return tomar(e.version);
    }
    if (!_simultaneas(e, local)) return;
    final unida = local.unida(e.version);
    final sobreLocal = await _leer(Deposito.registros, c);
    if (sobreLocal == null) {
      if (marca) {
        _poner(
          Cambio(
            Deposito.registros,
            '$_b/$c',
            await repo.cifrarConVersion('$_b/$c', const {}, unida),
          ),
        );
        return _queda(e.clave, unida, tocada: false);
      }
      // Aquí se borró mientras otro lo cambiaba: se conserva.
      final m = await repo.descifrarSobre(c, parte.valor!);
      return _guardar(e.clave, c, m, unida);
    }
    final datosLocal = await repo.descifrarSobre(c, sobreLocal);
    if (marca) return _guardar(e.clave, c, datosLocal, unida);
    final datosRemoto = await repo.descifrarSobre(c, parte.valor!);
    final coleccion = c.substring(0, c.indexOf('/'));
    final u = unirRegistro(
      coleccion,
      (datos: datosLocal, version: local),
      (datos: datosRemoto, version: e.version),
    );
    _ganoLocal[c] = u.ganaLocal;
    await _guardar(e.clave, c, u.datos, unida);
    final otra = u.otra;
    if (otra != null && coleccion != CambioPorRevisar.coleccion) {
      await _anotar(c, otra, unida);
    }
  }

  Future<void> _guardar(
    String logica,
    String clave,
    Map<String, Object?> datos,
    VersionRegistro v,
  ) async {
    _poner(
      Cambio(
        Deposito.registros,
        clave,
        await repo.cifrarConVersion(clave, datos, v),
      ),
    );
    _poner(Cambio.borrar(Deposito.registros, '$_b/$clave'));
    _queda(logica, v);
  }

  /// El id y la versión salen del contenido: los dos equipos anotan el mismo.
  Future<void> _anotar(
    String clave,
    Map<String, Object?> otra,
    VersionRegistro unida,
  ) async {
    final id = _huella(utf8.encode('$clave|${canonico(otra)}'));
    final c = '${CambioPorRevisar.coleccion}/$id';
    if (_local('r:$c') != null) return;
    final p = CambioPorRevisar(
      id: id,
      clave: clave,
      otra: otra,
      fecha: DateTime.fromMillisecondsSinceEpoch(unida.instante, isUtc: true),
    );
    await _guardar(
      'r:$c',
      c,
      p.aMapa(),
      VersionRegistro(const {'union': 1}, unida.instante),
    );
    porRevisar++;
  }

  Future<void> binario(ElementoSincronizado e) async {
    final c = e.clave.substring(2);
    final cv = '$_v/$c';
    final remoto = e.partes
        .where((p) => p.deposito == Deposito.binarios)
        .firstOrNull;
    final local = _local(e.clave);
    if (local == null || local.frenteA(e.version) == OrdenVersion.anterior) {
      e.partes.forEach(_poner);
      if (remoto == null) _poner(Cambio.borrar(Deposito.binarios, c));
      return _queda(e.clave, e.version);
    }
    if (!_simultaneas(e, local)) return;
    final unida = local.unida(e.version);
    final sobreLocal = await _leer(Deposito.binarios, c);
    Future<void> version({required bool borrado}) async => _poner(
      Cambio(
        Deposito.registros,
        cv,
        await repo.cifrarConVersion(cv, {if (borrado) 'borrado': true}, unida),
      ),
    );

    if (remoto == null || sobreLocal == null) {
      // Lo que alguno conserva, se conserva.
      if (remoto != null) _poner(remoto);
      await version(borrado: remoto == null && sobreLocal == null);
      return _queda(e.clave, unida);
    }
    final aad = RepositorioConsultorio.aadBinario(c);
    final bl = await repo.boveda.cifrado.descifrar(sobreLocal, aad);
    final br = await repo.boveda.cifrado.descifrar(remoto.valor!, aad);
    final (hl, hr) = (_huella(bl), _huella(br));
    await version(borrado: false);
    _queda(e.clave, unida, tocada: hl != hr);
    if (hl == hr) return;
    final i = c.indexOf('/');
    final (tipo, id) = (c.substring(0, i), c.substring(i + 1));
    final deHistoria =
        tipo == RegistroHistoria.tipoBinarioDatos ||
        tipo == RegistroHistoria.tipoBinarioPdf;
    final ganaLocal =
        (deHistoria ? _ganoLocal['${RegistroHistoria.coleccion}/$id'] : null) ??
        (local.instante != e.version.instante
            ? local.instante > e.version.instante
            : hl.compareTo(hr) > 0);
    if (!ganaLocal) _poner(remoto);
    // La otra versión queda al lado, con un nombre que sale de su contenido.
    final pierde = ganaLocal ? br : bl;
    final copia = '$c~${(ganaLocal ? hr : hl).substring(0, 8)}';
    if (_local('b:$copia') != null) return;
    final v = VersionRegistro(const {'union': 1}, unida.instante);
    _poner(
      Cambio(
        Deposito.binarios,
        copia,
        await repo.boveda.cifrado.cifrar(
          pierde,
          RepositorioConsultorio.aadBinario(copia),
        ),
      ),
    );
    _poner(
      Cambio(
        Deposito.registros,
        '$_v/$copia',
        await repo.cifrarConVersion('$_v/$copia', const {}, v),
      ),
    );
    _queda('b:$copia', v);
  }
}
