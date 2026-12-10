/* =============================================================================
 * Mapafiscal — calculadoras de temporada (diciembre), en páginas generadas por
 * tools/seo_temporada.mjs:
 *  - /plan-de-pensiones-ahorro-fiscal/: cuánto baja tu IRPF del año aportar al plan antes
 *    del 31-12. Usa la misma función que la vista #plan-pensiones (herramientas.plan): la
 *    diferencia de IRPF del año liquidando con el motor con y sin la aportación.
 *  - /paga-extra-diciembre-neta/: lo que queda neto de la paga extra. Usa irpfsim.sueldoNeto
 *    (paridad con R/15_sueldo_neto.R) y reparte el IRPF del año con su tipo medio.
 * Aquí no hay cifras de la norma: todo sale de datos/params*.json a través del motor.
 * Los mismos cálculos los usan las tablas de las páginas y test/temporada.test.mjs.
 * ========================================================================== */
(function () {
  "use strict";
  const NODO = typeof module !== "undefined" && module.exports;
  const motor = () => (NODO ? require("./irpfsim.js") : window.irpfsim);
  const herr = () => (NODO ? require("./herramientas.js") : window.MapafiscalHerramientas);
  const red2 = n => Math.round((n + 1e-9) * 100) / 100;
  const EDAD = 40;   // el supuesto de las páginas de sueldo neto

  // ---- plan de pensiones ---------------------------------------------------------------
  // Navarra (art. 55 de su TR del IRPF) no está en la herramienta #plan-pensiones: tampoco aquí.
  const planAplicable = (P, t) => !!P.territorios[t] && P.territorios[t].regimen !== "foral_navarra";
  // o: { bruto, territorio, aportacion, contribucionEmpresa }
  function planPensiones(P, o) {
    const H = motor(), HT = herr();
    const emp = Math.max(0, +o.contribucionEmpresa || 0), bruto = Math.max(0, +o.bruto || 0);
    const datos = { bruto, territorio: o.territorio, aportacion: Math.max(0, +o.aportacion || 0), contribucionEmpresa: emp, edad: EDAD, tipoContrato: "indefinido" };
    const r = HT.plan(P, datos);
    const regimen = P.territorios[o.territorio].regimen;
    const out = Object.assign({ regimen, contribucionEmpresa: emp }, r);
    if (regimen === "comun") {
      // art. 52.1 LIRPF: el menor de 1.500 € (+ contribuciones empresariales hasta 8.500 €)
      // y el 30 % de los rendimientos netos del trabajo
      const rs = P.estatal.reduccion_prevision_social;
      const cot = H.cotizacionesTrabajador(bruto, P, "indefinido");
      const rend = Math.max(0, bruto + emp - cot - P.estatal.trabajo_otros_gastos.generico);
      out.topeAbsoluto = rs.limite_general_abs + Math.min(rs.incremento_contribucion_empresarial, emp);
      out.topePct = red2(rs.limite_general_pct_rend * rend);
      out.rendimientoNeto = red2(rend);
    }
    return out;
  }

  // ---- paga extra ----------------------------------------------------------------------
  // La cotización del trabajador es mensual sobre bruto anual / 12 (las extras van prorrateadas
  // en la base de cada mes), así que la paga extra no cotiza aparte. El IRPF se reparte entre
  // todas las pagas con el tipo medio del año (IRPF del año / bruto).
  // o: { bruto, pagas (12|14), territorio }
  function pagaExtra(P, o) {
    const H = motor();
    const bruto = Math.max(0, +o.bruto || 0), pagas = +o.pagas === 12 ? 12 : 14, extras = pagas - 12;
    const s = H.sueldoNeto({ bruto, territorio: o.territorio, edad: EDAD, hijos: [], tipoContrato: "indefinido" }, P);
    const tipoMedio = bruto > 0 ? s.irpf / bruto : 0;
    const brutoPaga = bruto / pagas, ssMes = s.cotizaciones / 12;
    const extraBruta = extras ? brutoPaga : 0;
    const irpfExtra = extraBruta * tipoMedio, irpfMes = brutoPaga * tipoMedio;
    const netoMes = brutoPaga - ssMes - irpfMes, netoExtra = extraBruta - irpfExtra;
    return {
      bruto, pagas, extras, irpfAnual: s.irpf, cotizacionesAnual: s.cotizaciones, netoAnual: s.neto, tipoMedio,
      baseCotizacionMensual: H.cotizacionesTrabajadorDetalle(bruto, P, "indefinido").baseMensual,
      brutoPaga: red2(brutoPaga), ssMes: red2(ssMes), irpfMes: red2(irpfMes), netoMes: red2(netoMes),
      extraBruta: red2(extraBruta), ssExtra: 0, irpfExtra: red2(irpfExtra), netoExtra: red2(netoExtra),
      netoDiciembre: red2(netoMes + netoExtra)
    };
  }

  const CALCULOS = { EDAD, planAplicable, planPensiones, pagaExtra };
  if (NODO) { module.exports = CALCULOS; return; }
  window.MapafiscalTemporada = CALCULOS;

  // ---- navegador -------------------------------------------------------------------------
  const raiz = document.querySelector("[data-temporada]");
  if (!raiz) return;
  const tipo = raiz.dataset.temporada;
  const yo = document.currentScript;
  const version = (yo && (yo.src.match(/\?v=[^#]*/) || [""])[0]) || "";
  const baseJs = yo && yo.src ? new URL(".", yo.src) : new URL("/js/", location.href);
  const baseDatos = new URL("../datos/", baseJs);
  const ejercicio = Number(raiz.dataset.ejercicio) || null;
  const $ = sel => raiz.querySelector(sel);
  const esc = s => String(s == null ? "" : s).replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
  const miles = s => s.replace(/\B(?=(\d{3})+(?!\d))/g, ".");
  const eur0 = n => (Math.round(n) < 0 ? "−" : "") + miles(Math.abs(Math.round(n || 0)).toString()) + " €";
  const pct = n => (Math.round(n * 1000) / 10).toFixed(1).replace(".", ",") + " %";
  const nombre = sel => { const o = sel.options[sel.selectedIndex]; return o ? o.textContent : ""; };
  const cargarScript = src => new Promise((ok, mal) => {
    const s = document.createElement("script");
    s.src = src; s.async = true; s.onload = ok; s.onerror = () => mal(new Error("No se pudo cargar " + src));
    document.head.appendChild(s);
  });
  const json = async f => { const r = await fetch(new URL(f, baseDatos), { cache: "no-cache" }); if (!r.ok) throw new Error("No se pudo cargar " + f); return r.json(); };
  async function cargarParams() {
    const P0 = await json("params.json");
    if (!ejercicio || P0.ejercicio === ejercicio) return P0;
    try { return await json(`params_${ejercicio}.json`); } catch (e) { return P0; }
  }
  // «30.000», «1500,50» o «1 500» → número
  const leer = (el, tope) => {
    const t = String(el.value || "").replace(/[\s€]/g, "").replace(/\.(?=\d{3}(\D|$))/g, "").replace(",", ".");
    const v = parseFloat(t);
    return Number.isFinite(v) ? Math.max(0, Math.min(tope, v)) : 0;
  };
  const res = $(".cr-res");
  let P = null, preparado = null;
  function preparar() {
    if (!preparado) {
      raiz.setAttribute("aria-busy", "true");
      preparado = (window.irpfsim ? Promise.resolve() : cargarScript(new URL("irpfsim.js", baseJs) + version))
        .then(() => Promise.all([tipo === "plan" && !window.MapafiscalHerramientas ? cargarScript(new URL("herramientas.js", baseJs) + version) : null, cargarParams()]))
        .then(([, params]) => { P = params; raiz.removeAttribute("aria-busy"); pintar(); })
        .catch(e => { preparado = null; raiz.removeAttribute("aria-busy"); res.innerHTML = `<p class="cr-aviso">No se ha podido cargar la calculadora (${esc(e.message)}).</p>`; });
    }
    return preparado;
  }
  const dato = (dt, dd) => `<div><dt>${esc(dt)}</dt><dd>${dd}</dd></div>`;

  function pintarPlan() {
    const terr = $("#tp-territorio").value, bruto = leer($("#tp-bruto"), 1e7);
    const r = planPensiones(P, { bruto, territorio: terr, aportacion: leer($("#tp-aportacion"), 1e6), contribucionEmpresa: leer($("#tp-empresa"), 1e6) });
    const lim = r.regimen === "comun"
      ? dato("Límite 1.500 € + empresa", eur0(r.topeAbsoluto)) + dato("30 % de tus rendimientos", eur0(r.topePct))
      : "";
    res.innerHTML = `<p class="cr-cifra"><span class="cr-xl" data-tp="ahorro">${eur0(r.ahorro)}</span>
        <span class="cr-etq">menos de IRPF en ${esc(nombre($("#tp-territorio")))} por aportar ${eur0(r.aportacionComputable)} antes del 31 de diciembre</span></p>
      <dl class="cr-datos">
        ${dato("IRPF sin aportar", eur0(r.irpfSin))}${dato("IRPF aportando", eur0(r.irpfCon))}
        ${dato("Te devuelven por euro", r.aportacionComputable > 0 ? pct(r.porEuro) : "—")}
        ${dato("Tu límite de aportación", eur0(r.limite))}${lim}
        ${dato("Ahorro máximo", eur0(r.ahorroMax))}
      </dl>
      <p class="cr-frase">${r.exceso > 0.5 ? `Aportas ${eur0(r.exceso)} por encima de tu límite: ese exceso no reduce la base de este año. ` : ""}${r.ahorroMax < 0.5 ? "Con este sueldo no pagas IRPF que reducir: aportar este año no te ahorra impuestos." : `Aportando ${eur0(r.optima)} ya consigues el ahorro máximo.`}</p>`;
  }
  function pintarPaga() {
    const terr = $("#tx-territorio").value, bruto = leer($("#tx-bruto"), 1e7);
    const pagas = (raiz.querySelector('input[name="tx-pagas"]:checked') || {}).value === "12" ? 12 : 14;
    const r = pagaExtra(P, { bruto, pagas, territorio: terr });
    res.innerHTML = r.extras
      ? `<p class="cr-cifra"><span class="cr-xl" data-tx="extra">${eur0(r.netoExtra)}</span>
        <span class="cr-etq">netos de paga extra en ${esc(nombre($("#tx-territorio")))} · ${eur0(r.netoDiciembre)} en la nómina de diciembre</span></p>
      <dl class="cr-datos">
        ${dato("Paga extra bruta", eur0(r.extraBruta))}${dato("Seguridad Social de la extra", eur0(0))}
        ${dato("IRPF de la extra", eur0(r.irpfExtra))}${dato("Tipo medio de IRPF", pct(r.tipoMedio))}
        ${dato("Nómina normal neta", eur0(r.netoMes))}${dato("Neto al año", eur0(r.netoAnual))}
      </dl>`
      : `<p class="cr-cifra"><span class="cr-xl">${eur0(r.netoMes)}</span><span class="cr-etq">netos al mes en 12 pagas: la extra va prorrateada en cada nómina</span></p>
      <dl class="cr-datos">${dato("Neto al año", eur0(r.netoAnual))}${dato("Tipo medio de IRPF", pct(r.tipoMedio))}${dato("Seguridad Social al mes", eur0(r.ssMes))}</dl>`;
  }
  function pintar() {
    if (!P) return;
    try { tipo === "plan" ? pintarPlan() : pintarPaga(); }
    catch (e) { res.innerHTML = '<p class="cr-aviso">Revisa los datos: no se ha podido calcular.</p>'; }
  }
  const alCambiar = () => { if (P) pintar(); else preparar(); };
  raiz.addEventListener("input", alCambiar);
  raiz.addEventListener("change", alCambiar);
  raiz.querySelector("form").addEventListener("submit", e => { e.preventDefault(); alCambiar(); });
  if ("IntersectionObserver" in window) {
    const io = new IntersectionObserver(es => { if (es.some(e => e.isIntersecting)) { io.disconnect(); preparar(); } }, { rootMargin: "200px 0px" });
    io.observe(raiz);
  } else preparar();
})();
