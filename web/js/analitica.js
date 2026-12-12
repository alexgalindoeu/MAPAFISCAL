/* =============================================================================
 * Mapafiscal — analítica sin cookies (GoatCounter, https://www.goatcounter.com).
 *
 * Con `analitica: "goatcounter"` en config.js cuenta páginas vistas (las vistas de la web,
 * p. ej. «/#calculadora») y los eventos del embudo de EVENTOS. GoatCounter no guarda nada en
 * el navegador (ni cookies ni localStorage) ni la IP: no hace falta aviso de consentimiento.
 *
 * Reglas:
 * - Nunca datos personales ni importes: solo el nombre de la vista o del evento, de una lista
 *   cerrada. La ruta se construye aquí (nunca location.search ni el hash real, que puede llevar
 *   parámetros de Stripe o del acceso) y del referente solo se manda el dominio.
 * - En la demo o la versión autónoma no se carga nada (empaquetar.mjs quita además el script).
 * - Los demás scripts no dependen de este: avisan con el evento DOM «mapafiscal:medir»
 *   ({ detail: { evento } }) o con un elemento [data-medir="evento"] al pulsarlo.
 *
 * Google Analytics 4 (opcional, `googleAnalytics: "G-…"` en config.js): se carga aparte de
 * GoatCounter, con el Modo de consentimiento de Google en «denegado» por defecto (sin cookies ni
 * identificadores hasta que se acepte en el aviso de Google). Recibe las mismas páginas vistas y
 * eventos de la lista cerrada; la URL que se le manda es la misma ruta limpia (sin parámetros).
 *
 * En Node (test/analitica.test.mjs) exporta la lógica pura.
 * ========================================================================== */
