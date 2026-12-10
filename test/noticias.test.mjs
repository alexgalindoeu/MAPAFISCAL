// El Diario Fiscal (tools/generar_noticias.mjs): portada, RSS y páginas de
// artículo de web/noticias/, con cero artículos publicados por ahora.
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { plantillaPortada, plantillaArticulo, plantillaRss, generar, comprobar, leerMercados } from "../tools/generar_noticias.mjs";

const articulo = {
  id: "prueba-unidad",
  seccion: "normas",
  territorio: "Comunitat Valenciana",
  titulo: "Titular de prueba <y escapado>",
  entradilla: "Entradilla de prueba.",
  fecha: "2026-12-09",
  lectura_min: 4,
  video: { youtube: "abc123", duracion: "12:31" },
  fuente: "Ley de prueba, art. 1 (BOE)",
  cuerpo: [{ tipo: "p", texto: "Párrafo <con> caracteres." }, { tipo: "h2", texto: "Apartado" }],
};

test("Portada sin artículos: nota de redacción, indexable y sin piezas falsas", () => {
  const p = plantillaPortada([]);
  assert.match(p, /<meta name="robots" content="index, follow, max-image-preview:large">/);
  assert.match(p, /El Diario Fiscal/);
  assert.match(p, /El primer número está en preparación/);
  assert.match(p, /<link rel="alternate" type="application\/rss\+xml"[^>]*href="\/noticias\/rss\.xml">/);
  assert.ok(!p.includes("df-video-a"), "sin vídeo si no hay artículos");
  assert.ok(!p.includes("/noticias/prueba"), "sin enlaces a artículos inexistentes");
  // Las secciones solo se enlazan cuando tienen artículos: ni enlaces muertos.
  assert.ok(!p.includes("#seccion-normas"));
});

