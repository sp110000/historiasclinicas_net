// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:flutter/material.dart';

import '../../../app/tema.dart';
import 'canales.dart';
import 'marco_tv_stub.dart'
    if (dart.library.js_interop) 'marco_tv_web.dart'
    as marco;

/// Televisión en la entrada. No carga nada hasta que la encienden: ni
/// reproductor, ni video, ni peticiones a otros sitios. No se puede quitar,
/// solo minimizar: el canal se apaga, sonido incluido, y queda la cuadrícula
/// de canales; tocar uno lo abre.
class TarjetaTv extends StatefulWidget {
  const TarjetaTv({super.key});

  @override
  State<TarjetaTv> createState() => _TarjetaTvState();
}

class _TarjetaTvState extends State<TarjetaTv> {
  var _encendida = false;
  var _sinInternet = false;
  var _minimizada = false;
  var _canal = canalesTv.first;

  void _encender() => setState(() {
    _sinInternet = !marco.hayInternetTv();
    _encendida = !_sinInternet;
  });

  void _abrir(CanalTv canal) {
    _canal = canal;
    _minimizada = false;
    _encender();
  }

  /// Un icono por canal, de a tres por fila.
  Widget _cuadricula() => Padding(
    padding: const EdgeInsets.fromLTRB(8, 8, 8, 2),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 280),
      child: SingleChildScrollView(
        child: Column(
          children: [
            for (var i = 0; i < canalesTv.length; i += 3)
              Row(
                children: [
                  for (var j = i; j < i + 3; j++)
                    Expanded(
                      child: j < canalesTv.length
                          ? _icono(canalesTv[j])
                          : const SizedBox.shrink(),
                    ),
                ],
              ),
          ],
        ),
      ),
    ),
  );

  Widget _icono(CanalTv c) => Padding(
    padding: const EdgeInsets.all(1),
    child: Semantics(
      button: true,
      label: 'Ver ${c.nombre}',
      excludeSemantics: true,
      onTap: () => _abrir(c),
      child: Tooltip(
        message: c.nombre,
        child: Material(
          color: c.color,
          borderRadius: BorderRadius.circular(8),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _abrir(c),
            child: SizedBox(
              height: 32,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      c.corto,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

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
          if (_minimizada)
            _cuadricula()
          else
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
                    _minimizada
                        ? 'Elige un canal'
                        : _encendida
                        ? _canal.nombre
                        : 'Televisión · usa tus datos',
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
                      : 'Minimizar y ver los canales',
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _pantalla() => _encendida
      ? KeyedSubtree(key: ValueKey(_canal.id), child: marco.marcoTv(_canal.id))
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
