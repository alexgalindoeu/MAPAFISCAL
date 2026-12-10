// =============================================================================
// Páginas de temporada (diciembre), indexables y en el sitemap por orden del dueño:
//  - /plan-de-pensiones-ahorro-fiscal/: ahorro de IRPF por aportar al plan antes del 31-12.
//  - /paga-extra-diciembre-neta/: lo que queda neto de la paga extra.
// Las cifras salen del motor JS (web/js/temporada.js → herramientas.plan e irpfsim.sueldoNeto,
// con paridad con R) y de web/datos/params*.json: aquí no se escribe ninguna cifra de la norma.
// Cada página lleva su calculadora (web/js/temporada.js), con el estilo del cálculo rápido.
// =============================================================================
import { readFileSync, readdirSync } from "node:fs";
import { createRequire } from "node:module";
import { join } from "node:path";
import { WEB, ORDEN_TERRITORIOS, NOMBRE_CORTO, SITIO, esc, euros, pctMedio, layout, jsonLdMigas, jsonLdFaq, bloqueFaq, migasHtml, respuestaDirecta, LIRPF_BOE, urlBoe } from "./seo_comun.mjs";

const T = createRequire(import.meta.url)("../web/js/temporada.js");
export const RUTA_PLAN_AHORRO = "/plan-de-pensiones-ahorro-fiscal/";
export const RUTA_PAGA_EXTRA = "/paga-extra-diciembre-neta/";
export const BRUTOS_PLAN = [25000, 35000, 50000, 70000];
export const BRUTOS_PAGA = [20000, 30000, 40000, 60000];
const APORTACION = 1500;
const LGSS_BOE = urlBoe("BOE-A-2015-11724"), RIRPF_BOE = urlBoe("BOE-A-2007-6820");
const scripts = ["/js/temporada.js"];

function paramsRecientes() {
  return readdirSync(join(WEB, "datos")).filter(n => /^params(_\d{4})?\.json$/.test(n))
    .map(n => JSON.parse(readFileSync(join(WEB, "datos", n), "utf8"))).sort((a, b) => b.ejercicio - a.ejercicio)[0];
}
const opciones = (lista, sel) => lista.map(t => `<option value="${t}"${t === sel ? " selected" : ""}>${esc(NOMBRE_CORTO[t])}</option>`).join("");
const campo = (id, etq, valor) => `<div class="campo"><label for="${id}">${esc(etq)}</label><div class="con-sufijo"><input type="text" id="${id}" inputmode="decimal" value="${esc(valor)}"><span>€</span></div></div>`;
const app = (nombre, desc, ruta) => ({ "@context": "https://schema.org", "@type": "WebApplication", name: nombre, description: desc, url: SITIO + ruta,
  applicationCategory: "FinanceApplication", operatingSystem: "Cualquiera (navegador)", inLanguage: "es", isAccessibleForFree: true,
  offers: { "@type": "Offer", price: "0", priceCurrency: "EUR" } });

