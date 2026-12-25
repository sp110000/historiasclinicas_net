// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/telemedicina/pagina.dart';

void main() {
  final html = File('web/telemedicina.html').readAsStringSync();
  String pagina(String lista) =>
      paginaTelemedicina(html, leerProfesionales(lista).profesionales);

  test('sin ningún profesional válido no se vende nada', () {
    for (final lista in [
      '',
      ' \n ',
      'Ana Ficticia | Médica | 001 | 573000000001',
      'Ana Ficticia | Médica | | 573000000001 | 50000',
      'Ana Ficticia | Médica | 001 | 3000000001 | 50000',
      r'Ana Ficticia | Médica | 001 | 573000000001 | $50.000',
      'Ana Ficticia | Médica | 001 | 573000000001 | 0',
    ]) {
      final p = pagina(lista);
      expect(p, contains('Todavía no se pueden pedir consultas'));
      expect(p, isNot(contains('wa.me')));
      expect(p, isNot(contains('{{')));
      expect(p, isNot(contains('abierta')));
      expect(p, isNot(contains('preparacion-->')));
    }
  });

  test('varios: cada uno con su número, su precio y en orden', () {
    final p = pagina(
      'Ana Ficticia | Médica general | 001 | +57 300 000 0001 | 50000\r\n'
      '\n'
      'Luis <Ficticio> | Psicólogo | 002 | 573000000002 | 1080000\n',
    );
    final filas = RegExp(
      r'<li><div><h2>.*?</li>',
    ).allMatches(p).map((m) => m[0]!).toList();
    expect(filas, hasLength(2));
    expect(filas[0], contains('Ana Ficticia</h2>'));
    expect(filas[0], contains(r'$50.000 COP'));
    expect(filas[0], contains('wa.me/573000000001?text=Hola'));
    expect(filas[0], contains('con%20Ana%20Ficticia'));
    expect(filas[0], isNot(contains('573000000002')));
    expect(filas[1], contains('Luis &lt;Ficticio&gt;</h2>'));
    expect(filas[1], contains('Psicólogo. Registro 002'));
    expect(filas[1], contains(r'$1.080.000 COP'));
    expect(filas[1], contains('wa.me/573000000002?text=Hola'));
  });

  test('abierta: ni avisos de preparación ni «médico» para todos', () {
    final p = pagina('Luis Ficticio | Psicólogo | 002 | 573000000002 | 80000');
    expect(p, contains('Google Meet'));
    expect(p, contains('te devuelve el dinero'));
    expect(p, contains('href="tel:123"'));
    for (final x in [
      'en preparación',
      'Todavía no',
      '{{',
      'abierta-->',
      'un médico',
      'el médico',
      'El médico',
    ]) {
      // La ilustración de portada sí muestra un médico.
      final texto = p.replaceAll(RegExp(r'<svg.*?</svg>', dotAll: true), '');
      expect(texto, isNot(contains(x)), reason: x);
    }
    expect(p, contains("default-src 'none'"));
    expect(p, isNot(matches(RegExp(r'<(form|input|button|script)\b'))));
  });

  test('una línea mala no se publica, se avisa y no tumba a las demás', () {
    final r = leerProfesionales(
      'Ana Ficticia | Médica | 001 | 573000000001 | 50000\n'
      'Mal escrito\n'
      'Luis Ficticio | Psicólogo | 002 | 573000000002 | 80000',
    );
    expect(r.profesionales, hasLength(2));
    expect(r.errores, [2]);
  });
}
