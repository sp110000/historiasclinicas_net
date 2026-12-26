// Sinónimos de búsqueda. No se muestran como nombres de ficha ni modifican resultados.
const sinonimos={
  'bap':'EPOC COPD',decaf:'EPOC COPD', 'gold-abe':'EPOC COPD exacerbación',
  'cam-uci':'delirium UCI', 'cuatro-at':'delirium', 'psi-port':'NAC neumonia comunitaria',
  'canada-craneo':'TCE trauma craneoencefalico', catch:'TCE trauma craneoencefalico',
  'simon-broome':'colesterol LDL', 'produccion-reticulocitaria':'anemia RPI',
  'tokio-vesicula':'Tokyo vesicula', 'tokio-via-biliar':'Tokyo coledoco',
  'phq-nueve':'depresion', 'gad-siete':'ansiedad', 'asma-modificado':'sibilancias pediatria',
  gestacion:'embarazo gestación semanas FUR última regla pregnancy due date',
  ecografia:'embarazo gestación ecográfico sonografía ultrasonido ultrasound',
  transferencia:'embarazo reproducción asistida IVF fecundación in vitro embrión',
  'fecha-parto':'embarazo semanas gestación parto estimado',
  'perfil-fetal':'embarazo gestación bienestar fetal BPP',puqe:'gestación hiperémesis embarazo emesis',
  bishop:'parto embarazo gestación', 'bishop-modificado':'parto embarazo gestación',
  filtrado:'función renal TFG TFGe eGFR CKD EPI',depuracion:'aclaramiento renal Cockcroft Gault CrCl',
  'filtrado-combinado':'TFG eGFR CKD EPI',schwartz:'filtración renal pediátrica TFG',
  'imc':'peso talla obesidad BMI índice masa corporal',
  'superficie':'peso talla BSA', 'masa-magra':'FFM masa libre de grasa',
  'presion-media':'PAM MAP tensión arterial',choque:'shock index choque',
  'wells-embolia':'tromboembolismo pulmonar TEP',years:'tromboembolismo pulmonar TEP',
  ginebra:'tromboembolismo pulmonar TEP Geneva',perc:'tromboembolismo pulmonar TEP',
  'wells-trombosis':'TVP DVT trombosis profunda',glasgow:'GCS coma', 'glasgow-infantil':'GCS coma pediátrico',
  'pecarn-lactante':'TCE trauma craneoencefálico pediátrico',
  'pecarn-escolar':'TCE trauma craneoencefálico pediátrico',
  'esofagitis':'reflujo gastroesofágico ERGE', 'apendicitis-infantil':'apendicitis pediátrica',
  'sic':'sepsis coagulación', 'cid':'DIC coagulación', 'sofa':'sepsis UCI falla multiorgánica',
  news:'signos vitales',news2:'signos vitales', 'disnea':'EPOC COPD',bode:'EPOC COPD',gold:'EPOC COPD',
  'cha-va':'FA fibrilación auricular', 'cha-vasc':'FA fibrilación auricular',
  'eritrocitos':'grupo sanguíneo transfusión hematíes compatibilidad',
  'goteo':'infusión endovenosa macrogotero microgotero', 'aporte-glucosa':'dextrosa recién nacido',
  'anion':'anión gap brecha aniónica', 'anion-albumina':'anión gap corregido',
  'perfusion-cerebral':'presión intracraneana PIC', 'mantenimiento':'hidratación pediátrica líquidos basales',
  'bristol':'deposiciones diarrea estreñimiento', 'katz':'geriatría autonomía dependencia',
  'radiobiologia':'radioterapia fraccionamiento', 'ganzoni':'ferropenia anemia hierro',
};
export function normalizar(s){
  return s.normalize('NFKD').toLowerCase().replace(/[\u0300-\u036f]/g,'').replace(/[^a-z0-9β]/g,'');
}
export function prepararBusqueda(fichas){
  const indice=new Map(fichas.map(f=>{
    let palabras=f.titulo+' '+f.sigla+' '+f.uso+' '+f.area+' '+(sinonimos[f.id]||'');
    if(/ictus|cerebrovascular/i.test(palabras))palabras+=' ACV ECV accidente cerebrovascular stroke';
    return [f,[f.titulo,f.sigla,f.area,f.uso,...palabras.split(/\s+/)].map(normalizar)];
  }));
  return (texto)=>{
    const partes=texto.split(/\s+/).map(normalizar).filter(Boolean);
    return f=>partes.every(p=>indice.get(f).some(x=>x.includes(p)));
  };
}
