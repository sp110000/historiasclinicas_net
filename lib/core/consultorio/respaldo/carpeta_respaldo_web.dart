// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'dart:js_interop';
import 'dart:typed_data';

import 'automatico.dart';

// web/carpeta_respaldo.js
@JS('hcCarpeta.disponible')
external bool _disponible();
@JS('hcCarpeta.puedeCompartir')
external bool _puedeCompartir();
@JS('hcCarpeta.elegir')
external JSPromise<JSString?> _elegir();
@JS('hcCarpeta.nombre')
external JSPromise<JSString?> _nombre();
@JS('hcCarpeta.permiso')
external JSPromise<JSString> _permiso();
@JS('hcCarpeta.pedirPermiso')
external JSPromise<JSString> _pedirPermiso();
@JS('hcCarpeta.olvidar')
external JSPromise<JSAny?> _olvidar();
@JS('hcCarpeta.escribir')
external JSPromise<JSString> _escribir(String nombre, JSUint8Array bytes);
@JS('hcCarpeta.listar')
external JSPromise<JSArray<JSString>> _listar(String prefijo);
@JS('hcCarpeta.borrar')
external JSPromise<JSAny?> _borrar(String nombre);
@JS('hcCarpeta.compartir')
external JSPromise<JSString> _compartir(String nombre, JSUint8Array bytes);

CarpetaRespaldo crearCarpetaRespaldo() => _CarpetaWeb();

PermisoCarpeta _aPermiso(String p) => switch (p) {
  'granted' => PermisoCarpeta.concedido,
  'denied' => PermisoCarpeta.denegado,
  'sin-carpeta' => PermisoCarpeta.sinCarpeta,
  _ => PermisoCarpeta.pendiente,
};

JSUint8Array _js(List<int> b) =>
    (b is Uint8List ? b : Uint8List.fromList(b)).toJS;

class _CarpetaWeb implements CarpetaRespaldo {
  // Si el script no cargó, todo queda «no disponible» en vez de fallar.
  bool _seguro(bool Function() f) {
    try {
      return f();
    } catch (_) {
      return false;
    }
  }

  @override
  bool get disponible => _seguro(() => _disponible());
  @override
  bool get puedeCompartir => _seguro(() => _puedeCompartir());
  @override
  Future<String?> elegir() async => (await _elegir().toDart)?.toDart;
  @override
  Future<String?> nombre() async {
    if (!disponible) return null;
    return (await _nombre().toDart)?.toDart;
  }

  @override
  Future<PermisoCarpeta> permiso() async {
    if (!disponible) return PermisoCarpeta.sinCarpeta;
    return _aPermiso((await _permiso().toDart).toDart);
  }

  @override
  Future<PermisoCarpeta> pedirPermiso() async =>
      _aPermiso((await _pedirPermiso().toDart).toDart);
  @override
  Future<void> olvidar() async => _olvidar().toDart;
  @override
  Future<String> escribir(String nombre, List<int> bytes) async =>
      (await _escribir(nombre, _js(bytes)).toDart).toDart;
  @override
  Future<List<String>> listar(String prefijo) async => [
    for (final n in (await _listar(prefijo).toDart).toDart) n.toDart,
  ];
  @override
  Future<void> borrar(String nombre) async => _borrar(nombre).toDart;
  @override
  Future<bool> compartir(String nombre, List<int> bytes) async =>
      (await _compartir(nombre, _js(bytes)).toDart).toDart == 'compartido';
}
