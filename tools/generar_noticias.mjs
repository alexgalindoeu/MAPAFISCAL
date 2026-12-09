// Genera la sección de noticias «El Diario Fiscal» (web/noticias/): portada,
// feed RSS y una página por artículo, a partir de web/noticias/fuente/*.json.
//
// Orden del dueño (09-12-2026): la sección sale con noindex y fuera del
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

export function plantillaCabecera({ seccionActiva = null, articulos = [] } = {}) {
  const enlaces = SECCIONES
    .filter(([s]) => articulos.some(a => a.seccion === s))
    .map(([s, nombre]) => `<a href="/noticias/#seccion-${s}"${s === seccionActiva ? ' class="activa" aria-current="page"' : ""}>${nombre}</a>`)
    .join("\n      ");
  return `<div class="df-wrap">
  <header class="df-cabecera">
    <h1 class="df-nombre"><span class="df-dg" aria-hidden="true"></span><a href="/noticias/">${NOMBRE}</a></h1>
    <div class="df-filete" aria-hidden="true"></div>
    <nav class="df-secciones" aria-label="Secciones del periódico">
      <a href="/noticias/"${seccionActiva === null ? ' class="activa" aria-current="page"' : ""}>Portada</a>
      ${enlaces}
      <a href="/noticias/rss.xml">RSS</a>
    </nav>
  </header>
</div>`;
}

const PIE = `<footer class="df-pie">
  <div class="df-wrap">
    <p><b>${NOMBRE}</b> · ${LEMA}. Estimaciones informativas con fuente oficial; no es asesoramiento fiscal.</p>
    <p class="df-pie-nav"><a href="/">← Mapafiscal</a> · <a href="/noticias/rss.xml">RSS</a> · <a href="/legal/aviso-legal.html">Aviso legal</a> · <a href="/legal/privacidad.html">Privacidad</a></p>
  </div>
</footer>`;

const FAVICON = `<link rel="icon" href="/favicon.svg" type="image/svg+xml">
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
<title>${esc(titulo)} | ${NOMBRE}</title>
<meta name="description" content="${esc(descripcion)}">
<link rel="canonical" href="${SITIO}${ruta}">
<!-- Orden del dueño (09-12-2026): la sección de noticias no se indexa de momento. -->
<meta name="robots" content="noindex, follow">
<meta name="theme-color" content="#1f3fc4">
<meta name="color-scheme" content="light dark">
${cabeza}${FAVICON}
</head>
<body class="df">
${cuerpo}
${PIE}
</body>
</html>`;
}

// ---------------------------------------------------------------- piezas

function videoFachada(v, titulo) {
  if (!v) return "";
  return `<div class="df-video">
        <a class="df-video-a" href="https://www.youtube.com/watch?v=${esc(v.youtube)}" data-yt="${esc(v.youtube)}" aria-label="Reproducir el vídeo: ${esc(titulo)}">
          <span class="df-play" aria-hidden="true"></span>
        </a>
        <p class="df-video-et"><span>Vídeo${v.duracion ? ` · ${esc(v.duracion)}` : ""}</span><span>YouTube · Mapafiscal</span></p>
      </div>`;
}

function fuentePie(a) {
  if (!a.fuente) return "";
  return `<p class="df-fuente"><b>FUENTE:</b> ${esc(a.fuente)}
      <span class="df-meta">${fechaCorta(a.fecha)} · MAPAFISCAL · VERIFICADO CON EL MOTOR</span></p>`;
}

// -------------------------------------------------------------- portada

function notaRedaccion() {
  return `<main class="df-wrap">
  <section class="df-nota" aria-labelledby="df-nota-tit">
    <p class="df-kicker"><span class="df-dg" aria-hidden="true"></span> Nota de redacción</p>
    <h2 id="df-nota-tit">El primer número está en preparación</h2>
    <p><em>${NOMBRE}</em> contará lo que cambia en tus impuestos —normas nuevas, tramos, deducciones y campañas— con cada cifra calculada por el motor de Mapafiscal y su fuente oficial al lado: BOE, boletines autonómicos y forales. Sin opiniones, al céntimo.</p>
    <p>Mientras llega el primer número, puedes usar las herramientas: <a href="/index.html#calculadora">calcula tu IRPF</a>, <a href="/comparar-sueldo/">compara territorios</a> o consulta el <a href="/irpf/">IRPF de tu comunidad</a>.</p>
    <p class="df-meta">También en <a href="/noticias/rss.xml">RSS</a> desde el primer artículo.</p>
  </section>
</main>`;
}

