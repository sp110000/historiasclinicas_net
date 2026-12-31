// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// Iconos del menú y de la tienda, dibujados en código para que se muevan por
// partes. Cada uno hace un gesto corto y descansa; en reposo es un icono de
// línea normal.
import 'dart:math' as math;

import 'package:flutter/material.dart';

enum DibujoIcono {
  inicio,
  agenda,
  pacientes,
  historia,
  imagenes,
  procedimientos,
  caja,
  inventario,
  telemedicina,
  academia,
  calculadoras,
  sello,
  tienda,
  plantillas,
  ajustes,
}

/// Lo que dura un gesto y cada cuánto se repite.
const _gesto = Duration(milliseconds: 1500);
const _ciclo = Duration(milliseconds: 9000);

/// Llama a [construir] con el avance del gesto: 0 en reposo, y de 0 a 1
/// mientras se mueve. [turno] escalona los iconos para que no se muevan todos
/// a la vez; al poner el puntero ([encima]) el gesto empieza enseguida.
///
/// Con «reducir movimiento» y en las pruebas (una animación infinita dejaría
/// colgado `pumpAndSettle`) queda quieto.
class Gesto extends StatefulWidget {
  const Gesto({
    super.key,
    required this.construir,
    this.turno = 0,
    this.encima = false,
  });

  final Widget Function(double avance) construir;
  final int turno;
  final bool encima;

  @override
  State<Gesto> createState() => _GestoState();
}

class _GestoState extends State<Gesto> with TickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: _ciclo);
  late final _puntero = AnimationController(vsync: this, duration: _gesto);
  bool _animar = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animar =
        WidgetsBinding.instance is WidgetsFlutterBinding &&
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (_animar) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c
        ..stop()
        ..value = 0;
      _puntero
        ..stop()
        ..value = 0;
    }
  }

  @override
  void didUpdateWidget(Gesto old) {
    super.didUpdateWidget(old);
    if (_animar && widget.encima && !old.encima && !_puntero.isAnimating) {
      _puntero.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    _puntero.dispose();
    super.dispose();
  }

  double get _avance {
    if (!_animar) return 0;
    if (_puntero.isAnimating) return _puntero.value;
    final ms =
        _c.value * _ciclo.inMilliseconds - 400 - (widget.turno % 16) * 420;
    final p = ms / _gesto.inMilliseconds;
    return p <= 0 || p >= 1 ? 0 : p;
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: AnimatedBuilder(
      animation: Listenable.merge([_c, _puntero]),
      builder: (_, _) => widget.construir(_avance),
    ),
  );
}

class IconoAnimado extends StatelessWidget {
  const IconoAnimado(
    this.dibujo, {
    super.key,
    required this.color,
    this.size = 24,
    this.activo = false,
    this.encima = false,
  });

  final DibujoIcono dibujo;
  final Color color;
  final double size;
  final bool activo;
  final bool encima;

  @override
  Widget build(BuildContext context) => Gesto(
    turno: dibujo.index,
    encima: encima,
    construir: (p) => CustomPaint(
      size: Size.square(size),
      painter: PintorIcono(dibujo, color, p, activo: activo),
    ),
  );
}

/// Dibuja [dibujo] en una rejilla de 24 × 24, en el instante [p] del gesto.
class PintorIcono extends CustomPainter {
  const PintorIcono(this.dibujo, this.color, this.p, {this.activo = false});

  final DibujoIcono dibujo;
  final Color color;
  final double p;
  final bool activo;

  /// Sube y baja una vez: 0 → 1 → 0.
  double get _pulso => math.sin(math.pi * p);

  /// Vaivén que se apaga: empieza y termina en 0.
  double get _vaiven => math.sin(4 * math.pi * p) * (1 - p);

