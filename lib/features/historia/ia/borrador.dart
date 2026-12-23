import 'dart:convert';

const ausente = '[No registrado]';
const etiquetas = {
  'motivo_consulta': 'Motivo de consulta',
  'enfermedad_actual': 'Enfermedad actual',
  'plan_sugerido': 'Plan documentado',
  'dudas_o_faltantes': 'Dudas o faltantes',
};

Map<String, String> validarBorrador(String respuesta, String notas) {
  const error = FormatException('Respuesta clínica no válida');
  if (respuesta.length > 18000 || notas.trim().isEmpty) throw error;
  final json = jsonDecode(respuesta);
  if (json is! Map<String, dynamic> || json.length != etiquetas.length) {
    throw error;
  }
  final campos = <String, String>{};
  for (final k in etiquetas.keys) {
    final valor = json[k];
    if (valor is! String || valor.contains('\u0000')) throw error;
    campos[k] = valor.trim().isEmpty ? ausente : valor.trim();
  }
  final plan = campos['plan_sugerido']!;
  if (plan == ausente) return campos;
  final prefijo = RegExp(r'^plan:\s*', caseSensitive: false);
  final planes = const LineSplitter()
      .convert(notas)
      .map((l) => l.trim())
      .where(prefijo.hasMatch)
      .toList();
  final literal = planes.length == 1 ? planes.single : '';
  if (literal.length > 5 &&
      (literal == plan || literal.replaceFirst(prefijo, '') == plan)) {
    campos['plan_sugerido'] = literal;
  } else {
    campos['plan_sugerido'] = ausente;
    campos['dudas_o_faltantes'] =
        'Plan omitido por falta de coincidencia literal. Revisar las notas.\n'
        '${campos['dudas_o_faltantes']}';
  }
  return campos;
}
