import { grupo, valor as v, numero as n, fc, fr, pas, pad, presion, sexo, edad, peso, talla, hb, opcion, exigir } from './motor.js';

const alta=grupo('Cardiología');
const uso='Una medición aislada no define perfusión ni indica tratamiento. Revisa ritmo y calidad de la toma.';
alta('presion-media','Presión arterial media','PAM · MAP',
  'Estima la presión media y la presión de pulso a partir de una toma de presión arterial.',
  [pas,pad],d=>[v(presion(d),'mmHg',1,'Media estimada'),v(d.pas-d.pad,'mmHg',1,'Presión de pulso')],
  'Presión de pulso = sistólica − diastólica. Media aproximada = diastólica + presión de pulso/3.',
  'La aproximación pierde precisión con frecuencias extremas o ritmo irregular.','map',[120,75],90);
alta('choque','Índice de choque','IC · SI',
  'Relaciona el pulso y la presión sistólica durante la evaluación hemodinámica inicial.',
  [fc,pas],d=>v(d.fc/d.pas),'Frecuencia cardiaca / presión sistólica.',
  uso+' Los fármacos que frenan la frecuencia pueden enmascarar alteraciones.','shock si',[90,120],0.75);
alta('choque-modificado','Índice de choque modificado','MSI',
  'Compara la frecuencia cardiaca con la presión media estimada en un adulto.',
  [fc,pas,pad],d=>v(d.fc/presion(d)),'Frecuencia cardiaca / presión arterial media estimada.',uso,'si map',[90,120,75],1);
alta('choque-edad','Índice de choque ajustado por edad','Age SI',
  'Incorpora la edad del adulto al índice de choque convencional.',
  [edad,fc,pas],d=>v(d.edad*d.fc/d.pas),'Edad × frecuencia cardiaca / presión sistólica.',uso,'si',[60,90,120],45);
alta('qt','Intervalo de repolarización corregido por frecuencia','QTc',
  'Compara cuatro correcciones del intervalo QT en un electrocardiograma de ritmo regular.',
  [n('qt','Intervalo QT medido','ms',50,1000),n('rr','Intervalo entre ondas R','ms',180,4000)],
  ({qt,rr})=>{
    const s=rr/1000;
    return [v(qt/Math.sqrt(s),'ms',0,'Bazett'),v(qt/Math.cbrt(s),'ms',0,'Fridericia'),
      v(qt+154*(1-s),'ms',0,'Framingham'),v(qt+1.75*(60/s-60),'ms',0,'Hodges')];
  },'Con RR en segundos y QT en milisegundos se divide QT por √RR o ∛RR. Framingham suma 154 × (1 − RR) y Hodges suma 1,75 × (frecuencia − 60).',
  'Comprueba la medición manual. La frecuencia extrema, el ritmo irregular y el complejo ventricular ancho requieren valoración específica.',
  'qtbest qtc:2',[400,640],500);
alta('duke','Puntuación de esfuerzo en banda según Duke','DTS',
  'Resume el tiempo de ejercicio, la desviación del segmento ST y la angina en una ergometría.',
  [n('min','Duración del protocolo de Bruce','min',0,60),n('st','Desviación máxima absoluta del ST','mm',0,20),
    opcion('ang','Angina con el ejercicio',['Ausente','Presente sin limitar el ejercicio','Limitante'])],
  d=>v(d.min-5*d.st-4*d.ang,'puntos',1),'Minutos − 5 × desviación en mm − 4 × índice de angina (0, 1 o 2).',
  'Solo para pruebas interpretables y protocolo de Bruce. No extrapolar la duración de otros protocolos.','duke:1',[9,1,1],0);
alta('volemia','Volumen sanguíneo estimado','Nadler',
  'Estima el volumen de sangre circulante en adultos a partir de estatura, peso y sexo.',
  [sexo,peso,talla],d=>v(d.sexo?0.3561*(d.talla/100)**3+0.03308*d.peso+0.1833:0.3669*(d.talla/100)**3+0.03219*d.peso+0.6041,'L'),
  'Con estatura en metros, hombres 0,3669 × talla³ + 0,03219 × peso + 0,6041. Mujeres 0,3561 × talla³ + 0,03308 × peso + 0,1833.',
  'No mide pérdida aguda ni necesidad de transfusión. Evita extrapolar a gestación o composición corporal extrema.','bl',[0,80,200],6.1145);
