// Una ficha define sus campos y su algoritmo. No hay acceso al DOM ni a la red.
export const numero = (id, nombre, unidad, min, max, entero = false) =>
  ({ id, nombre, unidad, min, max, entero, tipo: 'numero' });
export const opcion = (id, nombre, etiquetas) =>
  ({ id, nombre, etiquetas, tipo: 'opcion' });
export const binario = (id, nombre) => opcion(id, nombre, ['No', 'Sí']);
export const serie = (id, nombre, unidad, min, max, cantidad = 2) =>
  ({id, nombre, unidad, min, max, cantidad, tipo:'serie'});
export const fecha = (id, nombre, hoy = false) => ({ id, nombre, hoy, tipo: 'fecha' });
export const valor = (dato, unidad = '', decimales = 2, nombre = 'Resultado') =>
  ({ dato, unidad, decimales, nombre });
export const puntos = (total, max) => valor(total, 'de ' + max, 0, 'Puntuación');
export function exigir(condicion, mensaje, campo) {
  if (!condicion) throw Object.assign(new RangeError(mensaje), { campo });
}
export const dia = 86400000;
export const iso = ms => new Date(ms).toISOString().slice(0, 10);
export function leer(c, entrada) {
  const texto = String(entrada ?? '').trim();
  exigir(texto !== '', 'Completa este dato.', c.id);
  if(c.tipo==='serie'){
    const lista=texto.split(/;|\r?\n/);
    exigir(texto.length<=12000&&lista.length>=c.cantidad&&lista.length<=500,
      'Introduce entre '+c.cantidad+' y 500 números separados por punto y coma o salto de línea.',c.id);
    return lista.map(x=>leer({...c,tipo:'numero'},x));
  }
  if (c.tipo === 'fecha') {
    const t = Date.parse(texto + 'T00:00:00Z');
    exigir(/^\d{4}-\d{2}-\d{2}$/.test(texto) && Number.isFinite(t) &&
      iso(t) === texto && texto >= '1900-01-01' && texto <= '2100-12-31',
      'Usa una fecha válida entre 1900 y 2100.', c.id);
    return t / dia;
  }
  if (c.tipo === 'opcion') {
    exigir(/^\d+$/.test(texto) && Number(texto) < c.etiquetas.length, 'Selecciona una opción.', c.id);
    return Number(texto);
  }
  exigir(/^-?(?:\d+|\d*[.,]\d+)$/.test(texto), 'Usa números sin separadores de miles.', c.id);
  const x = Number(texto.replace(',', '.'));
  exigir(!c.entero || Number.isInteger(x), 'Introduce un número entero.', c.id);
  exigir(x >= c.min && x <= c.max, 'Intervalo admitido de ' + c.min + ' a ' + c.max + ' ' + c.unidad + '.', c.id);
  return x;
}
export function calcular(ficha, entrada) {
  const datos = Object.fromEntries(ficha.campos.map(c => [c.id, leer(c, entrada[c.id])]));
  const salida = ficha.algoritmo(datos);
  const resultados = Array.isArray(salida) ? salida : [salida];
  for (const r of resultados) {
    exigir(typeof r.dato === 'string' ? !!r.dato : Number.isFinite(r.dato), 'Revisa la combinación de datos.');
  }
  return resultados;
}
export function mostrar(r) {
  if (typeof r.dato === 'string') return r.dato;
  const limite = 10 ** -r.decimales;
  const formato = n => n.toLocaleString('es-CO', { maximumFractionDigits: r.decimales, useGrouping: false });
  if (r.dato !== 0 && Math.abs(r.dato) < limite) return (r.dato < 0 ? '> −' : '< ') + formato(limite);
  return formato(r.dato);
}
export const edad = numero('edad', 'Edad', 'años', 18, 120, true);
export const sexo = opcion('sexo', 'Sexo usado en la ecuación', ['Masculino', 'Femenino']);
export const peso = numero('peso', 'Peso', 'kg', 10, 500);
export const talla = numero('talla', 'Estatura', 'cm', 70, 260);
export const cr = numero('cr', 'Creatinina sérica', 'mg/dL', 0.05, 60);
export const na = numero('na', 'Sodio sérico', 'mmol/L', 80, 220);
export const glu = numero('glu', 'Glucosa', 'mg/dL', 1, 2500);
export const alb = numero('alb', 'Albúmina sérica', 'g/dL', 0.1, 8);
export const plaq = numero('plaq', 'Plaquetas', '×10⁹/L', 0.1, 5000);
export const hb = numero('hb', 'Hemoglobina', 'g/dL', 0.1, 30);
export const fc = numero('fc', 'Frecuencia cardiaca', 'lat/min', 1, 350);
export const fr = numero('fr', 'Frecuencia respiratoria', 'resp/min', 1, 150);
export const pas = numero('pas', 'Presión sistólica', 'mmHg', 10, 370);
export const pad = numero('pad', 'Presión diastólica', 'mmHg', 0, 250);
export function presion({pas, pad}) {
  exigir(pas > pad, 'La presión sistólica debe superar la diastólica.', 'pas');
  return pad + (pas - pad) / 3;
}
export const campos = (campos, entradas) => Object.fromEntries(campos.map((c,i) => [c.id, entradas[i]]));
export const fichas = [];
export function grupo(area) {
  return (id, titulo, sigla, uso, campos, algoritmo, metodo, limite, referencias, ejemplo, esperado) => {
    fichas.push({ id, titulo, sigla, uso, area, campos, algoritmo, metodo, limite,
      referencias: referencias.split(' '), ejemplo, esperado });
  };
}
