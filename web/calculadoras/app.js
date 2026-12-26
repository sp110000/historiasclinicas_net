import {calcular, mostrar, iso} from './motor.js';
import {fuentes} from './fuentes.js';
import {fichas} from './catalogo.js';

const $ = id => document.getElementById(id);
const crear = (tag,texto,clase) => {
  const nodo=document.createElement(tag);
  if (texto != null) nodo.textContent=texto;
  if (clase) nodo.className=clase;
  return nodo;
};
const clave='hc.calculadoras.favoritas.v1';
let guardadas=new Set();
try { guardadas=new Set(JSON.parse(localStorage.getItem(clave) || '[]')); } catch {}
let solo=false, area='', cantidad=20, posicion=0;
const areas=[...new Set(fichas.map(f=>f.area))].sort((a,b)=>a.localeCompare(b,'es'));
const normalizar=s=>s.normalize('NFKD').toLowerCase().replace(/[\u0300-\u036f]/g,'').replace(/[^a-z0-9β]/g,'');
const destacadas=['gestacion','filtrado','imc','presion-media','glasgow','depuracion','sodio','ecografia','superficie','curb','homa','diuresis'];
const prioridad=f=>destacadas.includes(f.id)?destacadas.indexOf(f.id):100;
const icono='<svg viewBox="0 0 24 24" aria-hidden="true"><path d="m12 2 3.1 6.4 7 .9-5.1 5 1.3 7-6.3-3.4-6.3 3.4 1.3-7-5.1-5 7-.9z"/></svg>';
function estrella(f){
  const b=crear('button',null,'estrella');
  b.innerHTML=icono;
  function actualizar(){
    const activa=guardadas.has(f.id);
    b.setAttribute('aria-pressed',String(activa));
    b.title=activa?'Quitar de favoritas':'Añadir a favoritas';
    b.setAttribute('aria-label',b.title+' · '+f.titulo);
  }
  actualizar();
  b.onclick=()=>{
    if(guardadas.has(f.id)) guardadas.delete(f.id);
    else guardadas.add(f.id);
    try {localStorage.setItem(clave,JSON.stringify([...guardadas]));} catch {}
    actualizar();
    if(solo&&!location.hash) listar();
  };
  return b;
}
function listar(){
  const trozos=$('buscar').value.split(/\s+/).map(normalizar).filter(Boolean);
  const base=fichas.filter(f=>(!solo||guardadas.has(f.id))&&trozos.every(t=>
    [f.titulo,f.sigla,f.uso,f.area].some(x=>normalizar(x).includes(t))));
  $('areas').replaceChildren();
  $('especialidad').replaceChildren();
  for (const a of ['',...areas]){
    const nombre=a||'Todas';
    const total=base.filter(f=>!a||a===f.area).length;
    const b=crear('button',nombre);
    b.append(crear('span',total));
    b.setAttribute('aria-pressed',String(area===a));
    b.onclick=()=>{area=a;cantidad=20;listar();$('areas').children[['',...areas].indexOf(a)].focus({preventScroll:true});};
    $('areas').append(b);
    $('especialidad').add(new Option(nombre+' ('+total+')',a,false,area===a));
  }
  const seleccion=base.filter(f=>!area||area===f.area);
  const ordenar=(a,b)=>a.titulo.localeCompare(b.titulo,'es');
  seleccion.sort((a,b)=>$('orden').value==='az'?ordenar(a,b):prioridad(a)-prioridad(b)||ordenar(a,b));
  $('cuenta').textContent=seleccion.length+(seleccion.length===1?' calculadora':' calculadoras');
  $('favoritas').setAttribute('aria-pressed',String(solo));
  $('lista').replaceChildren();
  for(const f of seleccion.slice(0,cantidad)){
    const fila=crear('article',null,'linea');
    const enlace=crear('a');
    enlace.href='#'+f.id;
    const titulo=crear('h3',f.titulo);
    if(f.sigla) titulo.append(crear('span',f.sigla,'sigla'));
    enlace.append(crear('span',f.area,'meta'),titulo,crear('p',f.uso));
    enlace.onclick=()=>{posicion=scrollY};
    fila.append(enlace,estrella(f));
    $('lista').append(fila);
  }
  $('mas').hidden=cantidad>=seleccion.length;
  if(!seleccion.length){
    const vacio=crear('div',null,'vacio');
    const limpiar=crear('button','Ver todas');
    limpiar.onclick=()=>{solo=false;area='';$('buscar').value='';listar()};
    vacio.append(crear('h3',solo&&!guardadas.size?'Usa la estrella para guardar una calculadora.':'Sin coincidencias para estos filtros.'),limpiar);
    $('lista').append(vacio);
  }
}
$('favoritas').insertAdjacentHTML('afterbegin',icono);
$('favoritas').setAttribute('aria-label','Favoritas');
$('favoritas').title='Favoritas';
$('favoritas').onclick=()=>{solo=!solo;cantidad=20;listar()};
$('especialidad').onchange=e=>{area=e.target.value;cantidad=20;listar()};
$('buscar').oninput=$('orden').onchange=()=>{cantidad=20;listar()};
$('mas').onclick=()=>{const primera=cantidad;cantidad+=20;listar();$('lista').children[primera]?.querySelector('a').focus({preventScroll:true})};
document.addEventListener('keydown',e=>{
  if(!location.hash&&e.key==='/'&&e.target!==$('buscar')&&!e.ctrlKey&&!e.metaKey){e.preventDefault();$('buscar').focus()}
});
function campo(c){
  const label=crear('label');
  const control=crear(c.tipo==='opcion'?'select':c.tipo==='serie'?'textarea':'input');
  label.append(crear('span',c.nombre+(c.unidad?' ('+c.unidad+')':'')));
  control.id='c-'+c.id;
  control.autocomplete='off';
  control.required=true;
  if(c.tipo==='opcion'){
    control.add(new Option('Selecciona…','',true,true));
    c.etiquetas.forEach((t,i)=>control.add(new Option(t,i)));
  }else if(c.tipo==='serie'){
    control.rows=3;
    control.spellcheck=false;
    control.placeholder='Separa los valores con punto y coma o salto de línea';
  }else if(c.tipo==='fecha'){
    control.type='date';
    control.min='1900-01-01';control.max='2100-12-31';
    if(c.hoy){
      const hoy=new Date();
      control.defaultValue=iso(+hoy-hoy.getTimezoneOffset()*60000);
    }
  }else{
    control.type='text';
    control.inputMode=c.entero?'numeric':'decimal';
    control.maxLength=18;
  }
  label.append(control);
  // Un selector nativo estrecho puede ocultar parte de una descripción clínica.
  if(c.tipo==='opcion'&&c.etiquetas.some(e=>e.length>30)){
    const seleccion=crear('small');
    seleccion.setAttribute('aria-hidden','true');
    control.addEventListener('change',()=>{
      seleccion.textContent=control.value===''?'':c.etiquetas[Number(control.value)];
    });
    seleccion.className='seleccion';
    label.append(seleccion);
  }
  return label;
}
function abrir(f){
  const raiz=$('detalle');
  const volver=crear('a','← Todas las calculadoras','atras');
  volver.href='#';
  const barra=crear('div',null,'fila');
  barra.append(volver,estrella(f));
  const titulo=crear('h1',f.titulo);titulo.tabIndex=-1;
  const paneles=crear('div',null,'paneles');
  const form=crear('form');
  form.noValidate=true;form.autocomplete='off';
  const campos=crear('div',null,'campos');
  campos.append(...f.campos.map(campo));
  const error=crear('p','','error');error.setAttribute('role','alert');
  const botones=crear('div',null,'acciones');
  const ejecutar=crear('button','Calcular','primario');
  ejecutar.type='submit';
  const limpiar=crear('button','Nuevo cálculo');limpiar.type='reset';
  botones.append(ejecutar,limpiar);
  form.append(crear('h2','Datos del cálculo'),campos,crear('small','Todos los campos son necesarios. Usa coma o punto decimal, sin separadores de miles.'),error,botones);
  const lateral=crear('div');
  const salida=crear('div',null,'resultado');
  salida.tabIndex=-1;
  salida.setAttribute('aria-live','polite');
  const nota=crear('div',null,'nota');
  nota.append(crear('h2','Antes de interpretar'),crear('p',f.limite),crear('p','Versión en evaluación. Verifica el cálculo antes de tomar decisiones clínicas.'));
  lateral.append(salida,nota);
  paneles.append(form,lateral);
  const fuentesFicha=crear('details');
  fuentesFicha.append(crear('summary','Método y referencias'),crear('p',f.metodo));
  for(const clave of f.referencias){
    const [nombre,url]=fuentes[clave];
    const a=crear('a',nombre+' ↗','referencia');
    a.href=url;a.target='_blank';a.rel='noreferrer noopener';fuentesFicha.append(a);
  }
  raiz.replaceChildren(barra,crear('span',[f.area,f.sigla].filter(Boolean).join(' · '),'meta'),titulo,crear('p',f.uso),paneles,fuentesFicha);
  const limpiarSalida=()=>{
    error.textContent='';
    form.querySelectorAll('[aria-invalid]').forEach(c=>c.removeAttribute('aria-invalid'));
    salida.replaceChildren(crear('h2','Resultado'),crear('p','Completa los datos y pulsa Calcular. Los valores se procesan solo en este dispositivo.'));
  };
  limpiarSalida();
  form.onreset=()=>{form.querySelectorAll('.seleccion').forEach(s=>s.textContent='');limpiarSalida();form.elements[0].focus()};
  form.oninput=limpiarSalida;
  form.onsubmit=e=>{
    e.preventDefault();limpiarSalida();
    const entrada=Object.fromEntries(f.campos.map(c=>[c.id,$('c-'+c.id).value]));
    let valores;
    try{valores=calcular(f,entrada)}
    catch(err){
      const c=f.campos.find(c=>c.id===err.campo);
      error.textContent=err instanceof RangeError?(c?c.nombre+'. ':'')+err.message:'No fue posible realizar el cálculo.';
      if(c){const el=$('c-'+c.id);el.setAttribute('aria-invalid','true');el.focus()}
      return;
    }
    salida.replaceChildren(crear('h2','Resultado'));
    const texto=[f.titulo+(f.sigla?' ('+f.sigla+')':'')];
    for(const r of valores){
      const nodo=crear('div',null,'dato');
      const resultado=crear('strong',mostrar(r));
      if(r.unidad) resultado.append(crear('span',' '+r.unidad));
      if(r.nombre!=='Resultado') nodo.append(crear('small',r.nombre));
      nodo.append(resultado);salida.append(nodo);
      texto.push(r.nombre+' · '+resultado.textContent);
    }
    texto.push('Versión de evaluación. Verificar antes del uso clínico.');
    const copiar=crear('button','Copiar resultado');copiar.id='copiar';
    const aviso=crear('p');aviso.id='aviso';
    copiar.onclick=async()=>{
      try{await navigator.clipboard.writeText(texto.join('\n'));aviso.textContent='Resultado copiado.'}
      catch{aviso.textContent='Selecciona el resultado para copiarlo manualmente.'}
    };
    salida.append(copiar,aviso);
    salida.focus({preventScroll:true});
    salida.scrollIntoView({block:'nearest'});
  };
  titulo.focus({preventScroll:true});
}
function navegar(){
  const f=fichas.find(x=>x.id===location.hash.slice(1));
  $('inicio').hidden=!!f;
  $('detalle').hidden=!f;
  document.title=(f?.titulo||'Calculadoras clínicas')+' · historiasclinicas.net';
  if(f){abrir(f);window.scrollTo(0,0)}
  else{
    $('detalle').replaceChildren();
    listar();window.scrollTo(0,posicion);
  }
}
window.addEventListener('hashchange',navegar);
window.addEventListener('pagehide',()=>$('detalle').replaceChildren());
window.addEventListener('pageshow',e=>{if(e.persisted)navegar()});
navegar();
if('serviceWorker' in navigator && location.protocol!=='file:'){
  navigator.serviceWorker.register('../sw.js').then(()=>navigator.serviceWorker.ready)
    .then(()=>{$('red').textContent='Disponible sin conexión'}).catch(()=>{});
}
