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

## Fase 5 · ampliación con fuente leída

ampliacion.js añade 42 fichas en tres tandas. Los pesos y los cortes se copiaron de la tabla, el resumen o la ecuación enlazada en cada ficha, y las pruebas comprueban extremos y límites con valores calculados a mano. Es una revisión asistida por IA. No la firma un profesional.

CRUSADE, Canadian TIA Score, SAPS II, EDACS, TASH, REACH-B, 4PEPS, STONE ureteral, HEMORR₂HAGES, ACEF II, ASTRAL, PLAN, SOAR, IMPEDE VTE, HACOR, Ginebra simplificada para hospitalizados, LIPS, Tokuhashi revisado, RESP, ATRIA de ictus, GO-FAR, CPIS modificado, Phoenix, BALL e ICANS.

Segunda tanda (11): Charlson, Caprini 2013, RegiSCAR, gota ACR/EULAR 2015, Shorr para MRSA, HCT-CI, SOAR modificado, CHALICE, UC Davis (Palchak), PECARN cervical y PERC por altitud.

Tercera tanda (6): APACHE II, GRACE 1.0, GWTG-HF, MAGGIC, SCORE2 y ASCVD 2013.

Decisiones que conviene recordar:

- Tokuhashi. La tabla de la fuente rotula los cuerpos vertebrales como «≥3, 1-2, 0». Una metástasis vertebral no puede tener cero cuerpos, así que se usan 3 o más, 2 y 1.
- SOAR tiene dos fichas, la original y la modificada con NIHSS.
- Caprini 2013. La fuente repite los 60 años en dos tramos (41 a 60 y 60 a 74). Se cuentan en el segundo, el de mayor puntaje.
- Charlson no suma la edad. El ajuste por edad espera una fuente leída.
- PERC por altitud se estudió a 1518 metros. No está comprobado a la altitud de Bogotá.
- OHCA no se incluyó. La única tabla disponible resta 13 puntos cuando el ritmo no es desfibrilable, lo contrario de lo esperable. Falta el artículo original.
- SCORE2 reproduce los cuatro ejemplos del artículo (5,9, 14,0, 4,2 y 13,7 %). La recalibración por región se leyó en un paquete público de R y no en el suplemento. No está calibrado para Colombia.
- SCORE2-OP no se incluyó. Con los coeficientes disponibles da 20 % donde el artículo dice 16 %. Falta explicar la diferencia.
- ASCVD 2013 reproduce los cuatro ejemplos de la guía con una diferencia menor de 0,1 puntos, porque la tabla publica sumas redondeadas.
- GRACE, GWTG-HF y MAGGIC usan tablas secundarias. No se leyó la tabla del artículo original. Los puntos de cada una coinciden en dos sitios.
- APACHE II coincide en el Manual Merck y en un protocolo clínico. Su gradiente de oxígeno supone la presión del nivel del mar.
- DRIP espera una tabla completa. No se completa de memoria.

### Comparación con una implementación independiente

Se compararon los pesos de las escalas y los coeficientes de las fórmulas con un paquete de R de terceros, solo como contraste y sin copiar su código. En 127 escalas el conjunto de pesos coincide. En 15 fórmulas coinciden los coeficientes. La coincidencia no prueba que cada peso esté en su casilla. Las diferencias revisadas se debían a otra versión, a otras unidades o a errores del paquete (BALL, HACOR, IMPEDE), y no se corrigió ninguna ficha por ellas. FNI, DRAGON, THRIVE, Padua e IMPROVE se cotejaron además con una publicación y coinciden. Otras 45 escalas que el comparador marcó como distintas se releyeron una a una. Las diferencias venían de cómo suma el paquete o de su versión, sin error confirmado. El resto del catálogo no se ha contrastado con su artículo.

### Revisión de urgencias y cuidados intensivos

Revisión asistida por IA contra tablas publicadas en otros artículos. No la hizo un médico.

- Corregida: mNUTRIC. Un APACHE II de 28 suma ahora 3 puntos. Antes sumaba 2. Cuatro publicaciones asignan 3 desde 28.
- Sin diferencias en los puntos: Alvarado, LRINEC, SCORTEN, EDACS, CART, STUMBL, BPS, AIR, TASH, GO-FAR, TRISS, RTS (pesos), NEWS2 y síncope canadiense. En esta última una tabla da 1 punto al QT, pero el rango oficial de −3 a 11 exige 2.
- HEART. Las fuentes difieren a los 45 años. Se mantiene 0 puntos, como en dos de ellas.
- MEWS, REMS, SOFA y MESS coinciden en lo comparable. Las tablas halladas eran variantes o tenían erratas.
- Sin una segunda tabla: ALT-70, Ginebra revisada, SAPS II, Shapiro y las reglas de sí o no (NEXUS, Ottawa, Canadá, PERC, Pittsburgh y otras).

### Estado del inventario de 1017 títulos

Clasificación aproximada por nombre, sin revisar título a título.

