// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// Fase 5.0: con --dart-define=CONSULTORIO_ENABLED=true, la app usa el
// contenedor y las rutas del consultorio. La CI la corre con la bandera
// encendida (job «consultorio»); sin bandera se omite, porque lo que
// prueba es justamente la rama encendida.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:historiasclinicas_net/app/app.dart';
import 'package:historiasclinicas_net/app/router.dart';
import 'package:historiasclinicas_net/core/consultorio/config.dart';
import 'package:historiasclinicas_net/core/storage/preferencias.dart';
import 'package:historiasclinicas_net/features/consultorio/estado/consultorio_provider.dart';
import 'package:historiasclinicas_net/features/consultorio/estado/presentacion_provider.dart';
import 'package:historiasclinicas_net/features/consultorio/shell/contenedor_consultorio.dart';
import 'package:historiasclinicas_net/features/receta/estado/receta_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ejemplos.dart';
import 'ayudas_consultorio.dart';

const _soloEncendida = consultorioHabilitado
    ? null
    : 'Solo con --dart-define=CONSULTORIO_ENABLED=true (job «consultorio» de '
          'la CI)';

void main() {
  test(
    'crearRouter() usa el contenedor y las rutas del consultorio',
    () {
      final router = crearRouter();
      addTearDown(router.dispose);
      final shell = router.configuration.routes.single as ShellRoute;
      expect(shell.routes.cast<GoRoute>().map((r) => r.path).toList(), [
        '/',
        '/inicio',
        '/receta',
        '/medico',
        '/agenda',
        '/caja',
        '/descargas',
        '/inventario',
        '/pacientes',
        '/procedimientos',
        '/imagenes',
        '/ajustes',
      ]);
      // Abre en el Inicio, con el siguiente paciente (rediseño R2; antes,
      // la agenda de hoy, pregunta 51).
      expect(router.routeInformationProvider.value.uri.path, '/inicio');
      final pacientes = shell.routes.cast<GoRoute>().singleWhere(
        (r) => r.path == '/pacientes',
      );
      expect(pacientes.routes.cast<GoRoute>().single.path, ':id');
    },
    skip: _soloEncendida,
  );

  testWidgets(
    'la app muestra el riel y pide la frase en Ajustes',
    (t) async {
      t.view
        ..physicalSize = const Size(1920, 1200)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({Claves.pais: 'CO'});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          preferenciasProvider.overrideWithValue(prefs),
          rasterizadorProvider.overrideWithValue(rasterizadorDePrueba),
          servicioConsultorioProvider.overrideWithValue(
            BancoConsultorio().servicio,
          ),
        ],
      );
      addTearDown(container.dispose);
      await t.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const HistoriasClinicasApp(),
        ),
      );
      await t.pumpAndSettle();
      expect(find.byType(ContenedorConsultorio), findsOneWidget);
      expect(find.byType(MenuEscritorio), findsOneWidget);
      expect(find.text('Herramientas'), findsOneWidget);
      // El Inicio es el primero del riel y el que abre.
      expect(t.widget<MenuEscritorio>(find.byType(MenuEscritorio)).indice, 0);
      // Inicio (rediseño R2), Agenda, Pacientes, Historia, Procedimientos,
      // Caja, Inventario, Telemedicina, Academia, Calculadoras,
      // Anticristo AI, VideoScope,
      // VideoScope Studio, VideoScope Films, Toysco Aerospace, Descargas y
      // Ajustes (pregunta 51; Procedimientos, desde el 25/11/2026).
      expect(t.widget<MenuEscritorio>(find.byType(MenuEscritorio)).etiquetas, [
        'Inicio',
        'Agenda',
        'Pacientes',
        'Historia',
        'Imágenes',
        'Procedimientos',
        'Caja',
        'Inventario',
        'Telemedicina',
        'Academia',
        'Calculadoras',
        'Anticristo AI',
        'VideoScope',
        'VideoScope Studio',
        'VideoScope Films',
        'Toysco Aerospace',
        'Descargas',
        'Ajustes',
      ]);
      await t.tap(find.text('Ajustes'));
      await t.pumpAndSettle();
      expect(find.text('Crea tu frase de acceso'), findsOneWidget);
    },
    skip: _soloEncendida != null,
  );

  testWidgets(
    'pantallas de siempre: ningún «VERIFICAR» ni «Por verificar», con o sin '
    'el modo presentación (historia, receta y datos del médico)',
    (t) async {
      t.view
        ..physicalSize = const Size(1920, 2400)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({Claves.pais: 'CO'});
      final prefs = await SharedPreferences.getInstance();
      final banco = BancoConsultorio();
      await banco.servicio.crear(fraseDePrueba);
      final container = ProviderContainer(
        overrides: [
          preferenciasProvider.overrideWithValue(prefs),
          rasterizadorProvider.overrideWithValue(rasterizadorDePrueba),
          servicioConsultorioProvider.overrideWithValue(banco.servicio),
        ],
      );
      addTearDown(container.dispose);
      await t.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const HistoriasClinicasApp(),
        ),
      );
      await t.pumpAndSettle();
      final router = GoRouter.of(t.element(find.byType(Scaffold).first));
      final verificar = find.textContaining('VERIFICAR', findRichText: true);
      for (final ruta in ['/medico', '/receta', '/']) {
        router.go(ruta);
        await t.pumpAndSettle();
        container.read(modoPresentacionProvider.notifier).cambiar(false);
        await t.pumpAndSettle();
        expect(find.text('Por verificar'), findsNothing, reason: ruta);
        expect(verificar, findsNothing, reason: ruta);
        container.read(modoPresentacionProvider.notifier).cambiar(true);
        await t.pumpAndSettle();
        expect(verificar, findsNothing, reason: ruta);
        expect(find.text('Por verificar'), findsNothing, reason: ruta);
      }
      await t.pump(const Duration(seconds: 5));
    },
    skip: _soloEncendida != null,
  );
}
