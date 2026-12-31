import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:historiasclinicas_net/core/archivos/archivo.dart';
import 'package:historiasclinicas_net/core/consultorio/notas/catalogo.dart';
import 'package:historiasclinicas_net/features/consultorio/rutas_consultorio.dart';
import 'package:historiasclinicas_net/features/consultorio/plantillas/editor_nota.dart';
import 'package:historiasclinicas_net/features/consultorio/plantillas/plantillas_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Solo persiste el esquema y descartar limpia las respuestas', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await t.pumpWidget(const MaterialApp(home: PlantillasPage()));
    await t.pumpAndSettle();
    Future<void> tocar(String texto) async {
      await t.tap(find.text(texto));
      await t.pumpAndSettle();
    }

    await tocar('Crear plantilla personal');
    await t.enterText(find.byType(TextFormField).first, 'Ensayo local');
    await t.enterText(
      find.byType(TextFormField).last,
      'Primer campo\nSegundo campo',
    );
    await tocar('Guardar');
    await tocar('Ensayo local');
    await t.enterText(find.byType(TextFormField).first, 'Respuesta ficticia');
    await t.pumpAndSettle();
    final p = await SharedPreferences.getInstance();
    expect(p.getStringList(clavePropias), [
      '["Ensayo local","Primer campo","Segundo campo"]',
    ]);
    expect(p.getKeys(), {clavePropias});
    await t.tap(find.byTooltip('Cerrar y descartar'));
    await t.pumpAndSettle();
    await tocar('Descartar');
    await tocar('Ensayo local');
    expect(find.textContaining('Respuesta ficticia'), findsNothing);
    expect(find.text('Primer campo'), findsOneWidget);
  });

  Future<void> tocar(WidgetTester t, Finder f) async {
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pumpAndSettle();
  }

  Future<void> abrir(WidgetTester t, String busqueda, String tema) async {
    await t.pumpWidget(const MaterialApp(home: PlantillasPage()));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).first, busqueda);
    await t.pumpAndSettle();
    await tocar(t, find.widgetWithText(ListTile, tema));
  }

  testWidgets('Atrás pregunta antes de perder la nota y vacía cierra sola', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await abrir(t, '/sutura', 'Sutura');
    expect(find.byType(ChoiceChip), findsNothing);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.byTooltip('Cerrar y descartar'), findsNothing);

    await tocar(t, find.widgetWithText(ListTile, 'Sutura'));
    await t.enterText(find.byType(TextFormField).first, 'Dato ficticio');
    await t.pumpAndSettle();
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('¿Descartar la nota?'), findsOneWidget);
    await t.tap(find.text('Seguir'));
    await t.pumpAndSettle();
    expect(find.text('Dato ficticio'), findsOneWidget);
  });

  testWidgets('El estado se escribe en un campo vacío y no pisa lo escrito', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await abrir(t, '/sutura', 'Sutura');
    final estado = find.byTooltip('Respuestas de un toque').first;
    await tocar(t, estado);
    await t.tap(find.text('No evaluado'));
    await t.pumpAndSettle();
    expect(find.text('No evaluado'), findsOneWidget);
    await t.enterText(find.byType(TextFormField).first, 'Dato ficticio');
    await t.pumpAndSettle();
    expect(
      t
          .widget<PopupMenuButton<String>>(
            find
                .descendant(
                  of: find.byType(EditorNota),
                  matching: find.byType(PopupMenuButton<String>),
                )
                .first,
          )
          .enabled,
      isFalse,
    );
  });

  testWidgets('El favorito sigue a la plantilla renombrada y muere con ella', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({
      clavePropias: ['["Ensayo","Campo"]'],
      'hc.plantillas.favoritas.v1': ['Ensayo', 'Sutura'],
    });
    await t.pumpWidget(const MaterialApp(home: PlantillasPage()));
    await t.pumpAndSettle();
    final p = await SharedPreferences.getInstance();
    List<String>? favoritos() => p.getStringList('hc.plantillas.favoritas.v1');

    await tocar(t, find.byTooltip('Personalizar').first);
    await t.tap(find.text('Editar campos'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField).first, 'Ensayo dos');
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    expect(favoritos(), unorderedEquals(['Ensayo dos', 'Sutura']));

    await tocar(t, find.byTooltip('Personalizar').first);
    await t.tap(find.text('Eliminar'));
    await t.pumpAndSettle();
    await t.tap(find.text('Eliminar'));
    await t.pumpAndSettle();
    expect(favoritos(), ['Sutura']);
  });

  testWidgets('Control prenatal redactado: copia la nota y frena el error', (
    t,
  ) async {
    // También en el ancho más angosto que se admite.
    t.view
      ..physicalSize = const Size(320, 6000)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    String? copiado;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (m) async {
        if (m.method == 'Clipboard.setData') {
          copiado = (m.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    await abrir(t, '/cpn', 'Control prenatal');
    await tocar(t, find.text('Redactada (prototipo)'));
    Finder campo(String e) => find.widgetWithText(TextFormField, e);
    await tocar(t, find.byKey(const ValueKey('cefalea/Niega')));
    await t.enterText(campo('TA sistólica (mmHg)'), '70');
    await t.enterText(campo('TA diastólica (mmHg)'), '110');
    await t.pumpAndSettle();
    final boton = find.ancestor(
      of: find.text('Copiar borrador'),
      matching: find.bySubtype<FilledButton>(),
    );
    expect(t.widget<FilledButton>(boton).onPressed, isNull);
    await t.enterText(campo('TA sistólica (mmHg)'), '110');
    await t.enterText(campo('TA diastólica (mmHg)'), '70');
    await t.pumpAndSettle();
    await tocar(t, boton);
    expect(copiado, contains('Niega: cefalea.'));
    expect(copiado, contains('TA: 110/70 mmHg.'));
    expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
    expect(t.takeException(), isNull);
  });

  testWidgets('Cambiar de dirección cierra la ventana y no sale', (t) async {
    SharedPreferences.setMockInitialValues({});
    final rutas = crearRouterConsultorio();
    addTearDown(rutas.dispose);
    final onExit = (rutas.configuration.routes.single as ShellRoute).routes
        .cast<GoRoute>()
        .singleWhere((r) => r.path == '/plantillas')
        .onExit;
    final router = GoRouter(
      initialLocation: '/plantillas',
      routes: [
        GoRoute(path: '/otra', builder: (_, _) => const Text('Otra')),
        GoRoute(
          path: '/plantillas',
          builder: (_, _) => const PlantillasPage(),
          onExit: onExit,
        ),
      ],
    );
    addTearDown(router.dispose);
    await t.pumpWidget(MaterialApp.router(routerConfig: router));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).first, '/sutura');
    await t.pumpAndSettle();
    await tocar(t, find.widgetWithText(ListTile, 'Sutura'));
    await t.enterText(find.byType(TextFormField).first, 'Dato ficticio');
    await t.pumpAndSettle();
    router.go('/otra');
    await t.pumpAndSettle();
    expect(find.text('¿Descartar la nota?'), findsOneWidget);
    await t.tap(find.text('Descartar'));
    await t.pumpAndSettle();
    expect(find.byType(PlantillasPage), findsOneWidget);
    router.go('/otra');
    await t.pumpAndSettle();
    expect(find.text('Otra'), findsOneWidget);
  });

  testWidgets('Los cálculos se ofrecen, no se escriben solos', (t) async {
    t.view
      ..physicalSize = const Size(800, 9000)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    await abrir(t, '/rningreso', 'Historia clínica de ingreso neonatal');
    Finder campo(String e) => find.widgetWithText(TextFormField, e).first;
    String texto(String e) =>
        t.widget<TextFormField>(campo(e)).controller!.text;
    await t.enterText(campo('Fecha de nacimiento'), '01122026');
    await t.enterText(campo('Fecha de ingreso'), '04122026');
    await t.pumpAndSettle();
    expect(texto('Fecha de nacimiento'), '01/12/2026');
    expect(texto('Edad al ingreso'), '');
    await tocar(t, find.text('Usar 3, por las fechas'));
    expect(texto('Edad al ingreso'), '3');
    await t.enterText(campo('Edad al ingreso'), '5');
    await t.pumpAndSettle();
    expect(texto('Edad al ingreso'), '5');
    expect(find.text('Por las fechas da 3. Verifica.'), findsOneWidget);
  });

  testWidgets('«Lo vacío, no evaluado» respeta lo escrito', (t) async {
    t.view
      ..physicalSize = const Size(800, 9000)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    await abrir(t, '/rnegreso', 'Egreso del recién nacido');
    await t.enterText(
      find.widgetWithText(TextFormField, 'Tono').first,
      'Dato ficticio',
    );
    await t.pumpAndSettle();
    await tocar(t, find.text('Lo vacío, no evaluado').first);
    String texto(String e) => t
        .widget<TextFormField>(find.widgetWithText(TextFormField, e).first)
        .controller!
        .text;
    expect(texto('Tono'), 'Dato ficticio');
    expect(texto('Succión'), 'No evaluado');
    // Las demás secciones no cambian.
    expect(texto('Puntuación total'), '');
  });

  testWidgets('Seguir con otro formato pasa la identificación y nada más', (
    t,
  ) async {
    t.view
      ..physicalSize = const Size(800, 9000)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    await abrir(t, '/rningreso', 'Historia clínica de ingreso neonatal');
    Finder campo(String e) => find.widgetWithText(TextFormField, e).first;
    String texto(String e) =>
        t.widget<TextFormField>(campo(e)).controller!.text;
    await t.enterText(campo('Certificado nacido vivo'), 'FICTICIO-1');
    await t.enterText(campo('Fecha de nacimiento'), '01122026');
    await t.enterText(campo('Tono'), 'Dato ficticio');
    await t.enterText(campo('Temperatura'), '37');
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Seguir con otro formato del mismo paciente'));
    await t.pumpAndSettle();
    await t.tap(find.text('Evolución diaria neonatal').last);
    await t.pumpAndSettle();
    await t.tap(find.text('Seguir con el paciente'));
    await t.pumpAndSettle();
    expect(texto('Certificado nacido vivo'), 'FICTICIO-1');
    expect(texto('Fecha de nacimiento'), '01/12/2026');
    expect(texto('Temperatura'), '');
    expect(find.textContaining('Dato ficticio'), findsNothing);
    expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
  });

  testWidgets('Exportar y volver a importar; cancelar no cambia nada', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({
      clavePropias: ['["Ensayo","Campo uno","Campo dos"]'],
    });
    Uint8List? archivo;
    await t.pumpWidget(
      MaterialApp(
        home: PlantillasPage(
          descargar: (nombre, bytes, {required tipo}) {
            expect(nombre, 'plantilla.json');
            archivo = bytes;
          },
          elegir: () async => archivo == null
              ? null
              : ArchivoAbierto(nombre: 'plantilla.json', bytes: archivo!),
        ),
      ),
    );
    await t.pumpAndSettle();
    final p = await SharedPreferences.getInstance();
    Future<void> boton(String x) => tocar(t, find.text(x));
    await boton('Exportar mis plantillas');
    await boton('Cancelar');
    expect(archivo, isNull);
    await boton('Exportar mis plantillas');
    await boton('Descargar');
    expect(utf8.decode(archivo!), contains('Campo dos'));

    // Lo que ya está no se duplica.
    await boton('Importar');
    expect(find.textContaining('No hay plantillas nuevas'), findsOneWidget);
    expect(p.getStringList(clavePropias), hasLength(1));

    // Con otro contenido entra al lado, sin tocar la que había.
    archivo = utf8.encode(utf8.decode(archivo!).replaceAll('dos', 'tres'));
    await boton('Importar');
    expect(find.text('• Ensayo (2)'), findsOneWidget);
    await boton('Cancelar');
    expect(p.getStringList(clavePropias), hasLength(1));
    await boton('Importar');
    await t.tap(find.widgetWithText(FilledButton, 'Importar'));
    await t.pumpAndSettle();
    expect(p.getStringList(clavePropias), [
      '["Ensayo (2)","Campo uno","Campo tres"]',
      '["Ensayo","Campo uno","Campo dos"]',
    ]);

    archivo = utf8.encode('{"otra": "cosa"}');
    await boton('Importar');
    await t.pumpAndSettle(const Duration(seconds: 5));
    expect(p.getStringList(clavePropias), hasLength(2));
  });
}
