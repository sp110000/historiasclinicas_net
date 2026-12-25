// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  const sitio = 'https://www.historiasclinicas.net/';
  String leer(String ruta) => File('web/$ruta').readAsStringSync();
  String descripcion(String html) => RegExp(
    '<meta name="description" content="([^"]*)">',
  ).firstMatch(html)!.group(1)!;

  test('la misma descripción en Google, al compartir y al instalar', () {
    final index = leer('index.html');
    final texto = descripcion(index);
    expect(texto.length, inInclusiveRange(120, 165));
    expect(descripcion(leer('conoce.html')), texto);
    expect(
      index,
      contains('<meta property="og:description" content="$texto">'),
    );
    expect((jsonDecode(leer('manifest.json')) as Map)['description'], texto);
    final titulo = RegExp('<title>([^<]*)').firstMatch(index)!.group(1)!;
    expect(index, contains('<meta property="og:title" content="$titulo">'));
    expect(File('lib/app/app.dart').readAsStringSync(), contains("'$titulo'"));
    final datos = RegExp(
      r'<script type="application/ld\+json">([\s\S]*?)</script>',
    ).firstMatch(index)!.group(1)!;
    final grafo = (jsonDecode(datos) as Map)['@graph'] as List;
    expect((grafo.first as Map)['description'], texto);
  });

  test('las páginas públicas se pueden indexar y están en el mapa', () {
    for (final (ruta, url) in [
      ('index.html', sitio),
      ('calculadoras/index.html', '${sitio}calculadoras/'),
      ('conoce.html', '${sitio}conoce.html'),
      ('telemedicina.html', '${sitio}telemedicina.html'),
    ]) {
      expect(leer(ruta), isNot(contains('noindex')));
      expect(leer(ruta), contains('<link rel="canonical" href="$url">'));
      expect(leer('sitemap.xml'), contains('<loc>$url</loc>'));
    }
    expect(leer('robots.txt'), contains('Sitemap: ${sitio}sitemap.xml'));
    expect(File('web/compartir.png').lengthSync(), lessThan(300 * 1024));
  });

  test('telemedicina: en preparación, urgencias y sin nada que reservar', () {
    final html = leer('telemedicina.html');
    expect(html, contains('Consulta con un médico desde donde estés'));
    expect(html, contains('en preparación'));
    expect(html, contains('href="tel:123"'));
    // Ni formularios ni código: solo enlaces de este sitio y el contacto.
    expect(html, contains("default-src 'none'"));
    expect(html, isNot(matches(RegExp(r'<(form|input|button|script)\b'))));
    expect(html, isNot(contains(r'$')));
    expect(leer('conoce.html'), contains('href="telemedicina.html"'));
  });
}
