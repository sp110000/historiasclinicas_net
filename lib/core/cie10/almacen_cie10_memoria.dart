// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

String? _guardado;

Future<String?> leerCatalogoGuardado() async => _guardado;

Future<void> guardarCatalogo(String json) async => _guardado = json;

Future<void> borrarCatalogo() async => _guardado = null;
