// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/tema.dart';
import '../../../core/consultorio/notas/calculos.dart';
import '../../../core/consultorio/notas/catalogo.dart';
import '../../../core/consultorio/notas/documento.dart';
import '../../../core/consultorio/notas/formatos.dart';
import '../../../core/consultorio/notas/prenatal.dart';
import '../../../core/consultorio/notas/traspaso.dart';
import '../../../core/widgets/campos.dart' show FormateadorFecha;
import 'cierre_stub.dart' if (dart.library.js_interop) 'cierre_web.dart';
import 'nota_prenatal.dart';

/// Nombre de las ventanas de Plantillas en el navegador raíz: así «Atrás»
/// las reconoce (ver [alSalirDePlantillas]).
const ajustesVentana = RouteSettings(name: 'plantillas/ventana');

/// «Atrás» del navegador cambia la dirección sin cerrar la ventana abierta:
/// la nota quedaría flotando sobre otra pantalla. Aquí cierra primero la
/// ventana (que pregunta si hay algo escrito) y no sale de Plantillas.
Future<bool> alSalirDePlantillas(BuildContext context) async {
  final raiz = Navigator.of(context, rootNavigator: true);
  Route<dynamic>? arriba;
  raiz.popUntil((r) {
    arriba = r;
    return true;
  });
  if (arriba?.settings.name != ajustesVentana.name) return true;
  await raiz.maybePop();
  return false;
}

class EditorNota extends StatefulWidget {
  const EditorNota(this.f, {super.key});
  final Ficha f;
  @override
  State<EditorNota> createState() => _EditorNotaState();
}

class _EditorNotaState extends State<EditorNota> {
  late Ficha f = widget.f;
  int formato = 0;

  /// Control prenatal: la nota redactada en lugar de los campos.
  bool redactada = false;
  bool prenatalEscrito = false;
  final _campos = <String, TextEditingController>{};

  /// Textos fijos que el médico confirmó: ninguno entra por defecto.
  final _incluidos = <String>{};
  late final void Function() _dejarDeVigilar;

  /// Cálculos de fechas que se ofrecen bajo su casilla.
  var _propuestas = <String, String>{};

  bool get escrito =>
      prenatalEscrito ||
      _incluidos.isNotEmpty ||
      _campos.values.any((c) => c.text.trim().isNotEmpty);

  @override
  void initState() {
    super.initState();
    _dejarDeVigilar = avisarAlCerrarPestana(() => escrito);
  }

