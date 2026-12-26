// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:clock/clock.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/tema.dart';
import '../../../core/vierordt/abrir_vierordt.dart';
import '../../../core/vierordt/logo_vierordt.dart';
import '../../../core/widgets/logos_menu.dart';
import '../../../core/widgets/marca.dart';
import '../acceso/acceso_provider.dart';
import '../acceso/pantalla_acceso.dart';
import '../buscador/buscador.dart';
import '../../historia/widgets/avisos.dart';
import '../desbloqueo/pantalla_desbloqueo.dart';
import '../../medico/medico_provider.dart';
import '../equipos/aviso_equipos.dart';
import '../equipos/equipos_provider.dart';
import '../estado/consultorio_provider.dart';
import '../estado/pacientes_provider.dart' show abrirEnlaceProvider;
import '../estado/presentacion_provider.dart';
import '../pacientes/franja_ficha.dart';
import '../respaldo/flujos_respaldo.dart';
import '../respaldo/respaldo_automatico_provider.dart';
import '../widgets/comunes.dart';
import '../widgets/texto_normativo.dart';
import '../../historia/ia/motor_stub.dart'
    if (dart.library.js_interop) '../../historia/ia/motor_web.dart'
    as motor_ia;

const _urlVideoScope = 'https://videoscope.historiasclinicas.net/';
const _urlVideoScopeFilms = 'https://www.youtube.com/@VideoScopeFilms';
const _urlAerospace = 'https://aerospace.historiasclinicas.net/';
const _urlAcademia = 'https://academia.historiasclinicas.net/';
const _urlVideoScopeStudio = 'https://studio.historiasclinicas.net/';

/// A dónde lleva «Telemedicina»: la plataforma, si la compilación trae
/// `--dart-define=TELEMEDICINA_URL=https://…`; si no (vacía o sin https), la
/// página de presentación de este mismo sitio. Así el botón nunca abre una
/// página caída.
String urlTelemedicina([
  String configurada = const String.fromEnvironment('TELEMEDICINA_URL'),
]) {
  final u = Uri.tryParse(configurada.trim());
  return u != null && u.scheme == 'https' && u.host.isNotEmpty
      ? u.toString()
      : 'telemedicina.html';
}

/// Un destino de la navegación del consultorio.
class DestinoConsultorio {
  const DestinoConsultorio({
    required this.ruta,
    required this.etiqueta,
    required this.icono,
    required this.iconoActivo,
    this.requiereDesbloqueo = true,
    this.etiquetaRiel,
    this.externo = false,
    this.publico = false,
  });

  final String ruta;
  final String etiqueta;
  final IconData icono;
  final IconData iconoActivo;

  /// La historia y la receta funcionan con el consultorio bloqueado.
  final bool requiereDesbloqueo;

  /// En el riel, si [etiqueta] no cabe (partida con guion).
  final String? etiquetaRiel;

  /// No es una pantalla del consultorio: elegirlo abre otra app en una
  /// pestaña nueva (Vierordt) y nunca queda seleccionado.
  final bool externo;

  /// Se abre también sin token: nunca sale difuminado ni con candado.
  final bool publico;
}

