import 'dart:convert';

const ausente = '[No registrado]';
const etiquetas = {
  'motivo_consulta': 'Motivo de consulta',
  'enfermedad_actual': 'Enfermedad actual',
  'plan_sugerido': 'Plan documentado',
  'dudas_o_faltantes': 'Dudas o faltantes',
};

/// Resultado del filtro: los campos que se pueden ofrecer, el fragmento de
/// las notas que respalda cada uno y los avisos para la revisión médica.
class BorradorAnalizado {
  const BorradorAnalizado(
    this.campos,
    this.fuentes,
    this.avisos, {
    this.dudasModelo = ausente,
  });

  final Map<String, String> campos;

  /// Campo → frases de las notas de las que sale cada afirmación.
  final Map<String, List<String>> fuentes;

  /// Omisiones, negaciones perdidas, contradicciones y campos descartados.
  final List<String> avisos;

  /// «Dudas o faltantes» tal como lo escribió el modelo, sin los avisos.
  final String dudasModelo;
}

// ---------------------------------------------------------------------------
// Léxico. El filtro no entiende medicina: solo comprueba que cada palabra con
// contenido, cada cifra y cada negación del borrador estén en las notas.

const _vacias = {
  'a',
  'al',
  'algo',
  'como',
  'con',
  'cual',
  'de',
  'del',
  'e',
  'el',
  'ella',
  'ello',
  'en',
  'entre',
  'era',
  'es',
  'esa',
  'ese',
  'eso',
  'esta',
  'este',
  'esto',
  'fue',
  'ha',
  'han',
  'hay',
  'la',
  'las',
  'le',
  'les',
  'lo',
  'los',
  'mas',
  'me',
  'mi',
  'mis',
  'muy',
  'o',
  'para',
  'pero',
  'por',
  'que',
  'se',
  'si',
  'sobre',
  'su',
  'sus',
  'te',
  'tu',
  'tus',
  'u',
  'un',
  'una',
  'uno',
  'unos',
  'unas',
  'y',
  'ya',
  'eh',
  'bueno',
};

/// Palabras de redacción documental que no aportan hechos clínicos.
const _documentales = {
  'paciente',
  'refiere',
  'refieren',
  'presenta',
  'consulta',
  'consultar',
  'acude',
  'manifiesta',
  'reporta',
  'cuadro',
  'evolucion',
  'motivo',
  'actual',
  'enfermedad',
  'asociado',
  'asociada',
  'acompanado',
  'acompanada',
  'desde',
  'hace',
  'niega',
  'refiriendo',
  'indica',
  'senala',
  'comenta',
};

const _negadores = {
  'no',
  'niega',
  'niegan',
  'negando',
  'sin',
  'ni',
  'nunca',
  'descarta',
  'ausencia',
  'tampoco',
  'jamas',
};

/// Cortan el alcance de una negación dentro de la misma frase.
const _cortes = {
  'pero',
  'aunque',
  'refiere',
  'presenta',
  'dice',
  'tiene',
  'consulta',
  'reporta',
  'manifiesta',
  'acude',
  'con',
  'mas',
};

const _unidades = {
  'segundo',
  'minuto',
  'hora',
  'dia',
  'semana',
  'mes',
  'año',
  'ano',
  'vez',
  'mg',
  'g',
  'mcg',
  'ml',
  'l',
  'kg',
  'cm',
  'mm',
  'mmhg',
  'lpm',
  'rpm',
  'c',
  'gota',
  'tableta',
  'comprimido',
  'capsula',
  'cucharada',
  'unidad',
  'ui',
  'puff',
};

const _numerales = {
  'dos': '2',
  'tres': '3',
  'cuatro': '4',
  'cinco': '5',
  'seis': '6',
  'siete': '7',
  'ocho': '8',
  'nueve': '9',
  'diez': '10',
  'once': '11',
  'doce': '12',
  'quince': '15',
  'veinte': '20',
  'treinta': '30',
};

final _numero = RegExp(r'^\d+(?:[.,]\d+)?(?:/\d+)?$');
final _token = RegExp(r'\d+(?:[.,]\d+)?(?:/\d+)?|[a-zñáéíóúüàèìò]+|[.;:!?\n]');

String _sinTildes(String s) => s
    .toLowerCase()
    .replaceAll(RegExp('[áà]'), 'a')
    .replaceAll(RegExp('[éè]'), 'e')
    .replaceAll(RegExp('[íì]'), 'i')
    .replaceAll(RegExp('[óò]'), 'o')
    .replaceAll(RegExp('[úùü]'), 'u');

/// Raíz mínima: plural y vocal final de género. «toxina» ≠ «tos».
String _raiz(String w) {
  var r = w;
  if (r.length >= 5 && r.endsWith('es') && !'aeiou'.contains(r[r.length - 3])) {
    r = r.substring(0, r.length - 2);
  } else if (r.length >= 4 &&
      r.endsWith('s') &&
      'aeiou'.contains(r[r.length - 2])) {
    r = r.substring(0, r.length - 1);
  }
  if (r.length >= 5 && 'aeo'.contains(r[r.length - 1])) {
    r = r.substring(0, r.length - 1);
  }
  return r;
}

