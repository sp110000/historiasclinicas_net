// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
/// Carpeta de respaldos automáticos (navegador) o nada (VM y pruebas).
library;

export 'carpeta_respaldo_stub.dart'
    if (dart.library.js_interop) 'carpeta_respaldo_web.dart';