test("Portada con artículos: principal con imagen y enlace, lista con miniatura", () => {
  const img = { src: "/img/noticias/x.png", alt: "Alt", ancho: 1200, alto: 630 };
  const p = plantillaPortada([{ ...articulo, imagen: img }, { ...articulo, id: "segundo", titulo: "Segundo", fecha: "2026-12-08", imagen: img }]);
  assert.match(p, /<a class="df-principal-a" href="\/noticias\/prueba-unidad\/">[\s\S]*?<img[^>]+src="\/img\/noticias\/x\.png"[\s\S]*?Leer el artículo/);
  assert.match(p, /Más noticias/);
  assert.match(p, /class="df-mini"/);
  assert.match(p, /href="\/noticias\/segundo\//);
  assert.ok(!p.includes("Titular de prueba <y"), "el titular se escapa");
  assert.match(p, /Titular de prueba &lt;y escapado&gt;/);
  assert.equal((p.match(/<h1[ >]/g) || []).length, 1, "h1 único");
  assert.match(p, /<title>El Diario Fiscal: noticias fiscales calculadas<\/title>/, "sin repetir la marca");
  assert.match(p, /og:image" content="https:\/\/mapafiscal\.es\/img\/noticias\/x\.png"/);
  assert.match(p, /twitter:image/);
  assert.match(p, /"@type":"CollectionPage"/);
  assert.match(p, /"position":2,"url":"https:\/\/mapafiscal\.es\/noticias\/segundo\/"/);
  assert.match(p, /href="#contenido">Saltar al contenido/);
});

test("Sin bloques vacíos ni RSS visible", () => {
  const p = plantillaPortada([articulo]);
  assert.ok(!p.includes("Más noticias"), "sin resto no hay bloque «Más noticias»");
  assert.ok(!/Lo más leído|Al día/.test(p), "sin bloques de relleno");
  assert.doesNotMatch(p, /<ul[^>]*>\s*<\/ul>|<ol[^>]*>\s*<\/ol>/, "ninguna lista vacía");
  for (const h of [p, plantillaPortada([]), plantillaArticulo(articulo)]) {
    assert.equal((h.match(/rss\.xml/g) || []).length, 1, "solo el <link rel=alternate>");
    assert.doesNotMatch(h, /<a [^>]*rss\.xml/, "ningún enlace visible al RSS");
  }
});

test("Página de artículo: fachada de vídeo, cuerpo y fuente", () => {
  const p = plantillaArticulo(articulo);
  assert.match(p, /<meta name="robots" content="index, follow, max-image-preview:large">/);
  assert.match(p, /<h1>[^<]+<\/h1>/);
  assert.match(p, /data-yt="abc123"/);
  assert.match(p, /Párrafo &lt;con&gt; caracteres\./);
  assert.match(p, /<h2>Apartado<\/h2>/);
  assert.match(p, /df-fuente/);
  assert.match(p, /href="\/noticias\/"[^>]*>← Portada del Diario/);
  assert.match(p, /href="\/index\.html#calculadora"/);
  assert.match(p, /youtube-nocookie/, "fachada de vídeo con iframe tras el clic");
});

test("RSS: canal válido, vacío sin artículos y con item con artículo", () => {
  const vacio = plantillaRss([]);
  assert.match(vacio, /^<\?xml version="1\.0"/);
  assert.match(vacio, /<rss version="2\.0">/);
  assert.ok(!vacio.includes("<item>"));
  const con = plantillaRss([articulo]);
  assert.match(con, /<title>Titular de prueba &lt;y escapado&gt;<\/title>/);
  assert.match(con, /https:\/\/mapafiscal\.es\/noticias\/prueba-unidad\//);
  assert.match(con, /<pubDate>Wed, 09 Dec 2026 12:00:00 GMT<\/pubDate>/);
});

test("La sección Noticias está en el sitemap (orden del dueño, 09-12-2026)", () => {
  const sitemap = readFileSync(new URL("../web/sitemap.xml", import.meta.url), "utf8");
  assert.ok(sitemap.includes("/noticias/"), "la portada de noticias está en el sitemap");
});

test("Cinta de mercados: solo símbolos BME y widget oficial de TradingView", () => {
  const m = leerMercados();
  assert.ok(m && m.simbolos.length, "mercados.json presente con símbolos");
  assert.ok(m.simbolos.every(s => s.proName.startsWith("BME:")), "solo empresas españolas");
  const p = plantillaPortada([]);
  assert.match(p, /s3\.tradingview\.com\/external-embedding\/embed-widget-ticker-tape\.js/);
  assert.match(p, /Cotizaciones de TradingView<\/a>/, "atribución visible");
  assert.match(p, /df-mercados/, "la cinta sale en la portada (se oculta en móvil por CSS)");
});

test("generar() y comprobar() cuadran con lo publicado en web/noticias/", () => {
  const ficheros = generar();
  assert.ok(Object.hasOwn(ficheros, "noticias/index.html"));
  assert.ok(Object.hasOwn(ficheros, "noticias/rss.xml"));
  const publicados = comprobar();
  assert.deepEqual(publicados.sort(), Object.keys(ficheros).sort());
});

// Piezas de SEO y GEO del artículo (respuesta corta, tabla, calculadora, imagen, FAQ) y borradores.
import { plantillaArticulo as _pa, leerArticulos as _la } from "../tools/generar_noticias.mjs";
test("artículo: borradores fuera, y metadatos SEO/GEO alineados con lo visible", async () => {
  const { default: assert } = await import("node:assert/strict");
  assert.ok(!_la().some(a => a.estado === "borrador"), "los borradores no se publican");
  const a = { id: "prueba", seccion: "campana", titulo: "Título", titulo_seo: "Título SEO", fecha: "2026-12-20",
    descripcion: "Desc", respuesta_corta: "Sí, con cifra.", fuente: "Ley X (BOE)", fuente_url: "https://www.boe.es/x",
    imagen: { src: "/img/noticias/x.png", alt: "Alt" }, scripts: ["/js/premio-loteria.js", "https://mal.example/x.js"],
    cuerpo: [{ tipo: "tabla", cabecera: ["A", "B"], filas: [["1", "2"]] }, { tipo: "widget", widget: "premio-loteria" }],
    faq: [{ pregunta: "¿P?", respuesta: "R." }] };
  const h = _pa(a);
  assert.match(h, /<title>Título SEO \|/);
  assert.match(h, /og:image" content="https:\/\/mapafiscal\.es\/img\/noticias\/x\.png"/);
  assert.match(h, /"@type":"NewsArticle"/);
  assert.match(h, /"@type":"FAQPage"/);
  assert.match(h, /twitter:image" content="https:\/\/mapafiscal\.es\/img\/noticias\/x\.png"/);
  assert.doesNotMatch(h, /En resumen/, "sin recuadro visible «En resumen» (orden del dueño)");
  assert.match(h, /"abstract":"Sí, con cifra\."/);
  assert.match(h, /<th scope="row">1<\/th><td>2<\/td>/);
  assert.match(h, /data-premio-loteria/);
  assert.match(h, /<script src="\/js\/premio-loteria\.js" defer>/);
  assert.doesNotMatch(h, /mal\.example/, "solo scripts propios de /js/");
  assert.match(h, /index, follow/);
});
