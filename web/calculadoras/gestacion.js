import { grupo, numero as n, fecha, dia, opcion, exigir, valor as v, iso } from './motor.js';

const alta = grupo('Ginecología y obstetricia');
const regla = fecha('inicio', 'Primer día de la última menstruación');
const consulta = fecha('consulta', 'Fecha de valoración', true);
const ciclo = n('ciclo', 'Duración habitual del ciclo', 'días', 21, 35, true);
const advertencia = 'Estimación para ciclos regulares. La ovulación real puede variar. No usar como anticonceptivo ni para confirmar embarazo.';
const control = 'Usa la mejor datación obstétrica documentada. Evita cambiar una fecha ya establecida con ecografías tardías. Intervalo de la herramienta de 0 a 44 semanas y 6 días.';
const inicio = '2024-01-01', controlFecha = '2024-03-11';
function calendario(d, nombre) {
  return v(iso(d*dia).split('-').reverse().join('/'), '', 0, nombre);
}
function gestograma(parto, consulta) {
  const dias = consulta - parto + 280;
  exigir(dias >= 0 && dias < 315, 'La fecha de valoración queda fuera del intervalo de gestación admitido.', 'consulta');
  return [
    v(Math.floor(dias/7) + ' sem + ' + dias%7 + ' días', '', 0, 'Edad gestacional'),
    calendario(parto, 'Fecha probable de parto'),
    v(dias < 98 ? 'Primero' : dias < 196 ? 'Segundo' : 'Tercero', '', 0, 'Trimestre'),
    v(Math.abs(280-dias), 'días', 0, dias > 280 ? 'Desde la fecha probable' : 'Hasta la fecha probable'),
  ];
}
alta('gestacion','Edad gestacional y fecha probable de parto','FUM · FPP',
  'Calcula las semanas y los días de embarazo a partir de una última menstruación confiable.',
  [regla,consulta], d => gestograma(d.inicio+280,d.consulta),
  'La fecha probable corresponde al primer día de la última menstruación más 280 días. Se cuentan semanas completas y días restantes.',
  'Supone ciclos de 28 días. ' + control, 'eg3 ht tri', [inicio,controlFecha], '10 sem + 0 días');
alta('ecografia','Datación del embarazo por ecografía','FPP',
  'Actualiza la edad gestacional a partir de las semanas y días que constan en el informe ecográfico.',
  [fecha('eco','Fecha de la ecografía'),n('sem','Semanas completas en la ecografía','sem',0,44,true),n('dias','Días adicionales','días',0,6,true),consulta],
  d => {
    exigir(d.consulta>=d.eco,'La valoración no puede preceder a la ecografía.','consulta');
    return gestograma(d.eco+280-7*d.sem-d.dias,d.consulta);
  },'Se suman a la fecha del estudio los días que faltaban para completar 40 semanas.',control,
  'eg3 ht tri',[inicio,8,2,controlFecha],'18 sem + 2 días');
alta('transferencia','Fecha de parto por transferencia embrionaria','FIV · TEC',
  'Estima la fecha de parto tras transferir un embrión de tres o cinco días, fresco o congelado.',
  [fecha('trans','Fecha de transferencia'),opcion('embrion','Edad del embrión al transferirlo',['3 días','5 días']),consulta],
  d => {
    exigir(d.consulta>=d.trans,'La valoración no puede preceder a la transferencia.','consulta');
    return gestograma(d.trans+(d.embrion?261:263),d.consulta);
  },'Se suman 266 días a la fecha de transferencia y se resta la edad del embrión en días.',control,
  'eg3 ivf tri',[inicio,1,controlFecha],'12 sem + 5 días');
alta('fecha-parto','Edad gestacional por fecha de parto conocida','FPP',
  'Consulta la edad del embarazo en una fecha concreta si ya se estableció la fecha probable de parto.',
  [fecha('parto','Fecha probable de parto'),consulta],d=>gestograma(d.parto,d.consulta),
  'Se restan 280 días de la fecha probable de parto para obtener el inicio obstétrico de referencia.',control,
  'eg3 ht tri',['2024-10-07',controlFecha],'10 sem + 0 días');
alta('ovulacion','Ovulación y ventana fértil','',
  'Orienta la planificación del embarazo si los ciclos son regulares y se conoce su duración.',
  [regla,ciclo], d => {
    const ov = d.inicio+d.ciclo-15;
    return [calendario(ov,'Ovulación estimada'),calendario(ov-5,'Inicio estimado de la ventana fértil'),calendario(ov,'Fin estimado de la ventana fértil')];
  },'Día del ciclo estimado para ovulación = duración menos 14. El primer día de sangrado es el día 1. Se incluyen los cinco días previos.',
  advertencia,'menses',[inicio,28],'14/01/2024');
alta('periodo','Próxima menstruación','',
  'Proyecta las tres próximas fechas de inicio del sangrado con una duración de ciclo conocida.',
  [regla,ciclo],d=>[1,2,3].map(i=>calendario(d.inicio+i*d.ciclo,'Ciclo '+i)),
  'Se suma la duración del ciclo una vez por cada periodo previsto.',advertencia,'mens menses',[inicio,28],'29/01/2024');
