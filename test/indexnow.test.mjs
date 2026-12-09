// IndexNow (tools/indexnow.mjs): clave publicada en web/ y lista de URLs que solo sale del sitemap.
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { clave, entradas, urlsCambiadas, HOST } from "../tools/indexnow.mjs";

test("IndexNow: hay una clave en web/<clave>.txt con su propio valor", () => {
  const k = clave();
  assert.match(k, /^[0-9a-f]{32}$/);
  assert.equal(readFileSync(new URL(`../web/${k}.txt`, import.meta.url), "utf8").trim(), k);
});

test("IndexNow: avisa de las URLs nuevas o con lastmod distinto, nada más", () => {
  const s = xs => `<urlset>${xs.map(([u, f]) => `<url><loc>${u}</loc><lastmod>${f}</lastmod></url>`).join("")}</urlset>`;
  const a = s([[`https://${HOST}/`, "2026-12-01"], [`https://${HOST}/irpf/madrid/`, "2026-12-01"]]);
  const b = s([[`https://${HOST}/`, "2026-12-01"], [`https://${HOST}/irpf/madrid/`, "2026-12-09"], [`https://${HOST}/nueva/`, "2026-12-09"]]);
  assert.deepEqual(urlsCambiadas(a, b), [`https://${HOST}/irpf/madrid/`, `https://${HOST}/nueva/`]);
  assert.deepEqual(urlsCambiadas(b, b), []);
  assert.equal(urlsCambiadas("", b).length, 3);
});

test("IndexNow: solo con URLs del sitemap (las noindex nunca están en él)", () => {
  const sitemap = readFileSync(new URL("../web/sitemap.xml", import.meta.url), "utf8");
  const urls = [...entradas(sitemap).keys()];
  assert.ok(urls.length > 100);
  assert.ok(urls.every(u => u.startsWith(`https://${HOST}/`)));
  assert.ok(!urls.some(u => /\/sueldo-neto\/\d+\/[a-z-]+\/[a-z0-9-]+\/$/.test(u)), "las de situación familiar (noindex) no están");
});
