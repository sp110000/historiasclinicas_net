// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
import 'dart:math' as math;

import 'package:flutter/material.dart';

class LogoVierordt extends StatefulWidget {
  const LogoVierordt({super.key, this.size, this.animate = true});

  final double? size;

  final bool animate;

  @override
  State<LogoVierordt> createState() => _LogoVierordtState();
}

class _LogoVierordtState extends State<LogoVierordt>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 13),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(LogoVierordt old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final animar =
        widget.animate &&
        WidgetsBinding.instance is WidgetsFlutterBinding &&
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (animar) {
      if (!_c.isAnimating) _c.repeat();
    } else if (_c.isAnimating || _c.value != 0) {
      _c
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lado = widget.size ?? IconTheme.of(context).size ?? 24;
    return Semantics(
      label: 'Intelligence',
      image: true,
      child: RepaintBoundary(
        child: CustomPaint(size: Size.square(lado), painter: _Rostro(_c)),
      ),
    );
  }
}

class _Rostro extends CustomPainter {
  _Rostro(this.ciclo) : super(repaint: ciclo);
  final Animation<double> ciclo;

  @override
  void paint(Canvas canvas, Size size) {
    final t = ciclo.value * 13;
    double paso(double x) => .5 - .5 * math.cos(math.pi * x.clamp(0, 1));
    double gesto(double a, double b) => paso((t - a) * 3) * paso((b - t) * 3);
    final escucha = gesto(2, 5);
    final piensa = gesto(5, 8);
    final habla = gesto(8, 11);
    final sonrisa = gesto(11, 12.75);
    final tinta = Paint()..color = const Color(0xFFFF6A13);
    void barra(double x, double y, double w, double h, double r, Paint p) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(x, y), width: w, height: h),
          Radius.circular(r),
        ),
        p,
      );
    }

    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(size.shortestSide / 852);
    barra(0, 0, 852, 664, 110, tinta);
    barra(0, 0, 754, 566, 72, Paint()..color = const Color(0xFF0B0B0B));
    if (size.shortestSide <= 36) canvas.scale(1.23);
    canvas.translate(
      0,
      3 * math.sin(t * 2 * math.pi / 3.25) +
          escucha * 4 * math.sin(9 * t) +
          habla * 4 * math.sin(12 * t),
    );
    canvas.rotate(-.095 * escucha + .042 * piensa);
    final x =
        escucha * 24 +
        piensa * (34 - 65 * paso((t - 6.45) * 3)) +
        14 * gesto(.44, 1.2);
    final y = -31.0 * piensa - 6 * escucha;
    var apertura = 1.0;
    for (final instante in const [1.22, 1.53, 4.96, 7.94, 10.97, 12.57]) {
      final d = (t - instante) / .068;
      apertura -= .91 * math.exp(-d * d);
    }
    for (final i in const [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(
        i * 102 + x * .65,
        -93 +
            y * .6 +
            4 * i -
            17 * escucha -
            14 * piensa * i -
            8 * habla * math.sin(7 * t + i) -
            12 * sonrisa,
      );
      canvas.rotate(i < 0 ? -.18 + .13 * escucha : .04 * escucha);
      barra(0, 0, 109, 35, 17.5, tinta);
      canvas.restore();
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(i * 99 + x, 18 + y),
          width: 82,
          height: 2 * apertura * (62 + 8 * escucha - 9 * piensa),
        ),
        tinta,
      );
    }
    if (escucha > 0) {
      for (var i = -3; i <= 3; i++) {
        barra(
          10.0 + i * 14,
          90,
          9 * escucha,
          escucha * (11 + (4 - i.abs()) * (6 + 5 * math.sin(17 * t + i))),
          5,
          tinta,
        );
      }
    }
    if (piensa > 0) {
      for (var i = 0; i < 3; i++) {
        final d = piensa * (13 + 9 * math.sin(8 * t - i * 1.6));
        barra((i - 1) * 39.0, 163, d, d, d / 2, tinta);
      }
    }
    if (sonrisa > 0) {
      final borde = 89 - 10 * sonrisa;
      canvas.drawPath(
        Path()
          ..moveTo(-34, borde)
          ..quadraticBezierTo(0, 89 + 40 * sonrisa, 34, borde),
        tinta
          ..style = PaintingStyle.stroke
          ..strokeWidth = 24
          ..strokeCap = StrokeCap.round,
      );
    } else if (escucha < 1) {
      barra(
        x * .4,
        89,
        (65 + habla * 14 * math.cos(13 * t)) * (1 - escucha),
        (25 + habla * (22 + 19 * math.sin(19 * t) + 10 * math.cos(11 * t))) *
            (1 - escucha),
        32,
        tinta,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Rostro oldDelegate) => ciclo != oldDelegate.ciclo;
}
