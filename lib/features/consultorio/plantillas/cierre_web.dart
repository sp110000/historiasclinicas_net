// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// El navegador pregunta antes de cerrar o recargar la pestaña mientras
/// [hayBorrador]. Devuelve la función que deja de vigilar.
void Function() avisarAlCerrarPestana(bool Function() hayBorrador) {
  final alCerrar = ((web.Event e) {
    if (hayBorrador()) e.preventDefault();
  }).toJS;
  web.window.addEventListener('beforeunload', alCerrar);
  return () => web.window.removeEventListener('beforeunload', alCerrar);
}
