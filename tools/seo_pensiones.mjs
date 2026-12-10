// =============================================================================
// Páginas de pensión neta (docs/13_especificacion_pensiones_netas.md, primera fase):
//
//   /pensiones-netas/                         hub con la calculadora, importes y territorios
//   /pensiones-netas/{importe}-euros/         una pensión de {importe} € por paga, 19 territorios
//   /pensiones-netas/{importe}-euros/{terr}/  la misma pensión en un territorio
//   /pensiones-netas/tabla/                   tabla grande de importes (14 pagas)
//   /pensiones-netas/exentas/                 pensiones exentas (art. 7.f LIRPF)
//
// Las cifras salen del motor JS (irpfsim.pensionNeta, con paridad al céntimo con
// pension_neta() de R/15_sueldo_neto.R en tools/validar_js.R) y de los parámetros exportados
// (bloque `pensiones` de params/<año>/estatal.yaml): aquí no se escribe ninguna cifra a mano.
// La retención de la paga y el MEI de pensionistas están `pendiente`: no se calculan y la
// página lo dice. TODAS las páginas van con noindex, follow y fuera del sitemap (orden del
// dueño para páginas nuevas, docs/12): tools/generar_paginas_seo.mjs las escribe sin
// añadirlas a `urls`.
// =============================================================================
import { readFileSync, readdirSync } from "node:fs";
import { createRequire } from "node:module";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";
import { conEn } from "./seo_deduccion_ficha.mjs";
import { tituloQueQuepa, SLUG, ORDEN_TERRITORIOS, NOMBRE_CORTO, esc, euros, pctMedio, layout, jsonLdMigas, jsonLdFaq, bloqueFaq, migasHtml, noindex, LIRPF_BOE, SITIO } from "./seo_comun.mjs";

const require = createRequire(import.meta.url);
const WEB = join(dirname(fileURLToPath(import.meta.url)), "..", "web");
const motor = require(join(WEB, "js", "irpfsim.js"));
export const HUB_PENSIONES = "/pensiones-netas/";
// Importes con página propia (bruto por paga, 14 pagas) y los de la tabla grande.
export const IMPORTES_PENSION = Array.from({ length: 25 }, (_, i) => 600 + 100 * i);   // 600 … 3.000
const IMPORTES_TABLA = Array.from({ length: 59 }, (_, i) => 600 + 50 * i);              // 600 … 3.500
// Escenario estándar de las tablas (docs/13 § 9): 65 años, sin pareja ni hijos, un pagador.
const EDAD = 65, EDAD_75 = 75;
const GRANDES = ["ES-AN", "ES-CT", "ES-MD", "ES-VC", "ES-GA"];
const RIRPF_BOE = "https://www.boe.es/buscar/act.php?id=BOE-A-2007-6820";
const css = ["/css/guias.css", "/css/pensiones.css"], scripts = ["/js/pension-neta.js"];

function paramsRecientes() {
  const f = readdirSync(join(WEB, "datos")).filter(n => /^params(_\d{4})?\.json$/.test(n))
    .map(n => JSON.parse(readFileSync(join(WEB, "datos", n), "utf8"))).sort((a, b) => b.ejercicio - a.ejercicio);
  return f[0];
}
const rutaImporte = i => `${HUB_PENSIONES}${i}-euros/`;
const rutaTerr = (i, t) => `${rutaImporte(i)}${SLUG[t]}/`;
const terrs = P => ORDEN_TERRITORIOS.filter(t => P.territorios[t]);
const calc = (P, t, bruto, edad = EDAD, pagas = 14) => motor.pensionNeta({ bruto, territorio: t, edad, pagas }, P);
// «−0 €» nunca: si el IRPF redondeado es 0 se escribe «0 €»
const eurosIrpf = n => (n < -0.5 ? "−" : "") + euros(Math.abs(n));

