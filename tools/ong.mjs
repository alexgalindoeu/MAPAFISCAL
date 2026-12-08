// Sección «Donar y desgravar»: carga y validación de data/ong/entidades.json.
// Regla del proyecto: solo fuentes oficiales. Una entidad se publica únicamente si está
// «verificada» y su registro apunta a un dominio oficial. Ver docs/11_ong_donativos.md.
import { readFileSync } from "node:fs";

export const CAUSAS = ["infancia", "salud", "alimentacion", "medio-ambiente", "animales", "cooperacion", "discapacidad", "mayores", "otras"];
export const FORMAS = ["fundacion", "asociacion-utilidad-publica", "ongd", "otra-ley-49"];
export const ESTADOS = ["verificada", "pendiente"];
export const COLABORACIONES = ["ninguna", "captacion", "destacado", "patrocinio"];
// Dominios oficiales admitidos para el registro (Administración General del Estado,
// AECID y registros autonómicos). Se amplía con cuidado: nada privado.
export const DOMINIOS_OFICIALES = [
  "boe.es", "interior.gob.es", "mjusticia.gob.es", "aecid.es", "gob.es",
  "juntadeandalucia.es", "aragon.es", "asturias.es", "caib.es", "gobiernodecanarias.org",
  "cantabria.es", "castillalamancha.es", "jcyl.es", "gencat.cat", "gva.es", "juntaex.es",
  "xunta.gal", "comunidad.madrid", "carm.es", "navarra.es", "euskadi.eus", "larioja.org",
  "ceuta.es", "melilla.es",
];

const AMBITO = /^(estatal|ES-[A-Z]{2})$/;
const FECHA = /^\d{4}-\d{2}-\d{2}$/;

export function dominioOficial(url) {
  let h;
  try { const u = new URL(url); if (u.protocol !== "https:") return false; h = u.hostname; } catch { return false; }
  return DOMINIOS_OFICIALES.some(d => h === d || h.endsWith("." + d));
}

// Devuelve la lista de errores (vacía si todo está bien).
export function validarEntidades(lista) {
  const errores = [], ids = new Set();
  lista.forEach((e, i) => {
    const q = `entidad ${e?.id ?? i}`;
    if (!e?.id || !/^[a-z0-9-]+$/.test(e.id)) errores.push(`${q}: id vacío o con caracteres no válidos`);
    else if (ids.has(e.id)) errores.push(`${q}: id repetido`); else ids.add(e.id);
    if (!e?.nombre) errores.push(`${q}: falta el nombre`);
    if (!CAUSAS.includes(e?.causa)) errores.push(`${q}: causa no válida`);
    if (!FORMAS.includes(e?.forma)) errores.push(`${q}: forma jurídica no válida`);
    if (!AMBITO.test(e?.ambito ?? "")) errores.push(`${q}: ámbito no válido`);
    if (!ESTADOS.includes(e?.estado)) errores.push(`${q}: estado no válido`);
    if (e?.estado === "verificada") {
      if (!e.registro?.nombre || !e.registro?.numero) errores.push(`${q}: verificada sin nombre o número de registro`);
      if (!dominioOficial(e.registro?.url)) errores.push(`${q}: verificada sin enlace a un registro oficial`);
      if (!FECHA.test(e.verificado_el ?? "")) errores.push(`${q}: verificada sin fecha de verificación`);
    }
    if (e?.url_donar) { try { if (new URL(e.url_donar).protocol !== "https:") throw 0; } catch { errores.push(`${q}: url_donar no es https`); } }
    const c = e?.colaboracion?.tipo ?? "ninguna";
    if (!COLABORACIONES.includes(c)) errores.push(`${q}: tipo de colaboración no válido`);
    if (c !== "ninguna" && !FECHA.test(e.colaboracion?.desde ?? "")) errores.push(`${q}: colaboración sin fecha de inicio`);
  });
  return errores;
}

// Entidades que se pueden publicar, en orden alfabético; cada una con su etiqueta si hay colaboración.
export function publicables(lista) {
  return lista
    .filter(e => e.estado === "verificada" && dominioOficial(e.registro?.url))
    .map(e => ({ ...e, etiqueta: etiquetaColaboracion(e) }))
    .sort((a, b) => (a.nombre_corto || a.nombre).localeCompare(b.nombre_corto || b.nombre, "es"));
}

export function etiquetaColaboracion(e) {
  const c = e?.colaboracion?.tipo ?? "ninguna";
  return c === "ninguna" ? null : c === "destacado" ? "Destacado" : "Colaboración";
}

export function cargarEntidades(ruta = new URL("../data/ong/entidades.json", import.meta.url)) {
  return JSON.parse(readFileSync(ruta, "utf8")).entidades;
}
