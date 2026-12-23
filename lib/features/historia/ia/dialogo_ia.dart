import 'dart:convert';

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
              contexto: h.id,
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

/// Acceso al motor local. Se sustituye en las pruebas.
class MotorIA {
  const MotorIA({
    this.generar = motor.generar,
    this.modelos = motor.modelos,
    this.importar = motor.importar,
    this.borrar = motor.borrar,
  });

  final Future<String> Function(String notas, {String modelo, String contexto})
  generar;
  final Future<String> Function() modelos;
  final Future<String> Function() importar;
  final Future<bool> Function(String nombre) borrar;
}

/// Modelo de la biblioteca local (OPFS del navegador).
class ModeloLocal {
  const ModeloLocal(this.nombre, this.bytes);
  final String nombre;
  final int bytes;

  String get tamano => bytes >= 1 << 30
      ? '${(bytes / (1 << 30)).toStringAsFixed(1)} GB'
      : '${(bytes / (1 << 20)).round()} MB';
}

List<ModeloLocal> leerModelos(String json) {
  try {
    return [
      for (final m in jsonDecode(json) as List)
        if (m is Map && m['nombre'] is String && m['bytes'] is int)
          ModeloLocal(m['nombre'] as String, m['bytes'] as int),
    ];
  } on Object {
    return const [];
  }
}

const _archivoSuelto = '';

class DialogoIA extends StatefulWidget {
  const DialogoIA({
    super.key,
    required this.ocupados,
    this.contexto = '',
    this.generar,
    this.motorIA = const MotorIA(),
  });

  final Set<String> ocupados;

  /// Historia a la que pertenece el borrador: el motor solo se reutiliza
  /// dentro de la misma.
  final String contexto;

  /// Sustituto directo de la generación (pruebas).
  final Future<String> Function(String)? generar;
  final MotorIA motorIA;

  @override
  State<DialogoIA> createState() => _DialogoIAState();
}

class _DialogoIAState extends State<DialogoIA> {
  final notas = TextEditingController();
  final seleccion = <String>{};
  BorradorAnalizado? resultado;
  bool pendiente = false;
  String? error;
  List<ModeloLocal> biblioteca = const [];
  String modelo = _archivoSuelto;

  @override
  void initState() {
    super.initState();
    _cargarBiblioteca();
  }

  Future<void> _cargarBiblioteca([String? elegido]) async {
    final lista = leerModelos(await widget.motorIA.modelos());
    if (!mounted) return;
    setState(() {
      biblioteca = lista;
      final nombres = {for (final m in lista) m.nombre};
      if (elegido != null && nombres.contains(elegido)) {
        modelo = elegido;
      } else if (!nombres.contains(modelo)) {
        modelo = lista.isEmpty ? _archivoSuelto : lista.first.nombre;
      }
    });
  }

  Future<void> _importar() async {
    setState(() {
      pendiente = true;
      error = null;
    });
    final r = await widget.motorIA.importar();
    if (!mounted) return;
    setState(() {
      pendiente = false;
      switch (r) {
        case 'cancelado':
          break;
        case 'archivo':
          error = 'Selecciona un GGUF de texto de hasta 2 GB.';
        case 'espacio' || 'motor':
          error = 'No se pudo guardar el modelo en este navegador.';
      }
    });
    if (!{'cancelado', 'archivo', 'espacio', 'motor'}.contains(r)) {
      await _cargarBiblioteca(r);
    }
  }

  Future<void> _borrar() async {
    final nombre = modelo;
    if (nombre == _archivoSuelto) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Quitar modelo'),
        content: Text('Se borra «$nombre» de este navegador.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Quitar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await widget.motorIA.borrar(nombre);
    await _cargarBiblioteca();
  }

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
      final respuesta = widget.generar != null
          ? await widget.generar!(fuente)
          : await widget.motorIA.generar(
              fuente,
              modelo: modelo,
              contexto: widget.contexto,
            );
      if (!mounted) return;
      switch (respuesta) {
        case 'archivo':
          error = 'Selecciona un GGUF de texto de hasta 2 GB.';
        case 'largo':
          error =
              'Las notas o la respuesta exceden el contexto. Reduce el texto.';
        case 'cancelado':
          error = 'Selección cancelada o tiempo agotado.';
        case 'memoria':
          error =
              'El modelo es demasiado grande para la memoria de este equipo. '
              'Usa uno más pequeño.';
        case 'motor' || 'invalido':
          error =
              'No se pudo iniciar la IA. Comprueba el modelo y la memoria disponible.';
        default:
          resultado = analizarBorrador(respuesta, fuente);
      }
    } on Object {
      error = 'No se obtuvo un borrador válido. La historia sigue intacta.';
    } finally {
      if (mounted) setState(() => pendiente = false);
    }
  }

  Widget _selectorModelo() {
    return Row(
      children: [
        Expanded(
          child: DropdownButtonFormField<String>(
            initialValue: modelo,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Modelo GGUF'),
            items: [
              for (final m in biblioteca)
                DropdownMenuItem(
                  value: m.nombre,
                  child: Text(
                    '${m.nombre} · ${m.tamano}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              const DropdownMenuItem(
                value: _archivoSuelto,
                child: Text('Elegir un archivo en cada uso'),
              ),
            ],
            onChanged: pendiente
                ? null
                : (v) => setState(() => modelo = v ?? _archivoSuelto),
          ),
        ),
        IconButton(
          tooltip: 'Guardar un GGUF en este navegador',
          onPressed: pendiente ? null : _importar,
          icon: const Icon(Icons.download_for_offline_outlined),
        ),
        if (modelo != _archivoSuelto)
          IconButton(
            tooltip: 'Quitar el modelo de este navegador',
            onPressed: pendiente ? null : _borrar,
            icon: const Icon(Icons.delete_outline),
          ),
      ],
    );
  }

  Widget _subtitulo(String clave, String valor) {
    final fuentes = resultado?.fuentes[clave] ?? const <String>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(valor),
        for (final f in fuentes)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Fuente: «$f»',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final campos = resultado?.campos;
    final avisos = resultado?.avisos ?? const <String>[];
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
            const SizedBox(height: 8),
            _selectorModelo(),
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
              if (avisos.isNotEmpty)
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  padding: const EdgeInsets.all(8),
                  color: Theme.of(context).colorScheme.errorContainer,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Revisión obligatoria',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      for (final a in avisos) Text('• $a'),
                    ],
                  ),
                ),
              for (final e in campos.entries)
                if (e.key == 'dudas_o_faltantes' ||
                    e.value.contains(ausente) ||
                    widget.ocupados.contains(e.key))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(etiquetas[e.key]!),
                    subtitle: e.key == 'dudas_o_faltantes'
                        ? Text(
                            'Según el modelo, sin verificar: '
                            '${resultado!.dudasModelo}',
                          )
                        : _subtitulo(
                            e.key,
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
                    subtitle: _subtitulo(e.key, e.value),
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
            child: Text(
              modelo == _archivoSuelto
                  ? 'Elegir GGUF y redactar'
                  : 'Redactar con el modelo',
            ),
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