// ---- plan de pensiones ------------------------------------------------------------------
function paginaPlan(P, generado) {
  const EJ = P.ejercicio, rs = P.estatal.reduccion_prevision_social, pv = P.foral_pv.reduccion_prevision_social;
  const terrs = ORDEN_TERRITORIOS.filter(t => T.planAplicable(P, t));
  const r = (bruto, t, aportacion = APORTACION, emp = 0) => T.planPensiones(P, { bruto, territorio: t, aportacion, contribucionEmpresa: emp });
  const md = r(35000, "ES-MD"), md50 = r(50000, "ES-MD");
  const cols = BRUTOS_PLAN.map(b => terrs.map(t => r(b, t).ahorro));
  const filas = terrs.map((t, i) => `<tr><td>${esc(P.territorios[t].nombre)}</td>${BRUTOS_PLAN.map((b, j) => `<td class="num">${esc(euros(cols[j][i]))}</td>`).join("")}</tr>`).join("");
  const rango = j => [Math.min(...cols[j]), Math.max(...cols[j])];
  const [min35, max35] = rango(1);
  const emp = r(35000, "ES-MD", 0, 2000);
  const qs = [
    [`¿Cuánto me ahorro aportando ${euros(APORTACION)} al plan de pensiones?`, `Depende de tu sueldo y de dónde vivas, porque la aportación baja tu base imponible y el ahorro es el IRPF que deja de pagarse. Con ${euros(35000)} brutos, aportar ${euros(APORTACION)} en ${EJ} ahorra ${euros(md.ahorro)} en Madrid; entre territorios, de ${euros(min35)} a ${euros(max35)}.`],
    ["¿Hasta cuándo puedo aportar para desgravar este año?", `Hasta el 31 de diciembre de ${EJ}: la aportación tiene que estar hecha antes de que acabe el año, así que conviene no dejarla para los últimos días.`],
    ["¿Cuándo recupero el dinero del ahorro fiscal?", `En la declaración de la renta de ${EJ}, que se presenta en la primavera de ${EJ + 1}: sale menos a pagar o más a devolver.`],
    ["¿Cuál es el límite de aportación al plan de pensiones?", `En territorio común, ${euros(rs.limite_general_abs)} al año en planes individuales, y hasta ${euros(rs.incremento_contribucion_empresarial)} más por las contribuciones de tu empresa a un plan de empleo; en total, nunca más del ${Math.round(100 * rs.limite_general_pct_rend)} % de tus rendimientos netos del trabajo y de actividades económicas (arts. 51 y 52 de la Ley del IRPF). En el País Vasco, ${euros(pv.limite_individual_no_empleo)} en planes individuales y ${euros(pv.limite_conjunto)} en total.`],
    ["¿Se paga impuesto al rescatar el plan de pensiones?", "Sí. Lo que cobres del plan tributa como rendimiento del trabajo en el año en que lo cobres: el ahorro de ahora es en buena parte un aplazamiento, que sale más a cuenta si al rescatar tienes menos ingresos que hoy."],
    ["¿Y si aporto más del límite?", "Lo que pase del límite absoluto no reduce la base de este año. Si no lo has podido reducir por el límite del 30 % de los rendimientos o porque tu base no daba para más, la ley permite aplicarlo en los cinco ejercicios siguientes (art. 52.2 de la Ley del IRPF)."]
  ];
  const migas = [["Inicio", "/"], ["Plan de pensiones: ahorro fiscal", null]];
  const calc = `<section class="calc-rapido calc-temporada" id="calculadora-plan" aria-labelledby="tp-titulo" data-temporada="plan" data-ejercicio="${EJ}" data-clarity-mask="True">
    <h2 class="rotulo" id="tp-titulo">Calcula tu ahorro antes del 31 de diciembre</h2>
    <form class="tp-form" autocomplete="off" novalidate aria-label="Ahorro fiscal del plan de pensiones">
      ${campo("tp-bruto", "Sueldo bruto anual", 35000)}
      <div class="campo"><label for="tp-territorio">Dónde vives</label><select id="tp-territorio">${opciones(terrs, "ES-MD")}</select></div>
      ${campo("tp-aportacion", "Tu aportación al plan", APORTACION)}
      ${campo("tp-empresa", "Aportación de tu empresa (plan de empleo)", 0)}
    </form>
    <div class="cr-res" aria-live="polite"><noscript><p class="cr-aviso">La calculadora necesita JavaScript; la tabla de esta página ya tiene las cifras.</p></noscript><p class="cr-espera">Escribe tu sueldo y tu aportación: el ahorro sale al momento.</p></div>
    <p class="ayuda cr-supuesto">IRPF del ejercicio ${EJ} con y sin la aportación, liquidado con nuestro motor, para una persona de ${T.EDAD} años, sin hijos, con contrato indefinido y sin otras rentas. Navarra tiene sus propios límites (art. 55 de su texto refundido del IRPF) y no está en la calculadora. El cálculo se hace en tu navegador.</p>
  </section>`;
  const main = `
  <h1>¿Cuánto me ahorro aportando al plan de pensiones antes del 31 de diciembre? (${EJ})</h1>
  <p class="entradilla">Lo que aportes a tu plan de pensiones hasta el 31 de diciembre baja tu base imponible de ${EJ}. ¿Cuánto IRPF te ahorra de verdad con tu sueldo y en tu comunidad, y hasta dónde puedes aportar?</p>
  ${respuestaDirecta(`Con ${esc(euros(35000))} brutos, aportar ${esc(euros(APORTACION))} ahorra ${esc(euros(md.ahorro))} de IRPF en Madrid; con ${esc(euros(50000))}, ${esc(euros(md50.ahorro))}. Lo recuperas en la renta de ${EJ}, que se presenta en ${EJ + 1}.`)}
  ${calc}
  <div class="prosa">
  <div class="tarjeta"><h2 class="rotulo">Los límites de la aportación</h2>
    <ol class="lista-req">
      <li>Planes individuales: hasta <b>${esc(euros(rs.limite_general_abs))}</b> al año reducen la base (art. 52.1 de la Ley del IRPF).</li>
      <li>Planes de empleo: el límite sube hasta <b>${esc(euros(rs.incremento_contribucion_empresarial))}</b> más por las contribuciones de tu empresa. Con ${esc(euros(2000))} de tu empresa y ${esc(euros(35000))} brutos en Madrid, tus aportaciones propias pueden llegar a ${esc(euros(emp.limite))}.</li>
      <li>En total, nunca más del <b>${Math.round(100 * rs.limite_general_pct_rend)} %</b> de tus rendimientos netos del trabajo y de actividades económicas.</li>
      <li>País Vasco: ${esc(euros(pv.limite_individual_no_empleo))} en planes individuales y ${esc(euros(pv.limite_conjunto))} en conjunto (${esc(pv.norma.split(",")[0])}).</li>
    </ol>
    <p>El ahorro no es tu tipo marginal multiplicado a ojo: calculamos el IRPF del año entero con y sin la aportación y restamos. Si la aportación te baja de tramo, cada euro ahorra un poco menos.</p>
    <p class="cita">Norma: <a href="${LIRPF_BOE}">Ley 35/2006 del IRPF</a>, arts. 51 y 52.</p></div>
  <div class="tarjeta tarjeta-tabla">
    <h2 class="rotulo">Ahorro de IRPF por aportar ${esc(euros(APORTACION))}, por territorio</h2>
    <div class="envoltorio"><table class="cobertura"><thead><tr><th>Territorio</th>${BRUTOS_PLAN.map(b => `<th class="num">${esc(euros(b))}</th>`).join("")}</tr></thead><tbody>${filas}</tbody></table></div>
    <p class="ayuda">Sueldo bruto anual en las columnas. IRPF del ejercicio ${EJ} con y sin la aportación, persona de ${T.EDAD} años sin hijos, contrato indefinido, sin otras rentas ni aportaciones de la empresa. Navarra no se incluye.</p>
  </div>
  <p><a class="btn btn-pri" href="/index.html#plan-pensiones">Afinar con tu familia y donativos</a> <a class="btn btn-sec" href="/rescate-plan-pensiones/">Cuánto tributa el rescate</a></p>
  ${bloqueFaq(qs)}
  <p class="ayuda">Más: <a href="/guias/plan-pensiones-desgravar/">guía del plan de pensiones</a> · <a href="/rescate-plan-pensiones/">rescate del plan de pensiones</a> · <a href="${RUTA_PAGA_EXTRA}">paga extra de diciembre neta</a> · <a href="/donar-y-desgravar/">donar y desgravar</a> · <a href="/sueldo-neto/">sueldo neto</a></p>
  </div>`;
  const title = `Plan de pensiones antes del 31 de diciembre: cuánto ahorras`;
  const description = `Aportar ${euros(APORTACION)} al plan de pensiones antes del 31-12 ahorra ${euros(md.ahorro)} de IRPF con ${euros(35000)} brutos en Madrid (${EJ}). Calcula el tuyo en tu comunidad.`;
  return { ruta: RUTA_PLAN_AHORRO, html: layout({ title, description, canonical: RUTA_PLAN_AHORRO, breadcrumb: migasHtml(migas), main, generado, ejercicio: EJ, scripts,
    jsonld: [jsonLdMigas(migas), app("Calculadora del ahorro fiscal del plan de pensiones", description, RUTA_PLAN_AHORRO), jsonLdFaq(qs)] }) };
}

