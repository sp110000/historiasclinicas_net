// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// Respaldo automático a una carpeta del equipo (File System Access API: Chrome
// y Edge de escritorio). La carpeta la elige el médico una vez; su "manejador"
// se guarda en IndexedDB (solo el permiso de acceso, ningún dato clínico) para
// volver a usarla en las siguientes visitas. Los respaldos ya van cifrados.
//
// Lo llama lib/core/archivos/carpeta_respaldo_web.dart (globalThis.hcCarpeta).
(function () {
  'use strict';
  const BD = 'hc_respaldo_carpeta';
  const ALMACEN = 'manejadores';

  function abrirBd() {
    return new Promise((ok, mal) => {
      const r = indexedDB.open(BD, 1);
      r.onupgradeneeded = () => r.result.createObjectStore(ALMACEN);
      r.onsuccess = () => ok(r.result);
      r.onerror = () => mal(r.error);
    });
  }

  async function operar(modo, fn) {
    const bd = await abrirBd();
    try {
      return await new Promise((ok, mal) => {
        const tx = bd.transaction(ALMACEN, modo);
        const r = fn(tx.objectStore(ALMACEN));
        tx.oncomplete = () => ok(r && r.result);
        tx.onerror = () => mal(tx.error);
        tx.onabort = () => mal(tx.error);
      });
    } finally {
      bd.close();
    }
  }


  function disponible() {
    return typeof globalThis.showDirectoryPicker === 'function' && window.isSecureContext;
  }

  async function sha256Hex(buf) {
    const h = await crypto.subtle.digest('SHA-256', buf);
    return Array.from(new Uint8Array(h), (b) => b.toString(16).padStart(2, '0')).join('');
  }

  // Una carpeta recordada: la de respaldos o la de sincronizar equipos.
  function carpeta(CLAVE, ID) {
    const leerManejador = () => operar('readonly', (s) => s.get(CLAVE));

    // Abre el selector de carpetas (debe venir de un toque del usuario).
    // Devuelve el nombre de la carpeta, o null si cancela.
    async function elegir() {
      let carpeta;
      try {
        carpeta = await globalThis.showDirectoryPicker({ id: ID, mode: 'readwrite' });
      } catch (e) {
        if (e && e.name === 'AbortError') return null;
        throw e;
      }
      await operar('readwrite', (s) => s.put(carpeta, CLAVE));
      return carpeta.name;
    }

    async function nombre() {
      const c = await leerManejador();
      return c ? c.name : null;
    }

    // 'granted' | 'prompt' | 'denied' | 'sin-carpeta'
    async function permiso() {
      const c = await leerManejador();
      if (!c) return 'sin-carpeta';
      try {
        return await c.queryPermission({ mode: 'readwrite' });
      } catch (_) {
        return 'prompt';
      }
    }

    // Pide permiso otra vez (debe venir de un toque del usuario).
    async function pedirPermiso() {
      const c = await leerManejador();
      if (!c) return 'sin-carpeta';
      return await c.requestPermission({ mode: 'readwrite' });
    }

    async function olvidar() {
      await operar('readwrite', (s) => s.delete(CLAVE));
    }

    // Escribe el archivo, lo vuelve a leer y comprueba su SHA-256. Devuelve la
    // huella leída del disco (Dart la compara con la del respaldo).
    async function escribir(nombreArchivo, bytes) {
      const c = await leerManejador();
      if (!c) throw new Error('No hay carpeta de respaldo elegida.');
      if ((await c.queryPermission({ mode: 'readwrite' })) !== 'granted') {
        throw new Error('PERMISO');
      }
      // createWritable escribe en un archivo aparte y solo lo pone en su lugar
      // al cerrar: un corte a la mitad no deja un respaldo a medias.
      const f = await c.getFileHandle(nombreArchivo, { create: true });
      const w = await f.createWritable();
      await w.write(bytes);
      await w.close();
      return await sha256Hex(await (await f.getFile()).arrayBuffer());
    }

    // Nombres de los archivos de la carpeta que empiezan por [prefijo].
    async function listar(prefijo) {
      const c = await leerManejador();
      if (!c) return [];
      const nombres = [];
      for await (const [n, h] of c.entries()) {
        if (h.kind === 'file' && n.startsWith(prefijo)) nombres.push(n);
      }
      return nombres;
    }

    async function borrar(nombreArchivo) {
      const c = await leerManejador();
      if (c) await c.removeEntry(nombreArchivo);
    }

    // El contenido de un archivo, o null si no está.
    async function leer(nombreArchivo) {
      const c = await leerManejador();
      if (!c) return null;
      try {
        const f = await (await c.getFileHandle(nombreArchivo)).getFile();
        return new Uint8Array(await f.arrayBuffer());
      } catch (e) {
        if (e && e.name === 'NotFoundError') return null;
        throw e;
      }
    }

    return { elegir, nombre, permiso, pedirPermiso, olvidar, escribir, listar, borrar, leer };
  }

  // Hoja de «Compartir» del sistema con el archivo (celulares y tabletas):
  // Drive, Archivos, correo… Devuelve false si el navegador no puede.
  function puedeCompartir() {
    try {
      const f = new File([new Uint8Array(1)], 'x.hcrespaldo', { type: 'application/octet-stream' });
      return !!(navigator.canShare && navigator.canShare({ files: [f] }));
    } catch (_) {
      return false;
    }
  }

  // 'compartido' | 'cancelado'
  async function compartir(nombreArchivo, bytes) {
    const f = new File([bytes], nombreArchivo, { type: 'application/octet-stream' });
    try {
      await navigator.share({ files: [f], title: nombreArchivo });
      return 'compartido';
    } catch (e) {
      if (e && e.name === 'AbortError') return 'cancelado';
      throw e;
    }
  }

  globalThis.hcCarpeta = {
    disponible, puedeCompartir, compartir, ...carpeta('carpeta', 'hc-respaldos'),
  };
  globalThis.hcCarpetaEquipos = carpeta('equipos', 'hc-equipos');
})();
