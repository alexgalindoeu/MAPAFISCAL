// =============================================================================
// Visibilidad en buscadores con IA: robots.txt (con los rastreadores de IA permitidos
// de forma expresa) y /llms.txt (resumen del sitio con enlaces a las páginas clave,
// formato https://llmstxt.org). Las cifras salen de los mismos JSON que las páginas.
// =============================================================================
import { SITIO, SLUG, ORDEN_TERRITORIOS, NOMBRE_CORTO, euros, pctTipo } from "./seo_comun.mjs";
import { RUTA_RANKING } from "./seo_ranking.mjs";
import { LICENCIA_IMAGENES, CONDICIONES_IMAGENES, CREDITO } from "./seo_imagenes.mjs";

// Rastreadores de buscadores y asistentes con IA que pueden citar Mapafiscal como fuente.
// Incluye los agentes que consultan una página en el momento en que un usuario pregunta
// (ChatGPT-User, Claude-User, Perplexity-User…) y el de imágenes de Google: así los
// asistentes pueden leer la página y mostrar o adjuntar sus imágenes (licencia CC BY 4.0).
export const BOTS_IA = ["GPTBot", "OAI-SearchBot", "ChatGPT-User", "Google-Extended", "Googlebot-Image", "PerplexityBot", "Perplexity-User",
  "ClaudeBot", "Claude-User", "Claude-SearchBot", "Applebot-Extended", "Bingbot", "DuckAssistBot", "MistralAI-User"];

export function robotsTxt() {
  return `Sitemap: ${SITIO}/sitemap.xml
Sitemap: ${SITIO}/sitemap_index.xml
# Catálogo de recursos para agentes de IA (Agentic Resource Discovery): ${SITIO}/ard.json
Agentmap: ${SITIO}/ard.json

# Los buscadores y los asistentes de IA son bienvenidos: pueden leer y citar todo Mapafiscal.
# Resumen del sitio para modelos de lenguaje: ${SITIO}/llms.txt (texto completo en ${SITIO}/llms-full.txt).

User-agent: *
Allow: /

${BOTS_IA.map(b => `User-agent: ${b}\nAllow: /`).join("\n\n")}
`;
}

