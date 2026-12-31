// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:historiasclinicas_net/features/consultorio/acceso/marco_acceso.dart';
import 'package:historiasclinicas_net/features/consultorio/television/canales.dart';
import 'package:historiasclinicas_net/features/consultorio/television/tarjeta_tv.dart';

import '../../tool/pwa/generar_service_worker.dart';

void main() {
  for (final ancho in [1500.0, 1031.0, 760.0, 320.0]) {
    testWidgets('no tapa el formulario ni se desborda a $ancho', (t) async {
      t.view
        ..physicalSize = Size(ancho, 800)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        const MaterialApp(
          home: MarcoAcceso(
            lateral: TarjetaTv(),
            children: [SizedBox(key: Key('formulario'), height: 200)],
          ),
        ),
      );
      await t.pumpAndSettle();
      final tv = t.getRect(find.byType(TarjetaTv));
      expect(
        tv.overlaps(t.getRect(find.byKey(const Key('formulario')))),
        false,
      );
      expect(
        tv.overlaps(t.getRect(find.text('Crea historias clínicas digitales'))),
        false,
      );
      await t.ensureVisible(find.text('Ver televisión en vivo'));
      await t.pumpAndSettle();
      await t.tap(find.text('Ver televisión en vivo'));
      await t.pump();
      // No se quita: solo se minimiza y se vuelve a abrir.
      final abierta = t.getSize(find.byType(TarjetaTv)).height;
      await t.ensureVisible(find.byTooltip('Minimizar y ver los canales'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Minimizar y ver los canales'));
      await t.pump();
      // Minimizada: la lista, un canal por fila (uno debajo del otro).
      final fila0 = t.getRect(find.byTooltip(canalesTv[0].nombre));
      final fila1 = t.getRect(find.byTooltip(canalesTv[1].nombre));
      expect(fila1.top, greaterThan(fila0.top));
      expect(fila0.height, greaterThanOrEqualTo(30));
      await t.ensureVisible(find.byTooltip(canalesTv[4].nombre));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip(canalesTv[4].nombre));
      await t.pump();
      expect(find.text(canalesTv[4].nombre), findsOneWidget);
      await t.ensureVisible(find.byTooltip('Minimizar y ver los canales'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Minimizar y ver los canales'));
      await t.pump();
      await t.ensureVisible(find.byTooltip('Abrir la televisión'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Abrir la televisión'));
      await t.pump();
      expect(t.getSize(find.byType(TarjetaTv)).height, abierta);
      expect(t.takeException(), isNull);
    });
  }

  test('el trackpad no amplía la página desde el marco', () {
    final tv = File('web/tv/tv.js').readAsStringSync();
    expect(tv, contains("['wheel', 'gesturestart', 'gesturechange']"));
    // Con `passive` el navegador ignora preventDefault y vuelve el fallo.
    expect(tv, contains('passive: false'));
  });

  test('aislada: la app no afloja su CSP ni la guarda sin conexión', () {
    final marco = File(
      'lib/features/consultorio/television/marco_tv_web.dart',
    ).readAsStringSync();
    expect(marco, contains("setAttribute('sandbox', 'allow-scripts')"));
    expect(excluido('tv/hls.js'), isTrue);
    final cabeceras = File('web/_headers').readAsStringSync();
    expect(cabeceras, isNot(contains('dwstream')));
    expect(cabeceras, isNot(contains('connect-src https:')));
    final canales = File('web/tv/canal.js').readAsStringSync();
    expect(canales, isNot(contains("'http://")));
    // Cada icono tiene su dirección, en el mismo orden.
    expect(
      [
        for (final m in RegExp(
          r"^    id: '(.+)',$",
          multiLine: true,
        ).allMatches(canales))
          m[1],
      ],
      [for (final c in canalesTv) c.id],
    );
    // El nombre blanco sobre el azul oscuro del botón es legible (WCAG AA).
    double contraste(Color a, Color b) {
      final la = a.computeLuminance();
      final lb = b.computeLuminance();
      final alto = la > lb ? la : lb;
      final bajo = la > lb ? lb : la;
      return (alto + 0.05) / (bajo + 0.05);
    }

    expect(
      contraste(const Color(0xFFFFFFFF), const Color(0xFF051A36)),
      greaterThan(4.5),
    );
  });
}
