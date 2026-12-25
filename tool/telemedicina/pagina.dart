// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'dart:convert';
import 'dart:io';

typedef Profesional = ({
  String nombre,
  String profesion,
  String registro,
  String whatsapp,
  int precio,
});

/// Lee «Nombre | Profesión | Registro | WhatsApp | Precio», una por línea.
///
/// [errores] trae los números de las líneas que no sirven, sin su contenido.
({List<Profesional> profesionales, List<int> errores}) leerProfesionales(
  String lista,
) {
  final profesionales = <Profesional>[];
  final errores = <int>[];
  final lineas = const LineSplitter().convert(lista);
  for (final (i, linea) in lineas.indexed) {
    if (linea.trim().isEmpty) continue;
    final d = linea.split('|').map((x) => x.trim()).toList();
    final whatsapp = d.length == 5
        ? d[3].replaceAll(RegExp(r'[\s+-]'), '')
        : '';
    final precio = d.length == 5 && RegExp(r'^\d+$').hasMatch(d[4])
        ? int.tryParse(d[4]) ?? 0
        : 0;
    if (d.take(3).any((x) => x.isEmpty) ||
        !RegExp(r'^57\d{10}$').hasMatch(whatsapp) ||
        precio <= 0) {
      errores.add(i + 1);
      continue;
    }
    profesionales.add((
      nombre: d[0],
      profesion: d[1],
      registro: d[2],
      whatsapp: whatsapp,
      precio: precio,
    ));
  }
  return (profesionales: profesionales, errores: errores);
}

String _fila(Profesional p) {
  String e(String x) => const HtmlEscape().convert(x);
  final pesos = '${p.precio}'.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+$)'),
    (_) => '.',
  );
  final mensaje = Uri.encodeComponent(
    'Hola, quiero pedir una consulta de telemedicina con ${p.nombre}. '
    'Prefiero este día y hora: ',
  );
  return '<li><div><h2>${e(p.nombre)}</h2>'
      '<p class="suave">${e(p.profesion)}. Registro ${e(p.registro)}</p></div>'
      '<p class="precio">\$$pesos COP</p>'
      '<a class="pedir" href="https://wa.me/${p.whatsapp}?text=$mensaje" '
      'target="_blank" rel="noopener noreferrer" '
      'aria-label="Pedir cita por WhatsApp con ${e(p.nombre)}">'
      'Pedir cita por WhatsApp</a></li>';
}

/// Deja `telemedicina.html` en preparación o, si hay [profesionales], abierta.
String paginaTelemedicina(String html, List<Profesional> profesionales) {
  final preparacion = RegExp(
    r'<!--preparacion-->(.*?)<!--/preparacion-->',
    dotAll: true,
  );
  final venta = RegExp(r'<!--abierta (.*?) /abierta-->', dotAll: true);
  if (profesionales.isEmpty) {
    return html
        .replaceAllMapped(preparacion, (m) => m[1]!)
        .replaceAll(venta, '');
  }
  return html
      .replaceAll(preparacion, '')
      .replaceAllMapped(venta, (m) => m[1]!)
      .replaceAll(
        'historiasclinicas.net, en preparación:',
        'historiasclinicas.net:',
      )
      .replaceAll('Servicio en preparación: consulta', 'Consulta')
      .replaceAll(
        'onsulta con un médico',
        'onsulta con un profesional de la salud',
      )
      .replaceAll('{{PROFESIONALES}}', profesionales.map(_fila).join('\n'));
}

void main(List<String> args) {
  final archivo = File('${args.single}/telemedicina.html');
  final (:profesionales, :errores) = leerProfesionales(
    Platform.environment['TELEMEDICINA_PROFESIONALES'] ?? '',
  );
  archivo.writeAsStringSync(
    paginaTelemedicina(archivo.readAsStringSync(), profesionales),
  );
  stdout.writeln(
    profesionales.isEmpty
        ? 'Telemedicina: en preparación.'
        : 'Telemedicina: abierta con ${profesionales.length} profesionales.',
  );
  for (final n in errores) {
    stdout.writeln(
      '::warning::TELEMEDICINA_PROFESIONALES: la línea $n no se publicó. '
      'Revisa los cinco datos (docs/telemedicina/MEET.md).',
    );
  }
}
