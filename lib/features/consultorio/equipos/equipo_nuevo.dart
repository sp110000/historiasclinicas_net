// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/tema.dart';
import '../../../core/widgets/titulo_dialogo.dart';
import '../respaldo/otro_equipo.dart';
import '../widgets/comunes.dart';
import 'aviso_equipos.dart';
import 'conexion_directa.dart';
import 'equipos_provider.dart';

/// «Ya tengo token en otro equipo»: trae el consultorio a este equipo sin
/// pagar otro token.
Future<void> mostrarEquipoNuevo(BuildContext context, WidgetRef ref) async {
  final camino = await showDialog<_Camino>(
    context: context,
    builder: (_) => const _EquipoNuevo(),
  );
  if (camino == null || !context.mounted) return;
  if (camino == _Camino.respaldo) return mostrarOtroEquipo(context, ref);
  final ctrl = ref.read(sincronizacionProvider.notifier);
  final avisos = ScaffoldMessenger.maybeOf(context);
  void decir(String t) => avisos?.showSnackBar(SnackBar(content: Text(t)));
  try {
    final bytes = await ctrl.consultorioDe(drive: camino == _Camino.drive);
    if (bytes == null) {
      await ctrl.abandonar();
      decir(
        camino == _Camino.drive
            ? 'En ese Google Drive no hay un consultorio. Primero conéctalo '
                  'en tu otro equipo: Ajustes → Mis equipos.'
            : 'En esa carpeta no hay un consultorio. Elige la misma que usas '
                  'en tu otro equipo.',
      );
      return;
    }
    if (!context.mounted || !await pedirFrase(context, bytes)) {
      await ctrl.abandonar();
      return;
    }
    decir('Tu consultorio está llegando a este equipo.');
  } on Object catch (e) {
    await ctrl.abandonar();
    decir(e is StateError ? e.message : mensajeDeError(e));
  }
}

enum _Camino { drive, carpeta, respaldo }

class _EquipoNuevo extends ConsumerWidget {
  const _EquipoNuevo();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hayDrive = ref.watch(clienteGoogleProvider).value != null;
    final hayCarpeta = ref.watch(carpetaEquiposProvider).disponible;
    final hayWifi = ref.watch(enlaceDirectoProvider).disponible;
    return AlertDialog(
      title: const TituloDialogo(
        'Usar tu consultorio en este equipo',
        icono: Icons.devices_outlined,
      ),
      scrollable: true,
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'No necesitas pagar otro token. Elige cómo traerlo y escribe '
              'la misma frase de acceso.',
            ),
            if (hayWifi)
              _Opcion(
                titulo: 'Tengo el otro equipo al lado',
                texto:
                    'En el otro abre Ajustes → Mis equipos → «Conectar por '
                    'wifi». No necesita internet.',
                boton: FilledButton.icon(
                  onPressed: () async {
                    final si = await mostrarConexionDirecta(context);
                    if (si && context.mounted) Navigator.pop(context);
                  },
                  icon: const Icon(Icons.wifi),
                  label: const Text('Conectar por wifi'),
                ),
              ),
            if (hayDrive)
              _Opcion(
                titulo: 'Ya lo conecté a mi Google Drive',
                texto: 'Entra con la misma cuenta de Google.',
                boton: BotonConectarDrive(
                  alConectar: () => Navigator.pop(context, _Camino.drive),
                ),
              ),
            if (hayCarpeta)
              _Opcion(
                titulo: 'Está en una carpeta',
                texto:
                    'De la red del consultorio, de una memoria USB o de tu '
                    'nube.',
                boton: OutlinedButton.icon(
                  onPressed: () async {
                    final si = await ref
                        .read(sincronizacionProvider.notifier)
                        .elegirCarpeta();
                    if (si && context.mounted) {
                      Navigator.pop(context, _Camino.carpeta);
                    }
                  },
                  icon: const Icon(Icons.folder_outlined),
                  label: const Text('Elegir la carpeta'),
                ),
              ),
            _Opcion(
              titulo: 'Tengo un respaldo',
              texto: 'Un archivo .hcrespaldo.',
              boton: OutlinedButton.icon(
                onPressed: () => Navigator.pop(context, _Camino.respaldo),
                icon: const Icon(Icons.restore_outlined),
                label: const Text('Con un respaldo'),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cerrar'),
        ),
      ],
    );
  }
}

class _Opcion extends StatelessWidget {
  const _Opcion({
    required this.titulo,
    required this.texto,
    required this.boton,
  });

  final String titulo;
  final String texto;
  final Widget boton;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(texto, style: const TextStyle(color: ColoresMarca.textoSuave)),
        const SizedBox(height: 8),
        boton,
      ],
    ),
  );
}
