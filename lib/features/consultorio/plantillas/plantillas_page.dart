// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/archivos/archivo.dart';
import '../../../core/archivos/archivos.dart' as archivos;
import '../../../core/consultorio/notas/catalogo.dart';
import '../../../core/consultorio/notas/formatos.dart';
import '../../../core/consultorio/notas/intercambio.dart';
import 'editor_nota.dart';

class PlantillasPage extends StatefulWidget {
  const PlantillasPage({
    super.key,
    this.descargar = archivos.descargar,
    this.elegir = archivos.elegirJson,
  });

  /// Se cambian en las pruebas.
  final void Function(String nombre, Uint8List bytes, {required String tipo})
  descargar;
  final Future<ArchivoAbierto?> Function() elegir;

  @override
  State<PlantillasPage> createState() => _Biblioteca();
}

class _Biblioteca extends State<PlantillasPage> {
  String q = '', area = 'Todas';
  bool solo = false;
  List<Ficha> propias = [];
  final busqueda = TextEditingController();

  @override
  void dispose() {
    busqueda.dispose();
    super.dispose();
  }

  Future<bool> guardar(List<Ficha> nuevas) async {
    try {
      final ok = await prefs!.setStringList(
        clavePropias,
        nuevas.map((f) => jsonEncode([f.nombre, ...f.campos])).toList(),
      );
      if (!ok) throw StateError('storage');
      if (!mounted) return true;
      busqueda.clear();
      setState(() {
        propias = nuevas;
        solo = false;
        q = '';
        area = personales;
      });
      return true;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se pudo guardar en este navegador.'),
          ),
        );
      }
      return false;
    }
  }

  /// Los favoritos se guardan por nombre: al renombrar o borrar una plantilla
  /// personal hay que llevarlos detrás, o la estrella se pierde y otra
  /// plantilla que reciba ese nombre la hereda.
  Future<void> cambiarFavorito(String antes, [String? ahora]) async {
    if (antes == ahora || !favoritos.contains(antes)) return;
    setState(() {
      favoritos.remove(antes);
      if (ahora != null) favoritos.add(ahora);
    });
    await prefs?.setStringList(clave, favoritos.toList());
  }

  Future<void> personalizar([Ficha? base]) async {
    final editar = base?.area == personales;
    var titulo = editar ? base!.nombre : '';
    var campos = base == null ? '' : secciones(base, 0).join('\n');
    String? error;
    final resultado = await showDialog<Ficha>(
      context: context,
      barrierDismissible: false,
      routeSettings: ajustesVentana,
      builder: (ctx) => StatefulBuilder(
        builder: (context, cambiar) => AlertDialog(
          title: Text(editar ? 'Editar plantilla' : 'Nueva plantilla'),
          content: SizedBox(
            width: 560,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Una línea por campo; con «;» van varias casillas en la misma línea. «# TÍTULO» abre una sección, «*» es texto libre, [kg] la unidad, {sí/no} las respuestas y «= texto» un párrafo fijo. Nunca escribas datos de pacientes aquí. Se guarda sin cifrar en este navegador y se pierde al borrar sus datos.',
                  ),
                  TextFormField(
                    initialValue: titulo,
                    maxLength: 80,
                    decoration: const InputDecoration(labelText: 'Nombre'),
                    onChanged: (v) => titulo = v,
                  ),
                  TextFormField(
                    initialValue: campos,
                    minLines: 4,
                    maxLines: 10,
                    decoration: const InputDecoration(
                      labelText: 'Campos en orden',
                    ),
                    onChanged: (v) => campos = v,
                  ),
                  if (error != null)
                    Text(
                      error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                final propuesta = esquema(titulo, campos);
                if (propuesta == null) {
                  cambiar(
                    () => error =
                        'Escribe un nombre y de 1 a $maximoLineas líneas de hasta $maximoLargo caracteres, sin repetir casillas en una misma sección.',
                  );
                } else if ([...catalogo, ...propias].any(
                  (f) =>
                      (!editar || f != base) &&
                      normal(f.nombre) == normal(propuesta.nombre),
                )) {
                  cambiar(() => error = 'Ese nombre ya existe.');
                } else {
                  Navigator.pop(ctx, propuesta);
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || resultado == null) return;
    final ok = await guardar([
      resultado,
      ...propias.where((f) => !editar || f != base),
    ]);
    if (ok && editar && mounted) {
      await cambiarFavorito(base!.nombre, resultado.nombre);
    }
  }

  void avisar(String texto) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(texto)));

  Future<bool> confirmar(String titulo, Widget contenido, String si) async =>
      await showDialog<bool>(
        context: context,
        routeSettings: ajustesVentana,
        builder: (ctx) => AlertDialog(
          title: Text(titulo),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(child: contenido),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(si),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> exportar(List<Ficha> cuales) async {
    final n = cuales.length;
    final ok = await confirmar(
      n == 1 ? 'Exportar «${cuales.single.nombre}»' : 'Exportar $n plantillas',
      const Text(
        'El archivo lleva solo el nombre y los campos, sin cifrar. Antes de compartirlo, comprueba que no escribiste datos de pacientes en ellos.',
      ),
      'Descargar',
    );
    if (!ok || !mounted) return;
    try {
      widget.descargar(
        n == 1 ? 'plantilla.json' : 'mis-plantillas.json',
        exportarPlantillas(cuales),
        tipo: 'application/json',
      );
    } catch (_) {
      avisar('No se pudo descargar el archivo.');
    }
  }

  Future<void> importar() async {
    final Importacion r;
    try {
      final archivo = await widget.elegir();
      if (archivo == null) return;
      r = leerPlantillas(archivo.bytes, propias);
    } on ArchivoNoValido catch (e) {
      if (mounted) avisar(e.mensaje);
      return;
    } catch (_) {
      if (mounted) avisar('No se pudo leer el archivo.');
      return;
    }
    if (!mounted) return;
    final notas = [
      if (r.repetidas > 0) 'Ya las tienes, iguales: ${r.repetidas}.',
      if (r.descartadas > 0)
        'No se pueden usar por estar incompletas o ser demasiado largas: ${r.descartadas}.',
    ];
    if (r.nuevas.isEmpty) {
      avisar(['No hay plantillas nuevas en el archivo.', ...notas].join(' '));
      return;
    }
    final n = r.nuevas.length;
    final ok = await confirmar(
      n == 1 ? 'Importar 1 plantilla' : 'Importar $n plantillas',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Se añaden a «Mis plantillas» sin reemplazar ninguna. Revisa su contenido antes de usarlas: no tienen validación médica.',
          ),
          const SizedBox(height: 12),
          for (final f in r.nuevas) Text('• ${f.nombre}'),
          for (final t in notas)
            Padding(padding: const EdgeInsets.only(top: 12), child: Text(t)),
        ],
      ),
      'Importar',
    );
    if (!ok || !mounted) return;
    if (await guardar([...r.nuevas, ...propias]) && mounted) {
      avisar(n == 1 ? 'Plantilla importada.' : '$n plantillas importadas.');
    }
  }

  Future<void> eliminar(Ficha f) async {
    final ok = await showDialog<bool>(
      context: context,
      routeSettings: ajustesVentana,
      builder: (ctx) => AlertDialog(
        title: Text('¿Eliminar ${f.nombre}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (mounted && ok == true) {
      if (await guardar(propias.where((e) => e != f).toList()) && mounted) {
        await cambiarFavorito(f.nombre);
      }
    }
  }

  final favoritos = <String>{};
  static const clave = 'hc.plantillas.favoritas.v1';
  SharedPreferences? prefs;

  @override
  void initState() {
    super.initState();
    cargar();
  }

  Future<void> cargar() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      for (final raw in p.getStringList(clavePropias) ?? <String>[]) {
        try {
          final partes = List<String>.from(jsonDecode(raw) as List);
          final f = esquema(partes.first, partes.skip(1).join('\n'));
          if (f != null) propias.add(f);
        } catch (_) {
          continue;
        }
      }
      prefs = p;
      favoritos.addAll(p.getStringList(clave) ?? []);
    });
  }

  @override
  Widget build(BuildContext context) {
    final lista = [...propias, ...catalogo]
        .where(
          (f) =>
              (!solo || favoritos.contains(f.nombre)) &&
              (area == 'Todas' || area == f.area) &&
              normal(
                [
                  f.nombre,
                  if (esNivel4(f)) 'Nivel 4',
                  atajos[f.nombre] ?? '',
                  f.area,
                  ...f.campos,
                ].join(' '),
              ).contains(q),
        )
        .toList();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Plantillas',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                Text(
                  '${catalogo.length} temas · ${catalogo.map((f) => f.area).toSet().length} áreas · Incluido con el token',
                ),
                const SizedBox(height: 12),
                const Text(
                  'Borradores sin validación médica. Revisa y adapta cada nota antes de usarla.',
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: prefs == null ? null : () => personalizar(),
                      icon: const Icon(Icons.add),
                      label: const Text('Crear plantilla personal'),
                    ),
                    OutlinedButton.icon(
                      onPressed: prefs == null ? null : importar,
                      icon: const Icon(Icons.file_open_outlined),
                      label: const Text('Importar'),
                    ),
                    if (propias.isNotEmpty)
                      OutlinedButton.icon(
                        onPressed: () => exportar(propias),
                        icon: const Icon(Icons.download),
                        label: const Text('Exportar mis plantillas'),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: busqueda,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Buscar tema, campo, /cpn o nivel 4',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (v) => setState(() => q = normal(v.trim())),
                ),
                DropdownButton<String>(
                  isExpanded: true,
                  value: area,
                  items: {'Todas', personales, ...catalogo.map((f) => f.area)}
                      .map((a) => DropdownMenuItem(value: a, child: Text(a)))
                      .toList(),
                  onChanged: (a) => setState(() => area = a!),
                ),
                Row(
                  children: [
                    Expanded(child: Text('${lista.length} resultados')),
                    FilterChip(
                      label: const Text('Favoritos'),
                      selected: solo,
                      onSelected: (v) => setState(() => solo = v),
                    ),
                  ],
                ),
                if (lista.isEmpty)
                  const Text('Prueba otra búsqueda o cambia los filtros.'),
                for (final f in lista)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: PopupMenuButton<String>(
                      tooltip: 'Personalizar',
                      enabled: prefs != null,
                      onSelected: (v) {
                        if (v == 'borrar') {
                          eliminar(f);
                        } else if (v == 'exportar') {
                          exportar([f]);
                        } else {
                          personalizar(f);
                        }
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'editar',
                          child: Text(
                            f.area == personales
                                ? 'Editar campos'
                                : 'Adaptar ${formatosDe(f).first.toLowerCase()}',
                          ),
                        ),
                        if (f.area == personales) ...const [
                          PopupMenuItem(
                            value: 'exportar',
                            child: Text('Exportar'),
                          ),
                          PopupMenuItem(
                            value: 'borrar',
                            child: Text('Eliminar'),
                          ),
                        ],
                      ],
                    ),
                    title: Text(f.nombre),
                    subtitle: Text(
                      [
                        f.area,
                        if (esNivel4(f)) 'Nivel 4',
                        if (atajos.containsKey(f.nombre)) atajos[f.nombre]!,
                      ].join(' · '),
                    ),
                    trailing: IconButton(
                      tooltip: favoritos.contains(f.nombre)
                          ? 'Quitar de favoritos'
                          : 'Guardar en favoritos',
                      icon: Icon(
                        favoritos.contains(f.nombre)
                            ? Icons.star
                            : Icons.star_border,
                      ),
                      onPressed: () {
                        setState(() {
                          if (!favoritos.add(f.nombre)) {
                            favoritos.remove(f.nombre);
                          }
                        });
                        prefs?.setStringList(clave, favoritos.toList());
                      },
                    ),
                    onTap: () => showDialog<void>(
                      context: context,
                      barrierDismissible: false,
                      routeSettings: ajustesVentana,
                      builder: (_) => EditorNota(f),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
