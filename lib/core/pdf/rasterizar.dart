// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
/// Dibuja las páginas de un PDF como PNG: en la web con pdf.js (servido desde
/// el propio sitio, sin eval); en otras plataformas con `printing`.
library;

export 'rasterizar_otras.dart'
    if (dart.library.js_interop) 'rasterizar_web.dart';
