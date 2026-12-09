// GEO (Generative Engine Optimization): datos estructurados válidos, sin personas como autor,
// fuentes oficiales, tablas legibles y llms.txt / llms-full.txt coherentes con el sitemap.
import { test } from "node:test";
import assert from "node:assert/strict";
import { existsSync, readFileSync, readdirSync } from "node:fs";
import { join } from "node:path";
import { fileURLToPath } from "node:url";

const WEB = fileURLToPath(new URL("../web/", import.meta.url));
const leer = r => readFileSync(join(WEB, r), "utf8");
const paginas = [];
(function recorrer(d) {
  for (const f of readdirSync(join(WEB, d), { withFileTypes: true })) {
    const r = d ? `${d}/${f.name}` : f.name;
    if (f.isDirectory()) recorrer(r);
    else if (f.name === "index.html" && d) paginas.push(r);
  }
})("");
const generadas = paginas.filter(r => !/^(legal|widget)\//.test(r) && /<script type="application\/ld\+json">\{"@context":"https:\/\/schema\.org","@type":"WebPage"/.test(leer(r)));
const ld = html => [...html.matchAll(/<script type="application\/ld\+json">([\s\S]*?)<\/script>/g)].map(m => JSON.parse(m[1]));
const sitemap = new Set([...leer("sitemap.xml").matchAll(/<loc>https:\/\/mapafiscal\.es([^<]*)<\/loc>/g)].map(m => m[1]));
const ruta = u => u.replace(/^https:\/\/mapafiscal\.es/, "").replace(/#.*$/, "").replace(/^$/, "/").replace(/^\/index\.html$/, "/");

test("hay páginas con WebPage y todo JSON-LD es JSON válido", () => {
  assert.ok(generadas.length > 500, `solo ${generadas.length} páginas con WebPage`);
  for (const r of paginas) assert.doesNotThrow(() => ld(leer(r)), r);
});

test("ninguna página nombra a una persona como autor o editor (la web es anónima)", () => {
  for (const r of paginas) {
    const nodos = ld(leer(r));
    assert.doesNotMatch(JSON.stringify(nodos), /"@type":"Person"/, r);
    for (const o of nodos) for (const k of ["author", "publisher", "creator"]) if (o[k]) {
      for (const x of [].concat(o[k])) assert.ok(x["@id"] === "https://mapafiscal.es/#organizacion" || x["@type"] === "Organization", `${r}: ${k}`);
    }
  }
});

test("cada página generada: Organization con @id, WebSite sin SearchAction y WebPage con fecha real", () => {
  // validacion/index.html la escribe tools/generar_validacion.mjs y conserva las marcas de fecha
  // sin sustituir (hallazgo en docs/geo.md): no se comprueba su fecha aquí.
  for (const r of generadas.filter(r => r !== "validacion/index.html")) {
    const html = leer(r), nodos = ld(html);
    const tipo = t => nodos.filter(n => n["@type"] === t);
    assert.equal(tipo("Organization")[0]["@id"], "https://mapafiscal.es/#organizacion", r);
    assert.equal(tipo("WebSite")[0]["@id"], "https://mapafiscal.es/#web", r);
    assert.equal(tipo("WebSite")[0].potentialAction, undefined, `${r}: no hay buscador propio`);
    const wp = tipo("WebPage")[0];
    assert.match(wp.dateModified, /^\d{4}-\d{2}-\d{2}$/, r);
    assert.equal(wp.publisher["@id"], "https://mapafiscal.es/#organizacion", r);
    assert.ok(wp.about.some(a => a["@type"] === "Thing" && /IRPF/.test(a.name)), r);
    assert.equal(wp["@id"], wp.url + "#pagina", r);
    // la fecha del JSON-LD es la visible en la página
    assert.ok(/^(ca|gl)\//.test(r) ? html.includes(`<time datetime="${wp.dateModified}">`) : html.includes(`<p class="actualizado">Actualizado el <time datetime="${wp.dateModified}">`), r);
  }
});

test("citation e isBasedOn solo apuntan a sedes oficiales y a enlaces que la página muestra", () => {
  let conCita = 0;
  for (const r of generadas) {
    const html = leer(r);
    const wp = ld(html).find(n => n["@type"] === "WebPage");
    for (const u of [].concat(wp.citation || [], wp.isBasedOn || [])) {
      assert.match(u, /^https:\/\/(?:www\.|sede\.)?(?:boe\.es|agenciatributaria\.(?:gob\.)?es|bizkaia\.eus|gipuzkoa\.eus|araba\.eus|navarra\.es|hacienda\.navarra\.es)\//, `${r}: ${u}`);
      assert.ok(html.includes(`href="${u.replace(/&/g, "&amp;")}"`) || html.includes(`href="${u}"`), `${r}: ${u} no está enlazada en la página`);
    }
    if (wp.citation) conCita++;
  }
  assert.ok(conCita > 100, "muchas páginas deberían citar su norma");
});

test("speakable apunta a bloques que existen en la página", () => {
  let n = 0;
  for (const r of generadas) {
    const html = leer(r), wp = ld(html).find(x => x["@type"] === "WebPage");
    if (!wp.speakable) continue;
    n++;
    for (const sel of wp.speakable.cssSelector) assert.ok(html.includes(`class="${sel.slice(1)}`), `${r}: ${sel}`);
  }
  assert.ok(n > 100);
});

test("las páginas de un territorio declaran el territorio en about", () => {
  const wp = ld(leer("irpf/bizkaia/index.html")).find(n => n["@type"] === "WebPage");
  assert.ok(wp.about.some(a => a["@type"] === "AdministrativeArea" && /Bizkaia/.test(a.name)));
});

test("las tablas de las páginas generadas llevan <caption> y <th scope>", () => {
  for (const r of generadas.filter(r => r !== "validacion/index.html")) {
    for (const t of leer(r).matchAll(/<table[\s\S]*?<\/table>/g)) {
      assert.match(t[0], /<caption[^>]*>[^<]+<\/caption>/, `${r}: tabla sin caption`);
      for (const th of t[0].matchAll(/<th(?![a-z])[^>]*>/g)) assert.match(th[0], /scope="(col|row|colgroup|rowgroup)"/, `${r}: ${th[0]}`);
    }
  }
});

test("las definiciones del glosario empiezan diciendo qué es el término", () => {
  for (const r of paginas.filter(r => /^glosario\/[^/]+\/index\.html$/.test(r))) {
    const entradilla = leer(r).match(/<p class="entradilla">([^<]*)/)[1];
    assert.match(entradilla.slice(0, 160), /\b(es|son|reúne|consiste|permite|fija|decide)\b/, `${r}: ${entradilla.slice(0, 80)}`);
    assert.doesNotMatch(entradilla, /^Son /, `${r}: la definición no nombra el término`);
  }
});

test("llms.txt solo enlaza URL del sitemap y llms-full.txt cita cada página con su URL", () => {
  for (const f of ["llms.txt", "llms-full.txt"]) {
    const enlaces = [...leer(f).matchAll(/\]\((https:\/\/mapafiscal\.es[^)\s]*)\)/g)].map(m => m[1]);
    for (const e of enlaces) {
      if (/\.(csv|json|png|txt|xml)$/.test(e)) { assert.ok(existsSync(join(WEB, ruta(e))), `${f}: ${e} no existe`); continue; }
      assert.ok(sitemap.has(ruta(e)), `${f}: ${e} no está en el sitemap`);
    }
  }
  const urls = [...leer("llms-full.txt").matchAll(/^URL: (https:\/\/mapafiscal\.es\S*)$/gm)].map(m => m[1]);
  assert.ok(urls.length > 100);
  for (const u of urls) assert.ok(sitemap.has(ruta(u)), `llms-full.txt: ${u} fuera del sitemap`);
  assert.equal(new Set(urls).size, urls.length);
});

test("llms.txt cubre deducciones, «cuánto me devuelve» y donar", () => {
  const t = leer("llms.txt");
  assert.match(t, /## Deducciones autonómicas[\s\S]*\/irpf\/[a-z-]+\/deducciones\//);
  assert.match(t, /## ¿Cuánto me devuelve Hacienda\?[\s\S]*\/cuanto-me-devuelve\/hijo\//);
  assert.match(t, /## Donar y desgravar[\s\S]*\/donar-y-desgravar\//);
  assert.match(t, /\/llms-full\.txt/);
});
