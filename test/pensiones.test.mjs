// Pensión neta: irpfsim.pensionNeta y las páginas de /pensiones-netas/ (tools/seo_pensiones.mjs).
// Las mismas cifras las da el motor R (tools/validar_js.R, casos «pension26_*»); cálculo a mano
// en docs/03 (P-a y P-b).
import { test } from "node:test";
import assert from "node:assert/strict";
import { createRequire } from "node:module";

const require = createRequire(import.meta.url);
const motor = require("../web/js/irpfsim.js");
const P = require("../web/datos/params.json");

test("P-a y P-b: pensión de 20.000 € en Madrid a los 68 y a los 76 años", () => {
  const a = motor.pensionNeta({ bruto: 20000, territorio: "ES-MD", edad: 68, pagas: 14 }, P);
  assert.equal(a.irpf, 2233.05);
  assert.equal(a.neto, 17766.95);
  assert.equal(a.netoPaga, 1269.07);
  assert.equal(motor.pensionNeta({ bruto: 20000, territorio: "ES-MD", edad: 76 }, P).irpf, 1972.33);
});

test("exenta, pagas no admitidas y MEI pendiente", () => {
  const e = motor.pensionNeta({ bruto: 25000, territorio: "ES-AN", exenta: true }, P);
  assert.equal(e.irpf, 0);
  assert.equal(e.neto, 25000);
  assert.throws(() => motor.pensionNeta({ bruto: 20000, territorio: "ES-MD", pagas: 13 }, P), /pagas/);
  assert.equal(P.estatal.pensiones.mei_pensionistas.estado, "pendiente");
  assert.equal(P.estatal.pensiones.mei_pensionistas.aplica, false);
  assert.equal(P.estatal.pensiones.retencion.estado, "pendiente");
});

test("páginas de pensiones netas: todas noindex, fuera del sitemap y enlazadas", async () => {
  const { generar } = await import("../tools/generar_paginas_seo.mjs");
  const { IMPORTES_PENSION } = await import("../tools/seo_pensiones.mjs");
  const { ficheros, urls } = generar();
  const rutas = [...ficheros.keys()].filter(r => r.startsWith("pensiones-netas/"));
  assert.equal(rutas.length, 3 + IMPORTES_PENSION.length * 20);
  for (const r of rutas) assert.match(ficheros.get(r), /<meta name="robots" content="noindex, follow">/, r);
  assert.doesNotMatch(ficheros.get("sitemap.xml"), /pensiones-netas/);
  assert.ok(!urls.some(u => u.startsWith("/pensiones-netas")));
  // ninguna huérfana: todo se enlaza desde el hub, la tabla o la página del importe
  const enlazadas = new Set();
  for (const r of rutas) for (const m of ficheros.get(r).matchAll(/href="(\/pensiones-netas\/[^"#]*)"/g)) enlazadas.add(m[1].slice(1) + "index.html");
  for (const r of rutas) if (r !== "pensiones-netas/index.html") assert.ok(enlazadas.has(r), "sin enlaces: " + r);
  const madrid = ficheros.get("pensiones-netas/1500-euros/madrid/index.html");
  const s = motor.pensionNeta({ bruto: 21000, territorio: "ES-MD", edad: 65 }, P);
  assert.ok(madrid.includes(Math.round(s.netoPaga).toLocaleString("de-DE") + " €"), "el mismo cálculo que el motor");
  assert.match(madrid, /"@type":"FAQPage"/);
  assert.match(madrid, /data-calculadora-pension/);
  assert.match(madrid, /js\/pension-neta\.js/);
  assert.match(ficheros.get("pensiones-netas/tabla/index.html"), /"@type":"Dataset"/);
  for (const r of rutas) assert.doesNotMatch(ficheros.get(r), /−0 €/, r);
});
