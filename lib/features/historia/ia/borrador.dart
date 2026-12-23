import 'dart:convert';

const ausente = '[No registrado]';
const etiquetas = {
  'motivo_consulta': 'Motivo de consulta',
  'enfermedad_actual': 'Enfermedad actual',
  'plan_sugerido': 'Plan documentado',
  'dudas_o_faltantes': 'Dudas o faltantes',
};

// Filtro conservador. Compartir vocabulario no demuestra fidelidad clínica.
bool _tieneApoyo(String valor, String notas) {
  final numeros = RegExp(r'\d+(?:[.,]\d+)?');
  final datos = numeros.allMatches(notas).map((m) => m[0]).toSet();
  for (final numero in numeros.allMatches(valor)) {
    if (!datos.contains(numero[0])) return false;
  }
  final palabra = RegExp(r'[a-záéíóúüñ]+');
  final fuente = palabra.allMatches(notas.toLowerCase()).map((m) => m[0]);
  final vocabulario = fuente.toSet();
  final frases = valor.toLowerCase().split(RegExp(r'[.!?;\n]+'));
  for (final frase in frases) {
    if (frase.trim().isEmpty) continue;
    final tokens = palabra.allMatches(frase).map((m) => m[0]!);
    if (!tokens.any((t) => t.length >= 3 && vocabulario.contains(t))) {
      return false;
    }
  }
  return palabra.hasMatch(valor.toLowerCase());
}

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
  for (final k in ['motivo_consulta', 'enfermedad_actual']) {
    if (campos[k] != ausente && !_tieneApoyo(campos[k]!, notas)) {
      campos[k] = ausente;
      campos['dudas_o_faltantes'] =
          '${etiquetas[k]} sin coincidencia suficiente. Revisar las notas.\n'
          '${campos['dudas_o_faltantes']}';
    }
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
