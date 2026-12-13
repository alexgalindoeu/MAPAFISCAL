/* =============================================================================
 * Mapafiscal — enlaces de afiliado (bancos, brókers, gestorías…) según el cálculo.
 *
 * Las ofertas están en web/datos/afiliados.json: cada una con su categoría, su enlace, sus
 * textos, sus reglas y las zonas de la web donde puede salir. Se encienden con `activo: true`
 * en la oferta y `afiliados: true` en config.js.
 *
 * Reglas (las mismas para todas las zonas):
 * - Un bloque por página, siempre debajo del contenido o del desglose, con la etiqueta
 *   «Publicidad · enlaces de afiliado» (art. 20 LSSI) y enlaces rel="sponsored noopener".
 * - Si no hay ofertas activas o no encaja ninguna, no se pinta nada (ni el hueco).
 * - Nunca para quien tiene plan de pago, igual que los anuncios.
 * - Ningún script ni píxel de las redes de afiliación: solo enlaces normales.
 * - Los datos del cálculo no salen del navegador: ni en la URL del enlace ni en la analítica.
 *   La analítica solo recibe «afiliado_visto/<id>/<zona>» y «afiliado_clic/<id>/<zona>».
 * - El ahorro del plan de pensiones se calcula con el motor (la misma declaración con la
 *   aportación de más), no multiplicando por el tipo marginal.
 *
 * Reglas de cada oferta (todas opcionales; en las páginas fijas, la que pide un dato que la
 * página no tiene no filtra):
 *   regimen: ["comun"]           régimen del territorio (comun, foral_pais_vasco, foral_navarra)
 *   marginal_min: 0.37           tipo marginal mínimo (estatal + autonómico, o foral)
 *   neto_mensual_min / _max      neto al mes en 12 pagas (sueldo menos IRPF y Seguridad Social)
 *   con_nomina: true             que haya rendimientos del trabajo
 *   ahorro_plan_min: 300         ahorro mínimo en el IRPF aportando `aportacion_plan` € más
 *   con_actividad: true          que haya rendimientos de una actividad económica (autónomos)
 *   con_capital: true            que haya rendimientos del capital mobiliario (intereses, dividendos)
 *   mes_min / mes_max: 10 / 12   meses del año (1-12) en que puede salir, p. ej. el plan de
 *                                pensiones en el cierre del año (aportar antes del 31 de diciembre)
 *
 * En Node (test/afiliados.test.mjs) exporta la lógica pura.
 * ========================================================================== */
