// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'dart:convert';
import 'dart:io';

/// Deja `telemedicina.html` en preparación o abierta a la venta de consultas.
///
/// Se abre solo con las tres variables válidas; si falta una, no se vende.
String paginaTelemedicina(String html, Map<String, String> entorno) {
  String valor(String n) => (entorno['TELEMEDICINA_$n'] ?? '').trim();
  final whatsapp = valor('WHATSAPP').replaceAll(RegExp(r'[\s+-]'), '');
  final precio = int.tryParse(valor('PRECIO')) ?? 0;
  final medico = valor('MEDICO');
  final abierta =
      RegExp(r'^57\d{10}$').hasMatch(whatsapp) &&
      precio > 0 &&
      medico.isNotEmpty;

  final preparacion = RegExp(
    r'<!--preparacion-->(.*?)<!--/preparacion-->',
    dotAll: true,
  );
  final venta = RegExp(r'<!--abierta (.*?) /abierta-->', dotAll: true);
  if (!abierta) {
    return html
        .replaceAllMapped(preparacion, (m) => m[1]!)
        .replaceAll(venta, '');
  }
  final pesos = '$precio'.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+$)'),
    (_) => '.',
  );
  final mensaje = Uri.encodeComponent(
    'Hola, quiero pedir una consulta de telemedicina. '
    'Prefiero este día y hora: ',
  );
  return html
      .replaceAll(preparacion, '')
      .replaceAllMapped(venta, (m) => m[1]!)
      .replaceAll(
        'Telemedicina de historiasclinicas.net, en preparación:',
        'Telemedicina de historiasclinicas.net:',
      )
      .replaceAll('Servicio en preparación: consulta', 'Consulta')
      .replaceAll('{{PRECIO}}', '\$$pesos COP')
      .replaceAll('{{MEDICO}}', const HtmlEscape().convert(medico))
      .replaceAll('{{ENLACE}}', 'https://wa.me/$whatsapp?text=$mensaje');
}

void main(List<String> args) {
  final archivo = File('${args.single}/telemedicina.html');
  final antes = archivo.readAsStringSync();
  final despues = paginaTelemedicina(antes, Platform.environment);
  archivo.writeAsStringSync(despues);
  final abierta = despues.contains('https://wa.me/');
  stdout.writeln('Telemedicina: ${abierta ? 'abierta' : 'en preparación'}.');
  final alguna = ['WHATSAPP', 'PRECIO', 'MEDICO'].any(
    (n) => (Platform.environment['TELEMEDICINA_$n'] ?? '').trim().isNotEmpty,
  );
  if (alguna && !abierta) {
    stdout.writeln(
      '::warning::Telemedicina sigue en preparación: revisa las variables '
      'TELEMEDICINA_WHATSAPP, TELEMEDICINA_PRECIO y TELEMEDICINA_MEDICO.',
    );
  }
}
