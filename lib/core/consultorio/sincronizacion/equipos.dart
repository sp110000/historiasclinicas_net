// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import '../../models/mapa.dart';

/// Un token es para un médico: hasta cuántos equipos suyos sincronizan.
const maximoEquipos = 5;

/// Un equipo del médico. La lista viaja con lo demás.
class EquipoConsultorio {
  const EquipoConsultorio({
    required this.id,
    required this.nombre,
    required this.serie,
    required this.creado,
    required this.visto,
    this.retirado = false,
  });

  static const coleccion = 'equipos';

  final String id;
  final String nombre;

  /// Letras de su numeración («RC-KT000001»); vacía en el primero.
  final String serie;
  final DateTime creado;

  /// Último día en que sincronizó.
  final DateTime visto;
  final bool retirado;

  EquipoConsultorio copyWith({
    String? nombre,
    String? serie,
    DateTime? visto,
    bool? retirado,
  }) => EquipoConsultorio(
    id: id,
    nombre: nombre ?? this.nombre,
    serie: serie ?? this.serie,
    creado: creado,
    visto: visto ?? this.visto,
    retirado: retirado ?? this.retirado,
  );

  Map<String, Object?> aMapa() => {
    'nombre': nombre,
    'serie': serie,
    'creado': creado.toUtc().toIso8601String(),
    'visto': visto.toUtc().toIso8601String(),
    if (retirado) 'retirado': true,
  };

  static EquipoConsultorio desdeMapa(String id, Map<String, Object?> m) =>
      EquipoConsultorio(
        id: id,
        nombre: m.texto('nombre'),
        serie: m.texto('serie'),
        creado: DateTime.parse(m['creado']! as String).toLocal(),
        visto: DateTime.parse(m['visto']! as String).toLocal(),
        retirado: m['retirado'] == true,
      );
}

class DemasiadosEquipos implements Exception {
  const DemasiadosEquipos();

  @override
  String toString() =>
      'Ya tienes $maximoEquipos equipos sincronizados, el máximo de un token. '
      'Quita uno en Ajustes → Mis equipos de otro equipo y vuelve a '
      'intentarlo.';
}

class EquipoRetirado implements Exception {
  const EquipoRetirado();

  @override
  String toString() =>
      'Quitaste este equipo desde otro de tus equipos: ya no sincroniza.';
}