// ---- paga extra ---------------------------------------------------------------------------
function paginaPaga(P, generado) {
  const EJ = P.ejercicio, ct = P.estatal.cotizaciones_trabajador;
  const r = (bruto, t, pagas = 14) => T.pagaExtra(P, { bruto, pagas, territorio: t });
  const md = r(30000, "ES-MD");
  const filas = ORDEN_TERRITORIOS.map(t => `<tr><td>${esc(P.territorios[t].nombre)}</td>${BRUTOS_PAGA.map(b => `<td class="num">${esc(euros(r(b, t).netoExtra))}</td>`).join("")}</tr>`).join("");
  const qs = [
    ["¿La paga extra cotiza a la Seguridad Social?", `No aparte: la base de cotización de cada mes ya incluye la parte proporcional de las pagas extra (el sueldo anual entre 12), así que en el mes de la extra no se descuenta más Seguridad Social. Con ${euros(30000)} brutos, la cotización es de ${euros(md.ssMes)} todos los meses.`],
    ["¿Por qué me retienen IRPF en la paga extra?", "Porque la paga extra es rendimiento del trabajo como el resto del sueldo: la empresa aplica a todas las pagas del año el mismo porcentaje de retención, calculado sobre tu sueldo anual (arts. 80 a 86 del Reglamento del IRPF)."],
    [`¿Cuánto es la paga extra neta con ${euros(30000)} brutos?`, `En 14 pagas, la extra bruta es de ${euros(md.extraBruta)} y quedan unos ${euros(md.netoExtra)} netos en Madrid (${EJ}). En la nómina de diciembre, con la mensualidad, unos ${euros(md.netoDiciembre)}.`],
    ["¿Y si cobro en 12 pagas?", "Entonces las pagas extra van prorrateadas: cada nómina mensual ya lleva su parte y en diciembre se cobra lo mismo que el resto de meses. El neto del año es el mismo que en 14 pagas."],
    ["¿Por qué la nómina de diciembre neta no es el doble?", "Porque en diciembre solo se descuenta una vez la Seguridad Social (la de la mensualidad): la extra no cotiza aparte. Por eso la paga extra neta es algo mayor que una nómina normal neta."]
  ];
  const migas = [["Inicio", "/"], ["Sueldo neto", "/sueldo-neto/"], ["Paga extra de diciembre", null]];
  const calc = `<section class="calc-rapido calc-temporada" id="calculadora-paga" aria-labelledby="tx-titulo" data-temporada="paga" data-ejercicio="${EJ}" data-clarity-mask="True">
    <h2 class="rotulo" id="tx-titulo">Calcula tu paga extra neta</h2>
    <form class="tp-form" autocomplete="off" novalidate aria-label="Paga extra neta">
      ${campo("tx-bruto", "Sueldo bruto anual", 30000)}
      <div class="campo"><label for="tx-territorio">Dónde vives</label><select id="tx-territorio">${opciones(ORDEN_TERRITORIOS, "ES-MD")}</select></div>
      <fieldset class="cr-pagas"><legend>Pagas al año</legend><label><input type="radio" name="tx-pagas" value="12"> 12</label><label><input type="radio" name="tx-pagas" value="14" checked> 14</label></fieldset>
    </form>
    <div class="cr-res" aria-live="polite"><noscript><p class="cr-aviso">La calculadora necesita JavaScript; la tabla de esta página ya tiene las cifras.</p></noscript><p class="cr-espera">Escribe tu sueldo bruto: la paga extra neta sale al momento.</p></div>
    <p class="ayuda cr-supuesto">Persona de ${T.EDAD} años, sin hijos, con contrato indefinido y sin otras rentas, ejercicio ${EJ}. El IRPF de la extra es el del año repartido con su tipo medio; la retención de tu nómina la fija la empresa y la diferencia se ajusta en la declaración de la renta. El cálculo se hace en tu navegador.</p>
  </section>`;
  const main = `
  <h1>Paga extra de diciembre: cuánto queda neto (${EJ})</h1>
  <p class="entradilla">La paga extra de Navidad no cotiza a la Seguridad Social aparte, pero sí lleva IRPF. ¿Cuánto llega a tu cuenta con tu sueldo y en tu comunidad?</p>
  ${respuestaDirecta(`Con ${esc(euros(30000))} brutos en 14 pagas, la extra de diciembre es de ${esc(euros(md.extraBruta))} brutos y unos ${esc(euros(md.netoExtra))} netos en Madrid; la nómina de diciembre entera, unos ${esc(euros(md.netoDiciembre))}.`)}
  ${calc}
  <div class="prosa">
  <div class="tarjeta"><h2 class="rotulo">Por qué la extra no cotiza aparte</h2>
    <p>La Seguridad Social se paga cada mes sobre una base que ya incluye la parte proporcional de las pagas extra: el sueldo anual entre 12 (con el tope de la base máxima). Con ${esc(euros(30000))} brutos, la base mensual es de ${esc(euros(md.baseCotizacionMensual))} y la cuota del trabajador, de ${esc(euros(md.ssMes))} al mes, también en junio y en diciembre. En el mes de la extra no se descuenta nada más.</p>
    <p>El IRPF, en cambio, sí se retiene en la extra: la empresa aplica a todas las pagas el mismo porcentaje, calculado sobre el sueldo del año. Aquí usamos el tipo medio del IRPF de todo el año (${esc(pctMedio(md.tipoMedio))} con ${esc(euros(30000))} en Madrid), que es lo que acabas pagando tras la declaración de la renta.</p>
    <p class="cita">Normas: <a href="${LGSS_BOE}">Ley General de la Seguridad Social</a>, art. 147; ${esc(ct.norma.split(":")[0])}; <a href="${RIRPF_BOE}">Reglamento del IRPF</a>, arts. 80 a 86.</p></div>
  <div class="tarjeta tarjeta-tabla">
    <h2 class="rotulo">Paga extra neta en 14 pagas, por territorio</h2>
    <div class="envoltorio"><table class="cobertura"><thead><tr><th>Territorio</th>${BRUTOS_PAGA.map(b => `<th class="num">${esc(euros(b))}</th>`).join("")}</tr></thead><tbody>${filas}</tbody></table></div>
    <p class="ayuda">Sueldo bruto anual en las columnas; cada extra es una catorceava parte. Paga extra menos su parte del IRPF del año (${EJ}), persona de ${T.EDAD} años sin hijos, contrato indefinido.</p>
  </div>
  <p><a class="btn btn-pri" href="/sueldo-mensual/">Sueldo al mes en 12 o 14 pagas</a> <a class="btn btn-sec" href="/sueldo-neto/">Sueldo neto por importe</a></p>
  ${bloqueFaq(qs)}
  <p class="ayuda">Más: <a href="/sueldo-neto/30000/">30.000 € brutos a netos</a> · <a href="/sueldo-mensual/">sueldo al mes</a> · <a href="${RUTA_PLAN_AHORRO}">ahorro del plan de pensiones antes del 31-12</a> · <a href="/guias/">guías del IRPF</a></p>
  </div>`;
  const title = `Paga extra de diciembre neta ${EJ}: cuánto cobras`;
  const description = `Con ${euros(30000)} brutos en 14 pagas, la extra de diciembre deja unos ${euros(md.netoExtra)} netos en Madrid (${EJ}): no cotiza aparte, pero lleva IRPF. Calcula la tuya.`;
  return { ruta: RUTA_PAGA_EXTRA, html: layout({ title, description, canonical: RUTA_PAGA_EXTRA, breadcrumb: migasHtml(migas), main, generado, ejercicio: EJ, scripts,
    jsonld: [jsonLdMigas(migas), app("Calculadora de la paga extra neta", description, RUTA_PAGA_EXTRA), jsonLdFaq(qs)] }) };
}

export function paginasTemporada(generado) {
  const P = paramsRecientes();
  return [paginaPlan(P, generado), paginaPaga(P, generado)];
}
