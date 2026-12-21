// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'dart:js_interop';

import 'package:web/web.dart' as web;

// Coordenadas CSS relativas al viewport de diseño, igual que Flutter web.
// Durante el zoom manual dejamos al usuario controlar el desplazamiento.
double? get bordeVisible {
  final v = web.window.visualViewport;
  if (v == null || (v.scale - 1).abs() > 0.01) return null;
  return v.offsetTop + v.height;
}

void Function() observarViewport(void Function() actualizar) {
  final v = web.window.visualViewport;
  if (v == null) return () {};
  final cambio = ((web.Event _) => actualizar()).toJS;
  v.addEventListener('resize', cambio);
  v.addEventListener('scroll', cambio);
  return () {
    v.removeEventListener('resize', cambio);
    v.removeEventListener('scroll', cambio);
  };
}