// Pie metodológico con la norma de cada bloque y los `pendiente` declarados (docs/13 § 9.7).
function pieMetodo(P) {
  const pe = P.estatal.pensiones;
  return `<div class="tarjeta metodo-pension"><h2 class="rotulo">Cómo lo calculamos</h2>
    <ul class="lista-req">
      <li>La pensión pública (jubilación, viudedad, incapacidad no exenta…) es rendimiento del trabajo: ${esc(pe.norma)}. El pensionista no cotiza a la Seguridad Social, así que tributa el bruto entero.</li>
      <li>IRPF «en la Renta»: liquidación completa del motor de Mapafiscal (escala estatal y autonómica o foral, mínimo personal según la edad, gastos y reducción por rendimientos del trabajo, deducciones generales), sin pareja, hijos ni otras rentas, y con un solo pagador.</li>
      <li>Retención en la paga: no la calculamos. El procedimiento de retención (${esc(pe.retencion.norma)}) aún no está en el motor, así que no damos la cifra que te descuentan cada mes. La retención es un anticipo del mismo impuesto: lo que no te retengan lo pagas (o te devuelven) en la declaración.</li>
      <li>Mecanismo de equidad intergeneracional (MEI) a cargo del pensionista: no se descuenta en este cálculo.</li>
    </ul>
    <p class="cita">Normas: <a href="${LIRPF_BOE}">Ley 35/2006 del IRPF</a> · <a href="${RIRPF_BOE}">Reglamento del IRPF</a> · <a href="/validacion/">Cómo comprobamos los cálculos</a> · <a href="/metodologia/">Metodología</a>.</p></div>`;
}

// Calculadora (web/js/pension-neta.js): pre-rellenada con el importe y el territorio de la página.
function bloqueCalculadora(P, { importe = 1500, territorio = "ES-MD", titulo = "Calcula tu pensión neta" } = {}) {
  const opciones = terrs(P).map(t => `<option value="${t}" data-slug="${SLUG[t]}"${t === territorio ? " selected" : ""}>${esc(NOMBRE_CORTO[t])}</option>`).join("");
  return `<section class="calc-rapido calc-pension" id="calculadora-pension" aria-labelledby="pn-titulo" data-calculadora-pension data-ejercicio="${P.ejercicio}" data-importes="${IMPORTES_PENSION.join(",")}">
    <h2 class="rotulo" id="pn-titulo">${esc(titulo)}</h2>
    <form class="pn-form" autocomplete="off" novalidate aria-label="Calculadora de pensión neta">
      <div class="campo pn-bruto"><label for="pn-bruto">Pensión bruta por paga</label><div class="con-sufijo"><input type="text" id="pn-bruto" inputmode="decimal" value="${esc(importe)}"><span>€</span></div></div>
      <fieldset class="cr-pagas pn-pagas"><legend>Pagas al año</legend><label><input type="radio" name="pn-pagas" value="12"> 12</label><label><input type="radio" name="pn-pagas" value="14" checked> 14</label></fieldset>
      <div class="campo pn-terr"><label for="pn-territorio">Dónde vives</label><select id="pn-territorio">${opciones}</select></div>
      <div class="campo pn-edad"><label for="pn-edad">Edad a 31 de diciembre</label><select id="pn-edad"><option value="60">Menos de 65 años</option><option value="65" selected>De 65 a 74 años</option><option value="75">75 años o más</option></select></div>
      <label class="pn-exenta"><input type="checkbox" id="pn-exenta"> Incapacidad permanente absoluta o gran invalidez (exenta)</label>
    </form>
    <div class="cr-res" id="pn-res" aria-live="polite"><noscript><p class="cr-aviso">La calculadora necesita JavaScript; las tablas de esta página ya tienen las cifras.</p></noscript><p class="cr-espera">Escribe tu pensión bruta: el neto y el IRPF del año salen al momento.</p></div>
    <p class="ayuda cr-supuesto">IRPF «en la Renta» del ejercicio ${esc(P.ejercicio)} para una persona sin pareja ni hijos, sin otras rentas y con un solo pagador. No es la retención de la paga (no la calculamos). El cálculo se hace en tu navegador.</p>
  </section>`;
}

