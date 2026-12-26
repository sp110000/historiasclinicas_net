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