alta('prueba-embarazo','Fecha para la prueba de embarazo en orina','',
  'Orienta la fecha de la prueba cuando se desconoce cuándo llegará la siguiente menstruación.',
  [fecha('relacion','Última relación sin protección')],d=>calendario(d.relacion+21,'A partir de'),
  'Cuando se desconoce la fecha del próximo periodo, el NHS aconseja esperar al menos 21 días desde la última relación sin protección.',
  'Si conoces tu ciclo, la mayoría de las pruebas pueden usarse desde el primer día de retraso. Un negativo temprano puede requerir repetición.',
  'preg',[inicio],'22/01/2024');
alta('gonadotropina','Cambio de gonadotropina coriónica en 48 horas','β-hCG',
  'Compara dos mediciones séricas cuantitativas tomadas con 48 horas de diferencia en el embarazo temprano.',
  [n('a','Primera concentración','UI/L',0.1,2000000),n('b','Segunda concentración a las 48 horas','UI/L',0.1,2000000)],
  d=>v(100*(d.b-d.a)/d.a,'%',1,'Cambio relativo'),
  'Cambio porcentual = 100 × (segunda concentración − primera) / primera. Utiliza el mismo método analítico en ambas muestras.',
  'El cambio aislado no establece localización ni viabilidad. Ante dolor, sangrado o inestabilidad, prioriza la valoración clínica urgente.',
  'beta:1',[100,170],70);

const edadMaterna=n('anios','Edad materna','años',12,55,true);
const antecedente='Partos vaginales previos';
const cautela='Para asesoría conjunta. No determina elegibilidad, vía de parto ni riesgo de ruptura uterina. Verifica la aplicabilidad en la población local.';
alta('parto-prenatal','Parto vaginal después de cesárea en la consulta prenatal','MFMU · VBAC · Grobman 2021',
 'Estima la probabilidad si se intenta trabajo de parto a término con feto único cefálico y una cesárea segmentaria transversa previa.',
 [edadMaterna,n('kg','Peso antes del embarazo','kg',25,300),n('cm','Estatura','cm',100,220),
 opcion('detencion','Cesárea por detención de dilatación o descenso o por inducción fallida',['No','Sí']),
 opcion('partos',antecedente,['Ninguno','Solo antes de la cesárea','Alguno después de la cesárea']),
 opcion('hta','Hipertensión crónica con tratamiento farmacológico',['No','Sí'])],
 ({anios,kg,cm,detencion,partos,hta})=>{
   const w=-5.952-.023*anios-.024*kg+.056*cm-.597*detencion+[0,.868,1.869][partos]-.966*hta;
   return v(100/(1+Math.exp(-w)),'%',1,'Probabilidad estimada de parto vaginal');
 },'Modelo sin raza ni etnia. Probabilidad en porcentaje = 100 / (1 + exp(−w)). w = −5,952 − 0,023 × edad − 0,024 × kg + 0,056 × cm − 0,597 por detención + 0,868 si hubo parto vaginal solo antes o + 1,869 si lo hubo después − 0,966 por hipertensión tratada.',
 'Con los coeficientes publicados, los 12 ejemplos difieren hasta 0,45 puntos porcentuales de la tabla 3. '+cautela,'mfmu',[30,71,171,0,2,0],95.6851477188);

alta('parto-ingreso','Parto vaginal después de cesárea al ingreso en trabajo de parto','Flamm · Geiger · VBAC',
 'Puntúa los hallazgos al ingreso desde las 37 semanas con cesárea segmentaria transversa previa. Un mayor puntaje se asocia a más partos vaginales.',
 [edadMaterna,opcion('partos',antecedente,['Ninguno','Solo antes de la primera cesárea','Solo después de la primera cesárea','Antes y después de la primera cesárea']),
 opcion('causa','Motivo de la primera cesárea',['Falta de progresión','Otro']),
 n('borramiento','Borramiento al ingreso','%',0,100),n('dilatacion','Dilatación al ingreso','cm',0,10)],
 ({anios,partos,causa,borramiento,dilatacion})=>v((anios<40?2:0)+[0,1,2,4][partos]+causa+(borramiento>75?2:borramiento>=25?1:0)+Number(dilatacion>=4),'de 10',0,'Puntaje de Flamm'),
 'Edad menor de 40 años suma 2. Parto vaginal solo antes suma 1, solo después 2 y en ambos periodos 4. Otro motivo suma 1. Borramiento del 25 al 75 % suma 1 y superior al 75 % suma 2. Dilatación desde 4 cm suma 1.',
 'Modelo de 1997. Requiere examen cervical. '+cautela,'flamm flammTabla',[25,0,0,35,3],3);

