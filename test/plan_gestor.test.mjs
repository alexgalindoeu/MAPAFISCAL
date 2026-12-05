// Plan Gestor oculto (planGestor: false en config.js): se guarda para el futuro, pero la web
// general no enseña «Planes» ni «Mis clientes» y los textos no lo mencionan.
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync, existsSync } from "node:fs";
import { createRequire } from "node:module";
const require = createRequire(import.meta.url);
const UI = require("../web/js/ui.js");

const leer = ruta => readFileSync(new URL("../" + ruta, import.meta.url), "utf8");

test("config.js: planGestor apagado", () => {
  const window = {};
  new Function("window", leer("web/config.js"))(window);
  assert.equal(window.MAPAFISCAL_CONFIG.planGestor, false);
});

test("panel de herramientas: sin «Planes» ni «Mis clientes» con el plan Gestor oculto", () => {
  const oculto = UI.htmlPanel({ enApp: true, base: "", gestor: false });
  assert.doesNotMatch(oculto, /href="#planes"/);
  assert.doesNotMatch(oculto, /href="#clientes"/);
  const visible = UI.htmlPanel({ enApp: true, base: "", gestor: true });
  assert.match(visible, /href="#planes"/);
  assert.match(visible, /href="#clientes"/);
});

test("app.js: las vistas de planes y clientes se cierran salvo a quien tiene plan", () => {
  const app = leer("web/js/app.js");
  assert.match(app, /const GESTOR = CFG\.planGestor !== false/);
  assert.match(app, /gestorVisible = \(\) => GESTOR \|\| tienePlan\(\)/);
});

test("«Sobre» y «Contacto» generadas no mencionan el plan Gestor", () => {
  for (const ruta of ["web/sobre-mapafiscal/index.html", "web/contacto/index.html"]) {
    if (!existsSync(new URL("../" + ruta, import.meta.url))) continue;
    assert.doesNotMatch(leer(ruta), /plan Gestor/i, ruta);
  }
});
