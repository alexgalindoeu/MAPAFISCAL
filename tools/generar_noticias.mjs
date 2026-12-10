// Genera la sección de noticias «El Diario Fiscal» (web/noticias/): portada,
// feed RSS y una página por artículo, a partir de web/noticias/fuente/*.json.
//
// Orden del dueño (09-12-2026, noche): la sección se indexa y entra en el sitemap
// sitemap hasta nueva orden. El aspecto es el de la maqueta aprobada
// (docs/noticias_maqueta.html): portada con distribución tipo Financial
// Times sobre papel cálido, cabecera propia (no la shell de seo_comun).
//
//   node tools/generar_noticias.mjs             escribe los ficheros
//   node tools/generar_noticias.mjs --comprobar compara lo que generaría
//                                               con lo publicado (CI)
//
// Con cero artículos la portada muestra la nota de redacción y el RSS sale
// con el canal vacío: el andamiaje queda publicado y probado desde el día uno.
import { readFileSync, readdirSync, writeFileSync, existsSync, mkdirSync } from "node:fs";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";

const RAIZ = join(dirname(fileURLToPath(import.meta.url)), "..");
const WEB = join(RAIZ, "web");
const FUENTE = join(WEB, "noticias", "fuente");

export const SITIO = "https://mapafiscal.es";
export const SECCIONES = [
  ["normas", "Normas"],
  ["autonomias", "Autonomías"],
  ["autonomos", "Autónomos"],
  ["campana", "Campaña de la Renta"],
  ["motor", "El motor"],
];
const NOMBRE = "El Diario Fiscal";
const LEMA = "por Mapafiscal";