function filaTerr(P, t, bruto, i, enlace) {
  const s = calc(P, t, bruto * 14);
  const nombre = esc(P.territorios[t].nombre);
  return `<tr><td>${enlace ? `<a href="${rutaTerr(i, t)}">${nombre}</a>` : nombre}</td><td class="num">${esc(euros(s.netoPaga))}</td><td class="num">${esc(euros(s.neto))}</td><td class="num">${esc(eurosIrpf(s.irpf))}</td><td class="num">${esc(pctMedio(s.irpf / s.bruto))}</td></tr>`;
}
const cabTerr = `<thead><tr><th>Territorio</th><th class="num">Neto por paga (14)</th><th class="num">Neto al año</th><th class="num">IRPF del año</th><th class="num">Tipo medio</th></tr></thead>`;

function preguntas(P, { importe, terr } = {}) {
  const pe = P.estatal.pensiones;
  const en = terr ? ` ${conEn(P.territorios[terr].nombre)}` : "";
  const qs = [
    ["¿La pensión de jubilación paga IRPF?", `Sí. Las pensiones de la Seguridad Social y de Clases Pasivas son rendimientos del trabajo (art. 17.2.a) de la Ley del IRPF) y tributan con la escala general, como un sueldo, pero sin cotizaciones que restar.`],
    ["¿Qué pensiones están exentas de IRPF?", `Las prestaciones de la Seguridad Social por incapacidad permanente absoluta o gran invalidez (art. 7.f) de la Ley del IRPF), con el límite de la prestación máxima que reconozca la Seguridad Social. La jubilación y la viudedad no están exentas.`],
    ["¿Cambia el IRPF con 12 o con 14 pagas?", `No: el impuesto se calcula sobre lo que cobras en el año. Con 14 pagas cada paga es más pequeña, pero el bruto anual, el IRPF y el neto anual son los mismos.`],
    ["¿Por qué no aparece la retención de mi paga?", `Porque el procedimiento de retención del Reglamento del IRPF todavía no está en nuestro motor. Mostramos el IRPF del año «en la Renta», que es lo que de verdad pagas: la retención es un anticipo y la diferencia se regulariza en la declaración.`]
  ];
  if (importe) {
    const s = calc(P, terr || "ES-MD", importe * 14), s75 = calc(P, terr || "ES-MD", importe * 14, EDAD_75);
    if (terr) qs.unshift([`¿Cuánto IRPF paga una pensión de ${euros(importe)}${en}?`, `Con ${euros(importe)} brutos en 14 pagas (${euros(importe * 14)} al año), a los ${EDAD} años y sin otras rentas, el IRPF del año${en} es de ${eurosIrpf(s.irpf)}: te quedan ${euros(s.neto)} netos, ${euros(s.netoPaga)} por paga. A partir de los ${EDAD_75} años, con el mínimo personal incrementado, ${eurosIrpf(s75.irpf)}.`]);
  }
  return qs;
}