  @override
  void dispose() {
    _dejarDeVigilar();
    _lista.dispose();
    for (final c in _campos.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _campo(String c) =>
      _campos.putIfAbsent(c, TextEditingController.new);

  Future<void> copiar(String texto) async {
    var mensaje = 'Copiado al portapapeles';
    try {
      await Clipboard.setData(ClipboardData(text: texto));
    } catch (_) {
      mensaje = 'No se pudo copiar. Selecciona el texto en la vista previa.';
    }
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(mensaje)));
    }
  }

  final _lista = ScrollController();

  /// Otro formato para el mismo paciente: pasa solo la identificación.
  Future<void> _seguirCon(Ficha otra) async {
    final si = await showDialog<bool>(
      context: context,
      routeSettings: ajustesVentana,
      builder: (ctx) => AlertDialog(
        title: Text('Seguir con «${otra.nombre}»'),
        content: const Text(
          'Pasan la identificación y los datos que no cambian. El resto de esta nota se borra: cópiala antes si la necesitas.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Seguir con el paciente'),
          ),
        ],
      ),
    );
    if (si != true || !mounted) return;
    final pasan = traspasar(f, {
      for (final c in _campos.entries) c.key: c.value.text,
    }, otra);
    setState(() {
      f = otra;
      formato = 0;
      _incluidos.clear();
      for (final c in _campos.values) {
        c.clear();
      }
      for (final MapEntry(:key, :value) in pasan.entries) {
        _campo(key).text = value;
      }
    });
    if (_lista.hasClients) _lista.jumpTo(0);
  }

  Future<void> _preguntar() async {
    final nav = Navigator.of(context);
    final descartar = await showDialog<bool>(
      context: context,
      routeSettings: ajustesVentana,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Descartar la nota?'),
        content: const Text('Lo escrito no se guarda en ninguna parte.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Seguir'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Descartar'),
          ),
        ],
      ),
    );
    if (descartar == true && mounted) nav.pop();
  }

  /// Con algo escrito no se cambia de formato. El elegido sigue activo, sin
  /// efecto, para que su etiqueta no se vea apagada.
  ValueChanged<bool>? _elegir(bool elegido, VoidCallback cambio) => elegido
      ? (_) {}
      : escrito
      ? null
      : (_) => setState(cambio);

  @override
  Widget build(BuildContext context) {
    final formatos = formatosDe(f);
    final prenatal = f.area != personales && f.nombre == temaPrenatal;
    return PopScope(
      canPop: !escrito,
      onPopInvokedWithResult: (salio, _) {
        if (!salio) _preguntar();
      },
      child: Dialog.fullscreen(
        child: Scaffold(
          appBar: AppBar(
            title: Text(f.nombre),
            leading: IconButton(
              tooltip: 'Cerrar y descartar',
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            actions: [
              if (siguientesDe(f) case final otros when otros.isNotEmpty)
                PopupMenuButton<Ficha>(
                  tooltip: 'Seguir con otro formato del mismo paciente',
                  icon: const Icon(Icons.arrow_forward),
                  enabled: escrito,
                  onSelected: _seguirCon,
                  itemBuilder: (_) => [
                    for (final o in otros)
                      PopupMenuItem(value: o, child: Text(o.nombre)),
                  ],
                ),
            ],
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: ListView(
                  controller: _lista,
                  padding: const EdgeInsets.all(18),
                  children: [
                    const Text(
                      'Borrador pendiente de revisión médica · Sin autoguardado: los datos solo están en esta ventana y se borran al cerrarla.',
                    ),
                    if (formatos.length > 1 || prenatal) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final (i, nombre) in formatos.indexed)
                            ChoiceChip(
                              label: Text(nombre),
                              selected: !redactada && formato == i,
                              onSelected: _elegir(
                                !redactada && formato == i,
                                () {
                                  formato = i;
                                  redactada = false;
                                },
                              ),
                            ),
                          if (prenatal)
                            ChoiceChip(
                              label: const Text('Redactada (prototipo)'),
                              selected: redactada,
                              onSelected: _elegir(
                                redactada,
                                () => redactada = true,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text('Elige el formato antes de escribir.'),
                    ],
                    if (redactada)
                      NotaPrenatal(
                        alCopiar: copiar,
                        alEscribir: (v) => setState(() => prenatalEscrito = v),
                      )
                    else
                      ..._porCampos(context),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _porCampos(BuildContext context) {
    final documento = leerDocumento(secciones(f, formato));
    final valores = {for (final c in _campos.entries) c.key: c.value.text};
    _propuestas = proponerCalculos(documento, valores, hoy: DateTime.now());
    final faltan = documento.campos
        .where((c) => (valores[c.clave] ?? '').trim().isEmpty)
        .length;
    final nota = redactarDocumento(
      tituloNota(f, formato),
      documento,
      valores,
      _incluidos,
    );
    return [
      const SizedBox(height: 8),
      const Text(
        'Lo que dejes vacío sale como «$vacio». El botón de cada casilla escribe las respuestas de un toque.',
      ),
      for (final (i, s) in documento.secciones.indexed)
        Padding(
          key: ValueKey('${f.nombre}/$formato/$i'),
          padding: const EdgeInsets.only(top: 24),
          child: _seccion(context, s, valores),
        ),
      ...vistaPrevia(
        context,
        titulo: 'Vista previa · $faltan casillas sin registrar',
        nota: nota,
        boton: escrito ? 'Copiar borrador' : 'Copiar formato vacío',
        alCopiar: () => copiar(nota),
      ),
    ];
  }

  Widget _seccion(
    BuildContext context,
    Seccion s,
    Map<String, String> valores,
  ) {
    const suave = TextStyle(color: ColoresMarca.textoSuave);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (s.titulo.isNotEmpty)
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    s.titulo,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Copiar ${s.titulo}',
                icon: const Icon(Icons.copy_outlined, size: 18),
                onPressed: () =>
                    copiar(redactarSeccion(s, valores, _incluidos)),
              ),
            ],
          ),
        if (s.ayuda.isNotEmpty) Text(s.ayuda, style: suave),
        if (s.titulo.startsWith('EXAMEN') || s.titulo.startsWith('REVISIÓN'))
          TextButton(
            onPressed: () => setState(() {
              for (final c in Documento([s], false).campos) {
                final t = _campo(c.clave);
                if (t.text.trim().isEmpty) t.text = 'No evaluado';
              }
            }),
            child: const Text('Lo vacío, no evaluado'),
          ),
        for (final l in s.lineas)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: switch (l) {
              LineaCasillas(:final casillas, :final rotulo, :final libre) =>
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (rotulo.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(rotulo, style: suave),
                      ),
                    _casillas(casillas, libre: libre),
                  ],
                ),
              LineaFrase(:final nuevas) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_frase(l, valores), style: suave),
                  if (nuevas.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _casillas(nuevas),
                  ],
                ],
              ),
              LineaFija(:final clave, :final texto) => CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _incluidos.contains(clave),
                title: const Text('Incluir en la nota, si se hizo'),
                subtitle: Text(texto),
                onChanged: (v) => setState(
                  () => v == true
                      ? _incluidos.add(clave)
                      : _incluidos.remove(clave),
                ),
              ),
            },
          ),
      ],
    );
  }

  String _frase(LineaFrase l, Map<String, String> valores) =>
      redactarSeccion(Seccion('', '')..lineas.add(l), valores, const {});

  /// Una casilla sola, o con ayuda, ocupa todo el ancho; las demás se
  /// reparten como en el papel.
  Widget _casillas(List<Casilla> casillas, {bool libre = false}) =>
      LayoutBuilder(
        builder: (context, c) {
          final columnas = casillas.length == 1
              ? 1
              : c.maxWidth >= 720
              ? 3
              : c.maxWidth >= 440
              ? 2
              : 1;
          final ancho = (c.maxWidth - 12 * (columnas - 1)) / columnas - 0.01;
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final x in casillas)
                SizedBox(
                  width: x.ayuda.isEmpty ? ancho : c.maxWidth,
                  child: _casilla(x, libre: libre),
                ),
            ],
          );
        },
      );

  Widget _casilla(Casilla c, {required bool libre}) {
    final texto = _campo(c.clave);
    final respuestas = [...c.opciones, ...estadosCampo];
    final escrita = texto.text.trim();
    final propuesta = _propuestas[c.clave];
    final campo = TextFormField(
      key: ValueKey(c.clave),
      controller: texto,
      maxLines: null,
      minLines: libre ? 2 : 1,
      inputFormatters: [if (_esFecha(c)) FormateadorFecha()],
      autocorrect: false,
      enableSuggestions: false,
      decoration: InputDecoration(
        labelText: libre ? null : c.etiqueta,
        hintText: _esFecha(c) ? 'dd/mm/aaaa' : 'Sin registrar',
        suffixText: c.unidad.isEmpty ? null : c.unidad,
        helperText: c.ayuda.isEmpty ? null : c.ayuda,
        helperMaxLines: 8,
        // Solo sobre una casilla vacía o con otra respuesta de un toque:
        // nunca reemplaza lo que escribió el médico.
        suffixIcon: PopupMenuButton<String>(
          tooltip: 'Respuestas de un toque',
          icon: const Icon(Icons.rule, size: 20),
          enabled: escrita.isEmpty || respuestas.contains(escrita),
          onSelected: (v) => setState(() => texto.text = v),
          itemBuilder: (_) => [
            for (final r in respuestas) PopupMenuItem(value: r, child: Text(r)),
          ],
        ),
      ),
      onChanged: (_) => setState(() {}),
    );
    if (propuesta == null || propuesta == escrita) return campo;
    // Si ya hay algo distinto escrito, se ve la diferencia y no se reemplaza.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        campo,
        if (escrita.isEmpty)
          TextButton.icon(
            icon: const Icon(Icons.calculate_outlined, size: 18),
            label: Text('Usar $propuesta, por las fechas'),
            onPressed: () => setState(() => texto.text = propuesta),
          )
        else
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Por las fechas da $propuesta. Verifica.',
              style: const TextStyle(color: ColoresMarca.aviso),
            ),
          ),
      ],
    );
  }

  /// Casillas que solo llevan una fecha. El formateador quita lo que no sea
  /// número, así que no va en las que mezclan fecha y texto.
  static bool _esFecha(Casilla c) => const {
    'Fecha',
    'Fecha de atención',
    'Fecha de nacimiento',
    'Fecha de ingreso',
    'FUM',
    'FPP',
  }.contains(c.etiqueta);
}

/// El final de las dos formas de nota: el texto y el botón de copiar.
List<Widget> vistaPrevia(
  BuildContext context, {
  required String titulo,
  required String nota,
  required String boton,
  required VoidCallback? alCopiar,
}) => [
  const Divider(height: 36),
  Text(titulo, style: Theme.of(context).textTheme.titleLarge),
  const SizedBox(height: 12),
  if (nota.isNotEmpty) SelectableText(nota),
  const SizedBox(height: 16),
  const Text(
    'Verifica el contenido y borra el portapapeles después de pegar.',
    style: TextStyle(color: ColoresMarca.textoSuave),
  ),
  const SizedBox(height: 12),
  FilledButton.icon(
    icon: const Icon(Icons.copy),
    label: Text(boton),
    onPressed: alCopiar,
  ),
];
