// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/pwa/telemedicina.dart';

void main() {
  const url = 'https://telemedicina.historiasclinicas.net';

  test('solo acepta direcciones https', () {
    expect(destinoTelemedicina(' $url '), url);
    for (final mala in ['', 'telemedicina', 'http://x.net', 'javascript:1']) {
      expect(destinoTelemedicina(mala), isNull);
    }
  });

  test('con dirección propia, nada dice que está en preparación', () {
    expect(mudanza(url), contains('content="0; url=$url"'));
    expect(mudanza(url), contains('<a href="$url">'));
    final conoce = conoceConDestino(
      File('web/conoce.html').readAsStringSync(),
      url,
    );
    expect(conoce, contains('<a href="$url">Ir a Telemedicina</a>'));
    expect(conoce, isNot(contains('en preparación')));
    expect(conoce, isNot(contains('telemedicina.html')));
  });
}
