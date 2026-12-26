// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:web/web.dart' as web;

bool get vierordtDisponible => true;

/// Vierordt vive en su propio subdominio: para el navegador es OTRO sitio, así
/// que no puede leer ni borrar el almacenamiento del consultorio.
/// `noopener`: la pestaña nueva tampoco puede acceder a esta.
const urlVierordt = 'https://intelligence.historiasclinicas.net/';

void abrirVierordt() {
  web.window.open(urlVierordt, '_blank', 'noopener');
}

/// Abre [url] (una descarga o una página externa) en una pestaña nueva, sin
/// darle acceso a esta (`noopener`).
void abrirEnlace(String url) {
  web.window.open(url, '_blank', 'noopener');
}
