import { grupo, numero as n, valor as v, edad, peso, talla, sexo, glu, exigir } from './motor.js';

const alta=grupo('Nutrición y antropometría');
const adulto='Estimación en adultos. La composición corporal, el edema y la gestación pueden limitar su interpretación.';
const imc=d=>d.peso/(d.talla/100)**2;
alta('imc','Índice de masa corporal','IMC · BMI','Relaciona peso y estatura para una valoración antropométrica inicial.',
  [peso,talla],d=>v(imc(d),'kg/m²',2),'Peso en kilogramos / estatura en metros al cuadrado.',
  'No mide la grasa directamente. En menores se interpreta según edad y sexo.','bmi',[72,180],22.222222);
alta('superficie','Superficie corporal','SC · BSA',
  'Compara las estimaciones de superficie a partir del peso y la estatura según el protocolo elegido.',
  [{...peso,min:0.3},{...talla,min:20}],({peso:p,talla:t})=>[
    v(Math.sqrt(t*p/3600),'m²',3,'Mosteller'),v(0.007184*t**0.725*p**0.425,'m²',3,'Du Bois'),
    v(0.024265*p**0.5378*t**0.3964,'m²',3,'Haycock'),v(0.0235*p**0.51456*t**0.42246,'m²',3,'Gehan y George')],
  'Con talla T en cm y peso P en kg, Mosteller usa √(T × P / 3600). Los otros métodos usan coeficientes y potencias específicos de T y P.',
  'Confirma el método usado por tu protocolo, especialmente en pediatría. No indica una dosis.','bsa',[80,180],2);
const cintura=n('cintura','Perímetro de cintura','cm',20,300);
alta('cintura-talla','Relación cintura y estatura','ICT · WHtR',
  'Evalúa la adiposidad central con medidas tomadas en centímetros.',
  [cintura,talla],d=>v(d.cintura/d.talla,'',3),'Cintura / estatura. Mide la cintura entre la última costilla y la cresta ilíaca al terminar una espiración normal.',
  'Interpreta junto al índice de masa corporal y el contexto. No usar en gestación.','wh',[90,180],0.5);
alta('cintura-cadera','Relación cintura y cadera','ICC · WHR',
  'Describe la distribución de grasa corporal comparando dos perímetros.',
  [cintura,n('cadera','Perímetro de cadera','cm',20,300)],d=>v(d.cintura/d.cadera,'',3),
  'Perímetro de la cintura / perímetro máximo de la cadera en las mismas unidades.',adulto,'wht waist',[90,100],0.9);
alta('grasa-relativa','Masa grasa relativa','RFM',
  'Estima el porcentaje de grasa corporal con la estatura y el perímetro de cintura en adultos.',
  [sexo,talla,cintura],d=>{
    const x=64-20*d.talla/d.cintura+12*d.sexo;
    exigir(x>0&&x<100,'Medidas fuera del intervalo útil del modelo.','cintura');
    return v(x,'%',1);
  },'64 − 20 × estatura/cintura. Se suman 12 en mujeres.',adulto,'bmi2',[0,180,90],24);
alta('redondez','Índice de redondez corporal','BRI',
  'Cuantifica la forma corporal mediante la relación geométrica entre cintura y talla.',
  [cintura,talla],d=>{
    const r=d.cintura/(Math.PI*d.talla);
    exigir(r<1,'Comprueba la estatura y el perímetro.','cintura');
    const x=364.2-365.5*Math.sqrt(1-r*r);
    exigir(x>0,'Relación fuera del intervalo útil del modelo.','cintura');
    return v(x);
  },'364,2 − 365,5 × √(1 − [cintura/(π × talla)]²).',adulto,'bri',[90,180],3.358803);
alta('masa-magra','Peso corporal magro estimado','Janmahasatian',
  'Estima masa magra en adultos con el peso y el índice de masa corporal.',
  [sexo,peso,talla],d=>{
    const x=9270*d.peso/(d.sexo?8780+244*imc(d):6680+216*imc(d));
    exigir(x<=d.peso,'Estimación superior al peso corporal. Revisa aplicabilidad y datos.','peso');
    return v(x,'kg',1);
  },'9270 × peso dividido por (6680 + 216 × IMC) en hombres o (8780 + 244 × IMC) en mujeres.',adulto,'ffm:4',[0,100,200],76.738411);