function paginaTerritorio(P, i, t, generado) {
  const nombre = P.territorios[t].nombre, ruta = rutaTerr(i, t), anual = i * 14;
  const s = calc(P, t, anual), s75 = calc(P, t, anual, EDAD_75), s12 = calc(P, t, anual, EDAD, 12);
  const liq = s.liquidacion;
  const otros = GRANDES.filter(g => g !== t && P.territorios[g]).slice(0, 4);
  const vecinosImp = IMPORTES_PENSION.filter(x => Math.abs(x - i) <= 200 && x !== i);
  const qs = preguntas(P, { importe: i, terr: t });
  const migas = [["Inicio", "/"], ["Pensiones netas", HUB_PENSIONES], [euros(i), rutaImporte(i)], [nombre, null]];
  const main = `
  <h1>Pensión neta de ${esc(euros(i))} ${esc(conEn(nombre))} (14 pagas, ${P.ejercicio})</h1>
  <p class="entradilla entradilla-cifras">Una pensión de <b>${esc(euros(i))}</b> brutos en 14 pagas (${esc(euros(anual))} al año) deja ${esc(conEn(nombre))} <b>${esc(euros(s.netoPaga))} netos por paga</b>: el IRPF del año es de ${esc(eurosIrpf(s.irpf))} (tipo medio del ${esc(pctMedio(s.irpf / anual))}), para una persona de ${EDAD} años sin otras rentas.</p>${s.irpf < 0 ? `
  <p class="ayuda">El IRPF sale negativo porque Navarra tiene una deducción por pensiones de jubilación bajas que <b>se cobra aunque no haya cuota</b> (art. 68.B del Texto Refundido de la Ley Foral del IRPF, en la redacción de la Ley Foral 17/2025): complementa la pensión hasta 15.400 € al año y Hacienda Foral abona la diferencia. Requiere no superar el límite de otras rentas y no declarar Patrimonio.</p>` : ""}
  <div class="prosa">
  <div class="tarjeta tarjeta-tabla">
    <h2 class="rotulo">De bruto a neto</h2>
    <div class="envoltorio"><table class="cobertura"><thead><tr><th>Concepto</th><th class="num">Al año</th><th class="num">Por paga (14)</th></tr></thead><tbody>
      <tr><td>Pensión bruta</td><td class="num">${esc(euros(anual))}</td><td class="num">${esc(euros(i))}</td></tr>
      <tr><td>Cotizaciones del pensionista</td><td class="num">0 €</td><td class="num">0 €</td></tr>
      <tr><td>IRPF del año («en la Renta»)</td><td class="num">${esc(eurosIrpf(s.irpf))}</td><td class="num">${esc(eurosIrpf(s.irpf / 14))}</td></tr>
      <tr><td><b>Pensión neta</b></td><td class="num"><b>${esc(euros(s.neto))}</b></td><td class="num"><b>${esc(euros(s.netoPaga))}</b></td></tr>
    </tbody></table></div>
    <p class="ayuda">Escenario estándar: ${EDAD} años, sin pareja ni hijos, sin otras rentas y un solo pagador. Usa la calculadora para tu caso.</p>
  </div>
  <div class="tarjeta tarjeta-tabla">
    <h2 class="rotulo">Con 12 pagas y a partir de los ${EDAD_75} años</h2>
    <div class="envoltorio"><table class="cobertura"><thead><tr><th>Variante</th><th class="num">Neto por paga</th><th class="num">Neto al año</th><th class="num">IRPF del año</th></tr></thead><tbody>
      <tr><td>Mismo bruto anual en 12 pagas (${esc(euros(anual / 12))} brutos por paga)</td><td class="num">${esc(euros(s12.netoPaga))}</td><td class="num">${esc(euros(s12.neto))}</td><td class="num">${esc(eurosIrpf(s12.irpf))}</td></tr>
      <tr><td>${EDAD_75} años o más (14 pagas)</td><td class="num">${esc(euros(s75.netoPaga))}</td><td class="num">${esc(euros(s75.neto))}</td><td class="num">${esc(eurosIrpf(s75.irpf))}</td></tr>
    </tbody></table></div>
    <p class="ayuda">Pasar de 14 a 12 pagas no cambia el IRPF del año: solo reparte el mismo neto en menos pagas. A partir de los ${EDAD_75} años el mínimo personal sube y el IRPF baja.</p>
  </div>
  <div class="tarjeta tarjeta-tabla">
    <h2 class="rotulo">Desglose del IRPF</h2>
    <div class="envoltorio"><table class="cobertura"><tbody>
      <tr><td>Base liquidable general</td><td class="num">${esc(euros(liq.baseLiquidableGeneral))}</td></tr>
      <tr><td>Mínimo personal y familiar${liq.minimoPersonalFamiliarAutonomico ? " (estatal / autonómico)" : ""}</td><td class="num">${esc(euros(liq.minimoPersonalFamiliar.total))}${liq.minimoPersonalFamiliarAutonomico ? " / " + esc(euros(liq.minimoPersonalFamiliarAutonomico.total)) : ""}</td></tr>
      <tr><td>Cuota íntegra${liq.cuotaIntegraAutonomica != null ? " (estatal + autonómica)" : ""}</td><td class="num">${esc(euros(liq.cuotaIntegraEstatal + (liq.cuotaIntegraAutonomica || 0)))}</td></tr>
      <tr><td>IRPF del año</td><td class="num">${esc(eurosIrpf(s.irpf))}</td></tr>
    </tbody></table></div>
    <p class="ayuda">La base parte del bruto menos los gastos deducibles y la reducción por rendimientos del trabajo que correspondan; el IRPF del año resta además las deducciones que se aplican en la cuota diferencial.</p>
  </div>
  <div class="tarjeta tarjeta-tabla">
    <h2 class="rotulo">La misma pensión en otros territorios</h2>
    <div class="envoltorio"><table class="cobertura">${cabTerr}<tbody>${otros.map(g => filaTerr(P, g, i, i, true)).join("")}</tbody></table></div>
    <p class="ayuda"><a href="${rutaImporte(i)}">Los ${terrs(P).length} territorios con ${esc(euros(i))}</a>${vecinosImp.length ? " · Otros importes en " + esc(nombre) + ": " + vecinosImp.map(x => `<a href="${rutaTerr(x, t)}">${esc(euros(x))}</a>`).join(" · ") : ""}.</p>
  </div>
  ${bloqueCalculadora(P, { importe: i, territorio: t })}
  ${pieMetodo(P)}
  ${bloqueFaq(qs)}
  </div>`;
  const title = tituloQueQuepa(`Pensión neta de ${euros(i)} en ${NOMBRE_CORTO[t]} (${P.ejercicio})`, `Pensión ${euros(i)} ${NOMBRE_CORTO[t]}: neto ${P.ejercicio}`);
  const description = `Pensión de ${euros(i)} brutos en 14 pagas en ${NOMBRE_CORTO[t]}: ${euros(s.netoPaga)} netos por paga y ${eurosIrpf(s.irpf)} de IRPF al año (${P.ejercicio}). Con 12 pagas y a los 75 años.`;
  return { ruta, html: noindex(layout({ title, description, canonical: ruta, breadcrumb: migasHtml(migas), main, generado, ejercicio: P.ejercicio, css, scripts,
    jsonld: [jsonLdMigas(migas), jsonLdFaq(qs)] })) };
}