export const esc = s => String(s).replace(/[&<>"]/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));

// ---------------------------------------------------------------- artículos

function validarArticulo(a, fichero) {
  const fallo = campo => { throw new Error(`${fichero}: falta «${campo}»`); };
  if (!a.id || !/^[a-z0-9-]+$/.test(a.id)) fallo("id (slug en minúsculas)");
  if (!a.titulo) fallo("titulo");
  if (!a.fecha || !/^\d{4}-\d{2}-\d{2}$/.test(a.fecha)) fallo("fecha (AAAA-MM-DD)");
  if (!a.seccion || !SECCIONES.some(([s]) => s === a.seccion)) fallo("seccion válida");
  if (a.video && !a.video.youtube) fallo("video.youtube");
  return a;
}

export function leerArticulos(dir = FUENTE) {
  if (!existsSync(dir)) return [];
  return readdirSync(dir).filter(f => f.endsWith(".json") && f !== "mercados.json").sort().map(f =>
    validarArticulo(JSON.parse(readFileSync(join(dir, f), "utf8")), f)
  ).filter(a => a.estado !== "borrador")   // «estado: borrador»: escrito pero aún sin publicar
  .sort((x, y) => y.fecha.localeCompare(x.fecha) || x.titulo.localeCompare(y.titulo));
}

// Cinta de cotizaciones (solo escritorio, orden del dueño del 09-12-2026):
// widget oficial de TradingView con su atribución propia; solo empresas
// españolas (símbolos BME:). Configurada en fuente/mercados.json; sin ese
// fichero, la portada no lleva cinta.
export function leerMercados(dir = FUENTE) {
  const p = join(dir, "mercados.json");
  if (!existsSync(p)) return null;
  const m = JSON.parse(readFileSync(p, "utf8"));
  if (!Array.isArray(m.simbolos) || !m.simbolos.length) throw new Error("mercados.json: «simbolos» vacío");
  for (const s of m.simbolos) {
    if (!/^BME:[A-Z0-9]+$/.test(s.proName)) throw new Error(`mercados.json: «${s.proName}» no es un símbolo BME (solo empresas españolas)`);
    if (!s.titulo) throw new Error(`mercados.json: falta «titulo» en ${s.proName}`);
  }
  return m;
}

const fechaLarga = iso => new Date(`${iso}T12:00:00Z`).toLocaleDateString("es-ES", { day: "numeric", month: "long", year: "numeric", timeZone: "UTC" });
const fechaCorta = iso => iso.split("-").reverse().join("-");

// ------------------------------------------------------------------ shell

const nombreSeccion = s => SECCIONES.find(([x]) => x === s)[1];
const antetitulo = a => `${nombreSeccion(a.seccion)}${a.territorio ? ` · ${esc(a.territorio)}` : ""}`;
const lectura = a => a.lectura_min ? ` · ${a.lectura_min} min de lectura` : "";

// El RSS existe (rss.xml) pero no se enlaza en nada visible (orden del dueño,
// 09-12-2026): solo el <link rel="alternate"> del <head> para lectores de feeds.
export function plantillaCabecera({ seccionActiva = null, articulos = [] } = {}) {
  const enlaces = SECCIONES
    .filter(([s]) => articulos.some(a => a.seccion === s))
    .map(([s, nombre]) => `<a href="/noticias/#seccion-${s}"${s === seccionActiva ? ' class="activa"' : ""}>${nombre}</a>`)
    .join("\n        ");
  const etiqueta = seccionActiva ? "p" : "h1";
  return `<header class="df-cabecera">
  <div class="df-wrap">
    <a class="df-volver marca" href="/"><span class="df-volver-pre">Vuelve a</span><svg class="marca-ico" viewBox="0 0 101 82" aria-hidden="true"><polygon class="marca-m" points="2,80 16,4 28,4 54,30 46,41 24,20 17,80"/><polygon class="marca-m" points="72,2 83,2 99,80 85,80 75,30"/><polygon class="marca-m-tu" points="31,80 46,80 87,24 79,10"/></svg><span class="marca-txt"><span class="sr-only">M</span>apafiscal</span></a>
    <div class="df-cab-fila">
      <${etiqueta} class="df-nombre"><a href="/noticias/"><span class="df-dg" aria-hidden="true"></span>${NOMBRE}</a></${etiqueta}>
      <a class="df-cab-calc" href="/index.html#calculadora">Calcula tu IRPF</a>
    </div>
    <nav class="df-secciones" aria-label="Secciones del periódico">
      <div class="df-secciones-in">
        <a href="/noticias/"${seccionActiva === null ? ' class="activa" aria-current="page"' : ""}>Portada</a>
        ${enlaces}
      </div>
    </nav>
  </div>
</header>`;
}

const PIE = `<footer class="df-pie">
  <div class="df-wrap">
    <p class="df-pie-marca"><b>${NOMBRE}</b> · ${LEMA}</p>
    <p>Estimaciones informativas con fuente oficial; no es asesoramiento fiscal.</p>
    <p class="df-pie-nav"><a href="/noticias/">Portada del Diario</a><a href="/">Mapafiscal</a><a href="/legal/aviso-legal.html">Aviso legal</a><a href="/legal/privacidad.html">Privacidad</a></p>
  </div>
</footer>`;

const FAVICON = `<link rel="alternate" type="application/rss+xml" title="${NOMBRE}" href="/noticias/rss.xml">
<link rel="icon" href="/favicon.svg" type="image/svg+xml">
<link rel="manifest" href="/manifest.webmanifest">
<script>try{var t=localStorage.getItem("mf-tema");if(t==="light"||t==="dark")document.documentElement.setAttribute("data-theme",t)}catch(e){}</script>
<link rel="preload" href="/fonts/archivo-latin-var.woff2" as="font" type="font/woff2" crossorigin>
<link rel="stylesheet" href="/css/mapafiscal.css">
<link rel="stylesheet" href="/css/noticias.css">`;

function plantillaPagina({ titulo, descripcion, ruta, cuerpo, cabeza = "" }) {
  return `<!doctype html>
<html lang="es">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<title>${esc(titulo.includes(NOMBRE) ? titulo : `${titulo} | ${NOMBRE}`)}</title>
<meta name="description" content="${esc(descripcion)}">
<link rel="canonical" href="${SITIO}${ruta}">
<meta name="robots" content="index, follow, max-image-preview:large">
<meta name="theme-color" content="#1f3fc4">
<meta name="color-scheme" content="light dark">
${cabeza}${FAVICON}
</head>
<body class="df">
<a class="df-saltar" href="#contenido">Saltar al contenido</a>
${cuerpo}
${PIE}
</body>
</html>`;
}

// ---------------------------------------------------------------- piezas

// Fachada de vídeo: miniatura y botón; el iframe (youtube-nocookie) solo tras el clic.
const SCRIPT_VIDEO = `<script>document.addEventListener("click",function(e){var a=e.target.closest&&e.target.closest("a[data-yt]");if(!a)return;e.preventDefault();var f=document.createElement("iframe");f.src="https://www.youtube-nocookie.com/embed/"+encodeURIComponent(a.dataset.yt)+"?autoplay=1";f.title=a.getAttribute("aria-label");f.allow="autoplay; encrypted-media; picture-in-picture";f.allowFullscreen=true;a.replaceWith(f)});</script>`;

function videoFachada(v, titulo) {
  if (!v) return "";
  return `<div class="df-video">
      <a class="df-video-a" href="https://www.youtube.com/watch?v=${esc(v.youtube)}" data-yt="${esc(v.youtube)}" aria-label="Reproducir el vídeo: ${esc(titulo)}" style="background-image:url(https://i.ytimg.com/vi/${esc(v.youtube)}/hqdefault.jpg)">
        <span class="df-play" aria-hidden="true"></span>
      </a>
      <p class="df-video-et">Vídeo${v.duracion ? ` · ${esc(v.duracion)}` : ""} · YouTube</p>
    </div>`;
}

function fuentePie(a) {
  if (!a.fuente) return "";
  const nombre = a.fuente_url ? `<a href="${esc(a.fuente_url)}" rel="noopener">${esc(a.fuente)}</a>` : esc(a.fuente);
  return `<p class="df-fuente"><b>Fuente:</b> ${nombre}. Cifras verificadas con el motor de Mapafiscal.</p>`;
}

function imagenHtml(img, { carga = "lazy", clase = "" } = {}) {
  if (!img) return "";
  return `<img${clase ? ` class="${clase}"` : ""} src="${esc(img.src)}" alt="${esc(img.alt || "")}" width="${img.ancho || 1200}" height="${img.alto || 630}" loading="${carga}"${carga === "eager" ? ' fetchpriority="high"' : ""}>`;
}

// -------------------------------------------------------------- portada

function notaRedaccion() {
  return `<main id="contenido" class="df-wrap">
  <section class="df-nota" aria-labelledby="df-nota-tit">
    <p class="df-kicker"><span class="df-dg" aria-hidden="true"></span>Nota de redacción</p>
    <h2 id="df-nota-tit">El primer número está en preparación</h2>
    <p><em>${NOMBRE}</em> contará lo que cambia en tus impuestos —normas nuevas, tramos, deducciones y campañas— con cada cifra calculada por el motor de Mapafiscal y su fuente oficial al lado: BOE, boletines autonómicos y forales. Sin opiniones, al céntimo.</p>
    <p>Mientras llega el primer número, puedes usar las herramientas: <a href="/index.html#calculadora">calcula tu IRPF</a>, <a href="/comparar-sueldo/">compara territorios</a> o consulta el <a href="/irpf/">IRPF de tu comunidad</a>.</p>
  </section>
</main>`;
}

// Recuadro fijo de la portada: lleva siempre contenido (nunca un bloque vacío).
const HERRAMIENTAS = `<aside class="df-herr" aria-labelledby="df-herr-t">
      <h2 id="df-herr-t" class="df-bloque-tit">Calcula lo tuyo</h2>
      <ul>
        <li><a href="/index.html#calculadora"><b>Calculadora de IRPF</b><span>Tu renta en los 19 territorios</span></a></li>
        <li><a href="/comparar-sueldo/"><b>Compara tu sueldo</b><span>Lo que te queda en cada comunidad</span></a></li>
        <li><a href="/irpf/"><b>IRPF de tu comunidad</b><span>Tramos, mínimos y deducciones</span></a></li>
      </ul>
    </aside>`;

function portadaConArticulos(articulos) {
  const [principal, ...resto] = articulos;
  const seccionesConArticulo = SECCIONES.filter(([s]) => articulos.some(a => a.seccion === s));
  const anclas = seccionesConArticulo.map(([s]) => `<span id="seccion-${s}" class="df-ancla"></span>`).join("");
  const href = a => `/noticias/${esc(a.id)}/`;
  const principalHtml = `<article class="df-principal">
      <a class="df-principal-a" href="${href(principal)}">
        ${principal.imagen ? `<span class="df-principal-img">${imagenHtml(principal.imagen, { carga: "eager" })}</span>` : ""}
        <span class="df-principal-txt">
          <span class="df-kicker"><span class="df-dg" aria-hidden="true"></span>${antetitulo(principal)}</span>
          <h2>${esc(principal.titulo)}</h2>
          ${principal.entradilla ? `<span class="df-entradilla">${esc(principal.entradilla)}</span>` : ""}
          <span class="df-leer">Leer el artículo<span aria-hidden="true"> →</span></span>
          <span class="df-meta">${fechaLarga(principal.fecha)}${lectura(principal)}</span>
        </span>
      </a>
    </article>`;
  const restoHtml = resto.length ? `<section class="df-mas" aria-labelledby="df-mas-t">
    <h2 id="df-mas-t" class="df-bloque-tit">Más noticias</h2>
    <ul class="df-lista">${resto.map(a => `
      <li><a href="${href(a)}">
        <span class="df-lista-txt"><span class="df-kicker">${antetitulo(a)}</span><b class="df-tit">${esc(a.titulo)}</b><span class="df-meta">${fechaCorta(a.fecha)}${lectura(a)}</span></span>
        ${a.imagen ? imagenHtml(a.imagen, { clase: "df-mini" }) : ""}
      </a></li>`).join("")}
    </ul>
  </section>` : "";
  return `<main id="contenido" class="df-wrap">
  ${anclas}
  <div class="df-portada">
    ${principalHtml}
    ${HERRAMIENTAS}
  </div>
  ${restoHtml}
</main>`;
}

// Cinta transparente sobre el papel; el tema (claro/oscuro) se decide en el navegador
// según el del sitio, así que el script del widget se crea al vuelo. Atribución
// de TradingView pequeña e integrada (obligatoria). Solo escritorio (CSS).
function cintaMercados(m) {
  if (!m) return "";
  const config = {
    symbols: m.simbolos.map(s => ({ proName: s.proName, title: s.titulo })),
    showSymbolLogo: true,
    isTransparent: true,
    displayMode: "adaptive",
    colorTheme: "light",
    locale: "es",
  };
  const json = JSON.stringify(config).replace(/</g, "\\u003c");
  return `<div class="df-wrap"><div class="df-mercados" aria-label="${esc(m.rotulo || "Cotizaciones")}" role="region">
    <div class="tradingview-widget-container">
      <div class="tradingview-widget-container__widget"></div>
    </div>
    <p class="df-mercados-nota">${esc(m.rotulo || "Cotizaciones")} · <a href="https://www.tradingview.com/" rel="noopener nofollow">Cotizaciones de TradingView</a></p>
    <script>(function(){if(!matchMedia("(min-width:860px)").matches)return;var c=${json},t=document.documentElement.getAttribute("data-theme");c.colorTheme=(t?t==="dark":matchMedia("(prefers-color-scheme: dark)").matches)?"dark":"light";var s=document.createElement("script");s.src="https://s3.tradingview.com/external-embedding/embed-widget-ticker-tape.js";s.async=true;s.text=JSON.stringify(c);document.currentScript.parentNode.querySelector(".tradingview-widget-container").appendChild(s)})();</script>
  </div></div>`;
}

// Metadatos de la portada: Open Graph, Twitter y una CollectionPage con la lista de noticias.
function cabezaPortada(articulos, descripcion) {
  const url = `${SITIO}/noticias/`;
  const titulo = `${NOMBRE}: noticias fiscales calculadas`;
  const img = SITIO + (articulos[0]?.imagen?.src || "/og.png");
  const ld = { "@context": "https://schema.org", "@type": "CollectionPage", name: titulo, description: descripcion, url, inLanguage: "es",
    publisher: { "@type": "Organization", name: "Mapafiscal", url: SITIO + "/" },
    mainEntity: { "@type": "ItemList", itemListElement: articulos.map((a, i) => ({ "@type": "ListItem", position: i + 1, url: `${url}${a.id}/`, name: a.titulo })) } };
  return [`<meta property="og:type" content="website">`, `<meta property="og:title" content="${esc(titulo)}">`,
    `<meta property="og:description" content="${esc(descripcion)}">`, `<meta property="og:url" content="${url}">`,
    `<meta property="og:image" content="${esc(img)}">`, `<meta name="twitter:card" content="summary_large_image">`,
    `<meta name="twitter:image" content="${esc(img)}">`,
    `<script type="application/ld+json">${JSON.stringify(ld).replace(/</g, "\\u003c")}</script>`].join("\n") + "\n";
}

export function plantillaPortada(articulos) {
  const mercados = leerMercados();
  const descripcion = "El Diario Fiscal, por Mapafiscal: lo que cambia en tus impuestos, con cada cifra calculada por el motor y su fuente oficial al lado.";
  const cuerpo = plantillaCabecera({ articulos })
    + cintaMercados(mercados)
    + (articulos.length ? portadaConArticulos(articulos) : notaRedaccion());
  return plantillaPagina({
    titulo: `${NOMBRE}: noticias fiscales calculadas`,
    descripcion,
    ruta: "/noticias/",
    cuerpo,
    cabeza: cabezaPortada(articulos, descripcion),
  });
}

// ------------------------------------------------------ página de artículo

// Bloques del cuerpo: p, h2, cita, tabla ({cabecera:[], filas:[[]]}) y widget (calculadora
// incrustada; p. ej. "premio-loteria" → <div data-premio-loteria>, con su script en «scripts»).
function bloque(b) {
  const html = esc(b.texto ?? "");
  if (b.tipo === "h2") return `<h2>${html}</h2>`;
  if (b.tipo === "cita") return `<blockquote>${html}</blockquote>`;
  if (b.tipo === "tabla") return `<div class="df-tabla" tabindex="0" role="region" aria-label="${esc(b.titulo || "Tabla")}"><table>${b.titulo ? `<caption>${esc(b.titulo)}</caption>` : ""}
    <thead><tr>${(b.cabecera || []).map(c => `<th scope="col">${esc(c)}</th>`).join("")}</tr></thead>
    <tbody>${(b.filas || []).map(f => `<tr>${f.map((c, i) => i ? `<td>${esc(c)}</td>` : `<th scope="row">${esc(c)}</th>`).join("")}</tr>`).join("")}</tbody></table></div>`;
  if (b.tipo === "widget" && /^[a-z0-9-]+$/.test(b.widget || "")) return `<div class="df-widget" data-${b.widget}></div>`;
  return `<p>${html}</p>`;
}

function faqHtml(faq) {
  if (!faq || !faq.length) return "";
  return `<section class="df-faq" aria-labelledby="df-faq-t"><h2 id="df-faq-t">Preguntas frecuentes</h2>
    ${faq.map(q => `<div class="df-faq-p"><h3>${esc(q.pregunta)}</h3><p>${esc(q.respuesta)}</p></div>`).join("\n    ")}</section>`;
}

// Metadatos para buscadores, redes y asistentes: Open Graph, NewsArticle (con la fuente
// oficial en «citation») y FAQPage, alineados con lo que se ve en la página.
function cabezaArticulo(a) {
  const url = `${SITIO}/noticias/${a.id}/`, img = a.imagen ? SITIO + a.imagen.src : null;
  const desc = a.descripcion || a.entradilla || a.titulo;
  const art = { "@context": "https://schema.org", "@type": "NewsArticle", headline: a.titulo, description: desc,
    datePublished: a.fecha, dateModified: a.fecha, inLanguage: "es", mainEntityOfPage: url,
    author: { "@type": "Organization", name: "Mapafiscal", url: SITIO + "/" },
    publisher: { "@type": "Organization", name: "Mapafiscal", url: SITIO + "/" } };
  if (img) art.image = [img];
  if (a.fuente) art.citation = a.fuente_url ? { "@type": "CreativeWork", name: a.fuente, url: a.fuente_url } : a.fuente;
  if (a.respuesta_corta) art.abstract = a.respuesta_corta;
  const ld = [art];
  if (a.faq && a.faq.length) ld.push({ "@context": "https://schema.org", "@type": "FAQPage",
    mainEntity: a.faq.map(q => ({ "@type": "Question", name: q.pregunta, acceptedAnswer: { "@type": "Answer", text: q.respuesta } })) });
  const j = o => JSON.stringify(o).replace(/</g, "\\u003c");
  return [`<meta property="og:type" content="article">`, `<meta property="og:title" content="${esc(a.titulo_seo || a.titulo)}">`,
    `<meta property="og:description" content="${esc(desc)}">`, `<meta property="og:url" content="${url}">`,
    img ? `<meta property="og:image" content="${esc(img)}">` : "", img ? `<meta property="og:image:alt" content="${esc(a.imagen.alt || "")}">` : "",
    img ? `<meta name="twitter:card" content="summary_large_image">` : "", img ? `<meta name="twitter:image" content="${esc(img)}">` : "",
    ...ld.map(o => `<script type="application/ld+json">${j(o)}</script>`)].filter(Boolean).join("\n") + "\n";
}

export function plantillaArticulo(a) {
  const cuerpoHtml = (a.cuerpo || []).map(bloque).join("\n    ");
  // «respuesta_corta» no se pinta (orden del dueño): solo va como «abstract» en el JSON-LD.
  const cuerpo = `${plantillaCabecera({ seccionActiva: a.seccion, articulos: [a] })}
<main id="contenido" class="df-wrap df-articulo">
  <p class="df-migas"><a href="/noticias/">← Portada del Diario</a></p>
  <article>
    <header class="df-art-cab">
      <p class="df-kicker"><span class="df-dg" aria-hidden="true"></span>${antetitulo(a)}</p>
      <h1>${esc(a.titulo)}</h1>
      ${a.entradilla ? `<p class="df-entradilla">${esc(a.entradilla)}</p>` : ""}
      <p class="df-firma"><b>Mapafiscal</b> · <time datetime="${a.fecha}">${fechaLarga(a.fecha)}</time>${lectura(a)}</p>
    </header>
    ${a.imagen ? `<figure class="df-figura">${imagenHtml(a.imagen, { carga: "eager" })}</figure>` : ""}
    ${videoFachada(a.video, a.titulo)}
    ${cuerpoHtml ? `<div class="df-cuerpo">
    ${cuerpoHtml}
    </div>` : ""}
    ${faqHtml(a.faq)}
    ${fuentePie(a)}
  </article>
  <aside class="df-cta" aria-label="Sigue leyendo">
    <p><b>¿Y en tu caso?</b> Calcula tu IRPF con tu sueldo y tu comunidad, al céntimo.</p>
    <p class="df-cta-enl"><a class="df-boton" href="/index.html#calculadora">Abrir la calculadora</a><a href="/noticias/">Más noticias del Diario →</a></p>
  </aside>
</main>
${a.video ? SCRIPT_VIDEO + "\n" : ""}${(a.scripts || []).filter(src => /^\/js\/[a-z0-9-]+\.js$/.test(src)).map(src => `<script src="${esc(src)}" defer></script>`).join("\n")}`;
  return plantillaPagina({
    titulo: a.titulo_seo || a.titulo,
    descripcion: a.descripcion || a.entradilla || a.titulo,
    ruta: `/noticias/${a.id}/`,
    cuerpo,
    cabeza: cabezaArticulo(a),
  });
}

// ------------------------------------------------------------------- RSS

export function plantillaRss(articulos) {
  const items = articulos.map(a => `<item>
    <title>${esc(a.titulo)}</title>
    <link>${SITIO}/noticias/${esc(a.id)}/</link>
    <guid isPermaLink="true">${SITIO}/noticias/${esc(a.id)}/</guid>
    <pubDate>${new Date(`${a.fecha}T12:00:00Z`).toUTCString()}</pubDate>
    <description>${esc(a.entradilla || a.titulo)}</description>
  </item>`).join("\n");
  return `<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0">
<channel>
<title>${NOMBRE} — por Mapafiscal</title>
<link>${SITIO}/noticias/</link>
<description>Lo que cambia en tus impuestos, con cada cifra calculada por el motor de Mapafiscal y su fuente oficial al lado.</description>
<language>es</language>
<lastBuildDate>${articulos.length ? new Date(`${articulos[0].fecha}T12:00:00Z`).toUTCString() : "Thu, 01 Jan 1970 12:00:00 GMT"}</lastBuildDate>
${items}</channel>
</rss>
`;
}

// ------------------------------------------------------------ escritura

export function generar() {
  const articulos = leerArticulos();
  return {
    "noticias/index.html": plantillaPortada(articulos),
    "noticias/rss.xml": plantillaRss(articulos),
    ...Object.fromEntries(articulos.map(a => [`noticias/${a.id}/index.html`, plantillaArticulo(a)])),
  };
}

const aviso = f => { throw new Error(`generar_noticias: la ruta generada escapa de web/: ${f}`); };

export function escribir(ficheros, raiz = WEB) {
  for (const [f, contenido] of Object.entries(ficheros)) {
    if (!f.startsWith("noticias/") || f.includes("..")) aviso(f);
    mkdirSync(dirname(join(raiz, f)), { recursive: true });
    writeFileSync(join(raiz, f), contenido);
  }
}

export function comprobar(raiz = WEB) {
  const ficheros = generar();
  for (const [f, contenido] of Object.entries(ficheros)) {
    const p = join(raiz, f);
    if (!existsSync(p)) throw new Error(`generar_noticias --comprobar: falta ${f}`);
    const publicado = readFileSync(p, "utf8");
    if (publicado !== contenido) throw new Error(`generar_noticias --comprobar: ${f} está desfasado; ejecuta «node tools/generar_noticias.mjs»`);
  }
  return Object.keys(ficheros);
}

export function main(argv = process.argv.slice(2)) {
  if (argv.includes("--comprobar")) {
    const ficheros = comprobar();
    console.log(`generar_noticias --comprobar: OK (${ficheros.length} ficheros al día)`);
    return;
  }
  const ficheros = generar();
  escribir(ficheros);
  console.log(`generar_noticias: ${Object.keys(ficheros).length} ficheros escritos en web/noticias/`);
}

if (process.argv[1] && import.meta.url.endsWith(process.argv[1].split(/[\\/]/).pop())) {
  main();
}
