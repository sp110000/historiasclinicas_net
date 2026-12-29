// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:flutter/material.dart';
import '../../../app/tema.dart';
import '../../../core/vierordt/logo_vierordt.dart';
import '../../../core/widgets/logos_menu.dart';

const _urlVideoScope = 'https://videoscope.historiasclinicas.net/';
const _urlVideoScopeFilms = 'https://www.youtube.com/@VideoScopeFilms';
const _urlAerospace = 'https://aerospace.historiasclinicas.net/';
const _urlAcademia = 'https://academia.historiasclinicas.net/';
const _urlVideoScopeStudio = 'https://studio.historiasclinicas.net/';

/// A dónde lleva «Telemedicina»: la plataforma, si la compilación trae
/// `--dart-define=TELEMEDICINA_URL=https://…`; si no (vacía o sin https), la
/// página de presentación de este mismo sitio. Así el botón nunca abre una
/// página caída.
String urlTelemedicina([
  String configurada = const String.fromEnvironment('TELEMEDICINA_URL'),
]) {
  final u = Uri.tryParse(configurada.trim());
  return u != null && u.scheme == 'https' && u.host.isNotEmpty
      ? u.toString()
      : 'telemedicina.html';
}

const aplicaciones = <String, ({String nombre, String resumen, String grupo})>{
  'vierordt/': (
    nombre: 'Intelligence',
    resumen: 'Asistente local para consultar documentos y programar.',
    grupo: 'Inteligencia artificial',
  ),
  'telemedicina/': (
    nombre: 'Telemedicina',
    resumen: 'Consulta las opciones de atención médica virtual.',
    grupo: 'Medicina',
  ),
  'academia/': (
    nombre: 'Academia',
    resumen: 'Explora cursos y formación para profesionales de la salud.',
    grupo: 'Medicina',
  ),
  'calculadoras/': (
    nombre: 'Calculadoras',
    resumen: 'Consulta escalas y calcula índices clínicos.',
    grupo: 'Medicina',
  ),
  'videoscope/': (
    nombre: 'VideoScope',
    resumen: 'Investiga canales y analiza el rendimiento de videos.',
    grupo: 'Producción audiovisual',
  ),
  'videoscopestudio/': (
    nombre: 'VideoScope Studio',
    resumen: 'Organiza escenas y proyectos de producción audiovisual.',
    grupo: 'Producción audiovisual',
  ),
  'videoscopefilms/': (
    nombre: 'VideoScope Films',
    resumen: 'Visita el canal de YouTube para ver las producciones.',
    grupo: 'Producción audiovisual',
  ),
  'aerospace/': (
    nombre: 'Toysco Aerospace',
    resumen: 'Explora los proyectos de drones y aeronaves.',
    grupo: 'Ingeniería',
  ),
};
const abiertas = {'telemedicina/', 'academia/', 'calculadoras/'};
String direccionAplicacion(String ruta) => switch (ruta) {
  'telemedicina/' => urlTelemedicina(),
  'academia/' => _urlAcademia,
  'sello/' => 'https://sello.historiasclinicas.net/',
  'calculadoras/' => ruta,
  'vierordt/' => 'https://intelligence.historiasclinicas.net/',
  'videoscope/' => _urlVideoScope,
  'videoscopestudio/' => _urlVideoScopeStudio,
  'videoscopefilms/' => _urlVideoScopeFilms,
  'aerospace/' => _urlAerospace,
  _ => throw ArgumentError.value(ruta),
};

/// Cámara de video con una cruz médica, de línea: el ícono de Telemedicina.
class _PintorTelemedicina extends CustomPainter {
  const _PintorTelemedicina(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final trazo = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..drawRRect(
        RRect.fromLTRBR(1.5, 5, 16, 19, const Radius.circular(3)),
        trazo,
      )
      ..drawPath(
        Path()
          // Lente
          ..moveTo(16, 10.5)
          ..lineTo(22.5, 7)
          ..lineTo(22.5, 17)
          ..lineTo(16, 13.5)
          // Cruz
          ..moveTo(8.75, 9)
          ..lineTo(8.75, 15)
          ..moveTo(5.75, 12)
          ..lineTo(11.75, 12),
        trazo,
      );
  }

  @override
  bool shouldRepaint(_PintorTelemedicina old) => old.color != color;
}

Widget logoAplicacion(String ruta, {double size = 24}) => switch (ruta) {
  'telemedicina/' => CustomPaint(
    key: const ValueKey('icono-telemedicina'),
    size: Size.square(size),
    painter: const _PintorTelemedicina(ColoresMarca.marca),
  ),
  'aerospace/' => ClipOval(child: LogoMenu.aerospace.icono(size)),
  'videoscope/' => LogoMenu.videoScope.icono(size),
  'videoscopestudio/' => LogoMenu.studio.icono(size),
  'sello/' => Icon(
    Icons.verified_outlined,
    size: size,
    color: ColoresMarca.marca,
  ),
  'calculadoras/' => Icon(
    Icons.calculate_outlined,
    size: size,
    color: ColoresMarca.marca,
  ),
  'academia/' => Icon(
    Icons.school_outlined,
    size: size,
    color: ColoresMarca.marca,
  ),
  'videoscopefilms/' => ClipOval(child: LogoMenu.films.icono(size)),
  _ => LogoVierordt(size: size),
};
