// Ninguna página publicada puede llevar marcas sin sustituir de los generadores
// (@@FECHA_CONTENIDO@@, @@FECHA_CONTENIDO_LARGA@@…): se verían tal cual en la web.
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync, readdirSync } from "node:fs";
import { join, dirname, relative } from "node:path";
import { fileURLToPath } from "node:url";

const WEB = join(dirname(fileURLToPath(import.meta.url)), "..", "web");

function htmls(dir) {
  return readdirSync(dir, { withFileTypes: true }).flatMap(e =>
    e.isDirectory() ? htmls(join(dir, e.name)) : e.name.endsWith(".html") ? [join(dir, e.name)] : []);
}

test("ninguna página de web/ conserva marcas @@…@@ de los generadores", () => {
  const malas = htmls(WEB).filter(f => /@@[A-Z_]+@@/.test(readFileSync(f, "utf8"))).map(f => relative(WEB, f));
  assert.deepEqual(malas, []);
});
