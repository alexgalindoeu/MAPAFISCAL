// Páginas /sueldo-neto/<bruto>/<territorio>/<situacion>/ (noindex, fuera del sitemap): existen,
// llevan noindex, no están en sitemap.xml ni en llms.txt, y sus cifras (web/datos/
// seo_sueldo_situacion.json, motor R) coinciden con el motor JS y son coherentes entre sí.
import { test } from "node:test";
import assert from "node:assert/strict";
import { createRequire } from "node:module";
import { generar } from "../tools/generar_paginas_seo.mjs";

const require = createRequire(import.meta.url);
const motor = require("../web/js/irpfsim.js");
const C = require("../web/js/conjunta.js");
const S = require("../web/datos/seo_sueldo_situacion.json");
const N = require("../web/datos/seo_sueldo_neto.json");
const P0 = require("../web/datos/params.json");
const P = P0.ejercicio === S.ejercicio ? P0 : require(`../web/datos/params_${S.ejercicio}.json`);
const { ficheros, urls } = generar();
const TERR = Object.keys(N.nombres);
const slugs = S.situaciones.map(s => s.slug);
const paginas = [...ficheros].filter(([r]) => r.split("/").length === 5 && r.startsWith("sueldo-neto/") && r.endsWith("/index.html") && slugs.includes(r.split("/")[3]));
const irpfDe = liq => liq.cuotaResultanteAutoliquidacion - ((liq.deduccionesCuotaDiferencial && liq.deduccionesCuotaDiferencial.total) || 0);
const texto = h => h.replace(/<[^>]+>/g, " ").replace(/\s+/g, " ");

