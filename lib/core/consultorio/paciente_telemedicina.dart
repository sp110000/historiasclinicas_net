// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'dart:convert';
import 'dart:typed_data';

import 'modelos/ficha_paciente.dart';

/// Lee el archivo «Datos para el consultorio» de la plataforma de
/// telemedicina y pasa sus datos a [base]. Solo toma datos administrativos;
/// nada se guarda hasta que el médico confirma la ficha.
///
/// Lanza [FormatException] con un texto para mostrar si no es ese archivo.
FichaPaciente leerPacienteTelemedicina(Uint8List bytes, FichaPaciente base) {
  const ajeno = FormatException(
    'Ese archivo no es de telemedicina. Descárgalo con «Datos para el '
    'consultorio».',
  );
  if (bytes.length > 64 * 1024) throw ajeno;
  final Object? json;
  try {
    json = jsonDecode(utf8.decode(bytes));
  } on FormatException {
    throw ajeno;
  }
  if (json is! Map ||
      json['formato'] != 'historiasclinicas.net/telemedicina-paciente' ||
      json['paciente'] is! Map) {
    throw ajeno;
  }
  if (json['version'] != 1) {
    throw const FormatException(
      'El archivo es de una versión más nueva. Recarga esta página.',
    );
  }
  final p = json['paciente'] as Map;
  String texto(String clave) {
    final v = p[clave];
    if (v is! String) return '';
    final t = v.trim();
    return t.length > 160 ? t.substring(0, 160) : t;
  }

  return base.copyWith(
    tipoDocumento: texto('tipoDocumento'),
    numeroDocumento: texto('numeroDocumento'),
    primerApellido: texto('primerApellido'),
    segundoApellido: texto('segundoApellido'),
    nombres: texto('nombres'),
    fechaNacimiento: DateTime.tryParse(texto('fechaNacimiento')),
    telefono: texto('telefono'),
    correo: texto('correo'),
    contactoEmergencia: texto('contactoEmergencia'),
  );
}
