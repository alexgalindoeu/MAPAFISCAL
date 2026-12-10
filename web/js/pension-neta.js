/* =============================================================================
 * Mapafiscal — calculadora de pensión neta de /pensiones-netas/ (docs/13). El bloque lo
 * escribe tools/seo_pensiones.mjs con el importe y el territorio de la página.
 *
 * No calcula nada propio: usa irpfsim.pensionNeta (paridad al céntimo con pension_neta() de
 * R/15_sueldo_neto.R). El motor y datos/params*.json se cargan solo cuando el bloque se
 * acerca a la pantalla o al primer toque.
 * ========================================================================== */
(function () {
  "use strict";
  const raiz = document.querySelector("[data-calculadora-pension]");
  if (!raiz) return;
  const yo = document.currentScript;
  const version = (yo && (yo.src.match(/\?v=[^#]*/) || [""])[0]) || "";
  const baseJs = yo && yo.src ? new URL(".", yo.src) : new URL("/js/", location.href);
  const baseDatos = new URL("../datos/", baseJs);
  const $ = sel => raiz.querySelector(sel);
  const campo = { bruto: $("#pn-bruto"), terr: $("#pn-territorio"), edad: $("#pn-edad"), exenta: $("#pn-exenta"), res: $("#pn-res") };
  const ejercicio = Number(raiz.dataset.ejercicio) || null;
  const IMPORTES = (raiz.dataset.importes || "").split(",").map(Number).filter(Boolean);
  const TOPE = 1e6;

  const esc = s => String(s == null ? "" : s).replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
  const miles = s => s.replace(/\B(?=(\d{3})+(?!\d))/g, ".");
  // «−0 €» nunca: el signo solo si la cifra redondeada no es 0
  const eur0 = n => (Math.round(n) < 0 ? "−" : "") + miles(Math.abs(Math.round(n || 0)).toString()) + " €";
  const pct = n => (Math.round(n * 1000) / 10).toFixed(1).replace(".", ",") + " %";
  const opcion = t => campo.terr.querySelector(`option[value="${t}"]`);
  const nombre = t => { const o = opcion(t); return o ? o.textContent : t; };

  const cargarScript = src => new Promise((ok, mal) => {
    const s = document.createElement("script");
    s.src = src; s.async = true; s.onload = ok; s.onerror = () => mal(new Error("No se pudo cargar " + src));
    document.head.appendChild(s);
  });
  const json = async f => {
    const r = await fetch(new URL(f, baseDatos), { cache: "no-cache" });
    if (!r.ok) throw new Error("No se pudo cargar " + f);
    return r.json();
  };
  async function cargarParams() {
    const P0 = await json("params.json");
    if (!ejercicio || P0.ejercicio === ejercicio) return P0;
    try { return await json(`params_${ejercicio}.json`); } catch (e) { return P0; }
  }
  let preparado = null, P = null;
  function preparar() {
    if (!preparado) {
      raiz.setAttribute("aria-busy", "true");
      preparado = Promise.all([window.irpfsim ? null : cargarScript(new URL("irpfsim.js", baseJs) + version), cargarParams()])
        .then(([, params]) => { P = params; raiz.removeAttribute("aria-busy"); pintar(); })
        .catch(e => { preparado = null; raiz.removeAttribute("aria-busy");
          campo.res.innerHTML = `<p class="cr-aviso">No se ha podido cargar la calculadora (${esc(e.message)}).</p>`; });
    }
    return preparado;
  }

  // «1.500», «1500,50» o «1 500» → número
  function leerBruto() {
    const t = String(campo.bruto.value || "").replace(/[\s€]/g, "").replace(/\.(?=\d{3}(\D|$))/g, "").replace(",", ".");
    const v = parseFloat(t);
    return Number.isFinite(v) ? Math.max(0, Math.min(TOPE, v)) : 0;
  }
  const pagas = () => { const r = raiz.querySelector('input[name="pn-pagas"]:checked'); return r && r.value === "12" ? 12 : 14; };

  // página más cercana con el bruto por paga en 14 pagas (solo si el importe es de los publicados)
  function enlacePagina(porPaga14, terr) {
    if (!IMPORTES.length || porPaga14 <= 0) return "";
    const cerca = IMPORTES.reduce((a, b) => Math.abs(b - porPaga14) < Math.abs(a - porPaga14) ? b : a);
    if (Math.abs(cerca - porPaga14) > 50) return "";
    const o = opcion(terr);
    return `<a href="/pensiones-netas/${cerca}-euros/${o ? o.dataset.slug + "/" : ""}">Pensión de ${eur0(cerca)} en ${esc(nombre(terr))}: tabla completa</a>`;
  }

  function pintar() {
    if (!P) return;
    const porPaga = leerBruto(), np = pagas(), terr = campo.terr.value, edad = Number(campo.edad.value), exenta = campo.exenta.checked;
    const bruto = porPaga * np;
    let todos;
    try {
      todos = Array.from(campo.terr.options, o => o.value).filter(t => P.territorios[t])
        .map(t => ({ t, s: window.irpfsim.pensionNeta({ bruto, territorio: t, edad, pagas: np, exenta }, P) }));
    } catch (e) { campo.res.innerHTML = '<p class="cr-aviso">Revisa la pensión: no se ha podido calcular.</p>'; return; }
    const mio = todos.find(x => x.t === terr);
    if (!mio) return;
    const s = mio.s, b = Math.round(bruto), neto = Math.round(s.neto), irpf = b - neto;
    const orden = todos.slice().sort((x, y) => x.s.irpf - y.s.irpf), barato = orden[0], caro = orden[orden.length - 1];
    let frase;
    if (exenta) frase = "Pensión exenta (art. 7.f de la Ley del IRPF): no paga IRPF en ningún territorio.";
    else if (Math.round(caro.s.irpf) <= 0) frase = "Con esta pensión y sin otras rentas no pagarías IRPF en ningún territorio.";
    else frase = `En ${esc(nombre(barato.t))} pagarías ${eur0(Math.max(0, s.irpf - barato.s.irpf))} menos al año y en ${esc(nombre(caro.t))}, ${eur0(Math.max(0, caro.s.irpf - s.irpf))} más.`;
    const pagina = np === 14 ? enlacePagina(porPaga, terr) : enlacePagina(bruto / 14, terr);
    campo.res.innerHTML = `<p class="cr-cifra"><span class="cr-xl" data-pn="neto-paga">${eur0(neto / np)}</span>
        <span class="cr-etq">netos por paga en ${np} pagas · ${eur0(neto)} al año en ${esc(nombre(terr))}</span></p>
      <dl class="cr-datos">
        <div><dt>Bruto al año</dt><dd data-pn="bruto">${eur0(b)}</dd></div>
        <div><dt>IRPF del año</dt><dd data-pn="irpf">${eur0(irpf)}</dd></div>
        <div><dt>Neto al año</dt><dd data-pn="neto">${eur0(neto)}</dd></div>
        <div><dt>En 12 pagas</dt><dd data-pn="mes12">${eur0(neto / 12)}</dd></div>
        <div><dt>En 14 pagas</dt><dd data-pn="mes14">${eur0(neto / 14)}</dd></div>
        <div><dt>Tipo medio</dt><dd data-pn="medio">${pct(b > 0 ? irpf / b : 0)}</dd></div>
      </dl>
      <p class="cr-frase">${frase}</p>${pagina ? `<p class="cr-frase pn-enlace">${pagina}</p>` : ""}`;
  }

  const alCambiar = () => { if (P) pintar(); else preparar(); };
  campo.bruto.addEventListener("input", alCambiar);
  [campo.terr, campo.edad, campo.exenta].forEach(c => c.addEventListener("change", alCambiar));
  raiz.addEventListener("change", e => { if (e.target.name === "pn-pagas") alCambiar(); });
  raiz.querySelector("form").addEventListener("submit", e => { e.preventDefault(); alCambiar(); });
  ["pointerdown", "focusin", "touchstart"].forEach(ev => raiz.addEventListener(ev, () => preparar(), { once: true, passive: true }));
  if ("IntersectionObserver" in window) {
    const io = new IntersectionObserver(es => { if (es.some(e => e.isIntersecting)) { io.disconnect(); preparar(); } }, { rootMargin: "200px 0px" });
    io.observe(raiz);
  } else preparar();
})();
