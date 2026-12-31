// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

/// «Mis plantillas» en un archivo, para llevarlas a otro equipo o a un colega.
/// Solo viajan el nombre y las líneas de cada una: nunca lo escrito en notas.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'catalogo.dart';

const _tipo = 'historiasclinicas.net/plantillas';
const _version = 1;

/// Topes de un archivo ajeno: de sobra para uno real.
const maximoBytes = 4 * 1024 * 1024;
const maximoPlantillas = 500;

Uint8List exportarPlantillas(Iterable<Ficha> plantillas) => utf8.encode(
  const JsonEncoder.withIndent('  ').convert({
    'tipo': _tipo,
    'version': _version,
    'plantillas': [
      for (final f in plantillas) {'nombre': f.nombre, 'lineas': f.campos},
    ],
  }),
);

class ArchivoNoValido implements Exception {
  const ArchivoNoValido(this.mensaje);
  final String mensaje;
}

typedef Importacion = ({
  /// Las que se añadirían, ya con un nombre libre.
  List<Ficha> nuevas,

  /// Las que ya estaban, iguales.
  int repetidas,

  /// Las que no se pueden usar (sin nombre, sin casillas o demasiado largas).
  int descartadas,
});

/// Lee un archivo exportado. No reemplaza nada de [propias]: si el nombre ya
/// existe con otro contenido, la nueva recibe un número.
Importacion leerPlantillas(Uint8List bytes, List<Ficha> propias) {
  if (bytes.length > maximoBytes) {
    throw const ArchivoNoValido('El archivo es demasiado grande.');
  }
  final Object? json;
  try {
    json = jsonDecode(utf8.decode(bytes));
  } on FormatException {
    throw const ArchivoNoValido('El archivo no contiene plantillas.');
  }
  if (json is! Map || json['tipo'] != _tipo) {
    throw const ArchivoNoValido('El archivo no contiene plantillas.');
  }
  if (json['version'] != _version) {
    throw const ArchivoNoValido(
      'El archivo es de otra versión. Recarga la página para actualizar la aplicación e inténtalo de nuevo.',
    );
  }
  final lista = json['plantillas'];
  if (lista is! List || lista.length > maximoPlantillas) {
    throw const ArchivoNoValido(
      'El archivo no contiene plantillas o trae más de $maximoPlantillas.',
    );
  }

  final nuevas = <Ficha>[];
  final nombres = {
    for (final f in [...catalogo, ...propias]) normal(f.nombre),
  };
  var repetidas = 0, descartadas = 0;
  for (final x in lista) {
    final f = _leer(x);
    if (f == null) {
      descartadas++;
      continue;
    }
    final contenido = f.campos.join('\n');
    // Con las propias, también si se importó antes y quedó con número.
    if (propias.any(
          (p) =>
              p.campos.join('\n') == contenido &&
              _sinNumero(p.nombre) == _sinNumero(f.nombre),
        ) ||
        nuevas.any(
          (p) =>
              p.campos.join('\n') == contenido &&
              normal(p.nombre) == normal(f.nombre),
        )) {
      repetidas++;
      continue;
    }
    final nombre = _libre(f.nombre, nombres);
    nombres.add(normal(nombre));
    nuevas.add((nombre: nombre, area: personales, campos: f.campos));
  }
  return (nuevas: nuevas, repetidas: repetidas, descartadas: descartadas);
}

Ficha? _leer(Object? x) {
  if (x is! Map) return null;
  final nombre = x['nombre'], lineas = x['lineas'];
  if (nombre is! String || lineas is! List || lineas.any((l) => l is! String)) {
    return null;
  }
  return esquema(nombre.replaceAll(RegExp(r'\s+'), ' '), lineas.join('\n'));
}

final _numero = RegExp(r' \(\d+\)$');
String _sinNumero(String nombre) => normal(nombre.replaceFirst(_numero, ''));

String _libre(String nombre, Set<String> ocupados) {
  if (!ocupados.contains(normal(nombre))) return nombre;
  final base = nombre.replaceFirst(_numero, '');
  for (var i = 2; ; i++) {
    final fin = ' ($i)';
    final corto = base.length + fin.length > 80
        ? base.substring(0, 80 - fin.length).trimRight()
        : base;
    if (!ocupados.contains(normal('$corto$fin'))) return '$corto$fin';
  }
}
