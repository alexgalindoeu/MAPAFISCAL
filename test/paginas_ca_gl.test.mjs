// Versiones en catalán (Cataluña, Illes Balears, Comunitat Valenciana) y gallego (Galicia) de
// las páginas de sueldo neto por territorio y de IRPF por territorio (docs/paginas_ca_gl.md).
import test from "node:test";
import assert from "node:assert/strict";
import { generar } from "../tools/generar_paginas_seo.mjs";
import { IDIOMAS, rutaSueldoI18n, rutaIrpfI18n, fechaLarga } from "../tools/seo_i18n.mjs";
import { SLUG } from "../tools/seo_comun.mjs";

const { ficheros, urls } = generar();
const leer = ruta => ficheros.get(ruta.replace(/^\//, "") + "index.html");
const datos = await import("node:fs").then(fs => JSON.parse(fs.readFileSync(new URL("../web/datos/seo_sueldo_neto.json", import.meta.url), "utf8")));

const paginas = [];   // { idioma, c, ruta, rutaEs, tipo }
for (const [idioma, I] of Object.entries(IDIOMAS)) for (const c of I.territorios) {
  paginas.push({ idioma, c, ruta: rutaIrpfI18n(idioma, c), rutaEs: `/irpf/${SLUG[c]}/`, tipo: "irpf" });
  for (const b of datos.importes_territorio) paginas.push({ idioma, c, b, ruta: rutaSueldoI18n(idioma, b, c), rutaEs: `/sueldo-neto/${b}/${SLUG[c]}/`, tipo: "sueldo" });
}

test("esquema de rutas: /ca/sou-net/…/catalunya/, /gl/soldo-neto/…/galicia/, /{ca,gl}/irpf/…", () => {
  assert.equal(rutaSueldoI18n("ca", 30000, "ES-CT"), "/ca/sou-net/30000/catalunya/");
  assert.equal(rutaSueldoI18n("ca", 30000, "ES-IB"), "/ca/sou-net/30000/illes-balears/");
  assert.equal(rutaSueldoI18n("ca", 30000, "ES-VC"), "/ca/sou-net/30000/comunitat-valenciana/");
  assert.equal(rutaSueldoI18n("gl", 30000, "ES-GA"), "/gl/soldo-neto/30000/galicia/");
  assert.equal(rutaIrpfI18n("ca", "ES-CT"), "/ca/irpf/catalunya/");
  assert.equal(rutaIrpfI18n("gl", "ES-GA"), "/gl/irpf/galicia/");
});

test("existen todas las páginas: 3 territorios × importes + IRPF en catalán, y 1 territorio en gallego", () => {
  const n = datos.importes_territorio.length;
  assert.equal(paginas.filter(p => p.idioma === "ca").length, 3 * (n + 1));
  assert.equal(paginas.filter(p => p.idioma === "gl").length, n + 1);
  for (const p of paginas) assert.ok(leer(p.ruta), p.ruta);
});

// Una traducción es indexable si lo es su castellana (orden del dueño, 09-12-2026): las de IRPF
// siempre; las de sueldo neto solo las de seo_demanda.json.
const demanda = new Set(JSON.parse(await import("node:fs").then(fs => fs.readFileSync(new URL("../tools/seo_demanda.json", import.meta.url), "utf8"))).sueldo_neto);
const esIndexable = p => p.tipo === "irpf" || demanda.has(p.rutaEs);

test("lang correcto, canonical propio, robots según la castellana", () => {
  for (const p of paginas) {
    const h = leer(p.ruta);
    assert.match(h, new RegExp(`<html lang="${p.idioma}">`), p.ruta);
    assert.ok(h.includes(`<link rel="canonical" href="https://mapafiscal.es${p.ruta}">`), p.ruta);
    assert.equal(h.includes('<meta name="robots" content="noindex, follow">'), !esIndexable(p), p.ruta);
    assert.equal(/<meta name="robots" content="index, follow/.test(h), esIndexable(p), p.ruta);
    assert.ok(h.includes(`content="${IDIOMAS[p.idioma].locale}"`), p.ruta);
    assert.ok(!h.includes("@@FECHA"), `${p.ruta}: marcas de fecha sin sustituir`);
  }
});

test("las indexables (IRPF y sueldo con castellana indexable) están en el sitemap; el resto no; ninguna en llms", () => {
  const sitemap = ficheros.get("sitemap.xml");
  for (const f of ["llms.txt", "llms-full.txt"]) assert.ok(!/\/(ca|gl)\//.test(ficheros.get(f)), f);
  const ind = paginas.filter(esIndexable);
  assert.ok(ind.filter(p => p.tipo === "irpf").length === 4 && ind.length > 4);
  for (const p of paginas) {
    assert.equal(urls.includes(p.ruta), esIndexable(p), p.ruta);
    assert.equal(sitemap.includes(`https://mapafiscal.es${p.ruta}</loc>`), esIndexable(p), p.ruta);
  }
  assert.equal((sitemap.match(/<loc>/g) || []).length, urls.length + 1);
});

test("hreflang recíproco entre la página castellana y la traducida", () => {
  const alt = h => [...h.matchAll(/<link rel="alternate" hreflang="([a-z-]+)" href="([^"]+)">/g)].map(m => [m[1], m[2].replace("https://mapafiscal.es", "")]);
  for (const p of paginas) {
    const hT = leer(p.ruta), hE = leer(p.rutaEs);
    assert.ok(hE, p.rutaEs);
    for (const h of [hT, hE]) {
      const a = Object.fromEntries(alt(h));
      assert.equal(a.es, p.rutaEs, p.ruta);
      assert.equal(a[p.idioma], p.ruta, p.ruta);
      assert.equal(a["x-default"], p.rutaEs, p.ruta);
    }
    // enlace visible: «Català»/«Galego» en la castellana, «Castellano» en la traducida
    assert.ok(hE.includes(`<a class="idioma-alt" href="${p.ruta}" hreflang="${p.idioma}" lang="${p.idioma}" title="${IDIOMAS[p.idioma].etiqueta}">${IDIOMAS[p.idioma].etiqueta}</a>`), p.rutaEs);
    assert.ok(hT.includes(`<a class="idioma-alt" href="${p.rutaEs}" hreflang="es" lang="es" title="Castellano">Castellano</a>`), p.ruta);
  }
});

test("las páginas castellanas de otros territorios no cambian: sin hreflang ni enlace de idioma", () => {
  for (const r of ["sueldo-neto/30000/madrid/index.html", "irpf/madrid/index.html", "sueldo-neto/30000/index.html"]) {
    const h = ficheros.get(r);
    assert.ok(!h.includes("hreflang") && !h.includes("idioma-alt"), r);
  }
});

test("ninguna página castellana cambia de indexable a no indexable ni al revés", () => {
  assert.ok(leer("/sueldo-neto/40000/islas-baleares/").includes('content="index, follow'));
  assert.ok(leer("/sueldo-neto/60000/cataluna/").includes('content="index, follow'));
  assert.ok(leer("/sueldo-neto/30000/cataluna/").includes('content="index, follow'));
  assert.ok(leer("/sueldo-neto/36000/cataluna/").includes('content="noindex, follow"'));
  assert.ok(leer("/irpf/cataluna/").includes('content="index, follow'));
});

test("mismas cifras que la castellana: neto anual, al mes en 12 y 14 pagas", () => {
  const kpis = h => [...h.match(/<dl class="kpis">([\s\S]*?)<\/dl>/)[1].matchAll(/<dd>([^<]+)<\/dd>/g)].map(m => m[1]);
  for (const p of paginas.filter(x => x.tipo === "sueldo")) {
    assert.deepEqual(kpis(leer(p.ruta)), kpis(leer(p.rutaEs)), p.ruta);
  }
  // IRPF: la cuota con 30.000 € y la media de los 19 son las mismas
  for (const p of paginas.filter(x => x.tipo === "irpf")) {
    const k = h => [...h.match(/id="frente-a-la-media">[\s\S]*?<dl class="kpis">([\s\S]*?)<\/dl>/)[1].matchAll(/<dd>([^<]+)<\/dd>/g)].map(m => m[1]);
    assert.deepEqual(k(leer(p.ruta)), k(leer(p.rutaEs)), p.ruta);
  }
});

test("mismas cifras en el desglose: IRPF y Seguridad Social del bruto al neto", () => {
  const filas = h => [...h.matchAll(/<td class="num"><b>([^<]+)<\/b><\/td>/g)].map(m => m[1]);
  for (const p of paginas.filter(x => x.tipo === "sueldo")) {
    const a = filas(leer(p.ruta)), b = filas(leer(p.rutaEs));
    assert.ok(a.length >= 3, p.ruta);
    assert.deepEqual(a.slice(0, 3), b.slice(0, 3), p.ruta);
  }
});

test("terminología oficial y sin castellano en el cuerpo traducido", () => {
  const cuerpo = r => leer(r).match(/<main[\s\S]*<\/main>/)[0].replace(/<[^>]+>/g, " ");
  const ca = cuerpo("/ca/sou-net/30000/catalunya/"), gl = cuerpo("/gl/soldo-neto/30000/galicia/");
  for (const t of ["Seguretat Social", "tipus mitjà", "tipus marginal", "declaració de la renda", "retenció"]) assert.ok(ca.includes(t), t);
  for (const t of ["Seguridade Social", "tipo medio", "tipo marxinal", "declaración da renda", "retención"]) assert.ok(gl.includes(t), t);
  for (const mal of [/Seguridad Social/, /sueldo/i, /\bhijos\b/, /\bretención\b/]) assert.ok(!mal.test(ca), `ca: ${mal}`);
  for (const mal of [/Seguridad Social/, /sueldo/i, /\bhijos\b/, /\bdeclaración de la\b/]) assert.ok(!mal.test(gl), `gl: ${mal}`);
  assert.match(cuerpo("/ca/irpf/catalunya/"), /base liquidable/);
  assert.match(cuerpo("/gl/irpf/galicia/"), /base liquidable/);
});

test("fechas largas en catalán y gallego", () => {
  assert.equal(fechaLarga("2026-12-09", "ca"), "9 de desembre de 2026");
  assert.equal(fechaLarga("2026-04-01", "ca"), "1 d'abril de 2026");
  assert.equal(fechaLarga("2026-06-30", "gl"), "30 de xuño de 2026");
});

test("las páginas traducidas no enlazan a páginas inexistentes", () => {
  for (const p of paginas) {
    for (const m of leer(p.ruta).matchAll(/<a [^>]*href="(\/[^"#?]*)"/g)) {
      const href = m[1];
      if (!/^\/(ca|gl|sueldo-neto|irpf)\//.test(href)) continue;
      assert.ok(ficheros.has(href.slice(1) + "index.html") || !href.endsWith("/"), `${p.ruta} → ${href}`);
    }
  }
});
