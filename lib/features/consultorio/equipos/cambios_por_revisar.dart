// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/tema.dart';
import '../../../core/consultorio/sincronizacion/combinador.dart';
import '../../../core/utils/fechas.dart';
import '../../../core/widgets/titulo_dialogo.dart';
import '../estado/consultorio_provider.dart';
import '../widgets/comunes.dart';
import 'equipos_provider.dart';

Future<void> mostrarCambiosPorRevisar(BuildContext context) => showDialog<void>(
  context: context,
  builder: (_) => const _CambiosPorRevisar(),
);

const _nombres = {
  'pacientes': 'Ficha de paciente',
  'historias': 'Historia clínica',
  'recetas': 'Receta',
  'mediciones': 'Medición',
  'fotos': 'Foto',
  'citas': 'Cita',
  'documentos': 'Documento',
  'cobros': 'Cobro',
  'recibos': 'Recibo',
  'cierres': 'Cierre de caja',
  'paquetes': 'Paquete',
  'creditos': 'Crédito',
  'insumos': 'Insumo',
  'lotes': 'Lote',
  'sesiones': 'Sesión',
  'valoraciones': 'Valoración',
  'estudiosImagen': 'Estudio de imagen',
  'programasPeso': 'Programa de peso',
  'configuracion': 'Ajustes del consultorio',
  'plantillas': 'Plantilla',
  'plantillasProcedimiento': 'Plantilla de procedimiento',
  'perfil': 'Datos del médico y preferencias',
  'equipos': 'Equipo',
};

/// Los campos en que difieren dos versiones: `(campo, la de hoy, la otra)`.
List<(String, String, String)> diferencias(
  Map<String, Object?>? actual,
  Map<String, Object?> otra,
) {
  final a = <String, String>{};
  final b = <String, String>{};
  void aplanar(Object? v, String ruta, Map<String, String> en) {
    if (v is Map) {
      v.forEach((k, x) => aplanar(x, ruta.isEmpty ? '$k' : '$ruta · $k', en));
    } else if (v is List && v.any((x) => x is Map || x is List)) {
      for (final (i, x) in v.indexed) {
        aplanar(x, '$ruta ${i + 1}', en);
      }
    } else {
      var texto = v is List ? v.join(', ') : '${v ?? ''}';
      if (texto.startsWith('{') || texto.startsWith('[')) {
        // Las preferencias se guardan como texto JSON.
        try {
          return aplanar(jsonDecode(texto), ruta, en);
        } on FormatException {
          // Es texto del médico.
        }
      }
      if (texto == 'true') texto = 'sí';
      if (texto == 'false') texto = 'no';
      en[ruta] = texto;
    }
  }

  aplanar(actual ?? const {}, '', a);
  aplanar(otra, '', b);
  String corto(String? t) => t == null || t.isEmpty
      ? '(vacío)'
      : t.length > 160
      ? '${t.substring(0, 160)}…'
      : t;
  return [
    for (final k in {...a.keys, ...b.keys})
      if ((a[k] ?? '') != (b[k] ?? '') &&
          !k.startsWith('_') &&
          !const {'actualizado', 'creado', 'clave'}.contains(k))
        (_legible(k), corto(a[k]), corto(b[k])),
  ];
}

/// `primerApellido` → «Primer apellido».
String _legible(String k) {
  final t = k
      .replaceAll('telefono', 'teléfono')
      .replaceAll('direccion', 'dirección')
      .replaceAll('numero', 'número')
      .replaceAllMapped(
        RegExp('(?<=[a-z])[A-Z]'),
        (m) => ' ${m[0]!.toLowerCase()}',
      )
      .trim();
  return t.isEmpty ? 'Valor' : t[0].toUpperCase() + t.substring(1);
}

class _CambiosPorRevisar extends ConsumerWidget {
  const _CambiosPorRevisar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cambios = ref.watch(porRevisarProvider).value ?? const [];
    return AlertDialog(
      title: const TituloDialogo(
        'Cambios por revisar',
        icono: Icons.compare_arrows_outlined,
      ),
      content: SizedBox(
        width: 560,
        child: cambios.isEmpty
            ? const Text('Todo está revisado.')
            : ListView(
                shrinkWrap: true,
                children: [
                  const Text(
                    'Estos datos se cambiaron en dos equipos antes de que se '
                    'pusieran al día. Quedó una versión; la otra está aquí.',
                    style: TextStyle(color: ColoresMarca.textoSuave),
                  ),
                  for (final c in cambios) _Cambio(c, key: ValueKey(c.id)),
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

class _Cambio extends ConsumerStatefulWidget {
  const _Cambio(this.cambio, {super.key});

  final CambioPorRevisar cambio;

  @override
  ConsumerState<_Cambio> createState() => _CambioState();
}

class _CambioState extends ConsumerState<_Cambio> {
  late final Future<Map<String, Object?>?> _actual = ref
      .read(servicioConsultorioProvider)
      .repositorio
      .leer(widget.cambio.coleccionDato, widget.cambio.idDato);
  var _ocupado = false;

  Future<void> _decidir({required bool usarOtra}) async {
    setState(() => _ocupado = true);
    try {
      await ref
          .read(sincronizacionProvider.notifier)
          .resolver(widget.cambio, usarOtra: usarOtra);
    } on Object catch (e) {
      if (mounted) mostrarMensaje(context, mensajeDeError(e));
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.cambio;
    return FutureBuilder(
      future: _actual,
      builder: (context, r) {
        final lista = r.connectionState == ConnectionState.done
            ? diferencias(r.data, c.otra)
            : const <(String, String, String)>[];
        return Padding(
          padding: const EdgeInsets.only(top: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Divider(height: 1),
              const SizedBox(height: 14),
              Text(
                _nombres[c.coleccionDato] ?? 'Registro',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(
                formatoFechaHora(c.fecha),
                style: const TextStyle(color: ColoresMarca.textoSuave),
              ),
              for (final (campo, hoy, otra) in lista.take(12)) ...[
                const SizedBox(height: 10),
                Text(campo, style: const TextStyle(fontSize: 13)),
                Text('Quedó: $hoy'),
                Text('La otra: $otra'),
              ],
              if (lista.length > 12) Text('… y ${lista.length - 12} más.'),
              if (r.connectionState == ConnectionState.done && r.data == null)
                const Text('Se borró en un equipo y se cambió en el otro.'),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton(
                    onPressed: _ocupado
                        ? null
                        : () => _decidir(usarOtra: false),
                    child: const Text('Dejar la que quedó'),
                  ),
                  OutlinedButton(
                    onPressed: _ocupado ? null : () => _decidir(usarOtra: true),
                    child: const Text('Usar la otra'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
