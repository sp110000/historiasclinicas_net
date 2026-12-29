# Plantillas · Guía de continuidad

## Mandato y estado al 29 de diciembre de 2026
Santiago Polo dirige la revisión médica. Objetivo de la semana del 29 de diciembre al 4 de enero, hora de Colombia: publicar y verificar una biblioteca útil en consulta rural, incluida en el token existente. Medir el valor por tiempo ahorrado y calidad de la nota. Las fechas son metas, nunca evidencia de aprobación.

Los cambios 8e9b9f8 y 305533a introdujeron 192 temas de 20 áreas, tres estructuras comunes, filtro, favoritos y esquemas personales. Los 192 son borradores. No anunciar 576 historias independientes. Pages #133 y #134 fallaron. En #134 la suite general pasó y la prueba de rutas con bandera activa esperaba Ajustes donde ahora está Plantillas. PR #37 corrige la expectativa. Verificar el resultado actual en Actions antes de continuar.

## Mapa técnico
- lib/features/consultorio/plantillas_page.dart contiene catálogo, secciones, búsqueda, preferencias y editor. El catálogo usa # para áreas y | para campos. Comprobar títulos únicos, campos únicos y actualizar pruebas e inventario al crecer.
- shell/contenedor_consultorio.dart y rutas_consultorio.dart bajo el mismo directorio controlan menú y navegación. Plantillas va antes de Ajustes. El token es obligatorio incluso por enlace directo. La frase que protege expedientes es independiente.
- web/plantillas/index.html redirige a ../#/plantillas para Pages. Probar con y sin barra final. Verificar que el service worker no entregue una versión anterior.
- Los esquemas y favoritos se guardan localmente sin cifrado. Solo nombres y encabezados genéricos. Nunca guardar respuestas en preferencias, URL, telemetría, registros o repositorio. El portapapeles sale del control de la app. Usar datos ficticios.

## Secuencia de entrega
1. Revisar git status, git log, PR abiertos, CLAUDE.md y los dos flujos .github/workflows/ci.yml y pages.yml. Usar rama y PR. Si el listado por SHA aparece vacío, contrastar la vista web de Actions y consultar el ID numérico de ejecución y de trabajo.
2. Usar Flutter 3.38.10. Ejecutar los comandos de CLAUDE.md, incluida la suite con bandera activa, y tool/e2e/acceso.mjs según su cabecera. No omitir pruebas para publicar.
3. Comprobar que build/web-consultorio/plantillas/index.html existe. Verificar CI y después del merge tanto compilación como publicación de Pages. Abrir https://historiasclinicas.net/plantillas en perfil limpio y en perfil activado de prueba. Confirmar menú móvil y escritorio, acceso denegado sin token, /cpn, nota, copia, descarte, favoritos, recarga y segunda apertura offline. Nunca publicar credenciales.
4. Si hay regresión detener el lanzamiento, identificar la última publicación sana y revertir únicamente el cambio causante mediante PR. Preservar esquemas locales y verificar de nuevo.
5. Entregar al siguiente agente fecha, rama, SHA, PR, pruebas efectivamente ejecutadas, enlaces de Actions, URL observada, riesgos y siguiente tarea reproducible. Distinguir implementado, probado, desplegado y aprobado médicamente.

## Semana de trabajo
- Día 1 · 1.2. Resolver Pages y comprobar la ruta, el token y la caché.
- Día 2 · 1.2. Probar a 320, 768 y 1280 px, teclado y navegación Atrás. Evitar pérdida de borradores. Verificar edición, borrado y favoritos tras renombrar.
- Días 3 y 4 · 1.3. Revisar los diez temas prioritarios de REVISION_PLANTILLAS.md con casos ficticios. Separar los formatos de procedimientos, epicrisis y consentimientos de los formularios genéricos. Eliminar modalidades sin sentido clínico.
- Día 5 · 1.3. Registrar por tema fuentes, versión, fecha, revisor, pendientes y decisión. Distinguir negado, desconocido y no evaluado. No inferir normalidad, diagnósticos ni tratamientos. Sin aprobación explícita de dirección médica conservar estado borrador.
- Día 6 · 1.5. Prototipo de redacción determinista para control prenatal. Probar campos vacíos, datos contradictorios y copia. Comparar texto con entradas.
- Día 7 · Prueba de aceptación y decisión de lanzamiento. Medir mediana de búsqueda y preparación de borrador en diez simulaciones, objetivo menor de 5 y 60 segundos respectivamente. Registrar errores y limitar el anuncio a funciones verificadas.

## Visión aprobada, aún pendiente
1.4 · Escalar por lotes revisados a 500, 1000 y 1900 temas distintos. Separar datos del editor, introducir identificadores estables y migrar preferencias con pruebas.
1.5 · Campos condicionales y narración editable local, con trazabilidad de cada dato.
1.6 · Reutilizar calculadoras existentes tras comprobar licencia, poblaciones, unidades, referencias y valores límite. Ninguna decisión automática.
1.7 · Editor visual, bloques reutilizables, versiones, importación y exportación de esquemas sin datos clínicos.
2.0 · Intelligence local opcional para sugerir borradores y detectar contradicciones. Mantener uso sin modelo. Historia recibe solo contenido confirmado. SELLO firma después de revisión humana. Academia aporta formación. Telemedicina permanece aislada.
Horizonte posterior · Dictado con consentimiento y revisión de privacidad previa, línea temporal, atlas anatómico, respaldos cifrados y contribuciones de especialistas moderadas. El micrófono permanece deshabilitado. Estas ideas no autorizan cambios de permisos ni transmisión de datos.
