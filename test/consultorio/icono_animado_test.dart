import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:historiasclinicas_net/core/widgets/icono_animado.dart';
import 'package:historiasclinicas_net/features/consultorio/descargas/catalogo.dart';

void main() {
  testWidgets('todos los iconos se dibujan en todo el gesto', (t) async {
    for (final d in DibujoIcono.values) {
      for (final p in const [0.0, .01, .25, .5, .75, .99]) {
        await t.pumpWidget(
          CustomPaint(
            size: const Size.square(24),
            painter: PintorIcono(d, Colors.orange, p, activo: p > .5),
          ),
        );
        expect(t.takeException(), isNull, reason: '$d en $p');
      }
    }
  });

  testWidgets('Sello usa su logo y no un icono genérico', (t) async {
    await t.pumpWidget(
      MaterialApp(home: Center(child: logoAplicacion('sello/'))),
    );
    final icono = t.widget<IconoAnimado>(find.byType(IconoAnimado));
    expect(icono.dibujo, DibujoIcono.sello);
    expect(find.byType(Icon), findsNothing);
  });
}
