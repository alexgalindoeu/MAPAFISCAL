// Enlaces de afiliado (web/js/afiliados.js, web/datos/afiliados.json): qué oferta sale en cada
// zona y perfil, el ahorro del plan de pensiones con el motor, enlaces seguros, analítica sin
// datos del cálculo y huecos solo en las páginas previstas.
import { test } from "node:test";
import assert from "node:assert/strict";
import { createRequire } from "node:module";
import { readFileSync } from "node:fs";
import { generar } from "../tools/generar_paginas_seo.mjs";
import { zonaAfiliados } from "../tools/seo_comun.mjs";

const require = createRequire(import.meta.url);
const A = require("../web/js/afiliados.js");
const analitica = require("../web/js/analitica.js");
const motor = require("../web/js/irpfsim.js");
const P = require("../web/datos/params.json");
const DATOS = require("../web/datos/afiliados.json");
const web = f => readFileSync(new URL("../web/" + f, import.meta.url), "utf8");

// Las ofertas de ejemplo, encendidas (y con un enlace real de mentira) para probar las reglas.
const encendidas = () => ({ ...DATOS, ofertas: DATOS.ofertas.map(o => ({ ...o, activo: true, url: o.url.replace("example.com", "afiliado.example.org") })) });
const comun = { regimen: "comun", marginal: 0.45, netoMensual: 2000, conNomina: true, ahorroPlan: 650 };