/// Destinos del consultorio (pregunta 51); Imágenes (ecografías) y
/// Procedimientos van debajo de la historia y encima de la caja. El Inicio
/// (rediseño R2) va primero.
const destinosConsultorio = [
  DestinoConsultorio(
    ruta: '/inicio',
    etiqueta: 'Inicio',
    icono: Icons.home_outlined,
    iconoActivo: Icons.home,
  ),
  DestinoConsultorio(
    ruta: '/agenda',
    etiqueta: 'Agenda',
    icono: Icons.calendar_month_outlined,
    iconoActivo: Icons.calendar_month,
  ),
  DestinoConsultorio(
    ruta: '/pacientes',
    etiqueta: 'Pacientes',
    icono: Icons.people_outline,
    iconoActivo: Icons.people,
  ),
  DestinoConsultorio(
    ruta: '/',
    etiqueta: 'Historia',
    icono: Icons.description_outlined,
    iconoActivo: Icons.description,
    requiereDesbloqueo: false,
  ),
  DestinoConsultorio(
    ruta: '/imagenes',
    etiqueta: 'Imágenes',
    icono: Icons.image_outlined,
    iconoActivo: Icons.image,
  ),
  DestinoConsultorio(
    ruta: '/procedimientos',
    etiqueta: 'Procedimientos',
    etiquetaRiel: 'Procedi-\nmientos',
    icono: Icons.spa_outlined,
    iconoActivo: Icons.spa,
  ),
  DestinoConsultorio(
    ruta: '/caja',
    etiqueta: 'Caja',
    icono: Icons.point_of_sale_outlined,
    iconoActivo: Icons.point_of_sale,
  ),
  DestinoConsultorio(
    ruta: '/inventario',
    etiqueta: 'Inventario',
    icono: Icons.inventory_2_outlined,
    iconoActivo: Icons.inventory_2,
  ),
  // Herramientas: los enlaces externos se abren en una pestaña nueva.
  // Ruta sin «/» inicial: nunca coincide con la ubicación, así que nunca
  // queda marcado como la pantalla actual.
  DestinoConsultorio(
    ruta: 'telemedicina/',
    etiqueta: 'Telemedicina',
    icono: Icons.video_call_outlined, // se dibuja _PintorTelemedicina
    iconoActivo: Icons.video_call,
    requiereDesbloqueo: false,
    externo: true,
    publico: true,
  ),
  DestinoConsultorio(
    ruta: 'academia/',
    etiqueta: 'Academia',
    icono: Icons.school_outlined,
    iconoActivo: Icons.school,
    requiereDesbloqueo: false,
    externo: true,
    publico: true,
  ),
  DestinoConsultorio(
    ruta: 'calculadoras/',
    etiqueta: 'Calculadoras',
    icono: Icons.calculate_outlined,
    iconoActivo: Icons.calculate,
    requiereDesbloqueo: false,
    externo: true,
    publico: true,
  ),
  DestinoConsultorio(
    ruta: 'vierordt/',
    etiqueta: 'Anticristo AI',
    icono: Icons.auto_awesome_outlined,
    iconoActivo: Icons.auto_awesome,
    requiereDesbloqueo: false,
    externo: true,
  ),
  DestinoConsultorio(
    ruta: 'videoscope/',
    etiqueta: 'VideoScope',
    icono: Icons.analytics_outlined,
    iconoActivo: Icons.analytics,
    requiereDesbloqueo: false,
    externo: true,
  ),
  DestinoConsultorio(
    ruta: 'videoscopestudio/',
    etiqueta: 'VideoScope Studio',
    icono: Icons.ondemand_video_outlined,
    iconoActivo: Icons.ondemand_video,
    requiereDesbloqueo: false,
    externo: true,
  ),
  DestinoConsultorio(
    ruta: 'videoscopefilms/',
    etiqueta: 'VideoScope Films',
    icono: Icons.ondemand_video_outlined,
    iconoActivo: Icons.ondemand_video,
    requiereDesbloqueo: false,
    externo: true,
  ),
  DestinoConsultorio(
    ruta: 'aerospace/',
    etiqueta: 'Toysco Aerospace',
    icono: Icons.flight_outlined,
    iconoActivo: Icons.flight,
    requiereDesbloqueo: false,
    externo: true,
  ),
  DestinoConsultorio(
    ruta: '/descargas',
    etiqueta: 'Descargas',
    icono: Icons.download_outlined,
    iconoActivo: Icons.download,
    requiereDesbloqueo: false,
  ),
  DestinoConsultorio(
    ruta: '/ajustes',
    etiqueta: 'Ajustes',
    icono: Icons.settings_outlined,
    iconoActivo: Icons.settings,
  ),
];

/// Rótulos de grupo del menú lateral, antes del destino de ese índice.
final _grupos = <int, String>{
  for (final (i, d) in destinosConsultorio.indexed)
    if (d.ruta == '/agenda')
      i: 'Consulta'
    else if (d.ruta == '/caja')
      i: 'Consultorio'
    else if (d.ruta == 'telemedicina/')
      i: 'Herramientas',
};

/// Sin token salen difuminados y con candado: las herramientas que no son
/// públicas y, debajo, Descargas y Ajustes.
bool _bloqueadoSinToken(DestinoConsultorio d) =>
    !d.publico && (d.externo || d.ruta == '/descargas' || d.ruta == '/ajustes');

/// Rutas que se muestran tal cual aunque el consultorio esté bloqueado.
// Descargas no tiene datos del consultorio: se ve también bloqueado.
const _rutasLibres = {'/', '/receta', '/medico', '/descargas'};

/// Ancho desde el que la navegación es un riel lateral.
const anchoRielConsultorio = 1100.0;

/// Ancho del menú lateral de escritorio (design/erp/DISENO.md §4).
const _anchoRiel = 248.0;

/// Contenedor de todas las pantallas con la bandera encendida: navegación
/// del consultorio (riel en escritorio, menú lateral en pantallas
/// angostas), aviso de respaldo, bloqueo por inactividad y, en las
/// pantallas del consultorio, el desbloqueo mientras esté cerrado.
class ContenedorConsultorio extends ConsumerStatefulWidget {
  const ContenedorConsultorio({
    super.key,
    required this.ubicacion,
    required this.child,
  });

  final String ubicacion;
  final Widget child;

  @override
  ConsumerState<ContenedorConsultorio> createState() =>
      _ContenedorConsultorioState();
}

class _ContenedorConsultorioState extends ConsumerState<ContenedorConsultorio> {
  /// El cuerpo (aviso, franja y pantalla) se conserva al cruzar el corte
  /// del riel: con una llave global Flutter lo mueve en lugar de recrearlo.
  /// Así la pantalla no pierde su estado al girar o cambiar el tamaño de la
  /// ventana, y el árbol de accesibilidad no se rompe (sin la llave, el
  /// motor web lanzaba «Null check operator…» al quitar un área
  /// desplazable con la semántica activa).
  final _cuerpo = GlobalKey(debugLabel: 'cuerpo del consultorio');

  String get ubicacion => widget.ubicacion;
  Widget get child => widget.child;

