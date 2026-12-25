// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'dart:async';

import 'package:barcode/barcode.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/tema.dart';
import '../../../core/consultorio/sincronizacion/directo.dart';
import '../../../core/consultorio/sincronizacion/enlace.dart';
import '../../../core/consultorio/sincronizacion/segmento.dart';
import '../../../core/consultorio/sincronizacion/sincronizador.dart';
import '../../../core/widgets/campos.dart';
import '../../../core/widgets/titulo_dialogo.dart';
import '../widgets/comunes.dart';
import 'equipos_provider.dart';

/// Conecta este equipo con otro del médico que tenga al lado, en la misma
/// red wifi y sin internet. `true` si terminaron al día.
Future<bool> mostrarConexionDirecta(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _ConexionDirecta(),
    ) ??
    false;

enum _Paso { elegir, preparando, mostrar, responder, pasando, listo }

class _ConexionDirecta extends ConsumerStatefulWidget {
  const _ConexionDirecta();

  @override
  ConsumerState<_ConexionDirecta> createState() => _ConexionDirectaState();
}

class _ConexionDirectaState extends ConsumerState<_ConexionDirecta> {
  late final EnlaceDirecto _enlace = ref.read(enlaceDirectoProvider);
  var _paso = _Paso.elegir;
  var _camara = false;
  var _codigo = '';
  var _recibidos = 0;
  String? _error;
  ResultadoSincronizacion? _resultado;

  @override
  void initState() {
    super.initState();
    unawaited(
      _enlace.hayCamara().then((si) {
        if (mounted) setState(() => _camara = si);
      }),
    );
  }

  @override
  void dispose() {
    _enlace.cerrar();
    super.dispose();
  }

  /// Los errores vuelven al principio, con el motivo a la vista.
  Future<void> _intentar(Future<void> Function() f) async {
    setState(() => _error = null);
    try {
      await f();
    } on Object catch (e) {
      if (!mounted) return;
      _enlace.cerrar();
      setState(() {
        _paso = _Paso.elegir;
        _error = e is Cancelado
            ? null
            : e is StateError
            ? e.message
            : e is ErrorEnlace || e is ErrorDelOtroEquipo
            ? '$e'
            : mensajeDeError(e);
      });
    }
  }

  Future<void> _mostrar() => _intentar(() async {
    setState(() => _paso = _Paso.preparando);
    final c = await _enlace.iniciar(conCamara: _camara);
    if (!mounted) return;
    setState(() {
      _codigo = c;
      _paso = _Paso.mostrar;
    });
  });

  Future<String?> _leer(String titulo, {required bool conCamara}) => conCamara
      ? _enlace.escanear(titulo)
      : showDialog<String>(
          context: context,
          builder: (_) => _PegarCodigo(titulo: titulo),
        );

  Future<void> _leerPrimero({required bool conCamara}) => _intentar(() async {
    final c = await _leer(
      'Lee el código del otro equipo',
      conCamara: conCamara,
    );
    if (c == null || !mounted) return;
    setState(() => _paso = _Paso.preparando);
    final respuesta = await _enlace.responder(c, conCamara: _camara);
    if (!mounted) return;
    setState(() {
      _codigo = respuesta;
      _paso = _Paso.responder;
    });
    await _enlace.conectado(const Duration(minutes: 3));
    await _conversar();
  });

  Future<void> _leerRespuesta({required bool conCamara}) => _intentar(() async {
    final c = await _leer(
      'Lee la respuesta del otro equipo',
      conCamara: conCamara,
    );
    if (c == null || !mounted) return;
    await _enlace.completar(c);
    if (!mounted) return;
    setState(() => _paso = _Paso.pasando);
    await _enlace.conectado(const Duration(seconds: 25));
    await _conversar();
  });