function paginaImporte(P, i, generado) {
  const ruta = rutaImporte(i), anual = i * 14;
  const lista = terrs(P).map(t => ({ t, s: calc(P, t, anual) })).sort((a, b) => a.s.irpf - b.s.irpf);
  const mejor = lista[0], peor = lista[lista.length - 1];
  const qs = preguntas(P, { importe: i });
  const migas = [["Inicio", "/"], ["Pensiones netas", HUB_PENSIONES], [euros(i), null]];
  const k = IMPORTES_PENSION.indexOf(i);
  const vecinos = [IMPORTES_PENSION[k - 1], IMPORTES_PENSION[k + 1]].filter(Boolean);
  const main = `
  <h1>Pensión de ${esc(euros(i))}: cuánto queda neto en cada comunidad (${P.ejercicio})</h1>
  <p class="entradilla entradilla-cifras">Una pensión de <b>${esc(euros(i))}</b> brutos en 14 pagas son ${esc(euros(anual))} al año. Neta, va de <b>${esc(euros(peor.s.netoPaga))}</b> por paga ${esc(conEn(P.territorios[peor.t].nombre))} a <b>${esc(euros(mejor.s.netoPaga))}</b> ${esc(conEn(P.territorios[mejor.t].nombre))}, para una persona de ${EDAD} años sin otras rentas.</p>
  <div class="prosa">
  <div class="tarjeta tarjeta-tabla">
    <h2 class="rotulo">Pensión neta de ${esc(euros(i))} por territorio</h2>
    <div class="envoltorio"><table class="cobertura">${cabTerr}<tbody>${lista.map(x => filaTerr(P, x.t, i, i, true)).join("")}</tbody></table></div>
    <p class="ayuda">Ordenado de menos a más IRPF. Escenario estándar: ${EDAD} años, sin pareja ni hijos, sin otras rentas y un solo pagador. En 12 pagas con el mismo bruto anual, el neto anual es el mismo y cada paga es de ${esc(euros(anual / 12))} brutos.</p>
    <p class="ayuda">${vecinos.map(x => `<a href="${rutaImporte(x)}">Pensión de ${esc(euros(x))}</a>`).join(" · ")} · <a href="${HUB_PENSIONES}tabla/">Tabla de todos los importes</a></p>
  </div>
  ${bloqueCalculadora(P, { importe: i })}
  ${pieMetodo(P)}
  ${bloqueFaq(qs)}
  </div>`;
  const title = tituloQueQuepa(`Pensión neta de ${euros(i)} por comunidad (${P.ejercicio})`, `Pensión de ${euros(i)}: neto por comunidad`);
  const description = `Pensión de ${euros(i)} brutos en 14 pagas: de ${euros(peor.s.netoPaga)} a ${euros(mejor.s.netoPaga)} netos por paga según la comunidad (${P.ejercicio}). IRPF del año en los ${terrs(P).length} territorios.`;
  return { ruta, html: noindex(layout({ title, description, canonical: ruta, breadcrumb: migasHtml(migas), main, generado, ejercicio: P.ejercicio, css, scripts,
    jsonld: [jsonLdMigas(migas), jsonLdFaq(qs)] })) };
}