  int get _indice {
    for (var i = destinosConsultorio.length - 1; i >= 0; i--) {
      final r = destinosConsultorio[i].ruta;
      if (r != '/' && ubicacion.startsWith(r)) return i;
    }
    // La historia (y la receta y los datos del médico, que salen de ella).
    return destinosConsultorio.indexWhere((d) => d.ruta == '/');
  }

  var _buscadorAbierto = false;

  /// Pantallas de lista: no tienen nada a medio escribir que se pueda
  /// guardar encima de lo que llega de otro equipo.
  static const _seguras = {
    '/inicio',
    '/agenda',
    '/pacientes',
    '/imagenes',
    '/procedimientos',
    '/caja',
    '/inventario',
    '/descargas',
    '/ajustes',
  };

  bool _momentoSeguro() =>
      mounted &&
      _seguras.contains(ubicacion) &&
      // Ningún diálogo ni panel abierto, ni nadie escribiendo.
      !GoRouter.of(context).canPop() &&
      FocusManager.instance.primaryFocus?.context?.widget is! EditableText;

  @override
  void initState() {
    super.initState();
    ref.read(sincronizacionProvider.notifier).esMomentoSeguro = _momentoSeguro;
  }

  @override
  void didUpdateWidget(ContenedorConsultorio anterior) {
    super.didUpdateWidget(anterior);
    if (anterior.ubicacion != ubicacion) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(sincronizacionProvider.notifier).alNavegar();
      });
    }
  }

  Future<void> _buscar() async {
    if (_buscadorAbierto) return;
    if (ref.read(faseAccesoProvider) != FaseAcceso.conAcceso) {
      return _pedirIngreso();
    }
    _buscadorAbierto = true;
    try {
      await abrirBuscador(context, ref);
    } finally {
      _buscadorAbierto = false;
    }
  }

  void _pedirIngreso() =>
      mostrarMensaje(context, 'Ingresa con tu token para usar el consultorio.');

  @override
  Widget build(BuildContext context) {
    final e = ref.watch(consultorioProvider);
    final acceso = ref.watch(faseAccesoProvider);
    final sinToken = acceso != FaseAcceso.conAcceso;
    final libre = _rutasLibres.contains(ubicacion);
    final cerrado = !e.desbloqueado || e.codigoPendiente != null;
    final contenido = switch (acceso) {
      FaseAcceso.verificando => const Center(
        child: CircularProgressIndicator(),
      ),
      FaseAcceso.sinAcceso => const PantallaAcceso(),
      FaseAcceso.conAcceso when !libre && cerrado => const PantallaDesbloqueo(),
      FaseAcceso.conAcceso => child,
    };
    // Cada pantalla vive en un Navigator anidado cuya barrera modal usa
    // BlockSemantics, que oculta a los lectores de pantalla todo lo pintado
    // antes (el riel, la barra y el aviso de respaldo) hasta el primer
    // contenedor semántico. Por eso la pantalla va en un contenedor propio.
    final cuerpo = Column(
      key: _cuerpo,
      children: [
        const _FranjaPresentacion(),
        const _AvisoRespaldo(),
        const AvisoEquipos(),
        if (ubicacion == '/' && !sinToken) const FranjaFicha(),
        Expanded(
          child: Semantics(
            container: true,
            explicitChildNodes: true,
            child: contenido,
          ),
        ),
      ],
    );
    final ancho = MediaQuery.sizeOf(context).width;

    void ir(int i) {
      final d = destinosConsultorio[i];
      if (sinToken && !d.publico) {
        if (i != 0) _pedirIngreso();
      } else if (d.externo) {
        final abrir = ref.read(abrirEnlaceProvider);
        if (d.ruta == 'telemedicina/') {
          abrir(urlTelemedicina());
        } else if (d.ruta == 'videoscope/') {
          abrir(_urlVideoScope);
        } else if (d.ruta == 'videoscopestudio/') {
          abrir(_urlVideoScopeStudio);
        } else if (d.ruta == 'videoscopefilms/') {
          abrir(_urlVideoScopeFilms);
        } else if (d.ruta == 'aerospace/') {
          abrir(_urlAerospace);
        } else if (d.ruta == 'academia/') {
          abrir(_urlAcademia);
        } else if (d.ruta == 'calculadoras/') {
          abrir(d.ruta);
        } else {
          abrirVierordt();
        }
      } else {
        context.go(d.ruta);
      }
    }

    final Widget pantalla;
    if (ancho >= anchoRielConsultorio) {
      // Las pantallas calculan sus cortes con el ancho de la ventana: se les
      // da el ancho que les queda a la derecha del riel.
      final mq = MediaQuery.of(context);
      // Material: da a los textos de fuera de las pantallas (el aviso de
      // respaldo) el estilo y la fuente del tema.
      pantalla = Material(
        color: ColoresMarca.fondo,
        child: Row(
          children: [
            MenuEscritorio(
              indice: sinToken ? 0 : _indice,
              alElegir: ir,
              alBuscar: _buscar,
              sinToken: sinToken,
            ),
            const VerticalDivider(width: 1, thickness: 1),
            Expanded(
              child: MediaQuery(
                data: mq.copyWith(
                  size: Size(ancho - _anchoRiel - 1, mq.size.height),
                ),
                child: cuerpo,
              ),
            ),
          ],
        ),
      );
    } else {
      pantalla = Scaffold(
        drawer: _MenuLateral(
          indice: sinToken ? 0 : _indice,
          alElegir: ir,
          alBuscar: _buscar,
          sinToken: sinToken,
        ),
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _BarraCompacta(alBuscar: _buscar),
              Expanded(
                child: MediaQuery.removePadding(
                  context: context,
                  removeTop: true,
                  child: cuerpo,
                ),
              ),
            ],
          ),
        ),
      );
    }
    // Ctrl + K (⌘ + K en Mac) abre el buscador desde cualquier pantalla.
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyK, control: true): _buscar,
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true): _buscar,
      },
      child: Focus(
        autofocus: true,
        child: _VigilanteInactividad(
          // Mientras entra lo de otro equipo no se abre nada que lo pise.
          child: AbsorbPointer(
            absorbing: ref.watch(
              sincronizacionProvider.select((e) => e.uniendo),
            ),
            child: pantalla,
          ),
        ),
      ),
    );
  }
}

