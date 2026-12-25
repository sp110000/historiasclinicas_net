// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
/// Lo que viaja entre equipos: un lote de cambios, cifrado entero con la
/// llave del consultorio. Por fuera no se ve ni qué contiene ni cuántos
/// registros lleva; por dentro van los mismos sobres del almacén.
library;

import 'dart:convert';
import 'dart:typed_data';

import '../almacen/almacen.dart';
import '../seguridad/cifrado_registros.dart';
import 'version.dart';

/// Una clave lógica (`r:colección/id` o `b:tipo/id`) con su versión y los
/// sobres que la forman, tal como van en el almacén.
class ElementoSincronizado {
  const ElementoSincronizado(this.clave, this.version, this.partes);

  final String clave;
  final VersionRegistro version;
  final List<Cambio> partes;

  int get tamano => partes.fold(0, (s, p) => s + (p.valor?.length ?? 0));
}

abstract final class Segmento {
  static const _aad = 'hcc1|sincronizacion|segmento';
  static const formato = 1;

  /// Tamaño a partir del cual se empieza otro segmento.
  static const tamanoIdeal = 4 * 1024 * 1024;

  static Future<Uint8List> cerrar(
    CifradoRegistros cifrado,
    List<ElementoSincronizado> elementos, {
    required int esquema,
  }) async {
    final cabeza = utf8.encode(
      jsonEncode({
        'formato': formato,
        'esquema': esquema,
        'elementos': [
          for (final e in elementos)
            {
              'k': e.clave,
              ...e.version.aMapa(),
              'p': [
                for (final p in e.partes)
                  [p.deposito.name, p.clave, p.valor!.length],
              ],
            },
        ],
      }),
    );
    final b = BytesBuilder(copy: false)
      ..add((ByteData(4)..setUint32(0, cabeza.length)).buffer.asUint8List())
      ..add(cabeza);
    for (final e in elementos) {
      for (final p in e.partes) {
        b.add(p.valor!);
      }
    }
    return cifrado.cifrar(b.takeBytes(), _aad);
  }

  /// Lanza si está incompleto, alterado o es de otro consultorio, y
  /// [AppDesactualizada] si lo escribió una versión más nueva.
  static Future<List<ElementoSincronizado>> abrir(
    CifradoRegistros cifrado,
    Uint8List bytes, {
    required int esquema,
  }) async {
    final claro = await cifrado.descifrar(bytes, _aad);
    final largo = ByteData.sublistView(claro, 0, 4).getUint32(0);
    final m =
        (jsonDecode(utf8.decode(Uint8List.sublistView(claro, 4, 4 + largo)))
                as Map)
            .cast<String, Object?>();
    if ((m['formato'] as int) > formato || (m['esquema'] as int) > esquema) {
      throw const AppDesactualizada();
    }
    var i = 4 + largo;
    return [
      for (final e in (m['elementos']! as List).cast<Map<String, Object?>>())
        ElementoSincronizado(e['k']! as String, VersionRegistro.de(e), [
          for (final p in (e['p']! as List).cast<List<Object?>>())
            () {
              final n = p[2]! as int;
              final d = Uint8List.fromList(
                Uint8List.sublistView(claro, i, i + n),
              );
              i += n;
              return Cambio(
                Deposito.values.byName(p[0]! as String),
                p[1]! as String,
                d,
              );
            }(),
        ]),
    ];
  }
}

/// Otro equipo ya usa una versión más nueva de la app.
class AppDesactualizada implements Exception {
  const AppDesactualizada();

  @override
  String toString() =>
      'Otro equipo usa una versión más nueva de la app. Conecta este equipo '
      'a internet y vuelve a abrir historiasclinicas.net para actualizarla.';
}