function paginaTabla(P, generado) {
  const ruta = `${HUB_PENSIONES}tabla/`;
  const cols = GRANDES.filter(t => P.territorios[t]);
  const filas = IMPORTES_TABLA.map(i => {
    const enlace = IMPORTES_PENSION.includes(i);
    return `<tr><td>${enlace ? `<a href="${rutaImporte(i)}">${esc(euros(i))}</a>` : esc(euros(i))}</td><td class="num">${esc(euros(i * 14))}</td>${cols.map(t => {
      const s = calc(P, t, i * 14);
      return `<td class="num">${enlace ? `<a href="${rutaTerr(i, t)}">${esc(euros(s.netoPaga))}</a>` : esc(euros(s.netoPaga))}</td>`;
    }).join("")}</tr>`;
  }).join("");
  const migas = [["Inicio", "/"], ["Pensiones netas", HUB_PENSIONES], ["Tabla", null]];
  const dataset = { "@context": "https://schema.org", "@type": "Dataset", name: `Pensión neta por importe y territorio (${P.ejercicio})`,
    description: `Pensión neta por paga (14 pagas) de pensiones brutas de ${euros(IMPORTES_TABLA[0])} a ${euros(IMPORTES_TABLA.at(-1))}, calculada con el motor del IRPF de Mapafiscal para una persona de ${EDAD} años sin otras rentas.`,
    url: SITIO + ruta, license: "https://creativecommons.org/publicdomain/zero/1.0/", temporalCoverage: String(P.ejercicio), creator: { "@type": "Organization", name: "Mapafiscal" } };
  const main = `
  <h1>Tabla de pensiones netas ${P.ejercicio}: de ${esc(euros(IMPORTES_TABLA[0]))} a ${esc(euros(IMPORTES_TABLA.at(-1)))}</h1>
  <p class="entradilla">Pensión neta por paga (14 pagas) en cinco comunidades, para pensiones brutas de ${esc(euros(IMPORTES_TABLA[0]))} a ${esc(euros(IMPORTES_TABLA.at(-1)))} en pasos de 50 €. Los importes enlazados tienen página propia con todos los territorios.</p>
  <div class="prosa">
  <div class="tarjeta tarjeta-tabla">
    <h2 class="rotulo">Neto por paga según la pensión bruta</h2>
    <div class="envoltorio"><table class="cobertura"><thead><tr><th>Bruto por paga</th><th class="num">Bruto al año</th>${cols.map(t => `<th class="num">${esc(NOMBRE_CORTO[t])}</th>`).join("")}</tr></thead><tbody>${filas}</tbody></table></div>
    <p class="ayuda">IRPF del año «en la Renta» para una persona de ${EDAD} años, sin pareja ni hijos, sin otras rentas y con un solo pagador. No es la retención de la paga.</p>
  </div>
  ${bloqueCalculadora(P)}
  ${pieMetodo(P)}
  </div>`;
  const title = `Tabla de pensiones netas ${P.ejercicio} por comunidad`;
  const description = `Pensión neta por paga de ${euros(IMPORTES_TABLA[0])} a ${euros(IMPORTES_TABLA.at(-1))} brutos en 14 pagas, en Andalucía, Cataluña, Madrid, la Comunitat Valenciana y Galicia (${P.ejercicio}).`;
  return { ruta, html: noindex(layout({ title, description, canonical: ruta, breadcrumb: migasHtml(migas), main, generado, ejercicio: P.ejercicio, css, scripts,
    jsonld: [jsonLdMigas(migas), dataset] })) };
}