const gc=n('gc','Gasto cardiaco','L/min',0.05,50);
const sc=n('sc','Superficie corporal','m²',0.1,5);
const media=n('pam','Presión arterial media','mmHg',1,300);
const pvc=n('pvc','Presión venosa central','mmHg',-20,100);
const ad=n('ad','Presión media en aurícula derecha','mmHg',0.1,100);
const cap=n('cap','Presión de enclavamiento pulmonar','mmHg',-10,100);
const pap=n('pap','Presión pulmonar media','mmHg',1,200);
const hemo='Usa mediciones contemporáneas y verifica la calibración, las unidades y el método hemodinámico.';
alta('indice-cardiaco','Índice cardiaco','IC · CI','Normaliza el gasto cardiaco medido por la superficie corporal.',
  [gc,sc],d=>v(d.gc/d.sc,'L/min/m²'),'Gasto cardiaco / superficie corporal.',hemo,'cpo',[5,2],2.5);
alta('sistolico','Volumen sistólico','VS · SV','Estima el volumen expulsado por latido a partir del gasto y la frecuencia.',
  [gc,fc],d=>v(1000*d.gc/d.fc,'mL/latido',1),'1000 × gasto cardiaco en L/min / frecuencia cardiaca.',hemo,'cpo',[6,75],80);
alta('indice-sistolico','Índice de volumen sistólico','IVS · SVi','Ajusta el volumen por latido a la superficie corporal.',
  [gc,fc,sc],d=>v(1000*d.gc/d.fc/d.sc,'mL/latido/m²',1),'1000 × gasto cardiaco / (frecuencia × superficie corporal).',hemo,'cpo',[6,75,2],40);
alta('gasto','Gasto cardiaco por volumen sistólico','GC · CO',
  'Convierte el volumen expulsado por latido en flujo sanguíneo por minuto.',
  [n('vs','Volumen sistólico','mL',0.1,500),fc],d=>v(d.vs*d.fc/1000,'L/min'),
  'Volumen sistólico × frecuencia cardiaca / 1000.',hemo,'cpo',[80,75],6);
alta('fick','Gasto cardiaco por el principio de Fick','',
  'Calcula el gasto si se midieron consumo de oxígeno y contenidos arterial y venoso mixto.',
  [n('cons','Consumo de oxígeno medido','mL/min',1,6000),n('ca','Contenido arterial de oxígeno','mL/dL',0.1,50),n('cv','Contenido venoso mixto de oxígeno','mL/dL',0,50)],
  d=>{exigir(d.ca>d.cv,'El contenido arterial debe superar al venoso mixto.','cv');return v(d.cons/(10*(d.ca-d.cv)),'L/min')},
  'Consumo de oxígeno / [10 × (contenido arterial − contenido venoso mixto)].',
  'Requiere estado estable. Introduce contenidos, no porcentajes de saturación. Los cortocircuitos alteran la interpretación.','fick content',[250,20,15],5);
alta('potencia','Potencia cardiaca','CPO',
  'Combina presión arterial media y gasto cardiaco para describir la función de bomba.',
  [media,gc],d=>v(d.pam*d.gc/451,'W'),'Presión arterial media × gasto cardiaco / 451.',
  'Versión convencional sin restar presión auricular derecha. '+hemo,'pot:4',[90.2,5],1);
alta('resistencia-sistemica','Resistencia vascular sistémica','RVS · SVR',
  'Relaciona el gradiente de presión sistémica con el gasto cardiaco.',
  [media,pvc,gc],d=>{exigir(d.pam>d.pvc,'Verifica el gradiente de presión sistémica.','pvc');return v(80*(d.pam-d.pvc)/d.gc,'din·s/cm⁵',1)},
  '80 × (presión arterial media − presión venosa central) / gasto cardiaco.',hemo,'cpo',[90,10,5],1280);
alta('resistencia-pulmonar','Resistencia vascular pulmonar','RVP · PVR',
  'Evalúa la carga vascular pulmonar con datos del cateterismo derecho.',
  [pap,cap,gc],d=>{
    exigir(d.pap>d.cap,'Verifica las presiones de la circulación pulmonar.','cap');
    return [v((d.pap-d.cap)/d.gc,'unidades Wood'),v(d.pap-d.cap,'mmHg',1,'Gradiente transpulmonar')];
  },'Diferencia entre presión pulmonar media y de enclavamiento dividida por el gasto cardiaco.',
  hemo+' Supone que el gasto representa el flujo pulmonar.','pvr:4',[30,10,5],4);
alta('pulsatilidad','Índice de pulsatilidad de la arteria pulmonar','PAPi',
  'Relaciona la presión de pulso pulmonar con la presión de llenado derecha.',
  [n('s','Presión pulmonar sistólica','mmHg',1,250),n('d','Presión pulmonar diastólica','mmHg',0,180),ad],
  d=>{exigir(d.s>d.d,'La sistólica debe superar a la diastólica.','s');return v((d.s-d.d)/d.ad)},
  '(Presión pulmonar sistólica − diastólica) / presión media en aurícula derecha.',
  'La resistencia pulmonar y la precarga influyen en el índice. Evita interpretar denominadores cercanos a cero.','epis',[40,20,8],2.5);

