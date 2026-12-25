// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
/// El Google Drive del médico como espacio compartido.
///
/// Usa la carpeta oculta de la app (`appDataFolder`): la app no puede ver
/// ningún otro archivo del Drive, y lo que deja ahí va cifrado con la llave
/// del consultorio.
library;

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import 'espacio.dart';

const permisoDrive = 'https://www.googleapis.com/auth/drive.appdata';
const _canje = 'https://academia.historiasclinicas.net/api/google';
const _regreso = 'https://www.historiasclinicas.net/google.html';

/// Google ya no acepta el permiso: hay que volver a conectar.
class PermisoDriveVencido implements Exception {
  const PermisoDriveVencido();

  @override
  String toString() => 'Google pide que vuelvas a conectar tu Drive.';
}

class ErrorDrive implements Exception {
  const ErrorDrive(this.motivo);

  final String motivo;

  @override
  String toString() => motivo;
}

/// Un intento de conexión: la dirección que se abre y lo que comprueba el
/// regreso (PKCE).
class PedidoGoogle {
  PedidoGoogle._(this.estado, this.verificador, this.url);

  factory PedidoGoogle(String cliente, {Random? azar}) {
    final r = azar ?? Random.secure();
    String nuevo() => base64Url
        .encode([for (var i = 0; i < 48; i++) r.nextInt(256)])
        .replaceAll('=', '');
    final (estado, verificador) = (nuevo(), nuevo());
    return PedidoGoogle._(
      estado,
      verificador,
      Uri.https('accounts.google.com', '/o/oauth2/v2/auth', {
        'client_id': cliente,
        'redirect_uri': _regreso,
        'response_type': 'code',
        'scope': permisoDrive,
        'access_type': 'offline',
        'prompt': 'consent',
        'state': estado,
        'code_challenge_method': 'S256',
        'code_challenge': base64Url
            .encode(sha256.convert(ascii.encode(verificador)).bytes)
            .replaceAll('=', ''),
      }),
    );
  }

  final String estado;
  final String verificador;
  final Uri url;
}

/// El permiso de Google de este equipo. El de larga duración ([renovar]) se
/// guarda cifrado; el de uso dura una hora y solo está en memoria.
class CuentaGoogle {
  CuentaGoogle({http.Client? cliente, DateTime Function()? ahora})
    : http_ = cliente ?? http.Client(),
      _ahora = ahora ?? DateTime.now;

  final http.Client http_;
  final DateTime Function() _ahora;
  String? renovar;
  String? _acceso;
  DateTime _vence = DateTime(0);

  bool get conectada => renovar != null;

  /// El id público de la app ante Google; `null` si aún no está activo.
  Future<String?> clienteId() async {
    final r = await http_.get(Uri.parse(_canje));
    if (r.statusCode != 200) return null;
    return (jsonDecode(r.body) as Map)['cliente'] as String?;
  }

  Future<Map<String, Object?>> _pedir(Map<String, String> cuerpo) async {
    final r = await http_.post(
      Uri.parse(_canje),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(cuerpo),
    );
    if (r.statusCode == 401) throw const PermisoDriveVencido();
    if (r.statusCode != 200) {
      throw const ErrorDrive('Google no respondió. Inténtalo en un momento.');
    }
    final m = (jsonDecode(r.body) as Map).cast<String, Object?>();
    _acceso = m['acceso'] as String?;
    _vence = _ahora().add(
      Duration(seconds: ((m['segundos'] as num?) ?? 0).toInt() - 60),
    );
    return m;
  }

  Future<void> canjear(PedidoGoogle p, String codigo) async {
    final m = await _pedir({'codigo': codigo, 'verificador': p.verificador});
    if (!'${m['permisos']}'.split(' ').contains(permisoDrive)) {
      throw const ErrorDrive(
        'Falta el permiso: al conectar, marca la casilla de Google Drive.',
      );
    }
    renovar =
        m['renovar'] as String? ??
        (throw const ErrorDrive(
          'Google no dio el permiso. Inténtalo de nuevo.',
        ));
  }

  Future<String> acceso({bool otroNuevo = false}) async {
    if (otroNuevo || _acceso == null || !_ahora().isBefore(_vence)) {
      final r = renovar;
      if (r == null) throw const PermisoDriveVencido();
      await _pedir({'renovar': r});
    }
    return _acceso!;
  }

  void olvidar() {
    renovar = null;
    _acceso = null;
  }
}

class EspacioDrive implements EspacioCompartido {
  EspacioDrive(this._cuenta);

  final CuentaGoogle _cuenta;
  static const _host = 'www.googleapis.com';

  /// Hasta aquí sube en un solo pedido; más grande, en una sesión de subida.
  static const _maximoSimple = 5 * 1024 * 1024;

  @override
  String get id => 'drive';

