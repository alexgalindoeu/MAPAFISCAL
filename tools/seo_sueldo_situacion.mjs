// =============================================================================
// Páginas de sueldo neto por situación familiar y territorio, a partir de
// web/datos/seo_sueldo_situacion.json (liquidar() del motor R; ver «5 bis» de
// tools/generar_datos_seo.R y docs/situaciones_familiares.md):
//
//   /sueldo-neto/{importe}/{territorio}/{situacion}/
//
// TODAS llevan noindex, follow y NO van al sitemap (ni a llms.txt): quien las llama
// (tools/generar_paginas_seo.mjs) las escribe sin añadirlas a `urls`.
// Aquí no se calcula ningún impuesto ni se escribe ninguna cifra normativa: las cifras
// salen del motor y las normas (artículos, estado) de params/ a través del JSON.
// =============================================================================
import { conArticulo, conDe } from "./seo_deduccion_ficha.mjs";
import { noindex, tituloQueQuepa, NOMBRE_CORTO, SLUG, ORDEN_TERRITORIOS, HERRAMIENTA, esc, euros, pctMedio, layout, jsonLdMigas, jsonLdFaq, bloqueFaq, migasHtml, bloqueCalculoRapido } from "./seo_comun.mjs";

// Cómo se llama cada situación: título para el h1, nombre corto para los enlaces y la frase
// de los supuestos. Los hechos (edades, hijos, cónyuge) vienen del JSON.
const ROTULOS = {
  "pareja-un-sueldo": { titulo: "pareja con un solo sueldo", etiqueta: "pareja, 1 sueldo", corto: "Pareja con un solo sueldo" },
  "pareja-con-1-hijo": { titulo: "pareja con un hijo y un solo sueldo", etiqueta: "pareja, 1 hijo", corto: "Pareja con un hijo" },
  "pareja-con-2-hijos": { titulo: "pareja con dos hijos y un solo sueldo", etiqueta: "pareja, 2 hijos", corto: "Pareja con dos hijos" },
  "pareja-con-3-hijos": { titulo: "pareja con tres hijos y un solo sueldo", etiqueta: "pareja, 3 hijos", corto: "Pareja con tres hijos" },
  "monoparental": { titulo: "familia monoparental con un hijo", etiqueta: "monoparental", corto: "Familia monoparental con un hijo" },
  "mayor-65": { titulo: "persona sola mayor de 65 años", etiqueta: "mayor de 65", corto: "Persona sola mayor de 65 años" }
};
const NUMERO = ["ningún hijo", "un hijo", "dos hijos", "tres hijos"];
const ETIQUETA_DED = {
  descendientes: "Deducción por descendientes", edad: "Deducción por edad", trabajo: "Deducción por trabajo",
  minimo_personal: "Deducción por mínimo personal", minimo_familiar: "Deducción por mínimo familiar"
};
const FORAL = new Set(["ES-PV-BI", "ES-PV-SS", "ES-PV-VI", "ES-NC"]);

export const rutaSituacion = (b, c, slug) => `/sueldo-neto/${b}/${SLUG[c]}/${slug}/`;

