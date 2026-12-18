// Regla de Alex (28-09 y 17-11-2026): ningún dato personal del titular en la web publicada.
import { test } from "node:test";
import assert from "node:assert/strict";
import { readdirSync, readFileSync, statSync } from "node:fs";
import { join } from "node:path";
import { fileURLToPath } from "node:url";

const WEB = fileURLToPath(new URL("../web/", import.meta.url));
const ficheros = d => readdirSync(d).flatMap(f => { const p = join(d, f); return statSync(p).isDirectory() ? ficheros(p) : /\.(html|js|json|txt|xml|css|webmanifest)$/.test(f) ? [p] : []; });

// Desde la decisión de Alex del 13-12: su nombre y domicilio constan solo en el aviso legal
// (LSSI art. 10) y en la política de privacidad (RGPD art. 13). Su usuario de GitHub sigue fuera de la web.
const PAGINAS_LEGALES = new Set(["legal/aviso-legal.html", "legal/privacidad.html"]);
const relativa = p => p.slice(WEB.length).split("\\").join("/");

test("la web no contiene el usuario de GitHub del titular", () => {
  const con = ficheros(WEB).filter(p => /alexgalindo/i.test(readFileSync(p, "utf8")));
  assert.deepEqual(con, []);
});

test("el nombre del titular solo aparece en el aviso legal y la política de privacidad", () => {
  const con = ficheros(WEB).filter(p => !PAGINAS_LEGALES.has(relativa(p)) && /galindo/i.test(readFileSync(p, "utf8")));
  assert.deepEqual(con, []);
});