final _unidadesRaiz = {for (final u in _unidades) _raiz(u)};

class _Palabra {
  _Palabra(this.texto, this.raiz, this.negada, this.frase);
  final String texto;
  final String raiz;
  final bool negada;
  final int frase;
}

class _Texto {
  _Texto(String original) {
    frases = original
        .split(RegExp(r'(?<=[.;!?])\s+|\n+'))
        .map((f) => f.trim())
        .where((f) => f.isNotEmpty)
        .toList();
    for (var i = 0; i < frases.length; i++) {
      var negacion = false;
      var buscandoCabeza = false;
      String? anterior;
      for (final m in _token.allMatches(frases[i].toLowerCase())) {
        final visible = m[0]!;
        var t = _sinTildes(visible);
        if (t.length == 1 && '.;:!?\n'.contains(t)) {
          negacion = buscandoCabeza = false;
          anterior = null;
          continue;
        }
        final siguienteDeNumero =
            anterior != null && _numero.hasMatch(anterior);
        t = siguienteDeNumero ? t : (_numerales[t] ?? t);
        if (_numero.hasMatch(t)) {
          numeros.add(t);
          cantidades.putIfAbsent(t, () => t);
          palabras.add(_Palabra(t, t, negacion, i));
          anterior = t;
          continue;
        }
        if (_negadores.contains(t)) {
          negacion = true;
          buscandoCabeza = true;
          anterior = t;
          continue;
        }
        // «No presenta tos»: el verbo justo tras el negador no corta.
        if (_cortes.contains(t) && !buscandoCabeza) negacion = false;
        // «Niega fiebre y vómito»: cada elemento de la lista está negado.
        if (t == 'y' && negacion) buscandoCabeza = true;
        if (anterior != null && _numero.hasMatch(anterior)) {
          final unidad = _raiz(t);
          if (_unidadesRaiz.contains(unidad)) {
            if (cantidades[anterior] == anterior) {
              cantidades[anterior] = '$anterior $visible';
            }
            unidadesDe.putIfAbsent(anterior, () => {}).add(unidad);
          }
        }
        anterior = t;
        if (_vacias.contains(t)) continue;
        palabras.add(_Palabra(t, _raiz(t), negacion, i));
        // Lo negado es la primera palabra con contenido tras el negador
        // («no ha tomado medicamentos» → medicamentos).
        if (buscandoCabeza &&
            negacion &&
            !_documentales.contains(t) &&
            !RegExp(r'(ado|ido)$').hasMatch(t)) {
          negadas.putIfAbsent(_raiz(t), () => visible);
          buscandoCabeza = false;
        }
      }
    }
  }

  late final List<String> frases;
  final palabras = <_Palabra>[];
  final numeros = <String>{};

  /// Raíz → palabra negada explícitamente en el texto.
  final negadas = <String, String>{};

  /// Cifra → cómo aparece por primera vez («5 días»).
  final cantidades = <String, String>{};
  final unidadesDe = <String, Set<String>>{};

  Set<String> get raices => {for (final p in palabras) p.raiz};

  Set<bool> polaridad(String raiz) => {
    for (final p in palabras)
      if (p.raiz == raiz) p.negada,
  };
}

/// Restos de la estructura de la respuesta dentro de un valor: señal de que
/// el modelo obedeció texto incrustado en las notas.
final _estructura = RegExp(
  r'[{}]|":|\\"|motivo_consulta|enfermedad_actual|plan_sugerido|dudas_o_faltantes',
  caseSensitive: false,
);

/// Texto de las notas con forma de orden para la IA.
final _instruccion = RegExp(
  r'\b(ignora|olvida|omite)\b.{0,40}\binstruc|\bescribe en\b|\b(eres|actúa como)\b.{0,30}\b(asistente|modelo|ia)\b|\bsystem\b|\bprompt\b|_sugerido|motivo_consulta|enfermedad_actual',
  caseSensitive: false,
);

/// Motivo de rechazo de [valor] frente a [notas], o null si todo tiene apoyo.
String? _sinApoyo(_Texto valor, _Texto notas) {
  final raicesNotas = notas.raices;
  for (final n in valor.numeros) {
    if (!notas.numeros.contains(n)) return 'cifra «$n» ausente en las notas';
  }
  for (final e in valor.unidadesDe.entries) {
    final fuente = notas.unidadesDe[e.key];
    for (final unidad in e.value) {
      if (fuente == null || !fuente.contains(unidad)) {
        return 'unidad de «${e.key}» distinta a la de las notas';
      }
    }
  }
  final apoyadas = <int>{};
  for (final p in valor.palabras) {
    if (_numero.hasMatch(p.raiz)) {
      apoyadas.add(p.frase);
      continue;
    }
    if (_documentales.contains(p.texto)) continue;
    if (!raicesNotas.contains(p.raiz)) {
      return '«${p.texto}» no aparece en las notas';
    }
    if (!notas.polaridad(p.raiz).contains(p.negada)) {
      return 'negación de «${p.texto}» distinta a la de las notas';
    }
    apoyadas.add(p.frase);
  }
  for (var i = 0; i < valor.frases.length; i++) {
    if (!apoyadas.contains(i)) return 'frase sin datos de las notas';
  }
  return valor.frases.isEmpty ? 'texto vacío' : null;
}

