# Calculadoras clínicas en español

El menú público del consultorio y la página de presentación enlazan a /calculadoras/ después de Academia. Cada ficha tiene un enlace permanente por fragmento, por ejemplo /calculadoras/#gestacion. El sitio estático puede abrirse directamente. No utiliza servicios de cálculo, claves ni datos del consultorio.

## Flujo y privacidad

- index.html y estilo.css proporcionan la vista adaptable. app.js controla búsqueda, especialidades, favoritos, navegación, borrado y copia explícita. No introducir identificadores de pacientes. El portapapeles pertenece al sistema del usuario.
- catalogo.js importa cada módulo de especialidad. motor.js registra las fichas, normaliza y valida campos y da formato al resultado. Los algoritmos trabajan con valores sin redondear.
- fuentes.js relaciona cada clave bibliográfica con una etiqueta y un enlace. Los enlaces se abren bajo demanda. Los cálculos se ejecutan en el navegador. Los favoritos guardan identificadores de herramientas.
- La PWA incorpora los recursos en la compilación. La plantilla de servicio resuelve el directorio con y sin barra. Para usar la versión web sin conexión hay que completar la instalación de la caché previamente.

## Incorporación y verificación

1. Confirmar población, edición, unidades, precisión, exclusiones, derechos de uso y fuente de la ecuación. Separar variantes que exigen entradas diferentes. Un título de inventario sirve para buscar y no demuestra equivalencia.
2. Registrar la referencia y añadir una ficha con grupo, identificador estable, título en español, sigla opcional, uso, campos, función, método, límites, fuentes y ejemplo sintético reproducible. Importar los módulos nuevos desde catalogo.js.
3. Ejecutar `node --test tool/calculadoras/pruebas.mjs` con Node 22.18 o superior. Añadir casos independientes en puntos de corte y errores de unidades. La prueba de navegador de tool/e2e/pwa_offline.mjs recorre el catálogo sin red y comprueba la interfaz móvil.
4. Antes del uso asistencial, documentar revisión clínica independiente, comparación con casos publicados, versión, responsable y fecha. Las pruebas de regresión solo verifican comportamiento de software.

## Alcance de esta rama

Primera fase de 53 fichas de gestación, función renal, equilibrio hidroelectrolítico, antropometría y metabolismo. Segunda fase de 73 fichas de hemodinámica, respiratorio, escalas, hematología y aparato digestivo. El inventario externo mezcla guías, colecciones y herramientas de varias versiones. No hay una correspondencia uno a uno.

Queda conciliar cada título y comprobar variantes, ampliar por especialidad y revisar por separado instrumentos sujetos a licencias y reglas de dosificación. Mantener fuera del directorio público las fichas incompletas.

## Fase 3

La rama reúne 330 herramientas. Las primeras 199 incorporaciones están en formulas.js y pronostico.js. El segundo archivo genera los campos, el desglose del método y el total desde los mismos pesos por alternativa. Los datos no registrados quedan vacíos y bloquean el cálculo. Algunas escalas permiten valores negativos o fracciones. En motor.js el tipo serie admite números separados por punto y coma o salto de línea con validación individual y límite de 500 observaciones.

Las fichas documentan variantes que requieren atención especial al revisar, como el umbral original de edad en AIMS65, la convención de longitud y dilatación en el Bishop modificado y las unidades de dímero D en YEARS. Los cálculos de aporte o déficit usan cantidades proporcionadas por el profesional. No generan órdenes de tratamiento.

Los ensayos sintéticos comprueban resultados, cortes, series, entradas imposibles y opciones de los formularios. Antes de adoptar cada escala, contrastar con una referencia clínica independiente y revisar el protocolo local. La revisión del inventario continúa por título y versión.

El primer lote deja el catálogo en 210 fichas, el segundo en 300 y el tercero en 325. Se incluyen fórmulas, índices, reglas de decisión y clasificaciones clínicas. Las clasificaciones de una sola selección devuelven la categoría que corresponde a una descripción clínica y requieren que el profesional haya evaluado el hallazgo. Las reglas cuyo resultado depende de varios hallazgos deben comprobarse tanto con las combinaciones existentes como con datos en los límites. Los campos tipo serie aceptan coma decimal, por lo que solo se admite punto y coma o salto de línea para separar valores.

