import {grupo, valor as v, numero as n, opcion as o, binario as b, edad, sexo, fc, fr, pas, pad, presion, puntos, exigir} from './motor.js';

const alta=grupo('Urgencias');
const neuro=grupo('Neurología');
const cardio=grupo('Cardiología');
const resp=grupo('Neumología');
const gine=grupo('Ginecología y obstetricia');
const pediatria=grupo('Pediatría');
const suma = (...valores)=>valores.reduce((s,x)=>s+Number(x),0);
const temp=n('temp','Temperatura','°C',20,46);
const mental=b('mental','Alteración del estado mental');
const glas=n('glas','Puntuación de Glasgow evaluable','puntos',3,15,true);
const sat=n('sat','Saturación de oxígeno','%',1,100);
const alerta='Valora siempre la exploración, la evolución y el protocolo local. El puntaje aislado no decide la conducta.';
alta('qsofa','Riesgo de deterioro ante sospecha de infección','qSOFA',
  'Identifica señales de mal pronóstico en adultos con posible infección fuera de cuidados intensivos.',
  [fr,pas,mental],d=>puntos(suma(d.fr>=22,d.pas<=100,d.mental),3),
  'Un punto por frecuencia respiratoria ≥22, sistólica ≤100 mmHg o alteración mental.',
  'No diagnostica ni descarta sepsis. No utilizar como único método de detección.','bp ssi',[22,100,0],2);
alta('sirs','Respuesta inflamatoria sistémica','SIRS',
  'Cuenta los criterios inflamatorios clásicos en adultos con una causa infecciosa o no infecciosa.',
  [temp,fc,fr,n('co','Presión arterial de dióxido de carbono','mmHg',1,250),n('gb','Leucocitos','células/µL',0,1000000,true),n('bandas','Formas inmaduras','%',0,100)],
  d=>puntos(suma(d.temp>38||d.temp<36,d.fc>90,d.fr>20||d.co<32,d.gb>12000||d.gb<4000||d.bandas>10),4),
  'Un punto por grupo alterado. Temperatura fuera de 36–38 °C, pulso >90, respiraciones >20 o CO₂ <32, leucocitos fuera de 4000–12000 o formas inmaduras >10 %.',
  'Criterios históricos e inespecíficos. No equivalen a la definición actual de sepsis.','sirs',[38,91,21,31,4000,10],2);
alta('transfusion','Probabilidad de transfusión masiva en trauma','ABC',
  'Cuenta marcadores de sangrado grave en la evaluación inicial de traumatismos en adultos.',
  [pas,fc,b('pen','Trauma penetrante'),b('fast','Ecografía de trauma positiva para líquido libre')],
  d=>puntos(suma(d.pas<=90,d.fc>=120,d.pen,d.fast),4),
  'Un punto por mecanismo penetrante, ecografía positiva, presión sistólica ≤90 o frecuencia cardiaca ≥120.',
  'La ausencia de criterios no excluye hemorragia grave. No retrases el protocolo de trauma por obtener la puntuación.','tra',[90,120,1,0],3);
const confusion=b('conf','Confusión reciente o prueba mental abreviada de 8 o menos sobre 10');
const neumonia=[edad,confusion,fr,pas,pad];
function crb(d){
  presion(d);
  return suma(d.edad>=65,d.conf,d.fr>=30,d.pas<90||d.pad<=60);
}
const crbMetodo='Un punto por confusión, frecuencia respiratoria ≥30, sistólica <90 o diastólica ≤60 y edad ≥65. Las dos presiones suman un solo criterio.';
resp('crb','Gravedad de la neumonía en atención primaria','CRB-65',
  'Estratifica a adultos con neumonía adquirida en la comunidad cuando no se dispone de urea.',
  neumonia,d=>puntos(crb(d),4),crbMetodo,alerta,'cura',[65,0,30,89,55],3);