| Grupo | Títulos |
| --- | --- |
| Con ficha propia o equivalente, incluidas las reservadas | 524 |
| Guías y colecciones, no son calculables | 125 |
| Cuestionarios e instrumentos con derechos por comprobar | 135 |
| Dosis, conversiones y productos, exigen revisión de un profesional | 24 |
| Por construir cuando haya fuente completa | 209 |

Por construir: VOCAL-Penn Score, WIfI Classification, VACO Index, VACS-CCI, Vancouver Chest Pain Rule, UISS for RCC, TRiP(cast) Score, SLICC Criteria for Lupus 2012, SSIGN Score, Steinhart Model for AHF, T-MACS, TDN Grade, Thakar Score, SLEDAI-2K for Lupus, sICH Score, SES-CD, SETscore, SEX-SHOCK score, Shanghai Score, Seattle Heart Failure Model, Roth Score for Hypoxia Screening, RUIS (Urinary Incontinence) Score, Rule of 7s, SAFE Score, SAVE Score for ECMO, SCORE2-Diabetes, SCORE2-OP, SCORMA Index, Revised Natural History Model for PSC, Reynolds Risk Score, PREVAIL Model for Prostate Cancer, PREVENT™, PRIEST Score for COVID-19, PRIMaCY Score, PROMISE Score, Risk Score for Asthma Exacerbation, RiskE Score for Cardiac Surgery in Endocarditis, RADS for Smoke Inhalation Injury, RAPID Score (Hip), PECARN Febrile Infants (8-60 Days Old), Pediatric Appendicitis Risk Calculator, Perioperative Anticoagulation Management Algorithm, Peripheral Blood Stem Cell Collection, PEWS Score, pFIB-c Score, PEDIS Score, PedNIHSS, PEDOCS, PELD Cr, PELD Score, OHFRS, OHTS Calculator, mSOFA Score, Multiple Myeloma Response Criteria, Mumtaz Score, OVAT, NEDOCS, Neonatal Early-Onset Sepsis Calculator, Neonatal Hyperbilirubinemia Risk, NIH Stroke Scale (NIHSS), NINCDS-ADRDA Criteria for Alzheimer’s, PIAMA Risk Score, Pneumonia Risk Score (PRS), POMPE-C Tool, RCI, Rebound Hyperbilirubinemia Risk Score, Reperfusion (STEMI), RESCUE-IHCA, RESECT-90, Respiratory Score for Asthma, REVEAL Score 2.0 for PAH, Revised McDonald Criteria, POSSUM Calculator, PRECISE-DAPT Score, Preoperative Mortality Predictor Score, PRESET Score, PARS, PASCAL Classification System, PCP-HF Risk Score, Ottawa COPD Risk Scale, RHMP-30, Sudbury Vertigo Risk Score, SULF-FAST, Utah COVID-19 Risk Score, NAFCS, NAFLD Activity Score, Mekhail Extension, Metroticket Calculator, Metroticket Calculator 2.0, Michigan Risk Score, MIPSS70/MIPSS70+, Modified Denver Criteria for BCVI, Modified NIH Stroke Scale, MRC-ICU Score, mRECIST, MSKCC Risk of Recurrence, Martin Equation for LDL-C, mBIG, McDonald Criteria (2017 Revision), Kinetic Estimated Glomerular Filtration Rate (keGFR), Kruis Score for IBS, Manning Criteria, MAPS Score, Leiden Rule for Arthritis, Licurse Score, Liver Decompensation Risk, Indications for Paxlovid, International IgA Nephropathy Prediction Tool, IRAE for Renal Toxicities - Nephritis, Immunization Schedule Calculator, IMPACT Score, Jones Criteria for ARF, Kidney Failure Risk Calculator, IPSM, IRAE for Endocrine Toxicities - Diabetes, ISTH-SSC BAT, ITAS2010 for Takayasu Arteritis, IVT Contraindications, IWG 2 Criteria for Alzheimer's, HEADS-ED, Hypoglycemia Risk Score, HFA-ICOS Multiple Myeloma Therapies, HFA-ICOS RAF-MEK Inhibitors, HFA-ICOS VEGF Inhibitors, HIRI-MSM, HIT Expert Probability (HEP) Score, HIV CKD Prediction, HOPE Score, HFA-ICOS Anthracycline, HFA-ICOS BCR-ABL TKIs for CML, HFA-ICOS HER2 Therapy, HAT Score, HE-MACS, Gail Model for Breast CA Risk, GARFIELD-AF, GELF Criteria for Follicular Lymphoma, GI-GPA, Gupta Perioperative Risk, Gupta Postop Pneumonia Risk, Gupta Postop Respiratory Failure Risk, GMAWS, ICC Diagnostic Criteria for PMF, ICC Diagnostic Criteria for Systemic Mastocytosis, iMCD Diagnostic Criteria, FRACTURE Index, Framingham Risk Score (Hard Coronary Heart Disease), EMBED, EPIPHANY Index, Fleischner Guidelines for Pulmonary Nodules, FLIPI24, For Patients: VACO Index COVID-19 Mortality Risk, Estimated Peak Flow, Estimated Serum Concentration of Alcohols, ESUS Criteria, ETT Depth and Tidal Volume Calculator, EUROMACS-RHF Score, FFM, EuroSCORE II, EVendo Score for Esophageal Varices, FACE DROPS, du Bois Score for IPF, Duke Activity Status Index (DASI), Duval/CIBMTR Score, DKA MPM Score, DLI Volume, DOAC Score, ED-SAFE PSS-3, EGUS, EHMRG Score, CIRC, Clinical Frailty Scale, CRASH, Crohn's Disease Activity Index (CDAI), COVID-GRAM Risk Score, CPES Score, Brugada Criteria, BWH Egg Freezing Counseling Tool, CAHP Score, Cambridge Diabetes Risk Score, CEDOCS, CAR-OLT, CHIP Prediction Rule, CholeS Score, CHOSEN Risk Score, Breast Cancer Brain Metastasis, Brescia-COVID Severity Scale, Bastion Classification, Boston Syncope Criteria, BCLC Staging Classification, BLI Severity Score, CARG-TT, CAROC System, Asymptomatic Hypertension, AIN Risk Calculator, Assure RCC Prognosis, ARC-HBR Criteria, ASCOD Algorithm for Ischemic Stroke, 2018 Leibovich Model for RCC, 2023 Duke-ISCVID Criteria, 2023 EM Coding Guide, ACEP ED COVID-19 Management Tool, ACTION ICU Score, Acute MI READMITS Score, AAP Pediatric HTN Guidelines, ABG Analyzer, Acute Pancreatitis Prediction Model, ADA Diabetes Risk Calculator, Additional Nodal Metastasis Nomogram, DRIP Score.

