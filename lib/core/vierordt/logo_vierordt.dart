// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:flutter/material.dart';

/// Ícono de Vierordt: el oso de anteojos (design/vierordt/logo), del tamaño
/// de un icono vecino (hereda el `IconTheme`).
class LogoVierordt extends StatelessWidget {
  const LogoVierordt({super.key, this.size});

  final double? size;

  @override
  Widget build(BuildContext context) {
    final lado = size ?? IconTheme.of(context).size ?? 24;
    return Semantics(
      label: 'Vierordt',
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(lado * 0.22),
        child: Image.asset(
          'assets/vierordt/icono.png',
          width: lado,
          height: lado,
          filterQuality: FilterQuality.medium,
        ),
      ),
    );
  }
}
