// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../../app/tema.dart';
import '../../../core/vierordt/logo_vierordt.dart';
import '../../../core/widgets/icono_animado.dart';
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
    nombre: 'Lili',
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
  'vierordt/' => 'https://lili.historiasclinicas.net/',
  'videoscope/' => _urlVideoScope,
  'videoscopestudio/' => _urlVideoScopeStudio,
  'videoscopefilms/' => _urlVideoScopeFilms,
  'aerospace/' => _urlAerospace,
  _ => throw ArgumentError.value(ruta),
};

/// Las miniaturas de las apps flotan un poco: no tienen piezas que mover.
Widget _flotar(int turno, bool encima, Widget logo) => Gesto(
  turno: turno,
  encima: encima,
  construir: (p) {
    final sube = math.sin(math.pi * p);
    return Transform.translate(
      offset: Offset(0, -2 * sube),
      child: Transform.rotate(
        angle: .16 * math.sin(4 * math.pi * p) * (1 - p),
        child: Transform.scale(scale: 1 + .08 * sube, child: logo),
      ),
    );
  },
);

Widget logoAplicacion(String ruta, {double size = 24, bool encima = false}) {
  Widget icono(DibujoIcono d) => IconoAnimado(
    d,
    key: ValueKey('icono-${d.name}'),
    size: size,
    color: ColoresMarca.marca,
    encima: encima,
  );
  return switch (ruta) {
    'telemedicina/' => icono(DibujoIcono.telemedicina),
    'academia/' => icono(DibujoIcono.academia),
    'calculadoras/' => icono(DibujoIcono.calculadoras),
    'sello/' => icono(DibujoIcono.sello),
    'videoscope/' => _flotar(1, encima, LogoMenu.videoScope.icono(size)),
    'videoscopestudio/' => _flotar(3, encima, LogoMenu.studio.icono(size)),
    'videoscopefilms/' => _flotar(
      5,
      encima,
      ClipOval(child: LogoMenu.films.icono(size)),
    ),
    'aerospace/' => _flotar(
      7,
      encima,
      ClipOval(child: LogoMenu.aerospace.icono(size)),
    ),
    _ => LogoVierordt(size: size),
  };
}
