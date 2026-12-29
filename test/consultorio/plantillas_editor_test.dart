import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:historiasclinicas_net/features/consultorio/plantillas_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Solo persiste el esquema y descartar limpia las respuestas', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await t.pumpWidget(const MaterialApp(home: PlantillasPage()));
    await t.pumpAndSettle();
    Future<void> tocar(String texto) async {
      await t.tap(find.text(texto));
      await t.pumpAndSettle();
    }

    await tocar('Crear plantilla personal');
    await t.enterText(find.byType(TextFormField).first, 'Ensayo local');
    await t.enterText(
      find.byType(TextFormField).last,
      'Primer campo\nSegundo campo',
    );
    await tocar('Guardar');
    await tocar('Ensayo local');
    await t.enterText(find.byType(TextFormField).first, 'Respuesta ficticia');
    await t.pumpAndSettle();
    final p = await SharedPreferences.getInstance();
    expect(p.getStringList(clavePropias), [
      '["Ensayo local","Primer campo","Segundo campo"]',
    ]);
    expect(p.getKeys(), {clavePropias});
    await t.tap(find.byTooltip('Cerrar y descartar'));
    await t.pumpAndSettle();
    await tocar('Descartar');
    await tocar('Ensayo local');
    expect(find.textContaining('Respuesta ficticia'), findsNothing);
    expect(find.text('Primer campo'), findsOneWidget);
  });
}