class _BotonCandado extends ConsumerWidget {
  const _BotonCandado();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final e = ref.watch(consultorioProvider);
    if (!e.desbloqueado) {
      return Tooltip(
        message: 'Consultorio bloqueado',
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Icon(
            Icons.lock_outline,
            color: ColoresMarca.textoSuave,
            semanticLabel: 'Consultorio bloqueado',
          ),
        ),
      );
    }
    return IconButton(
      onPressed: () => ref.read(consultorioProvider.notifier).bloquear(),
      icon: const Icon(Icons.lock_open_outlined),
      tooltip: 'Bloquear el consultorio',
    );
  }
}

/// Enciende y apaga el modo presentación (pregunta 50). Solo con el
/// consultorio abierto: al bloquear se apaga.
class _BotonPresentacion extends ConsumerWidget {
  const _BotonPresentacion();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(consultorioProvider).desbloqueado) {
      return const SizedBox.shrink();
    }
    final on = ref.watch(modoPresentacionProvider);
    return IconButton(
      isSelected: on,
      onPressed: () => ref.read(modoPresentacionProvider.notifier).cambiar(!on),
      icon: const Icon(Icons.co_present_outlined),
      selectedIcon: const Icon(Icons.co_present, color: ColoresMarca.primario),
      tooltip: on ? 'Salir del modo presentación' : 'Modo presentación',
    );
  }
}

/// Mientras el modo presentación está encendido, lo dice arriba (con
/// «Salir»), para que no quede encendido sin querer.
class _FranjaPresentacion extends ConsumerWidget {
  const _FranjaPresentacion();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(modoPresentacionProvider)) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      color: ColoresMarca.tinte,
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          const Icon(Icons.co_present, size: 18, color: ColoresMarca.primario),
          const Text(
            'Modo presentación: sin notas internas ni montos de la caja.',
            style: TextStyle(
              color: ColoresMarca.primario,
              fontWeight: FontWeight.w600,
            ),
          ),
          TextButton(
            onPressed: () =>
                ref.read(modoPresentacionProvider.notifier).apagar(),
            child: const Text('Salir'),
          ),
        ],
      ),
    );
  }
}

/// En la barra del móvil: el logotipo y el nombre del consultorio.
class _NombreConsultorio extends ConsumerWidget {
  const _NombreConsultorio();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = ref.watch(medicoProvider);
    final nombre = m.consultorio.trim().isEmpty
        ? 'Consultorio'
        : m.consultorio.trim();
    return Row(
      children: [
        if (m.logo != null) ...[
          Image.memory(
            m.logo!,
            width: 28,
            height: 28,
            fit: BoxFit.contain,
            excludeFromSemantics: true,
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Text(
            nombre,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

/// Menú lateral de escritorio (rediseño ERP): logo y nombre del consultorio,
/// buscador (Ctrl + K), destinos agrupados (Consulta, Consultorio,
/// Herramientas, Ajustes) y, abajo, el estado, el modo presentación y el
/// candado. Mismos destinos y acciones que el riel anterior.
class MenuEscritorio extends StatelessWidget {
  const MenuEscritorio({
    super.key,
    required this.indice,
    required this.alElegir,
    required this.alBuscar,
    this.sinToken = false,
  });

  /// Falta el token: solo se abren las públicas;
  /// las demás herramientas, Descargas y Ajustes salen difuminados y con
  /// candado.
  final bool sinToken;

  final int indice;
  final ValueChanged<int> alElegir;
  final VoidCallback alBuscar;

  /// Etiquetas de los destinos, en orden (para los lectores y las pruebas).
  List<String> get etiquetas => [
    for (final d in destinosConsultorio) d.etiqueta,
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _anchoRiel,
      color: ColoresMarca.lateral,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 12, 12),
            child: _CabeceraMenu(),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: Tooltip(
              excludeFromSemantics: false,
              message: 'Buscar (Ctrl + K)',
              child: Material(
                color: Colors.white,
                shape: const RoundedRectangleBorder(
                  borderRadius: RadiosMarca.control,
                  side: BorderSide(color: ColoresMarca.bordeCampo),
                ),
                child: InkWell(
                  borderRadius: RadiosMarca.control,
                  onTap: alBuscar,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    child: Row(
                      children: [
                        Icon(
                          Icons.search_rounded,
                          size: 18,
                          color: ColoresMarca.textoSuave,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Buscar',
                            style: TextStyle(
                              fontSize: 14,
                              color: ColoresMarca.pista,
                            ),
                          ),
                        ),
                        _Tecla('Ctrl K'),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            // SingleChildScrollView y no ListView: el menú no debe ser el
            // primer ListView del árbol (lo buscan las pantallas y sus pruebas).
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, d) in destinosConsultorio.indexed) ...[
                    if (_grupos[i] != null && i > 1)
                      const Padding(
                        padding: EdgeInsets.fromLTRB(10, 10, 10, 0),
                        child: Divider(height: 1),
                      ),
                    if (_grupos[i] case final g?)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(10, 12, 10, 4),
                        child: Text(
                          g,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: ColoresMarca.tintaSuave,
                          ),
                        ),
                      ),
                    _ItemMenu(
                      bloqueado: sinToken && _bloqueadoSinToken(d),
                      destino: d,
                      activo: i == indice && !d.externo,
                      alPulsar: () => alElegir(i),
                    ),
                  ],
                  const _MarcaAutor(),
                ],
              ),
            ),
          ),
          if (!sinToken) const Divider(height: 1),
          // Contenedores propios: la barrera modal de cada pantalla los
          // ocultaría a los lectores de pantalla.
          if (!sinToken)
            const Padding(
              padding: EdgeInsets.fromLTRB(12, 8, 8, 10),
              child: _PieMenu(),
            ),
        ],
      ),
    );
  }
}

