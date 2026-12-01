// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:web/web.dart' as web;

Stream<void> conexionRecuperada() =>
    web.EventStreamProviders.onlineEvent.forTarget(web.window).map((_) {});