export function paginasSueldoSituacion(sit, base, { conDeducciones = new Set() } = {}) {
  const EJ = sit.ejercicio, gen = sit.generado;
  const nombre = c => base.nombres[c];
  const slugs = sit.situaciones.map(s => s.slug);
  const info = Object.fromEntries(sit.situaciones.map(s => [s.slug, s]));
  const importes = sit.importes;
  const ssTotal = b => Math.round(base.sueldos[String(b)].ss.total);
  const vista = (b, o) => { const irpf = Math.round(o.irpf); return { ...o, irpf, neto: b - ssTotal(b) - irpf }; };
  const dato = (b, c, k) => vista(b, sit.territorios[String(b)][c][k]);
  const mes = (n, p) => euros(n / p);
  const [e1] = sit.supuesto.edades_hijos;

  function supuestos(s) {
    const i = info[s], pers = [];
    pers.push(`el declarante tiene ${i.edad} años${i.edad >= 65 ? " (65 o más)" : ""}, contrato indefinido y el sueldo de esta página como única renta`);
    if (i.pareja) pers.push(`su cónyuge tiene ${i.edad} años y no tiene rentas`);
    if (i.hijos) pers.push(`${i.hijos === 1 ? "el hijo tiene" : "los hijos tienen"} ${sit.supuesto.edades_hijos.slice(0, i.hijos).join(", ").replace(/, (\d+)$/, " y $1")} años, ${i.hijos === 1 ? "vive" : "viven"} con el declarante, ${i.hijos === 1 ? "no tiene" : "no tienen"} rentas ni discapacidad y ${i.hijos === 1 ? "no cumple" : "no cumplen"} la condición de menor de 3 años`);
    if (i.hijos >= 3) pers.push("con tres hijos la familia es numerosa de categoría general, como supone la calculadora, y se aplican sus deducciones");
    pers.push(i.pareja ? "el motor elige la declaración individual o la conjunta, la que dé menos IRPF"
      : i.hijos ? "el motor elige la declaración individual o la conjunta de familia monoparental, la que dé menos IRPF" : "declaración individual");
    pers.push(`ejercicio ${EJ}; el neto es el que queda tras la declaración de la renta (bruto − Seguridad Social − IRPF del año), no la retención de la nómina`);
    return pers;
  }

  function filaDeducciones(b, c, s) {
    const x = sit.territorios[String(b)][c][s], y = sit.territorios[String(b)][c].base;
    const meta = sit.deducciones[c] || {};
    const ids = [...new Set([...x.deducciones.map(d => d.id), ...y.deducciones.map(d => d.id)])].filter(id => (meta[id] || {}).estado === "confirmado");
    const imp = (o, id) => (o.deducciones.find(d => d.id === id) || {}).importe;
    return ids.map(id => {
      const m = meta[id] || {};
      const etiqueta = m.titulo ? `Deducción «${m.titulo}»` : ETIQUETA_DED[id] || `Deducción ${id.replace(/_/g, " ")}`;
      return { id, etiqueta, norma: m.norma, estado: m.estado, aqui: imp(x, id), base: imp(y, id) };
    }).sort((p, q) => (q.aqui || 0) - (p.aqui || 0) || p.id.localeCompare(q.id));
  }

  function bloqueCambio(b, c, s) {
    const n = conArticulo(nombre(c)), i = info[s], x = dato(b, c, s), y = dato(b, c, "base");
    const N = sit.normativa, ex = sit.territorios[String(b)][c][s];
    const partes = [];
    if (x.modo === "conjunta") {
      const otra = ex.cuota_individual;
      partes.push(`Con estos supuestos sale mejor la declaración conjunta: la cuota es de ${euros(ex.cuota_conjunta)} frente a ${euros(otra)} en individual${ex.reduccion_conjunta ? `, con una reducción de la base por tributación conjunta de ${euros(ex.reduccion_conjunta)} (${esc(N.reduccion_tributacion_conjunta.norma)})` : ""}.`);
    } else if (ex.cuota_conjunta != null) {
      partes.push(`Con estos supuestos sale mejor la declaración individual (${euros(ex.cuota_individual)}) que la conjunta (${euros(ex.cuota_conjunta)}).`);
    } else partes.push("Declaración individual.");
    if (!FORAL.has(c) && ex.minimos) {
      const m = ex.minimos, mb = y.minimos;
      const extra = [];
      if (m.contribuyente > mb.contribuyente) extra.push(`el del contribuyente sube a ${euros(m.contribuyente)} (frente a ${euros(mb.contribuyente)}), por tener 65 años o más (${esc(N.minimo_contribuyente.norma)})`);
      if (m.descendientes > 0) extra.push(`el de descendientes es de ${euros(m.descendientes)} por ${NUMERO[i.hijos]} (${esc(N.minimo_descendientes.norma)})`);
      partes.push(`El mínimo personal y familiar estatal suma ${euros(m.total)} (la persona sola de 40 años: ${euros(mb.total)})${extra.length ? `: ${extra.join("; ")}` : ""}.`);
    } else if (FORAL.has(c)) {
      partes.push(`${conArticulo(nombre(c)).replace(/^./, ch => ch.toUpperCase())} tiene régimen foral: el mínimo familiar y las deducciones por hijos o por edad son los de su norma foral, y se aplican como se ve en la tabla de deducciones.`);
    }
    const dif = x.neto - y.neto;
    partes.push(dif > 0 ? `En total, el neto anual sube ${euros(dif)} respecto a una persona sola de 40 años sin hijos: el IRPF baja ${euros(y.irpf - x.irpf)}.`
      : dif < 0 ? `En total, el neto anual baja ${euros(-dif)} respecto a una persona sola de 40 años sin hijos.`
        : "En total, el neto anual es el mismo que el de una persona sola de 40 años sin hijos.");
    return { texto: partes.join(" "), dif };
  }

  function pagina(b, c, s, iImp) {
    const n = conArticulo(nombre(c)), rot = ROTULOS[s], i = info[s];
    const x = dato(b, c, s), y = dato(b, c, "base"), ss = ssTotal(b);
    const { texto, dif } = bloqueCambio(b, c, s);
    const ded = filaDeducciones(b, c, s);
    // deducciones que el motor aplica pero cuya norma aún no está verificada con fuente oficial: no se detallan
    const sinDetalle = sit.territorios[String(b)][c][s].deducciones.filter(d => (sit.deducciones[c][d.id] || {}).estado !== "confirmado");
    const dedNuevas = ded.filter(d => (d.aqui || 0) > (d.base || 0));
    const titulo = `Sueldo neto de ${euros(b)} brutos en ${n}: ${rot.titulo} (${EJ})`;
    const ruta = rutaSituacion(b, c, s);
    const migas = [["Inicio", "/"], ["Sueldo neto", "/sueldo-neto/"], [`${euros(b)} brutos`, `/sueldo-neto/${b}/`], [nombre(c), `/sueldo-neto/${b}/${SLUG[c]}/`], [rot.corto, ruta]];
    const intro = `${euros(b)} brutos al año en ${n}, para una ${rot.titulo}, dejan <b>${euros(x.neto)} netos al año</b> en ${EJ}: ${mes(x.neto, 14)} al mes en 14 pagas o ${mes(x.neto, 12)} en 12. ${dif > 0 ? `Son ${euros(dif)} más al año que para una persona sola sin hijos con el mismo sueldo (${euros(y.neto)}).` : dif < 0 ? `Son ${euros(-dif)} menos al año que para una persona sola sin hijos con el mismo sueldo (${euros(y.neto)}).` : `Es lo mismo que para una persona sola sin hijos con el mismo sueldo (${euros(y.neto)}).`}`;
    const filasCmp = [["Persona sola, 40 años, sin hijos", y, false], [rot.corto, x, true]].map(([t, o, dest]) =>
      `<tr${dest ? ' class="destacada"' : ""}><td>${esc(t)}</td><td class="num">${esc(euros(o.irpf))}</td><td class="num">${esc(euros(ss))}</td><td class="num">${esc(euros(o.neto))}</td><td class="num">${esc(euros(o.neto / 14))}</td><td class="num">${esc(euros(o.neto / 12))}</td></tr>`).join("");
    const filasDed = ded.map(d => `<tr><td>${esc(d.etiqueta)}${d.norma ? ` <span class="ayuda">(${esc(d.norma)}${d.estado && d.estado !== "confirmado" ? `; estado: ${esc(d.estado)}` : ""})</span>` : ""}</td><td class="num">${d.aqui ? esc(euros(d.aqui)) : "—"}</td><td class="num">${d.base ? esc(euros(d.base)) : "—"}</td></tr>`).join("");
    const textoDed = !ded.length
      ? sinDetalle.length ? "Con estos supuestos el motor no aplica ninguna deducción con la norma detallada." : `Con este sueldo y estos supuestos el motor no aplica ninguna deducción ${FORAL.has(c) ? "foral" : "autonómica"} en ${n}, ni en esta situación ni en la de la persona sola. Puede haber otras que dependen de gastos que aquí no se suponen (alquiler, guardería, estudios…).`
      : dedNuevas.length
        ? `Con estos supuestos el motor aplica ${dedNuevas.length === 1 ? "una deducción" : `${dedNuevas.length} deducciones`} que la persona sola no tiene o tiene por menos: ${dedNuevas.map(d => `${d.etiqueta.charAt(0).toLowerCase() + d.etiqueta.slice(1)} (${euros(d.aqui)})`).join(", ")}. Solo se listan las que el motor aplica con estos supuestos; otras dependen de gastos que aquí no se suponen.`
        : `Con estos supuestos el motor aplica las mismas deducciones que a la persona sola, sin ninguna adicional por esta situación. Otras dependen de gastos que aquí no se suponen (alquiler, guardería, estudios…).`;
    const notaSinDetalle = sinDetalle.length ? ` Además, el cálculo incluye ${sinDetalle.length === 1 ? "otra deducción" : `otras ${sinDetalle.length} deducciones`} (${euros(sinDetalle.reduce((a, d) => a + d.importe, 0))} en total) cuya norma no se detalla aquí.` : "";
    const enlaceDed = !FORAL.has(c) && conDeducciones.has(c) ? ` <a href="/irpf/${SLUG[c]}/deducciones/">Todas las deducciones autonómicas ${esc(conDe(nombre(c)))}</a>.` : "";
    // El mismo sueldo y territorio en las demás situaciones
    const otras = slugs.map(k => ({ k, v: dato(b, c, k) }));
    const filasOtras = otras.map(({ k, v }) => `<tr${k === s ? ' class="destacada"' : ""}><td>${k === s ? `<b>${esc(ROTULOS[k].corto)}</b>` : `<a href="${rutaSituacion(b, c, k)}">${esc(ROTULOS[k].corto)}</a>`}</td><td class="num">${esc(euros(v.irpf))}</td><td class="num">${esc(euros(v.neto))}</td><td class="num">${esc(euros(v.neto / 14))}</td></tr>`).join("");
    // La misma situación con sueldos vecinos y en otros territorios
    const ventana = importes.slice(Math.max(0, iImp - 2), iImp + 3);
    const filasVent = ventana.map(m => { const v = dato(m, c, s), w = dato(m, c, "base"); return `<tr${m === b ? ' class="destacada"' : ""}><td>${m === b ? `<b>${esc(euros(m))}</b>` : `<a href="${rutaSituacion(m, c, s)}">${esc(euros(m))}</a>`}</td><td class="num">${esc(euros(v.neto))}</td><td class="num">${esc(euros(v.neto / 14))}</td><td class="num">${esc(euros(v.irpf))}</td><td class="num">${esc(euros(v.neto - w.neto))}</td></tr>`; }).join("");
    const enOtros = ORDEN_TERRITORIOS.filter(t => t !== c).map(t => `<a href="${rutaSituacion(b, t, s)}">${esc(NOMBRE_CORTO[t])}</a>`).join(" · ");
    const faq = [
      [`¿Cuánto es ${euros(b)} brutos en neto para una ${rot.titulo} en ${n}?`,
        `En ${EJ}, ${euros(x.neto)} netos al año (${mes(x.neto, 14)} al mes en 14 pagas o ${mes(x.neto, 12)} en 12), con la Seguridad Social (${euros(ss)}) y un IRPF de ${euros(x.irpf)}. Supuestos: ${supuestos(s).slice(0, -1).join("; ")}.`],
      [`¿Cuánto cambia frente a una persona sola sin hijos?`, dif > 0 ? `El neto anual es ${euros(dif)} mayor (${euros(x.neto)} frente a ${euros(y.neto)}), porque el IRPF baja de ${euros(y.irpf)} a ${euros(x.irpf)}; la Seguridad Social es la misma.` : `El neto anual es ${dif < 0 ? euros(-dif) + " menor" : "el mismo"} (${euros(x.neto)} frente a ${euros(y.neto)}).`],
      [`¿Coincide con mi nómina?`, `No exactamente: la nómina aplica una retención a cuenta que puede ser mayor o menor, y la diferencia se regulariza en la declaración. Este neto es el que queda tras ella. Si tu caso no encaja con estos supuestos (hijos menores de 3 años, discapacidad, otras rentas…), la calculadora lo calcula con tus datos.`]
    ];
    const main = `
  <h1>${esc(titulo)}</h1>
  <p class="entradilla">${intro}</p>
  ${bloqueCalculoRapido({ territorio: c, ejercicio: EJ, bruto: b, titulo: "Calcula tu neto con tu situación" })}
  <div class="prosa">
  <div class="tarjeta">
    <dl class="kpis"><div><dt>Neto anual</dt><dd>${esc(euros(x.neto))}</dd></div><div><dt>Al mes, 14 pagas</dt><dd>${esc(euros(x.neto / 14))}</dd></div><div><dt>Al mes, 12 pagas</dt><dd>${esc(euros(x.neto / 12))}</dd></div></dl>
    <p class="ayuda">Un solo sueldo en el hogar: el de esta página.</p>
  </div>
  <div class="tarjeta">
    <h2 class="rotulo">Supuestos de este cálculo</h2>
    <ul>${supuestos(s).map(t => `<li>${esc(t.charAt(0).toUpperCase() + t.slice(1))}.</li>`).join("")}</ul>
    <p class="ayuda">Si tu caso es otro, <a href="${HERRAMIENTA.sueldoNeto}">la calculadora de sueldo neto</a> admite la edad de los hijos, el contrato y más.</p>
  </div>
  <div class="tarjeta tarjeta-tabla">
    <h2 class="rotulo">Frente a una persona sola sin hijos</h2>
    <p>${esc(texto)}</p>
    <div class="envoltorio"><table class="cobertura"><thead><tr><th>Situación</th><th class="num">IRPF del año</th><th class="num">Seguridad Social</th><th class="num">Neto anual</th><th class="num">Al mes (14 pagas)</th><th class="num">Al mes (12 pagas)</th></tr></thead><tbody>${filasCmp}</tbody></table></div>
    <p class="ayuda">Mismo sueldo bruto (${esc(euros(b))}), misma Seguridad Social y mismo ejercicio; solo cambia la situación familiar. <a href="/sueldo-neto/${b}/${SLUG[c]}/">Sueldo neto de ${esc(euros(b))} en ${esc(n)}, persona sola</a>.</p>
  </div>
  <div class="tarjeta tarjeta-tabla">
    <h2 class="rotulo">Deducciones de ${esc(NOMBRE_CORTO[c])} que entran en este cálculo</h2>
    <p>${esc((textoDed + notaSinDetalle).trim())}${enlaceDed}</p>
    ${ded.length ? `<div class="envoltorio"><table class="cobertura"><thead><tr><th>Deducción</th><th class="num">Esta situación</th><th class="num">Persona sola</th></tr></thead><tbody>${filasDed}</tbody></table></div>` : ""}
  </div>
  <div class="tarjeta tarjeta-tabla">
    <h2 class="rotulo">Con ${esc(euros(b))} brutos en ${esc(n)}, según la situación</h2>
    <div class="envoltorio"><table class="cobertura"><thead><tr><th>Situación</th><th class="num">IRPF del año</th><th class="num">Neto anual</th><th class="num">Al mes (14 pagas)</th></tr></thead><tbody>${filasOtras}</tbody></table></div>
  </div>
  <div class="tarjeta tarjeta-tabla">
    <h2 class="rotulo">Otros sueldos para ${esc(rot.titulo)} en ${esc(n)}</h2>
    <div class="envoltorio"><table class="cobertura"><thead><tr><th>Bruto anual</th><th class="num">Neto anual</th><th class="num">Al mes (14 pagas)</th><th class="num">IRPF</th><th class="num">Frente a persona sola</th></tr></thead><tbody>${filasVent}</tbody></table></div>
    <p class="ayuda">Mismo sueldo y situación en otros territorios: ${enOtros}</p>
  </div>
  ${bloqueFaq(faq)}
  <p><a class="btn btn-pri" href="${HERRAMIENTA.sueldoNeto}">Calcula tu sueldo neto con tu situación</a> <a class="btn btn-sec" href="${HERRAMIENTA.calculadora}">Calculadora completa del IRPF en ${esc(nombre(c))}</a></p>
  </div>`;
    return layout({
      jsonld: [jsonLdMigas(migas), jsonLdFaq(faq)],
      title: tituloQueQuepa(`Sueldo neto ${euros(b)} ${NOMBRE_CORTO[c]}: ${rot.etiqueta} (${EJ})`, `Sueldo neto ${euros(b)} ${NOMBRE_CORTO[c]}: ${rot.etiqueta}`),
      description: `${euros(b)} brutos en ${n} para una ${rot.titulo}: ${euros(x.neto)} netos al año en ${EJ} (${mes(x.neto, 14)} al mes en 14 pagas), con IRPF, Seguridad Social y deducciones, frente a una persona sola.`,
      canonical: ruta, breadcrumb: migasHtml(migas), main, generado: gen, ejercicio: EJ
    });
  }

  const paginas = [];
  importes.forEach((b, iImp) => ORDEN_TERRITORIOS.forEach(c => slugs.forEach(s =>
    paginas.push({ ruta: rutaSituacion(b, c, s), html: noindex(pagina(b, c, s, iImp)) }))));
  return paginas;
}

