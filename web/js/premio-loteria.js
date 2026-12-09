/*
 * Mapafiscal — «¿Cuánto me queda del premio?» (gravamen especial de loterías, DA 33.ª LIRPF).
 * Se monta en cualquier <div data-premio-loteria>. Las cifras (exento, tipo, importe mínimo
 * del décimo) salen de datos/params.json → estatal.gravamen_especial_loterias: nada a mano.
 */
(function () {
  "use strict";

  // Cálculo puro. premio: lo que paga el décimo (íntegro); cuota: parte que te corresponde
  // (0–1); precio: lo que costó el décimo o la fracción. g: params.estatal.gravamen_especial_loterias.
  function calcular(premio, cuota, precio, g) {
    premio = Math.max(0, +premio || 0);
    cuota = Math.min(1, Math.max(0, cuota == null ? 1 : +cuota));
    let exento = g.exento_por_decimo;
    if (precio != null && +precio > 0 && +precio < g.importe_minimo_decimo) exento = exento * (+precio) / g.importe_minimo_decimo;
    const base = Math.max(0, premio - exento) * cuota;   // la base y lo exento se prorratean por la cuota
    const impuesto = Math.round(base * g.tipo * 100) / 100;
    const tuyo = Math.round(premio * cuota * 100) / 100;
    return { tuyo, exento: Math.round(Math.min(premio, exento) * cuota * 100) / 100, base, impuesto, neto: Math.round((tuyo - impuesto) * 100) / 100 };
  }

  const API = { calcular };
  if (typeof module !== "undefined" && module.exports) { module.exports = API; return; }

  const eur = x => x.toLocaleString("es-ES", { minimumFractionDigits: x % 1 ? 2 : 0, maximumFractionDigits: 2 }) + " €";

  function montar(el, g) {
    el.innerHTML = `
      <form class="premio-calc" onsubmit="return false">
        <p><label>Premio del décimo <input type="number" inputmode="decimal" min="0" step="0.01" value="400000" data-p="premio"> €</label></p>
        <p><label>Parte que te toca <input type="number" inputmode="decimal" min="1" max="100" step="1" value="100" data-p="cuota"> %</label></p>
        <p><label>Precio del décimo o fracción <input type="number" inputmode="decimal" min="0" step="0.01" value="20" data-p="precio"> €</label></p>
      </form>
      <p class="premio-resultado" aria-live="polite"></p>`;
    const v = k => el.querySelector(`[data-p="${k}"]`).value;
    const pintar = () => {
      const r = calcular(v("premio"), (+v("cuota") || 0) / 100, v("precio"), g);
      el.querySelector(".premio-resultado").innerHTML = r.impuesto > 0
        ? `Te quedas <b>${eur(r.neto)}</b>: de tus ${eur(r.tuyo)}, ${eur(r.exento)} están exentos y el banco retiene ${eur(r.impuesto)} (el ${Math.round(g.tipo * 100)} % del resto). No se declara en la renta.`
        : `Te quedas <b>${eur(r.neto)}</b>: el premio está exento (hasta ${eur(g.exento_por_decimo)} por décimo). No se declara en la renta.`;
    };
    el.addEventListener("input", pintar);
    pintar();
  }

  async function iniciar() {
    const els = document.querySelectorAll("[data-premio-loteria]");
    if (!els.length) return;
    try {
      const r = await fetch("/datos/params.json", { cache: "no-cache" });
      const g = (await r.json()).estatal.gravamen_especial_loterias;
      els.forEach(el => montar(el, g));
    } catch (e) { /* sin datos no se pinta: el texto de la noticia ya da las cifras */ }
  }
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", iniciar); else iniciar();
})();