function paginaExentas(P, generado) {
  const ruta = `${HUB_PENSIONES}exentas/`, pe = P.estatal.pensiones;
  const migas = [["Inicio", "/"], ["Pensiones netas", HUB_PENSIONES], ["Pensiones exentas", null]];
  const qs = preguntas(P).slice(0, 2);
  const main = `
  <h1>¿Qué pensiones no pagan IRPF? Incapacidad permanente absoluta y gran invalidez</h1>
  <p class="entradilla">La mayoría de las pensiones tributan en el IRPF como rendimiento del trabajo. Están exentas las prestaciones de la Seguridad Social por <b>incapacidad permanente absoluta</b> o <b>gran invalidez</b>.</p>
  <div class="prosa">
  <div class="tarjeta"><h2 class="rotulo">Qué dice la ley</h2>
    <ul class="lista-req">
      <li>Están exentas «las prestaciones reconocidas al contribuyente por la Seguridad Social o por las entidades que la sustituyan como consecuencia de incapacidad permanente absoluta o gran invalidez» (art. 7.f) de la Ley del IRPF).</li>
      <li>También las de las mutualidades alternativas al régimen de autónomos en situaciones idénticas, con el límite de la prestación máxima que reconozca la Seguridad Social por ese concepto; el exceso tributa como rendimiento del trabajo.</li>
      <li>Las pensiones de jubilación, viudedad, orfandad o incapacidad permanente total no están en esa lista: tributan como rendimiento del trabajo (art. 17.2.a) de la Ley del IRPF).</li>
    </ul>
    <p class="cita">Norma: ${esc(pe.norma)} · <a href="${LIRPF_BOE}">texto consolidado en el BOE</a>.</p></div>
  <p>En la <a href="${HUB_PENSIONES}#calculadora-pension">calculadora de pensión neta</a> marca «Incapacidad permanente absoluta o gran invalidez»: el neto es igual al bruto. Si además tienes otra pensión o un sueldo, solo tributa lo no exento.</p>
  ${bloqueCalculadora(P, { titulo: "Calcula tu pensión neta" })}
  ${bloqueFaq(qs)}
  </div>`;
  const title = "¿Qué pensiones no pagan IRPF? Pensiones exentas";
  const description = "Las pensiones por incapacidad permanente absoluta y gran invalidez están exentas de IRPF (art. 7.f de la Ley del IRPF). Jubilación y viudedad tributan.";
  return { ruta, html: noindex(layout({ title, description, canonical: ruta, breadcrumb: migasHtml(migas), main, generado, ejercicio: P.ejercicio, css, scripts,
    jsonld: [jsonLdMigas(migas), jsonLdFaq(qs)] })) };
}

