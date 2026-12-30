// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import '../../clinica/gestacion.dart';
import '../../utils/fechas.dart';
import '../../widgets/campos.dart' show leerFecha;
import 'documento.dart';

/// Edad gestacional escrita: «34», «34+3» o «34 3/7». Con decimales no se
/// interpreta: «34.3» puede ser 34 semanas y 3 días o 34,3 semanas.
({int semanas, int dias})? leerGestacion(String texto) {
  final m = RegExp(
    r'^(\d{1,2})(?:\s*\+\s*([0-6])|\s+([0-6])/7)?$',
  ).firstMatch(texto.trim());
  if (m == null) return null;
  final semanas = int.parse(m[1]!);
  if (semanas > 45) return null;
  return (semanas: semanas, dias: int.parse(m[2] ?? m[3] ?? '0'));
}

int _dias(DateTime desde, DateTime hasta) => DateTime.utc(
  hasta.year,
  hasta.month,
  hasta.day,
).difference(DateTime.utc(desde.year, desde.month, desde.day)).inDays;

/// «45 años», «14 meses» o «12 días», según la edad.
String _edad(DateTime nacimiento, DateTime en) {
  final meses =
      (en.year - nacimiento.year) * 12 +
      en.month -
      nacimiento.month -
      (en.day < nacimiento.day ? 1 : 0);
  String n(int v, String uno, String varios) => '$v ${v == 1 ? uno : varios}';
  if (meses >= 24) return n(meses ~/ 12, 'año', 'años');
  if (meses >= 1) return n(meses, 'mes', 'meses');
  return n(_dias(nacimiento, en), 'día', 'días');
}

/// Lo que se puede restar de las fechas escritas, por clave de casilla. Son
/// propuestas: el editor las ofrece y el médico decide si las escribe. Con
/// una fecha que falta, no existe o va al revés, no hay propuesta.
Map<String, String> proponerCalculos(
  Documento d,
  Map<String, String> valores, {
  required DateTime hoy,
}) {
  final casillas = <String, Casilla>{};
  for (final c in d.campos) {
    casillas.putIfAbsent(c.etiqueta, () => c);
  }
  String v(String etiqueta) => valores[casillas[etiqueta]?.clave]?.trim() ?? '';
  final propuestas = <String, String>{};
  void proponer(String etiqueta, String valor) {
    final c = casillas[etiqueta];
    if (c != null) propuestas[c.clave] = valor;
  }

  // La fecha de la nota; si el formato no la pide o está vacía, hoy.
  final escrita = [
    v('Fecha de atención'),
    v('Fecha'),
  ].firstWhere((t) => t.isNotEmpty, orElse: () => '');
  final fecha = escrita.isEmpty ? hoy : leerFecha(escrita);

  final nacimiento = leerFecha(v('Fecha de nacimiento'));
  if (nacimiento != null) {
    final ingreso = leerFecha(v('Fecha de ingreso'));
    if (ingreso != null && !ingreso.isBefore(nacimiento)) {
      proponer('Edad al ingreso', '${_dias(nacimiento, ingreso)}');
    }
    if (fecha != null && !fecha.isBefore(nacimiento)) {
      final dias = _dias(nacimiento, fecha);
      proponer(
        'Edad',
        casillas['Edad']?.unidad == 'días' ? '$dias' : _edad(nacimiento, fecha),
      );
      final alNacer = leerGestacion(v('Edad gestacional'));
      if (alNacer != null) {
        final total = alNacer.semanas * 7 + alNacer.dias + dias;
        proponer('Edad gestacional corregida', '${total ~/ 7}');
        proponer('Días de edad corregida', '${total % 7}');
      }
    }
  }

  final fum = leerFecha(v('FUM'));
  if (fum != null && fecha != null) {
    final eg = edadGestacional(fum, fecha);
    if (eg != null) {
      proponer('Edad gestacional', '${eg.semanas}+${eg.dias}');
      proponer('FPP', formatoFecha(fechaProbableParto(fum)));
    }
  }
  return propuestas;
}
