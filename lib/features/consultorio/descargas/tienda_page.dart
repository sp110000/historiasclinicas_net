// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/tema.dart';
import '../../../core/storage/preferencias.dart';
import '../acceso/acceso_provider.dart';
import '../estado/pacientes_provider.dart' show abrirEnlaceProvider;
import 'catalogo.dart';

class TiendaPage extends ConsumerStatefulWidget {
  const TiendaPage({super.key});
  @override
  ConsumerState<TiendaPage> createState() => _TiendaState();
}

class _TiendaState extends ConsumerState<TiendaPage> {
  static const _clave = 'tienda.favoritos';
  late final Set<String> favoritas;
  String filtro = 'Todas';

  @override
  void initState() {
    super.initState();
    favoritas = {...?ref.read(preferenciasProvider).getStringList(_clave)};
  }

  Future<void> favorito(String id) async {
    setState(() {
      if (!favoritas.add(id)) favoritas.remove(id);
    });
    await ref
        .read(preferenciasProvider)
        .setStringList(_clave, favoritas.toList());
  }

  @override
  Widget build(BuildContext context) {
    final acceso = ref.watch(faseAccesoProvider) == FaseAcceso.conAcceso;
    final grupos = <String, List<String>>{};
    for (final item in aplicaciones.entries) {
      if (filtro == 'Descargables' && item.key != 'vierordt/') continue;
      if (filtro == 'Favoritas' && !favoritas.contains(item.key)) continue;
      (grupos[item.value.grupo] ??= []).add(item.key);
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Tienda',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: SingleChildScrollView(
        key: const PageStorageKey('catalogo-apps'),
        padding: EdgeInsets.fromLTRB(
          MediaQuery.sizeOf(context).width < 700 ? 16 : 36,
          16,
          MediaQuery.sizeOf(context).width < 700 ? 16 : 36,
          56,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1150),
            child: LayoutBuilder(
              builder: (context, box) {
                final n = box.maxWidth >= 960
                    ? 3
                    : box.maxWidth >= 640
                    ? 2
                    : 1;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Ecosistema historiasclinicas.net',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: ColoresMarca.tinta,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final nombre in [
                          'Todas',
                          'Web',
                          'Descargables',
                          'Favoritas',
                        ])
                          ChoiceChip(
                            label: Text(nombre),
                            selected: filtro == nombre,
                            showCheckmark: false,
                            selectedColor: ColoresMarca.tinte,
                            onSelected: (_) => setState(() => filtro = nombre),
                          ),
                      ],
                    ),
                    if (grupos.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 40),
                        child: Text(
                          'Pulsa la estrella de una aplicación para guardarla aquí.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    for (final grupo in grupos.entries) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 24, bottom: 12),
                        child: Text(
                          grupo.key,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: ColoresMarca.tinta,
                          ),
                        ),
                      ),
                      Wrap(
                        spacing: 14,
                        runSpacing: 14,
                        children: [
                          for (final id in grupo.value)
                            SizedBox(
                              width: id == 'vierordt/'
                                  ? box.maxWidth
                                  : (box.maxWidth - 14 * (n - 1)) / n,
                              child: tarjeta(
                                id,
                                acceso || abiertas.contains(id),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget tarjeta(String id, bool disponible) {
    final app = aplicaciones[id]!;
    final ia = id == 'vierordt/';
    final marcada = favoritas.contains(id);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: ia ? const Color(0xFFFFCFAD) : ColoresMarca.borde,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExcludeSemantics(child: logoAplicacion(id, size: ia ? 58 : 38)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  app.nombre,
                  style: TextStyle(
                    color: ColoresMarca.tinta,
                    fontWeight: FontWeight.w700,
                    fontSize: ia ? 21 : 17,
                  ),
                ),
              ),
              IconButton(
                tooltip: marcada
                    ? 'Quitar ${app.nombre} de favoritas'
                    : 'Guardar ${app.nombre} en favoritas',
                onPressed: () => favorito(id),
                icon: Icon(
                  marcada ? Icons.star_rounded : Icons.star_border_rounded,
                  color: marcada ? ColoresMarca.marca : ColoresMarca.textoSuave,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: ia ? 0 : 46),
            child: Text(
              app.resumen,
              style: const TextStyle(
                color: ColoresMarca.tintaSuave,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              if (filtro != 'Descargables' || !disponible)
                FilledButton.icon(
                  key: ValueKey('abrir-$id'),
                  style: FilledButton.styleFrom(
                    backgroundColor: disponible
                        ? ColoresMarca.primario
                        : ColoresMarca.neutroFondo,
                    foregroundColor: disponible
                        ? Colors.white
                        : ColoresMarca.tinta,
                  ),
                  onPressed: () {
                    if (!disponible) {
                      context.go('/inicio');
                      return;
                    }
                    ref.read(abrirEnlaceProvider)(direccionAplicacion(id));
                  },
                  icon: Icon(
                    disponible ? Icons.open_in_new : Icons.lock_outline,
                    size: 17,
                  ),
                  label: Text(
                    disponible ? 'Abrir en navegador' : 'Ingresar con token',
                  ),
                ),
              if (ia && filtro != 'Web' && disponible)
                OutlinedButton.icon(
                  onPressed: () => context.go('/descargas'),
                  icon: const Icon(Icons.download_outlined, size: 18),
                  label: const Text('Ver descargas'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
