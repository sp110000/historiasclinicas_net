// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:web/web.dart' as web;

/// Abre [url] en otra pestaña, sin darle acceso a esta (`noopener`) ni
/// decirle de dónde viene (`noreferrer`).
void abrirEnlaceExterno(String url) {
  web.window.open(url, '_blank', 'noopener,noreferrer');
}

/// Ir a [url] en esta misma pestaña (el pago, que después vuelve aquí).
void irA(String url) => web.window.location.assign(url);

/// Falso solo si el navegador sabe que no hay red: salir así de la app
/// dejaría a la persona en la página de error del navegador.
bool hayConexion() => web.window.navigator.onLine;
