// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/tema.dart';
import '../../../core/consultorio/acceso/token_acceso.dart';
import '../../../core/widgets/recuadro_icono.dart';
import '../respaldo/flujos_respaldo.dart';
import '../equipos/equipo_nuevo.dart';
import '../widgets/comunes.dart';
import 'acceso_provider.dart';
import '../television/tarjeta_tv.dart';
import 'marco_acceso.dart';

const _ajeno =
    'Este token no es para este equipo. Ábrelo en el mismo navegador desde el '
    'que lo compraste.';

const _verdeWhatsApp = Color(0xFF128C3E);
const _azulWompi = Color(0xFF011830);
const _limaWompi = Color(0xFFC5F542);

/// Compra y activación con token. Internet solo hace falta para pagar:
/// el token se verifica aquí mismo.
class PantallaAcceso extends ConsumerStatefulWidget {
  const PantallaAcceso({super.key});

  @override
  ConsumerState<PantallaAcceso> createState() => _PantallaAccesoState();
}

class _PantallaAccesoState extends ConsumerState<PantallaAcceso> {
  final _celular = TextEditingController();
  final _token = TextEditingController();
  String? _errorCelular;
  String? _errorToken;
  var _ingresando = false;

  @override
  void initState() {
    super.initState();
    final e = ref.read(accesoProvider);
    if (e.celular case final c?) _celular.text = _FormatoCelular.agrupar(c);
    if (e.tokenAjeno) _errorToken = _ajeno;
  }

  @override
  void dispose() {
    _celular.dispose();
    _token.dispose();
    super.dispose();
  }

  String? _celularValido() {
    final c = _celular.text.replaceAll(' ', '');
    final ok = RegExp(r'^(3\d{9}|\+\d{8,15})$').hasMatch(c);
    setState(() {
      _errorToken = null;
      _errorCelular = ok
          ? null
          : 'Escribe un celular de 10 dígitos. Si es de otro país, empieza '
                'con + y el indicativo.';
    });
    return ok ? c : null;
  }

  void _sinInternet() => mostrarMensaje(
    context,
    'Sin internet. Solo hace falta para comprar el token: vuelve a '
    'intentarlo cuando tengas conexión.',
  );

  Future<void> _comprar() async {
    final c = _celularValido();
    if (c == null) return;
    final ok = await ref.read(accesoProvider.notifier).comprar(c);
    if (!ok && mounted) _sinInternet();
  }

  void _traerToken() {
    if (!ref.read(accesoProvider.notifier).traerToken()) _sinInternet();
  }

  void _pedirAyuda() {
    final c = _celularValido();
    if (c != null) ref.read(accesoProvider.notifier).pedirAyuda(c);
  }

