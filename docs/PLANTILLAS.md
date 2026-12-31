# Plantillas · Guía de continuidad

## Mandato y estado al 30 de diciembre de 2026
Santiago Polo dirige la revisión médica. Objetivo de la semana del 29 de diciembre al 4 de enero, hora de Colombia: publicar y verificar una biblioteca útil en consulta rural, incluida en el token existente. Medir el valor por tiempo ahorrado y calidad de la nota. Las fechas son metas, nunca evidencia de aprobación.

Publicado con los PR #38 a #41 y comprobado en el sitio, **sin aprobación médica**. Desde el 30 de diciembre la biblioteca está en revisión de Santiago: no añadir formatos ni cambiar contenido clínico hasta que lo pida.
- Los cuatro formatos de recién nacido que aportó Santiago, que son **el modelo de todas las demás plantillas**, y los 192 temas anteriores rehechos con esa forma: con los formatos posteriores, 217 temas en 24 áreas. Todos siguen siendo borradores hasta su revisión.
- Cinco formatos de cuidado intensivo con la misma estructura. Estos y los neonatales se marcan «Nivel 4»: Santiago confirmó que los suyos se usan en un hospital de ese nivel, así que piden recursos que la consulta rural puede no tener.
- Ocho formatos de maternidad y quirófano, también «Nivel 4». Los temas cortos de Obstetricia y Cirugía se conservan para los demás niveles.
- Ocho formatos más de urgencias, hospitalización y pediatría hospitalaria, dentro de sus áreas de siempre.
- Cada tema ofrece solo los formatos con sentido: procedimientos, documentación clínica, epicrisis, SOAP, entrega, interconsulta, remisión, revaloración y alta tienen uno propio; el resto, Valoración, Evolución y Remisión.
- Cálculos de fechas (`calculos.dart`): edad, edad al ingreso, edad gestacional corregida, edad gestacional y FPP por FUM. Se ofrecen bajo la casilla y solo se escriben si el médico los acepta; si lo escrito no coincide, se avisa. «Lo vacío, no evaluado» completa el examen y la revisión por sistemas.
- «Seguir con otro formato» (`traspaso.dart`): del ingreso a la evolución y al egreso pasan solo la identificación y los datos estables, en memoria. Signos, examen, diagnósticos, soportes y plan nunca se arrastran.
- «Mis plantillas» se exportan e importan en un archivo JSON (`intercambio.dart`): solo nombre y líneas, sin favoritos ni notas. Importar no reemplaza: si el nombre existe con otro contenido, la nueva recibe un número. Un cambio de formato sube `version`.
- Prototipo de control prenatal redactado: calcula edad gestacional y FPP con `core/clinica/gestacion.dart`, no redacta si hay datos imposibles o contradictorios y no califica nada.
- «Atrás» y recargar preguntan antes de perder una nota, los favoritos siguen a la plantilla personal renombrada y `/plantillas` abre sin conexión (antes fallaba).

## Mapa técnico
- `lib/core/consultorio/notas/`: `catalogo.dart` (temas), `modelos_neonatales.dart`, `modelos_uci.dart`, `modelos_maternos_quirurgicos.dart` y `modelos_hospitalarios.dart` (formatos completos de nivel 4), `formatos.dart` (bloques comunes y orden de cada tipo de nota), `documento.dart` (gramática y redacción) y `prenatal.dart`. `lib/features/consultorio/plantillas/`: biblioteca, editor y nota prenatal.
- Para añadir un formato completo: transcribirlo con la gramática de `documento.dart`. Lo que afirma un acto o un hallazgo va con «=» (texto fijo que el médico marca) o como casilla, nunca escrito por defecto. Lo que ya se escribió en otra casilla se repite en las frases con `{@Etiqueta}`. Quitar nombres de instituciones: el repositorio es público.
- shell/contenedor_consultorio.dart y rutas_consultorio.dart controlan menú y navegación. Plantillas va antes de Ajustes. El token es obligatorio incluso por enlace directo. La frase que protege expedientes es independiente.
- web/plantillas/index.html redirige a ../#/plantillas para Pages; el service worker la conoce por `CARPETAS` (tool/pwa/sw.plantilla.js), con y sin barra final.
- Los esquemas y favoritos se guardan localmente sin cifrado: solo nombres y encabezados genéricos. Los formatos piden identificación, como los del modelo: lo escrito vive solo en la ventana del editor. Nunca guardar respuestas en preferencias, URL, telemetría, registros o repositorio. El portapapeles sale del control de la app. Usar datos ficticios.
- Prueba de navegador: `tool/e2e/plantillas.mjs` (corre en la CI).