const devine=d=>(d.sexo?45.5:50)+2.3*(d.talla/2.54-60);
const adultoAlto={...talla,min:152.4};
alta('peso-ideal','Peso de referencia según Devine','PI · IBW',
  'Obtén el peso teórico de un adulto si el protocolo especifica la ecuación de Devine.',
  [sexo,adultoAlto],d=>v(devine(d),'kg',1),'Por cada pulgada sobre 152,4 cm se suman 2,3 kg a 50 kg en hombres o 45,5 kg en mujeres.',
  'No representa una meta de peso ni una indicación de dosificación.','ffm:4',[0,177.8],73);
alta('peso-ajustado','Peso ajustado en obesidad','PA · AdjBW',
  'Estima el peso de cálculo si el protocolo del adulto especifica un factor de corrección de 0,4.',
  [sexo,adultoAlto,peso],d=>{
    const ref=devine(d);
    exigir(d.peso>ref,'El peso medido debe ser superior al peso de referencia.','peso');
    return v(ref+0.4*(d.peso-ref),'kg',1);
  },'Peso de Devine + 0,4 × (peso medido − peso de Devine).',
  'El factor depende de la indicación. No aplicar de forma universal para medicación.','ffm:4',[0,177.8,103],85);
alta('energia','Gasto energético en reposo','Mifflin–St Jeor',
  'Estima las necesidades energéticas en reposo de un adulto sin incluir actividad física.',
  [edad,sexo,peso,talla],d=>{
    const kcal=10*d.peso+6.25*d.talla-5*d.edad+(d.sexo?-161:5);
    exigir(kcal>0,'Verifica medidas y edad. El modelo no es aplicable a estos datos.');
    return v(kcal,'kcal/día',0);
  },'10 × peso + 6,25 × estatura − 5 × edad. Se añaden 5 en hombres o se restan 161 en mujeres.',
  'Es una predicción, no una prescripción alimentaria. Puede ser imprecisa en enfermedad crítica.','bee',[40,0,80,180],1730);
alta('basal','Gasto energético basal','Harris–Benedict',
  'Estima el metabolismo basal de un adulto cuando se solicita la ecuación de Harris y Benedict.',
  [edad,sexo,peso,talla],d=>{
    const kcal=d.sexo?655.1+9.56*d.peso+1.85*d.talla-4.68*d.edad:66.47+13.75*d.peso+5*d.talla-6.76*d.edad;
    exigir(kcal>0,'Verifica medidas y edad. El modelo no es aplicable a estos datos.');
    return v(kcal,'kcal/día',0);
  },'Coeficientes redondeados para peso, talla y edad. Hombres 66,47 + 13,75P + 5T − 6,76E. Mujeres 655,10 + 9,56P + 1,85T − 4,68E.',
  'No incluye actividad ni estrés metabólico. La ecuación histórica puede diferir de la calorimetría.','bee:3',[40,0,80,180],1796.07);
const meta=grupo('Endocrinología');
const ins=n('ins','Insulina en ayunas','µUI/mL',0.1,2000);
const ayuno={...glu,nombre:'Glucosa en ayunas',min:20};
const tg=n('tg','Triglicéridos en ayunas','mg/dL',1,10000);
const hdl=n('hdl','Colesterol HDL','mg/dL',1,500);
const total=n('total','Colesterol total','mg/dL',1,3000);
const cautela='Índice indirecto en ayunas. No tiene un umbral diagnóstico universal. Evita extrapolar a enfermedad aguda o tratamiento con insulina.';
meta('homa','Resistencia a la insulina en ayunas','HOMA-IR',
  'Calcula el modelo basal de resistencia a la insulina con muestras simultáneas.',
  [ayuno,ins],d=>v(d.ins*d.glu/405),'Versión HOMA1. Insulina × glucosa en mg/dL / 405, equivalente a usar mmol/L y dividir por 22,5.',
  cautela,'homa',[90,9],2);