Dosis y productos: tPA Dosing for Stroke Calculator, TNKase Dosing, Steroid Conversion, Sickle Cell RBC Exchange Volume, Phenytoin (Dilantin) Correction, Opiate Conversion, Naloxone Drip Dosing, Plasma Dosage, RhIG (RhoGAM) Dosing, NAC Dosing (Tylenol OD), Morphine Milligram Equivalents, Levothyroxine Dose Calculator, Local Anesthetic Dosing, Insulin Sensitivity Factor (ISF), Intraop Fluid Dosing, Intrauterine RBC Transfusion Dosage, Hydroxychloroquine (Plaquenil) Dosing, High-dose Insulin Euglycemia Therapy (HIET), Fomepizole Dosing, DigiFab® Dosing, Benzodiazepine Conversion Calculator, Cryo Dosing (Fibrinogen Replacement), Atropine Dosing, Antivenom Dosing Algorithm.

Con derechos por comprobar: los criterios de Roma y WAT-1 for Peds Withdrawal, Webster Rating Scale, VURx, WAST, Trunk Impairment Scale, SMAST, SMAST-G, Snellen Chart, Shortened Modified Fatigue Impact Scale, Schwab and England ADL Scale, PUCAI, QIDS, PEG Scale, Opioid Risk Tool (ORT), mTOQ-4, Overall Neuropathy Limitations Scale (ONLS), NDI, Nonverbal Pain Scale, NRPE, NRS-2002, Newsom Score, REST-LGS, Patient Activity Scale for RA, Patient Activity Scale II for RA, PAWSS, PC-PTSD-5, PCDAI Score, ORT-OUD, STOP-BANG, Neuropathic Pain Scale, MDQ, Menza Score, MG-ADL, MIDAS, mMINDS, Modified Fatigue Impact Scale, Montreal Cognitive Assessment (MoCA), MARS, MADRS, Major Depression Index, Katz Index of Independence in ADL, Ishihara Test, HIT, HITS, HIV Needle Stick RASP, G8 Screening Tool, HAM-D, Hamilton Anxiety Scale, HARK, GDS-15, IDF-DAR Fasting Risk Assessment, EPDS, ESAS-r, FINDRISC, Danger Assessment Tool, DAST-10, DDS17, DSM-5 Criteria for BD, DSM-5 Criteria for Binge Eating Disorder, DSM-5 Criteria for Major Depressive Disorder, DSM-5 Criteria for PTSD, Denver HIV Score, Disease Steps for Multiple Sclerosis, EDSS/FSS for Multiple Sclerosis, CIRS-G, CIWA-Ar, CIWA-B, Clinical Dementia Rating (CDR) Scale, Columbia Suicide Severity Rating Scale, CRAFFT, COPD Assessment Test (CAT), Cornell Assessment of Pediatric Delirium (CAPD), Coronavirus Anxiety Scale (CAS), COWS Score, CPOT Pain Scale, Bush-Francis Catatonia Rating Scale, CANRISK, CHEOPS, AUSDRISK, BAM, Barnes Jewish Hospital Stroke Dysphagia Screen, BAWS, Braden Score, Behavioral Observational Pain Scale, Berg Balance Scale (BBS), CTS-6, AUA-SI/IPSS, Adult Self-Report Scale (ASRS), AIRQ, ALSFRS-R for Amyotrophic Lateral Sclerosis.
