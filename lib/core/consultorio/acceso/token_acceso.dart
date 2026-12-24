// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';

/// Venta del token de acceso, sin servidor (docs/ACCESO.md). Nada de esto es
/// secreto. Si falta algún dato (por defecto) no se pide token y la app
/// funciona como siempre.
class ConfigAcceso {
  const ConfigAcceso({
    required this.enlaceWompi,
    required this.whatsapp,
    required this.clavePublica,
  });

  /// Enlace de pago creado en el panel de Wompi.
  final String enlaceWompi;

  /// WhatsApp de quien vende, con indicativo y solo dígitos.
  final String whatsapp;

  /// Clave pública Ed25519 en hexadecimal (la da emitir.html). Admite varias
  /// separadas por comas, para cambiarla sin anular los tokens anteriores.
  final String clavePublica;

  static ConfigAcceso? get deCompilacion => desde(
    const String.fromEnvironment('WOMPI_ENLACE'),
    const String.fromEnvironment('ACCESO_WHATSAPP'),
    const String.fromEnvironment('ACCESO_CLAVE_PUBLICA'),
  );

  /// `null` si algo falta o está mal escrito: mejor no cobrar que cobrar un
  /// token que no se podría activar.
  static ConfigAcceso? desde(String enlace, String whatsapp, String clave) {
    final claves = clave.split(',').map((c) => c.trim().toLowerCase());
    final numero = whatsapp.replaceAll(RegExp(r'[\s+]'), '');
    if (!enlace.startsWith('https://checkout.wompi.co/') ||
        !RegExp(r'^\d{10,15}$').hasMatch(numero) ||
        !claves.every(RegExp(r'^[0-9a-f]{64}$').hasMatch)) {
      return null;
    }
    return ConfigAcceso(
      enlaceWompi: enlace,
      whatsapp: numero,
      clavePublica: claves.join(','),
    );
  }
}

/// Lo que firma el token: solo sirve en el equipo que lo pidió. Debe ser
/// igual en web/emitir.js.
String mensajeDeAcceso(String equipo) =>
    'historiasclinicas.net/acceso/1/$equipo';

/// El token (firma en hexadecimal, 128 caracteres) dentro de [texto], aunque
/// se pegue el mensaje entero de WhatsApp.
String? extraerToken(String texto) => RegExp(
  r'(?<![0-9a-f])[0-9a-f]{128}(?![0-9a-f])',
).firstMatch(texto.toLowerCase())?[0];

/// ¿[token] lo firmó quien vende, para [equipo]? Se comprueba aquí mismo,
/// sin conexión.
Future<bool> tokenValido(
  String token, {
  required String equipo,
  required String clavePublica,
}) async {
  for (final clave in clavePublica.split(',')) {
    try {
      final ok = await DartEd25519().verify(
        mensajeDeAcceso(equipo).codeUnits,
        signature: Signature(
          _bytes(token),
          publicKey: SimplePublicKey(_bytes(clave), type: KeyPairType.ed25519),
        ),
      );
      if (ok) return true;
    } catch (_) {
      // Token o clave mal formados: no vale.
    }
  }
  return false;
}

List<int> _bytes(String hex) => [
  for (var i = 0; i < hex.length; i += 2)
    int.parse(hex.substring(i, i + 2), radix: 16),
];
