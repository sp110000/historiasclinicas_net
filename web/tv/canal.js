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
  {
    id: 'rcn-novelas',
    nombre: 'RCN Novelas',
    senal: 'https://cdnlive.klicgo.net/rcnnovelas/live/playlist.m3u8',
  },
  {
    id: 'red-plus',
    nombre: 'Red+',
    senal: 'https://inforedvos.lcdn.claro.net.co/Content/HLS_HLS_DIR/Live/channel(REDMASHDWEB)/master.m3u8',
  },
  {
    id: 'amc-es',
    nombre: 'AMC en Español',
    senal: 'https://amc-amcespanol-1-us.plex.wurl.tv/playlist.m3u8',
  },
  {
    id: 'azteca-int',
    nombre: 'Azteca Internacional',
    senal: 'https://azt-mun.otteravision.com/azt/mun/mun.m3u8',
  },
  {
    id: 'runtime-es',
    nombre: 'Runtime Español',
    senal: 'https://run-rt-uh-roku.otteravision.com/run/rt_uh/rt_uh.m3u8',
  },
  {
    id: 'canal-cine-dios',
    nombre: 'Canal Cine Dios',
    senal: 'https://canal.mediaserver.com.co/live/cinedios.m3u8',
  },
  {
    id: 'boreal',
    nombre: 'Boreal',
    senal: 'https://edge.essastream.com/borealtelevision/tracks-v1a1/mono.m3u8',
  },
  {
    id: 'cindie',
    nombre: 'CINDIE TV',
    senal: 'https://cc-hqw8u5r1nshjc.akamaized.net/scheduler/scheduleMaster/352.m3u8',
  },
  {
    id: 'clan',
    nombre: 'Clan Internacional',
    senal: 'https://rtvelivestream-rtveplayplus.rtve.es/rtvesec/int/clan_int_main_1080.m3u8',
  },
  {
    id: 'tl-plus',
    nombre: 'TL+',
    senal: 'https://cdn.40mediagroup.com/live/c7eds/TLMasSV/SA_LIVE_hls_enc/master.m3u8',
  },
  {
    id: 'buzzr',
    nombre: 'Buzzr',
    senal: 'https://buzzrota-ono.amagi.tv/playlist720p.m3u8',
  },
  {
    id: 'bicolor',
    nombre: 'Bicolor+',
    senal: 'https://live-evg10.tv360.bitel.com.pe/bitel/bicolorfree_abr/playlist.m3u8',
  },
  {
    id: 'showsport',
    nombre: 'Canal Showsport',
    senal: 'https://livestream.lumpentv.com.ar/hls/lumpen.m3u8',
  },
  {
    id: 'sports-first',
    nombre: 'Sports First TV',
    senal: 'https://do5w74cshknmq.cloudfront.net/scheduler/scheduleMaster/442.m3u8',
  },
  {
    id: 'world-poker',
    nombre: 'World Poker Tour',
    senal: 'https://amg00218-wptenterprisesi-worldpokertour-xumo-us.amagi.tv/playlist.m3u8',
  },
  {
    id: 'estrella-tv',
    nombre: 'Estrella TV',
    senal: 'https://estrellatv-oando.amagi.tv/playlist.m3u8',
  },
  {
    id: 'estrella-games',
    nombre: 'Estrella Games',
    senal: 'https://amg00567-amg00567c1-firetv-us-4124.playouts.now.amagi.tv/playlist.m3u8',
  },
  {
    id: 'itv-deportes',
    nombre: 'ITV Deportes',
    senal: 'https://thm-it-roku.otteravision.com/thm/it/it.m3u8',
  },
  {
    id: 'popcorn',
    nombre: 'Popcorn Central',
    senal: 'https://oly-ftvpc.otteravision.com/oly/ftvpc/ftvpc.m3u8',
  },
  {
    id: 'filmex-cine',
    nombre: 'Filmex',
    senal: 'https://filmex-filmex-xumo.amagi.tv/playlist.m3u8',
  },
  {
    id: 'mytime',
    nombre: 'MyTime Movie Network',
    senal: 'https://appletree-mytimespain-rakuten.amagi.tv/playlist.m3u8',
  },
  {
    id: 'failarmy',
    nombre: 'FailArmy',
    senal: 'https://failarmy-international-it.samsung.wurl.tv/playlist.m3u8',
  },
  {
    id: 'love-nature',
    nombre: 'Love Nature en Español',
    senal: 'https://amg01515-amg01515c17-vizio-us-10418.playouts.now.amagi.tv/playlist.m3u8',
  },
  {
    id: 'mr-bean',
    nombre: 'Mr Bean Animated',
    senal: 'https://amg00627-amg00627c23-samsung-au-4110.playouts.now.amagi.tv/playlist.m3u8',
  },
  {
    id: 'imagen',
    nombre: 'Imagen TV',
    senal: 'https://igd-it-runtime.otteravision.com/igd/it/it.m3u8',
  },
  {
    id: 'maxcine',
    nombre: 'Maxcine',
    senal: 'https://183.giatvcdn.com/giatvplayout7/giatv-208138/playlist.m3u8',
  },
  {
    id: 'maxcine-2',
    nombre: 'Maxcine 2',
    senal: 'https://183.giatvcdn.com/giatvplayout7/giatv-209163/playlist.m3u8',
  },
  {
    id: 'maxcine-family',
    nombre: 'Maxcine Family',
    senal: 'https://183.giatvcdn.com/giatvplayout7/giatv-208817/playlist.m3u8',
  },
  {
    id: 'maxcine-comedy',
    nombre: 'Maxcine Comedy',
    senal: 'https://183.giatvcdn.com/giatvplayout7/giatv-208730/playlist.m3u8',
  },
  {
    id: 'cinerama',
    nombre: 'Cinerama Television',
    senal: 'https://tv.cineramatvbo.com/hls/stream.m3u8',
  },
  {
    id: 'cine-sony',
    nombre: 'Cine Sony',
    senal: 'https://a-cdn.klowdtv.com/live1/cine_720p/playlist.m3u8',
  },
  {
    id: 'moviesphere',
    nombre: 'MovieSphere',
    senal: 'https://moviesphereuk-samsunguk.amagi.tv/playlist.m3u8',
  },
];
