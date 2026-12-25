// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'dart:typed_data';

import 'automatico.dart';

/// Fuera del navegador no hay carpeta ni hoja de «Compartir».
CarpetaRespaldo crearCarpetaRespaldo() => const _SinCarpeta();
CarpetaRespaldo crearCarpetaEquipos() => const _SinCarpeta();

class _SinCarpeta implements CarpetaRespaldo {
  const _SinCarpeta();

  @override
  bool get disponible => false;
  @override
  bool get puedeCompartir => false;
  @override
  Future<String?> elegir() async => null;
  @override
  Future<String?> nombre() async => null;
  @override
  Future<PermisoCarpeta> permiso() async => PermisoCarpeta.sinCarpeta;
  @override
  Future<PermisoCarpeta> pedirPermiso() async => PermisoCarpeta.sinCarpeta;
  @override
  Future<void> olvidar() async {}
  @override
  Future<String> escribir(String nombre, List<int> bytes) =>
      throw UnsupportedError('Sin carpeta de respaldos');
  @override
  Future<List<String>> listar(String prefijo) async => const [];
  @override
  Future<void> borrar(String nombre) async {}
  @override
  Future<Uint8List?> leer(String nombre) async => null;
  @override
  Future<bool> compartir(String nombre, List<int> bytes) async => false;
}
