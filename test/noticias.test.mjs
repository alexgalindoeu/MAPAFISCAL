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

test("Portada sin artículos: nota de redacción, noindex y sin piezas falsas", () => {
  const p = plantillaPortada([]);
  assert.match(p, /<meta name="robots" content="noindex, follow">/);
  assert.match(p, /El Diario Fiscal/);
  assert.match(p, /El primer número está en preparación/);
  assert.match(p, /\/noticias\/rss\.xml/);
  assert.ok(!p.includes("df-video-a"), "sin vídeo si no hay artículos");
  assert.ok(!p.includes("/noticias/prueba"), "sin enlaces a artículos inexistentes");
  // Las secciones solo se enlazan cuando tienen artículos: ni enlaces muertos.
  assert.ok(!p.includes("#seccion-normas"));
});

test("Portada con artículos: distribución FT, artículo principal y rails", () => {
  const p = plantillaPortada([articulo, { ...articulo, id: "segundo", titulo: "Segundo", fecha: "2026-12-08" }]);
  assert.match(p, /df-portada/);
  assert.match(p, /df-rail-izq/);
  assert.match(p, /df-rail-der/);
  assert.match(p, /Al día/);
  assert.match(p, /Lo más leído/);
  assert.match(p, /data-yt="abc123"/);
  assert.match(p, /FUENTE:<\/b> Ley de prueba, art\. 1 \(BOE\)/);
  assert.match(p, /href="\/noticias\/prueba-unidad\//);
  assert.ok(!p.includes("Titular de prueba <y"), "el titular se escapa");
  assert.match(p, /Titular de prueba &lt;y escapado&gt;/);
});

test("Página de artículo: fachada de vídeo, cuerpo y fuente", () => {
  const p = plantillaArticulo(articulo);
  assert.match(p, /<meta name="robots" content="noindex, follow">/);
  assert.match(p, /<h1>[^<]+<\/h1>/);
  assert.match(p, /data-yt="abc123"/);
  assert.match(p, /Párrafo &lt;con&gt; caracteres\./);
  assert.match(p, /<h2>Apartado<\/h2>/);
  assert.match(p, /df-fuente/);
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

test("La sección Noticias no está en el sitemap (orden del dueño)", () => {
  const sitemap = readFileSync(new URL("../web/sitemap.xml", import.meta.url), "utf8");
  assert.ok(!sitemap.includes("/noticias/"), "noindex y fuera del sitemap hasta nueva orden");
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
