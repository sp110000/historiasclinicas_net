// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// Genera build/web/sw.js: la lista de archivos de la app con su huella
// SHA-256, para que el service worker los guarde y la app funcione sin
// conexión. Se ejecuta después de `flutter build web` (tool/construir_web.sh):
//
//   dart run tool/pwa/generar_service_worker.dart [build/web]
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

const plantillaPorDefecto = 'tool/pwa/sw.plantilla.js';

/// Lo que no se guarda: el propio service worker, el de Flutter (obsoleto,
/// no se registra), la configuración del hosting (no se publica), lo que
/// solo leen los buscadores y las redes sociales, los
/// símbolos de depuración y los archivos ocultos.
///
/// Tampoco la televisión (`tv/`): sin internet no sirve.
bool excluido(String ruta) =>
    ruta.startsWith('tv/') ||
    const {
      'sw.js',
      'flutter_service_worker.js',
      '_headers',
      '_redirects',
      'vercel.json',
      'robots.txt',
      'sitemap.xml',
      'compartir.png',
    }.contains(ruta) ||
    ruta.endsWith('.symbols') ||
    ruta.split('/').any((parte) => parte.startsWith('.'));

class ServiceWorkerGenerado {
  const ServiceWorkerGenerado({
    required this.codigo,
    required this.version,
    required this.archivos,
    required this.motor,
    required this.bytesArchivos,
  });

  final String codigo;
  final String version;

  /// Ruta → huella de lo que se descarga al instalar.
  final Map<String, String> archivos;

  /// Ruta → huella de las variantes del motor (se guardan al usarse).
  final Map<String, String> motor;
  final int bytesArchivos;
}

/// Nombre de la caché del motor: la revisión de Flutter y, si hay IA local,
/// la huella de `ia-motor/`. Sin ella, actualizar wllama con el mismo Flutter
/// dejaría en caché un `index.js` viejo junto a un `motor.wasm` nuevo.
String nombreMotor(
  String? revision,
  Map<String, String> motor,
  String Function(Object) huellaDe,
) {
  final base = (revision ?? huellaDe(motor)).substring(0, 12);
  final ia = {
    for (final e in motor.entries)
      if (e.key.startsWith('ia-motor/')) e.key: e.value,
  };
  return ia.isEmpty ? base : '$base-${huellaDe(ia).substring(0, 8)}';
}

ServiceWorkerGenerado generarServiceWorker(Directory web, String plantilla) {
  if (!File('${web.path}/index.html').existsSync()) {
    throw StateError(
      'No existe ${web.path}/index.html: ejecuta antes '
      '`flutter build web --release --no-web-resources-cdn`.',
    );
  }
  final archivos = <String, String>{};
  final motor = <String, String>{};
  var bytes = 0;
  final lista = web.listSync(recursive: true).whereType<File>().toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  for (final f in lista) {
    final ruta = f.path
        .substring(web.path.length + 1)
        .replaceAll(Platform.pathSeparator, '/');
    if (excluido(ruta)) continue;
    final contenido = f.readAsBytesSync();
    final huella = sha256.convert(contenido).toString().substring(0, 16);
    if (ruta.startsWith('canvaskit/') || ruta.startsWith('ia-motor/')) {
      motor[ruta] = huella;
    } else {
      archivos[ruta] = huella;
      bytes += contenido.length;
    }
  }
  final bootstrap = File('${web.path}/flutter_bootstrap.js');
  final revision = bootstrap.existsSync()
      ? RegExp(
          r'"engineRevision"\s*:\s*"(\w+)"',
        ).firstMatch(bootstrap.readAsStringSync())?.group(1)
      : null;
  String huellaDe(Object o) =>
      sha256.convert(utf8.encode(jsonEncode(o))).toString().substring(0, 12);
  final version = huellaDe({'archivos': archivos, 'motor': motor});
  String json(Map<String, String> m) =>
      const JsonEncoder.withIndent('  ').convert(m);
  final codigo = plantilla
      .replaceAll('__VERSION__', version)
      .replaceAll('__MOTOR__', nombreMotor(revision, motor, huellaDe))
      .replaceAll('__ARCHIVOS_MOTOR__', json(motor))
      .replaceAll('__ARCHIVOS__', json(archivos));
  return ServiceWorkerGenerado(
    codigo: codigo,
    version: version,
    archivos: archivos,
    motor: motor,
    bytesArchivos: bytes,
  );
}

void main(List<String> args) {
  final web = Directory(args.isEmpty ? 'build/web' : args.first);
  final sw = generarServiceWorker(
    web,
    File(plantillaPorDefecto).readAsStringSync(),
  );
  File('${web.path}/sw.js').writeAsStringSync(sw.codigo);
  final mb = (sw.bytesArchivos / 1024 / 1024).toStringAsFixed(1);
  stdout.writeln(
    '${web.path}/sw.js: versión ${sw.version}, ${sw.archivos.length} '
    'archivos ($mb MB) y ${sw.motor.length} variantes del motor.',
  );
}