  Future<void> _conversar() async {
    if (!mounted) return;
    setState(() {
      _paso = _Paso.pasando;
      _recibidos = 0;
    });
    final r = await ref
        .read(sincronizacionProvider.notifier)
        .conversarPor(
          _enlace,
          entrar: (consultorio) async {
            if (!mounted || !await pedirFrase(context, consultorio)) {
              throw const Cancelado();
            }
          },
          alRecibir: (n) {
            if (mounted) setState(() => _recibidos = n);
          },
        );
    if (mounted) {
      setState(() {
        _resultado = r;
        _paso = _Paso.listo;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = _resultado;
    return AlertDialog(
      title: const TituloDialogo('Conectar por wifi', icono: Icons.wifi),
      scrollable: true,
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_error != null) ...[
              Text(_error!, style: const TextStyle(color: ColoresMarca.error)),
              const SizedBox(height: 14),
            ],
            ...switch (_paso) {
              _Paso.elegir => [
                const Text(
                  'Pon los dos equipos juntos, en la misma red wifi, y abre '
                  'esta ventana en ambos. No hace falta internet.',
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: _mostrar,
                  icon: const Icon(Icons.qr_code_2),
                  label: const Text('Mostrar un código aquí'),
                ),
                const SizedBox(height: 10),
                ..._leerCon(
                  'Leer el código del otro equipo',
                  'Pegar el código del otro equipo',
                  _leerPrimero,
                ),
                if (_camara) ...[
                  const SizedBox(height: 14),
                  const Text(
                    'El navegador pedirá permiso para la cámara: la usa para '
                    'leer el código y para encontrar al otro equipo en tu red. '
                    'No guarda ninguna imagen.',
                    style: TextStyle(
                      fontSize: 13,
                      color: ColoresMarca.textoSuave,
                    ),
                  ),
                ],
              ],
              _Paso.preparando => _espera('Preparando el código…'),
              _Paso.mostrar => [
                const Text(
                  'En el otro equipo elige «Leer el código del otro equipo». '
                  'Después lee aquí la respuesta que te muestre.',
                ),
                _Qr(_codigo),
                ..._leerCon(
                  'Leer la respuesta',
                  'Pegar la respuesta',
                  _leerRespuesta,
                ),
              ],
              _Paso.responder => [
                const Text(
                  'Ahora lee esta respuesta con el primer equipo, en «Leer la '
                  'respuesta».',
                ),
                _Qr(_codigo),
                const LinearProgressIndicator(),
              ],
              _Paso.pasando => _espera(
                _recibidos == 0
                    ? 'Poniendo al día los dos equipos…'
                    : 'Recibiendo… ($_recibidos)',
              ),
              _Paso.listo => [
                const Icon(
                  Icons.check_circle_outline,
                  color: ColoresMarca.estadoOk,
                  size: 48,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Los dos equipos quedaron al día.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                if (r != null && r.recibidos > 0)
                  Text(
                    r.recibidos == 1
                        ? 'Aquí llegó 1 dato.'
                        : 'Aquí llegaron ${r.recibidos} datos.',
                    textAlign: TextAlign.center,
                  ),
              ],
            },
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, _paso == _Paso.listo),
          child: Text(_paso == _Paso.listo ? 'Cerrar' : 'Cancelar'),
        ),
      ],
    );
  }

  List<Widget> _espera(String texto) => [
    const LinearProgressIndicator(),
    const SizedBox(height: 14),
    Text(texto, textAlign: TextAlign.center),
  ];

  List<Widget> _leerCon(
    String camara,
    String pegar,
    Future<void> Function({required bool conCamara}) f,
  ) => [
    if (_camara) ...[
      FilledButton.tonalIcon(
        onPressed: () => f(conCamara: true),
        icon: const Icon(Icons.qr_code_scanner),
        label: Text(camara),
      ),
      const SizedBox(height: 6),
    ],
    TextButton(onPressed: () => f(conCamara: false), child: Text(pegar)),
  ];
}

class _Qr extends StatelessWidget {
  const _Qr(this.codigo);

  final String codigo;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 14),
    child: Column(
      children: [
        Semantics(
          image: true,
          label: 'Código QR',
          child: Container(
            color: Colors.white,
            padding: const EdgeInsets.all(16),
            child: CustomPaint(
              size: const Size.square(268),
              painter: _PintorQr(codigo),
            ),
          ),
        ),
        TextButton.icon(
          onPressed: () => Clipboard.setData(ClipboardData(text: codigo)),
          icon: const Icon(Icons.copy_outlined),
          label: const Text('Copiar el código'),
        ),
      ],
    ),
  );
}