const resp=grupo('Neumología');
const fio=n('fio','Oxígeno inspirado','%',21,100);
const pa=n('pa','Presión arterial de oxígeno','mmHg',1,800);
const sat=n('sat','Saturación por pulsioximetría','%',1,100);
const via=n('via','Presión media de la vía aérea','cmH₂O',0.1,100);
const vt=n('vt','Volumen corriente espirado','mL',1,3000);
const meseta=n('meseta','Presión meseta','cmH₂O',0.1,120);
const peep=n('peep','Presión total al final de la espiración','cmH₂O',0,90);
const cuidado='Usa valores simultáneos. Considera altitud, soporte ventilatorio y precisión de la fracción inspirada.';
const pulso='La oximetría puede ser inexacta con hipoperfusión. La saturación alta pierde sensibilidad para reflejar la presión de oxígeno.';
resp('pafi','Relación de oxigenación arterial','PaO₂/FiO₂ · PaFi','Evalúa el intercambio gaseoso con una gasometría arterial y oxígeno inspirado conocido.',
  [pa,fio],d=>v(100*d.pa/d.fio,'mmHg',1),'Presión arterial de oxígeno / fracción inspirada expresada de 0 a 1.',cuidado,'o2',[80,40],200);
resp('safi','Relación de saturación y oxígeno inspirado','SpO₂/FiO₂ · SaFi',
  'Estima la oxigenación relativa sin muestra arterial cuando la saturación no supera el 97 %.',
  [{...sat,max:97},fio],d=>v(100*d.sat/d.fio,'',1),'Saturación porcentual / fracción inspirada de oxígeno.',pulso,'oxygen',[96,40],240);
resp('rox','Índice de respuesta al oxígeno de alto flujo','ROX',
  'Sigue la evolución de adultos con neumonía e hipoxemia tratados con cánula nasal de alto flujo.',
  [sat,fio,fr],d=>v(100*d.sat/d.fio/d.fr),'Saturación porcentual / fracción inspirada / frecuencia respiratoria.',
  'Valora la tendencia y las horas desde el inicio. No uses el índice aislado para posponer una intervención.','rox',[96,50,24],8);
resp('oxigenacion','Índice de oxigenación en ventilación mecánica','IO · OI',
  'Incorpora la presión media de la vía aérea al evaluar la hipoxemia durante ventilación invasiva.',
  [via,fio,pa],d=>v(d.via*d.fio/d.pa),'Presión media de la vía aérea × porcentaje de oxígeno inspirado / presión arterial de oxígeno.',cuidado,'o2',[12,50,75],8);
resp('oxigenacion-saturacion','Índice de saturación de oxígeno','OSI',
  'Valora oxigenación y presión de soporte cuando se utiliza oximetría en lugar de gasometría.',
  [via,fio,{...sat,max:97}],d=>v(d.via*d.fio/d.sat),'Presión media de la vía aérea × porcentaje de oxígeno inspirado / saturación porcentual.',pulso,'o2 oxygen',[12,50,96],6.25);
resp('gradiente','Gradiente alveoloarterial de oxígeno','A-a O₂',
  'Estudia la hipoxemia considerando la presión barométrica del lugar de la toma.',
  [pa,n('co','Presión arterial de dióxido de carbono','mmHg',1,250),fio,n('bar','Presión barométrica local','mmHg',300,850)],
  d=>{
    const alveolar=d.fio/100*(d.bar-47)-d.co/0.8;
    exigir(alveolar>0,'Comprueba gases, presión local y oxígeno inspirado.');
    return [v(alveolar-d.pa,'mmHg',1,'Gradiente'),v(alveolar,'mmHg',1,'Presión alveolar estimada')];
  },'Ecuación simplificada. Fracción inspirada × (presión local − 47) − presión arterial de CO₂/0,8. Se resta la presión arterial de oxígeno.',
  'Supone 37 °C, cociente respiratorio de 0,8 y estado estable. Menor precisión con oxígeno inspirado alto. No uses la presión al nivel del mar en altura.','gas gas:1',[80,40,21,760],19.73);
const art=[hb,n('s','Saturación arterial de oxígeno','%',1,100),pa];
const contenido=d=>1.34*d.hb*d.s/100+0.003*d.pa;
resp('contenido-oxigeno','Contenido arterial de oxígeno','CaO₂',
  'Estima el oxígeno transportado por la hemoglobina y disuelto en plasma.',
  art,d=>v(contenido(d),'mL/dL'),'1,34 × hemoglobina × saturación arterial/100 + 0,003 × presión arterial de oxígeno.',
  'Usa saturación arterial de la muestra. Considera dishemoglobinas.','content',[15,100,100],20.4);
