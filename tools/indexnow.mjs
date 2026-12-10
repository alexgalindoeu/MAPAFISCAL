// IndexNow (Bing, Yandex, Seznam…): avisa de las páginas indexables que han cambiado al publicar.
//
// La lista sale del sitemap (solo lleva páginas indexables: las noindex nunca se avisan):
// URL nueva o con `lastmod` distinto respecto al sitemap del commit anterior.
// La clave es pública por diseño (IndexNow la comprueba en https://mapafiscal.es/<clave>.txt).
//
//   node tools/indexnow.mjs --desde <commit>   lo que usa «Publicar web» (push a main)
//   node tools/indexnow.mjs --todas            todas las URLs del sitemap (primera vez, a mano)
//   node tools/indexnow.mjs --desde <c> --seco  solo lista, no envía
import { readFileSync, readdirSync } from "node:fs";
import { execFileSync } from "node:child_process";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const RAIZ = resolve(dirname(fileURLToPath(import.meta.url)), "..");
export const HOST = "mapafiscal.es";
export const API = "https://api.indexnow.org/indexnow";
const MAX = 10000;   // límite de URLs por envío de IndexNow

// La clave: el único web/<32 hex>.txt cuyo contenido es su propio nombre.
export function clave(dir = join(RAIZ, "web")) {
  const c = readdirSync(dir).filter(f => /^[0-9a-f]{32}\.txt$/.test(f))
    .filter(f => readFileSync(join(dir, f), "utf8").trim() === f.slice(0, 32));
  if (c.length !== 1) throw new Error(`Se esperaba un fichero de clave IndexNow en web/, hay ${c.length}`);
  return c[0].slice(0, 32);
}

// { url: lastmod } de un sitemap.xml
export function entradas(xml) {
  const m = new Map();
  for (const u of xml.matchAll(/<url><loc>([^<]+)<\/loc>(?:<lastmod>([^<]*)<\/lastmod>)?/g)) m.set(u[1], u[2] || "");
  return m;
}

// URLs nuevas o con lastmod distinto (solo del sitio).
export function urlsCambiadas(antes, ahora) {
  const a = entradas(antes || ""), b = entradas(ahora);
  return [...b].filter(([u, f]) => u.startsWith(`https://${HOST}/`) && a.get(u) !== f).map(([u]) => u);
}

async function main() {
  const args = process.argv.slice(2), i = args.indexOf("--desde");
  const ahora = readFileSync(join(RAIZ, "web", "sitemap.xml"), "utf8");
  let urls;
  if (args.includes("--todas")) urls = [...entradas(ahora).keys()];
  else {
    const desde = i >= 0 ? args[i + 1] : "";
    if (!desde || /^0+$/.test(desde)) { console.log("IndexNow: sin commit anterior; nada que avisar (usa --todas a mano)."); return; }
    let antes = "";
    try { antes = execFileSync("git", ["show", `${desde}:web/sitemap.xml`], { cwd: RAIZ, encoding: "utf8", maxBuffer: 64 << 20 }); }
    catch { console.log(`IndexNow: no se pudo leer el sitemap de ${desde}; se avisan todas.`); }
    urls = urlsCambiadas(antes, ahora);
  }
  urls = urls.slice(0, MAX);
  console.log(`IndexNow: ${urls.length} URL(s) cambiadas.`);
  if (!urls.length || args.includes("--seco")) { urls.forEach(u => console.log("  " + u)); return; }
  const k = clave();
  const r = await fetch(API, {
    method: "POST", headers: { "Content-Type": "application/json; charset=utf-8" },
    body: JSON.stringify({ host: HOST, key: k, keyLocation: `https://${HOST}/${k}.txt`, urlList: urls })
  });
  // 200/202: recibido. Cualquier otra cosa se registra, pero nunca rompe la publicación.
  console.log(`IndexNow: respuesta ${r.status} ${r.statusText}`);
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  main().catch(e => { console.log("IndexNow: error (la web ya está publicada):", e.message); });
}
