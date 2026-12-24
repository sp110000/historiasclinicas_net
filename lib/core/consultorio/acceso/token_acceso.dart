// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';

/// Venta del token de acceso (docs/ACCESO.md). La cobra la academia con
/// Wompi; esta app solo abre esa página y verifica la firma, sin conexión.
/// Nada de esto es secreto. Sin clave pública (por defecto) no se pide token
/// y la app funciona como siempre.
class ConfigAcceso {
  const ConfigAcceso({
    required this.clavePublica,
    this.compra = compraPorDefecto,
    this.whatsapp,
  });

  static const compraPorDefecto =
      'https://academia.historiasclinicas.net/token';

  /// Clave pública Ed25519 en hexadecimal (la da emitir.html). Admite varias
  /// separadas por comas, para cambiarla sin anular los tokens anteriores.
  final String clavePublica;

  /// Página donde se compra el token.
  final String compra;

  /// WhatsApp de ayuda, con indicativo y solo dígitos. Opcional.
  final String? whatsapp;

  static ConfigAcceso? get deCompilacion => desde(
    clave: const String.fromEnvironment('ACCESO_CLAVE_PUBLICA'),
    whatsapp: const String.fromEnvironment('ACCESO_WHATSAPP'),
    compra: const String.fromEnvironment('ACCESO_COMPRA'),
  );

  /// `null` si la clave falta o está mal escrita: mejor no cobrar que cobrar
  /// un token que no se podría activar.
  static ConfigAcceso? desde({
    required String clave,
    String whatsapp = '',
    String compra = '',
  }) {
    final claves = clave.split(',').map((c) => c.trim().toLowerCase());
    if (!claves.every(RegExp(r'^[0-9a-f]{64}$').hasMatch)) return null;
    final numero = whatsapp.replaceAll(RegExp(r'[\s+]'), '');
    return ConfigAcceso(
      clavePublica: claves.join(','),
      compra: compra.isEmpty ? compraPorDefecto : compra,
      whatsapp: RegExp(r'^\d{10,15}$').hasMatch(numero) ? numero : null,
    );
  }
}

/// Lo que firma el token: solo sirve en el equipo que lo pidió. Debe ser
/// igual en web/emitir.js y en src/lib/token.ts de la academia.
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