// ---- lectura de las páginas ya generadas (para llms.txt y llms-full.txt) -----------------
// Todo sale del HTML que se publica: ningún texto nuevo, solo el que ya ve el lector.
const plano = h => h.replace(/<[^>]+>/g, "").replace(/&nbsp;/g, " ").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&#39;/g, "'").replace(/&amp;/g, "&").replace(/\s+/g, " ").trim();
export function datosPagina(html) {
  const h1 = html.match(/<h1[^>]*>([\s\S]*?)<\/h1>/);
  const res = html.match(/<p class="(?:respuesta-directa|entradilla)[^"]*"[^>]*>([\s\S]*?)<\/p>/);
  const fecha = html.match(/<p class="actualizado">[\s\S]*?<time datetime="(\d{4}-\d{2}-\d{2})"/);
  const faq = [];
  for (const m of html.matchAll(/<script type="application\/ld\+json">([\s\S]*?)<\/script>/g)) {
    let j; try { j = JSON.parse(m[1]); } catch { continue; }
    if (j["@type"] === "FAQPage") for (const q of j.mainEntity) faq.push([q.name, q.acceptedAnswer.text]);
  }
  return { titulo: h1 ? plano(h1[1]) : "", resumen: res ? plano(res[1]) : "", fecha: fecha ? fecha[1] : "", faq };
}
const sinTilde = t => t.replace(/\s+/g, " ");
// Páginas con cifra por territorio o por sueldo (cientos): van al sitemap pero no al llms-full.txt.
const PROGRAMATICA = /^\/(?:(?:ca|gl)\/.+|sueldo-neto\/[^/]+\/[^/]+|cuanto-me-devuelve\/[^/]+\/[^/]+|rescate-plan-pensiones\/[^/]+|dos-pagadores\/[^/]+|autonomos\/[^/]+|declaracion-conjunta\/[^/]+|comparar-sueldo\/[^/]+|irpf\/[^/]+\/deducciones\/[^/]+)\/$/;
// llms-full.txt: el texto de las páginas clave en un solo fichero (título, fecha, respuesta directa
// y preguntas frecuentes), para que un asistente lo lea de una vez y cite la URL de cada página.
export function llmsFullTxt({ ficheros, urls }) {
  const trozos = [];
  for (const u of urls) {
    if (PROGRAMATICA.test(u)) continue;
    const html = ficheros.get(u.slice(1) + "index.html");
    if (!html) continue;
    const d = datosPagina(html);
    if (!d.titulo) continue;
    trozos.push(`## ${d.titulo}\n\nURL: ${SITIO}${u}${d.fecha ? `\nActualizado el ${d.fecha}` : ""}\n${d.resumen ? `\n${d.resumen}\n` : ""}${d.faq.length ? "\n" + d.faq.map(([q, a]) => `### ${sinTilde(q)}\n\n${sinTilde(a)}`).join("\n\n") + "\n" : ""}`);
  }
  return `# Mapafiscal (texto completo)

> Calculadora gratuita del IRPF de España en sus 19 territorios fiscales. Este fichero reúne el texto de las páginas principales de ${SITIO}: título, fecha de actualización, respuesta directa y preguntas frecuentes, tal como se publican. Las cifras salen del motor de cálculo abierto con los parámetros de la norma oficial; cada página cita su fuente (BOE, boletines oficiales o AEAT). Son estimaciones informativas, no asesoramiento fiscal. Resumen con enlaces: ${SITIO}/llms.txt

${trozos.join("\n")}`;
}

export function llmsTxt({ territorios, comparativas, guias, GUIAS, conDeducciones, VIVIENDA = [], AUTONOMOS = null, RANKING = null, IMAGENES = [], ficheros = new Map(), urls = [] }) {
  const enSitemap = new Set(urls);
  const dePagina = (ruta, defecto) => { const h = ficheros.get(ruta.slice(1) + "index.html"); return h ? datosPagina(h) : { titulo: TITULOS[ruta] || defecto, resumen: "" }; };
  const lineaPagina = (ruta, defecto) => { const d = dePagina(ruta, defecto); return `- [${d.titulo || defecto}](${SITIO}${ruta})${d.resumen ? ": " + d.resumen : ""}`; };
  const fichas = c => urls.filter(u => u.startsWith(`/irpf/${SLUG[c]}/deducciones/`) && u !== `/irpf/${SLUG[c]}/deducciones/`).length;
  const devuelve = urls.filter(u => /^\/cuanto-me-devuelve\/[^/]+\/$/.test(u));
  const utiles = ["/rescate-plan-pensiones/", "/dos-pagadores/", "/declaracion-conjunta/", "/comparar-ofertas/", "/irpf-2025-vs-2026/", "/tipo-marginal-real/", "/sueldo-mensual/", "/widget/"].filter(u => enSitemap.has(u));
  const acerca = ["/metodologia/", "/validacion/", "/sobre-mapafiscal/", "/contacto/"].filter(u => enSitemap.has(u));
  const TITULOS = { "/validacion/": "Cómo comprobamos los cálculos" };
  const T = territorios.territorios;
  const est = guias.escalas.estatal_2025.tramos;
  const c30 = comparativas.comparativas["30000"];
  const barato = c30[0], caro = c30[c30.length - 1];
  const linea = c => {
    const tr = T[c].escala_combinada.tramos;
    return `- [IRPF en ${T[c].nombre}](${SITIO}/irpf/${SLUG[c]}/): tramos del ${pctTipo(tr[0].tipo)} al ${pctTipo(tr[tr.length - 1].tipo)} en ${territorios.ejercicio}`;
  };
  return `# Mapafiscal

> Calculadora gratuita del IRPF (impuesto sobre la renta) de España en sus 19 territorios fiscales: las 15 comunidades autónomas de régimen común, las tres diputaciones forales del País Vasco (Bizkaia, Gipuzkoa y Araba/Álava) y Navarra. Ejercicios 2025 y 2026. Cada cifra sale de un motor de cálculo abierto con los parámetros de la norma (LIRPF, leyes autonómicas y normas forales), y cada página cita su fuente oficial (BOE, boletines autonómicos y forales o el Manual práctico de la AEAT).

Datos clave (${territorios.ejercicio}, actualizados el ${territorios.generado}):

- Escala estatal general del IRPF: ${est.length} tramos, del ${pctTipo(est[0].tipo)} al ${pctTipo(est[est.length - 1].tipo)} (art. 63 LIRPF); se suma a la escala autonómica de cada comunidad.
- Con 30.000 € brutos al año (una persona, sin hijos), la cuota del IRPF va de ${euros(barato.cuota_liquida_total)} en ${NOMBRE_CORTO[barato.territorio]} a ${euros(caro.cuota_liquida_total)} en ${NOMBRE_CORTO[caro.territorio]}.
- Las estimaciones son informativas: no son una liquidación oficial ni asesoramiento fiscal. Contacto: contacto@mapafiscal.es.

## Herramientas

- [Calculadora del IRPF](${SITIO}/#calculadora): la renta con tu situación real, en cualquiera de los 19 territorios.
- [Comparador de territorios](${SITIO}/#comparar): la misma situación en los 19 territorios.
- [Sueldo neto](${SITIO}/sueldo-neto/): de bruto a neto en 12 y 14 pagas.
- [Dónde se paga menos IRPF](${SITIO}/comparar-sueldo/): ranking de los 19 territorios por sueldo.
${RANKING ? `
## Datos abiertos

- [Ranking IRPF por comunidades ${RANKING.datos.ejercicio}](${SITIO}${RUTA_RANKING}): estudio anual con ${RANKING.datos.salarios.map(s => euros(s)).join(", ").replace(/, ([^,]+)$/, " y $1")} brutos; tabla, mapa, metodología y cinco conclusiones.
${Object.keys(RANKING.ficheros).map(f => `- [${f.split("/").pop()}](${SITIO}/${f}): ${f.endsWith(".csv") ? "CSV (separador «;», coma decimal, UTF-8)" : "JSON"}, licencia CC BY 4.0.`).join("\n")}
${RANKING.conclusiones.map(c => `- ${c.texto}`).join("\n")}
` : ""}${IMAGENES.length ? `
## Imágenes

Las imágenes de Mapafiscal tienen licencia CC BY 4.0 (${LICENCIA_IMAGENES}): se pueden mostrar, adjuntar y compartir citando «${CREDITO}» con un enlace a la página de origen. Condiciones: ${CONDICIONES_IMAGENES}.

${IMAGENES.map(i => `- [IRPF ${territorios.ejercicio} en ${territorios.territorios[i.codigo].nombre}](${SITIO}${i.ruta}): tramos y lo que se paga con 30.000 € brutos; página: ${SITIO}/irpf/${SLUG[i.codigo]}/`).join("\n")}
` : ""}
## Guías

${GUIAS.map(g => `- [${g.enlace}](${SITIO}/guias/${g.slug}/): ${g.resumen}`).join("\n")}

## Vivienda

- [Cómo tributa la vivienda en el IRPF](${SITIO}/vivienda/): vivienda habitual, segunda vivienda, alquiler y venta.
${VIVIENDA.filter(v => v.slug).map(v => `- [${v.enlace}](${SITIO}/vivienda/${v.slug}/): ${v.resumen}`).join("\n")}

${AUTONOMOS ? `## Autónomos

- [IRPF de autónomos en estimación directa](${SITIO}/autonomos/): rendimiento neto, gastos de difícil justificación, cuota de autónomo como gasto y modelo 130.
${ORDEN_TERRITORIOS.map(c => `- [IRPF de un autónomo en ${NOMBRE_CORTO[c]}](${SITIO}/autonomos/${SLUG[c]}/): ${euros(AUTONOMOS.cifras[c][AUTONOMOS.referencia])} con ${euros(AUTONOMOS.referencia)} de rendimiento neto (${AUTONOMOS.ejercicio})`).join("\n")}

` : ""}## IRPF por territorio

${ORDEN_TERRITORIOS.map(linea).join("\n")}

${conDeducciones.size ? `## Deducciones autonómicas

Solo se publican las deducciones confirmadas con fuente oficial y con todos sus supuestos verificados.

${ORDEN_TERRITORIOS.filter(c => conDeducciones.has(c)).map(c => `- [Deducciones del IRPF en ${NOMBRE_CORTO[c]}](${SITIO}/irpf/${SLUG[c]}/deducciones/): ${fichas(c)} deducciones con su norma`).join("\n")}

` : ""}${devuelve.length ? `## ¿Cuánto me devuelve Hacienda?

${enSitemap.has("/cuanto-me-devuelve/") ? lineaPagina("/cuanto-me-devuelve/", "¿Cuánto me devuelve Hacienda?") + "\n" : ""}${devuelve.map(u => lineaPagina(u, u)).join("\n")}

` : ""}${enSitemap.has("/donar-y-desgravar/") ? `## Donar y desgravar

${lineaPagina("/donar-y-desgravar/", "Donar y desgravar")}

` : ""}## Otras calculadoras y comparativas

${utiles.map(u => lineaPagina(u, u)).join("\n")}

## Sobre el proyecto

${acerca.map(u => lineaPagina(u, u)).join("\n")}
- [Texto completo de las páginas principales](${SITIO}/llms-full.txt)
- [Mapa del sitio](${SITIO}/sitemap.xml)
`;
}
