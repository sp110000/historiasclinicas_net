import 'package:flutter/material.dart';

/// Logotipo de Vierordt: una «V» de trazo contrastado (asta izquierda gruesa,
/// derecha fina, como en las tipografías con serifa), del tamaño y el color de
/// un icono: hereda el `IconTheme`, así que se ve igual que sus vecinos en el
/// riel, la barra y el menú (también seleccionado o deshabilitado).
class LogoVierordt extends StatelessWidget {
  const LogoVierordt({super.key, this.size});

  final double? size;

  @override
  Widget build(BuildContext context) {
    final tema = IconTheme.of(context);
    final lado = size ?? tema.size ?? 24;
    final color = tema.color ?? Theme.of(context).colorScheme.onSurface;
    return Semantics(
      label: 'Vierordt',
      child: SizedBox.square(
        dimension: lado,
        child: CustomPaint(painter: _PintorV(color)),
      ),
    );
  }
}

class _PintorV extends CustomPainter {
  const _PintorV(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final p = Paint()
      ..color = color
      ..isAntiAlias = true;

    // Asta izquierda (gruesa) y derecha (fina), que se unen en el vértice.
    final izquierda = Path()
      ..moveTo(0.14 * s, 0.15 * s)
      ..lineTo(0.36 * s, 0.15 * s)
      ..lineTo(0.555 * s, 0.745 * s)
      ..lineTo(0.50 * s, 0.88 * s)
      ..close();
    final derecha = Path()
      ..moveTo(0.50 * s, 0.88 * s)
      ..lineTo(0.79 * s, 0.15 * s)
      ..lineTo(0.865 * s, 0.15 * s)
      ..lineTo(0.545 * s, 0.88 * s)
      ..close();
    canvas
      ..drawPath(izquierda, p)
      ..drawPath(derecha, p);

    // Serifas finas sobre cada asta.
    final serifa = Paint()
      ..color = color
      ..strokeWidth = 0.045 * s
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(Offset(0.08 * s, 0.15 * s), Offset(0.42 * s, 0.15 * s), serifa)
      ..drawLine(
        Offset(0.71 * s, 0.15 * s),
        Offset(0.92 * s, 0.15 * s),
        serifa,
      );
  }

  @override
  bool shouldRepaint(_PintorV old) => old.color != color;
}
