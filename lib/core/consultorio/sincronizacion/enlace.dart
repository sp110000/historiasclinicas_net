// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
/// Lo que la sincronización necesita del navegador: la conexión directa entre
/// equipos, la cámara y la ventana de Google.
library;

import 'enlace_tipos.dart';

import 'enlace_stub.dart' if (dart.library.js_interop) 'enlace_web.dart' as p;

export 'enlace_tipos.dart';

EnlaceDirecto crearEnlaceDirecto() => p.crearEnlaceDirecto();

/// «Mac», «Computador Windows», «Tableta Android»…
String nombreDeEsteEquipo() => p.nombreDeEsteEquipo();

/// `false` solo si el navegador sabe que no hay red.
bool hayInternet() => p.hayInternet();
VentanaGoogle crearVentanaGoogle() => p.crearVentanaGoogle();
