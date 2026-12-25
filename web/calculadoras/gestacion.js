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