  /// Para pedir un token a mano: emitir.html lee la línea «Equipo: …».
  void _codigo() {
    final codigo = 'Equipo: ${ref.read(accesoProvider.notifier).equipo}';
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Código de este equipo'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableText(codigo, style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 12),
            const Text(
              'Sirve para entregarte un token hecho para este equipo.',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
          FilledButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: codigo));
              Navigator.pop(context);
              mostrarMensaje(this.context, 'Código copiado.');
            },
            child: const Text('Copiar'),
          ),
        ],
      ),
    );
  }

  Future<void> _ingresar() async {
    if (_ingresando) return;
    final token = extraerToken(_token.text);
    if (token == null) {
      setState(
        () => _errorToken = 'Pega el token completo que llegó a tu correo.',
      );
      return;
    }
    setState(() {
      _ingresando = true;
      _errorToken = null;
    });
    final ok = await ref.read(accesoProvider.notifier).ingresar(token);
    if (!mounted) return;
    setState(() {
      _ingresando = false;
      if (!ok) {
        _errorToken = _ajeno;
      }
    });
  }

  Future<void> _pegar() async {
    String? texto;
    try {
      texto = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    } catch (_) {
      // El navegador no dio permiso: queda pegar con el teclado.
    }
    if (!mounted) return;
    final token = extraerToken(texto ?? '');
    if (token == null) {
      mostrarMensaje(context, 'No hay un token para pegar. Cópialo de nuevo.');
      return;
    }
    _token.text = token;
    setState(() => _errorToken = null);
  }

  @override
  Widget build(BuildContext context) {
    final enCompra = ref.watch(accesoProvider).celular != null;
    final movil = MediaQuery.sizeOf(context).width < 600;
    const grande = TextStyle(fontSize: 20, color: ColoresMarca.tinta);
    InputDecoration campo(String etiqueta, String? error) => InputDecoration(
      labelText: etiqueta,
      errorText: error,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
    );
    return MarcoAcceso(
      lateral: const TarjetaTv(),
      children: [
        Container(
          padding: EdgeInsets.fromLTRB(
            movil ? 16 : 28,
            movil ? 16 : 18,
            movil ? 16 : 28,
            movil ? 18 : 24,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: RadiosMarca.tarjeta,
            border: Border.all(color: ColoresMarca.bordeCampo),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(
                children: [
                  RecuadroIcono(
                    Icons.lock_outline,
                    color: ColoresMarca.marca,
                    lado: 46,
                    tamanoIcono: 28,
                  ),
                  SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Acceso con token',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 26),
              TextField(
                controller: _celular,
                keyboardType: TextInputType.phone,
                autofillHints: const [AutofillHints.telephoneNumberNational],
                onChanged: (_) => setState(() {}),
                inputFormatters: [_FormatoCelular()],
                style: grande,
                decoration: campo('Tu número de WhatsApp', _errorCelular)
                    .copyWith(
                      hintText: '300 000 0000',
                      errorMaxLines: 3,
                      prefixIcon: _celular.text.startsWith('+')
                          ? null
                          : const _PrefijoColombia(),
                    ),
              ),
              const SizedBox(height: 16),
              _BotonWompi(alPulsar: _comprar),
              const SizedBox(height: 10),
              _aviso(enCompra),
              const SizedBox(height: 10),
              const Text(
                'El token activa este navegador.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, color: ColoresMarca.tintaSuave),
              ),
              const SizedBox(height: 22),
              TextField(
                controller: _token,
                autocorrect: false,
                enableSuggestions: false,
                style: grande.copyWith(fontSize: 17),
                onSubmitted: (_) => _ingresar(),
                decoration: campo('Token de un solo uso', _errorToken).copyWith(
                  hintText: '––––––',
                  hintStyle: grande.copyWith(letterSpacing: 24),
                  errorMaxLines: 3,
                  suffixIcon: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: IconButton(
                      onPressed: _pegar,
                      icon: const Icon(Icons.content_paste_outlined),
                      tooltip: 'Pegar el token',
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _ingresando ? null : _ingresar,
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.standard,
                  minimumSize: const Size.fromHeight(50),
                  textStyle: const TextStyle(
                    fontFamily: 'InstrumentSans',
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: _ingresando
                    ? const Text('Activando…')
                    : const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Ingresar'),
                          SizedBox(width: 10),
                          Icon(Icons.arrow_forward, size: 26),
                        ],
                      ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: () => mostrarEquipoNuevo(context, ref),
          icon: const Icon(Icons.devices_outlined),
          label: const Text('Ya tengo token en otro equipo'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [
            _enlace('Privacidad', () => _legal('Privacidad', _privacidad)),
            _enlace(
              'Términos de uso',
              () => _legal('Términos de uso', _terminos),
            ),
            _enlace(
              'Varios computadores',
              () => _legal('Varios computadores', _clinica),
            ),
            _enlace(
              'Restaurar un respaldo',
              () => restaurarDesdeArchivo(context, ref),
            ),
            _enlace('Código de este equipo', _codigo),
            if (ref.watch(configAccesoProvider)?.whatsapp != null)
              TextButton.icon(
                onPressed: _pedirAyuda,
                icon: const _IconoWhatsApp(),
                label: const Text('Ayuda'),
                style: TextButton.styleFrom(
                  foregroundColor: ColoresMarca.tintaSuave,
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _enlace(String texto, VoidCallback f) => TextButton(
    onPressed: f,
    style: TextButton.styleFrom(foregroundColor: ColoresMarca.tintaSuave),
    child: Text(texto),
  );

  /// Bajo el botón de Wompi: antes de pagar, cómo llega el token; después,
  /// cómo traerlo si algo se interrumpió.
  Widget _aviso(bool enCompra) => enCompra
      ? OutlinedButton.icon(
          onPressed: _traerToken,
          icon: const Icon(Icons.download_done, color: ColoresMarca.estadoOk),
          label: const Text('Ya pagué: traer mi token'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(46),
          ),
        )
      : const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.verified_outlined, color: ColoresMarca.estadoOk),
            SizedBox(width: 10),
            Flexible(
              child: Text(
                'Tu token se activa solo al confirmar el pago.',
                style: TextStyle(fontSize: 15),
              ),
            ),
          ],
        );

  void _legal(String titulo, String texto) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(titulo),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(child: Text(texto)),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cerrar'),
        ),
      ],
    ),
  );
}

const _privacidad =
    'Tus pacientes, historias, fotos, agenda y caja se guardan solo en este '
    'equipo. No se envían a nuestros servidores. Si conectas otro equipo '
    'tuyo, pasan a él cifrados con tu frase: por tu wifi, por la carpeta que '
    'elijas o por tu Google Drive.\n\n'
    'Wompi procesa el pago: los datos de tu tarjeta o cuenta los recibe Wompi, '
    'no nosotros.\n\n'
    'Para venderte el token, la academia de historiasclinicas.net guarda tu '
    'correo, tu celular, el estado del pago y un identificador al azar de este '
    'equipo.\n\n'
    'Si pides ayuda por WhatsApp, el mensaje lleva tu celular y ese '
    'identificador. Tú lo ves y decides enviarlo.';

const _clinica =
    'Para abrir tu consultorio en otro equipo no pagas otro token: pulsa «Ya '
    'tengo token en otro equipo» y sigue los pasos. Sirve para los equipos '
    'de un mismo médico, hasta 5.\n\n'
    'Para una clínica con varias personas trabajando a la vez, sin internet, '
    'estamos desarrollando una integración. Su precio es de 2 '
    'salarios mínimos legales mensuales vigentes en Colombia. Todavía no está '
    'a la venta.';

const _terminos =
    'El token se paga una vez y activa un navegador de un equipo. Para abrir '
    'tu consultorio en otros equipos tuyos (hasta 5) no pagas otro token: es '
    'para un solo médico. El precio está en pesos colombianos. Antes de '
    'pagar lo verás, con su equivalencia en la moneda de tu país.\n\n'
    'Después de activarla, la app funciona sin conexión. Si borras los datos '
    'del navegador o cambias de equipo, conecta otro de tus equipos o restaura '
    'tu respaldo.\n\n'
    'La custodia de las historias clínicas y sus respaldos es tuya. Nosotros '
    'no tenemos copia y no podemos recuperarlas.\n\n'
    'Responsable: Santiago Polo Ballesteros.';

/// Colombia: solo dígitos, agrupados «300 123 4567»; acepta pegar con +57.
/// Otro país: «+» y los dígitos con el indicativo.
class _FormatoCelular extends TextInputFormatter {
  static String agrupar(String v) {
    var d = v.replaceAll(RegExp(r'\D'), '');
    if (v.trimLeft().startsWith('+') && !d.startsWith('57')) {
      return '+${d.substring(0, d.length.clamp(0, 15))}';
    }
    if (v.trimLeft().startsWith('+')) d = d.substring(2);
    if (d.length == 12 && d.startsWith('57')) d = d.substring(2);
    if (d.length > 10) d = d.substring(0, 10);
    return [
      d.substring(0, d.length.clamp(0, 3)),
      if (d.length > 3) d.substring(3, d.length.clamp(3, 6)),
      if (d.length > 6) d.substring(6),
    ].join(' ');
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue anterior,
    TextEditingValue nuevo,
  ) {
    final texto = agrupar(nuevo.text);
    // El cursor queda tras los mismos dígitos que tenía a la izquierda.
    final fin = nuevo.selection.end;
    final digitos = fin < 0
        ? 15
        : nuevo.text.substring(0, fin).replaceAll(RegExp(r'\D'), '').length;
    var i = 0;
    for (var n = 0; i < texto.length && n < digitos; i++) {
      if (texto[i] != ' ' && texto[i] != '+') n++;
    }
    if (i == 0 && texto.startsWith('+')) i = 1;
    return TextEditingValue(
      text: texto,
      selection: TextSelection.collapsed(offset: i),
    );
  }
}

class _PrefijoColombia extends StatelessWidget {
  const _PrefijoColombia();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 20, right: 18),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: const SizedBox(
              width: 29,
              height: 20,
              child: Column(
                children: [
                  Expanded(
                    flex: 2,
                    child: ColoredBox(
                      color: Color(0xFFFCD116),
                      child: SizedBox.expand(),
                    ),
                  ),
                  Expanded(
                    child: ColoredBox(
                      color: Color(0xFF003893),
                      child: SizedBox.expand(),
                    ),
                  ),
                  Expanded(
                    child: ColoredBox(
                      color: Color(0xFFCE1126),
                      child: SizedBox.expand(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 13),
          const Text('+57', style: TextStyle(fontSize: 20)),
          const SizedBox(width: 18),
          const SizedBox(
            height: 26,
            child: VerticalDivider(width: 1, color: ColoresMarca.pista),
          ),
        ],
      ),
    );
  }
}

class _BotonWompi extends StatelessWidget {
  const _BotonWompi({required this.alPulsar});

  final VoidCallback alPulsar;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: alPulsar,
      style: FilledButton.styleFrom(
        backgroundColor: _azulWompi,
        visualDensity: VisualDensity.standard,
        minimumSize: const Size.fromHeight(52),
        padding: const EdgeInsets.symmetric(horizontal: 12),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Wompi',
              style: TextStyle(
                fontSize: 31,
                height: 1,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.8,
                color: _limaWompi,
              ),
            ),
            Container(
              width: 1.2,
              height: 32,
              margin: const EdgeInsets.symmetric(horizontal: 30),
              color: Colors.white,
            ),
            const Text(
              'Comprar token',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

/// Globo de WhatsApp: contorno con cola y el auricular dentro.
class _IconoWhatsApp extends StatelessWidget {
  const _IconoWhatsApp();

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size.square(23), painter: _PintorWhatsApp());
}

class _PintorWhatsApp extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    canvas.drawPath(
      Path()
        ..moveTo(2, 22)
        ..lineTo(3.4, 16.9)
        ..arcToPoint(
          const Offset(7.2, 20.6),
          radius: const Radius.circular(9.6),
          largeArc: true,
        )
        ..close(),
      Paint()
        ..color = _verdeWhatsApp
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round,
    );
    final t = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(Icons.call.codePoint),
        style: TextStyle(
          fontFamily: Icons.call.fontFamily,
          fontSize: 12,
          color: _verdeWhatsApp,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    t.paint(canvas, const Offset(6.2, 5.8));
  }

  @override
  bool shouldRepaint(_PintorWhatsApp old) => false;
}
