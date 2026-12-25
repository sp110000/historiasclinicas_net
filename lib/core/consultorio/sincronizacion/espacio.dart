// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
/// El lugar por donde los equipos se pasan los cambios: una carpeta (USB,
/// red local o la que sincroniza OneDrive o Drive) o el Google Drive del
/// médico. Solo ve archivos cifrados.
library;

import 'dart:typed_data';

abstract interface class EspacioCompartido {
  /// Distingue un espacio de otro en este equipo.
  String get id;

  /// Los nombres de los archivos de la sincronización.
  Future<List<String>> listar();

  /// `null` si ya no está.
  Future<Uint8List?> leer(String nombre);

  /// No debe dejar a la vista un archivo a medias.
  Future<void> escribir(String nombre, Uint8List bytes);

  Future<void> borrar(String nombre);
}

/// En memoria (pruebas).
class EspacioMemoria implements EspacioCompartido {
  EspacioMemoria([this.id = 'memoria']);

  @override
  final String id;
  final archivos = <String, Uint8List>{};

  @override
  Future<List<String>> listar() async => archivos.keys.toList();

  @override
  Future<Uint8List?> leer(String nombre) async => archivos[nombre];

  @override
  Future<void> escribir(String nombre, Uint8List bytes) async =>
      archivos[nombre] = Uint8List.fromList(bytes);

  @override
  Future<void> borrar(String nombre) async => archivos.remove(nombre);
}

bool esDeSincronizacion(String nombre) =>
    nombre == 'consultorio.json' || nombre.endsWith('.hcsinc');
