// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
/// Comunicación con el service worker: en la web, los avisos reales; en los
/// tests, ninguno.
library;

export 'pwa_stub.dart' if (dart.library.js_interop) 'pwa_web.dart';