resp('curb','Gravedad de la neumonía en el hospital','CURB-65',
  'Estima gravedad en adultos con neumonía adquirida en la comunidad y urea disponible.',
  [...neumonia,n('u','Urea sanguínea','mmol/L',0,300)],d=>puntos(crb(d)+Number(d.u>7),5),
  crbMetodo+' Se añade un punto por urea >7 mmol/L.',
  'El campo de urea requiere mmol/L. No introduzcas nitrógeno ureico en mg/dL. '+alerta,'ni',[65,0,30,89,60,7.1],4);
const hemoptisis=b('hem','Hemoptisis');
const previo=b('prev','Antecedente confirmado de trombosis venosa profunda o embolia pulmonar');
const cancer=b('ca','Cáncer en tratamiento, tratado en los últimos 6 meses o en cuidados paliativos');
const sospecha='Solo estima probabilidad antes de las pruebas. No confirma ni excluye tromboembolismo. No extrapolar al embarazo.';
alta('wells-trombosis','Probabilidad de trombosis venosa profunda','Wells · TVP',
  'Estima la probabilidad clínica ante sospecha de trombosis de miembro inferior en adultos.',
  [cancer,b('par','Paresia, parálisis o inmovilización reciente de pierna con yeso'),
    b('cx','Encamamiento ≥3 días o cirugía mayor con anestesia general o regional en las últimas 12 semanas'),
    b('dol','Dolor localizado a lo largo del sistema venoso profundo'),b('leg','Hinchazón de toda la pierna'),
    b('calf','Pantorrilla ≥3 cm mayor que la contralateral a 10 cm bajo la tuberosidad tibial'),
    b('ed','Edema con fóvea limitado a la pierna sintomática'),b('ven','Venas superficiales colaterales no varicosas'),
    b('tvp','Trombosis venosa profunda documentada previamente'),b('alt','Otra explicación al menos tan probable como la trombosis')],
  d=>{const s=suma(d.ca,d.par,d.cx,d.dol,d.leg,d.calf,d.ed,d.ven,d.tvp)-2*d.alt;
    return [v(s,'puntos',0),v(s>=2?'Probable':'Poco probable','',0,'Categoría de Wells')]},
  'Se añade un punto por cada uno de los primeros nueve hallazgos y se restan dos por diagnóstico alternativo. Probable desde 2 puntos.',sospecha,'vte cl',
  [0,0,0,1,1,1,0,0,0,1],1);
alta('wells-embolia','Probabilidad de embolia pulmonar','Wells · TEP',
  'Clasifica la probabilidad clínica de embolia pulmonar en adultos estables con síntomas compatibles.',
  [b('tvp','Signos de trombosis venosa profunda con hinchazón y dolor a la palpación profunda'),
    b('alt','Otras explicaciones menos probables que la embolia'),fc,
    b('cir','Inmovilización de más de 3 días o cirugía en las últimas 4 semanas'),previo,hemoptisis,cancer],
  d=>{const s=3*(d.tvp+d.alt)+1.5*suma(d.fc>100,d.cir,d.prev)+d.hem+d.ca;
    return [v(s,'puntos',1),v(s>4?'Probable':'Poco probable','',0,'Categoría de Wells')]},
  'Versión NICE de dos niveles. Tres por cada criterio clínico inicial. Pulso >100, inmovilización o cirugía y antecedente suman 1,5 cada uno. Hemoptisis y cáncer suman 1 cada uno. Probable si supera 4.',sospecha,'vte2 perc',
  [1,0,101,0,0,0,0],4.5);
alta('perc','Criterios de exclusión de embolia pulmonar','PERC',
  'Revisa los ocho criterios en adultos estables con sospecha clínica inicial muy baja de embolia pulmonar.',
  [o('baja','Probabilidad clínica previa muy baja',['No o sin establecer','Sí, evaluada clínicamente']),
   edad,fc,{...sat,nombre:'Saturación al aire ambiente'},b('uni','Edema unilateral de pierna'),hemoptisis,
   b('cir','Cirugía o trauma con anestesia general en las últimas 4 semanas'),previo,b('hor','Uso de estrógenos exógenos')],
  d=>{exigir(d.baja===1,'La regla exige probabilidad clínica previa muy baja.','baja');
    const s=suma(d.edad>=50,d.fc>=100,d.sat<95,d.uni,d.hem,d.cir,d.prev,d.hor);
    return [v(s,'de 8',0,'Criterios positivos'),v(s?'No cumple la regla de exclusión':'Ningún criterio positivo','',0,'Lectura')]},
  'Cada criterio suma uno. Edad ≥50, pulso ≥100 y saturación <95 % son positivos. La regla solo es negativa con cero criterios.',
  'No usar en embarazo ni como prueba aislada. Considera las limitaciones de la oximetría en altura.','perc vte2',[1,49,99,95,0,0,0,0,0],0);
