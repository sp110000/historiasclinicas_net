// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:flutter/material.dart';

import '../../../app/tema.dart';
import '../../../core/widgets/marca.dart';
import '../television/tarjeta_tv.dart';

/// Marco de la entrada (token, frase y desbloqueo): la marca arriba, el
/// escudo, el título y el corazón grabado de fondo a la derecha.
class MarcoAcceso extends StatelessWidget {
  const MarcoAcceso({
    super.key,
    required this.children,
    this.conTitulo = true,
    this.lateral,
  });

  final List<Widget> children;
  final bool conTitulo;

  /// Arriba a la derecha si hay ancho; si no, debajo de todo.
  final TarjetaTv? lateral;

  static const _anchoLateral = 281.0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColoresMarca.fondo,
      body: LayoutBuilder(
        builder: (context, c) {
          final movil = c.maxWidth < 700;
          final bajo = c.maxHeight < 760;
          final alLado = lateral != null && c.maxWidth >= 1000;
          final corazon = Image.asset(
            'assets/acceso/corazon.png',
            width: 168,
            filterQuality: FilterQuality.medium,
            excludeFromSemantics: true,
          );
          return Stack(
            children: [
              if (c.maxWidth >= 1000 && !alLado)
                Positioned(right: 6, top: c.maxHeight * 0.42, child: corazon),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!movil) ...[
                    const Padding(
                      padding: EdgeInsets.fromLTRB(32, 13, 32, 12),
                      child: NombreMarca(
                        tamano: 20,
                        sufijo: ' · Consultorio',
                        conLogo: false,
                      ),
                    ),
                    const Divider(
                      height: 1,
                      indent: 22,
                      endIndent: 22,
                      color: ColoresMarca.bordeCampo,
                    ),
                  ],
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        movil ? 12 : 24,
                        bajo ? 16 : 30,
                        // Hasta ese ancho, centrado quedaría bajo la tarjeta.
                        alLado && c.maxWidth < 1270
                            ? _anchoLateral + 48
                            : movil
                            ? 12
                            : 24,
                        24,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 612),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (conTitulo) ...[
                                Center(
                                  child: CustomPaint(
                                    size: bajo
                                        ? const Size(92, 62)
                                        : const Size(122, 82),
                                    painter: const _PintorEscudo(),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                _titulo(movil),
                                const SizedBox(height: 6),
                                Text(
                                  'Registra consultas, evoluciones y fórmulas '
                                  'en un solo lugar.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: movil ? 15.5 : 22,
                                    height: 1.3,
                                    color: ColoresMarca.textoSuave,
                                  ),
                                ),
                                SizedBox(height: movil || bajo ? 20 : 30),
                              ],
                              ...children,
                              if (lateral != null && !alLado) ...[
                                const SizedBox(height: 24),
                                lateral!,
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (alLado)
                Positioned(
                  right: 24,
                  top: 84,
                  width: _anchoLateral,
                  // El corazón va debajo de la televisión, mida lo que mida.
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      lateral!,
                      const SizedBox(height: 32),
                      Align(alignment: Alignment.centerRight, child: corazon),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _titulo(bool movil) => Semantics(
    header: true,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        'Crea historias clínicas digitales',
        style: TextStyle(
          fontSize: movil ? 27 : 42,
          height: 1.15,
          fontWeight: FontWeight.w700,
          letterSpacing: movil ? -0.6 : -1.2,
          color: ColoresMarca.tinta,
        ),
      ),
    ),
  );
}

/// Escudo en tinta con un candado naranja sobre un óvalo durazno.
class _PintorEscudo extends CustomPainter {
  const _PintorEscudo();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 162, size.height / 109);
    canvas.drawOval(
      const Rect.fromLTWH(0, 48, 162, 60),
      Paint()..color = const Color(0xFFFFE6D6),
    );
    final escudo = Path()
      ..moveTo(81, 2)
      ..quadraticBezierTo(100, 13, 121, 14)
      ..lineTo(121, 50)
      ..cubicTo(121, 74, 104, 89, 81, 97)
      ..cubicTo(58, 89, 41, 74, 41, 50)
      ..lineTo(41, 14)
      ..quadraticBezierTo(62, 13, 81, 2)
      ..close();
    Paint trazo(Color c, double ancho) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = ancho
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawPath(escudo, Paint()..color = Colors.white)
      ..drawPath(escudo, trazo(ColoresMarca.tinta, 3))
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(65, 43, 32, 24),
          const Radius.circular(3),
        ),
        trazo(ColoresMarca.marca, 3.4),
      )
      ..drawPath(
        Path()
          ..moveTo(71, 43)
          ..lineTo(71, 36)
          ..arcToPoint(const Offset(91, 36), radius: const Radius.circular(10))
          ..lineTo(91, 43),
        trazo(ColoresMarca.marca, 3.4),
      );
  }

  @override
  bool shouldRepaint(_PintorEscudo old) => false;
}