class _CabeceraMenu extends ConsumerWidget {
  const _CabeceraMenu();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = ref.watch(medicoProvider);
    final consultorio = m.consultorio.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const NombreMarca(tamano: 16),
        if (m.logo != null || consultorio.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: RadiosMarca.control,
              border: Border.all(color: ColoresMarca.borde),
            ),
            child: Row(
              children: [
                if (m.logo != null) ...[
                  Image.memory(
                    m.logo!,
                    width: 24,
                    height: 24,
                    fit: BoxFit.contain,
                    semanticLabel: consultorio.isEmpty
                        ? 'Logotipo'
                        : 'Logotipo de $consultorio',
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    consultorio.isEmpty ? m.nombre : consultorio,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _Tecla extends StatelessWidget {
  const _Tecla(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
    decoration: BoxDecoration(
      borderRadius: const BorderRadius.all(Radius.circular(5)),
      border: Border.all(color: ColoresMarca.borde),
    ),
    child: Text(
      texto,
      style: const TextStyle(fontSize: 11, color: ColoresMarca.textoSuave),
    ),
  );
}

class _ItemMenu extends StatelessWidget {
  const _ItemMenu({
    required this.destino,
    required this.activo,
    required this.alPulsar,
    this.bloqueado = false,
  });

  final bool bloqueado;

  final DestinoConsultorio destino;
  final bool activo;
  final VoidCallback alPulsar;

  @override
  Widget build(BuildContext context) {
    final color = activo ? ColoresMarca.tinteTexto : ColoresMarca.tintaSuave;
    // Contenedor propio: la barrera modal de cada pantalla (BlockSemantics)
    // ocultaría el menú a los lectores de pantalla.
    return Semantics(
      container: true,
      selected: activo,
      button: true,
      label: bloqueado
          ? '${destino.etiqueta}, disponible con tu token'
          : destino.etiqueta,
      // Sin esto, excludeSemantics quita también la acción del InkWell: el
      // lector de pantalla anunciaría un botón que no se puede pulsar.
      onTap: alPulsar,
      excludeSemantics: true,
      child: Material(
        color: activo ? const Color(0xFFFFE0CF) : Colors.transparent,
        borderRadius: RadiosMarca.control,
        child: InkWell(
          borderRadius: RadiosMarca.control,
          onTap: alPulsar,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: _difuminar(
                    bloqueado,
                    Row(
                      children: [
                        _iconoDestino(destino, activo: activo),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            destino.etiqueta,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: activo
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              color: color,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (destino.externo || bloqueado)
                  Icon(
                    bloqueado ? Icons.lock_outline : Icons.open_in_new,
                    size: bloqueado ? 18 : 14,
                    color: bloqueado
                        ? ColoresMarca.tintaSuave
                        : ColoresMarca.pista,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Abajo del menú: estado del consultorio, modo presentación y candado.
class _PieMenu extends ConsumerWidget {
  const _PieMenu();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final abierto = ref.watch(consultorioProvider).desbloqueado;
    return Row(
      children: [
        Icon(
          Icons.circle,
          size: 8,
          color: abierto ? ColoresMarca.estadoOk : ColoresMarca.pista,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            abierto
                ? 'Cifrado y guardado en este equipo'
                : 'Consultorio bloqueado',
            style: TextStyle(
              fontSize: 12.5,
              color: abierto ? ColoresMarca.estadoOk : ColoresMarca.textoSuave,
            ),
          ),
        ),
        // Cada uno en su contenedor: la barrera modal de las pantallas los
        // ocultaría, y en uno solo se leerían fundidos con el estado.
        Semantics(container: true, child: const _BotonPresentacion()),
        Semantics(container: true, child: const _BotonCandado()),
      ],
    );
  }
}

class _BarraCompacta extends StatelessWidget {
  const _BarraCompacta({required this.alBuscar});

  final VoidCallback alBuscar;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: ColoresMarca.borde)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Scaffold.of(context).openDrawer(),
            icon: const Icon(Icons.menu),
            tooltip: 'Menú del consultorio',
          ),
          const Expanded(child: _NombreConsultorio()),
          IconButton(
            onPressed: alBuscar,
            icon: const Icon(Icons.search_rounded),
            tooltip: 'Buscar',
          ),
          const _BotonPresentacion(),
          const _BotonCandado(),
        ],
      ),
    );
  }
}

class _MenuLateral extends StatelessWidget {
  const _MenuLateral({
    required this.indice,
    required this.alElegir,
    required this.alBuscar,
    this.sinToken = false,
  });

  /// Falta el token: solo se abren las públicas;
  /// las demás herramientas, Descargas y Ajustes salen difuminados y con
  /// candado.
  final bool sinToken;

  final int indice;
  final ValueChanged<int> alElegir;
  final VoidCallback alBuscar;

  @override
  Widget build(BuildContext context) {
    return NavigationDrawer(
      selectedIndex: indice,
      backgroundColor: Colors.white,
      indicatorColor: ColoresMarca.tinte,
      onDestinationSelected: (i) {
        Navigator.pop(context);
        alElegir(i);
      },
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(24, 22, 16, 14),
          child: NombreMarca(tamano: 16),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: OutlinedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              alBuscar();
            },
            icon: const Icon(Icons.search_rounded),
            label: const Text('Buscar'),
          ),
        ),
        for (final (i, d) in destinosConsultorio.indexed) ...[
          if (_grupos[i] case final g?)
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 14, 16, 6),
              child: Text(g, style: EstilosMarca.rotulo),
            ),
          NavigationDrawerDestination(
            icon: _difuminar(
              sinToken && _bloqueadoSinToken(d),
              _iconoDestino(d, size: 24),
            ),
            selectedIcon: _iconoDestino(d, activo: true, size: 24),
            label: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 180),
              child: sinToken && _bloqueadoSinToken(d)
                  ? Row(
                      children: [
                        Expanded(
                          child: _difuminar(
                            true,
                            Text(d.etiqueta, maxLines: 2),
                          ),
                        ),
                        const Icon(
                          Icons.lock_outline,
                          size: 18,
                          semanticLabel: 'disponible con tu token',
                        ),
                      ],
                    )
                  : Text(d.etiqueta, maxLines: 2),
            ),
          ),
        ],
        const _MarcaAutor(),
      ],
    );
  }
}

