// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:go_router/go_router.dart';

import '../historia/historia_page.dart';
import '../medico/medico_page.dart';
import '../receta/receta_page.dart';
import '../../core/consultorio/documentos/plantillas.dart';
import 'agenda/agenda_page.dart';
import 'ajustes/ajustes_page.dart';
import 'caja/caja_page.dart';
import 'descargas/descargas_page.dart';
import 'descargas/tienda_page.dart';
import 'documentos/documento_clinico_page.dart';
import 'estetica/editor_procedimiento_page.dart';
import 'estetica/procedimientos_page.dart';
import 'estetica/sesion_page.dart';
import 'estetica/valoracion_page.dart';
import 'imagenes/estudio_page.dart';
import 'imagenes/imagenes_page.dart';
import 'inicio/inicio_page.dart';
import 'inventario/inventario_page.dart';
import 'pacientes/ficha_page.dart';
import 'pacientes/pacientes_page.dart';
import 'plantillas/editor_nota.dart';
import 'plantillas/plantillas_page.dart';
import 'shell/contenedor_consultorio.dart';

/// Router con la bandera encendida: las rutas de siempre más las del
/// consultorio, todas dentro del [ContenedorConsultorio]. Solo se llama
/// desde `crearRouter()` bajo `if (consultorioHabilitado)`, así que con la
/// bandera apagada no se compila en el sitio. Abre en el Inicio, con el
/// siguiente paciente (rediseño R2; antes, la agenda de hoy).
GoRouter crearRouterConsultorio({
  String ubicacionInicial = '/inicio',
}) => GoRouter(
  initialLocation: ubicacionInicial,
  routes: [
    ShellRoute(
      builder: (context, state, child) =>
          ContenedorConsultorio(ubicacion: state.uri.path, child: child),
      routes: [
        GoRoute(path: '/', builder: (context, state) => const HistoriaPage()),
        GoRoute(
          path: '/inicio',
          builder: (context, state) => const InicioPage(),
        ),
        GoRoute(
          path: '/receta',
          builder: (context, state) => const RecetaPage(),
        ),
        GoRoute(
          path: '/medico',
          builder: (context, state) => const MedicoPage(),
        ),
        GoRoute(
          path: '/agenda',
          builder: (context, state) => const AgendaPage(),
        ),
        GoRoute(path: '/caja', builder: (context, state) => const CajaPage()),
        GoRoute(
          path: '/tienda',
          builder: (context, state) => const TiendaPage(),
        ),
        GoRoute(
          path: '/descargas',
          builder: (context, state) => const DescargasPage(),
        ),
        GoRoute(
          path: '/inventario',
          builder: (context, state) => const InventarioPage(),
        ),
        GoRoute(
          path: '/pacientes',
          builder: (context, state) => PacientesPage(
            soloVencidos: state.uri.queryParameters['vencidos'] == '1',
          ),
          routes: [
            GoRoute(
              path: ':id',
              builder: (context, state) =>
                  FichaPage(id: state.pathParameters['id']!),
              routes: [
                GoRoute(
                  path: 'sesion/:plantilla',
                  builder: (context, state) => SesionPage(
                    pacienteId: state.pathParameters['id']!,
                    plantillaId: state.pathParameters['plantilla']!,
                  ),
                ),
                GoRoute(
                  path: 'documento/:tipo',
                  builder: (context, state) {
                    final id = state.pathParameters['id']!;
                    final tipo = TipoPlantilla.values
                        .asNameMap()[state.pathParameters['tipo']];
                    return tipo == null || !tipo.clinico
                        ? FichaPage(id: id)
                        : DocumentoClinicoPage(pacienteId: id, tipo: tipo);
                  },
                ),
                GoRoute(
                  path: 'valoracion/:plantilla',
                  builder: (context, state) => ValoracionPage(
                    pacienteId: state.pathParameters['id']!,
                    plantillaId: state.pathParameters['plantilla']!,
                  ),
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: '/procedimientos',
          builder: (context, state) => const ProcedimientosPage(),
          routes: [
            GoRoute(
              path: ':id',
              builder: (context, state) => EditorProcedimientoPage(
                plantillaId: state.pathParameters['id']!,
              ),
            ),
          ],
        ),
        GoRoute(
          path: '/imagenes',
          builder: (context, state) => const ImagenesPage(),
          routes: [
            GoRoute(
              path: ':id',
              builder: (context, state) =>
                  EstudioPage(id: state.pathParameters['id']!),
            ),
          ],
        ),
        GoRoute(
          path: '/plantillas',
          builder: (context, state) => const PlantillasPage(),
          onExit: (context, state) => alSalirDePlantillas(context),
        ),
        GoRoute(
          path: '/ajustes',
          builder: (context, state) => const AjustesConsultorioPage(),
        ),
      ],
    ),
  ],
);
