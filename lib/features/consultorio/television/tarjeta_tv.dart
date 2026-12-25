// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:flutter/material.dart';

import '../../../app/tema.dart';
import 'marco_tv_stub.dart'
    if (dart.library.js_interop) 'marco_tv_web.dart'
    as marco;

/// Televisión en la entrada. No carga nada hasta que la encienden: ni
/// reproductor, ni video, ni peticiones a otros sitios. No se puede quitar,
/// solo minimizar: queda la barra y el canal se apaga, sonido incluido; al
/// abrirla vuelve a conectarse.
class TarjetaTv extends StatefulWidget {
  const TarjetaTv({super.key});

  @override
  State<TarjetaTv> createState() => _TarjetaTvState();
}

class _TarjetaTvState extends State<TarjetaTv> {
  var _encendida = false;
  var _sinInternet = false;
  var _minimizada = false;

  void _encender() => setState(() {
    _sinInternet = !marco.hayInternetTv();
    _encendida = !_sinInternet;
  });

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    child: Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: RadiosMarca.tarjeta,
        side: const BorderSide(color: ColoresMarca.bordeCampo),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!_minimizada)
            AspectRatio(aspectRatio: 16 / 9, child: _pantalla()),
          SizedBox(
            height: 42,
            child: Row(
              children: [
                const SizedBox(width: 12),
                const Icon(
                  Icons.live_tv_outlined,
                  size: 20,
                  color: ColoresMarca.marca,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _encendida ? 'Televisión' : 'Televisión · usa tus datos',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13.5),
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() => _minimizada = !_minimizada),
                  icon: Icon(
                    _minimizada ? Icons.expand_more : Icons.expand_less,
                    size: 22,
                  ),
                  tooltip: _minimizada
                      ? 'Abrir la televisión'
                      : 'Minimizar la televisión',
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _pantalla() => _encendida
      ? marco.marcoTv()
      : InkWell(
          onTap: _encender,
          child: Ink(
            color: ColoresMarca.tinta,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.play_circle_outline,
                  color: Colors.white,
                  size: 46,
                ),
                const SizedBox(height: 6),
                Text(
                  _sinInternet
                      ? 'Sin internet. Toca para reintentar.'
                      : 'Ver televisión en vivo',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white),
                ),
              ],
            ),
          ),
        );
}
