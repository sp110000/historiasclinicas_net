// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'dart:typed_data';

import 'archivo.dart';

bool get puedeSobrescribirArchivos => false;

Future<ArchivoAbierto?> elegirPdf() async => null;

Future<ArchivoAbierto?> elegirImagen() async => null;

Future<ArchivoAbierto?> elegirJson() async => null;

Future<ArchivoAbierto?> elegirCatalogo() async => null;

Future<ArchivoAbierto?> elegirRespaldo() async => null;

Future<ArchivoAbierto?> elegirPaquete() async => null;

Future<DestinoGuardado?> prepararGuardado({
  required String nombreSugerido,
  ArchivoAbierto? sobrescribir,
  String descripcion = 'Historia clínica (PDF)',
}) async => DestinoGuardado(nombre: nombreSugerido);

Future<void> escribirArchivo(DestinoGuardado destino, Uint8List bytes) =>
    throw UnsupportedError('Guardar archivos solo está disponible en la web.');

void descargar(String nombre, Uint8List bytes, {required String tipo}) =>
    throw UnsupportedError(
      'Descargar archivos solo está disponible en la web.',
    );

void Function() escucharArchivosSoltados({
  required void Function(ArchivoAbierto archivo) alSoltar,
  required void Function(bool arrastrando) alArrastrar,
}) => () {};

Future<List<ArchivoAbierto>> elegirPdfs() async => const [];

void Function() escucharVariosSoltados({
  required void Function(List<ArchivoAbierto> archivos) alSoltar,
  required void Function(bool arrastrando) alArrastrar,
}) => () {};

Future<ArchivoAbierto?> elegirFoto({bool camara = true}) async => null;
