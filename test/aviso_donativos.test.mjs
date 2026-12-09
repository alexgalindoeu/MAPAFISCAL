// Aviso de donativos de fin de año (web/js/ui.js): cuándo sale, la cuenta atrás y que sus
// cifras son las de la ley (art. 19 Ley 49/2002, en params).
import { test } from "node:test";
import assert from "node:assert/strict";
import { createRequire } from "node:module";
import { readFileSync } from "node:fs";

const require = createRequire(import.meta.url);
const UI = require("../web/js/ui.js");
const P = require("../web/datos/params.json");
const window = {};
new Function("window", readFileSync(new URL("../web/config.js", import.meta.url), "utf8"))(window);
const A = window.MAPAFISCAL_CONFIG.avisoDonativos;

test("el aviso usa los porcentajes y el límite de la ley (params)", () => {
  const d = P.estatal.deduccion_donativos.ley49_2002;
  assert.equal(A.porcentaje, d.tramo1_porcentaje);
  assert.equal(A.limite, d.tramo1_limite);
  const html = UI.htmlAvisoDonativos(A, { cuenta: "23 días", ultimo: false });
  assert.match(html, /80 %/);
  assert.match(html, /250 €/);
  assert.match(html, /href="\/donar-y-desgravar\/"/);
});

test("solo sale del 1 al 31 de diciembre, con cuenta atrás en días y luego en horas", () => {
  const e = f => UI.estadoAvisoDonativos(A, f);
  assert.equal(e(new Date(2026, 10, 30, 23, 0)), null);          // 30 de noviembre
  assert.equal(e(new Date(2027, 0, 1, 0, 0)), null);             // 1 de enero
  assert.equal(e(new Date(2026, 11, 1, 10, 0)).cuenta, "31 días");
  assert.equal(e(new Date(2026, 11, 8, 12, 0)).cuenta, "24 días");
  assert.equal(e(new Date(2026, 11, 30, 10, 0)).cuenta, "37 h 59 min");
  const ultimo = e(new Date(2026, 11, 31, 20, 30));
  assert.equal(ultimo.cuenta, "3 h 29 min");
  assert.equal(ultimo.ultimo, true);
  assert.equal(e(new Date(2026, 11, 31, 23, 59, 30)).cuenta, "1 min");
  assert.equal(e(new Date(2027, 11, 8, 12, 0)), null, "campaña de un solo año: no vuelve en 2027");
});

test("la versión autónoma (empaquetada) no lleva el aviso", () => {
  assert.match(readFileSync(new URL("../tools/empaquetar.mjs", import.meta.url), "utf8"), /avisoDonativos: null/);
});