  /// Aparición de la pieza [i] de [n]. En reposo está completa.
  double _aparece(int i, int n) {
    if (p == 0) return 1;
    final x = (p * 1.25 * n - i).clamp(0.0, 1.0);
    return x * x * (3 - 2 * x);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final trazo = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final relleno = Paint()..color = color;
    final fondo = Paint()..color = color.withValues(alpha: activo ? .22 : 0);

    void linea(double a, double b, double c, double d) =>
        canvas.drawLine(Offset(a, b), Offset(c, d), trazo);
    void caja(double l, double t, double r, double b, double radio) {
      final f = RRect.fromLTRBR(l, t, r, b, Radius.circular(radio));
      canvas
        ..drawRRect(f, fondo)
        ..drawRRect(f, trazo);
    }

    void forma(Path f) => canvas
      ..drawPath(f, fondo)
      ..drawPath(f, trazo);

    switch (dibujo) {
      case DibujoIcono.inicio:
        // La puerta se abre.
        forma(
          Path()
            ..moveTo(5, 10)
            ..lineTo(5, 20)
            ..lineTo(19, 20)
            ..lineTo(19, 10),
        );
        final techo = -1.6 * _pulso;
        canvas.drawPath(
          Path()
            ..moveTo(2.5, 12 + techo)
            ..lineTo(12, 3.6 + techo)
            ..lineTo(21.5, 12 + techo),
          trazo,
        );
        final hoja = 14.2 - 3 * _pulso;
        canvas.drawPath(
          Path()
            ..moveTo(9.8, 20)
            ..lineTo(9.8, 14)
            ..lineTo(hoja, 14 + 1.4 * _pulso)
            ..lineTo(hoja, 20 + .8 * _pulso),
          trazo,
        );
      case DibujoIcono.agenda:
        // Los días se van marcando.
        caja(3.5, 5, 20.5, 21, 2);
        linea(3.5, 9.6, 20.5, 9.6);
        linea(8, 2.8, 8, 5);
        linea(16, 2.8, 16, 5);
        for (var i = 0; i < 6; i++) {
          canvas.drawCircle(
            Offset(8 + (i % 3) * 4, 13.2 + (i ~/ 3) * 4),
            1.15 * _aparece(i, 6),
            relleno,
          );
        }
      case DibujoIcono.pacientes:
        // El de atrás se asoma y el de adelante saluda.
        final lado = 1.6 * _pulso;
        canvas
          ..drawArc(
            Rect.fromCircle(center: Offset(15.6 + lado, 8), radius: 3),
            -math.pi / 2,
            math.pi,
            false,
            trazo,
          )
          ..drawPath(
            Path()
              ..moveTo(17.6 + lado, 14.2)
              ..quadraticBezierTo(21 + lado, 15.2, 21 + lado, 19),
            trazo,
          );
        canvas.drawCircle(Offset(9 + _vaiven, 8 - _pulso), 3.2, fondo);
        canvas.drawCircle(Offset(9 + _vaiven, 8 - _pulso), 3.2, trazo);
        forma(
          Path()
            ..moveTo(2.8, 19)
            ..cubicTo(2.8, 12.6, 15.2, 12.6, 15.2, 19)
            ..close(),
        );
      case DibujoIcono.historia || DibujoIcono.plantillas:
        if (dibujo == DibujoIcono.plantillas && p > 0) {
          // De la hoja sale una copia.
          canvas.drawPath(
            _hoja.shift(Offset(3.2 * _pulso, -2 * _pulso)),
            Paint()
              ..color = color.withValues(alpha: .45 * _pulso)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.6
              ..strokeJoin = StrokeJoin.round,
          );
        }
        forma(_hoja);
        canvas.drawPath(
          Path()
            ..moveTo(13.6, 3)
            ..lineTo(13.6, 8.4)
            ..lineTo(19, 8.4),
          trazo,
        );
        // Los renglones se escriben.
        for (final (i, fin) in const [(0, 15.6), (1, 13.2)]) {
          final a = _aparece(i, 2);
          if (a > 0) {
            linea(8.4, 12.8 + i * 4, 8.4 + (fin - 8.4) * a, 12.8 + i * 4);
          }
        }
      case DibujoIcono.imagenes:
        // Sale el sol detrás de la montaña.
        caja(3.5, 4, 20.5, 20, 2);
        final sube = p == 0 ? 1.0 : _aparece(0, 1);
        canvas
          ..save()
          ..clipRect(const Rect.fromLTRB(4.4, 4.9, 19.6, 16.8))
          ..drawCircle(Offset(8.4, 19 - 10.4 * sube), 1.7, relleno)
          ..restore()
          ..drawPath(
            Path()
              ..moveTo(6.2, 17)
              ..lineTo(9.6, 12.8)
              ..lineTo(11.8, 15.2)
              ..lineTo(14.8, 11)
              ..lineTo(18, 17)
              ..close(),
            trazo..strokeWidth = 1.5,
          );
      case DibujoIcono.procedimientos:
        // La campana late.
        canvas
          ..drawPath(
            Path()
              ..moveTo(5.5, 3)
              ..lineTo(3.5, 3)
              ..lineTo(3.5, 8)
              ..arcToPoint(
                const Offset(13.5, 8),
                radius: const Radius.circular(5),
                clockwise: false,
              )
              ..lineTo(13.5, 3)
              ..lineTo(11.5, 3)
              ..moveTo(8.5, 13)
              ..lineTo(8.5, 16)
              ..arcToPoint(
                const Offset(19.5, 16),
                radius: const Radius.circular(5.5),
                clockwise: false,
              )
              ..lineTo(19.5, 13.5),
            trazo,
          )
          ..drawCircle(const Offset(19.5, 11), 2.3, fondo)
          ..drawCircle(const Offset(19.5, 11), 2.3, trazo);
        if (p > 0) {
          for (final d in const [0.0, .5]) {
            final q = (p * 1.6 - d).clamp(0.0, 1.0);
            if (q == 0 || q == 1) continue;
            canvas.drawCircle(
              const Offset(19.5, 11),
              2.3 + 3.6 * q,
              Paint()
                ..color = color.withValues(alpha: .7 * (1 - q))
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.3,
            );
          }
        }
      case DibujoIcono.caja:
        // Sale el recibo.
        final papel = 3.6 * (p == 0 ? 1 : _aparece(0, 1));
        canvas
          ..save()
          ..clipRect(const Rect.fromLTRB(0, 0, 24, 10.6))
          ..drawRect(Rect.fromLTRB(7.5, 7.4 - papel, 16.5, 14), trazo);
        linea(10, 10.6 - papel, 14, 10.6 - papel);
        canvas.restore();
        caja(3, 10.6, 21, 20.5, 2);
        for (var i = 0; i < 3; i++) {
          canvas.drawCircle(
            Offset(8 + i * 4, 14),
            1 + .5 * math.max(0, math.sin(3 * math.pi * p - i * 1.05)) * _pulso,
            relleno,
          );
        }
        linea(8, 17.4, 16, 17.4);
      case DibujoIcono.inventario:
        // La tapa se levanta.
        forma(
          Path()
            ..moveTo(4.6, 9)
            ..lineTo(4.6, 20.5)
            ..lineTo(19.4, 20.5)
            ..lineTo(19.4, 9),
        );
        linea(9.8, 13, 14.2, 13);
        canvas
          ..save()
          ..translate(3, 9)
          ..rotate(-.36 * _pulso);
        caja(0, -5.2, 18, 0, 1.2);
        canvas.restore();
      case DibujoIcono.telemedicina:
        // La cruz late y la cámara se mueve apenas.
        canvas
          ..drawRRect(
            RRect.fromLTRBR(1.5, 5, 16, 19, const Radius.circular(3)),
            trazo..strokeWidth = 2,
          )
          ..drawPath(
            Path()
              ..moveTo(16, 10.5)
              ..lineTo(22.5, 7 - _pulso)
              ..lineTo(22.5, 17 + _pulso)
              ..lineTo(16, 13.5),
            trazo,
          );
        final brazo = 3 * (1 + .38 * math.sin(4 * math.pi * p) * _pulso);
        linea(8.75, 12 - brazo, 8.75, 12 + brazo);
        linea(8.75 - brazo, 12, 8.75 + brazo, 12);
      case DibujoIcono.academia:
        // La borla se balancea.
        final alto = -1.2 * _pulso;
        canvas
          ..drawPath(
            Path()
              ..moveTo(6, 12)
              ..lineTo(6, 16.6)
              ..quadraticBezierTo(12, 21.6, 18, 16.6)
              ..lineTo(18, 12),
            trazo,
          )
          ..drawPath(
            Path()
              ..moveTo(1.8, 9 + alto)
              ..lineTo(12, 3.6 + alto)
              ..lineTo(22.2, 9 + alto)
              ..lineTo(12, 14.4 + alto)
              ..close(),
            trazo,
          )
          ..save()
          ..translate(22.2, 9 + alto)
          ..rotate(.6 * _vaiven);
        linea(0, 0, 0, 7);
        canvas
          ..drawCircle(const Offset(0, 8), 1.2, relleno)
          ..restore();
      case DibujoIcono.calculadoras:
        // Las teclas se pulsan una por una.
        caja(3.5, 3.5, 20.5, 20.5, 2);
        for (var i = 0; i < 4; i++) {
          final fase = (p * 5 - i).clamp(0.0, 1.0);
          canvas
            ..save()
            ..translate(8.4 + (i % 2) * 7.2, 8.4 + (i ~/ 2) * 7.2)
            ..scale(1 + .45 * math.sin(math.pi * fase));
          trazo.strokeWidth = 1.5;
          switch (i) {
            case 0:
              linea(-2, 0, 2, 0);
            case 1:
              linea(-1.5, -1.5, 1.5, 1.5);
              linea(1.5, -1.5, -1.5, 1.5);
            case 2:
              linea(-2, 0, 2, 0);
              linea(0, -2, 0, 2);
            case _:
              linea(-2, -1.1, 2, -1.1);
              linea(-2, 1.1, 2, 1.1);
          }
          canvas.restore();
        }
      case DibujoIcono.sello:
        _sello(canvas);
      case DibujoIcono.tienda:
        // El toldo ondea.
        canvas.drawPath(
          Path()
            ..moveTo(5, 12)
            ..lineTo(5, 20.5)
            ..lineTo(19, 20.5)
            ..lineTo(19, 12),
          trazo,
        );
        final toldo = Path()
          ..moveTo(2.8, 9.4)
          ..lineTo(5, 3.6)
          ..lineTo(19, 3.6)
          ..lineTo(21.2, 9.4);
        for (var i = 3; i >= 0; i--) {
          final x = 2.8 + i * 4.6;
          final caida = 5 + 2.2 * math.sin(4 * math.pi * p + i * 1.3) * _pulso;
          toldo.quadraticBezierTo(x + 2.3, 9.4 + caida, x, 9.4);
        }
        forma(toldo);
        linea(9.6, 16.4, 14.4, 16.4);
      case DibujoIcono.ajustes:
        // El engranaje gira un cuarto de vuelta (los dientes coinciden).
        final giro = p * p * (3 - 2 * p) * math.pi / 2;
        canvas
          ..translate(12, 12)
          ..rotate(giro);
        final rueda = Path();
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          for (final (d, r) in const [
            (-.27, 6.6),
            (-.17, 9.2),
            (.17, 9.2),
            (.27, 6.6),
          ]) {
            final x = r * math.cos(a + d);
            final y = r * math.sin(a + d);
            i == 0 && d == -.27 ? rueda.moveTo(x, y) : rueda.lineTo(x, y);
          }
        }
        forma(rueda..close());
        canvas.drawCircle(Offset.zero, 2.8, trazo);
    }
    canvas.restore();
  }

  static final _hoja = Path()
    ..moveTo(13.6, 3)
    ..lineTo(6.6, 3)
    ..quadraticBezierTo(5, 3, 5, 4.6)
    ..lineTo(5, 19.4)
    ..quadraticBezierTo(5, 21, 6.6, 21)
    ..lineTo(17.4, 21)
    ..quadraticBezierTo(19, 21, 19, 19.4)
    ..lineTo(19, 8.4)
    ..close();

  /// El logo de Sello, con el mismo trazado que usa sello.historiasclinicas.net
  /// (rejilla de 48). La marca se firma sobre el documento.
  void _sello(Canvas canvas) {
    const tinta = Color(0xFF102943);
    canvas.scale(.5);
    final trazo = Paint()
      ..color = tinta
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      Path()
        ..moveTo(9, 37)
        ..lineTo(9, 6)
        ..lineTo(29, 6)
        ..lineTo(39, 16)
        ..lineTo(39, 38)
        ..lineTo(25, 38)
        ..moveTo(29, 6)
        ..lineTo(29, 16)
        ..lineTo(39, 16),
      trazo,
    );
    final naranja = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final marca = Path()
      ..moveTo(13, 25)
      ..lineTo(20, 32)
      ..lineTo(40, 13);
    final firma = _aparece(0, 2);
    if (firma == 1) {
      canvas.drawPath(marca, naranja);
    } else if (firma > 0) {
      final m = marca.computeMetrics().first;
      canvas.drawPath(m.extractPath(0, m.length * firma), naranja);
    }
    final base = _aparece(1, 2);
    if (base > 0) {
      canvas.drawLine(const Offset(5, 41), Offset(5 + 14 * base, 41), naranja);
    }
  }

  @override
  bool shouldRepaint(PintorIcono old) =>
      old.p != p ||
      old.color != color ||
      old.dibujo != dibujo ||
      old.activo != activo;
}