// Tarjeta con los enlaces a las situaciones, para la página de sueldo × territorio
// (/sueldo-neto/<bruto>/<territorio>/): solo si ese importe tiene páginas de situación.
export function tarjetaSituaciones(sit, base, b, c) {
  if (!sit.importes.includes(b)) return "";
  const n = conArticulo(base.nombres[c]);
  const filas = sit.situaciones.map(s => {
    const o = sit.territorios[String(b)][c][s.slug], irpf = Math.round(o.irpf), neto = b - Math.round(base.sueldos[String(b)].ss.total) - irpf;
    return `<li><a href="${rutaSituacion(b, c, s.slug)}">${esc(ROTULOS[s.slug].corto)}</a>: ${esc(euros(neto))} netos al año</li>`;
  }).join("");
  return `<div class="tarjeta">
    <h2 class="rotulo">${esc(euros(b))} brutos en ${esc(n)} según tu situación familiar</h2>
    <ul class="lista-enlaces">${filas}</ul>
    <p class="ayuda">Un solo sueldo en el hogar, ejercicio ${esc(sit.ejercicio)}; los supuestos están en cada página.</p>
  </div>`;
}

// Inserta la tarjeta antes de los botones de la página de sueldo × territorio.
export function enlazarSituaciones(html, ruta, sit, base) {
  const m = ruta.match(/^\/sueldo-neto\/(\d+)\/([a-z-]+)\/$/);
  if (!m) return html;
  const c = ORDEN_TERRITORIOS.find(t => SLUG[t] === m[2]);
  if (!c) return html;
  const tarjeta = tarjetaSituaciones(sit, base, +m[1], c);
  if (!tarjeta) return html;
  const marca = `<p><a class="btn btn-pri" href="${HERRAMIENTA.sueldoNeto}">`;
  if (!html.includes(marca)) throw new Error(`seo_sueldo_situacion: no encuentro dónde enlazar las situaciones en ${ruta}`);
  return html.replace(marca, tarjeta + "\n  " + marca);
}
