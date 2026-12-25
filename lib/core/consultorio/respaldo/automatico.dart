// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

/// Reglas del respaldo automático (sin navegador: se prueban en la VM).
library;

import 'dart:typed_data';

import 'respaldo.dart';

/// Cada cuánto se respalda solo mientras el consultorio está abierto.
const intervaloRespaldoAutomatico = Duration(hours: 4);

/// Al bloquear, se respalda si el último tiene más de esto.
const intervaloAlBloquear = Duration(minutes: 30);

/// Respaldos automáticos que se conservan en la carpeta (los más nuevos).
const respaldosConservados = 30;

const prefijoAutomatico = 'Respaldo_consultorio_auto_';

String _dos(int n) => n.toString().padLeft(2, '0');

/// `Respaldo_consultorio_auto_2026-12-02_1530.hcrespaldo`: ordenan por fecha
/// al ordenar por nombre.
String nombreRespaldoAutomatico(DateTime f) =>
    '$prefijoAutomatico${f.year}-${_dos(f.month)}-${_dos(f.day)}_'
    '${_dos(f.hour)}${_dos(f.minute)}${FormatoRespaldo.extension}';

/// `true` si ya toca respaldar: nunca se respaldó o el último tiene más de
/// [intervalo].
bool debeRespaldar(DateTime? ultimo, DateTime ahora, Duration intervalo) =>
    ultimo == null || ahora.difference(ultimo) >= intervalo;

/// Respaldos automáticos que sobran: todos menos los [conservar] más nuevos.
/// Solo considera los nombres que creó la app (nunca toca otros archivos).
List<String> respaldosQueSobran(
  Iterable<String> nombres, {
  int conservar = respaldosConservados,
}) {
  final propios =
      nombres
          .where(
            (n) =>
                n.startsWith(prefijoAutomatico) &&
                n.endsWith(FormatoRespaldo.extension),
          )
          .toList()
        ..sort();
  if (propios.length <= conservar) return const [];
  return propios.sublist(0, propios.length - conservar);
}

/// Permiso del navegador sobre la carpeta elegida.
enum PermisoCarpeta { sinCarpeta, concedido, pendiente, denegado }

/// Acceso a la carpeta de respaldos y a la hoja de «Compartir» del sistema.
/// En el navegador lo implementa `web/carpeta_respaldo.js`; en las pruebas,
/// un doble en memoria.
abstract class CarpetaRespaldo {
  /// El navegador permite escribir solo en una carpeta (Chrome y Edge de
  /// escritorio).
  bool get disponible;

  /// El sistema tiene hoja de «Compartir» con archivos (celulares).
  bool get puedeCompartir;

  /// Abre el selector de carpetas (tras un toque). `null` si cancela.
  Future<String?> elegir();
  Future<String?> nombre();
  Future<PermisoCarpeta> permiso();

  /// Vuelve a pedir permiso (tras un toque).
  Future<PermisoCarpeta> pedirPermiso();
  Future<void> olvidar();

  /// Escribe y devuelve el SHA-256 de lo que quedó en el disco.
  Future<String> escribir(String nombre, List<int> bytes);
  Future<List<String>> listar(String prefijo);
  Future<void> borrar(String nombre);

  /// `null` si no está.
  Future<Uint8List?> leer(String nombre);

  /// `true` si se compartió; `false` si el médico canceló.
  Future<bool> compartir(String nombre, List<int> bytes);
}

/// Fecha y hora de un respaldo automático por su nombre (`null` si no es
/// uno de la app).
DateTime? fechaDeRespaldoAutomatico(String nombre) {
  final m = RegExp(
    '^${RegExp.escape(prefijoAutomatico)}'
    r'(\d{4})-(\d{2})-(\d{2})_(\d{2})(\d{2})',
  ).firstMatch(nombre);
  if (m == null) return null;
  int g(int i) => int.parse(m.group(i)!);
  return DateTime(g(1), g(2), g(3), g(4), g(5));
}

/// El más reciente de los respaldos automáticos de la carpeta.
DateTime? ultimoRespaldoAutomatico(Iterable<String> nombres) {
  DateTime? ultimo;
  for (final n in nombres) {
    final f = fechaDeRespaldoAutomatico(n);
    if (f != null && (ultimo == null || f.isAfter(ultimo))) ultimo = f;
  }
  return ultimo;
}
