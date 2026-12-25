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
/// solo minimizar: el canal se apaga, sonido incluido, y queda el buscador
/// de canales (categorías, favoritos, cuadrícula o lista); tocar uno lo abre.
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

  var _busqueda = '';
  CategoriaTv? _categoria;
  var _soloFavoritos = false;
  var _vistaLista = false;
  final _favoritos = <String>{};

  @override
  void initState() {
    super.initState();
    _favoritos.addAll(marco.leerFavoritos());
  }

  void _encender() => setState(() {
    _sinInternet = !marco.hayInternetTv();
    _encendida = !_sinInternet;
  });

  void _abrir(CanalTv canal) {
    _canal = canal;
    _minimizada = false;
    _encender();
  }

  void _alternarFavorito(CanalTv c) => setState(() {
    if (!_favoritos.remove(c.id)) _favoritos.add(c.id);
    marco.guardarFavoritos(_favoritos.toList());
  });

  static String _norm(String s) => s
      .toLowerCase()
      .replaceAll(RegExp('[áàä]'), 'a')
      .replaceAll(RegExp('[éèë]'), 'e')
      .replaceAll(RegExp('[íìï]'), 'i')
      .replaceAll(RegExp('[óòö]'), 'o')
      .replaceAll(RegExp('[úùü]'), 'u');

  List<CanalTv> get _filtrados {
    final q = _norm(_busqueda.trim());
    return [
      for (final c in canalesTv)
        if ((!_soloFavoritos || _favoritos.contains(c.id)) &&
            (_categoria == null || categoriaDe(c.id) == _categoria) &&
            (q.isEmpty || _norm(c.nombre).contains(q)))
          c,
    ];
  }

  // ── Cabecera: título, contador y conmutador cuadrícula/lista ──────────────
  Widget _cabecera() => Padding(
    padding: const EdgeInsets.fromLTRB(12, 10, 8, 4),
    child: Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: ColoresMarca.marca,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(
            Icons.live_tv_rounded,
            size: 18,
            color: Colors.white,
          ),
        ),
        const SizedBox(width: 8),
        const Text(
          'Canales',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: ColoresMarca.tinta,
          ),
        ),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
          decoration: BoxDecoration(
            color: ColoresMarca.neutroFondo,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '${canalesTv.length}',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: ColoresMarca.textoSuave,
            ),
          ),
        ),
        const Spacer(),
        _conmutador(),
      ],
    ),
  );

  Widget _conmutador() => Container(
    padding: const EdgeInsets.all(2),
    decoration: BoxDecoration(
      color: ColoresMarca.neutroFondo,
      borderRadius: BorderRadius.circular(9),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _botonVista(
          Icons.grid_view_rounded,
          'Ver en cuadrícula',
          !_vistaLista,
          () => setState(() => _vistaLista = false),
        ),
        _botonVista(
          Icons.view_list_rounded,
          'Ver en lista',
          _vistaLista,
          () => setState(() => _vistaLista = true),
        ),
      ],
    ),
  );

  Widget _botonVista(
    IconData icono,
    String etiqueta,
    bool activo,
    VoidCallback al,
  ) => Semantics(
    button: true,
    selected: activo,
    label: etiqueta,
    excludeSemantics: true,
    child: Tooltip(
      message: etiqueta,
      child: Material(
        color: activo ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(7),
        child: InkWell(
          borderRadius: BorderRadius.circular(7),
          onTap: al,
          child: Padding(
            padding: const EdgeInsets.all(5),
            child: Icon(
              icono,
              size: 18,
              color: activo ? ColoresMarca.marca : ColoresMarca.pista,
            ),
          ),
        ),
      ),
    ),
  );

  // ── Buscador ──────────────────────────────────────────────────────────────
  Widget _buscador() => Padding(
    padding: const EdgeInsets.fromLTRB(12, 2, 12, 6),
    child: TextField(
      onChanged: (v) => setState(() => _busqueda = v),
      textInputAction: TextInputAction.search,
      style: const TextStyle(fontSize: 14),
      decoration: InputDecoration(
        isDense: true,
        hintText: 'Buscar canal',
        prefixIcon: const Icon(Icons.search_rounded, size: 20),
        prefixIconConstraints: const BoxConstraints(minWidth: 38),
        contentPadding: const EdgeInsets.symmetric(vertical: 10),
        filled: true,
        fillColor: ColoresMarca.neutroFondo,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: ColoresMarca.marca),
        ),
      ),
    ),
  );

  // ── Pestañas de categoría ───────────────────────────────────────────────
  Widget _categorias() => SizedBox(
    height: 34,
    child: ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      children: [
        _chip('Todos', _categoria == null && !_soloFavoritos, () {
          setState(() {
            _categoria = null;
            _soloFavoritos = false;
          });
        }),
        _chip('Favoritos', _soloFavoritos, () {
          setState(() {
            _soloFavoritos = true;
            _categoria = null;
          });
        }, icono: Icons.star_rounded),
        for (final cat in CategoriaTv.values)
          _chip(cat.etiqueta, _categoria == cat && !_soloFavoritos, () {
            setState(() {
              _categoria = cat;
              _soloFavoritos = false;
            });
          }),
      ],
    ),
  );

  Widget _chip(String texto, bool activo, VoidCallback al, {IconData? icono}) =>
      Padding(
        padding: const EdgeInsets.only(right: 6),
        child: Semantics(
          button: true,
          selected: activo,
          label: texto,
          excludeSemantics: true,
          child: Material(
            color: activo ? ColoresMarca.tinta : ColoresMarca.neutroFondo,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: al,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    if (icono != null) ...[
                      Icon(
                        icono,
                        size: 15,
                        color: activo ? Colors.white : ColoresMarca.pista,
                      ),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      texto,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: activo ? Colors.white : ColoresMarca.tintaSuave,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

  // ── Resultados: cuadrícula o lista ─────────────────────────────────────
  Widget _resultados() {
    final lista = _filtrados;
    if (lista.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 28),
        child: Text(
          'No hay canales aquí.',
          textAlign: TextAlign.center,
          style: TextStyle(color: ColoresMarca.textoSuave),
        ),
      );
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 248),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(8, 2, 8, 6),
        child: _vistaLista ? _lista(lista) : _cuadricula(lista),
      ),
    );
  }

  /// Un icono por canal, de a tres por fila.
  Widget _cuadricula(List<CanalTv> lista) => Column(
    children: [
      for (var i = 0; i < lista.length; i += 3)
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var j = i; j < i + 3; j++)
                Expanded(
                  child: j < lista.length
                      ? _celda(lista[j])
                      : const SizedBox.shrink(),
                ),
            ],
          ),
        ),
    ],
  );

  Widget _celda(CanalTv c) => Padding(
    padding: const EdgeInsets.all(4),
    child: Stack(
      children: [
        Semantics(
          button: true,
          label: 'Ver ${c.nombre}',
          excludeSemantics: true,
          onTap: () => _abrir(c),
          child: Tooltip(
            message: c.nombre,
            child: Material(
              color: Colors.white,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: ColoresMarca.borde),
              ),
              child: InkWell(
                onTap: () => _abrir(c),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 10, 8, 9),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        height: 34,
                        constraints: const BoxConstraints(minWidth: 52),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          color: ColoresMarca.sobreBlanco(c.color, 0.14),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: ColoresMarca.sobreBlanco(c.color, 0.34),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            c.corto,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: c.color,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        c.nombre,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          height: 1.15,
                          fontWeight: FontWeight.w600,
                          color: ColoresMarca.tinta,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (_favoritos.contains(c.id))
          Positioned(
            top: 7,
            right: 7,
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.star_rounded,
                size: 15,
                color: ColoresMarca.marca,
              ),
            ),
          ),
      ],
    ),
  );

  Widget _lista(List<CanalTv> lista) =>
      Column(children: [for (final c in lista) _fila(c)]);

  Widget _fila(CanalTv c) {
    final activo = _encendida && c.id == _canal.id;
    final favorito = _favoritos.contains(c.id);
    return Container(
      margin: const EdgeInsets.only(bottom: 2),
      decoration: BoxDecoration(
        color: activo ? ColoresMarca.tinteSuave : null,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: 'Ver ${c.nombre}',
              excludeSemantics: true,
              onTap: () => _abrir(c),
              child: Tooltip(
                message: c.nombre,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(9),
                    onTap: () => _abrir(c),
                    child: Padding(
                      padding: const EdgeInsets.all(5),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 30,
                            decoration: BoxDecoration(
                              color: ColoresMarca.sobreBlanco(c.color, 0.14),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: ColoresMarca.sobreBlanco(c.color, 0.34),
                              ),
                            ),
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                c.corto,
                                style: TextStyle(
                                  color: c.color,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              c.nombre,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: activo
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: ColoresMarca.tinta,
                              ),
                            ),
                          ),
                          if (activo)
                            const Padding(
                              padding: EdgeInsets.only(left: 4),
                              child: Icon(
                                Icons.graphic_eq_rounded,
                                size: 16,
                                color: ColoresMarca.marca,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          _estrella(c, favorito),
        ],
      ),
    );
  }

  Widget _estrella(CanalTv c, bool favorito) => Semantics(
    button: true,
    label: favorito
        ? 'Quitar ${c.nombre} de favoritos'
        : 'Añadir ${c.nombre} a favoritos',
    excludeSemantics: true,
    child: Tooltip(
      message: favorito ? 'Quitar de favoritos' : 'Añadir a favoritos',
      child: IconButton(
        visualDensity: VisualDensity.compact,
        iconSize: 20,
        icon: Icon(
          favorito ? Icons.star_rounded : Icons.star_border_rounded,
          color: favorito
              ? ColoresMarca.marca
              : ColoresMarca.textoDeshabilitado,
        ),
        onPressed: () => _alternarFavorito(c),
      ),
    ),
  );

  // ── Barra inferior: lo que suena y minimizar / abrir ───────────────────
  Widget _barraInferior() => SizedBox(
    height: 44,
    child: Row(
      children: [
        const SizedBox(width: 12),
        if (_encendida && !_minimizada) ...[
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              color: ColoresMarca.error,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 7),
        ] else ...[
          const Icon(
            Icons.live_tv_outlined,
            size: 20,
            color: ColoresMarca.marca,
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Text(
            _minimizada
                ? 'Elige un canal'
                : _encendida
                ? _canal.nombre
                : 'Televisión · usa tus datos',
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: _encendida && !_minimizada
                  ? FontWeight.w600
                  : FontWeight.w400,
              color: ColoresMarca.tinta,
            ),
          ),
        ),
        if (_encendida && !_minimizada)
          const Padding(
            padding: EdgeInsets.only(right: 4),
            child: Text(
              'En vivo',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: ColoresMarca.error,
              ),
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
          if (_minimizada) ...[
            _cabecera(),
            _buscador(),
            _categorias(),
            const SizedBox(height: 2),
            _resultados(),
            const Divider(height: 1, color: ColoresMarca.separador),
          ] else
            AspectRatio(aspectRatio: 16 / 9, child: _pantalla()),
          _barraInferior(),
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