const neoplasia=b('neop','Antecedente de cáncer');
const falla=b('ic','Insuficiencia cardiaca crónica');
const pulmon=b('pul','Enfermedad pulmonar crónica');
const embolia='Solo en embolia pulmonar confirmada. No determina por sí solo tratamiento ni egreso.';
resp('spesi','Gravedad simplificada de la embolia pulmonar','sPESI',
  'Estima el pronóstico inicial en adultos con embolia pulmonar ya confirmada.',
  [edad,neoplasia,falla,pulmon,fc,pas,sat],d=>puntos(suma(d.edad>80,d.neop,d.ic||d.pul,d.fc>=110,d.pas<100,d.sat<90),6),
  'Un punto por edad >80, cáncer, enfermedad cardiopulmonar crónica, frecuencia ≥110, sistólica <100 y saturación <90 %. Las comorbilidades cardiaca y pulmonar juntas valen un punto.',
  embolia,'apes',[81,0,1,1,110,100,90],3);
resp('pesi','Gravedad de la embolia pulmonar','PESI',
  'Resume factores pronósticos a 30 días en adultos con embolia pulmonar confirmada.',
  [edad,sexo,neoplasia,falla,pulmon,fc,pas,fr,temp,mental,sat],
  d=>{const x=d.edad+10*(!d.sexo+d.ic+d.pul)+30*suma(d.neop,d.pas<100)+20*suma(d.fc>=110,d.fr>=30,d.temp<36,d.sat<90)+60*d.mental;
    return [v(x,'puntos',0),v(x<=65?'I':x<=85?'II':x<=105?'III':x<=125?'IV':'V','',0,'Clase')]},
  'Edad +10 por sexo masculino, falla cardiaca y enfermedad pulmonar cada uno. Se añaden 30 por cáncer y por sistólica <100, 20 por cada signo entre pulso ≥110, respiración ≥30, temperatura <36 y saturación <90 %, y 60 por alteración mental.',
  embolia,'pes apes sep',[50,0,0,0,0,110,100,30,36,0,90],100);
const vascular=[edad,b('ic','Insuficiencia cardiaca clínica o disfunción sistólica ventricular izquierda documentada'),
  b('hta','Hipertensión arterial diagnosticada o tratada'),b('dm','Diabetes mellitus'),
  b('ac','Ictus, ataque isquémico transitorio o embolia arterial previos'),
  b('vas','Enfermedad vascular coronaria o arterial periférica establecida')];
const riesgo=d=>suma(d.edad>=75?2:d.edad>=65?1:0,d.ic,d.hta,d.dm,2*d.ac,d.vas);
const met='Dos puntos por ictus o embolia previa y dos por edad ≥75. Entre 65 y 74 años se suma uno. Cada otra condición suma uno.';
const noAnt='No prescribe anticoagulación. Confirma las definiciones y el instrumento recomendado en tu guía.';
cardio('cha-va','Riesgo de embolia en fibrilación auricular','CHA₂DS₂-VA',
  'Pondera factores de riesgo tromboembólico en adultos con fibrilación auricular sin puntuar el sexo.',
  vascular,d=>puntos(riesgo(d),8),met,noAnt,'cha',[75,0,1,0,1,0],5);
cardio('cha-vasc','Riesgo de embolia con categoría de sexo','CHA₂DS₂-VASc',
  'Reproduce la escala clásica en fibrilación auricular cuando el protocolo incluye el sexo.',
  [...vascular,sexo],d=>puntos(riesgo(d)+d.sexo,9),met+' Se añade un punto por sexo femenino.',
  'El sexo femenino aislado es modificador del riesgo. '+noAnt,'ad cha',[74,0,1,0,1,0,1],5);
