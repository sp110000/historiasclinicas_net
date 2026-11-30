import 'package:flutter/material.dart';

/// Logotipo de Vierordt: «Ai» del tamaño y el color de un icono. Hereda el
/// `IconTheme`, así que se ve igual que sus vecinos en el riel y el menú
/// (también seleccionado o deshabilitado).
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
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: lado,
        child: FittedBox(
          child: Padding(
            // Aire alrededor para igualar el peso visual de los iconos.
            padding: const EdgeInsets.symmetric(horizontal: 1),
            child: Text(
              'Ai',
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontFamily: 'InstrumentSans',
                fontWeight: FontWeight.w700,
                fontSize: lado,
                height: 1,
                letterSpacing: -0.04 * lado,
                color: color,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
