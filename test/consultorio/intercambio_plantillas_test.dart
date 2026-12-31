import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:historiasclinicas_net/core/consultorio/notas/catalogo.dart';
import 'package:historiasclinicas_net/core/consultorio/notas/formatos.dart';
import 'package:historiasclinicas_net/core/consultorio/notas/intercambio.dart';

void main() {
  Ficha f(String nombre, String lineas) => esquema(nombre, lineas)!;
  Uint8List archivo(Object? plantillas, {Object? version = 1, Object? tipo}) =>
      utf8.encode(
        jsonEncode({
          'tipo': tipo ?? 'historiasclinicas.net/plantillas',
          'version': version,
          'plantillas': plantillas,
        }),
      );
  List<String> nombres(Importacion r) => [for (final x in r.nuevas) x.nombre];

  test('ida y vuelta de todos los formatos del catálogo, adaptados', () {
    final todas = [
      for (final (i, x) in catalogo.indexed)
        f('Propia $i', secciones(x, 0).join('\n')),
    ];
    final r = leerPlantillas(exportarPlantillas(todas), []);
    expect(r.nuevas, hasLength(catalogo.length));
    for (final (i, x) in r.nuevas.indexed) {
      expect(x.nombre, todas[i].nombre);
      expect(x.campos, todas[i].campos);
      expect(x.area, personales);
    }
    expect((r.repetidas, r.descartadas), (0, 0));
  });

  test('nunca reemplaza: número nuevo, y repetir el archivo no duplica', () {
    final propias = [f('Ensayo', 'A')];
    final bytes = exportarPlantillas([f('Ensayo', 'B'), f('Sutura', 'C')]);
    final r = leerPlantillas(bytes, propias);
    expect(nombres(r), ['Ensayo (2)', 'Sutura (2)']);
    final otra = leerPlantillas(bytes, [...r.nuevas, ...propias]);
    expect((otra.nuevas.length, otra.repetidas), (0, 2));
    // Dos propias iguales con distinto nombre viajan las dos.
    expect(
      nombres(
        leerPlantillas(exportarPlantillas([f('X', 'A'), f('X (2)', 'A')]), []),
      ),
      ['X', 'X (2)'],
    );
    // El número cabe en el límite del nombre.
    final largo = 'n' * 80;
    final n = nombres(
      leerPlantillas(exportarPlantillas([f(largo, 'B')]), [f(largo, 'A')]),
    ).single;
    expect(n.length, 80);
    expect(n, endsWith(' (2)'));
  });

  test('lo que no sirve se descarta sin perder lo demás', () {
    final r = leerPlantillas(
      archivo([
        {
          'nombre': 'Buena',
          'lineas': ['Campo'],
        },
        {
          'nombre': '',
          'lineas': ['Campo'],
        },
        {'nombre': 'Sin líneas', 'lineas': <String>[]},
        {
          'nombre': 'Repite',
          'lineas': ['Campo', 'campo'],
        },
        {
          'nombre': 'Larga',
          'lineas': ['x' * (maximoLargo + 1)],
        },
        {
          'nombre': 'Mala',
          'lineas': [1],
        },
        {
          'nombre': 7,
          'lineas': ['Campo'],
        },
        'texto',
        null,
      ]),
      [],
    );
    expect(nombres(r), ['Buena']);
    expect(r.descartadas, 8);
  });

  test('un archivo ajeno se rechaza con un mensaje', () {
    for (final b in [
      Uint8List(0),
      Uint8List.fromList([0xff, 0xfe, 0x00]),
      utf8.encode('[]'),
      utf8.encode('no es json'),
      archivo([], tipo: 'otra cosa'),
      archivo([], version: 2),
      archivo('texto'),
      archivo(List.filled(maximoPlantillas + 1, null)),
      Uint8List(maximoBytes + 1),
    ]) {
      expect(() => leerPlantillas(b, []), throwsA(isA<ArchivoNoValido>()));
    }
  });
}
