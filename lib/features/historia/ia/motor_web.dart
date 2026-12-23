import 'dart:js_interop';

@JS('hcClinica')
external JSObject? get _hc;

@JS('hcClinica.generar')
external JSPromise<JSString> _generar(
  JSString notas,
  JSString modelo,
  JSString contexto,
);

@JS('hcClinica.cancelar')
external void _cancelar();

@JS('hcClinica.olvidar')
external JSPromise<JSAny?> _olvidar();

@JS('hcClinica.modelos')
external JSPromise<JSString> _modelos();

@JS('hcClinica.importar')
external JSPromise<JSString> _importar();

@JS('hcClinica.borrar')
external JSPromise<JSBoolean> _borrar(JSString nombre);

/// Sin el script del motor (no se cargó): la historia sigue funcionando.
bool get disponible => _hc != null;

Future<String> generar(
  String notas, {
  String modelo = '',
  String contexto = '',
}) async {
  if (!disponible) return 'motor';
  return (await _generar(notas.toJS, modelo.toJS, contexto.toJS).toDart).toDart;
}

void cancelar() {
  if (disponible) _cancelar();
}

/// Cancela y descarga el motor de memoria (al bloquear el consultorio).
Future<void> olvidar() async {
  if (disponible) await _olvidar().toDart;
}

Future<String> modelos() async =>
    disponible ? (await _modelos().toDart).toDart : '[]';

Future<String> importar() async =>
    disponible ? (await _importar().toDart).toDart : 'motor';

Future<bool> borrar(String nombre) async =>
    disponible && (await _borrar(nombre.toJS).toDart).toDart;
