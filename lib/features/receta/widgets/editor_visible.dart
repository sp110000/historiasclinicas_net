// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:flutter/material.dart';

import 'viewport_stub.dart' if (dart.library.js_interop) 'viewport_web.dart';

/// Ajusta solo el editor cuando el teclado cubre parte de la receta.
class EditorVisible extends StatefulWidget {
  const EditorVisible({super.key, required this.child});

  final Widget child;

  @override
  State<EditorVisible> createState() => _EditorVisibleState();
}

class _EditorVisibleState extends State<EditorVisible>
    with WidgetsBindingObserver {
  late final VoidCallback _desconectar;
  double _cubierto = 0;
  bool _pendiente = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    FocusManager.instance.addListener(_programar);
    _desconectar = observarViewport(_programar);
    _programar();
  }

  @override
  void dispose() {
    _desconectar();
    FocusManager.instance.removeListener(_programar);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeMetrics() => _programar();

  void _programar() {
    if (_pendiente || !mounted) return;
    _pendiente = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _pendiente = false;
      if (mounted) _ajustar();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _ajustar() {
    final caja = context.findRenderObject() as RenderBox?;
    if (caja == null || !caja.hasSize || caja.size.isEmpty) return;

    // El Scaffold puede haber descontado ya el teclado y la barra inferior.
    final limite = bordeVisible;
    final inferior = caja.localToGlobal(caja.size.bottomLeft(Offset.zero)).dy;
    final extra = limite == null
        ? 0.0
        : (inferior - limite).clamp(0.0, caja.size.height - 1).toDouble();
    if ((extra - _cubierto).abs() > 0.5) {
      setState(() => _cubierto = extra);
      _programar();
      return;
    }

    final foco = FocusManager.instance.primaryFocus?.context;
    if (foco == null || !foco.mounted) return;
    if (foco.findAncestorStateOfType<_EditorVisibleState>() != this) return;
    foco.visitAncestorElements((elemento) {
      if (elemento.widget is! TextField) return true;
      final campo = elemento.findRenderObject() as RenderBox?;
      if (campo == null || !campo.hasSize) return false;
      final alto = caja.size.height - _cubierto;
      // En indicaciones largas EditableText sigue el cursor al escribir.
      if (campo.size.height > alto) return false;
      final y = campo.localToGlobal(Offset.zero, ancestor: caja).dy;
      if (y < 8 || y + campo.size.height > alto - 16) {
        Scrollable.ensureVisible(elemento, alignment: 0.4);
      }
      return false;
    });
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: _cubierto),
    child: widget.child,
  );
}