meta('quicki','Sensibilidad a la insulina en ayunas','QUICKI',
  'Compara sensibilidad a la insulina con un índice basado en glucosa e insulina basales.',
  [ayuno,ins],d=>v(1/(Math.log10(d.ins)+Math.log10(d.glu)),'',4),
  '1 / (log₁₀ de insulina + log₁₀ de glucosa en mg/dL).',cautela,'homa',[100,10],1/3);
meta('tyg','Índice de triglicéridos y glucosa','TyG',
  'Estima un marcador indirecto de resistencia a la insulina a partir de dos resultados en ayunas.',
  [tg,ayuno],d=>v(Math.log(d.tg*d.glu/2)),'Logaritmo natural de (triglicéridos × glucosa / 2), ambos en mg/dL.',cautela,
  'homa',[100,100],8.517193);
meta('trigliceridos-hdl','Relación de triglicéridos y colesterol protector','TG/HDL',
  'Relaciona las concentraciones de triglicéridos y colesterol de alta densidad del perfil lipídico.',
  [tg,hdl],d=>v(d.tg/d.hdl),'Triglicéridos / colesterol HDL, ambos expresados en mg/dL.',
  'No intercambiar con el cociente de concentraciones molares.','homa',[120,40],3);
const a1c=n('a','Hemoglobina glucosilada','%',3,25);
meta('glucosa-media','Glucosa media estimada','HbA1c · eAG',
  'Expresa la hemoglobina glucosilada en las unidades habituales del glucómetro.',
  [a1c],d=>v(28.7*d.a-46.7,'mg/dL',1),'28,7 × porcentaje de hemoglobina glucosilada − 46,7.',
  'La alteración de la vida de los eritrocitos o las variantes de hemoglobina pueden sesgar el resultado.','dm',[7],154.2);
meta('hemoglobina-glucosilada','Conversión de hemoglobina glucosilada','HbA1c · NGSP · IFCC',
  'Convierte el porcentaje de hemoglobina glucosilada a milimoles por mol.',
  [a1c],d=>v((d.a-2.152)/0.09148,'mmol/mol',1),'(Porcentaje − 2,152) / 0,09148.',
  'Conversión de unidades estandarizadas. No corrige interferencias del ensayo.','a1c',[6.726],50);
function resto(d){
  exigir(d.total>d.hdl,'Verifica que el colesterol total supere al HDL.','total');
  return d.total-d.hdl;
}
meta('no-hdl','Colesterol de partículas no HDL','C-no HDL',
  'Resume el colesterol de lipoproteínas distintas a las de alta densidad.',
  [total,hdl],d=>v(resto(d),'mg/dL',1),'Colesterol total − colesterol HDL.',
  'Verifica que los resultados procedan de la misma muestra.','alp',[200,50],150);
function ldl(d,x){
  exigir(x>=0&&x<=resto(d),'Estimación incompatible con el perfil. Comprueba los datos o utiliza medición directa.','tg');
  return v(x,'mg/dL',1);
}
meta('friedewald','Colesterol de baja densidad según Friedewald','LDL',
  'Estima colesterol de baja densidad en ayunas con triglicéridos menores de 400 mg/dL.',
  [total,hdl,{...tg,max:399.999}],d=>ldl(d,resto(d)-d.tg/5),
  'Colesterol total − HDL − triglicéridos/5, en mg/dL.',
  'Menor precisión con triglicéridos altos o LDL bajo. No usar con quilomicrones.','ldl:1 ldl2:1',[200,50,100],130);
meta('sampson','Colesterol de baja densidad según Sampson','LDL · NIH',
  'Estima colesterol de baja densidad con triglicéridos de hasta 800 mg/dL.',
  [total,hdl,{...tg,max:800}],d=>ldl(d,d.total/0.948-d.hdl/0.971-d.tg/8.56-d.tg*resto(d)/2140+d.tg**2/16100-9.44),
  'Total/0,948 − HDL/0,971 − triglicéridos/8,56 − triglicéridos × (total − HDL)/2140 + triglicéridos²/16100 − 9,44.',
  'Resultado estimado. Revisa resultados extremos con el laboratorio.','ldl3 ldl2:1',[200,50,100],131.966687);
