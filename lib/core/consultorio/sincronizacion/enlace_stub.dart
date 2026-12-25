// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'dart:typed_data';

import 'enlace_tipos.dart';

EnlaceDirecto crearEnlaceDirecto() => _SinEnlace();
VentanaGoogle crearVentanaGoogle() => _SinVentana();

bool hayInternet() => true;
String nombreDeEsteEquipo() => 'Equipo';

class _SinEnlace implements EnlaceDirecto {
  Never _no() => throw const ErrorEnlace(MotivoEnlace.cerrado);

  @override
  bool get disponible => false;
  @override
  Future<bool> hayCamara() async => false;
  @override
  Future<String> iniciar({required bool conCamara}) async => _no();
  @override
  Future<String> responder(String codigo, {required bool conCamara}) async =>
      _no();
  @override
  Future<void> completar(String codigo) async => _no();
  @override
  Future<void> conectado(Duration limite) async => _no();
  @override
  Future<String?> escanear(String titulo) async => null;
  @override
  Future<void> enviar(Uint8List mensaje) async => _no();
  @override
  Future<Uint8List> recibir() async => _no();
  @override
  Future<void> vaciar() async {}
  @override
  void cerrar() {}
}

class _SinVentana implements VentanaGoogle {
  @override
  Future<String?> abrir(Uri url, String estado) async => null;
  @override
  void cancelar() {}
}