function paginaHub(P, generado) {
  const qs = preguntas(P);
  const migas = [["Inicio", "/"], ["Pensiones netas", null]];
  const ejemplo = 1500, lista = terrs(P).map(t => ({ t, s: calc(P, t, ejemplo * 14) })).sort((a, b) => a.s.irpf - b.s.irpf);
  const main = `
  <h1>Calculadora de pensión neta ${P.ejercicio}: de bruta a neta por comunidad</h1>
  <p class="entradilla">Cuánto te queda de tu pensión de jubilación o viudedad después del IRPF, en tu comunidad y en 12 o 14 pagas. Con ${esc(euros(ejemplo))} brutos en 14 pagas, la pensión neta va de <b>${esc(euros(lista.at(-1).s.netoPaga))}</b> a <b>${esc(euros(lista[0].s.netoPaga))}</b> por paga según el territorio.</p>
  <div class="prosa">
  ${bloqueCalculadora(P, { importe: ejemplo })}
  <div class="tarjeta"><h2 class="rotulo">Pensión neta por importe</h2>
    <p class="enlaces-importes">${IMPORTES_PENSION.map(i => `<a href="${rutaImporte(i)}">${esc(euros(i))}</a>`).join(" · ")}</p>
    <p class="ayuda">Bruto por paga en 14 pagas. <a href="${HUB_PENSIONES}tabla/">Tabla completa de ${esc(euros(IMPORTES_TABLA[0]))} a ${esc(euros(IMPORTES_TABLA.at(-1)))}</a> · <a href="${HUB_PENSIONES}exentas/">Pensiones exentas de IRPF</a></p></div>
  <div class="tarjeta"><h2 class="rotulo">Pensión neta por territorio</h2>
    <ul class="lista-terr-pension">${terrs(P).map(t => `<li><b>${esc(P.territorios[t].nombre)}</b>: ${[1000, 1500, 2000, 2500].map(i => `<a href="${rutaTerr(i, t)}">${esc(euros(i))}</a>`).join(" · ")}</li>`).join("")}</ul></div>
  ${pieMetodo(P)}
  ${bloqueFaq(qs)}
  </div>`;
  const title = `Calculadora de pensión neta ${P.ejercicio} por comunidad`;
  const description = `Calcula tu pensión de jubilación neta en ${P.ejercicio}: IRPF del año en tu comunidad, en 12 o 14 pagas y según tu edad. Tablas por importe y territorio.`;
  return { ruta: HUB_PENSIONES, html: noindex(layout({ title, description, canonical: HUB_PENSIONES, breadcrumb: migasHtml(migas), main, generado, ejercicio: P.ejercicio, css, scripts,
    jsonld: [jsonLdMigas(migas), jsonLdFaq(qs)] })) };
}

// [{ ruta, html }]: todas con noindex, follow; tools/generar_paginas_seo.mjs no las pone en el sitemap.
export function paginasPensiones(generado) {
  const P = paramsRecientes();
  const out = [paginaHub(P, generado), paginaTabla(P, generado), paginaExentas(P, generado)];
  for (const i of IMPORTES_PENSION) {
    out.push(paginaImporte(P, i, generado));
    for (const t of terrs(P)) out.push(paginaTerritorio(P, i, t, generado));
  }
  return out;
}
