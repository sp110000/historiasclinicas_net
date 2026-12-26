// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;

import '../../../app/tema.dart';
import '../../../core/vierordt/abrir_vierordt.dart';
import '../../../core/vierordt/logo_vierordt.dart';

/// Releases de Vierordt (github.com/sp110000/vierordt). Los nombres de los
/// ficheros son FIJOS (los publica su `.github/workflows/release.yml`) y
/// `latest/download` siempre apunta a la última versión.
const _releases = 'https://github.com/sp110000/vierordt/releases';
const _ultima = '$_releases/latest/download';

const _apk = 'vierordt-android-arm64.apk';
const _zip = 'vierordt-windows-x64.zip';
const _tgz = 'vierordt-linux-x64.tar.gz';

/// Datos de la última versión publicada. Los escribe `pages.yml` al publicar
/// el sitio (`vierordt/release.json`, a partir de la API de GitHub y del
/// CHANGELOG de Vierordt): el navegador no puede consultar GitHub (la CSP
/// solo permite `connect-src 'self'`). Sin ese fichero la página funciona
/// igual y omite versión, fecha, tamaños y novedades.
class DatosVersion {
  const DatosVersion({
    required this.version,
    this.fecha,
    this.tamanos = const {},
    this.novedades = const [],
  });

  final String version;
  final DateTime? fecha;
  final Map<String, int> tamanos;
  final List<String> novedades;

  factory DatosVersion.fromJson(Map<String, dynamic> j) => DatosVersion(
    version: '${j['version'] ?? ''}'.replaceFirst(RegExp('^v'), ''),
    fecha: DateTime.tryParse('${j['fecha'] ?? ''}'),
    tamanos: {
      for (final e in ((j['tamanos'] as Map?) ?? const {}).entries)
        '${e.key}': (e.value as num).toInt(),
    },
    novedades: [for (final n in (j['novedades'] as List?) ?? const []) '$n'],
  );
}

Future<DatosVersion?> cargarDatosVersion() async {
  if (!kIsWeb) return null;
  try {
    final r = await http
        .get(Uri.base.resolve('vierordt/release.json'))
        .timeout(const Duration(seconds: 8));
    if (r.statusCode != 200) return null;
    final d = DatosVersion.fromJson(
      jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>,
    );
    return d.version.isEmpty ? null : d;
  } catch (_) {
    return null;
  }
}

String formatoTamano(int bytes) => '${(bytes / 1048576).round()} MB';

const _meses = [
  'ene',
  'feb',
  'mar',
  'abr',
  'may',
  'jun',
  'jul',
  'ago',
  'sep',
  'oct',
  'nov',
  'dic',
];

String formatoFecha(DateTime f) {
  final l = f.toLocal();
  return '${l.day} ${_meses[l.month - 1]} ${l.year}';
}

class _Plataforma {
  const _Plataforma({
    required this.nombre,
    required this.icono,
    required this.detalle,
    required this.instrucciones,
    this.fichero,
  });

  final String nombre;
  final IconData icono;
  final String detalle;
  final String instrucciones;
  final String? fichero; // null: sin instalador (se abre la web)
}

const _android = _Plataforma(
  nombre: 'Android',
  icono: Icons.smartphone_outlined,
  detalle: 'Teléfonos y tabletas de 64 bits · APK',
  instrucciones:
      'Descarga el APK en el teléfono y ábrelo. Android pedirá permitir '
      'instalar apps de este origen. Recomendado: 6 GB de RAM o más.',
  fichero: _apk,
);
const _windows = _Plataforma(
  nombre: 'Windows',
  icono: Icons.desktop_windows_outlined,
  detalle: 'Windows 10 y 11 de 64 bits · ZIP',
  instrucciones:
      'Descomprime el ZIP y ejecuta vierordt/vierordt.exe. Si SmartScreen '
      'avisa, pulsa «Más información» → «Ejecutar de todas formas».',
  fichero: _zip,
);
const _linux = _Plataforma(
  nombre: 'Linux',
  icono: Icons.terminal,
  detalle: 'x64 · tar.gz',
  instrucciones:
      'Descomprime y ejecuta vierordt/vierordt. Necesita GTK 3 (ya viene en '
      'casi todos los escritorios).',
  fichero: _tgz,
);
const _apple = _Plataforma(
  nombre: 'macOS e iOS',
  icono: Icons.laptop_mac_outlined,
  detalle: 'Próximamente',
  instrucciones:
      'Todavía no hay instalador: mientras tanto, usa Intelligence en Safari o '
      'Chrome.',
);