Widget _difuminar(bool si, Widget hijo) => si
    ? ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
        child: hijo,
      )
    : hijo;

Widget _iconoDestino(
  DestinoConsultorio d, {
  bool activo = false,
  double size = 20,
}) {
  if (d.externo) return _logoExterno(d.ruta, size: size);
  final color = activo ? ColoresMarca.marca : ColoresMarca.textoSuave;
  if (d.ruta == '/procedimientos') {
    return CustomPaint(
      size: Size.square(size),
      painter: _PintorEstetoscopio(color),
    );
  }
  return Icon(activo ? d.iconoActivo : d.icono, size: size, color: color);
}

/// Estetoscopio de línea: Material no trae uno.
class _PintorEstetoscopio extends CustomPainter {
  const _PintorEstetoscopio(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final trazo = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawPath(
        Path()
          ..moveTo(5.5, 3)
          ..lineTo(3.5, 3)
          ..lineTo(3.5, 8)
          ..arcToPoint(
            const Offset(13.5, 8),
            radius: const Radius.circular(5),
            clockwise: false,
          )
          ..lineTo(13.5, 3)
          ..lineTo(11.5, 3)
          ..moveTo(8.5, 13)
          ..lineTo(8.5, 16)
          ..arcToPoint(
            const Offset(19.5, 16),
            radius: const Radius.circular(5.5),
            clockwise: false,
          )
          ..lineTo(19.5, 13.5),
        trazo,
      )
      ..drawCircle(const Offset(19.5, 11), 2.3, trazo);
  }

  @override
  bool shouldRepaint(_PintorEstetoscopio old) => old.color != color;
}

/// Cámara de video con una cruz médica, de línea: el ícono de Telemedicina.
class _PintorTelemedicina extends CustomPainter {
  const _PintorTelemedicina(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final trazo = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..drawRRect(
        RRect.fromLTRBR(1.5, 5, 16, 19, const Radius.circular(3)),
        trazo,
      )
      ..drawPath(
        Path()
          // Lente
          ..moveTo(16, 10.5)
          ..lineTo(22.5, 7)
          ..lineTo(22.5, 17)
          ..lineTo(16, 13.5)
          // Cruz
          ..moveTo(8.75, 9)
          ..lineTo(8.75, 15)
          ..moveTo(5.75, 12)
          ..lineTo(11.75, 12),
        trazo,
      );
  }

  @override
  bool shouldRepaint(_PintorTelemedicina old) => old.color != color;
}