  /// Nombre → ids (Drive deja repetir nombres). El primero es el que vale.
  final _ids = <String, List<String>>{};

  Future<http.Response> _llamar(
    http.BaseRequest Function() pedido, {
    Set<int> admite = const {},
  }) async {
    for (var intento = 0; ; intento++) {
      final p = pedido();
      p.headers['Authorization'] =
          'Bearer ${await _cuenta.acceso(otroNuevo: intento == 1)}';
      final r = await http.Response.fromStream(await _cuenta.http_.send(p));
      if (r.statusCode < 300 || admite.contains(r.statusCode)) return r;
      if (r.statusCode == 401 && intento == 0) continue;
      if (r.statusCode == 401) throw const PermisoDriveVencido();
      if (r.body.contains('storageQuotaExceeded')) {
        throw const ErrorDrive('Tu Google Drive está lleno: libera espacio.');
      }
      if (intento < 3 && (r.statusCode == 429 || r.statusCode >= 500)) {
        await Future<void>.delayed(Duration(seconds: 1 << (intento + 1)));
        continue;
      }
      throw ErrorDrive('Google Drive respondió con error ${r.statusCode}.');
    }
  }

  @override
  Future<List<String>> listar() async {
    _ids.clear();
    String? pagina;
    do {
      final r = await _llamar(
        () => http.Request(
          'GET',
          Uri.https(_host, '/drive/v3/files', {
            'spaces': 'appDataFolder',
            'fields': 'nextPageToken,files(id,name)',
            'orderBy': 'createdTime',
            'pageSize': '1000',
            'pageToken': ?pagina,
          }),
        ),
      );
      final m = (jsonDecode(utf8.decode(r.bodyBytes)) as Map)
          .cast<String, Object?>();
      for (final f in (m['files'] as List).cast<Map<String, Object?>>()) {
        (_ids[f['name']! as String] ??= []).add(f['id']! as String);
      }
      pagina = m['nextPageToken'] as String?;
    } while (pagina != null);
    return _ids.keys.where(esDeSincronizacion).toList();
  }

  @override
  Future<Uint8List?> leer(String nombre) async {
    final id = _ids[nombre]?.first;
    if (id == null) return null;
    final r = await _llamar(
      () => http.Request(
        'GET',
        Uri.https(_host, '/drive/v3/files/$id', {'alt': 'media'}),
      ),
      admite: {404},
    );
    return r.statusCode == 404 ? null : r.bodyBytes;
  }

  @override
  Future<void> escribir(String nombre, Uint8List bytes) async {
    final id = _ids[nombre]?.first;
    final datos = jsonEncode(
      id == null
          ? {
              'name': nombre,
              'parents': ['appDataFolder'],
            }
          : <String, Object?>{},
    );
    final ruta = id == null
        ? '/upload/drive/v3/files'
        : '/upload/drive/v3/files/$id';
    final metodo = id == null ? 'POST' : 'PATCH';
    final http.Response r;
    if (bytes.length <= _maximoSimple) {
      const corte = 'hcsinc-7f3a9c51d2e84b60';
      final cuerpo =
          (BytesBuilder(copy: false)
                ..add(
                  utf8.encode(
                    '--$corte\r\nContent-Type: application/json; '
                    'charset=UTF-8\r\n\r\n$datos\r\n--$corte\r\n'
                    'Content-Type: application/octet-stream\r\n\r\n',
                  ),
                )
                ..add(bytes)
                ..add(utf8.encode('\r\n--$corte--')))
              .takeBytes();
      r = await _llamar(
        () =>
            http.Request(
                metodo,
                Uri.https(_host, ruta, {
                  'uploadType': 'multipart',
                  'fields': 'id',
                }),
              )
              ..headers['Content-Type'] = 'multipart/related; boundary=$corte'
              ..bodyBytes = cuerpo,
      );
    } else {
      final sesion = await _llamar(
        () =>
            http.Request(
                metodo,
                Uri.https(_host, ruta, {
                  'uploadType': 'resumable',
                  'fields': 'id',
                }),
              )
              ..headers['Content-Type'] = 'application/json; charset=UTF-8'
              ..body = datos,
      );
      final destino = sesion.headers['location'];
      if (destino == null) throw const ErrorDrive('No se pudo subir a Drive.');
      r = await _llamar(
        () => http.Request('PUT', Uri.parse(destino))
          ..headers['Content-Type'] = 'application/octet-stream'
          ..bodyBytes = bytes,
      );
    }
    if (id == null) {
      _ids[nombre] = [(jsonDecode(r.body) as Map)['id'] as String];
    }
  }

  @override
  Future<void> borrar(String nombre) async {
    for (final id in _ids.remove(nombre) ?? const <String>[]) {
      await _llamar(
        () => http.Request('DELETE', Uri.https(_host, '/drive/v3/files/$id')),
        admite: {404},
      );
    }
  }
}
