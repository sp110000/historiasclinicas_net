// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/telemedicina/pagina.dart';

void main() {
  final html = File('web/telemedicina.html').readAsStringSync();
  const completas = {
    'TELEMEDICINA_WHATSAPP': '+57 300 000 0000',
    'TELEMEDICINA_PRECIO': '50000',
    'TELEMEDICINA_MEDICO': 'Médico <Ficticio>, registro 000',
  };

  test('sin las tres variables válidas no se vende nada', () {
    for (final entorno in [
      <String, String>{},
      for (final k in completas.keys) {...completas, k: ''},
      {...completas, 'TELEMEDICINA_WHATSAPP': '3000000000'},
      {...completas, 'TELEMEDICINA_PRECIO': r'$50.000'},
    ]) {
      final p = paginaTelemedicina(html, entorno);
      expect(p, contains('Todavía no se pueden pedir consultas'));
      expect(p, isNot(contains('wa.me')));
      expect(p, isNot(contains('{{')));
      expect(p, isNot(contains('abierta')));
      expect(p, isNot(contains('preparacion-->')));
    }
  });

  test('abierta: precio, médico, enlace y ningún aviso de preparación', () {
    final p = paginaTelemedicina(html, completas);
    expect(p, contains(r'$50.000 COP por consulta'));
    expect(p, contains('Médico &lt;Ficticio&gt;, registro 000'));
    expect(p, contains('href="https://wa.me/573000000000?text=Hola'));
    expect(p, contains('Google Meet'));
    expect(p, contains('href="tel:123"'));
    expect(p, isNot(contains('en preparación')));
    expect(p, isNot(contains('Todavía no')));
    expect(p, isNot(contains('{{')));
    expect(p, isNot(contains('abierta-->')));
    expect(p, contains("default-src 'none'"));
    expect(p, isNot(matches(RegExp(r'<(form|input|button|script)\b'))));
  });
}
