// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:flutter/painting.dart';

/// Un canal en la cuadrícula. Su dirección está en `web/tv/canal.js`, con el
/// mismo [id]. El icono es un rótulo propio, no el logo del canal.
class CanalTv {
  const CanalTv(this.id, this.nombre, this.corto, this.color);

  final String id;
  final String nombre;
  final String corto;

  /// Fondo del icono; el texto va en blanco.
  final Color color;
}

const canalesTv = [
  CanalTv('dw', 'DW Español', 'DW', Color(0xFF05457F)),
  CanalTv('senal-colombia', 'Señal Colombia', 'Señal Col.', Color(0xFF9B1C4B)),
  CanalTv(
    'institucional',
    'Canal Institucional',
    'Institucional',
    Color(0xFF1F4E8C),
  ),
  CanalTv(
    'cnc-quilichao',
    'CNC Santander de Quilichao',
    'CNC Quilichao',
    Color(0xFFB3261E),
  ),
  CanalTv('france24', 'France 24 Español', 'France 24', Color(0xFF00617A)),
  CanalTv('rtve24h', 'RTVE 24 Horas', '24 Horas', Color(0xFFA63C06)),
  CanalTv('fifa', 'FIFA+ Español', 'FIFA+', Color(0xFF0B3D91)),
  CanalTv('redbull', 'Red Bull TV (inglés)', 'Red Bull TV', Color(0xFF8E1230)),
  CanalTv('bein', 'beIN Sports Xtra Español', 'beIN Xtra', Color(0xFF5B2A86)),
  CanalTv('rcn-mas', 'RCN Más', 'RCN Más', Color(0xFF7A5200)),
  CanalTv('tve-star', 'TVE Star', 'TVE Star', Color(0xFF374151)),
  CanalTv('bom-cine', 'Bom Cine', 'Bom Cine', Color(0xFF1F1F1F)),
  CanalTv('squirrel', 'Squirrel', 'Squirrel', Color(0xFF9A3412)),
  CanalTv('squirrel2', 'Squirrel 2', 'Squirrel 2', Color(0xFF7C2D12)),
  CanalTv('filmex', 'Filmex Clásico', 'Filmex', Color(0xFFA01818)),
  CanalTv('telepacifico', 'Telepacífico', 'Telepacífico', Color(0xFF1B6B3A)),
  CanalTv('teleislas', 'Teleislas', 'Teleislas', Color(0xFF00696B)),
  CanalTv('radionica', 'Radiónica', 'Radiónica', Color(0xFF7B1FA2)),
  CanalTv('euronews', 'Euronews Español', 'Euronews', Color(0xFF1A3C6E)),
  CanalTv('tve', 'TVE Internacional', 'TVE', Color(0xFF8A3B12)),
  CanalTv('umsa', 'UMSA TVU (Bolivia)', 'UMSA TVU', Color(0xFF8C1D40)),
  CanalTv(
    'tv-ug',
    'TV UG (Universidad de Guanajuato)',
    'TV UG',
    Color(0xFF3F4A9A),
  ),
  CanalTv('ilce', 'ILCE Summa Saberes', 'ILCE', Color(0xFF5D4037)),
  CanalTv('platzi', 'Platzi TV', 'Platzi', Color(0xFF2E6B1F)),
  CanalTv('rcn-novelas', 'RCN Novelas', 'RCN Novelas', Color(0xFF880E4F)),
  CanalTv('red-plus', 'Red+', 'Red+', Color(0xFFB71C1C)),
  CanalTv('amc-es', 'AMC en Español', 'AMC es', Color(0xFF212121)),
  CanalTv('azteca-int', 'Azteca Internacional', 'Azteca', Color(0xFF004D40)),
  CanalTv('runtime-es', 'Runtime Español', 'Runtime', Color(0xFF311B92)),
  CanalTv('canal-cine-dios', 'Canal Cine Dios', 'Cine Dios', Color(0xFF6D4C00)),
  CanalTv('boreal', 'Boreal', 'Boreal', Color(0xFF1565C0)),
  CanalTv('cindie', 'CINDIE TV', 'CINDIE', Color(0xFF795548)),
  CanalTv('clan', 'Clan Internacional', 'Clan', Color(0xFF8B3A00)),
  CanalTv('tl-plus', 'TL+', 'TL+', Color(0xFF7B1FA2)),
  CanalTv('buzzr', 'Buzzr (inglés)', 'Buzzr', Color(0xFF795548)),
  CanalTv('bicolor', 'Bicolor+ (Perú)', 'Bicolor+', Color(0xFFA80000)),
  CanalTv(
    'showsport',
    'Canal Showsport (Argentina)',
    'Showsport',
    Color(0xFF005005),
  ),
  CanalTv(
    'sports-first',
    'Sports First TV (inglés)',
    'Sports 1st',
    Color(0xFF0D47A1),
  ),
  CanalTv('world-poker', 'World Poker Tour (inglés)', 'WPT', Color(0xFF1B5E20)),
  CanalTv('estrella-tv', 'Estrella TV', 'Estrella TV', Color(0xFF7A1F5C)),
  CanalTv('estrella-games', 'Estrella Games', 'Est. Games', Color(0xFF5A3A00)),
  CanalTv('itv-deportes', 'ITV Deportes', 'ITV Dep.', Color(0xFF14532D)),
  CanalTv('popcorn', 'Popcorn Central', 'Popcorn', Color(0xFF7F1D1D)),
  CanalTv('filmex-cine', 'Filmex', 'Filmex Cine', Color(0xFF4A1D1D)),
  CanalTv('mytime', 'MyTime Movie Network', 'MyTime', Color(0xFF4C1D95)),
  CanalTv('failarmy', 'FailArmy', 'FailArmy', Color(0xFF334155)),
  CanalTv(
    'love-nature',
    'Love Nature en Español',
    'Love Nature',
    Color(0xFF1F5F3A),
  ),
  CanalTv(
    'mr-bean',
    'Mr Bean Animated (inglés)',
    'Mr. Bean',
    Color(0xFF6B3F10),
  ),
  CanalTv('imagen', 'Imagen TV', 'Imagen TV', Color(0xFF1E3A5F)),
  CanalTv('maxcine', 'Maxcine', 'Maxcine', Color(0xFF4A148C)),
  CanalTv('maxcine-2', 'Maxcine 2', 'Maxcine 2', Color(0xFF311B92)),
  CanalTv(
    'maxcine-family',
    'Maxcine Family',
    'Maxcine Fam.',
    Color(0xFF1A237E),
  ),
  CanalTv(
    'maxcine-comedy',
    'Maxcine Comedy',
    'Maxcine Com.',
    Color(0xFF4E342E),
  ),
  CanalTv('cinerama', 'Cinerama Television', 'Cinerama', Color(0xFF0D47A1)),
  CanalTv('cine-sony', 'Cine Sony', 'Cine Sony', Color(0xFF263238)),
  CanalTv(
    'moviesphere',
    'MovieSphere (inglés)',
    'MovieSphere',
    Color(0xFF5D4037),
  ),
];

