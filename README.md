# historiasclinicas.net

Historia clínica y receta en el navegador. Sin servidor, sin base de datos y sin conexión tras la primera carga. El único registro es el PDF que descarga el médico: lleva los datos incrustados (`historia.json`) y una cadena de huellas SHA-256, para reabrirlo otro día y añadir evoluciones al final.

**Estado:** las cuatro fases están completadas: historia clínica, datos del médico con firma y sello, receta A5, CIE-10 de SISPRO incluido, PDF final, app instalable sin conexión y guía de despliegue. Diseño visual 2b «Clínico sobrio» en [docs/DISENO.md](docs/DISENO.md). Ver [docs/FASE4.md](docs/FASE4.md), [docs/FASE3.md](docs/FASE3.md), [docs/FASE2.md](docs/FASE2.md), [docs/FASE1.md](docs/FASE1.md), [docs/FASE0.md](docs/FASE0.md) y el plan en [docs/PLAN.md](docs/PLAN.md). **Para publicar: [docs/DESPLIEGUE.md](docs/DESPLIEGUE.md).**

**Fase 5, el consultorio (terminada y aprobada el 25/11/2026; publicada en `historiasclinicas.net`):** el sistema del consultorio en el navegador, sin servidor y sin conexión, detrás de la bandera `CONSULTORIO_ENABLED` (apagada por defecto; con ella apagada, el sitio se comporta como antes; `pages.yml` la enciende). Almacén local cifrado con frase y código de recuperación, y respaldo cifrado (5.0); pacientes con ficha longitudinal e importación de PDF (5.1); seguimiento y fotos cifradas (5.2); programa de peso con GLP-1, valoración, consentimiento y sesión de hidrolipoclasia (5.3); certificados, incapacidad, órdenes y remisión (5.4); agenda (5.5); caja, recibos y paquetes (5.6); inventario con lotes (5.7); y notas «VERIFICAR» con su registro y modo presentación (5.8); desde el 01/12/2026, respaldo automático a una carpeta en Chrome y Edge, y «Compartir» en el celular. Plan, avance y cierre en [docs/FASE5.md](docs/FASE5.md); para usarlo (la frase, el respaldo y los equipos): [docs/fase5/PUBLICAR_CONSULTORIO.md](docs/fase5/PUBLICAR_CONSULTORIO.md).

**Token de acceso:** se compra en la academia con Wompi y se verifica en el equipo, sin conexión. Se pide a todos: [docs/ACCESO.md](docs/ACCESO.md).

**Visión:** varios equipos de una clínica al día por el wifi local, sin internet (sin construir): [docs/VISION_RED_LOCAL.md](docs/VISION_RED_LOCAL.md).

## Requisitos
- Flutter **3.38.10** (stable), Dart 3.10.9.

## Desarrollo
```bash
flutter clean && flutter pub get   # tras cambiar dependencias o hacer git pull
flutter run -d chrome
flutter analyze
flutter test
```

## Compilar el sitio (sin CDN, sin conexión)
```bash
./tool/construir_web.sh
```
Con `--salida DIR` compila en otra carpeta. Lo que publica `pages.yml` (con el consultorio y la CSP dentro de `index.html`) se compila con `./tool/construir_web.sh --csp-en-html --dart-define=CONSULTORIO_ENABLED=true --salida build/web-consultorio`; sin `--dart-define` queda el sitio sin el consultorio, en `build/web/` (ver [docs/DESPLIEGUE.md](docs/DESPLIEGUE.md)). El script compila con `--no-web-resources-cdn` y genera `sw.js`, el service worker que guarda la app en el navegador para usarla sin conexión. CanvasKit, las fuentes, el CIE-10 y pdf.js (vista previa de la receta, en `web/pdfjs/`) se sirven desde el propio sitio, sin peticiones a terceros.

## Pruebas de extremo a extremo (Chromium, sin conexión)
```bash
cd tool/e2e && npm install && npx playwright install chromium && cd ../..
node tool/e2e/servidor.mjs &       # build/web con las cabeceras de producción (CSP)
node tool/e2e/historia_offline.mjs # historia, receta y PDF; pide pikepdf (pip) y poppler-utils (pdfinfo, pdftotext)
node tool/e2e/pwa_offline.mjs      # app instalada: recargar sin conexión, actualizar, integridad
# Lo publicado (consultorio encendido); las dos de arriba también corren ahí
# con BASE_URL=http://localhost:8766/ y SITIO=build/web-consultorio:
node tool/e2e/servidor.mjs 8766 build/web-consultorio &
node tool/e2e/consultorio_offline.mjs  # frase, bloqueo, respaldo y restauración; pacientes, ficha, autorización y receta; mediciones, fotos e informe; programa de peso, valoración, consentimiento y sesión; certificado, incapacidad, orden y remisión, y su reimportación; agenda, WhatsApp interceptado y «Atender»; caja con abono, paquete, recibos y cierre; inventario con lotes; notas verificadas y modo presentación (sin conexión)
node tool/e2e/respaldo_carpeta.mjs     # respaldo automático a una carpeta (Chromium y OPFS); usa el servidor de 8766
```
GitHub Actions: `.github/workflows/ci.yml` ejecuta formato, análisis, tests, las dos compilaciones (sin y con el consultorio) y las pruebas en Chromium en cada push, y `.github/workflows/pages.yml` publica el sitio con el consultorio en GitHub Pages (`historiasclinicas.net`) en cada push a `main`. Pasos en [docs/DESPLIEGUE.md](docs/DESPLIEGUE.md).