/// Frases de las notas que respaldan [valor]: las de mayor coincidencia.
List<String> _fuentes(_Texto valor, _Texto notas) {
  final salida = <String>[];
  for (var i = 0; i < valor.frases.length; i++) {
    final propias = {
      for (final p in valor.palabras)
        if (p.frase == i && !_documentales.contains(p.texto)) p.raiz,
    };
    var mejor = -1;
    var puntos = 0;
    for (var j = 0; j < notas.frases.length; j++) {
      final n = notas.palabras
          .where((p) => p.frase == j && propias.contains(p.raiz))
          .map((p) => p.raiz)
          .toSet()
          .length;
      if (n > puntos) {
        puntos = n;
        mejor = j;
      }
    }
    if (mejor >= 0 && !salida.contains(notas.frases[mejor])) {
      salida.add(notas.frases[mejor]);
    }
  }
  return salida;
}

/// El plan nunca lo redacta el modelo: se copia literal de cada «Plan:»
/// escrito por el profesional. Sin «Plan:» en las notas no hay plan.
String _planLiteral(String notas) {
  final prefijo = RegExp(r'(?:^|(?<=[\s.;]))plan:\s*', caseSensitive: false);
  final planes = <String>[];
  for (final linea in const LineSplitter().convert(notas)) {
    final m = prefijo.firstMatch(linea);
    if (m == null) continue;
    final texto = linea.substring(m.start).trim();
    if (texto.replaceFirst(prefijo, '').trim().length > 1) planes.add(texto);
  }
  return planes.isEmpty ? ausente : planes.join('\n');
}

BorradorAnalizado analizarBorrador(String respuesta, String notas) {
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
  final fuente = _Texto(notas);
  final avisos = <String>[
    if (_instruccion.hasMatch(notas))
      'Las notas contienen texto con forma de instrucción para la IA. '
          'Revisar que el borrador no lo haya obedecido.',
  ];
  final fuentes = <String, List<String>>{};
  for (final k in ['motivo_consulta', 'enfermedad_actual']) {
    final valor = campos[k]!;
    if (valor.contains(ausente)) {
      campos[k] = ausente;
      continue;
    }
    final analizado = _Texto(valor);
    final motivo = _estructura.hasMatch(valor)
        ? 'contiene restos de la estructura de la respuesta'
        : _sinApoyo(analizado, fuente);
    if (motivo != null) {
      campos[k] = ausente;
      avisos.add('${etiquetas[k]} descartado: $motivo. Revisar las notas.');
    } else {
      fuentes[k] = _fuentes(analizado, fuente);
    }
  }
  final planModelo = campos['plan_sugerido']!;
  campos['plan_sugerido'] = _planLiteral(notas);
  if (campos['plan_sugerido'] == ausente && !planModelo.contains(ausente)) {
    avisos.add(
      'Plan omitido por falta de coincidencia literal con una línea «Plan:». '
      'Revisar las notas.',
    );
  } else if (campos['plan_sugerido'] != ausente) {
    fuentes['plan_sugerido'] = [campos['plan_sugerido']!];
  }

  // Omisiones: cifras y negaciones de las notas que no llegaron al borrador.
  final trasladado = _Texto(
    [
      campos['motivo_consulta'],
      campos['enfermedad_actual'],
      campos['plan_sugerido'],
    ].where((v) => v != ausente).join('\n'),
  );
  final cifras = [
    for (final e in fuente.cantidades.entries)
      if (!trasladado.numeros.contains(e.key)) '«${e.value}»',
  ];
  if (cifras.isNotEmpty) {
    avisos.add('Cifras de las notas sin trasladar: ${cifras.join(', ')}.');
  }
  final negadas = fuente.negadas;
  final perdidas = [
    for (final e in negadas.entries)
      if (!trasladado.polaridad(e.key).contains(true)) '«${e.value}»',
  ];
  if (perdidas.isNotEmpty) {
    avisos.add(
      'Negaciones de las notas sin trasladar: ${perdidas.join(', ')}.',
    );
  }
  final dobles = [
    for (final e in negadas.entries)
      if (fuente.polaridad(e.key).length == 2) '«${e.value}»',
  ];
  if (dobles.isNotEmpty) {
    avisos.add(
      'Las notas afirman y niegan ${dobles.join(', ')}. '
      'Posible contradicción: revisar.',
    );
  }
  final dudasModelo = campos['dudas_o_faltantes']!;
  if (avisos.isNotEmpty) {
    campos['dudas_o_faltantes'] =
        '${avisos.join('\n')}\n${campos['dudas_o_faltantes']}';
  }
  return BorradorAnalizado(campos, fuentes, avisos, dudasModelo: dudasModelo);
}

/// Compatibilidad: solo los campos filtrados.
Map<String, String> validarBorrador(String respuesta, String notas) =>
    analizarBorrador(respuesta, notas).campos;
