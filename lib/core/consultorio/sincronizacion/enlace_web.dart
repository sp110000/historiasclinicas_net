// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'enlace_tipos.dart';

EnlaceDirecto crearEnlaceDirecto() => _EnlaceWeb();
VentanaGoogle crearVentanaGoogle() => _VentanaWeb();

bool hayInternet() => web.window.navigator.onLine;

String nombreDeEsteEquipo() {
  final n = web.window.navigator;
  final ua = n.userAgent;
  if (ua.contains('iPhone')) return 'iPhone';
  if (ua.contains('iPad') || (ua.contains('Mac') && n.maxTouchPoints > 1)) {
    return 'iPad';
  }
  if (ua.contains('Android')) {
    return ua.contains('Mobile') ? 'Celular Android' : 'Tableta Android';
  }
  if (ua.contains('Windows')) return 'Computador Windows';
  if (ua.contains('Mac')) return 'Mac';
  return 'Computador';
}

// web/enlace_directo.js
@JS('hcEnlace')
external _Js get _js;

extension type _Js(JSObject _) implements JSObject {
  external bool disponible();
  external JSPromise<JSBoolean> hayCamara();
  external JSPromise<JSString> iniciar(bool conCamara);
  external JSPromise<JSString> responder(String codigo, bool conCamara);
  external JSPromise<JSAny?> completar(String codigo);
  external JSPromise<JSAny?> conectado(int segundos);
  external JSPromise<JSAny?> enviar(JSUint8Array bytes);
  external JSPromise<JSAny?> vaciar();
  external JSPromise<JSUint8Array> recibir();
  external JSPromise<JSString?> escanear(String titulo);
  external void cerrar();
}

Future<T> _con<T extends JSAny?>(JSPromise<T> Function() f) async {
  try {
    return await f().toDart;
  } catch (e) {
    final t = '$e';
    throw ErrorEnlace(
      t.contains('SIN_RED')
          ? MotivoEnlace.sinRed
          : t.contains('CODIGO')
          ? MotivoEnlace.codigo
          : t.contains('CAMARA') || t.contains('LECTOR')
          ? MotivoEnlace.camara
          : MotivoEnlace.cerrado,
    );
  }
}

class _EnlaceWeb implements EnlaceDirecto {
  @override
  bool get disponible {
    try {
      return _js.disponible();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> hayCamara() async => (await _con(() => _js.hayCamara())).toDart;
  @override
  Future<String> iniciar({required bool conCamara}) async =>
      (await _con(() => _js.iniciar(conCamara))).toDart;
  @override
  Future<String> responder(String codigo, {required bool conCamara}) async =>
      (await _con(() => _js.responder(codigo, conCamara))).toDart;
  @override
  Future<void> completar(String codigo) => _con(() => _js.completar(codigo));
  @override
  Future<void> conectado(Duration limite) =>
      _con(() => _js.conectado(limite.inSeconds));
  @override
  Future<String?> escanear(String titulo) async =>
      (await _con(() => _js.escanear(titulo)))?.toDart;
  @override
  Future<void> enviar(Uint8List mensaje) =>
      _con(() => _js.enviar(mensaje.toJS));
  @override
  Future<void> vaciar() => _con(() => _js.vaciar());
  @override
  Future<Uint8List> recibir() async => (await _con(() => _js.recibir())).toDart;
  @override
  void cerrar() => _js.cerrar();
}

class _VentanaWeb implements VentanaGoogle {
  Completer<String?>? _espera;
  web.BroadcastChannel? _canal;

  @override
  Future<String?> abrir(Uri url, String estado) {
    cancelar();
    final espera = _espera = Completer<String?>();
    final canal = _canal = web.BroadcastChannel('hc-google');
    canal.onmessage = ((web.MessageEvent e) {
      final d = e.data;
      if (d == null || !d.isA<JSString>()) return;
      final m = jsonDecode((d as JSString).toDart) as Map;
      // Solo vale el regreso de este mismo intento.
      if (m['estado'] != estado || espera.isCompleted) return;
      espera.complete(m['codigo'] as String?);
      _cerrar();
    }).toJS;
    if (web.window.open('$url', '_blank') == null) {
      cancelar();
      throw StateError(
        'El navegador no dejó abrir la ventana de Google. Permite las '
        'ventanas emergentes de este sitio y vuelve a intentarlo.',
      );
    }
    return espera.future;
  }

  void _cerrar() {
    _canal?.close();
    _canal = null;
  }

  @override
  void cancelar() {
    _cerrar();
    final e = _espera;
    _espera = null;
    if (e != null && !e.isCompleted) e.complete(null);
  }
}