/// Las pestañas de la televisión. El orden es el de la fila de filtros.
enum CategoriaTv {
  noticias('Noticias'),
  deportes('Deportes'),
  cine('Cine'),
  entretenimiento('Entretenimiento'),
  cultura('Cultura'),
  educacion('Educación'),
  infantil('Infantil'),
  documentales('Documentales');

  const CategoriaTv(this.etiqueta);

  final String etiqueta;
}

const _categorias = <String, CategoriaTv>{
  'dw': CategoriaTv.noticias,
  'france24': CategoriaTv.noticias,
  'rtve24h': CategoriaTv.noticias,
  'euronews': CategoriaTv.noticias,
  'fifa': CategoriaTv.deportes,
  'redbull': CategoriaTv.deportes,
  'bein': CategoriaTv.deportes,
  'bicolor': CategoriaTv.deportes,
  'showsport': CategoriaTv.deportes,
  'sports-first': CategoriaTv.deportes,
  'world-poker': CategoriaTv.deportes,
  'itv-deportes': CategoriaTv.deportes,
  'bom-cine': CategoriaTv.cine,
  'squirrel': CategoriaTv.cine,
  'squirrel2': CategoriaTv.cine,
  'filmex': CategoriaTv.cine,
  'amc-es': CategoriaTv.cine,
  'runtime-es': CategoriaTv.cine,
  'canal-cine-dios': CategoriaTv.cine,
  'boreal': CategoriaTv.cine,
  'cindie': CategoriaTv.cine,
  'popcorn': CategoriaTv.cine,
  'filmex-cine': CategoriaTv.cine,
  'mytime': CategoriaTv.cine,
  'maxcine': CategoriaTv.cine,
  'maxcine-2': CategoriaTv.cine,
  'maxcine-family': CategoriaTv.cine,
  'maxcine-comedy': CategoriaTv.cine,
  'cinerama': CategoriaTv.cine,
  'cine-sony': CategoriaTv.cine,
  'moviesphere': CategoriaTv.cine,
  'cnc-quilichao': CategoriaTv.entretenimiento,
  'rcn-mas': CategoriaTv.entretenimiento,
  'tve-star': CategoriaTv.entretenimiento,
  'telepacifico': CategoriaTv.entretenimiento,
  'teleislas': CategoriaTv.entretenimiento,
  'tve': CategoriaTv.entretenimiento,
  'rcn-novelas': CategoriaTv.entretenimiento,
  'red-plus': CategoriaTv.entretenimiento,
  'azteca-int': CategoriaTv.entretenimiento,
  'tl-plus': CategoriaTv.entretenimiento,
  'buzzr': CategoriaTv.entretenimiento,
  'estrella-tv': CategoriaTv.entretenimiento,
  'estrella-games': CategoriaTv.entretenimiento,
  'failarmy': CategoriaTv.entretenimiento,
  'imagen': CategoriaTv.entretenimiento,
  'senal-colombia': CategoriaTv.cultura,
  'institucional': CategoriaTv.cultura,
  'radionica': CategoriaTv.cultura,
  'umsa': CategoriaTv.educacion,
  'tv-ug': CategoriaTv.educacion,
  'ilce': CategoriaTv.educacion,
  'platzi': CategoriaTv.educacion,
  'clan': CategoriaTv.infantil,
  'mr-bean': CategoriaTv.infantil,
  'love-nature': CategoriaTv.documentales,
};

/// La categoría de [id], o entretenimiento si no está en el mapa.
CategoriaTv categoriaDe(String id) =>
    _categorias[id] ?? CategoriaTv.entretenimiento;
