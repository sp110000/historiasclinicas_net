// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'dart:typed_data';

import 'package:printing/printing.dart';

Stream<Uint8List> rasterizarPdf(Uint8List pdf, double dpi) =>
    Printing.raster(pdf, dpi: dpi).asyncMap((p) => p.toPng());