class _PintorQr extends CustomPainter {
  _PintorQr(this.codigo);

  final String codigo;

  @override
  void paint(Canvas canvas, Size size) {
    final negro = Paint()
      ..color = Colors.black
      ..isAntiAlias = false;
    for (final e in Barcode.qrCode(
      errorCorrectLevel: BarcodeQRCorrectionLevel.low,
    ).make(codigo, width: size.width, height: size.height)) {
      if (e is BarcodeBar && e.black) {
        canvas.drawRect(Rect.fromLTWH(e.left, e.top, e.width, e.height), negro);
      }
    }
  }

  @override
  bool shouldRepaint(_PintorQr anterior) => anterior.codigo != codigo;
}

class _PegarCodigo extends StatefulWidget {
  const _PegarCodigo({required this.titulo});

  final String titulo;

  @override
  State<_PegarCodigo> createState() => _PegarCodigoState();
}

class _PegarCodigoState extends State<_PegarCodigo> {
  var _texto = '';

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: TituloDialogo(widget.titulo, icono: Icons.content_paste_outlined),
    content: SizedBox(
      width: 420,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'En el otro equipo pulsa «Copiar el código» y pásalo a este (por '
            'ejemplo, por WhatsApp Web o correo). Sirve una sola vez.',
          ),
          const SizedBox(height: 14),
          CampoTexto(
            etiqueta: 'Código',
            mayusculas: TextCapitalization.none,
            alCambiar: (v) => _texto = v,
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _texto.trim()),
        child: const Text('Continuar'),
      ),
    ],
  );
}

/// Equipo nuevo: pide la frase de los otros equipos y abre el consultorio.
Future<bool> pedirFrase(BuildContext context, Uint8List consultorio) async =>
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _PedirFrase(consultorio),
    ) ??
    false;

class _PedirFrase extends ConsumerStatefulWidget {
  const _PedirFrase(this.consultorio);

  final Uint8List consultorio;

  @override
  ConsumerState<_PedirFrase> createState() => _PedirFraseState();
}

class _PedirFraseState extends ConsumerState<_PedirFrase> {
  var _secreto = '';
  var _conCodigo = false;
  var _trabajando = false;
  String? _error;

  Future<void> _abrir() async {
    setState(() {
      _trabajando = true;
      _error = null;
    });
    try {
      await ref
          .read(sincronizacionProvider.notifier)
          .unirse(widget.consultorio, _secreto, esCodigo: _conCodigo);
      if (mounted) Navigator.pop(context, true);
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _trabajando = false;
          _error = e is AppDesactualizada ? '$e' : mensajeDeError(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const TituloDialogo(
      'Encontramos tu consultorio',
      icono: Icons.lock_open_outlined,
    ),
    content: SizedBox(
      width: 440,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _conCodigo
                ? 'Escribe tu código de recuperación.'
                : 'Escribe la misma frase de acceso que usas en tu otro equipo.',
          ),
          const SizedBox(height: 16),
          CampoTexto(
            key: ValueKey(_conCodigo),
            etiqueta: _conCodigo ? 'Código de recuperación' : 'Frase de acceso',
            oculto: !_conCodigo,
            mayusculas: _conCodigo
                ? TextCapitalization.characters
                : TextCapitalization.none,
            alCambiar: (v) => _secreto = v,
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: const TextStyle(color: ColoresMarca.error)),
          ],
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: _trabajando
                  ? null
                  : () => setState(() {
                      _conCodigo = !_conCodigo;
                      _secreto = '';
                      _error = null;
                    }),
              child: Text(
                _conCodigo
                    ? 'Usar la frase de acceso'
                    : 'Usar el código de recuperación',
              ),
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: _trabajando ? null : () => Navigator.pop(context, false),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: _trabajando ? null : _abrir,
        child: Text(_trabajando ? 'Abriendo…' : 'Abrir aquí'),
      ),
    ],
  );
}
