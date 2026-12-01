// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'almacen.dart';

/// Fuera del navegador (VM y pruebas), el almacén vive en memoria.
AlmacenConsultorio crearAlmacenDePlataforma() => AlmacenMemoria();
