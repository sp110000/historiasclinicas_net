// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import '../config/config_ihce.dart';
import 'transporte.dart';

/// Navegador: no hay adaptador directo válido (ver [TransporteNoDisponible]).
TransporteIhce crearTransporte(ConfigIhce config) =>
    const TransporteNoDisponible();