test("hay una página por sueldo × territorio × situación, todas noindex", () => {
  assert.equal(S.situaciones.length, 6);
  assert.equal(paginas.length, S.importes.length * TERR.length * slugs.length);
  for (const [r, h] of paginas) {
    assert.match(h, /<meta name="robots" content="noindex, follow">/, r);
    assert.doesNotMatch(h, /content="index, follow/, r);
  }
});

test("ninguna va al sitemap ni a llms.txt, y el sitemap no cambia de tamaño por ellas", () => {
  const mapa = ficheros.get("sitemap.xml");
  assert.equal(urls.filter(u => slugs.some(s => u.endsWith(`/${s}/`))).length, 0);
  for (const s of slugs) assert.ok(!mapa.includes(`/${s}/`), `${s} en el sitemap`);
  for (const f of ["llms.txt", "llms-full.txt"]) for (const s of slugs) assert.ok(!ficheros.get(f).includes(`/${s}/`), `${s} en ${f}`);
  assert.equal([...mapa.matchAll(/<loc>/g)].length, urls.length + 1);
});

test("la página de sueldo × territorio enlaza sus seis situaciones, y estas se enlazan entre sí", () => {
  const base = ficheros.get("sueldo-neto/30000/madrid/index.html");
  for (const s of slugs) assert.ok(base.includes(`href="/sueldo-neto/30000/madrid/${s}/"`), s);
  const h = ficheros.get("sueldo-neto/30000/madrid/pareja-con-2-hijos/index.html");
  for (const s of slugs.filter(x => x !== "pareja-con-2-hijos")) assert.ok(h.includes(`href="/sueldo-neto/30000/madrid/${s}/"`), s);
  assert.ok(h.includes('href="/sueldo-neto/30000/madrid/"'));
  assert.ok(h.includes('href="/sueldo-neto/28000/madrid/pareja-con-2-hijos/"'), "sueldos vecinos");
  assert.ok(h.includes('href="/sueldo-neto/30000/galicia/pareja-con-2-hijos/"'), "otros territorios");
  // un importe sin páginas de situación no lleva el bloque
  assert.doesNotMatch(ficheros.get("sueldo-neto/15000/madrid/index.html"), /según tu situación familiar/);
  assert.match(base, /según tu situación familiar/);
});

test("las páginas dicen sus supuestos y la normativa sale de params/", () => {
  const h = texto(ficheros.get("sueldo-neto/30000/madrid/pareja-con-2-hijos/index.html"));
  assert.match(h, /su cónyuge tiene 40 años y no tiene rentas/i);
  assert.match(h, /los hijos tienen 6 y 9 años/);
  assert.match(h, /Art\. 58 LIRPF/);
  assert.match(h, /Art\. 84\.2 LIRPF/);
  assert.match(h, /ejercicio 2026/);
  assert.match(texto(ficheros.get("sueldo-neto/30000/madrid/mayor-65/index.html")), /Art\. 57 LIRPF/);
  assert.equal(S.normativa.minimo_descendientes.norma, "Art. 58 LIRPF");
  // una deducción autonómica propia de la situación (Galicia, dos hijos: 250 €)
  assert.match(texto(ficheros.get("sueldo-neto/30000/galicia/pareja-con-2-hijos/index.html")), /Para familias con dos hijos e hijas[^.]*250 €/);
});

test("coherencia: con hijos, o con más hijos, el IRPF no sube; el neto sale de bruto − SS − IRPF", () => {
  for (const b of S.importes) for (const c of TERR) {
    const x = S.territorios[String(b)][c];
    assert.ok(x["pareja-con-1-hijo"].irpf <= x["pareja-un-sueldo"].irpf + 0.005, `${b} ${c}: 1 hijo`);
    assert.ok(x["pareja-con-2-hijos"].irpf <= x["pareja-con-1-hijo"].irpf + 0.005, `${b} ${c}: 2 hijos`);
    assert.ok(x["pareja-con-3-hijos"].irpf <= x["pareja-con-2-hijos"].irpf + 0.005, `${b} ${c}: 3 hijos`);
    assert.ok(x["monoparental"].irpf <= x.base.irpf + 0.005, `${b} ${c}: monoparental`);
    assert.ok(x["pareja-un-sueldo"].irpf <= x.base.irpf + 0.005, `${b} ${c}: pareja`);
    assert.ok(x["mayor-65"].irpf <= x.base.irpf + 0.005, `${b} ${c}: mayor de 65`);
    for (const k of Object.keys(x)) assert.ok(Math.abs(x[k].neto - (b - N.sueldos[String(b)].ss.total - x[k].irpf)) < 0.011, `${b} ${c} ${k}: neto`);
  }
});

test("la persona sola y la pareja sin hijos coinciden con seo_sueldo_neto.json", () => {
  for (const b of S.importes) for (const c of TERR) {
    const x = S.territorios[String(b)][c];
    assert.ok(Math.abs(x.base.irpf - N.sueldos[String(b)].territorios[c].irpf) < 0.005, `${b} ${c}: base`);
    assert.ok(Math.abs(x["pareja-un-sueldo"].irpf - N.detalle.territorios[String(b)][c].pareja.irpf) < 0.005, `${b} ${c}: pareja`);
    assert.ok(Math.abs(x["pareja-con-2-hijos"].irpf - N.detalle.territorios[String(b)][c].pareja_hijos2.irpf) < 0.005, `${b} ${c}: pareja, 2 hijos`);
    assert.ok(Math.abs(x.monoparental.irpf - N.detalle.territorios[String(b)][c].hijo1.irpf) < 0.005, `${b} ${c}: monoparental`);
  }
});

test("las cifras coinciden con el motor JS (R ↔ JS)", () => {
  const [e1, e2, e3] = S.supuesto.edades_hijos, edad = S.supuesto.edad;
  for (const [bruto, t] of [[30000, "ES-MD"], [22000, "ES-GA"], [45000, "ES-PV-SS"], [60000, "ES-NC"], [18000, "ES-CN"], [35000, "ES-CT"]]) {
    const x = S.territorios[String(bruto)][t];
    const neto = (edadX, hijos) => motor.sueldoNeto({ bruto, territorio: t, edad: edadX, hijos, tipoContrato: "indefinido" }, P);
    assert.ok(Math.abs(neto(S.supuesto.edad_mayor, []).irpf - x["mayor-65"].irpf) < 0.01, `${bruto} ${t}: mayor de 65`);
    assert.ok(Math.abs(neto(edad, [e1]).irpf - x.monoparental.irpf) < 0.01, `${bruto} ${t}: monoparental`);
    for (const [k, hijos] of [["pareja-un-sueldo", []], ["pareja-con-1-hijo", [e1]], ["pareja-con-2-hijos", [e1, e2]], ["pareja-con-3-hijos", [e1, e2, e3]]]) {
      const h = C.conjunta(P, { territorio: t, tipo: "matrimonio", a: { bruto, edad }, b: { bruto: 0, edad }, hijos: hijos.slice() }).hogar;
      const liq = motor.liquidar(h, P, "auto");
      assert.ok(Math.abs(irpfDe(liq) - x[k].irpf) < 0.01, `${bruto} ${t} ${k}: ${irpfDe(liq)} ≠ ${x[k].irpf}`);
      assert.equal(liq.modoTributacionElegido, x[k].modo, `${bruto} ${t} ${k}: modo`);
    }
  }
});

test("las cifras de la página son las del JSON", () => {
  const x = S.territorios["30000"]["ES-MD"]["pareja-con-1-hijo"];
  const irpf = Math.round(x.irpf), neto = 30000 - Math.round(N.sueldos["30000"].ss.total) - irpf;
  const miles = n => String(n).replace(/\B(?=(\d{3})+(?!\d))/g, ".");
  const h = texto(ficheros.get("sueldo-neto/30000/madrid/pareja-con-1-hijo/index.html"));
  assert.ok(h.includes(`${miles(neto)} netos al año`), "neto anual");
  assert.ok(h.includes(`${miles(irpf)} €`), "IRPF");
  assert.match(h, /declaración conjunta/);
});
