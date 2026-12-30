// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:flutter/material.dart';

import '../../../app/tema.dart';
import '../../../core/consultorio/notas/prenatal.dart';
import '../../../core/widgets/campos.dart';
import 'editor_nota.dart';

/// Control prenatal con datos sueltos que la app convierte en una nota
/// corrida ([redactarPrenatal]). Nada de esto se guarda.
class NotaPrenatal extends StatefulWidget {
  const NotaPrenatal({
    super.key,
    required this.alCopiar,
    required this.alEscribir,
  });

  final ValueChanged<String> alCopiar;

  /// Avisa si hay algo escrito, para preguntar antes de cerrar.
  final ValueChanged<bool> alEscribir;

  @override
  State<NotaPrenatal> createState() => _NotaPrenatalState();
}

class _NotaPrenatalState extends State<NotaPrenatal> {
  final _datos = <DatoPrenatal, String>{};
  final _sintomas = <String, String>{};

  void _cambiar(VoidCallback cambio) {
    setState(cambio);
    widget.alEscribir(
      _sintomas.isNotEmpty || _datos.values.any((t) => t.trim().isNotEmpty),
    );
  }

  Widget _campo(DatoPrenatal d) => TextFormField(
    key: ValueKey(d),
    maxLines: d.largo ? null : 1,
    autocorrect: false,
    enableSuggestions: false,
    keyboardType: d.fecha
        ? TextInputType.number
        : d.numero
        ? const TextInputType.numberWithOptions(decimal: true)
        : null,
    inputFormatters: [if (d.fecha) FormateadorFecha()],
    decoration: InputDecoration(
      labelText: d.etiqueta,
      hintText: d.fecha ? 'dd/mm/aaaa' : null,
    ),
    onChanged: (t) => _cambiar(() => _datos[d] = t),
  );

  Widget _grupo(String titulo, List<DatoPrenatal> datos) => Padding(
    padding: const EdgeInsets.only(top: 24),
    child: LayoutBuilder(
      builder: (context, c) {
        final medio = c.maxWidth >= 560 ? (c.maxWidth - 16) / 2 : c.maxWidth;
        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            SizedBox(
              width: c.maxWidth,
              child: Text(
                titulo,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            for (final d in datos)
              SizedBox(width: d.largo ? c.maxWidth : medio, child: _campo(d)),
          ],
        );
      },
    ),
  );

  Widget _sintoma(String s) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Semantics(
      container: true,
      label: s,
      explicitChildNodes: true,
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 170,
            child: Text('${s[0].toUpperCase()}${s.substring(1)}'),
          ),
          for (final r in respuestasPrenatal)
            ChoiceChip(
              key: ValueKey('$s/$r'),
              label: Text(r),
              selected: _sintomas[s] == r,
              // Tocar la elegida la quita: vuelve a «Sin registrar».
              onSelected: (v) =>
                  _cambiar(() => v ? _sintomas[s] = r : _sintomas.remove(s)),
            ),
        ],
      ),
    ),
  );

  Widget _lista(List<String> textos, Color color, IconData icono) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final t in textos)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icono, size: 18, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(t, style: TextStyle(color: color)),
              ),
            ],
          ),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final r = redactarPrenatal(_datos, _sintomas, hoy: DateTime.now());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        const Text(
          'Escribe los datos y la nota se redacta sola, sin interpretar: no califica valores ni sugiere conductas.',
        ),
        _grupo('Datación', [
          DatoPrenatal.atencion,
          DatoPrenatal.fum,
          DatoPrenatal.ecoFecha,
          DatoPrenatal.ecoSemanas,
          DatoPrenatal.ecoDias,
          DatoPrenatal.datacion,
        ]),
        Padding(
          padding: const EdgeInsets.only(top: 24),
          child: Text(
            'Síntomas',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        for (final s in sintomasPrenatal) _sintoma(s),
        _grupo('Examen', [
          DatoPrenatal.sistolica,
          DatoPrenatal.diastolica,
          DatoPrenatal.peso,
          DatoPrenatal.alturaUterina,
          DatoPrenatal.fcf,
          DatoPrenatal.presentacion,
        ]),
        _grupo('Cierre', [
          DatoPrenatal.estudios,
          DatoPrenatal.analisis,
          DatoPrenatal.plan,
          DatoPrenatal.alarmas,
        ]),
        _lista(r.avisos, ColoresMarca.aviso, Icons.info_outline),
        _lista(r.errores, ColoresMarca.error, Icons.error_outline),
        ...vistaPrevia(
          context,
          titulo: r.errores.isEmpty
              ? 'Vista previa'
              : 'Corrige lo señalado para ver la nota',
          nota: r.texto,
          boton: 'Copiar borrador',
          alCopiar: r.errores.isEmpty ? () => widget.alCopiar(r.texto) : null,
        ),
      ],
    );
  }
}
