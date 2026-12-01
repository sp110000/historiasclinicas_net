// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:web/web.dart' as web;

bool get vierordtDisponible => true;

/// Ruta relativa: se resuelve contra el `<base href>` del sitio, así que vale
/// con el dominio propio (`/vierordt/`) y sin él (`/historiasclinicas_net/vierordt/`).
/// `noopener`: la pestaña nueva no puede acceder a esta (ni a sus datos).
void abrirVierordt() {
  final url = Uri.base.resolve('vierordt/').toString();
  web.window.open(url, '_blank', 'noopener');
}

/// Abre [url] (una descarga o una página externa) en una pestaña nueva, sin
/// darle acceso a esta (`noopener`).
void abrirEnlace(String url) {
  web.window.open(url, '_blank', 'noopener');
}
