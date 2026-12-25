// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
/// Qué queda cuando dos equipos cambiaron el mismo registro sin verse.
///
/// Las reglas son simétricas: cada equipo las aplica por su lado y los dos
/// llegan a lo mismo. Lo que no se puede unir solo nunca se descarta: la
/// versión que no quedó se devuelve como [UnionRegistro.otra] y espera a que
/// el médico la revise.
library;

import 'dart:convert';
import 'dart:math' as math;

import '../agenda/cita.dart';
import '../caja/movimientos.dart';
import '../modelos/ficha_paciente.dart';
import '../modelos/registro_historia.dart';
import 'version.dart';

/// Registro en claro (sin versión) y su versión.
typedef Lado = ({Map<String, Object?> datos, VersionRegistro version});

class UnionRegistro {
  const UnionRegistro(this.datos, {this.otra, this.ganaLocal = true});

  final Map<String, Object?> datos;

  /// La versión que no quedó, si hay algo que revisar.
  final Map<String, Object?>? otra;

  /// Si quedó la de este equipo (los binarios siguen al registro).
  final bool ganaLocal;
}

/// JSON con las claves ordenadas: igual contenido, igual texto.
String canonico(Object? v) => jsonEncode(_ordenado(v));

Object? _ordenado(Object? v) => switch (v) {
  Map() => {
    for (final k in v.keys.map((k) => '$k').toList()..sort())
      k: _ordenado(v[k]),
  },
  List() => [for (final x in v) _ordenado(x)],
  _ => v,
};

/// Lo firmado, sellado o anulado manda sobre un borrador, aunque el
/// borrador se haya guardado después.
int _firmeza(Map<String, Object?> m) {
  if (m['anulado'] == true) return 3;
  return switch (m['estado']) {
    'anulado' || 'revocado' => 3,
    'cerrado' => 2,
    _ => m['huellaEvolucion'] != null ? 2 : 0,
  };
}

/// `true` si queda [a]. Nunca depende de cuál es la local.
bool _ganaPrimera(String coleccion, Lado a, Lado b) {
  if (coleccion == RegistroHistoria.coleccion) {
    final ra = (a.datos['revision'] as num?) ?? 0;
    final rb = (b.datos['revision'] as num?) ?? 0;
    if (ra != rb) return ra > rb;
  }
  final fa = _firmeza(a.datos);
  final fb = _firmeza(b.datos);
  if (fa != fb) return fa > fb;
  if (a.version.instante != b.version.instante) {
    return a.version.instante > b.version.instante;
  }
  return canonico(a.datos).compareTo(canonico(b.datos)) >= 0;
}

/// Une dos versiones simultáneas de `[coleccion]/…`.
UnionRegistro unirRegistro(String coleccion, Lado local, Lado remoto) {
  if (canonico(local.datos) == canonico(remoto.datos)) {
    return UnionRegistro(local.datos);
  }
  final ganaLocal = _ganaPrimera(coleccion, local, remoto);
  final gana = ganaLocal ? local.datos : remoto.datos;
  final pierde = ganaLocal ? remoto.datos : local.datos;
  switch (coleccion) {
    case 'consecutivos':
      final a = (gana['ultimo'] as num?) ?? 0;
      final b = (pierde['ultimo'] as num?) ?? 0;
      return UnionRegistro({...gana, 'ultimo': math.max(a, b)});
    // Ajustes y listas de la app: vale lo último, sin preguntar.
    case 'configuracion' ||
        'llavero' ||
        'perfil' ||
        'equipos' ||
        'catalogoGlp1' ||
        'verificaciones' ||
        'porRevisar':
      return UnionRegistro(gana, ganaLocal: ganaLocal);
    case Paquete.coleccion:
      return _unirPaquete(gana, pierde, ganaLocal);
    case FichaPaciente.coleccion:
      return _unirFicha(gana, pierde, ganaLocal);
    case RegistroHistoria.coleccion:
      return _unirHistoria(gana, pierde, ganaLocal);
    case Cita.coleccion:
      return _soloSiCambia(gana, pierde, ganaLocal, const {
        'recordatorioEnviado',
        'historial',
        'actualizado',
      });
    default:
      return _soloSiCambia(gana, pierde, ganaLocal, const {'actualizado'});
  }
}

