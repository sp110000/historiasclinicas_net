// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// Logotipo de Vierordt: el diablo rojo con tridente sobre fondo negro
// (assets/vierordt/logo.png). Es el mismo icono de sp110000/vierordt:
// si cambias la imagen, cámbiala en los dos.

import 'package:flutter/material.dart';

class LogoVierordt extends StatelessWidget {
  const LogoVierordt({super.key, this.size, this.animate = false});

  /// Lado en píxeles; si falta, el del `IconTheme` (24 por defecto).
  final double? size;

  /// Se conserva por compatibilidad: el logo nuevo es una imagen fija.
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final lado = size ?? IconTheme.of(context).size ?? 24;
    return Semantics(
      label: 'Vierordt',
      image: true,
      child: Image.asset(
        'assets/vierordt/logo.png',
        width: lado,
        height: lado,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        excludeFromSemantics: true,
      ),
    );
  }
}