Widget _logoExterno(String ruta, {double size = 24}) => switch (ruta) {
  'telemedicina/' => CustomPaint(
    key: const ValueKey('icono-telemedicina'),
    size: Size.square(size),
    painter: const _PintorTelemedicina(ColoresMarca.marca),
  ),
  'aerospace/' => ClipOval(child: LogoMenu.aerospace.icono(size)),
  'videoscope/' => LogoMenu.videoScope.icono(size),
  'videoscopestudio/' => LogoMenu.studio.icono(size),
  'calculadoras/' => Icon(
    Icons.calculate_outlined,
    size: size,
    color: ColoresMarca.marca,
  ),
  'academia/' => Icon(
    Icons.school_outlined,
    size: size,
    color: ColoresMarca.marca,
  ),
  'videoscopefilms/' => ClipOval(child: LogoMenu.films.icono(size)),
  _ => LogoVierordt(size: size),
};

/// «Último respaldo hace N días» cuando se pasa del plazo configurado.
class _AvisoRespaldo extends ConsumerWidget {
  const _AvisoRespaldo();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Se observa antes de todo: así el respaldo automático existe desde el
    // arranque y se entera de cuándo se abre o se bloquea el consultorio.
    final auto = ref.watch(respaldoAutomaticoProvider);
    final e = ref.watch(consultorioProvider);
    if (!e.desbloqueado || e.codigoPendiente != null) {
      return const SizedBox.shrink();
    }
    final movil = MediaQuery.sizeOf(context).width < 700;
    final margen = EdgeInsets.fromLTRB(movil ? 12 : 24, 12, movil ? 12 : 24, 0);
    // Carpeta elegida pero el navegador pide autorizarla otra vez (pasa al
    // reiniciarlo): un toque y sigue respaldando solo.
    if (auto.enPausa) {
      return Padding(
        padding: margen,
        child: Aviso(
          icono: Icons.backup_outlined,
          color: ColoresMarca.aviso,
          titulo: 'Respaldo automático en pausa',
          texto: movil
              ? null
              : Text(
                  'El navegador pide permiso otra vez para guardar en la '
                  'carpeta «${auto.carpeta}».',
                ),
          acciones: [
            OutlinedButton.icon(
              onPressed: ref.read(respaldoAutomaticoProvider.notifier).reanudar,
              icon: const Icon(Icons.play_arrow_outlined),
              label: const Text('Reanudar'),
            ),
          ],
        ),
      );
    }
    // Guardando solo y sin errores: nada que avisar.
    if (auto.activo && auto.error == null) return const SizedBox.shrink();
    final ahora = ref.read(servicioConsultorioProvider).reloj.ahora();
    final r = e.respaldo;
    if (r != null && !r.vencido(ahora, e.configuracion.diasRespaldo)) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: margen,
      child: Aviso(
        icono: Icons.backup_outlined,
        color: ColoresMarca.aviso,
        titulo: r == null
            ? 'Todavía no has respaldado el consultorio'
            : 'Último respaldo ${haceDias(r.fecha, ahora)}',
        // En el teléfono, corto: el aviso entero se comía media pantalla y
        // dejaba sin lugar a pantallas como la del documento.
        texto: movil
            ? null
            : const TextoNormativo(
                'La custodia de las historias es tuya (Resolución 1995 de '
                '1999, VERIFICAR): si este equipo se daña o se pierde, o se '
                'borran los datos del navegador, solo el respaldo recupera '
                'el consultorio.',
              ),
        // Secundario: el naranja queda para la acción principal de cada
        // pantalla (design/erp/DISENO.md §1).
        acciones: [
          OutlinedButton.icon(
            onPressed: () => respaldarYDescargar(context, ref),
            icon: const Icon(Icons.download_outlined),
            label: const Text('Respaldar ahora'),
          ),
        ],
      ),
    );
  }
}

/// Bloquea el consultorio tras los minutos configurados sin tocar la
/// pantalla ni el teclado.
class _VigilanteInactividad extends ConsumerStatefulWidget {
  const _VigilanteInactividad({required this.child});

  final Widget child;

  @override
  ConsumerState<_VigilanteInactividad> createState() =>
      _VigilanteInactividadState();
}

