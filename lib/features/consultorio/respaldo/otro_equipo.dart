// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/tema.dart';
import 'flujos_respaldo.dart';

/// Equipo nuevo: cómo traer el consultorio con un respaldo.
Future<void> mostrarOtroEquipo(BuildContext context, WidgetRef ref) async {
  final si = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Traer el consultorio con un respaldo'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('No necesitas pagar otro token.'),
              SizedBox(height: 16),
              _Paso(
                1,
                'En el equipo que ya usas, entra a Ajustes → Respaldo y pulsa '
                '«Respaldar ahora».',
              ),
              _Paso(
                2,
                'Pasa el archivo .hcrespaldo a este equipo, con una memoria '
                'USB o tu nube. Va cifrado.',
              ),
              _Paso(3, 'Elige el archivo y escribe la misma frase de acceso.'),
              SizedBox(height: 8),
              Text(
                'Un respaldo trae lo que había ese día. Para que los dos se '
                'actualicen, conéctalos después en Ajustes → Mis equipos.\n\n'
                'Restaurar reemplaza todo lo que haya en ese navegador: no lo '
                'hagas en el equipo principal para traer cambios.',
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cerrar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Elegir el respaldo'),
        ),
      ],
    ),
  );
  if ((si ?? false) && context.mounted) {
    await restaurarDesdeArchivo(context, ref);
  }
}

class _Paso extends StatelessWidget {
  const _Paso(this.numero, this.texto);

  final int numero;
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 26,
          child: Text(
            '$numero.',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: ColoresMarca.marca,
            ),
          ),
        ),
        Expanded(child: Text(texto)),
      ],
    ),
  );
}
