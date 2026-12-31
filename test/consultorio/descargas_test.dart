// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:historiasclinicas_net/features/consultorio/descargas/catalogo.dart';
import 'package:historiasclinicas_net/features/consultorio/descargas/descargas_page.dart';

Future<void> _montar(
  WidgetTester t,
  Future<DatosVersion?> Function() cargar, {
  Size tamano = const Size(1400, 2400),
}) async {
  t.view.physicalSize = tamano;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(home: DescargasPage(cargar: cargar)));
  await t.pumpAndSettle();
}

void main() {
  test('lee release.json tal como lo escribe pages.yml', () {
    final d = DatosVersion.fromJson({
      'version': 'v1.3.1',
      'fecha': '2026-12-01T20:19:35Z',
      'tamanos': {'vierordt-windows-x64.zip': 34478819},
      'novedades': ['Uno', 'Dos'],
    });
    expect(d.version, '1.3.1');
    expect(formatoTamano(d.tamanos['vierordt-windows-x64.zip']!), '33 MB');
    expect(d.novedades, ['Uno', 'Dos']);
    expect(formatoFecha(DateTime(2026, 12, 1)), '1 dic 2026');
  });

  testWidgets('con datos: versión, tamaños y novedades', (t) async {
    await _montar(
      t,
      () async => DatosVersion(
        version: '1.3.1',
        fecha: DateTime(2026, 12, 1, 12),
        tamanos: const {
          'vierordt-android-arm64.apk': 100375082,
          'vierordt-windows-x64.zip': 34478819,
          'vierordt-linux-x64.tar.gz': 43290085,
        },
        novedades: const ['Botón para detener la voz'],
      ),
    );
    expect(find.text('1.3.1'), findsOneWidget);
    expect(find.text('1 dic 2026'), findsOneWidget);
    expect(find.textContaining('· 96 MB'), findsOneWidget);
    expect(find.textContaining('· 33 MB'), findsOneWidget);
    expect(find.text('Botón para detener la voz'), findsOneWidget);
    expect(find.text('Descargar'), findsNWidgets(3));
    expect(find.text('Abrir Lili'), findsOneWidget);
    expect(find.textContaining('Descomprime el ZIP'), findsOneWidget);
  });

  testWidgets('sin datos: nada inventado y en móvil no desborda', (t) async {
    await _montar(t, () async => null, tamano: const Size(390, 3200));
    expect(find.text('Versión'), findsNothing);
    expect(find.text('Novedades'), findsNothing);
    expect(find.textContaining('MB'), findsNothing);
    expect(t.takeException(), isNull);
  });

  test('Lili: nombre y dirección en el menú y la tienda', () {
    expect(aplicaciones['vierordt/']!.nombre, 'Lili');
    expect(
      direccionAplicacion('vierordt/'),
      'https://lili.historiasclinicas.net/',
    );
  });
}
