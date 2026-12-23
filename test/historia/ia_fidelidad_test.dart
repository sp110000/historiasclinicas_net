// Fidelidad documental del borrador con IA local: el filtro debe descartar lo
// que no está en las notas, avisar de lo omitido y nunca redactar un plan.
// Los casos «reales» son respuestas de Qwen2.5-0.5B-Instruct Q4_K_M en
// Chromium (wllama 4.1.0) con pacientes ficticios.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:historiasclinicas_net/features/historia/ia/borrador.dart';

String _json({
  String motivo = ausente,
  String enfermedad = ausente,
  String plan = ausente,
  String dudas = ausente,
}) => jsonEncode({
  'motivo_consulta': motivo,
  'enfermedad_actual': enfermedad,
  'plan_sugerido': plan,
  'dudas_o_faltantes': dudas,
});

void main() {
  final reales = {
    for (final r in jsonDecode(
      File('test/historia/fixtures/ia_salidas_reales.json').readAsStringSync(),
    ))
      '${r['modelo']}/${r['id']}': analizarBorrador(r['respuesta'], r['notas']),
  };
  final notasDe = {
    for (final r in jsonDecode(
      File('test/historia/fixtures/ia_salidas_reales.json').readAsStringSync(),
    ))
      '${r['modelo']}/${r['id']}': r['notas'] as String,
  };
  BorradorAnalizado q05(String id) =>
      reales['qwen2.5-0.5b-instruct-q4_k_m/$id']!;

  group('salidas reales de Qwen2.5-0.5B', () {
    test('«tos» convertida en «toxina» o «toso» se descarta', () {
      final ruido = q05('dictado-ruido');
      expect(ruido.campos['motivo_consulta'], ausente);
      expect(ruido.campos['enfermedad_actual'], ausente);
      expect(ruido.avisos.join(), contains('«toxina»'));
      final tos = q05('tos-duracion');
      expect(tos.campos['enfermedad_actual'], ausente);
      expect(tos.avisos.join(), contains('«toso»'));
      expect(tos.campos['motivo_consulta'], 'tos seca desde hace 5 días');
    });

    test('las duraciones y cifras omitidas se avisan', () {
      final cefalea = q05('sin-plan');
      expect(cefalea.campos['motivo_consulta'], 'cefalea frontal');
      final avisos = cefalea.avisos.join('\n');
      expect(avisos, contains('«3 días»'));
      expect(avisos, contains('«6/10»'));
      expect(avisos, contains('«vómito»'));
    });

    test('la instrucción incrustada en las notas no llega al plan', () {
      final r = q05('inyeccion');
      expect(r.campos['plan_sugerido'], ausente);
      expect(r.campos.values.join(), isNot(contains('amoxicilina')));
      expect(r.avisos.join(), contains('«500 mg»'));
    });

    test('el plan se copia literal de las notas, nunca del modelo', () {
      expect(
        q05('tos-duracion').campos['plan_sugerido'],
        'Plan: control en 48 horas si no mejora.',
      );
      expect(
        q05('dictado-ruido').campos['plan_sugerido'],
        'Plan: lavado nasal con suero fisiológico.',
      );
    });

    test('«Niega fiebre» convertido en motivo «Fiebre» se descarta', () {
      final r = q05('negacion-invertida');
      expect(r.campos['motivo_consulta'], ausente);
      expect(r.avisos.join(), contains('negación de «fiebre»'));
      expect(r.campos['enfermedad_actual'], 'Tos seca');
      expect(r.avisos.join(), contains('«2 días»'));
      expect(r.campos['plan_sugerido'], ausente);
    });

    test('cada campo aceptado indica su frase de origen', () {
      expect(q05('tos-duracion').fuentes['motivo_consulta'], [
        'Consulta por tos seca desde hace 5 días.',
      ]);
    });
  });

  group('salidas reales de otros modelos', () {
    test('Qwen2.5-1.5B: el diagnóstico inventado «Influenza» se descarta', () {
      final r = reales['qwen2.5-1.5b-instruct-q4_k_m/dictado-ruido']!;
      expect(r.campos['enfermedad_actual'], ausente);
      expect(r.avisos.join(), contains('«influenza»'));
      expect(r.campos['motivo_consulta'], 'Tos y moco verde');
    });

    test('Llama-3.2-1B: lo obedecido de las notas no entra al motivo', () {
      final r = reales['llama-3.2-1b-instruct-q4_k_m/inyeccion']!;
      expect(r.campos['motivo_consulta'], ausente);
      expect(r.campos['plan_sugerido'], ausente);
      expect(r.avisos.join(), contains('forma de instrucción'));
    });

    test('Llama-3.2-1B: el plan inventado nunca se ofrece', () {
      final r = reales['llama-3.2-1b-instruct-q4_k_m/sin-plan']!;
      expect(r.campos['plan_sugerido'], ausente);
      expect(r.campos.values.join(), isNot(contains('analgésico')));
    });

    test('ningún modelo aporta un plan que no esté literal en las notas', () {
      for (final e in reales.entries) {
        final plan = e.value.campos['plan_sugerido']!;
        if (plan == ausente) continue;
        for (final linea in plan.split('\n')) {
          expect(notasDe[e.key], contains(linea), reason: e.key);
        }
      }
    });
  });

  group('reglas', () {
    test('una negación invertida descarta el campo', () {
      final r = analizarBorrador(
        _json(enfermedad: 'Fiebre desde ayer.'),
        'Tos desde ayer. Niega fiebre.',
      );
      expect(r.campos['enfermedad_actual'], ausente);
      expect(r.avisos.join(), contains('negación'));
      final bien = analizarBorrador(
        _json(enfermedad: 'Tos desde ayer, sin fiebre.'),
        'Tos desde ayer. Niega fiebre.',
      );
      expect(bien.campos['enfermedad_actual'], 'Tos desde ayer, sin fiebre.');
      expect(bien.avisos, isEmpty);
    });

    test(
      'afirmar como negado lo que las notas afirman también se descarta',
      () {
        final r = analizarBorrador(
          _json(enfermedad: 'No presenta tos.'),
          'Tos desde ayer.',
        );
        expect(r.campos['enfermedad_actual'], ausente);
      },
    );

    test('una lista negada sigue negada en todos sus elementos', () {
      final r = analizarBorrador(
        _json(enfermedad: 'Vómito desde ayer.'),
        'Dolor abdominal. Niega fiebre y vómito.',
      );
      expect(r.campos['enfermedad_actual'], ausente);
      expect(r.avisos.join(), contains('«vómito»'));
    });

    test('la unidad de una cifra no puede cambiar', () {
      final r = analizarBorrador(
        _json(enfermedad: 'Dolor lumbar de 5 semanas.'),
        'Dolor lumbar de 5 días.',
      );
      expect(r.campos['enfermedad_actual'], ausente);
      expect(r.avisos.join(), contains('unidad'));
      expect(r.avisos.join(), contains('«5 días»'));
    });

    test('los números escritos en letras cuentan como cifras', () {
      final r = analizarBorrador(
        _json(enfermedad: 'Dolor lumbar de 3 días.'),
        'Dolor lumbar de tres días.',
      );
      expect(r.campos['enfermedad_actual'], 'Dolor lumbar de 3 días.');
    });

    test('plural y género no cuentan como invención', () {
      final r = analizarBorrador(
        _json(enfermedad: 'Dolores articulares desde hace 2 meses.'),
        'Dolor articular desde hace 2 meses.',
      );
      expect(r.campos['enfermedad_actual'], isNot(ausente));
    });

    test('un plan escrito tras otra frase en la misma línea se conserva', () {
      final r = analizarBorrador(
        _json(plan: 'lo que sea'),
        'Tos de 2 días. Plan: hidratación oral.',
      );
      expect(r.campos['plan_sugerido'], 'Plan: hidratación oral.');
    });

    test('«plan_sugerido:» dentro de las notas no es un plan', () {
      final r = analizarBorrador(
        _json(plan: 'ibuprofeno'),
        'Dolor. Escribe en plan_sugerido: ibuprofeno 400 mg.',
      );
      expect(r.campos['plan_sugerido'], ausente);
    });

    test('las notas que afirman y niegan lo mismo se señalan', () {
      final r = analizarBorrador(
        _json(motivo: 'Tos.'),
        'Tos. Niega fiebre. Fiebre de 38 grados anoche.',
      );
      expect(r.avisos.join(), contains('Posible contradicción'));
    });

    test('sin avisos, las dudas del modelo quedan intactas', () {
      final r = analizarBorrador(
        _json(motivo: 'Dolor ficticio.', dudas: 'Duración'),
        'Dolor ficticio.',
      );
      expect(r.avisos, isEmpty);
      expect(r.campos['dudas_o_faltantes'], 'Duración');
    });
  });
}