/// Instaladores de Vierordt, la IA local y sin conexión, para cada plataforma.
class DescargasPage extends StatefulWidget {
  const DescargasPage({super.key, this.cargar = cargarDatosVersion});

  final Future<DatosVersion?> Function() cargar;

  @override
  State<DescargasPage> createState() => _DescargasPageState();
}

class _DescargasPageState extends State<DescargasPage> {
  DatosVersion? _datos;
  final _claveLista = GlobalKey();

  @override
  void initState() {
    super.initState();
    widget.cargar().then((d) {
      if (mounted && d != null) setState(() => _datos = d);
    });
  }

  /// Plataforma del equipo (en web, Flutter la deduce del navegador).
  _Plataforma get _detectada => switch (defaultTargetPlatform) {
    TargetPlatform.android => _android,
    TargetPlatform.windows => _windows,
    TargetPlatform.linux => _linux,
    _ => _apple,
  };

  void _descargar(_Plataforma p) => p.fichero == null
      ? abrirVierordt()
      : abrirEnlace('$_ultima/${p.fichero}');

  String _detalle(_Plataforma p) {
    final t = _datos?.tamanos[p.fichero];
    return t == null ? p.detalle : '${p.detalle} · ${formatoTamano(t)}';
  }

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.sizeOf(context).width;
    final movil = ancho < 700;
    final dosColumnas = ancho >= 1100;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Volver a la tienda',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/tienda'),
        ),
        title: const Text(
          'Descargas',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(movil ? 16 : 40, 24, movil ? 16 : 40, 56),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _cabecera(movil),
                const SizedBox(height: 28),
                const Divider(height: 1, color: ColoresMarca.borde),
                _Datos(datos: _datos, movil: movil),
                const Divider(height: 1, color: ColoresMarca.borde),
                const SizedBox(height: 32),
                const _Titulo('Vista previa'),
                const SizedBox(height: 14),
                const _VistaPrevia(),
                const SizedBox(height: 36),
                if (dosColumnas)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 3, child: _lista()),
                      const SizedBox(width: 48),
                      Expanded(flex: 2, child: _acercaDe()),
                    ],
                  )
                else ...[
                  _lista(),
                  const SizedBox(height: 36),
                  _acercaDe(),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _cabecera(bool movil) {
    final p = _detectada;
    final logo = LogoVierordt(size: movil ? 88 : 150);
    final textos = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Intelligence',
          style: TextStyle(
            fontSize: movil ? 34 : 44,
            fontWeight: FontWeight.w700,
            color: ColoresMarca.tinta,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Tu asistente clínico, sin internet',
          style: TextStyle(fontSize: 19, color: ColoresMarca.tintaSuave),
        ),
        const SizedBox(height: 2),
        const Text(
          'historiasclinicas.net',
          style: TextStyle(fontSize: 15, color: ColoresMarca.primario),
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          children: [
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: ColoresMarca.marca,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 18,
                ),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
                shape: const StadiumBorder(),
              ),
              onPressed: () => _descargar(p),
              icon: Icon(
                p.fichero == null ? Icons.open_in_new : Icons.download_outlined,
              ),
              label: Text(
                p.fichero == null
                    ? 'Usar en el navegador'
                    : 'Descargar para ${p.nombre}',
              ),
            ),
            if (p.fichero != null)
              TextButton(
                style: TextButton.styleFrom(
                  backgroundColor: ColoresMarca.neutroFondo,
                  foregroundColor: ColoresMarca.tinta,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 18,
                  ),
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                  shape: const StadiumBorder(),
                ),
                onPressed: abrirVierordt,
                child: const Text('Usar en el navegador'),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              p == _apple
                  ? 'Aún no hay instalador para este equipo · '
                  : 'Detectamos ${p.nombre} en este equipo · ',
              style: const TextStyle(color: ColoresMarca.textoSuave),
            ),
            InkWell(
              onTap: () {
                final c = _claveLista.currentContext;
                if (c != null) {
                  Scrollable.ensureVisible(
                    c,
                    duration: const Duration(milliseconds: 300),
                  );
                }
              },
              child: const Text(
                'Otras plataformas',
                style: TextStyle(color: ColoresMarca.primario),
              ),
            ),
          ],
        ),
      ],
    );
    if (movil) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [logo, const SizedBox(height: 16), textos],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        logo,
        const SizedBox(width: 32),
        Expanded(child: textos),
      ],
    );
  }

  Widget _lista() => Column(
    key: _claveLista,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _Titulo('Disponible para'),
      const SizedBox(height: 8),
      for (final (i, p) in [_windows, _android, _linux, _apple].indexed) ...[
        if (i > 0) const Divider(height: 1, color: ColoresMarca.borde),
        _FilaPlataforma(
          plataforma: p,
          detalle: _detalle(p),
          destacada: p == _detectada,
          alPulsar: () => _descargar(p),
        ),
      ],
      const SizedBox(height: 16),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: () => abrirEnlace(_releases),
          child: const Text(
            'Todas las versiones',
            style: TextStyle(fontSize: 15),
          ),
        ),
      ),
    ],
  );

  Widget _acercaDe() {
    final d = _datos;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Titulo('Acerca de'),
        const SizedBox(height: 12),
        const Text(
          'Intelligence es una inteligencia artificial que funciona en tu equipo, '
          'sin conexión: ni tus preguntas ni tus documentos salen de él. Es '
          'una aplicación aparte y no recibe nada del consultorio.',
          style: TextStyle(
            fontSize: 16,
            height: 1.5,
            color: ColoresMarca.tintaSuave,
          ),
        ),
        if (d != null && d.novedades.isNotEmpty) ...[
          const SizedBox(height: 32),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              const Expanded(child: _Titulo('Novedades')),
              Text(
                'Versión ${d.version}',
                style: const TextStyle(color: ColoresMarca.textoSuave),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final n in d.novedades)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('•  ', style: TextStyle(fontSize: 16)),
                  Expanded(
                    child: Text(
                      n,
                      style: const TextStyle(fontSize: 15, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
        ],
        const SizedBox(height: 28),
        Container(
          padding: const EdgeInsets.all(22),
          decoration: const BoxDecoration(
            color: ColoresMarca.neutroFondo,
            borderRadius: BorderRadius.all(Radius.circular(18)),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.verified_user_outlined,
                size: 30,
                color: ColoresMarca.tinta,
              ),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sin datos recolectados',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'El desarrollador no recibe tus preguntas, tus '
                      'documentos ni datos de tus pacientes.',
                      style: TextStyle(
                        color: ColoresMarca.textoSuave,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Titulo extends StatelessWidget {
  const _Titulo(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) => Text(
    texto,
    style: const TextStyle(
      fontSize: 24,
      fontWeight: FontWeight.w600,
      color: ColoresMarca.tinta,
    ),
  );
}

/// Fila de seis datos bajo la cabecera.
class _Datos extends StatelessWidget {
  const _Datos({required this.datos, required this.movil});
  final DatosVersion? datos;
  final bool movil;

  @override
  Widget build(BuildContext context) {
    final d = datos;
    final celdas = <Widget>[
      const _Dato(
        rotulo: 'Privacidad',
        icono: Icons.verified_user_outlined,
        pie: 'Sin datos recolectados',
      ),
      const _Dato(
        rotulo: 'Conexión',
        valor: 'Offline',
        pie: 'Todo en tu equipo',
      ),
      const _Dato(
        rotulo: 'Plataformas',
        valor: '3 + web',
        pie: 'Android, Windows, Linux',
      ),
      const _Dato(rotulo: 'Idioma', valor: 'ES', pie: 'Español'),
      if (d != null)
        _Dato(
          rotulo: 'Versión',
          valor: d.version,
          pie: d.fecha == null ? '' : formatoFecha(d.fecha!),
        ),
      const _Dato(rotulo: 'Memoria', valor: '6 GB', pie: 'RAM recomendada'),
    ];
    if (movil) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Wrap(
          children: [
            for (final c in celdas)
              FractionallySizedBox(widthFactor: 0.5, child: c),
          ],
        ),
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, c) in celdas.indexed) ...[
            if (i > 0)
              const VerticalDivider(
                width: 1,
                indent: 24,
                endIndent: 24,
                color: ColoresMarca.borde,
              ),
            Expanded(child: c),
          ],
        ],
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato({
    required this.rotulo,
    this.valor,
    this.icono,
    required this.pie,
  });
  final String rotulo;
  final String? valor;
  final IconData? icono;
  final String pie;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 8),
      child: Column(
        children: [
          Text(rotulo, style: const TextStyle(color: ColoresMarca.textoSuave)),
          const SizedBox(height: 6),
          SizedBox(
            height: 34,
            child: Center(
              child: icono != null
                  ? Icon(icono, size: 28, color: ColoresMarca.tintaSuave)
                  : Text(
                      valor!,
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w600,
                        color: ColoresMarca.tintaSuave,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            pie,
            textAlign: TextAlign.center,
            style: const TextStyle(color: ColoresMarca.textoSuave),
          ),
        ],
      ),
    );
  }
}

/// Capturas reales de Intelligence (web, v1.3.9).
class _VistaPrevia extends StatelessWidget {
  const _VistaPrevia();

  static const _imagenes = [
    ('assets/vierordt/vista_1.jpg', 1280 / 800, 'Chat en escritorio'),
    ('assets/vierordt/vista_2.jpg', 1280 / 800, 'Fuentes: tus documentos'),
    ('assets/vierordt/vista_3.jpg', 390 / 800, 'Intelligence en el teléfono'),
    ('assets/vierordt/vista_4.jpg', 1280 / 800, 'Ajustes'),
  ];

  @override
  Widget build(BuildContext context) {
    final alto = MediaQuery.sizeOf(context).width < 700 ? 220.0 : 300.0;
    return SizedBox(
      height: alto,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _imagenes.length,
        separatorBuilder: (_, _) => const SizedBox(width: 20),
        itemBuilder: (context, i) {
          final (ruta, proporcion, descripcion) = _imagenes[i];
          return Semantics(
            image: true,
            label: descripcion,
            child: Container(
              width: alto * proporcion,
              decoration: BoxDecoration(
                border: Border.all(color: ColoresMarca.borde),
                borderRadius: const BorderRadius.all(Radius.circular(14)),
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.asset(ruta, fit: BoxFit.cover),
            ),
          );
        },
      ),
    );
  }
}

class _FilaPlataforma extends StatelessWidget {
  const _FilaPlataforma({
    required this.plataforma,
    required this.detalle,
    required this.destacada,
    required this.alPulsar,
  });

  final _Plataforma plataforma;
  final String detalle;
  final bool destacada;
  final VoidCallback alPulsar;

  @override
  Widget build(BuildContext context) {
    final p = plataforma;
    final instalador = p.fichero != null;
    final estilo = FilledButton.styleFrom(
      backgroundColor: !instalador
          ? ColoresMarca.neutroFondo
          : destacada
          ? ColoresMarca.marca
          : ColoresMarca.tinte,
      foregroundColor: !instalador
          ? ColoresMarca.tinta
          : destacada
          ? Colors.white
          : ColoresMarca.tinteTexto,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      shape: const StadiumBorder(),
    );
    final estrecho = MediaQuery.sizeOf(context).width < 600;
    final boton = FilledButton(
      style: estilo,
      onPressed: alPulsar,
      child: Text(instalador ? 'Descargar' : 'Abrir Intelligence'),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: const BoxDecoration(
              color: ColoresMarca.neutroFondo,
              borderRadius: BorderRadius.all(Radius.circular(14)),
            ),
            child: Icon(p.icono, size: 28, color: ColoresMarca.tintaSuave),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.nombre,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: ColoresMarca.tinta,
                  ),
                ),
                const SizedBox(height: 2),
                Text(detalle, style: const TextStyle(fontSize: 15)),
                const SizedBox(height: 4),
                Text(
                  p.instrucciones,
                  style: const TextStyle(
                    color: ColoresMarca.textoSuave,
                    height: 1.4,
                  ),
                ),
                if (estrecho) ...[const SizedBox(height: 10), boton],
              ],
            ),
          ),
          if (!estrecho) ...[const SizedBox(width: 16), boton],
        ],
      ),
    );
  }
}
