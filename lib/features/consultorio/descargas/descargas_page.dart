// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:flutter/material.dart';

import '../../../app/tema.dart';
import '../../../core/vierordt/abrir_vierordt.dart';
import '../widgets/comunes.dart';

/// Releases de Vierordt (github.com/sp110000/vierordt). Los nombres de los
/// ficheros son FIJOS (los publica su `.github/workflows/release.yml`) y
/// `latest/download` siempre apunta a la última versión.
const _releases = 'https://github.com/sp110000/vierordt/releases';
const _ultima = '$_releases/latest/download';

/// Instaladores de Vierordt, la IA local y sin conexión, para cada plataforma.
class DescargasPage extends StatelessWidget {
  const DescargasPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Descargas',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: CuerpoConsultorio(
        children: [
          const Text(
            'Vierordt es una inteligencia artificial que funciona en tu '
            'equipo, sin conexión: ni tus preguntas ni tus documentos salen de '
            'él. Es una aplicación aparte: no recibe nada del consultorio.',
            style: TextStyle(color: ColoresMarca.textoSuave, height: 1.4),
          ),
          const SizedBox(height: 16),
          _Plataforma(
            icono: Icons.android,
            titulo: 'Android',
            subtitulo: 'Teléfonos y tabletas de 64 bits · APK',
            texto:
                'Descarga el APK en el teléfono y ábrelo. Android pedirá '
                'permitir instalar apps de este origen. Recomendado: 6 GB de '
                'RAM o más.',
            accion: 'Descargar APK',
            alPulsar: () => abrirEnlace('$_ultima/vierordt-android-arm64.apk'),
          ),
          const SizedBox(height: 16),
          _Plataforma(
            icono: Icons.desktop_windows_outlined,
            titulo: 'Windows',
            subtitulo: 'Windows 10 y 11 de 64 bits · ZIP',
            texto:
                'Descomprime la carpeta completa y ejecuta vierordt.exe. Si '
                'SmartScreen avisa, pulsa «Más información» → «Ejecutar de '
                'todas formas».',
            accion: 'Descargar para Windows',
            alPulsar: () => abrirEnlace('$_ultima/vierordt-windows-x64.zip'),
          ),
          const SizedBox(height: 16),
          _Plataforma(
            icono: Icons.terminal,
            titulo: 'Linux',
            subtitulo: 'x64 · tar.gz',
            texto:
                'Descomprime y ejecuta vierordt/vierordt. Necesita GTK 3 (ya '
                'viene en casi todos los escritorios).',
            accion: 'Descargar para Linux',
            alPulsar: () => abrirEnlace('$_ultima/vierordt-linux-x64.tar.gz'),
          ),
          const SizedBox(height: 16),
          const _Plataforma(
            icono: Icons.apple,
            titulo: 'macOS e iOS',
            subtitulo: 'Próximamente',
            texto:
                'Todavía no hay instalador: mientras tanto, usa Vierordt desde '
                'el menú, en Safari o Chrome.',
          ),
          const SizedBox(height: 20),
          Center(
            child: TextButton.icon(
              onPressed: () => abrirEnlace(_releases),
              icon: const Icon(Icons.history),
              label: const Text('Todas las versiones'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Plataforma extends StatelessWidget {
  const _Plataforma({
    required this.icono,
    required this.titulo,
    required this.subtitulo,
    required this.texto,
    this.accion,
    this.alPulsar,
  });

  final IconData icono;
  final String titulo;
  final String subtitulo;
  final String texto;
  final String? accion;
  final VoidCallback? alPulsar;

  @override
  Widget build(BuildContext context) {
    return TarjetaConsultorio(
      icono: icono,
      titulo: titulo,
      subtitulo: subtitulo,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(texto, style: const TextStyle(height: 1.4)),
          if (accion != null) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: alPulsar,
              icon: const Icon(Icons.download_outlined),
              label: Text(accion!),
            ),
          ],
        ],
      ),
    );
  }
}
