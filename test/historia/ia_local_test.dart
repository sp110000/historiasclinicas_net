import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:historiasclinicas_net/features/historia/estado/historia_controller.dart';
import 'package:historiasclinicas_net/features/historia/ia/borrador.dart';
import 'package:historiasclinicas_net/features/historia/ia/dialogo_ia.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'estado_historia_test.dart' show abrirApp;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const notas = 'Dolor ficticio.\nPlan: control.';
  final valores = {
    'motivo_consulta': 'Dolor ficticio.',
    'enfermedad_actual': ausente,
    'plan_sugerido': 'Plan: control.',
    'dudas_o_faltantes': 'Duración',
  };
  test('contrato estricto de cuatro textos y plan literal', () {
    expect(validarBorrador(jsonEncode(valores), notas), valores);
    for (final valor in [
      {},
      {...valores, 'extra': 'dato'},
      {...valores, 'motivo_consulta': 42},
    ]) {
      expect(
        () => validarBorrador(jsonEncode(valor), notas),
        throwsFormatException,
      );
    }
    final r = validarBorrador(
      jsonEncode({...valores, 'plan_sugerido': 'control.'}),
      'No se indicó control.',
    );
    expect(r['plan_sugerido'], ausente);
    final corto = jsonEncode({...valores, 'plan_sugerido': 'control.'});
    expect(validarBorrador(corto, notas), valores);
    expect(validarBorrador(corto, 'control.')['plan_sugerido'], ausente);
    expect(r['dudas_o_faltantes'], contains('omitido'));
  });

  test('descarta frases sin apoyo y cifras nuevas', () {
    final texto = jsonEncode({
      'motivo_consulta': 'tus',
      'enfermedad_actual': 'Tos de 12 días.',
      'plan_sugerido': 'no',
      'dudas_o_faltantes': ausente,
    });
    final r = validarBorrador(texto, 'Motivo: tos. Niega fiebre.');
    expect(r['motivo_consulta'], ausente);
    expect(r['enfermedad_actual'], ausente);
    expect(r['plan_sugerido'], ausente);
    expect(r['dudas_o_faltantes'], contains('Revisar'));
  });

  test('sin sobrescritura, sin faltantes y sin cruzar historias', () async {
    SharedPreferences.setMockInitialValues({});
    final c = await abrirApp();
    final ctrl = c.read(historiaProvider.notifier);
    final base = c.read(historiaProvider);
    expect(
      ctrl.aplicarBorradorLocal(base, {'dudas_o_faltantes': 'algo'}),
      isFalse,
    );
    expect(
      ctrl.aplicarBorradorLocal(base, {'motivo_consulta': ausente}),
      isFalse,
    );
    expect(
      ctrl.aplicarBorradorLocal(base, {'motivo_consulta': 'texto'}),
      isTrue,
    );
    expect(
      ctrl.aplicarBorradorLocal(c.read(historiaProvider), {
        'motivo_consulta': 'otro',
      }),
      isFalse,
    );
    expect(c.read(historiaProvider).historia.motivoConsulta, 'texto');
    ctrl.limpiar();
    expect(
      ctrl.aplicarBorradorLocal(base, {'motivo_consulta': 'otro'}),
      isFalse,
    );
    expect(c.read(historiaProvider).historia.motivoConsulta, isEmpty);
  });

  testWidgets('incorpora solo la selección revisada', (tester) async {
    Map<String, String>? incorporado;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                incorporado = await showDialog<Map<String, String>>(
                  context: context,
                  builder: (_) => DialogoIA(
                    ocupados: const {'plan_sugerido'},
                    generar: (s) async => jsonEncode(valores),
                  ),
                );
              },
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), notas);
    await tester.tap(find.text('Elegir GGUF y redactar'));
    await tester.pumpAndSettle();
    expect(find.byType(CheckboxListTile), findsOneWidget);
    expect(incorporado, isNull);
    await tester.ensureVisible(find.byType(CheckboxListTile));
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Incorporar lo revisado'));
    await tester.pumpAndSettle();
    expect(incorporado, {'motivo_consulta': 'Dolor ficticio.'});
  });
}