neuro('glasgow','Escala de coma de Glasgow','GCS',
  'Documenta por separado la mejor respuesta ocular, verbal y motora en adultos.',
  [o('o','Apertura ocular',['No evaluable','Ausente','Con presión','Al hablarle','Espontánea']),
   o('v','Respuesta verbal',['No evaluable','Ausente','Sonidos','Palabras aisladas','Conversación confusa','Orientada']),
   o('m','Respuesta motora',['No evaluable','Ausente','Extensión','Flexión anormal','Retirada con flexión normal','Localiza el estímulo','Cumple órdenes'])],
  d=>[v(d.o&&d.v&&d.m?d.o+d.v+d.m:'Total no evaluable',d.o&&d.v&&d.m?'de 15':'',0),
    v('O'+(d.o||'NT')+' V'+(d.v||'NT')+' M'+(d.m||'NT'),'',0,'Componentes')],
  'Se suman ocular (1–4), verbal (1–5) y motora (1–6) solo si los tres componentes son evaluables.',
  'Registra sedación, intubación u otros impedimentos. NT indica un componente no evaluable.','gcs2 had',[4,5,6],15);
neuro('glasgow-pupilas','Glasgow con reactividad pupilar','GCS-P',
  'Complementa la puntuación de Glasgow en el traumatismo craneoencefálico con pupilas evaluables.',
  [glas,n('p','Pupilas sin respuesta a la luz','pupilas',0,2,true)],d=>puntos(d.glas-d.p,15),
  'Glasgow total menos el número de pupilas no reactivas.',
  'Requiere examen ocular válido. Conserva la valoración detallada de los componentes.','gcp2',[8,2],6);
neuro('volumen-hematoma','Volumen de hemorragia intracerebral','ABC/2',
  'Aproxima el volumen del hematoma en tomografía con tres dimensiones en centímetros.',
  [n('a','Diámetro máximo en el corte mayor','cm',0.01,30),n('b','Diámetro perpendicular en el mismo corte','cm',0.01,30),
   n('c','Extensión craneocaudal efectiva','cm',0.01,30)],
  d=>v(d.a*d.b*d.c/2,'mL'),'A × B × C / 2. C se obtiene de la extensión en cortes y su espesor, convertida a centímetros.',
  'La geometría elipsoidal puede ser inexacta en hematomas irregulares o múltiples.','abc',[4,3,5],30);
neuro('hemorragia','Gravedad de la hemorragia intracerebral','ICH',
  'Estandariza la descripción inicial de hemorragia intracerebral espontánea en adultos.',
  [edad,glas,n('vol','Volumen del hematoma','mL',0.01,1500),b('infra','Origen infratentorial'),b('vent','Sangrado intraventricular')],
  d=>puntos(suma(d.edad>=80,d.glas<5?2:d.glas<=12?1:0,d.vol>=30,d.infra,d.vent),6),
  'Glasgow 3–4 suma dos y 5–12 suma uno. Se añade uno por edad ≥80, volumen ≥30 mL, origen infratentorial y extensión ventricular.',
  'Nunca uses el puntaje como única base para pronóstico individual, limitación terapéutica o retiro de soporte.','ich2 eq',[80,4,30,1,1],6);
neuro('abcd','Puntuación histórica tras isquemia cerebral transitoria','ABCD²',
  'Permite revisar registros históricos de ataque isquémico transitorio con la escala clásica.',
  [edad,pas,pad,o('clin','Manifestación principal',['Otra','Trastorno del habla sin debilidad','Debilidad unilateral']),
   n('min','Duración de los síntomas','min',0,1440),b('dm','Diabetes mellitus')],
  d=>{presion(d);return puntos(suma(d.edad>=60,d.pas>=140||d.pad>=90,d.clin,d.min>=60?2:d.min>=10?1:0,d.dm),7)},
  'Un punto por edad ≥60, presión ≥140 sistólica o ≥90 diastólica, y diabetes. Debilidad y duración ≥60 min suman dos por criterio. Habla aislada y duración de 10 a menos de 60 min suman uno por criterio.',
  'NICE desaconseja usar ABCD² para predecir un ictus o priorizar la remisión. Toda sospecha requiere valoración urgente.','abcdi abcdw',[60,140,85,2,60,1],7);
