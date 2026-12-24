// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/tema.dart';
import 'flujos_respaldo.dart';

/// Cómo abrir el mismo consultorio en otro equipo sin pagar otro token. Con
/// [elegir] (el equipo nuevo) también lleva a escoger el respaldo.
Future<void> mostrarOtroEquipo(
  BuildContext context,
  WidgetRef ref, {
  bool elegir = false,
}) async {
  final si = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Usar tu consultorio en otro equipo'),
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
                'Pasa el archivo .hcrespaldo al otro equipo, con una memoria '
                'USB o tu nube. Va cifrado.',
              ),
              _Paso(
                3,
                'En el otro equipo abre www.historiasclinicas.net, pulsa '
                '«Restaurar un respaldo» y elige el archivo.',
              ),
              _Paso(4, 'Escribe la misma frase de acceso.'),
              _Paso(
                5,
                'En ese equipo entra a Ajustes → Equipo secundario y activa '
                '«Este equipo es el secundario».',
              ),
              SizedBox(height: 8),
              Text(
                'Los equipos no se actualizan entre sí',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              SizedBox(height: 6),
              Text(
                'Escribe las historias, las fórmulas, la agenda y la caja '
                'solo en el principal. Las fichas nuevas, mediciones, fotos y '
                'documentos firmados del secundario se llevan con «Exportar '
                'paquete de este equipo» y se unen en el principal con '
                '«Combinar un paquete».\n\n'
                'Restaurar reemplaza todo lo que haya en ese navegador: no lo '
                'hagas en el principal para traer cambios.',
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
        if (elegir)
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
