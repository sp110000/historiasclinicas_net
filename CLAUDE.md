# CLAUDE.md: historiasclinicas.net

Consultorio en el navegador: Flutter Web 3.38.10, Riverpod y go_router. Estático, sin servidor ni cuentas, funciona sin conexión.

## Reglas
- Código, textos, commits y documentos en español.
- **Cada push a `main` publica el sitio** (`pages.yml`). Trabaja en una rama y con pull request; no hagas push ni merge a `main`.
- Repositorio público: ningún secreto ni dato personal o de pacientes. Las pruebas usan datos ficticios.
- La CSP y las cabeceras no se aflojan más: lo que necesite otra red o permiso vive en otro origen. Únicas excepciones, autorizadas por Santiago el 25/12/2026 para «Mis equipos» (`docs/SINCRONIZACION.md`): `camera=(self)` para leer el QR, y `connect-src` a `https://www.googleapis.com` y `https://academia.historiasclinicas.net` para el Google Drive del médico. `microphone=()` sigue cerrado.
- Sin CDN ni otras peticiones a terceros. No quites ni debilites pruebas.

## Comandos
- `flutter pub get` · `dart format lib test tool` · `flutter analyze` · `flutter test`
- `flutter test --dart-define=CONSULTORIO_ENABLED=true test/consultorio/bandera_encendida_test.dart test/consultorio/interfaz_test.dart`
- Lo publicado: `./tool/construir_web.sh --csp-en-html --dart-define=CONSULTORIO_ENABLED=true --salida build/web-consultorio`
- E2E en `tool/e2e/` (ver README y `ci.yml`). `acceso.mjs` y `equipos.mjs` no corren en la CI: ejecuta la primera si tocas el menú o el token, y la segunda si tocas la sincronización.

## Dónde está cada cosa
- Menú: `lib/features/consultorio/shell/contenedor_consultorio.dart`. Dos versiones: `MenuEscritorio` (desde 1100 px) y `_MenuLateral`.
- Un destino externo nuevo necesita su caso en `ir()` y en `_logoExterno`: el caso por defecto de ambos es Lili (`vierordt/`). `publico: true` lo abre sin token. El orden lo fija `test/consultorio/bandera_encendida_test.dart`.
- Colores y letra: `lib/app/tema.dart` manda (`docs/REDISENO.md` tiene valores viejos).
- Páginas sueltas: `web/conoce.html`, `web/telemedicina.html`, `web/emitir.html`. El service worker las guarda solas.
- Televisión de la entrada: `web/tv/` (el canal, en `canal.js`) y `docs/TELEVISION.md`. Se prueba con `tool/e2e/television.mjs`.
- Token de acceso y variables del repositorio (`TELEMEDICINA_URL`, `ACCESO_*`): `docs/ACCESO.md`.

## Telemedicina
La plataforma es otro repositorio (`sp110000/telemedicina`) y otro origen, `telemedicina.historiasclinicas.net`: así no puede tocar el almacenamiento cifrado del consultorio. Aquí solo están el botón y la página de presentación.

## Plantillas
Los formatos de `lib/core/consultorio/notas/modelos_neonatales.dart` son el modelo de todos los demás. Antes de modificar el módulo, lee [el plan de continuidad](docs/PLANTILLAS.md) y [el inventario clínico](docs/REVISION_PLANTILLAS.md).
