import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../estado/historia_controller.dart';
import 'borrador.dart';
import 'motor_stub.dart' if (dart.library.js_interop) 'motor_web.dart' as motor;

class BotonBorradorLocal extends ConsumerWidget {
  const BotonBorradorLocal({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cerrada = ref.watch(historiaProvider.select((e) => e.abierta));
    if (cerrada) return const SizedBox.shrink();
    return Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton.icon(
        icon: const Icon(Icons.auto_awesome_outlined),
        label: const Text('Borrador con IA local'),
        onPressed: () async {
          final base = ref.read(historiaProvider);
          final h = base.historia;
          final seleccion = await showDialog<Map<String, String>>(
            context: context,
            barrierDismissible: false,
            builder: (_) => DialogoIA(
              ocupados: {
                if (h.motivoConsulta.trim().isNotEmpty) 'motivo_consulta',
                if (h.enfermedadActual.trim().isNotEmpty) 'enfermedad_actual',
                if (h.plan.planTerapeutico.trim().isNotEmpty) 'plan_sugerido',
              },
            ),
          );
          if (!context.mounted || seleccion == null || seleccion.isEmpty) {
            return;
          }
          final ctrl = ref.read(historiaProvider.notifier);
          if (!ctrl.aplicarBorradorLocal(base, seleccion)) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('La historia cambió. Borrador descartado.'),
              ),
            );
          }
        },
      ),
    );
  }
}

class DialogoIA extends StatefulWidget {
  const DialogoIA({
    super.key,
    required this.ocupados,
    this.generar = motor.generar,
  });

  final Set<String> ocupados;
  final Future<String> Function(String) generar;

  @override
  State<DialogoIA> createState() => _DialogoIAState();
}

class _DialogoIAState extends State<DialogoIA> {
  final notas = TextEditingController();
  final seleccion = <String>{};
  Map<String, String>? resultado;
  bool pendiente = false;
  String? error;

  @override
  void dispose() {
    if (pendiente) motor.cancelar();
    notas.dispose();
    super.dispose();
  }

  Future<void> redactar() async {
    final fuente = notas.text.trim();
    if (pendiente) return;
    if (fuente.isEmpty || notas.text.length > 6000) {
      setState(() => error = 'Escribe entre 1 y 6000 caracteres.');
      return;
    }
    setState(() {
      pendiente = true;
      error = null;
    });
    try {
      final respuesta = await widget.generar(fuente);
      if (!mounted) return;
      switch (respuesta) {
        case 'archivo':
          error = 'Selecciona un GGUF de texto de hasta 2 GB.';
        case 'largo':
          error =
              'Las notas o la respuesta exceden el contexto. Reduce el texto.';
        case 'cancelado':
          error = 'Selección cancelada o tiempo agotado.';
        case 'motor':
          error =
              'No se pudo iniciar la IA. Comprueba el modelo y la memoria disponible.';
        default:
          resultado = validarBorrador(respuesta, fuente);
      }
    } on Object {
      error = 'No se obtuvo un borrador válido. La historia sigue intacta.';
    } finally {
      if (mounted) setState(() => pendiente = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final campos = resultado;
    return AlertDialog(
      insetPadding: const EdgeInsets.all(12),
      title: const Text('Borrador con IA local'),
      scrollable: true,
      content: SizedBox(
        width: 560,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Solo se procesa el texto de abajo, en este dispositivo. '
              'Usa un modelo GGUF de conversación de hasta 2 GB.',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: notas,
              readOnly: pendiente || campos != null,
              autocorrect: false,
              enableSuggestions: false,
              minLines: 4,
              maxLines: 9,
              maxLength: 6000,
              maxLengthEnforcement: MaxLengthEnforcement.none,
              decoration: const InputDecoration(
                labelText: 'Notas o transcripción',
                alignLabelWithHint: true,
                helperText: 'Inicia una línea aparte con «Plan:».',
                helperMaxLines: 2,
              ),
            ),
            if (pendiente) ...[
              const LinearProgressIndicator(),
              const Text(
                'Selecciona el modelo y espera el procesamiento local.',
              ),
            ],
            if (error != null)
              Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            if (campos != null) ...[
              const Text(
                'Verifica cada frase contra las notas. La IA puede equivocarse. '
                'Marca solo lo revisado. Los campos ya escritos se conservan.',
              ),
              for (final e in campos.entries)
                if (e.key == 'dudas_o_faltantes' ||
                    e.value.contains(ausente) ||
                    widget.ocupados.contains(e.key))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(etiquetas[e.key]!),
                    subtitle: Text(
                      widget.ocupados.contains(e.key)
                          ? 'Ya registrado. Se conserva el texto original.\n${e.value}'
                          : e.value,
                    ),
                  )
                else
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: seleccion.contains(e.key),
                    title: Text(etiquetas[e.key]!),
                    subtitle: Text(e.value),
                    onChanged: (v) => setState(() {
                      if (v == true) {
                        seleccion.add(e.key);
                      } else {
                        seleccion.remove(e.key);
                      }
                    }),
                  ),
              TextButton(
                onPressed: () => setState(() {
                  seleccion.clear();
                  resultado = null;
                }),
                child: const Text('Revisar notas'),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(pendiente ? 'Cancelar' : 'Descartar'),
        ),
        if (campos == null)
          FilledButton(
            onPressed: pendiente ? null : redactar,
            child: const Text('Elegir GGUF y redactar'),
          )
        else
          FilledButton(
            onPressed: seleccion.isEmpty
                ? null
                : () => Navigator.pop(context, {
                    for (final k in seleccion) k: campos[k]!,
                  }),
            child: const Text('Incorporar lo revisado'),
          ),
      ],
    );
  }
}