## Secuencia de entrega
1. Revisar git status, git log, PR abiertos, CLAUDE.md y los dos flujos .github/workflows/ci.yml y pages.yml. Usar rama y PR. Si el listado por SHA aparece vacío, contrastar la vista web de Actions y consultar el ID numérico de ejecución y de trabajo.
2. Usar Flutter 3.38.10. Ejecutar los comandos de CLAUDE.md, incluida la suite con bandera activa, y tool/e2e/acceso.mjs según su cabecera. No omitir pruebas para publicar.
3. Comprobar que build/web-consultorio/plantillas/index.html existe. Verificar CI y después del merge tanto compilación como publicación de Pages. Abrir https://historiasclinicas.net/plantillas en perfil limpio y en perfil activado de prueba. Confirmar menú móvil y escritorio, acceso denegado sin token, /cpn, nota, copia, descarte, favoritos, recarga y segunda apertura offline. Nunca publicar credenciales.
4. Si hay regresión detener el lanzamiento, identificar la última publicación sana y revertir únicamente el cambio causante mediante PR. Preservar esquemas locales y verificar de nuevo.
5. Entregar al siguiente agente fecha, rama, SHA, PR, pruebas efectivamente ejecutadas, enlaces de Actions, URL observada, riesgos y siguiente tarea reproducible. Distinguir implementado, probado, desplegado y aprobado médicamente.

## Semana de trabajo
- Día 1 y día 2 · 1.2. Hechos: Pages, ruta, caché, 320/768/1280 px, Atrás, borradores y favoritos. Falta un recorrido completo solo con teclado.
- Días 3 y 4 · 1.3. Hecha la separación de formatos. **Falta la revisión médica** de los diez temas prioritarios de REVISION_PLANTILLAS.md y de los cuatro formatos neonatales, con casos ficticios.
- Día 5 · 1.3. Registrar por tema fuentes, versión, fecha, revisor, pendientes y decisión. Distinguir negado, desconocido y no evaluado. No inferir normalidad, diagnósticos ni tratamientos. Sin aprobación explícita de dirección médica conservar estado borrador.
- Día 6 · 1.5. Prototipo de control prenatal hecho y probado (vacíos, contradicciones y copia); falta que Santiago valide la redacción.
- Día 7 · Prueba de aceptación y decisión de lanzamiento. Medir mediana de búsqueda y preparación de borrador en diez simulaciones, objetivo menor de 5 y 60 segundos respectivamente. Registrar errores y limitar el anuncio a funciones verificadas.

## Visión aprobada, aún pendiente
1.4 · Escalar por lotes revisados a 500, 1000 y 1900 temas distintos. Los datos ya están separados del editor. Introducir identificadores estables y migrar preferencias con pruebas.
1.5 · Campos condicionales y narración editable local, con trazabilidad de cada dato.
1.6 · Reutilizar calculadoras existentes tras comprobar licencia, poblaciones, unidades, referencias y valores límite. Ninguna decisión automática.
1.7 · Editor visual, bloques reutilizables y versiones. Hecha la importación y exportación de esquemas.
2.0 · Intelligence local opcional para sugerir borradores y detectar contradicciones. Mantener uso sin modelo. Historia recibe solo contenido confirmado. Sello Digital firma después de revisión humana. Academia aporta formación. Telemedicina permanece aislada.
Horizonte posterior · Dictado con consentimiento y revisión de privacidad previa, línea temporal, atlas anatómico, respaldos cifrados y contribuciones de especialistas moderadas. El micrófono permanece deshabilitado. Estas ideas no autorizan cambios de permisos ni transmisión de datos.