alta('figo-ovario','Estadio del cáncer de ovario y de trompa de Falopio','FIGO 2014',
 'Clasifica la extensión anatómica tras completar la estadificación. Selecciona el hallazgo de mayor extensión en cada campo.',
 [opcion('local','Hallazgo local o pélvico de mayor estadio',[
 'Un ovario o trompa, cápsula íntegra, superficie y citología negativas',
 'Ambos ovarios o trompas, cápsulas íntegras, superficies y citología negativas',
 'Derrame quirúrgico','Rotura previa a cirugía o tumor superficial','Células malignas en ascitis o lavado peritoneal',
 'Extensión o implantes en útero, trompas u ovarios','Extensión a otros tejidos intraperitoneales pélvicos']),
 opcion('nodos','Metástasis en ganglios retroperitoneales, con confirmación citológica o histológica',['Ausente','Hasta 10 mm','Mayor de 10 mm']),
 opcion('peritoneo','Extensión peritoneal extrapélvica',['Ausente','Microscópica','Visible hasta 2 cm sin extensión capsular hepática o esplénica','Mayor de 2 cm o extensión a cápsula hepática o esplénica sin invasión del parénquima']),
 opcion('distancia','Metástasis distante',['Ausente','Derrame pleural con citología positiva','Metástasis parenquimatosa o extraabdominal, incluidos ganglios inguinales'])],
 ({local,nodos,peritoneo,distancia})=>v([null,'IVA','IVB'][distancia]||[null,'IIIA2','IIIB','IIIC'][peritoneo]||[null,'IIIA1(i)','IIIA1(ii)'][nodos]||['IA','IB','IC1','IC2','IC3','IIA','IIB'][local],'',0,'Estadio FIGO'),
 'Predomina la diseminación distante, seguida de la peritoneal extrapélvica, la ganglionar retroperitoneal y la extensión locorregional.',
 'No clasificar como ausente un hallazgo desconocido. Correlacionar con cirugía e histopatología. Esta ficha excluye el primario peritoneal.','figoOvario',[0,1,2,0],'IIIB');

const pediatria=grupo('Pediatría');
pediatria('recambio-neonatal','Volumen de recambio parcial por policitemia neonatal','PET',
 'Verifica el volumen teórico en neonatos desde 34 semanas con indicación ya establecida por neonatología.',
 [n('semanas','Edad gestacional al nacer','semanas completas',34,44,true),n('kg','Peso','kg',0.5,7),n('h','Hematocrito venoso inicial','%',65,90)],
 ({h,kg})=>{
   exigir(h>65,'Se requiere hematocrito venoso superior al 65 %.','h');
   const ml=90*(h-50)/h;
   const salida=[v(ml*kg,'mL',1,'Volumen teórico'),v(ml,'mL/kg',1,'Por kilogramo')];
   if(ml<20||ml>40)salida.push(v('Fuera del intervalo habitual a término de 20 a 40 mL/kg. Revisa datos y cálculo.'));
   return salida;
 },'Consenso de UCSF. Volemia de 90 mL/kg × peso × (hematocrito venoso inicial − 50) / hematocrito venoso inicial. Meta del protocolo del 50 %.',
 'No usar hematocrito capilar. El resultado no indica realizar el procedimiento. UCSF desaconseja el recambio en asintomáticos con hematocrito ≤75 %. Exige supervisión neonatal y doble verificación.','recambio',[38,3,75],90);
pediatria('fiebre-lactante','Riesgo de infección bacteriana grave en lactantes febriles','PECARN 2019',
 'Regla original en lactantes de 8 a 60 días con fiebre rectal ≥38 °C en las últimas 24 horas, buen aspecto y previamente sanos.',
 [n('dias','Edad','días',8,60,true),opcion('elegible','A término, buen aspecto, sin comorbilidad relevante, infección focal, antibióticos recientes ni curso neonatal complicado',['No o incierto','Sí']),
 opcion('orina','Uroanálisis',['Negativo para esterasa, nitritos y piuria (≤5 leucocitos por campo de alto poder)','Positivo para alguno']),
 n('ran','Neutrófilos absolutos','células/µL',0,100000,true),n('pct','Procalcitonina','ng/mL',0,1000)],
 ({dias,elegible,orina,ran,pct})=>{
   exigir(elegible===1,'No aplicar esta regla. Requiere evaluación individual.','elegible');
   const baja=!orina&&ran<=4090&&pct<=1.71;
   return [v(baja?'Cumple criterios de bajo riesgo en la regla original':'No cumple criterios de bajo riesgo'),
   v(dias<=28?'Hasta 28 días. Aplicar protocolo neonatal urgente independientemente del resultado.':'Seguir protocolo por edad. El resultado aislado no permite el alta.')];
 },'Para infección urinaria, bacteriemia o meningitis bacteriana. Requiere orina negativa, neutrófilos ≤4090/µL y procalcitonina ≤1,71 ng/mL.',
 'Toda fiebre en este grupo exige evaluación urgente. No excluye infección ni sustituye cultivos. No intercambiar con umbrales de otras versiones o guías.','fiebrePecarn fiebreAAP',[40,1,0,4100,0.3],'No cumple criterios de bajo riesgo');