const infeccion=grupo('Medicina familiar');
const garganta=[b('t','Antecedente de temperatura superior a 38 °C'),b('tos','Ausencia de tos'),b('gang','Ganglios cervicales anteriores dolorosos'),b('am','Exudado o aumento de tamaño de las amígdalas')];
const strep='No confirma infección ni indica por sí sola antibióticos. Revisa edad, pruebas disponibles y guía local.';
infeccion('mcisaac','Probabilidad de faringitis estreptocócica por edad','Centor modificado · McIsaac',
  'Estima la sospecha de faringitis por estreptococo en pacientes desde los tres años.',
  [n('edad','Edad cumplida','años',3,120,true),...garganta],
  d=>v(d.t+d.tos+d.gang+d.am+(d.edad<15?1:d.edad>=45?-1:0),'puntos',0),
  'Cada hallazgo suma uno. De 3 a 14 años se suma uno y a partir de 45 se resta uno.',strep,'mto',[12,1,1,1,1],5);
infeccion('feverpain','Evaluación de dolor de garganta agudo','FeverPAIN',
  'Estima la probabilidad de aislar estreptococo en una consulta por faringoamigdalitis.',
  [b('f','Fiebre durante las últimas 24 horas'),b('p','Pus en amígdalas'),b('a','Consulta en los primeros tres días del cuadro'),
   b('i','Inflamación marcada de las amígdalas'),b('n','Ausencia tanto de tos como de coriza')],
  d=>puntos(suma(...Object.values(d)),5),'Un punto por cada respuesta afirmativa.',strep,'centor',[1,0,1,0,1],3);
gine('bishop','Madurez del cuello uterino antes de la inducción','Bishop',
  'Describe las condiciones cervicales y el descenso de la presentación antes de inducir el parto.',
  [o('d','Dilatación',['Cerrado','1–2 cm','3–4 cm','5–6 cm']),
   o('e','Borramiento',['0–30 %','40–50 %','60–70 %','80 % o más']),
   o('s','Estación respecto a las espinas ciáticas',['−3','−2','−1 o 0','+1 o +2']),
   o('c','Consistencia cervical',['Firme','Intermedia','Blanda']),
   o('p','Posición cervical',['Posterior','Media','Anterior'])],
  d=>puntos(suma(...Object.values(d)),13),
  'Dilatación, borramiento y estación valen 0 a 3 cada uno. Consistencia y posición valen 0 a 2 cada una según el orden de las opciones.',
  'Versión clásica. No equivale al Bishop modificado ni establece indicación para inducir.','bi2 bsh',[2,2,2,2,2],10);
pediatria('apgar','Adaptación del recién nacido al nacimiento','Apgar',
  'Documenta por separado el estado neonatal al minuto o a los cinco minutos del nacimiento.',
  [o('min','Momento de la valoración',['1 minuto','5 minutos']),o('col','Coloración',['Palidez o cianosis generalizada','Tronco rosado y extremidades azules','Completamente rosado']),
   o('pul','Frecuencia cardiaca',['Ausente','Menos de 100 por minuto','100 o más por minuto']),
   o('ref','Respuesta al estímulo',['Ninguna','Gesto facial','Tos, estornudo o retirada activa']),
   o('tono','Tono muscular',['Flacidez','Flexión parcial','Movimientos activos']),
   o('res','Esfuerzo respiratorio',['Ausente','Irregular o débil','Respiración vigorosa con llanto'])],
  d=>v(d.col+d.pul+d.ref+d.tono+d.res,'de 10',0,d.min?'A los 5 minutos':'Al minuto'),
  'Los cinco signos aportan de 0 a 2 puntos cada uno. El momento de la valoración no suma puntos.',
  'No esperes el puntaje para iniciar reanimación. La evaluación del color tiene limitaciones y el total no predice el pronóstico individual.','apgar apc',[0,1,2,2,2,2],9);
