import './laboratorio.js';
import './escalas.js';
import './cardio.js';
import './gestacion.js';
import './renal.js';
import './nutricion.js';
export {fichas} from './motor.js';
import './formulas.js';
import './pronostico.js';
import './puntuaciones.js';
import './ecuaciones.js';
import './clasificaciones.js';
import './evaluacion.js';
import './cribado.js';
import './lecturas.js';
import {fichas as todas} from './motor.js';
import {reservadas} from './reservadas.js';
// Lo que ve el público. `fichas` incluye además las reservadas, para seguir probándolas.
export const publicas=todas.filter(f=>!reservadas.has(f.id));