## Estructura
```
lib/
  app/              tema, rutas (go_router: /, /receta y /medico; con la bandera, las del consultorio), MaterialApp
  core/
    archivos/       abrir PDF, imágenes, JSON y catálogos; guardar, descargar y soltar (web)
    cie10/          catálogo CIE-10: el incluido (SISPRO) y el importado (Excel, CSV, JSON; IndexedDB)
    clinica/        edad, IMC, gestación, rangos de signos vitales
    consultorio/    Fase 5 (bandera CONSULTORIO_ENABLED): almacén cifrado en IndexedDB, llavero y
                    AES-256-GCM, repositorio, migraciones, respaldo .hcrespaldo y automático a una
                    carpeta, hoja de recuperación;
                    índice de pacientes (fichas, historias, recetas), plantillas y documentos firmados;
                    mediciones, fotos (sin EXIF), informe de seguimiento y paquete .hcpaquete;
                    programa de peso y GLP-1, plantillas de procedimiento, valoración,
                    consentimiento informado, sesión y certificaciones; agenda y festivos;
                    caja (catálogo, cobros, recibos, paquetes, créditos, cierre); inventario
                    (insumos, lotes, movimientos); registro de verificaciones; reglas puras (reglas/)
    imagenes/       firma, sello y logo: quitar fondo, recortar, reducir
    integridad/     JSON canónico y cadena SHA-256
    models/         historia, paciente, antecedentes, revisión por sistemas, signos, diagnósticos, evoluciones, médico
    pais/           perfiles Colombia y España
    pdf/            historia.json incrustado (escritura y lectura), PDF de la historia y de la receta, fuentes, vista previa con pdf.js
    presentacion/   textos de cada sección (pantalla y PDF)
    pwa/            avisos del service worker (sin conexión, versión nueva)
    receta/         ítems, número en letras, cantidad sugerida, alertas, "Mis medicamentos"
    storage/        preferencias, borrador, médico, receta y "Mis medicamentos" (localStorage)
    widgets/        campos de formulario (con sugerencias), tarjeta de sección, lienzo de firma;
                    texto_verificar: las notas «VERIFICAR» de siempre (con la bandera, con chip)
  features/
    consultorio/    Fase 5: contenedor (riel y menú), desbloqueo, Ajustes, respaldo, pacientes y ficha,
                    documentos (plantillas, autorización, consentimiento de imagen), seguimiento,
                    fotos, equipo secundario, peso, estética (valoración, consentimiento, sesión),
                    agenda, caja, inventario, notas «VERIFICAR» y modo presentación,
                    enganches con la historia y la receta
    historia/       pantalla, estado (Riverpod), formularios, evoluciones
    cie10/          estado del catálogo e importación
    medico/         datos del médico, firma (dibujada o subida), sello y logo
    receta/         receta A5: editor, vista previa real, alertas, numeración
    pwa/            mostrar los avisos y recargar sin perder lo pendiente
assets/cie10/       tabla de referencia CIE-10 de SISPRO (12.634 códigos)
test/               unitarios, PDF, widgets, service worker y configuraciones de despliegue
web/                index.html, manifest, iconos, cabeceras (_headers, .htaccess) y pdfjs/
web/red.html, red/  prueba de red local entre dos equipos (docs/VISION_RED_LOCAL.md)
web/pdfjs/          pdf.js 3.2.146 (Mozilla, Apache 2.0) para la vista previa, sin CDN ni eval
tool/construir_web.sh  compila el sitio y genera el service worker (--salida para otra carpeta)
tool/consultorio/   comprueba si el módulo del consultorio quedó en main.dart.js
tool/pwa/           plantilla y generador del service worker; CSP dentro del HTML (GitHub Pages)
tool/cie10/         genera el catálogo incluido desde el Excel de SISPRO
tool/e2e/           servidor con cabeceras, pruebas en Chromium (también la del consultorio), inspección y alteración de PDF
tool/e2e/fixtures/  PDF y fotos sintéticos para la e2e del consultorio (ver su LEEME.md)
firebase.json, vercel.json, .vercelignore   configuración de esos proveedores
.github/workflows/  CI (análisis, tests, compilación, pruebas en Chromium) y publicación en GitHub Pages
```

## Licencias de terceros
- **Inter** (fuentes de la interfaz y de los PDF): SIL Open Font License 1.1.
- **hls.js** 1.7.5 (`web/tv/hls.js`), para la televisión: Apache License 2.0 (ver `web/tv/LICENSE-hls`).
- **pdf.js** 3.2.146 de Mozilla (`web/pdfjs/`): Apache License 2.0 (ver `web/pdfjs/LICENSE`).
- **jsQR** 1.4.0 (Apache License 2.0) y **qrcode-generator** 2.0.4 (MIT), en `web/red/`, para la prueba de red local.
- **CIE-10** (`assets/cie10/`): tabla de referencia de SISPRO, del Ministerio de Salud y Protección Social de Colombia, actualizada el 15/09/2026. La CIE-10 es una clasificación de la OMS: **VERIFICAR** las condiciones de redistribución si el sitio se vuelve comercial.

## Licencia

Software propietario. © 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
Ver [LICENSE](LICENSE). Que este repositorio sea visible no concede ningún permiso de uso.