test("el fichero de ofertas es válido y sale apagado: sin ofertas activas no se pinta nada", () => {
  assert.ok(DATOS.ofertas.length >= 4);
  for (const o of DATOS.ofertas) {
    assert.match(o.id, /^[a-z0-9-]{1,40}$/, o.id);
    assert.ok(A.CATEGORIAS.includes(o.categoria), o.id);
    assert.ok(A.urlSegura(o.url), o.id);
    assert.ok(o.zonas.length && o.zonas.every(z => A.ZONAS.includes(z)), o.id);
    assert.equal(o.activo, false, `${o.id}: las de ejemplo van apagadas`);
    assert.match(o.url, /^https:\/\/example\.com\//, `${o.id}: URL de ejemplo`);
  }
  for (const z of A.ZONAS) assert.deepEqual(A.elegir(DATOS, z, comun), [], z);
  assert.equal(A.bloqueHtml([], "calculadora"), "");
  assert.match(web("config.js"), /\n {2}afiliados: false,/);
});

test("calculadora: como mucho dos ofertas, por prioridad y una por categoría", () => {
  const r = A.elegir(encendidas(), "calculadora", comun);
  assert.deepEqual(r.map(o => o.categoria), ["plan_pensiones", "gestoria"]);
  assert.equal(r[0].textoFinal, "Con 1.500 € más en un plan de pensiones, el IRPF de este cálculo bajaría 650 €.");
  const duplicada = encendidas();
  duplicada.ofertas.push({ ...duplicada.ofertas[0], id: "otro-plan", prioridad: 99 });
  const d = A.elegir(duplicada, "calculadora", comun);
  assert.deepEqual(d.map(o => o.id), ["otro-plan", "gestoria-ejemplo"], "una sola de cada categoría");
});

test("reglas: gestoría solo en régimen común; plan con marginal ≥ 37 % y ahorro real; neto mensual", () => {
  const D = encendidas();
  const ids = p => A.elegir(D, "calculadora", p, 9).map(o => o.id);
  assert.ok(!ids({ ...comun, regimen: "foral_pais_vasco" }).includes("gestoria-ejemplo"));
  assert.ok(!ids({ ...comun, regimen: "foral_navarra" }).includes("gestoria-ejemplo"));
  assert.ok(!ids({ ...comun, marginal: 0.30 }).includes("plan-pensiones-ejemplo"));
  assert.ok(ids({ ...comun, marginal: 0.37 }).includes("plan-pensiones-ejemplo"), "37 % justo entra");
  assert.ok(!ids({ ...comun, ahorroPlan: 0 }).includes("plan-pensiones-ejemplo"), "ya en el límite: nada que ahorrar");
  assert.ok(ids({ ...comun, netoMensual: 1200 }).includes("cuenta-nomina-ejemplo"));
  assert.ok(!ids({ ...comun, netoMensual: 1200 }).includes("broker-hipotecario-ejemplo"));
  assert.ok(ids({ ...comun, netoMensual: 3000 }).includes("broker-hipotecario-ejemplo"));
  assert.ok(!ids({ ...comun, netoMensual: 3000 }).includes("cuenta-nomina-ejemplo"));
  assert.ok(!ids({ ...comun, conNomina: false }).includes("cuenta-nomina-ejemplo"));
});

test("páginas fijas: sin perfil, la regla que pide un dato no filtra y sale el texto general", () => {
  const D = encendidas();
  const [p] = A.elegir(D, "planes-pensiones", {});
  assert.equal(p.id, "plan-pensiones-ejemplo");
  assert.equal(p.textoFinal, DATOS.ofertas.find(o => o.id === p.id).texto_general);
  assert.deepEqual(A.elegir(D, "sueldo-neto", {}).map(o => o.id), ["cuenta-nomina-ejemplo"]);
  assert.deepEqual(A.elegir(D, "vivienda", {}).map(o => o.id), ["broker-hipotecario-ejemplo"]);
  assert.deepEqual(A.elegir(D, "deducciones", {}), [], "zona desconocida");
  // sin texto general y sin la cifra, la oferta no sale
  const sinGeneral = { ...D, ofertas: D.ofertas.map(o => ({ ...o, texto_general: undefined })) };
  assert.deepEqual(A.elegir(sinGeneral, "planes-pensiones", {}), []);
});

test("el ahorro del plan sale del motor (dos declaraciones), no del tipo marginal", () => {
  const hogar = (aport = 0) => ({ territorio: "ES-MD", ejercicio: P.ejercicio, tipoUnidadFamiliar: "ninguna", familiaNumerosa: "no",
    miembros: [{ id: "d1", rol: "declarante", edad: 40, trabajo: { dinerarias: 60000, cotizacionesSs: motor.cotizacionesTrabajador(60000, P) },
      previsionSocial: aport ? { aportacionIndividual: aport } : null }] });
  const h = hogar();
  const esperado = Math.round((motor.irpfAnual(motor.liquidar(h, P, "auto")) - motor.irpfAnual(motor.liquidar(hogar(1500), P, "auto"))) * 100) / 100;
  const ahorro = A.ahorroPlan(h, P, motor, 1500);
  assert.equal(ahorro, esperado);
  assert.ok(ahorro > 400 && ahorro < 800, String(ahorro));
  assert.equal(h.miembros[0].previsionSocial, null, "no toca el hogar del cálculo");
  // ya en el límite de 1.500 € (régimen común): aportar más no ahorra nada
  assert.equal(A.ahorroPlan(hogar(1500), P, motor, 1500), 0);
  const perfil = A.perfilDeCalculo({ regimen: "comun", marginal: 0.45, netoAnual: 39000, conNomina: true, hogar: h, P }, motor, DATOS);
  assert.equal(perfil.netoMensual, 3250);
  assert.equal(perfil.ahorroPlan, esperado);
});

test("enlaces seguros y bloque escapado, con etiqueta de publicidad y rel=sponsored", () => {
  for (const u of ["http://x.es", "javascript:alert(1)", "data:text/html,x", "https://u:p@x.es", "nada"]) assert.equal(A.urlSegura(u), null, u);
  assert.equal(A.urlSegura("https://x.es/a?ref=mf"), "https://x.es/a?ref=mf");
  const D = encendidas();
  D.ofertas[0] = { ...D.ofertas[0], titulo: '<img src=x onerror="alert(1)">' };
  const html = A.bloqueHtml(A.elegir(D, "calculadora", comun), "calculadora");
  assert.doesNotMatch(html, /<img/);
  assert.match(html, /Publicidad · enlaces de afiliado/);
  assert.match(html, /rel="sponsored noopener"/);
  assert.match(html, /href="\/legal\/aviso-legal\.html#afiliados"/);
  // el enlace es exactamente el de la oferta: no lleva datos del cálculo
  const hrefs = [...html.matchAll(/href="(https:[^"]+)"/g)].map(m => m[1]);
  assert.equal(hrefs.length, 2);
  for (const h of hrefs) assert.ok(D.ofertas.some(o => o.url === h), h);
  const malas = { ...D, ofertas: D.ofertas.map(o => ({ ...o, url: "http://inseguro.example.org" })) };
  assert.deepEqual(A.elegir(malas, "calculadora", comun), [], "sin https no sale");
});

test("analítica: solo id de la oferta y zona, en la lista cerrada", () => {
  assert.equal(A.eventoClic("plan-pensiones-ejemplo", "calculadora"), "afiliado_clic/plan-pensiones-ejemplo/calculadora");
  assert.equal(A.eventoVisto("cuenta-nomina-ejemplo", "sueldo-neto"), "afiliado_visto/cuenta-nomina-ejemplo/sueldo-neto");
  assert.equal(A.eventoClic("Plan Raro", "calculadora"), null);
  assert.equal(A.eventoClic("plan", "otra-zona"), null);
  assert.ok(analitica.datosEvento("afiliado_clic/plan-pensiones-ejemplo/calculadora"));
  for (const z of A.ZONAS) assert.ok(analitica.datosEvento(A.eventoVisto("plan", z)), z);
  assert.equal(analitica.datosEvento("afiliado_clic/plan/60000"), null, "una cifra en la zona");
  assert.equal(analitica.datosEvento("afiliado_clic/60000/calculadora"), null, "una cifra como oferta");
  assert.equal(analitica.datosEvento("afiliado_clic/plan"), null);
  assert.equal(analitica.datosEvento("afiliado_clic/plan/calculadora/60000"), null);
  assert.equal(analitica.datosEvento("afiliado_clic/plan/Madrid"), null);
});

test("huecos solo en sueldo neto, comparar sueldo, planes de pensiones, rescate y vivienda", () => {
  assert.equal(zonaAfiliados("/sueldo-neto/30000/madrid/"), "sueldo-neto");
  assert.equal(zonaAfiliados("/irpf/bizkaia/planes-pensiones/"), "planes-pensiones");
  for (const r of ["/validacion/", "/metodologia/", "/sobre-mapafiscal/", "/guias/", "/irpf/madrid/", "/irpf/madrid/deducciones/", "/glosario/", "/cuanto-me-devuelve/hijo/"])
    assert.equal(zonaAfiliados(r), null, r);
  const { ficheros } = generar();
  const sn = ficheros.get("sueldo-neto/30000/madrid/index.html");
  assert.match(sn, /<\/main>\n<aside class="contenedor afiliados-pagina"[^>]*><div class="afiliados" data-afiliados="sueldo-neto" data-regimen="comun" hidden><\/div><\/aside>/);
  assert.match(sn, /<script src="\/js\/afiliados\.js" defer><\/script>/);
  assert.match(ficheros.get("irpf/bizkaia/planes-pensiones/index.html"), /data-afiliados="planes-pensiones" data-regimen="foral_pais_vasco"/);
  assert.match(ficheros.get("irpf/navarra/planes-pensiones/index.html"), /data-regimen="foral_navarra"/);
  assert.match(ficheros.get("vivienda/index.html"), /data-afiliados="vivienda" hidden/);
  for (const r of ["guias/index.html", "irpf/madrid/index.html", "sobre-mapafiscal/index.html", "metodologia/index.html"]) {
    const h = ficheros.get(r);
    assert.doesNotMatch(h, /data-afiliados|afiliados\.js/, r);
  }
});

test("calculadora: hueco bajo «Cómo pagar menos», script en la plantilla y textos legales", () => {
  const idx = web("index.html");
  assert.ok(idx.indexOf('id="res-palancas"') < idx.indexOf('id="afiliados-calc"'));
  assert.ok(idx.indexOf('id="afiliados-calc"') < idx.indexOf('id="anuncio-calc"'));
  assert.match(idx, /<script src="js\/afiliados\.js" defer><\/script>\r?\n<\/template>/);
  assert.match(web("js/app.js"), /perfilAfiliados\r?\n {2}\};/);
  assert.match(web("legal/aviso-legal.html"), /<section data-con-afiliados hidden>\r?\n {2}<h2 id="afiliados">Enlaces de afiliado<\/h2>/);
  for (const p of ["aviso-legal", "cookies", "privacidad"]) assert.match(web(`legal/${p}.html`), /data-con-afiliados\]"/, p);
});