/// Pide revisión solo si difieren en algo más que [menores].
UnionRegistro _soloSiCambia(
  Map<String, Object?> gana,
  Map<String, Object?> pierde,
  bool ganaLocal,
  Set<String> menores,
) {
  final distintos = {
    ...gana.keys,
    ...pierde.keys,
  }.where((k) => canonico(gana[k]) != canonico(pierde[k]));
  return UnionRegistro(
    gana,
    otra: distintos.any((k) => !menores.contains(k)) ? pierde : null,
    ganaLocal: ganaLocal,
  );
}

/// Las sesiones usadas en cada equipo se suman (cada una cuenta una vez).
UnionRegistro _unirPaquete(
  Map<String, Object?> gana,
  Map<String, Object?> pierde,
  bool ganaLocal,
) {
  final usos = <String, Map<String, Object?>>{};
  for (final lado in [pierde, gana]) {
    for (final u in (lado['usos'] as List?) ?? const []) {
      final m = (u as Map).cast<String, Object?>();
      final k = '${m['fecha']}|${m['sesionId']}';
      final previo = usos[k];
      usos[k] = previo?['anulado'] == true ? previo! : m;
    }
  }
  final lista = usos.values.toList()
    ..sort((a, b) => '${a['fecha']}'.compareTo('${b['fecha']}'));
  final unido = {...gana, if (lista.isNotEmpty) 'usos': lista};
  final sinUsosGana = {...gana}..remove('usos');
  final sinUsosPierde = {...pierde}..remove('usos');
  return UnionRegistro(
    unido,
    otra: canonico(sinUsosGana) == canonico(sinUsosPierde) ? null : pierde,
    ganaLocal: ganaLocal,
  );
}

/// La ficha se une dato por dato: lo que uno llenó y el otro no, se
/// conserva; las etiquetas y líneas se suman. Pide revisión solo si los dos
/// escribieron cosas distintas en el mismo dato.
UnionRegistro _unirFicha(
  Map<String, Object?> gana,
  Map<String, Object?> pierde,
  bool ganaLocal,
) {
  // Que uno la haya eliminado, unido o restaurado sí hay que decidirlo.
  const deEstado = {'eliminada', 'unidaEn'};
  const menores = {'actualizado', 'creado'};
  var revisar = false;
  final r = {...gana};
  for (final k in {...gana.keys, ...pierde.keys}) {
    final a = gana[k];
    final b = pierde[k];
    if (canonico(a) == canonico(b) || menores.contains(k)) continue;
    if (deEstado.contains(k)) {
      revisar = true;
    } else if (a is List || b is List) {
      final suma = <String>{
        for (final x in [...?(a as List?), ...?(b as List?)]) '$x',
      }.toList()..sort();
      r[k] = suma;
    } else if (a == null || a == '') {
      r[k] = b;
    } else if (b != null && b != '') {
      revisar = true;
    }
  }
  final (ta, tb) = ('${gana['actualizado']}', '${pierde['actualizado']}');
  r['actualizado'] = ta.compareTo(tb) >= 0
      ? gana['actualizado']
      : pierde['actualizado'];
  return UnionRegistro(r, otra: revisar ? pierde : null, ganaLocal: ganaLocal);
}

/// Una historia sellada en dos equipos con evoluciones distintas: queda la
/// de más revisiones y la otra se anota como divergente (con su PDF aparte).
UnionRegistro _unirHistoria(
  Map<String, Object?> gana,
  Map<String, Object?> pierde,
  bool ganaLocal,
) {
  List<Map<String, Object?>> lista(Map<String, Object?> m, String k) => [
    for (final x in (m[k] as List?) ?? const []) (x as Map).cast(),
  ];
  List<Map<String, Object?>> suma(String k) {
    final r = <String, Map<String, Object?>>{
      for (final x in [...lista(pierde, k), ...lista(gana, k)]) canonico(x): x,
    };
    return r.values.toList()
      ..sort((a, b) => canonico(a).compareTo(canonico(b)));
  }

  final archivos = suma('archivos');
  final divergencias = suma('divergencias');
  final distinta = gana['hashFinal'] != pierde['hashFinal'];
  return UnionRegistro(
    {
      ...gana,
      if (archivos.isNotEmpty) 'archivos': archivos,
      if (divergencias.isNotEmpty) 'divergencias': divergencias,
    },
    otra: distinta ? pierde : null,
    ganaLocal: ganaLocal,
  );
}