La búsqueda en busqueda.js normaliza acentos, subíndices y abreviaturas frecuentes. Los términos de búsqueda amplían la recuperación de fichas sin cambiar la ecuación. El último lote incluye reglas de ecografía anexial, estadificación, escalas funcionales y evaluación de complicaciones. La clasificación cualitativa de una masa anexial no calcula el riesgo numérico del modelo estadístico.

Los análisis clínicos externos y la habilitación para uso asistencial siguen pendientes. Las fuentes enlazadas pueden tener condiciones propias de acceso. El código no las consulta para realizar el cálculo.

El cuarto lote completa 204 incorporaciones de la fase 3. gestacion.js añade dos modelos de parto tras cesárea, estadificación de ovario y trompa, recambio parcial neonatal y fiebre del lactante. Para Grobman 2021 se mantiene la ecuación publicada. Sus estimaciones difieren entre 0,04 y 0,45 puntos porcentuales de los 12 escenarios de la tabla 3. Se conservan ejemplos de contraste sin reajustar el modelo. Verificar estos resultados antes de su uso. La regla para fiebre usa los umbrales originales de 2019 y una población restringida.

## Fase 4 · 500 fichas en evaluación

Se incorporan 170 fichas a las 330 previas. Hay 146 títulos adicionales relacionados y 4 ampliaciones de títulos previos (índice de producción de reticulocitos, clasificación clínica GOLD de 2026, actividad de colitis y variante de trauma torácico para lesiones mayores). Los títulos del inventario incluyen también guías y colecciones. No equiparar los recuentos de títulos, fichas y modelos validados.

- modelos.js define constructores para sumas ponderadas, clasificaciones y funciones. En las referencias de este lote, el entero tras la letra a corresponde a la posición del título de origen contando desde cero. Los sufijos x añaden referencias de esa misma fila.
- puntuaciones.js, ecuaciones.js, clasificaciones.js, evaluacion.js y cribado.js contienen registros locales independientes de la interfaz. No hay claves, peticiones de cálculo ni almacenamiento de respuestas.
- Los cuestionarios abreviados se destinan a registrar respuestas que un profesional haya obtenido mediante instrumentos validados. No se ha comprobado la equivalencia de estas adaptaciones en español ni la autorización de cada instrumento para redistribución comercial. Comprobar cada licencia y versión antes de liberarlos.
- Los modelos históricos de función renal, trasplante, trauma y fluidos llevan límites de uso. No usar la versión histórica de Parkland para ordenar líquidos. El resultado de cada regla depende de su población de referencia. No marcar ausencias para sustituir datos desconocidos.
- Las pruebas cubren casos sintéticos y límites de puntuación. El cálculo esperado en el recorrido del navegador usa el mismo motor, por lo que comprueba integración y presentación. No constituye validación clínica independiente. Antes de publicar revisar con casos externos, confirmar condiciones de uso y dejar registro de la revisión por ficha.

### Revisión del 26/12/2026

Se leyó el código de las 500 fichas y se comparó con las definiciones publicadas según el conocimiento de quien revisó, no artículo por artículo. Es una revisión asistida por IA y no sustituye la validación clínica.

Contrastado con una fuente externa:

| Ficha | Resultado |
| --- | --- |
| SMART-COP | Corregida. Saturación ≤93 % y ≤90 %, antes <93 % y <90 %. Se cambió la referencia (MSD Manuals) porque la anterior usaba el otro signo |
| NCCN-IPI | Corregida. Edad 61 a 75 y >75, antes los 75 años sumaban un punto de más |
| King’s College | Corregida. Bilirrubina >17,5 mg/dL (300 µmol/L), antes 17,4 |
| Simon Broome, DELTA-P, Framingham | Sin cambios. Coinciden con la fuente |

lecturas.js añade el significado del puntaje a 17 fichas que solo mostraban un número. Los cortes salen del resumen del artículo citado en cada ficha. En FAST-ED, RIPASA y ASDAS el artículo citado es una validación posterior y no el original. No añadir cortes sin su artículo.

Pendiente antes de publicar: contraste de cada ficha por un profesional, licencia de los cuestionarios y pertinencia para Colombia.

### Instrumentos reservados

reservadas.js retira de la vista pública 15 instrumentos con derechos de uso comercial sin confirmar. Siguen en el código y en las pruebas. FLACC se licencia desde la Universidad de Míchigan y Barthel exige permiso para uso comercial. PHQ-9 y GAD-7 quedan públicos porque su titular permite reproducirlos y traducirlos sin permiso. El director autorizó publicar el resto el 26/12/2026.