class _VigilanteInactividadState extends ConsumerState<_VigilanteInactividad>
    with WidgetsBindingObserver {
  Timer? _temporizador;

  /// Reloj de pared de la última actividad. Un [Timer] no avanza mientras el
  /// equipo está suspendido: al volver se compara con la hora real.
  DateTime _ultimaActividad = clock.now();

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_alTeclado);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_alTeclado);
    WidgetsBinding.instance.removeObserver(this);
    _temporizador?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    if (estado == AppLifecycleState.resumed) _vencido();
  }

  bool _alTeclado(KeyEvent _) {
    _actividad();
    return false;
  }

  /// Bloquea si ya pasó el plazo según el reloj de pared.
  bool _vencido() {
    final e = ref.read(consultorioProvider);
    if (!e.desbloqueado) return false;
    final limite = Duration(minutes: e.configuracion.minutosBloqueo);
    if (clock.now().difference(_ultimaActividad) < limite) return false;
    _bloquear();
    return true;
  }

  void _actividad() {
    if (_vencido()) return;
    _ultimaActividad = clock.now();
    _reiniciar();
  }

  void _reiniciar() {
    _temporizador?.cancel();
    final e = ref.read(consultorioProvider);
    if (!e.desbloqueado) return;
    final limite = Duration(minutes: e.configuracion.minutosBloqueo);
    final restante = limite - clock.now().difference(_ultimaActividad);
    _temporizador = Timer(restante.isNegative ? Duration.zero : restante, () {
      if (!_vencido()) _reiniciar();
    });
  }

  Future<void> _bloquear() async {
    if (!mounted || !ref.read(consultorioProvider).desbloqueado) return;
    await ref.read(consultorioProvider.notifier).bloquear(automatico: true);
    if (mounted) {
      mostrarMensaje(context, 'El consultorio se bloqueó por inactividad.');
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(consultorioProvider, (antes, ahora) {
      if (antes?.desbloqueado == true && !ahora.desbloqueado) {
        // Los diálogos del navegador raíz sobreviven al cambio de pantalla.
        // Al bloquear, descartar los formularios sin salir de la ruta actual.
        final raiz = Navigator.of(context, rootNavigator: true);
        raiz.popUntil((ruta) => ruta is! PopupRoute);
        // La IA local: cancelar la inferencia y sacar el modelo y las notas
        // de memoria.
        motor_ia.olvidar();
      }
      if (antes?.desbloqueado == false && ahora.desbloqueado) {
        _ultimaActividad = clock.now();
      }
      if (antes?.desbloqueado != ahora.desbloqueado ||
          antes?.configuracion.minutosBloqueo !=
              ahora.configuracion.minutosBloqueo) {
        _reiniciar();
      }
    });
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _actividad(),
      onPointerSignal: (PointerSignalEvent _) => _actividad(),
      child: widget.child,
    );
  }
}

/// Marca de agua del autor, bajo «Ajustes» en los dos menús, con una taza de
/// café humeante.
class _MarcaAutor extends StatelessWidget {
  const _MarcaAutor();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(16, 14, 16, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: Text(
              'Desarrollado por Dr. Santiago Polo',
              style: TextStyle(
                fontSize: 13,
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.w500,
                color: ColoresMarca.textoSuave,
              ),
            ),
          ),
          SizedBox(width: 6),
          TazaCafe(),
        ],
      ),
    );
  }
}

/// Taza de café con tres hilos de vapor que suben y se desvanecen.
///
/// En las pruebas (binding de test) y con «reducir animaciones» queda quieta:
/// una animación infinita haría que `pumpAndSettle` no terminara nunca.
class TazaCafe extends StatefulWidget {
  const TazaCafe({super.key});

  @override
  State<TazaCafe> createState() => _TazaCafeState();
}

class _TazaCafeState extends State<TazaCafe>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final animar =
        WidgetsBinding.instance is WidgetsFlutterBinding &&
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (animar && !_c.isAnimating) {
      _c.repeat();
    } else if (!animar) {
      _c.value = 0.35;
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 22,
      height: 26,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => CustomPaint(painter: _PintorTaza(_c.value)),
      ),
    );
  }
}

class _PintorTaza extends CustomPainter {
  _PintorTaza(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    const color = ColoresMarca.textoSuave;
    final trazo = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    // Taza: cuerpo, asa y plato.
    final w = size.width, h = size.height;
    final cuerpo = Path()
      ..moveTo(w * 0.10, h * 0.55)
      ..lineTo(w * 0.72, h * 0.55)
      ..lineTo(w * 0.66, h * 0.88)
      ..quadraticBezierTo(w * 0.64, h * 0.93, w * 0.58, h * 0.93)
      ..lineTo(w * 0.24, h * 0.93)
      ..quadraticBezierTo(w * 0.18, h * 0.93, w * 0.16, h * 0.88)
      ..close();
    canvas.drawPath(cuerpo, trazo);
    canvas.drawArc(
      Rect.fromLTWH(w * 0.62, h * 0.60, w * 0.28, h * 0.18),
      -1.4,
      2.8,
      false,
      trazo,
    );
    canvas.drawLine(
      Offset(w * 0.04, h * 0.98),
      Offset(w * 0.80, h * 0.98),
      trazo,
    );

    // Vapor: tres hilos ondulados, desfasados, que suben y se apagan.
    for (var k = 0; k < 3; k++) {
      final f = (t + k / 3) % 1.0;
      final opacidad = (f < 0.2 ? f / 0.2 : (1 - f) / 0.8).clamp(0.0, 1.0);
      final vapor = Paint()
        ..color = color.withValues(alpha: 0.85 * opacidad)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round;
      final x = w * (0.24 + 0.17 * k);
      final base = h * 0.48 - f * h * 0.14;
      final alto = h * 0.30;
      final camino = Path()..moveTo(x, base);
      const pasos = 24;
      for (var j = 1; j <= pasos; j++) {
        final y = base - alto * j / pasos;
        // Media onda suave que se desplaza: el hilo «serpentea» al subir.
        final dx = 1.6 * math.sin(j / pasos * math.pi * 1.5 + f * 2 * math.pi);
        camino.lineTo(x + dx, y);
      }
      canvas.drawPath(camino, vapor);
    }
  }

  @override
  bool shouldRepaint(_PintorTaza old) => old.t != t;
}
