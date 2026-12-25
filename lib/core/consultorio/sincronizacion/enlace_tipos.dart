// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'directo.dart';

enum MotivoEnlace {
  sinRed(
    'Los equipos no se encontraron. Conéctalos a la misma red wifi y vuelve '
    'a intentarlo.',
  ),
  codigo('Ese código no sirve. Genera uno nuevo.'),
  camara('No se pudo usar la cámara. Dale permiso o copia el código.'),
  cerrado('Se cortó la conexión con el otro equipo. Vuelve a intentarlo.');

  const MotivoEnlace(this.mensaje);

  final String mensaje;
}

class ErrorEnlace implements Exception {
  const ErrorEnlace(this.motivo);

  final MotivoEnlace motivo;

  @override
  String toString() => motivo.mensaje;
}

/// Conexión con otro equipo de la misma red, sin servidor.
abstract interface class EnlaceDirecto implements CanalDirecto {
  bool get disponible;
  Future<bool> hayCamara();

  /// El código que muestra el primer equipo.
  Future<String> iniciar({required bool conCamara});

  /// La respuesta del segundo al [codigo] del primero.
  Future<String> responder(String codigo, {required bool conCamara});

  /// El primero lee la respuesta.
  Future<void> completar(String codigo);
  Future<void> conectado(Duration limite);

  /// Lee un código con la cámara; `null` si se cancela.
  Future<String?> escanear(String titulo);
  void cerrar();
}

/// La ventana donde el médico da el permiso de Google.
abstract interface class VentanaGoogle {
  /// Hay que llamarla en un toque. Devuelve el código de regreso, o `null`
  /// si no dio el permiso.
  Future<String?> abrir(Uri url, String estado);
  void cancelar();
}
