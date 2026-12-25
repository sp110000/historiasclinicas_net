// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/tema.dart';
import '../../../core/consultorio/sincronizacion/equipos.dart';
import '../../../core/widgets/campos.dart';
import '../../../core/widgets/titulo_dialogo.dart';
import '../../historia/widgets/dialogos.dart';
import '../estado/consultorio_provider.dart';
import '../widgets/comunes.dart';
import 'aviso_equipos.dart';
import 'cambios_por_revisar.dart';
import 'conexion_directa.dart';
import 'equipos_provider.dart';

/// Ajustes → Mis equipos: el mismo consultorio al día en todos los equipos
/// del médico, con un solo token y sin cuenta.
class TarjetaMisEquipos extends ConsumerWidget {
  const TarjetaMisEquipos({super.key});

  Future<void> _renombrar(
    BuildContext context,
    WidgetRef ref,
    EquipoConsultorio e,
  ) async {
    var nombre = e.nombre;
    final si = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const TituloDialogo(
          'Nombre del equipo',
          icono: Icons.edit_outlined,
        ),
        content: CampoTexto(
          etiqueta: 'Nombre',
          valorInicial: e.nombre,
          alCambiar: (v) => nombre = v,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (!(si ?? false) || nombre.trim().isEmpty) return;
    await ref
        .read(sincronizacionProvider.notifier)
        .guardarEquipo(e.copyWith(nombre: nombre.trim()));
  }

  Future<void> _quitar(
    BuildContext context,
    WidgetRef ref,
    EquipoConsultorio e,
  ) async {
    final si = await confirmar(
      context,
      titulo: '¿Quitar «${e.nombre}»?',
      texto:
          'Dejará de actualizarse con los demás. Lo que ya tiene guardado se '
          'queda en él, protegido con tu frase. Si lo perdiste, quita también '
          'el acceso de historiasclinicas.net en tu cuenta de Google.',
      aceptar: 'Quitar',
      icono: Icons.phonelink_erase_outlined,
      peligro: true,
    );
    if (!si) return;
    await ref
        .read(sincronizacionProvider.notifier)
        .guardarEquipo(e.copyWith(retirado: true));
  }

  String _estado(EstadoSincronizacion s, DateTime ahora) {
    if (s.trabajando) return 'Actualizando…';
    if (s.error != null) return s.error!;
    final ultima = s.ultima;
    if (!s.activa) {
      return 'Este equipo todavía no se actualiza solo con los demás.';
    }
    if (s.sinInternet) {
      return 'Sin internet: lo nuevo se guarda aquí y se enviará al volver.';
    }
    if (s.reconectarDrive || s.carpetaEnPausa) return 'En pausa.';
    if (ultima == null) return 'Pendiente de actualizar.';
    final min = ahora.difference(ultima).inMinutes;
    return min < 1 ? 'Al día.' : 'Al día hace $min min.';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sincronizacionProvider);
    final ctrl = ref.read(sincronizacionProvider.notifier);
    final servicio = ref.read(servicioConsultorioProvider);
    final abierto = ref.watch(
      consultorioProvider.select((e) => e.desbloqueado),
    );
    final equipos = (ref.watch(equiposProvider).value ?? const [])
        .where((e) => !e.retirado)
        .toList();
    final porRevisar = ref.watch(porRevisarProvider).value?.length ?? 0;
    return TarjetaConsultorio(
      icono: Icons.devices_outlined,
      titulo: 'Mis equipos',
      subtitulo: 'Tu consultorio al día en todos, con el mismo token',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _estado(s, servicio.reloj.ahora()),
            style: TextStyle(
              fontWeight: FontWeight.w500,
              color: s.error == null ? null : ColoresMarca.error,
            ),
          ),
          if (s.faltanPorUnir)
            const Text('Hay cambios de otro equipo por entrar.'),
          const SizedBox(height: 12),
          for (final e in equipos)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.computer_outlined),
              title: Text(
                abierto && e.id == servicio.idEquipo
                    ? '${e.nombre} (este)'
                    : e.nombre,
              ),
              subtitle: Text(
                'Visto ${haceDias(e.visto, servicio.reloj.ahora())}'
                '${e.serie.isEmpty ? '' : ' · numera con ${e.serie}'}',
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Cambiar el nombre de ${e.nombre}',
                    onPressed: () => _renombrar(context, ref, e),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                  if (abierto && e.id != servicio.idEquipo)
                    IconButton(
                      tooltip: 'Quitar ${e.nombre}',
                      onPressed: () => _quitar(context, ref, e),
                      icon: const Icon(Icons.delete_outline),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (s.activa && !s.carpetaEnPausa)
                FilledButton.icon(
                  onPressed: s.trabajando ? null : ctrl.sincronizar,
                  icon: const Icon(Icons.sync),
                  label: const Text('Actualizar ahora'),
                ),
              if (!s.drive || s.reconectarDrive) const BotonConectarDrive(),
              if (ref.watch(enlaceDirectoProvider).disponible)
                OutlinedButton.icon(
                  onPressed: () => mostrarConexionDirecta(context),
                  icon: const Icon(Icons.wifi),
                  label: const Text('Conectar por wifi'),
                ),
              if (ref.watch(carpetaEquiposProvider).disponible &&
                  s.carpeta == null)
                OutlinedButton.icon(
                  onPressed: () async {
                    try {
                      await ctrl.elegirCarpeta();
                    } on Object catch (e) {
                      if (context.mounted) {
                        mostrarMensaje(context, mensajeDeError(e));
                      }
                    }
                  },
                  icon: const Icon(Icons.folder_outlined),
                  label: const Text('Usar una carpeta'),
                ),
              if (s.carpetaEnPausa)
                FilledButton(
                  onPressed: ctrl.reanudarCarpeta,
                  child: const Text('Reanudar la carpeta'),
                ),
              if (porRevisar > 0)
                OutlinedButton(
                  onPressed: () => mostrarCambiosPorRevisar(context),
                  child: Text('Cambios por revisar ($porRevisar)'),
                ),
            ],
          ),
          if (s.drive || s.carpeta != null) ...[
            const SizedBox(height: 8),
            if (s.drive)
              _Conectado(
                'Google Drive',
                'Desconectar Google Drive',
                ctrl.desconectarDrive,
              ),
            if (s.carpeta case final c?)
              _Conectado(
                'Carpeta «$c»',
                'Dejar de usar la carpeta',
                ctrl.quitarCarpeta,
              ),
          ],
          const SizedBox(height: 12),
          const Text(
            'En el equipo nuevo abre www.historiasclinicas.net y pulsa «Ya '
            'tengo token en otro equipo».\n\n'
            'Todo viaja cifrado con tu frase: ni Google ni nosotros podemos '
            'leerlo. Lo que estás escribiendo pasa a los demás cuando lo '
            'guardas. Hasta $maximoEquipos equipos de un mismo médico. Antes '
            'de cerrar la caja, actualiza.',
            style: TextStyle(color: ColoresMarca.textoSuave, fontSize: 13.5),
          ),
        ],
      ),
    );
  }
}

class _Conectado extends StatelessWidget {
  const _Conectado(this.nombre, this.accion, this.alQuitar);

  final String nombre;
  final String accion;
  final VoidCallback alQuitar;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Icon(Icons.check, size: 18, color: ColoresMarca.estadoOk),
      const SizedBox(width: 8),
      Expanded(child: Text(nombre)),
      TextButton(onPressed: alQuitar, child: Text(accion)),
    ],
  );
}