(function () {
  "use strict";

  const EVENTOS = ["calculo_iniciado", "calculo_completado", "resultado_compartido", "pdf_descargado", "registro", "suscripcion_iniciada", "carriles_uno", "carriles_dos", "aviso_donativos_clic", "aviso_donativos_guia", "aviso_donativos_cerrado"];
  const VISTA = /^[a-z0-9-]{1,40}$/;
  // Enlaces de afiliado (js/afiliados.js): «afiliado_visto/<oferta>/<zona>» y
  // «afiliado_clic/<oferta>/<zona>». Solo el id de la oferta y una zona de la lista (las de
  // afiliados.js), nunca datos del cálculo: el id no puede ser solo una cifra.
  const AFILIADO = /^afiliado_(visto|clic)\/((?![0-9-]+\/)[a-z0-9-]{1,40})\/(calculadora|sueldo-neto|comparar-sueldo|planes-pensiones|rescate|vivienda|autonomos)$/;

  // Enlaces a ONG (/donar-y-desgravar/): «ong_clic/<id>/<donar|socio>». Solo el id de la entidad.
  const ONG = /^ong_clic\/((?![0-9-]+\/)[a-z0-9-]{1,40})\/(donar|socio)$/;

  // Google Analytics: solo con un ID de medición válido y fuera de la demo.
  function gaActiva(cfg) {
    cfg = cfg || {};
    return !cfg.demo && /^G-[A-Z0-9]{4,15}$/.test(cfg.googleAnalytics || "");
  }
  // Microsoft Clarity: solo con un ID de proyecto válido y fuera de la demo.
  function clarityActiva(cfg) {
    cfg = cfg || {};
    return !cfg.demo && /^[a-z0-9]{6,16}$/.test(cfg.clarity || "");
  }
  function activa(cfg) {
    cfg = cfg || {};
    return cfg.analitica === "goatcounter" && !cfg.demo && /^[a-z0-9-]{2,50}$/.test(cfg.goatcounterCodigo || "");
  }
  // Ruta de una vista de la web: «inicio» es la portada; lo que no sea un nombre de vista, también.
  function rutaVista(pathname, vista) {
    const base = /^\/[A-Za-z0-9\/._-]*$/.test(pathname || "") ? pathname.replace(/index\.html$/, "") : "/";
    return vista && vista !== "inicio" && VISTA.test(vista) ? base + "#" + vista : base;
  }
  // Datos para goatcounter.count() de un evento; null si no está en la lista.
  function datosEvento(nombre) {
    if (!EVENTOS.includes(nombre) && !AFILIADO.test(nombre || "") && !ONG.test(nombre || "")) return null;
    return { path: nombre, title: nombre, event: true };
  }
  // Solo el dominio del referente, y nada si es la propia web.
  function referente(ref, origen) {
    try {
      const u = new URL(ref);
      if (!/^https?:$/.test(u.protocol) || u.origin === origen) return "";
      return u.origin;
    } catch (e) { return ""; }
  }

  const API = { EVENTOS, AFILIADO, ONG, activa, gaActiva, clarityActiva, rutaVista, datosEvento, referente };
  if (typeof module !== "undefined" && module.exports) { module.exports = API; return; }

  // ==== navegador ==========================================================================
  const cfg = window.MAPAFISCAL_CONFIG || {};
  // solo en el dominio publicado: las pruebas en localhost o en vistas previas no se miden
  const real = /(^|\.)mapafiscal\.es$/.test(location.hostname);
  const gc = real && activa(cfg), ga = real && gaActiva(cfg), cl = real && clarityActiva(cfg);
  if (!gc && !ga && !cl) return;

  // ---- GoatCounter (sin cookies)
  const cola = [];
  let listo = false;
  function enviarGC(datos) {
    if (!gc) return;
    if (listo && window.goatcounter && typeof window.goatcounter.count === "function") {
      try { window.goatcounter.count(datos); } catch (e) { /* la analítica nunca rompe la web */ }
    } else cola.push(datos);
  }
  if (gc) {
    const s = document.createElement("script");
    s.async = true;
    s.src = "https://gc.zgo.at/count.js";
    s.dataset.goatcounter = "https://" + cfg.goatcounterCodigo + ".goatcounter.com/count";
    s.dataset.goatcounterSettings = JSON.stringify({ no_onload: true });
    s.onload = () => { listo = true; cola.splice(0).forEach(enviarGC); };
    document.head.appendChild(s);
  }

  // ---- Google Analytics 4, con el Modo de consentimiento en «denegado» por defecto
  if (ga) {
    window.dataLayer = window.dataLayer || [];
    window.gtag = window.gtag || function () { window.dataLayer.push(arguments); };
    window.gtag("consent", "default", {
      ad_storage: "denied", ad_user_data: "denied", ad_personalization: "denied",
      analytics_storage: "denied", wait_for_update: 500
    });
    window.gtag("js", new Date());
    // páginas vistas a mano (la web cambia de vista sin recargar) y sin parámetros en la URL
    window.gtag("config", cfg.googleAnalytics, { send_page_view: false });
    const g = document.createElement("script");
    g.async = true;
    g.src = "https://www.googletagmanager.com/gtag/js?id=" + encodeURIComponent(cfg.googleAnalytics);
    document.head.appendChild(g);
  }
  // ---- Microsoft Clarity (mapas de calor y grabaciones), con su consentimiento en «denegado»
  // por defecto: sin cookies; cada página vista cuenta como una sesión suelta. Los importes de
  // la calculadora no se graban (data-clarity-mask en index.html y en el cálculo rápido).
  if (cl) {
    window.clarity = window.clarity || function () { (window.clarity.q = window.clarity.q || []).push(arguments); };
    window.clarity("consentv2", { ad_Storage: "denied", analytics_Storage: "denied" });
    const c = document.createElement("script");
    c.async = true;
    c.src = "https://www.clarity.ms/tag/" + encodeURIComponent(cfg.clarity);
    document.head.appendChild(c);
  }
  // ---- Consentimiento de la medición (GA4 y Clarity) sin la CMP de Google
  // La CMP certificada de Google solo sale con los anuncios encendidos (anuncios.js). Sin ella,
  // nadie podía aceptar la analítica y GA4 solo recibía pings sin cookies, que no muestra en sus
  // informes («Todavía no se han recibido datos»). Con los anuncios apagados, aviso propio:
  // Aceptar/Rechazar con el mismo peso, 24 meses como máximo (AEPD), y se puede cambiar desde la
  // política de cookies (botón [data-cookies-analitica]).
  const CONSENT_AN = "mapafiscal.consentimientoAnalitica", CONSENT_MS = 24 * 30 * 24 * 3600 * 1000;
  const conCmpGoogle = !!cfg.anuncios && (cfg.consentimiento || "google") === "google";
  function leerAn() {
    try { const v = JSON.parse(localStorage.getItem(CONSENT_AN) || "null"); if (v && Date.now() - v.t < CONSENT_MS) return v.si; } catch (e) { /* se vuelve a preguntar */ }
    return null;
  }
  function concederAn() {
    if (ga && typeof window.gtag === "function") window.gtag("consent", "update", { analytics_storage: "granted" });
    if (cl && typeof window.clarity === "function") window.clarity("consentv2", { ad_Storage: "denied", analytics_Storage: "granted" });
  }
  function avisoAn() {
    const a = document.createElement("div");
    a.className = "aviso-cookies";
    a.setAttribute("role", "region");
    a.setAttribute("aria-label", "Cookies de medición");
    a.innerHTML = '<p>¿Nos dejas usar cookies de medición (Google Analytics y Microsoft Clarity) para saber qué partes de Mapafiscal se usan y mejorarlas? Nunca guardan los datos de tus cálculos. La web funciona igual si rechazas. <a href="/legal/cookies.html#analitica-google">Qué medimos y cómo</a></p>' +
      '<div class="aviso-cookies-botones"><button type="button" class="btn btn-sec btn-sm" data-an="no">Rechazar</button>' +
      '<button type="button" class="btn btn-sec btn-sm" data-an="si">Aceptar</button></div>';
    a.addEventListener("click", e => {
      const b = e.target.closest("[data-an]"); if (!b) return;
      const si = b.dataset.an === "si";
      try { localStorage.setItem(CONSENT_AN, JSON.stringify({ si, t: Date.now() })); } catch (x) { /* sin almacenamiento */ }
      a.hidden = true;
      if (si) concederAn();
    });
    document.body.appendChild(a);
  }
  if ((ga || cl) && !conCmpGoogle) {
    const previo = leerAn();
    if (previo === true) concederAn();
    else if (previo === null) {
      if (document.body) avisoAn(); else document.addEventListener("DOMContentLoaded", avisoAn);
    }
    // «Cambiar mi elección» en la política de cookies: borra la elección y vuelve a preguntar.
    document.addEventListener("click", e => {
      if (!e.target.closest || !e.target.closest("[data-cookies-analitica]")) return;
      try { localStorage.removeItem(CONSENT_AN); } catch (x) { /* nada */ }
      location.reload();
    });
  }
  function enviarCL(datos) {
    if (!cl || !datos.event || typeof window.clarity !== "function") return;
    // Clarity no admite «/» con sentido en el nombre: el evento va hasta la primera barra.
    try { window.clarity("event", datos.path.split("/")[0]); } catch (e) { /* nunca rompe la web */ }
  }
  function enviarGA(datos) {
    if (!ga || typeof window.gtag !== "function") return;
    try {
      const af = datos.event && AFILIADO.exec(datos.path);
      // GA4 no admite «/» en el nombre del evento: oferta y zona van como parámetros.
      const ong = datos.event && ONG.exec(datos.path);
      if (ong) window.gtag("event", "ong_clic", { ong: ong[1], tipo: ong[2] });
      else if (af) window.gtag("event", "afiliado_" + af[1], { oferta: af[2], zona: af[3] });
      else if (datos.event) window.gtag("event", datos.path);
      else window.gtag("event", "page_view", { page_location: location.origin + datos.path, page_title: datos.title });
    } catch (e) { /* la analítica nunca rompe la web */ }
  }
  function enviar(datos) { enviarGC(datos); enviarGA(datos); enviarCL(datos); }

  // páginas vistas: la de entrada y cada cambio de vista (app.js puede avisar dos veces seguidas)
  let ultimaRuta = null, primera = true;
  function vista(v) {
    const path = rutaVista(location.pathname, v);
    if (path === ultimaRuta) return;
    ultimaRuta = path;
    enviar({ path, title: v || "inicio", referrer: primera ? referente(document.referrer, location.origin) : "" });
    primera = false;
  }
  vista((location.hash || "#inicio").slice(1).split(/[?&=]/)[0]);
  document.addEventListener("mapafiscal:vista", e => vista(e.detail && e.detail.vista));

  // eventos: cada uno una vez por carga de página, salvo los que pueden repetirse con sentido
  const REPETIBLES = new Set(["pdf_descargado", "resultado_compartido", "suscripcion_iniciada"]);
  const hechos = new Set();
  function evento(nombre) {
    const d = datosEvento(nombre);
    const repetible = REPETIBLES.has(nombre) || /^(afiliado_clic|ong_clic)[/]/.test(nombre);
    if (!d || (!repetible && hechos.has(nombre))) return;
    hechos.add(nombre);
    enviar(d);
  }
  document.addEventListener("mapafiscal:medir", e => evento(e.detail && e.detail.evento));
  document.addEventListener("click", e => {
    const el = e.target.closest && e.target.closest("[data-medir]");
    if (el) evento(el.dataset.medir);
  });

  // embudo del cálculo: «iniciado» al tocar el formulario (o la mini-calculadora de la portada);
  // «completado» cuando, ya iniciado, hay un resultado y el usuario deja de teclear 3 s.
  let iniciado = false, pausa = null;
  const enCalculo = t => t && t.closest && t.closest("#form, #minicalc");
  ["input", "change"].forEach(tipo => document.addEventListener(tipo, e => {
    if (!enCalculo(e.target) || iniciado) return;
    iniciado = true;
    evento("calculo_iniciado");
  }, true));
  document.addEventListener("mapafiscal:resultado", () => {
    if (!iniciado) return;
    clearTimeout(pausa);
    pausa = setTimeout(() => evento("calculo_completado"), 3000);
  });

  window.MapafiscalAnalitica = { evento };
})();
