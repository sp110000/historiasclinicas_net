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
@JS('hcCarpeta.compartir')
external JSPromise<JSString> _compartir(String nombre, JSUint8Array bytes);

@JS('hcCarpeta')
external _Carpeta get _respaldos;
@JS('hcCarpetaEquipos')
external _Carpeta get _equipos;

extension type _Carpeta(JSObject _) implements JSObject {
  external JSPromise<JSString?> elegir();
  external JSPromise<JSString?> nombre();
  external JSPromise<JSString> permiso();
  external JSPromise<JSString> pedirPermiso();
  external JSPromise<JSAny?> olvidar();
  external JSPromise<JSString> escribir(String nombre, JSUint8Array bytes);
  external JSPromise<JSArray<JSString>> listar(String prefijo);
  external JSPromise<JSAny?> borrar(String nombre);
  external JSPromise<JSUint8Array?> leer(String nombre);
}

CarpetaRespaldo crearCarpetaRespaldo() => _CarpetaWeb(() => _respaldos);

/// La carpeta por donde se sincronizan los equipos (aparte de la de
/// respaldos).
CarpetaRespaldo crearCarpetaEquipos() => _CarpetaWeb(() => _equipos);

PermisoCarpeta _aPermiso(String p) => switch (p) {
  'granted' => PermisoCarpeta.concedido,
  'denied' => PermisoCarpeta.denegado,
  'sin-carpeta' => PermisoCarpeta.sinCarpeta,
  _ => PermisoCarpeta.pendiente,
};

JSUint8Array _js(List<int> b) =>
    (b is Uint8List ? b : Uint8List.fromList(b)).toJS;

class _CarpetaWeb implements CarpetaRespaldo {
  _CarpetaWeb(this._c);

  final _Carpeta Function() _c;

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
  Future<String?> elegir() async => (await _c().elegir().toDart)?.toDart;
  @override
  Future<String?> nombre() async {
    if (!disponible) return null;
    return (await _c().nombre().toDart)?.toDart;
  }

  @override
  Future<PermisoCarpeta> permiso() async {
    if (!disponible) return PermisoCarpeta.sinCarpeta;
    return _aPermiso((await _c().permiso().toDart).toDart);
  }

  @override
  Future<PermisoCarpeta> pedirPermiso() async =>
      _aPermiso((await _c().pedirPermiso().toDart).toDart);
  @override
  Future<void> olvidar() async => _c().olvidar().toDart;
  @override
  Future<String> escribir(String nombre, List<int> bytes) async =>
      (await _c().escribir(nombre, _js(bytes)).toDart).toDart;
  @override
  Future<List<String>> listar(String prefijo) async => [
    for (final n in (await _c().listar(prefijo).toDart).toDart) n.toDart,
  ];
  @override
  Future<void> borrar(String nombre) async => _c().borrar(nombre).toDart;
  @override
  Future<Uint8List?> leer(String nombre) async =>
      (await _c().leer(nombre).toDart)?.toDart;
  @override
  Future<bool> compartir(String nombre, List<int> bytes) async =>
      (await _compartir(nombre, _js(bytes)).toDart).toDart == 'compartido';
}
