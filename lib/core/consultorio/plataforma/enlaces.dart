// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
/// Abrir un enlace externo (WhatsApp) en otra pestaña. En la VM (tests) no
/// hace nada.
library;

export 'enlaces_stub.dart' if (dart.library.js_interop) 'enlaces_web.dart';
