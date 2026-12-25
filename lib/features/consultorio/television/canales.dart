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
];
