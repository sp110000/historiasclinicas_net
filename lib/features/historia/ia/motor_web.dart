import 'dart:js_interop';

@JS('hcClinica.generar')
external JSPromise<JSString> _generar(JSString notas);

@JS('hcClinica.cancelar')
external void cancelar();

Future<String> generar(String notas) async =>
    (await _generar(notas.toJS).toDart).toDart;
