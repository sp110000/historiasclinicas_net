// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// Abre Vierordt (IA local, offline) en una pestaña nueva.
//
// Vierordt es una app aparte (github.com/sp110000/vierordt) que se publica
// dentro de este sitio, en `vierordt/` (ver .github/workflows/pages.yml). No
// comparte datos con el consultorio: nada de lo que hay aquí le llega.
export 'abrir_vierordt_stub.dart'
    if (dart.library.js_interop) 'abrir_vierordt_web.dart';