(function () {
  "use strict";

  const ZONAS = ["calculadora", "sueldo-neto", "comparar-sueldo", "planes-pensiones", "rescate", "vivienda", "autonomos"];
  const REGIMENES = ["comun", "foral_pais_vasco", "foral_navarra"];
  const CATEGORIAS = ["gestoria", "plan_pensiones", "cuenta_nomina", "broker_hipotecario",
    "facturacion_autonomos", "asesoria_autonomos", "cuenta_remunerada", "seguro_vida"];
  const ID = /^(?![0-9-]+$)[a-z0-9-]{1,40}$/;   // como en analitica.js: nunca solo cifras
  const MAX = { calculadora: 2, vivienda: 2 };   // ofertas por bloque; en el resto de zonas, 1

  const esc = s => String(s == null ? "" : s).replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
  const eur0 = n => String(Math.round(n)).replace(/\B(?=(\d{3})+(?!\d))/g, ".") + " €";
  const num = v => (typeof v === "number" && isFinite(v) ? v : undefined);

  // Solo enlaces https sin credenciales; cualquier otra cosa invalida la oferta.
  function urlSegura(u) {
    try {
      const x = new URL(String(u));
      return x.protocol === "https:" && !x.username && !x.password ? x.href : null;
    } catch (e) { return null; }
  }

  // ¿La oferta encaja con el perfil? Un dato que el perfil no trae (undefined) no filtra.
  function cumple(o, perfil) {
    const r = o.reglas || {}, p = perfil || {};
    if (Array.isArray(r.regimen) && p.regimen !== undefined && !r.regimen.includes(p.regimen)) return false;
    if (num(r.marginal_min) !== undefined && num(p.marginal) !== undefined && p.marginal + 1e-9 < r.marginal_min) return false;
    if (num(r.neto_mensual_min) !== undefined && num(p.netoMensual) !== undefined && p.netoMensual < r.neto_mensual_min) return false;
    if (num(r.neto_mensual_max) !== undefined && num(p.netoMensual) !== undefined && p.netoMensual > r.neto_mensual_max) return false;
    if (r.con_nomina && p.conNomina === false) return false;
    if (r.con_actividad && p.conActividad === false) return false;
    if (r.con_capital && p.conCapital === false) return false;
    if (num(r.mes_min) !== undefined && num(p.mes) !== undefined && p.mes < r.mes_min) return false;
    if (num(r.mes_max) !== undefined && num(p.mes) !== undefined && p.mes > r.mes_max) return false;
    if (num(r.ahorro_plan_min) !== undefined && num(p.ahorroPlan) !== undefined && p.ahorroPlan < r.ahorro_plan_min) return false;
    return true;
  }

  // Texto de la oferta con sus cifras ({ahorro}, {aportacion}). Si falta alguna, el texto
  // general; si tampoco hay, null (la oferta no sale).
  function texto(o, perfil, datos) {
    const p = perfil || {}, aport = num(datos && datos.aportacion_plan) || 1500;
    const valores = { ahorro: num(p.ahorroPlan) !== undefined ? eur0(p.ahorroPlan) : undefined, aportacion: eur0(aport) };
    let falta = false;
    const t = String(o.texto || "").replace(/\{(\w+)\}/g, (m, k) => {
      if (valores[k] === undefined) { falta = true; return m; }
      return valores[k];
    });
    if (!falta && t) return t;
    return o.texto_general ? String(o.texto_general) : null;
  }

  // Ofertas para una zona: activas, válidas, con la zona, que cumplan las reglas y con texto;
  // por prioridad (mayor primero), una por categoría y como mucho MAX[zona] (1 por defecto).
  function elegir(datos, zona, perfil, max) {
    if (!datos || !Array.isArray(datos.ofertas) || !ZONAS.includes(zona)) return [];
    const tope = max || MAX[zona] || 1, vistas = new Set(), out = [];
    const candidatas = datos.ofertas
      .filter(o => o && o.activo === true && ID.test(o.id || "") && CATEGORIAS.includes(o.categoria)
        && urlSegura(o.url) && Array.isArray(o.zonas) && o.zonas.includes(zona) && cumple(o, perfil))
      .map((o, i) => ({ o, i, t: texto(o, perfil, datos) }))
      .filter(x => x.t)
      .sort((a, b) => (num(b.o.prioridad) || 0) - (num(a.o.prioridad) || 0) || a.i - b.i);
    for (const x of candidatas) {
      if (out.length >= tope || vistas.has(x.o.categoria)) continue;
      vistas.add(x.o.categoria);
      out.push(Object.assign({}, x.o, { url: urlSegura(x.o.url), textoFinal: x.t }));
    }
    return out;
  }

  // HTML del bloque (todo escapado). Vacío si no hay ofertas.
  function bloqueHtml(ofertas, zona, nota) {
    if (!ofertas || !ofertas.length) return "";
    const items = ofertas.map(o => `<li class="afiliado">
      <p class="afiliado-tit">${esc(o.titulo)}${o.anunciante ? ` <span class="afiliado-anunciante">· ${esc(o.anunciante)}</span>` : ""}</p>
      <p class="afiliado-txt">${esc(o.textoFinal)}</p>
      <a class="btn btn-sec btn-sm afiliado-btn" href="${esc(o.url)}" rel="sponsored noopener" target="_blank" data-afiliado="${esc(o.id)}" data-afiliado-zona="${esc(zona)}">${esc(o.boton || "Ver la oferta")}</a>
      ${o.aviso ? `<p class="afiliado-aviso">${esc(o.aviso)}</p>` : ""}
    </li>`).join("");
    return `<p class="afiliados-etiqueta">Publicidad · enlaces de afiliado</p>
    <ul class="afiliados-lista">${items}</ul>
    <p class="afiliados-nota">${esc(nota || "Si contratas desde estos enlaces, Mapafiscal puede cobrar una comisión. No cambia ningún cálculo ni la información de la web.")} <a href="/legal/aviso-legal.html#afiliados">Cómo funcionan estos enlaces</a></p>`;
  }

  // Ahorro en el IRPF del mismo cálculo con `extra` € más de aportación del declarante a planes
  // de pensiones (o EPSV): la diferencia entre las dos declaraciones del motor. Si ya llega al
  // límite, o no tiene rentas que reducir, sale 0.
  function ahorroPlan(hogar, P, motor, extra) {
    if (!hogar || !P || !motor || !(extra > 0)) return 0;
    const h = JSON.parse(JSON.stringify(hogar));
    const d1 = (h.miembros || []).find(m => m.rol === "declarante");
    if (!d1) return 0;
    const ps = Object.assign({}, d1.previsionSocial || {});
    ps.aportacionIndividual = (num(ps.aportacionIndividual) || 0) + extra;
    d1.previsionSocial = ps;
    try {
      const antes = motor.irpfAnual(motor.liquidar(hogar, P, "auto"));
      const despues = motor.irpfAnual(motor.liquidar(h, P, "auto"));
      return Math.max(0, Math.round((antes - despues) * 100) / 100);
    } catch (e) { return 0; }
  }

  // Mes del año (1-12) del navegador; solo para reglas de calendario, no sale de él.
  const mesActual = () => new Date().getMonth() + 1;

  // Perfil del cálculo para las reglas, a partir de lo que da app.js (perfilAfiliados).
  function perfilDeCalculo(base, motor, datos) {
    if (!base) return null;
    return {
      regimen: base.regimen, marginal: base.marginal, conNomina: !!base.conNomina,
      conActividad: !!base.conActividad, conCapital: !!base.conCapital, mes: mesActual(),
      netoMensual: num(base.netoAnual) !== undefined ? base.netoAnual / 12 : undefined,
      ahorroPlan: ahorroPlan(base.hogar, base.P, motor, num(datos && datos.aportacion_plan) || 1500)
    };
  }

  // Régimen de un territorio por su código (ES-NC, ES-PV-*, el resto común).
  const regimenDe = codigo => codigo === "ES-NC" ? "foral_navarra" : /^ES-PV-/.test(codigo || "") ? "foral_pais_vasco" : "comun";

  const eventoVisto = (id, zona) => ID.test(id) && ZONAS.includes(zona) ? `afiliado_visto/${id}/${zona}` : null;
  const eventoClic = (id, zona) => ID.test(id) && ZONAS.includes(zona) ? `afiliado_clic/${id}/${zona}` : null;

  const API = { mesActual, ZONAS, REGIMENES, CATEGORIAS, urlSegura, cumple, texto, elegir, bloqueHtml, ahorroPlan, perfilDeCalculo, regimenDe, eventoVisto, eventoClic };
  if (typeof module !== "undefined" && module.exports) { module.exports = API; return; }

  // ==== navegador ==========================================================================
  const cfg = window.MAPAFISCAL_CONFIG || {};
  if (!cfg.afiliados || cfg.demo) return;
  const PISTA_PLAN = "mapafiscal.sinAnuncios";   // la guarda anuncios.js: «esta cuenta tiene plan»

  let datos = null, conPlan = false, cuentaSabida = false;
  const pedirDatos = () => datos || (datos = fetch("/datos/afiliados.json", { credentials: "omit" })
    .then(r => r.ok ? r.json() : null).catch(() => null));

  function medir(evento) {
    if (evento) document.dispatchEvent(new CustomEvent("mapafiscal:medir", { detail: { evento } }));
  }
  // «visto» una vez por oferta y página, cuando el bloque entra en pantalla
  const vistos = new Set();
  let io = null;
  function observarVisto(el) {
    const marcar = () => el.querySelectorAll("[data-afiliado]").forEach(a => {
      const k = a.dataset.afiliado + "/" + a.dataset.afiliadoZona;
      if (vistos.has(k)) return;
      vistos.add(k);
      medir(eventoVisto(a.dataset.afiliado, a.dataset.afiliadoZona));
    });
    if (!("IntersectionObserver" in window)) { marcar(); return; }
    io = io || new IntersectionObserver(es => es.forEach(e => {
      if (!e.isIntersecting) return;
      io.unobserve(e.target);
      e.target.__marcar && e.target.__marcar();
    }), { threshold: 0.5 });
    el.__marcar = marcar;
    io.unobserve(el); io.observe(el);
  }
  document.addEventListener("click", e => {
    const a = e.target.closest && e.target.closest("a[data-afiliado]");
    if (a) medir(eventoClic(a.dataset.afiliado, a.dataset.afiliadoZona));
  });

  function pintar(el, ofertas, zona) {
    const html = conPlan ? "" : bloqueHtml(ofertas, zona, datos && datos.nota_bloque);
    if (!html) { el.hidden = true; el.innerHTML = ""; return; }
    if (el.__html !== html) { el.innerHTML = html; el.__html = html; }
    el.hidden = false;
    observarVisto(el);
  }

  // ---- calculadora (index.html): bajo el desglose, con el perfil del último cálculo
  const huecoCalc = document.getElementById("afiliados-calc");
  if (huecoCalc) {
    let espera = null;
    const repintar = () => {
      clearTimeout(espera);
      espera = setTimeout(() => {
        const app = window.MapafiscalApp;
        if (!cuentaSabida || !app || typeof app.perfilAfiliados !== "function") return;
        pedirDatos().then(d => {
          if (!d) return;
          const perfil = perfilDeCalculo(app.perfilAfiliados(), window.irpfsim, d);
          pintar(huecoCalc, perfil ? elegir(d, "calculadora", perfil) : [], "calculadora");
        });
      }, 600);
    };
    const alConocerCuenta = c => {
      if (!c || !c.cargada) return;
      cuentaSabida = true; conPlan = !!c.conPlan;
      if (conPlan) { huecoCalc.hidden = true; huecoCalc.innerHTML = ""; huecoCalc.__html = ""; return; }
      repintar();
    };
    document.addEventListener("mapafiscal:resultado", repintar);
    document.addEventListener("mapafiscal:cuenta", e => alConocerCuenta(e.detail));
    alConocerCuenta(window.MAPAFISCAL_CUENTA);
  }

  // ---- páginas fijas (tools/seo_comun.mjs): <aside data-afiliados="zona" data-regimen="…">
  const huecos = Array.from(document.querySelectorAll("[data-afiliados]"));
  if (huecos.length) planEstatico().then(tiene => {
    conPlan = tiene;
    if (conPlan) return;
    pedirDatos().then(d => {
      if (!d) return;
      huecos.forEach(el => {
        const zona = el.dataset.afiliados;
        const perfil = el.dataset.regimen && REGIMENES.includes(el.dataset.regimen) ? { regimen: el.dataset.regimen, mes: mesActual() } : { mes: mesActual() };
        pintar(el, elegir(d, zona, perfil), zona);
      });
    });
  });

  // Sin app.js: la pista que guarda anuncios.js y, con sesión de Supabase en este navegador,
  // el plan de la tabla perfiles (RLS: cada usuario solo ve su fila). Igual que cuentaEstatica()
  // de anuncios.js. Si algo falla, manda la pista.
  function planEstatico() {
    let pista = false, ref = "", tok = null;
    try { pista = !!localStorage.getItem(PISTA_PLAN); } catch (e) { /* sin almacenamiento */ }
    try { ref = new URL(cfg.supabaseUrl).hostname.split(".")[0]; } catch (e) { return Promise.resolve(pista); }
    try { tok = JSON.parse(localStorage.getItem("sb-" + ref + "-auth-token") || "null"); } catch (e) { tok = null; }
    if (!tok || !tok.access_token || !tok.user || !tok.user.id || !window.fetch) return Promise.resolve(pista);
    const url = cfg.supabaseUrl.replace(/\/$/, "") + "/rest/v1/perfiles?select=plan&id=eq." + encodeURIComponent(tok.user.id);
    return fetch(url, { headers: { apikey: cfg.supabaseKey, Authorization: "Bearer " + tok.access_token } })
      .then(r => r.ok ? r.json() : Promise.reject(r.status))
      .then(f => { const plan = f && f[0] && f[0].plan; return !!plan && plan !== "gratis"; })
      .catch(() => pista);
  }
})();
