// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../respaldo/automatico.dart';
import 'espacio.dart';

/// Una carpeta: la que sincroniza Drive u OneDrive en el computador, una de
/// la red local o una memoria USB.
class EspacioCarpeta implements EspacioCompartido {
  EspacioCarpeta(this._carpeta, String nombre) : id = 'carpeta:$nombre';

  final CarpetaRespaldo _carpeta;

  @override
  final String id;

  @override
  Future<List<String>> listar() async =>
      (await _carpeta.listar('')).where(esDeSincronizacion).toList();

  @override
  Future<Uint8List?> leer(String nombre) => _carpeta.leer(nombre);

  @override
  Future<void> escribir(String nombre, Uint8List bytes) async {
    final huella = await _carpeta.escribir(nombre, bytes);
    if (huella != sha256.convert(bytes).toString()) {
      throw StateError('Lo escrito en la carpeta no coincide al releerlo.');
    }
  }

  @override
  Future<void> borrar(String nombre) => _carpeta.borrar(nombre);
}
