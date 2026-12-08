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
      // Prueba: un registro oficial (BOE, registros del Estado o autonómicos) o, si no lo hay,
      // la declaración de la propia entidad en su web de que sus donativos desgravan (decisión
      // del dueño, 08-12-2026). En la página se dice cuál de las dos es.
      if (e.registro) {
        if (!e.registro.nombre || !e.registro.numero) errores.push(`${q}: registro sin nombre o número`);
        if (!dominioOficial(e.registro.url)) errores.push(`${q}: registro sin enlace a un dominio oficial`);
      } else if (!e.ley49_en_su_web) errores.push(`${q}: verificada sin registro oficial ni declaración de la entidad`);
      if (!FECHA.test(e.verificado_el ?? "")) errores.push(`${q}: verificada sin fecha de verificación`);
    }
    for (const k of ["url_donar", "url_socio", "ley49_en_su_web"]) {
      if (e?.[k]) { try { if (new URL(e[k]).protocol !== "https:") throw 0; } catch { errores.push(`${q}: ${k} no es https`); } }
    }
    if (e?.estado === "verificada" && !e.url_donar) errores.push(`${q}: verificada sin enlace directo para donar`);
    const c = e?.colaboracion?.tipo ?? "ninguna";
    if (!COLABORACIONES.includes(c)) errores.push(`${q}: tipo de colaboración no válido`);
    if (c !== "ninguna" && !FECHA.test(e.colaboracion?.desde ?? "")) errores.push(`${q}: colaboración sin fecha de inicio`);
  });
  return errores;
}

// Entidades que se pueden publicar, en orden alfabético; cada una con su etiqueta si hay colaboración.
export function publicables(lista) {
  return lista
    .filter(e => e.estado === "verificada" && (dominioOficial(e.registro?.url) || (!e.registro && e.ley49_en_su_web)))
    .map(e => ({ ...e, etiqueta: etiquetaColaboracion(e), prueba: tipoPrueba(e) }))
    .sort((a, b) => (a.nombre_corto || a.nombre).localeCompare(b.nombre_corto || b.nombre, "es"));
}

// «oficial» si hay registro oficial; «entidad» si solo lo dice la propia entidad.
export function tipoPrueba(e) {
  return dominioOficial(e?.registro?.url) ? "oficial" : e?.ley49_en_su_web ? "entidad" : null;
}

export function etiquetaColaboracion(e) {
  const c = e?.colaboracion?.tipo ?? "ninguna";
  return c === "ninguna" ? null : c === "destacado" ? "Destacado" : "Colaboración";
}

export function cargarEntidades(ruta = new URL("../data/ong/entidades.json", import.meta.url)) {
  return JSON.parse(readFileSync(ruta, "utf8")).entidades;
}

// ---- Enlaces de salida ---------------------------------------------------------------
// Parámetros UTM fijos: la ONG ve en su analítica cuántos donantes le llegan de Mapafiscal
// (sin datos personales). Es la base para hablar de cualquier colaboración más adelante.
export const UTM = { utm_source: "mapafiscal", utm_medium: "referral", utm_campaign: "donar-y-desgravar" };

// Enlace directo al formulario de donación (o de socio), con los UTM añadidos.
export function enlaceDonar(e, tipo = "donar") {
  const base = tipo === "socio" ? e?.url_socio : e?.url_donar;
  if (!base) return null;
  const u = new URL(base);
  for (const [k, v] of Object.entries(UTM)) if (!u.searchParams.has(k)) u.searchParams.set(k, v);
  if (!u.searchParams.has("utm_content")) u.searchParams.set("utm_content", tipo);
  return u.toString();
}

// rel del enlace: «sponsored» si hay colaboración (pauta de Google) y «nofollow» si no.
export function relEnlace(e) {
  return (e?.colaboracion?.tipo ?? "ninguna") === "ninguna" ? "nofollow noopener" : "sponsored noopener";
}