resp('aporte-oxigeno','Transporte sistémico de oxígeno','DO₂',
  'Estima el aporte de oxígeno a los tejidos con el gasto cardiaco y la gasometría.',
  [...art,gc],d=>v(contenido(d)*d.gc*10,'mL/min',1),'Contenido arterial en mL/dL × gasto cardiaco en L/min × 10.',
  'No cuantifica por sí mismo perfusión regional o consumo.','content',[15,100,100,5],1020);
resp('ventilacion','Ventilación por minuto','VE',
  'Calcula el volumen total de aire movilizado por minuto.',
  [vt,fr],d=>v(d.vt*d.fr/1000,'L/min'),'Volumen corriente × respiraciones por minuto / 1000.',
  'Incluye espacio muerto. No equivale a ventilación alveolar.','rs',[500,16],8);
resp('tobin','Índice de respiración rápida y superficial','RSBI · Tobin',
  'Describe el patrón respiratorio durante la evaluación de respiración espontánea.',
  [fr,vt],d=>v(1000*d.fr/d.vt,'resp/min/L',1),'Frecuencia respiratoria / volumen corriente en litros.',
  'Depende del soporte y del método de medición. No establece por sí solo la posibilidad de extubación.','rsbi',[24,400],60);
const delta=d=>{exigir(d.meseta>d.peep,'La presión meseta debe ser mayor que la presión al final de la espiración.','meseta');return d.meseta-d.peep};
const pasiva='Usa ventilación pasiva, pausa inspiratoria válida y presión positiva total, incluida la intrínseca.';
resp('distension','Presión de distensión pulmonar','ΔP · Driving pressure',
  'Calcula el cambio de presión estática durante una respiración en ventilación controlada.',
  [meseta,peep],d=>v(delta(d),'cmH₂O',1),'Presión meseta − presión positiva total al final de la espiración.',pasiva,'vent',[25,10],15);
resp('distensibilidad','Distensibilidad estática respiratoria','Cstat',
  'Relaciona el volumen corriente con la presión de distensión en ventilación mecánica.',
  [vt,meseta,peep],d=>v(d.vt/delta(d),'mL/cmH₂O',1),'Volumen corriente / (presión meseta − presión positiva total al final de la espiración).',pasiva,'vent',[450,25,10],30);
resp('peso-predicho','Peso predicho para ventilación','PBW · ARDSNet',
  'Expresa el volumen corriente observado por kilogramo de peso predicho en adultos.',
  [sexo,{...talla,min:120},vt],d=>{
    const p=(d.sexo?45.5:50)+0.91*(d.talla-152.4);
    return [v(p,'kg',1,'Peso predicho'),v(d.vt/p,'mL/kg',1,'Volumen corriente relativo')];
  },'Se suma 0,91 × (estatura en cm − 152,4) a 50 en hombres o 45,5 en mujeres.',
  'Usa estatura medida y volumen observado. No determina ajustes del ventilador.','bpb',[0,152.4,300],50);
resp('tabaco','Exposición acumulada al tabaco','Paquetes-año',
  'Cuantifica el consumo de cigarrillos a lo largo de un periodo con consumo estable.',
  [n('c','Cigarrillos por día','cigarrillos',0,300),n('a','Duración del consumo','años',0,110)],d=>v(d.c*d.a/20,'paquetes-año'),
  'Cigarrillos diarios / 20 × años. Si cambió el consumo, suma los resultados de cada periodo.',
  'No existe equivalencia directa para vapeadores, pipas o puros.','pyr:1 pack',[15,10],7.5);
resp('light','Clasificación del derrame pleural','Criterios de Light',
  'Diferencia un patrón exudativo de uno trasudativo con muestras de pleura y sangre.',
  [n('pp','Proteínas pleurales','g/dL',0,20),n('ps','Proteínas séricas','g/dL',0.1,20),
   n('lp','Deshidrogenasa láctica pleural','U/L',0,200000),n('ls','Deshidrogenasa láctica sérica','U/L',1,200000),
   n('lim','Límite superior normal de la enzima sérica','U/L',1,10000)],d=>{
     const total=Number(d.pp/d.ps>0.5)+Number(d.lp/d.ls>0.6)+Number(3*d.lp>2*d.lim);
     return [v(total,'de 3',0,'Criterios presentes'),v(total?'Exudativo':'Trasudativo','',0,'Patrón compatible')];
   },'Patrón exudativo si el cociente de proteínas supera 0,5, el de la enzima supera 0,6 o la enzima pleural supera dos tercios del límite sérico normal.',
   'Los diuréticos pueden modificar la clasificación. El patrón no identifica la causa.','li',[4,6,100,200,210],1);
