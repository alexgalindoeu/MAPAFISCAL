// Páginas de temporada: /plan-de-pensiones-ahorro-fiscal/ y /paga-extra-diciembre-neta/
// (tools/seo_temporada.mjs, web/js/temporada.js). Las cifras son las del motor.
import { test } from "node:test";
import assert from "node:assert/strict";
import { createRequire } from "node:module";
import { readFileSync } from "node:fs";

const require = createRequire(import.meta.url);
const motor = require("../web/js/irpfsim.js");
const T = require("../web/js/temporada.js");
const P = require("../web/datos/params.json");
const casi = (a, b, m) => assert.ok(Math.abs(a - b) < 0.015, `${m}: ${a} ≠ ${b}`);

test("plan de pensiones: el ahorro es la diferencia de IRPF del motor", () => {
  const r = T.planPensiones(P, { bruto: 35000, territorio: "ES-MD", aportacion: 1500, contribucionEmpresa: 0 });
  const h = ap => motor.liquidar({ territorio: "ES-MD", ejercicio: P.ejercicio, tipoUnidadFamiliar: "ninguna", familiaNumerosa: "no",
    miembros: [{ id: "d1", rol: "declarante", edad: 40, trabajo: { dinerarias: 35000, cotizacionesSs: motor.cotizacionesTrabajador(35000, P) },
      previsionSocial: ap ? { aportacionIndividual: ap, contribucionEmpresarial: 0 } : null }] }, P, "auto");
  casi(r.ahorro, motor.irpfAnual(h(0)) - motor.irpfAnual(h(1500)), "ahorro");
  assert.ok(r.ahorro > 0);
  assert.equal(r.limite, P.estatal.reduccion_prevision_social.limite_general_abs);
  // con contribución de la empresa: límite total = 1.500 + empresa (hasta 8.500), sin pasar del 30 %
  const e = T.planPensiones(P, { bruto: 35000, territorio: "ES-MD", aportacion: 5000, contribucionEmpresa: 2000 });
  casi(e.limite + 2000, Math.min(e.topeAbsoluto, e.topePct), "límite del art. 52.1");
  assert.ok(e.exceso > 0);
  // País Vasco: su límite foral; Navarra fuera
  assert.equal(T.planPensiones(P, { bruto: 40000, territorio: "ES-PV-BI", aportacion: 0 }).limite, P.foral_pv.reduccion_prevision_social.limite_individual_no_empleo);
  assert.equal(T.planAplicable(P, "ES-NC"), false);
});

test("paga extra: no cotiza aparte y el año cuadra con sueldoNeto", () => {
  const s = motor.sueldoNeto({ bruto: 30000, territorio: "ES-MD", edad: 40, hijos: [], tipoContrato: "indefinido" }, P);
  const r = T.pagaExtra(P, { bruto: 30000, pagas: 14, territorio: "ES-MD" });
  assert.equal(r.ssExtra, 0);
  casi(r.extraBruta, 30000 / 14, "extra bruta");
  assert.ok(Math.abs(12 * r.netoMes + 2 * r.netoExtra - s.neto) < 0.1, "12 nóminas + 2 extras = neto del año");
  casi(r.ssMes, s.cotizaciones / 12, "cotización mensual");
  casi(r.netoExtra, (30000 / 14) * (1 - s.irpf / 30000), "extra menos su IRPF");
  const d = T.pagaExtra(P, { bruto: 30000, pagas: 12, territorio: "ES-MD" });
  assert.equal(d.extras, 0); assert.equal(d.netoExtra, 0);
  casi(d.netoAnual, r.netoAnual, "mismo neto en 12 y 14 pagas");
});

test("páginas de temporada: indexables, en el sitemap, con JSON-LD y enlazadas", async () => {
  const { generar } = await import("../tools/generar_paginas_seo.mjs");
  const { ficheros } = generar();
  const sm = [...ficheros].filter(([k]) => k === "sitemap.xml" || k.startsWith("sitemaps/")).map(([, v]) => v).join("");
  for (const [r, tipo] of [["plan-de-pensiones-ahorro-fiscal", "plan"], ["paga-extra-diciembre-neta", "paga"]]) {
    const h = ficheros.get(`${r}/index.html`);
    assert.ok(h, r);
    assert.match(h, /<meta name="robots" content="index, follow/);
    assert.match(sm, new RegExp(`/${r}/`));
    assert.match(h, /"@type":"WebApplication"/); assert.match(h, /"@type":"FAQPage"/);
    assert.match(h, new RegExp(`data-temporada="${tipo}"`)); assert.match(h, /\/js\/temporada\.js/);
    assert.match(h, /boe\.es/);
    const title = h.match(/<title>([^<]*)<\/title>/)[1], desc = h.match(/name="description" content="([^"]*)"/)[1];
    assert.ok(title.length <= 65, title); assert.ok(desc.length <= 160, desc);
    assert.doesNotMatch(h, /pendiente|provisional/i);
  }
  const plan = ficheros.get("plan-de-pensiones-ahorro-fiscal/index.html");
  const md = T.planPensiones(P, { bruto: 35000, territorio: "ES-MD", aportacion: 1500 });
  assert.ok(plan.includes(`ahorra ${Math.round(md.ahorro)} €`), "cifra del motor en la página");
  assert.match(plan, /href="\/rescate-plan-pensiones\/"/);
  assert.doesNotMatch(plan, /<td>Navarra<\/td>/);
  const paga = ficheros.get("paga-extra-diciembre-neta/index.html");
  const px = T.pagaExtra(P, { bruto: 30000, pagas: 14, territorio: "ES-MD" });
  assert.ok(paga.includes(`${Math.round(px.netoExtra).toString().replace(/\B(?=(\d{3})+(?!\d))/g, ".")} €`), "extra neta del motor");
  assert.match(ficheros.get("rescate-plan-pensiones/index.html"), /\/plan-de-pensiones-ahorro-fiscal\//);
  assert.match(ficheros.get("guias/plan-pensiones-desgravar/index.html"), /\/plan-de-pensiones-ahorro-fiscal\//);
  assert.match(ficheros.get("sueldo-neto/index.html"), /\/paga-extra-diciembre-neta\//);
  const ui = readFileSync(new URL("../web/js/ui.js", import.meta.url), "utf8");
  assert.match(ui, /href: "\/plan-de-pensiones-ahorro-fiscal\/"/); assert.match(ui, /href: "\/paga-extra-diciembre-neta\/"/);
});
