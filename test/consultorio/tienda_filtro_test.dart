import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:historiasclinicas_net/app/tema.dart';
import 'package:historiasclinicas_net/core/storage/preferencias.dart';
import 'package:historiasclinicas_net/features/consultorio/acceso/acceso_provider.dart';
import 'package:historiasclinicas_net/features/consultorio/descargas/tienda_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('el filtro seleccionado de la tienda se lee (AA)', (t) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    t.view.physicalSize = const Size(1280, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          preferenciasProvider.overrideWithValue(prefs),
          configAccesoProvider.overrideWithValue(null),
          tokenDeRegresoProvider.overrideWithValue(null),
        ],
        child: MaterialApp(
          theme: temaClaro(),
          home: const Scaffold(body: TiendaPage()),
        ),
      ),
    );
    await t.pumpAndSettle();

    final chip = find.widgetWithText(ChoiceChip, 'Todas');
    expect(t.widget<ChoiceChip>(chip).selected, isTrue);
    final letra = DefaultTextStyle.of(
      t.element(find.descendant(of: chip, matching: find.text('Todas'))),
    ).style.color!;
    final fondo =
        t.widget<ChoiceChip>(chip).selectedColor ??
        temaClaro().chipTheme.selectedColor!;
    final a = letra.computeLuminance();
    final b = fondo.computeLuminance();
    expect(
      (math.max(a, b) + .05) / (math.min(a, b) + .05),
      greaterThanOrEqualTo(4.5),
    );
  });
}
