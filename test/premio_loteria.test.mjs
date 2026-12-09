// Gravamen especial de loterías (DA 33.ª LIRPF): web/js/premio-loteria.js con los params publicados.
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { createRequire } from "node:module";

const require = createRequire(import.meta.url);
const { calcular } = require("../web/js/premio-loteria.js");
const g = JSON.parse(readFileSync(new URL("../web/datos/params.json", import.meta.url), "utf8")).estatal.gravamen_especial_loterias;

test("params: 40.000 € exentos, 20 %, mínimo 0,50 €, confirmado con fuente", () => {
  assert.equal(g.exento_por_decimo, 40000);
  assert.equal(g.tipo, 0.2);
  assert.equal(g.importe_minimo_decimo, 0.5);
  assert.equal(g.estado, "confirmado");
  assert.match(g.fuente, /BOE/);
});

test("premios: pequeños exentos, el Gordo deja 328.000 €", () => {
  assert.deepEqual([20, 100, 6000, 20000, 40000].map(p => calcular(p, 1, 20, g).impuesto), [0, 0, 0, 0, 0]);
  assert.equal(calcular(50000, 1, 20, g).neto, 48000);
  assert.equal(calcular(125000, 1, 20, g).neto, 108000);
  assert.equal(calcular(400000, 1, 20, g).impuesto, 72000);
  assert.equal(calcular(400000, 1, 20, g).neto, 328000);
});

test("décimo compartido: lo exento y la base se reparten por la cuota", () => {
  const r = calcular(400000, 0.25, 20, g);
  assert.equal(r.tuyo, 100000);
  assert.equal(r.impuesto, 18000);   // 25 % de 72.000
  assert.equal(r.neto, 82000);
});

test("décimo de menos de 0,50 €: lo exento se reduce en proporción", () => {
  // 0,25 € → exento 20.000 €: un premio de 30.000 € paga el 20 % de 10.000 €
  assert.equal(calcular(30000, 1, 0.25, g).impuesto, 2000);
});
