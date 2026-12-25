// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/tema.dart';
import '../../historia/widgets/avisos.dart';
import '../estado/consultorio_provider.dart';
import 'cambios_por_revisar.dart';
import 'equipos_provider.dart';

/// Arriba de las pantallas, solo cuando el médico tiene que hacer algo para
/// que sus equipos sigan al día.
class AvisoEquipos extends ConsumerWidget {
  const AvisoEquipos({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Se observa siempre: así la sincronización existe desde el arranque y
    // se entera de cuándo se abre o se bloquea el consultorio.
    final s = ref.watch(sincronizacionProvider);
    final e = ref.watch(consultorioProvider);
    if (!e.desbloqueado || e.codigoPendiente != null) {
      return const SizedBox.shrink();
    }
    final porRevisar = ref.watch(porRevisarProvider).value ?? const [];
    final ctrl = ref.read(sincronizacionProvider.notifier);
    final (String, Widget)? aviso = s.reconectarDrive
        ? (
            'Google pide que vuelvas a conectar tu Drive',
            const BotonConectarDrive(texto: 'Conectar'),
          )
        : s.carpetaEnPausa
        ? (
            'La sincronización de tus equipos está en pausa',
            OutlinedButton(
              onPressed: ctrl.reanudarCarpeta,
              child: const Text('Reanudar'),
            ),
          )
        : porRevisar.isNotEmpty
        ? (
            porRevisar.length == 1
                ? 'Un dato quedó distinto en dos equipos'
                : '${porRevisar.length} datos quedaron distintos en dos '
                      'equipos',
            OutlinedButton(
              onPressed: () => mostrarCambiosPorRevisar(context),
              child: const Text('Revisar'),
            ),
          )
        : null;
    if (aviso == null) return const SizedBox.shrink();
    final lado = MediaQuery.sizeOf(context).width < 700 ? 12.0 : 24.0;
    return Padding(
      padding: EdgeInsets.fromLTRB(lado, 12, lado, 0),
      child: Aviso(
        icono: Icons.devices_outlined,
        color: ColoresMarca.aviso,
        titulo: aviso.$1,
        acciones: [aviso.$2],
      ),
    );
  }
}

/// «Conectar» con Google. No aparece mientras no se pueda.
class BotonConectarDrive extends ConsumerStatefulWidget {
  const BotonConectarDrive({
    super.key,
    this.texto = 'Conectar Google Drive',
    this.alConectar,
  });

  final String texto;
  final VoidCallback? alConectar;

  @override
  ConsumerState<BotonConectarDrive> createState() => _BotonConectarDriveState();
}

class _BotonConectarDriveState extends ConsumerState<BotonConectarDrive> {
  var _esperando = false;

  @override
  void initState() {
    super.initState();
    // La vez pasada no hubo respuesta (sin internet): se vuelve a preguntar.
    final previo = ref.read(clienteGoogleProvider);
    if (previo.hasValue && previo.value == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.invalidate(clienteGoogleProvider);
      });
    }
  }

  Future<void> _conectar(String cliente) async {
    final avisos = ScaffoldMessenger.maybeOf(context);
    setState(() => _esperando = true);
    try {
      final si = await ref
          .read(sincronizacionProvider.notifier)
          .conectarDrive(cliente);
      if (si && mounted) widget.alConectar?.call();
    } on Object catch (e) {
      avisos?.showSnackBar(
        SnackBar(content: Text(e is StateError ? e.message : '$e')),
      );
    } finally {
      if (mounted) setState(() => _esperando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cliente = ref.watch(clienteGoogleProvider).value;
    if (cliente == null) return const SizedBox.shrink();
    return _esperando
        ? OutlinedButton.icon(
            onPressed: () => ref.read(ventanaGoogleProvider).cancelar(),
            icon: const SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            label: const Text('Esperando a Google… Cancelar'),
          )
        : FilledButton.icon(
            onPressed: () => _conectar(cliente),
            icon: const Icon(Icons.cloud_sync_outlined),
            label: Text(widget.texto),
          );
  }
}
