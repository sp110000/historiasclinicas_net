// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

bool hayInternetTv() => web.window.navigator.onLine;

/// `web/tv/` en un marco aislado: sin `allow-same-origin` no puede leer el
/// almacenamiento del consultorio, y su CSP es otra (docs/TELEVISION.md).
Widget marcoTv(String canal) => HtmlElementView.fromTagName(
  tagName: 'iframe',
  onElementCreated: (e) {
    final m = e as web.HTMLIFrameElement;
    m.title = 'Televisión en vivo';
    m.setAttribute('sandbox', 'allow-scripts');
    m.setAttribute('allow', 'autoplay *; fullscreen *; picture-in-picture *');
    m.setAttribute('allowfullscreen', '');
    m.style
      ..border = '0'
      ..width = '100%'
      ..height = '100%';
    m.src = 'tv/index.html#$canal';
  },
);

const _claveFav = 'hc.tv.favoritos';

/// Los canales favoritos, guardados en este origen (no es dato de pacientes
/// ni sale a la red). Vacío si nunca se guardó o si el navegador lo impide.
List<String> leerFavoritos() {
  try {
    final guardado = web.window.localStorage.getItem(_claveFav);
    if (guardado == null || guardado.isEmpty) return const [];
    return guardado.split(',').where((s) => s.isNotEmpty).toList();
  } catch (_) {
    return const [];
  }
}

void guardarFavoritos(List<String> ids) {
  try {
    web.window.localStorage.setItem(_claveFav, ids.join(','));
  } catch (_) {
    // Modo privado o sin permiso: los favoritos quedan solo en memoria.
  }
}
