// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// QUÉ SE TRANSMITE: la dirección de cada canal. Su icono en la cuadrícula está
// en lib/features/consultorio/television/canales.dart, con el mismo `id`.
// Siempre HTTPS, y solo señales del propio canal. Ver docs/TELEVISION.md.
//
//   Señal en vivo:   { id, nombre, senal: 'https://….m3u8' }
//   Canal propio sin computador encendido (videos en bucle, y todos ven lo
//   mismo a la misma hora):
//                    { id, nombre, programa: [{ titulo, url: 'https://….mp4', segundos: 1800 }] }
globalThis.CANALES = [
  {
    id: 'dw',
    nombre: 'DW Español',
    senal: 'https://dwamdstream104.akamaized.net/hls/live/2015530/dwstream104/index.m3u8',
  },
  {
    id: 'senal-colombia',
    nombre: 'Señal Colombia',
    senal: 'https://streaming.rtvc.gov.co/TV_Senal_Colombia_live/smil:live.smil/playlist.m3u8',
  },
  {
    id: 'institucional',
    nombre: 'Canal Institucional',
    senal: 'https://streaming.rtvc.gov.co/TV_CanalInstitucional_live/smil:live.smil/playlist.m3u8',
  },
  {
    id: 'cnc-quilichao',
    nombre: 'CNC Santander de Quilichao',
    senal: 'https://video.ejeserver.com/live/cncsantander.m3u8',
  },
  {
    id: 'france24',
    nombre: 'France 24 Español',
    senal: 'https://live.france24.com/hls/live/2037220-b/F24_ES_HI_HLS/master_5000.m3u8',
  },
  {
    id: 'rtve24h',
    nombre: 'RTVE 24 Horas',
    senal: 'https://rtvelivestream.rtve.es/rtvesec/24h/24h_main_dvr.m3u8',
  },
  {
    id: 'fifa',
    nombre: 'FIFA+ Español',
    senal: 'https://6c849fb3.wurl.com/master/f36d25e7e52f1ba8d7e56eb859c636563214f541/TEctbXhfRklGQVBsdXNTcGFuaXNoLTFfSExT/playlist.m3u8',
  },
  {
    id: 'redbull',
    nombre: 'Red Bull TV (inglés)',
    senal: 'https://freqsyndlin.redbull.com/644/vizio/hls/master/playlist.m3u8',
  },
  {
    id: 'bein',
    nombre: 'beIN Sports Xtra Español',
    senal: 'https://bein-esp-xumo.amagi.tv/playlist.m3u8',
  },
  {
    id: 'rcn-mas',
    nombre: 'RCN Más',
    senal: 'https://rcntv-rcnmas-1-us.plex.wurl.tv/playlist.m3u8',
  },
  {
    id: 'tve-star',
    nombre: 'TVE Star',
    senal: 'https://rtvelivestream-rtveplayplus.rtve.es/rtvesec/int/star_main_dvr_1080.m3u8',
  },
  {
    id: 'bom-cine',
    nombre: 'Bom Cine',
    senal: 'https://squirrel.cdn.plenitas.pro/bomcine/hls/master.m3u8',
  },
  {
    id: 'squirrel',
    nombre: 'Squirrel',
    senal: 'https://squirrel.cdn.plenitas.pro/squirrel-es/hls/master.m3u8',
  },
  {
    id: 'squirrel2',
    nombre: 'Squirrel 2',
    senal: 'https://squirrel.cdn.plenitas.pro/squirreldos/hls/master.m3u8',
  },
  {
    id: 'filmex',
    nombre: 'Filmex Clásico',
    senal: 'https://filmex-filmexclasico-xumo.amagi.tv/playlist.m3u8',
  },
  {
    id: 'telepacifico',
    nombre: 'Telepacífico',
    senal: 'https://play.cdn.enetres.net/6E5C615AA5FF4123ACAF0DAB57B7B8DC021/022/playlist.m3u8',
  },
  {
    id: 'teleislas',
    nombre: 'Teleislas',
    senal: 'https://5ab772334c39c.streamlock.net/live-teleislas/teleislas/playlist.m3u8',
  },
  {
    id: 'radionica',
    nombre: 'Radiónica',
    senal: 'https://streaming.rtvc.gov.co/TV_Radionica_live/live-750/playlist.m3u8',
  },
  {
    id: 'euronews',
    nombre: 'Euronews Español',
    senal: 'https://cdn-euronews.akamaized.net/live/eds/euronews-es/25053/index.m3u8',
  },
  {
    id: 'tve',
    nombre: 'TVE Internacional',
    senal: 'https://rtvelivestream-rtveplayplus.rtve.es/rtvesec/int/tvei_ame_main_576.m3u8',
  },
  {
    id: 'umsa',
    nombre: 'UMSA TVU (Bolivia)',
    senal: 'https://edge.enhdtv.com/8026/index.m3u8',
  },
  {
    id: 'tv-ug',
    nombre: 'TV UG (Universidad de Guanajuato)',
    senal: 'https://5ca3e84a76d30.streamlock.net/universidadgto/videouniversidadgto/playlist.m3u8',
  },
  {
    id: 'ilce',
    nombre: 'ILCE Summa Saberes',
    senal: 'https://live-ilce.ovp-vivaro.digital/ovp-origin-abr/ngrp:6359ef999f3fb_all/playlist.m3u8',
  },
  {
    id: 'platzi',
    nombre: 'Platzi TV',
    senal: 'https://mdstrm.com/live-stream-playlist/629a63ae8df27c082901f78b.m3u8',
  },
];