function portadaConArticulos(articulos) {
  const [principal, ...resto] = articulos;
  const alDia = resto.slice(0, 4);
  const seccionesConArticulo = SECCIONES.filter(([s]) => articulos.some(a => a.seccion === s));
  const anclas = seccionesConArticulo.map(([s]) => `<span id="seccion-${s}" aria-hidden="true"></span>`).join("");
  const alDiaHtml = alDia.length ? `<aside class="df-rail-izq">
      <h3 class="df-bloque-tit">Al día</h3>
      <div class="df-aldia">
        <ul>${alDia.map(a => `<li>
            <p class="df-kicker">${SECCIONES.find(([s]) => s === a.seccion)[1]}${a.territorio ? ` · ${esc(a.territorio)}` : ""}</p>
            <p class="df-tit"><a href="/noticias/${esc(a.id)}/">${esc(a.titulo)}</a></p>
            <span class="df-meta">${fechaCorta(a.fecha)}${a.lectura_min ? ` · ${a.lectura_min} min` : ""}</span>
          </li>`).join("")}
        </ul>
      </div>
    </aside>` : "";
  const principalHtml = `<article class="df-pluma">
      <p class="df-kicker"><span class="df-dg" aria-hidden="true"></span> ${SECCIONES.find(([s]) => s === principal.seccion)[1]}${principal.territorio ? ` · ${esc(principal.territorio)}` : ""}</p>
      <h2><a href="/noticias/${esc(principal.id)}/">${esc(principal.titulo)}</a></h2>
      ${principal.entradilla ? `<p class="df-entradilla">${esc(principal.entradilla)}</p>` : ""}
      <p class="df-firma"><b>Por Mapafiscal</b> · ${fechaCorta(principal.fecha)}${principal.lectura_min ? ` · Lectura ${principal.lectura_min} min` : ""}</p>
      ${videoFachada(principal.video, principal.titulo)}
      ${fuentePie(principal)}
    </article>`;
  const railDerHtml = `<aside class="df-rail-der">
      <h3 class="df-bloque-tit">Lo más leído</h3>
      <div class="df-leidas">
        <ol>${resto.slice(0, 5).map(a => `<li><p class="df-tit"><a href="/noticias/${esc(a.id)}/">${esc(a.titulo)}</a></p></li>`).join("")}
        </ol>
      </div>
    </aside>`;
  return `<main class="df-wrap">
  ${anclas}
  <div class="df-portada">
    ${alDiaHtml}
    ${principalHtml}
    ${railDerHtml}
  </div>
</main>`;
}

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
  return `<div class="df-wrap"><div class="df-mercados">
    <div class="tradingview-widget-container">
      <div class="tradingview-widget-container__widget"></div>
      <script type="text/javascript" src="https://s3.tradingview.com/external-embedding/embed-widget-ticker-tape.js" async>${json}</script>
    </div>
    <p class="df-mercados-nota">${esc(m.rotulo || "Cotizaciones")} · <a href="https://www.tradingview.com/" rel="noopener nofollow">Cotizaciones de TradingView</a></p>
  </div></div>`;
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
  });
}

// ------------------------------------------------------ página de artículo

// Bloques del cuerpo: p, h2, cita, tabla ({cabecera:[], filas:[[]]}) y widget (calculadora
// incrustada; p. ej. "premio-loteria" → <div data-premio-loteria>, con su script en «scripts»).
function bloque(b) {
  const html = esc(b.texto ?? "");
  if (b.tipo === "h2") return `<h2>${html}</h2>`;
  if (b.tipo === "cita") return `<blockquote>${html}</blockquote>`;
  if (b.tipo === "tabla") return `<div class="df-tabla"><table>${b.titulo ? `<caption>${esc(b.titulo)}</caption>` : ""}
    <thead><tr>${(b.cabecera || []).map(c => `<th scope="col">${esc(c)}</th>`).join("")}</tr></thead>
    <tbody>${(b.filas || []).map(f => `<tr>${f.map((c, i) => i ? `<td>${esc(c)}</td>` : `<th scope="row">${esc(c)}</th>`).join("")}</tr>`).join("")}</tbody></table></div>`;
  if (b.tipo === "widget" && /^[a-z0-9-]+$/.test(b.widget || "")) return `<div class="df-widget" data-${b.widget}></div>`;
  return `<p>${html}</p>`;
}

function faqHtml(faq) {
  if (!faq || !faq.length) return "";
  return `<section class="df-faq" aria-labelledby="df-faq-t"><h2 id="df-faq-t">Preguntas frecuentes</h2>
    ${faq.map(q => `<h3>${esc(q.pregunta)}</h3><p>${esc(q.respuesta)}</p>`).join("\n    ")}</section>`;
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
    img ? `<meta name="twitter:card" content="summary_large_image">` : "",
    ...ld.map(o => `<script type="application/ld+json">${j(o)}</script>`)].filter(Boolean).join("\n") + "\n";
}

export function plantillaArticulo(a) {
  const cuerpoHtml = (a.cuerpo || []).map(bloque).join("\n  ");
  const cuerpo = `${plantillaCabecera({ seccionActiva: a.seccion, articulos: [a] })}
<main class="df-wrap df-articulo">
  <article>
    <p class="df-kicker"><span class="df-dg" aria-hidden="true"></span> ${SECCIONES.find(([s]) => s === a.seccion)[1]}${a.territorio ? ` · ${esc(a.territorio)}` : ""}</p>
    <h1>${esc(a.titulo)}</h1>
    ${a.entradilla ? `<p class="df-entradilla">${esc(a.entradilla)}</p>` : ""}
    ${a.respuesta_corta ? `<p class="df-respuesta"><b>En resumen:</b> ${esc(a.respuesta_corta)}</p>` : ""}
    <p class="df-firma"><b>Por Mapafiscal</b> · ${fechaLarga(a.fecha)}${a.lectura_min ? ` · Lectura ${a.lectura_min} min` : ""}</p>
    ${videoFachada(a.video, a.titulo)}
    ${cuerpoHtml ? `<div class="df-cuerpo">
    ${cuerpoHtml}
    </div>` : ""}
    ${a.imagen ? `<figure class="df-figura"><img src="${esc(a.imagen.src)}" alt="${esc(a.imagen.alt || "")}" width="${a.imagen.ancho || 1200}" height="${a.imagen.alto || 630}" loading="lazy"></figure>` : ""}
    ${faqHtml(a.faq)}
    ${fuentePie(a)}
  </article>
</main>
${(a.scripts || []).filter(src => /^\/js\/[a-z0-9-]+\.js$/.test(src)).map(src => `<script src="${esc(src)}" defer></script>`).join("\n")}`;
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
