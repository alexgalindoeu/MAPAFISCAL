// =============================================================================
// Maqueta de las páginas en catalán y gallego (esquema en docs/paginas_ca_gl.md):
//
//   /ca/sou-net/{importe}/{territori}/   y   /gl/soldo-neto/{importe}/{territorio}/
//   /ca/irpf/{territori}/                y   /gl/irpf/{territorio}/
//
// Mismas cifras que las páginas castellanas: salen de web/datos/seo_sueldo_neto.json y de
// seo_territorios.json / seo_comparativas.json (motor R). Todos los textos están en el
// diccionario de tools/seo_i18n.mjs; aquí solo se colocan las cifras. Todas las páginas llevan
// indexables y van al sitemap (orden del dueño, 09-12-2026) con hreflang recíproco con la
// castellana, salvo las de sueldo neto cuya castellana lleva noindex (siguen con noindex, follow
// y fuera del sitemap). No entran en llms.txt ni en llms-full.txt, que son solo en castellano.
//
// Alcance (lo que se ha dejado fuera de las versiones traducidas, por estar en castellano en
// los datos o ser contenido de enlace): gráfico bruto-neto, bloque de deducciones con límites de
// renta, texto de territorios vecinos, calculadora rápida y fichas de deducciones.
// =============================================================================
import { SITIO, SLUG, ORDEN_TERRITORIOS, esc, euros, pctMedio, pctTipo, layout, jsonLdMigas, jsonLdFaq, migasHtml, noindex, tituloQueQuepa } from "./seo_comun.mjs";
import { IDIOMAS, NOMBRES, DICT, rutaSueldoI18n, rutaIrpfI18n, conAlternativas, alternativasSueldo, alternativasIrpf, idiomasDe } from "./seo_i18n.mjs";

const menos = n => (Math.round(Math.abs(n)) ? "−" : "") + euros(Math.abs(n));
const signo = (n, base) => (n > base ? "+" : n < base ? "−" : "") + euros(Math.abs(n - base));
const faqHtml = (L, faq) => `<div class="tarjeta faq"><h2 class="rotulo">${esc(L.faqTitulo)}</h2>${faq.map(([q, a]) => `<details><summary>${esc(q)}</summary><p>${esc(a)}</p></details>`).join("")}</div>`;
const parrafoEs = (href, txt) => `<a href="${href}" lang="es">${esc(txt)}</a>`;

// ---- sueldo neto por territorio ----------------------------------------------------------
// `f`: closures de paginasSueldoNeto (fila, ss, ranking, det), para no repetir el cuadre de
// cifras de las páginas castellanas.
export function paginasSueldoNetoI18n(d, { fila, ss, ranking, det, indexables = new Set() }) {
  const EJ = d.ejercicio, gen = d.generado, paginas = [];
  const [e1, e2] = d.detalle.edades_hijos;
  const lista = d.importes_territorio;
  const vista = (b, o) => { const irpf = Math.round(o.irpf); return { irpf, neto: b - ss(b).total - irpf, modo: o.modo }; };
  for (const idioma of Object.keys(IDIOMAS)) {
    const L = DICT[idioma], NM = NOMBRES[idioma], I = IDIOMAS[idioma];
    const rutaTer = (b, c) => idiomasDe(c).includes(idioma) ? rutaSueldoI18n(idioma, b, c) : null;
    // los territorios sin versión traducida se enlazan a la página castellana
    const enlaceTer = (b, c, txt) => rutaTer(b, c) ? `<a href="${rutaTer(b, c)}">${esc(txt)}</a>` : parrafoEs(`/sueldo-neto/${b}/${SLUG[c]}/`, txt);
    I.territorios.forEach((c, iTer) => lista.forEach((b, iB) => {
      const nm = NM[c], B = euros(b), f = fila(b, c), s = ss(b), r = ranking(b), D = det(b, c);
      const puesto = r.findIndex(x => x.c === c) + 1, media = r.reduce((a, x) => a + x.neto, 0) / r.length;
      const tipoIrpf = f.irpf / b, tipoTotal = (f.irpf + s.total) / b;
      const [h1, h2, pj, pjh] = [vista(b, D.hijo1), vista(b, D.hijos2), vista(b, D.pareja), vista(b, D.pareja_hijos2)];
      const reb = f.irpf - h2.irpf;
      const o = d.sueldos[String(b)].territorios[c], m = D.mas_1000;
      const q = { neto: Math.round(m.neto - o.neto), irpf: Math.round(m.irpf - o.irpf) };
      q.ss = 1000 - q.neto - q.irpf;
      const eq = [];
      for (const x of d.mensuales) { if (x * 12 === b) eq.push(L.brutoMes12(euros(x))); if (x * 14 === b) eq.push(L.brutoMes14(euros(x))); }

      // intro y lectura
      const intro = L.intro[(iTer + iB) % L.intro.length](B, nm.en, esc(euros(f.neto)), euros(f.neto / 12), euros(f.neto / 14), EJ);
      const cerca = Math.abs(f.neto - media) < 50, todos = r[0].neto === r.at(-1).neto;
      const LL = L.lectura;
      const l1 = todos ? LL.igualTodos(B, f.irpf === 0)
        : r[0].neto === f.neto ? LL.primero(B, nm.art, euros(f.neto - media))
        : r.at(-1).neto === f.neto ? LL.ultimo(B, nm.art, euros(media - f.neto))
        : puesto <= 3 ? LL.alto(B, nm.en, puesto, euros(f.neto - media))
        : puesto >= 17 ? LL.bajo(nm.art, puesto, euros(media - f.neto))
        : LL.medio(nm.art, puesto, cerca ? LL.casiMedia : f.neto > media ? LL.porEncima(euros(f.neto - media)) : LL.porDebajo(euros(media - f.neto)));
      const lectura = [l1, LL.mil(euros(q.neto), q.neto < 500 ? 2 : q.neto < 550 ? 1 : 0), reb > 0 ? LL.hijos(euros(h2.neto - f.neto)) : null].filter(Boolean).join(" ");

      // del bruto al neto
      const T = d.cotizaciones.tipos;
      const filasSs = [["contingencias_comunes", T.contingencias_comunes], ["desempleo", T.desempleo_indefinido], ["formacion_profesional", T.formacion_profesional], ["mei", T.mei]]
        .map(([k, tp]) => `<tr><td>${esc(L.ss[k])} (${esc(pctTipo(tp))})</td><td class="num">${esc(menos(s[k]))}</td></tr>`).join("")
        + (s.solidaridad > 0 ? `<tr><td>${esc(L.ss.solidaridad)}</td><td class="num">${esc(menos(s.solidaridad))}</td></tr>` : "");
      const topeSs = s.base_mensual < b / 12 - 0.005 ? L.topeSs(euros(b / 12), euros(d.cotizaciones.base_maxima_mensual)) : "";

      // ranking recortado
      const comparacion = puesto === 1 ? L.compPrimero(nm.art, euros(f.neto - r[1].neto), NM[r[1].c].art)
        : puesto === r.length ? L.compUltimo(nm.art, euros(r[0].neto - f.neto), NM[r[0].c].art)
        : L.compMedio(nm.art, puesto, NM[r[0].c].art, euros(r[0].neto - f.neto), NM[r.at(-1).c].art, euros(f.neto - r.at(-1).neto));
      const frenteMedia = cerca ? L.frenteMedia.igual : f.neto > media ? L.frenteMedia.mas(euros(f.neto - media)) : L.frenteMedia.menos(euros(media - f.neto));
      const puestos = [...new Set([0, puesto - 3, puesto - 2, puesto - 1, puesto, puesto + 1, r.length - 1])].filter(i => i >= 0 && i < r.length).sort((x, y) => x - y);
      const filas19 = puestos.map(i => { const x = r[i]; return `<tr${x.c === c ? ' class="destacada"' : ""}><td class="num">${i + 1}</td><td>${x.c === c ? `<b>${esc(NM[x.c].curt)}</b>` : enlaceTer(b, x.c, NM[x.c].curt)}</td><td class="num">${esc(euros(x.neto))}</td><td class="num">${esc(x.c === c ? "—" : signo(x.neto, f.neto))}</td><td class="num">${esc(pctMedio(x.irpf / b))}</td></tr>`; }).join("");
      const TH = L.thRanking;

      // familia
      const casos = L.famCasos(e1, e2).map((t, i) => [t, [f, h1, h2, pj, pjh][i]]);
      const filasFam = casos.map(([t, x], i) => `<tr${i ? "" : ' class="destacada"'}><td>${esc(t)}${x.modo ? ` <span class="ayuda">(${esc(L.modo[x.modo])})</span>` : ""}</td><td class="num">${esc(euros(x.irpf))}</td><td class="num">${esc(euros(x.neto))}</td><td class="num">${esc(euros(x.neto / 14))}</td><td class="num">${i ? esc(signo(x.neto, f.neto)) : "—"}</td></tr>`).join("");
      const famTexto = L.famTexto(nm.en, B, e1, e2, reb, euros(reb), euros(reb / 12), euros(f.irpf - h1.irpf), h2.irpf === 0);

      // sueldos próximos
      const iImp = lista.indexOf(b), ventana = lista.slice(Math.max(0, iImp - 2), iImp + 3);
      const filasVentana = ventana.map(x => { const g = fila(x, c); return `<tr${x === b ? ' class="destacada"' : ""}><td>${x === b ? `<b>${esc(euros(x))}</b>` : `<a href="${rutaTer(x, c)}">${esc(euros(x))}</a>`}</td><td class="num">${esc(euros(g.neto))}</td><td class="num">${esc(euros(g.neto / 14))}</td><td class="num">${esc(euros(g.irpf))}</td><td class="num">${esc(pctMedio(g.marginal_irpf))}</td></tr>`; }).join("");
      const sig = lista[iImp + 1], ant = lista[iImp - 1];
      const salto = (x0, x1) => { const g0 = fila(x0, c), g1 = fila(x1, c), dn = g1.neto - g0.neto, db = x1 - x0;
        return L.salto(nm.en.charAt(0).toUpperCase() + nm.en.slice(1), euros(x0), euros(x1), euros(db), euros(dn), euros(100 * dn / db)); };
      const tramo = f.irpf === 0 ? L.tramoCero(B, nm.en)
        : f.marginal_irpf === 0 ? L.tramoPeq(euros(f.irpf))
        : L.tramoMarg(pctMedio(f.marginal_irpf), pctMedio(tipoIrpf));
      const mil = L.mil(nm.en, euros(b + 1000), euros(q.neto), euros(q.irpf), euros(q.ss));

      // preguntas frecuentes
      const F = L.faq;
      const faq = [
        [F.q1(B, nm.en), F.a1(EJ, euros(f.neto / 12), euros(f.neto / 14), euros(f.neto))],
        [F.q2(B, nm.en), F.a2(euros(f.irpf), pctMedio(tipoIrpf), euros(s.total), pctMedio(tipoTotal))],
        [F.q3, F.a3],
        [F.q4, F.a4(reb > 0, B, nm.en, e1, e2, euros(h1.neto), euros(h2.neto), euros(pj.neto))]
      ];
      const vecinos = [iImp - 2, iImp - 1, iImp + 1, iImp + 2].filter(j => j >= 0 && j < lista.length).map(j => `<a href="${rutaTer(lista[j], c)}">${esc(euros(lista[j]))}</a>`).join(" · ");

      const ruta = rutaTer(b, c), rutaEs = `/sueldo-neto/${b}/${SLUG[c]}/`;
      const migas = [[L.inicio, "/"], [L.sueldoNeto, null], [L.brutos(B), null], [nm.curt, ruta]];
      const main = `
  <h1>${esc(L.h1Sueldo(B, nm.en, EJ))}</h1>
  <p class="entradilla">${intro}${eq.length ? esc(L.equivale(eq)) : ""}</p>
  <div class="prosa">
  <div class="tarjeta">
    <dl class="kpis"><div><dt>${esc(L.kpiNeto)}</dt><dd>${esc(euros(f.neto))}</dd></div><div><dt>${esc(L.kpi12)}</dt><dd>${esc(euros(f.neto / 12))}</dd></div><div><dt>${esc(L.kpi14)}</dt><dd>${esc(euros(f.neto / 14))}</dd></div></dl>
    <p class="ayuda">${esc(L.supuesto(d.supuesto.edad, EJ))}</p>
  </div>
  <div class="tarjeta">
    <h2 class="rotulo">${esc(L.lecturaTitulo)}</h2>
    <p>${esc(lectura)}</p>
  </div>
  <div class="tarjeta tarjeta-tabla">
    <h2 class="rotulo">${esc(L.brutoNetoTitulo)}</h2>
    <div class="envoltorio"><table class="cobertura"><tbody>
      <tr><td>${esc(L.brutoAnual)}</td><td class="num">${esc(B)}</td></tr>
      ${filasSs}
      <tr><td><b>${esc(L.ssTotal)}</b> (${esc(pctMedio(s.total / b))})</td><td class="num"><b>${esc(menos(s.total))}</b></td></tr>
      <tr><td><b>${esc(L.irpfAnio)}</b> (${esc(L.tipoMedioBruto)}: ${esc(pctMedio(tipoIrpf))})</td><td class="num"><b>${esc(menos(f.irpf))}</b></td></tr>
      <tr><td><b>${esc(L.netoAnualFila)}</b></td><td class="num"><b>${esc(euros(f.neto))}</b></td></tr>
    </tbody></table></div>
    <p>${esc(L.cargaTexto(pctMedio(tipoTotal), euros(100 * f.marginal), euros(100 * f.marginal_irpf)))}${esc(topeSs)}</p>
    <p class="ayuda">${esc(L.notaSs(d.cotizaciones.norma.split(":")[0]))}</p>
  </div>
  <div class="tarjeta tarjeta-tabla">
    <h2 class="rotulo">${esc(L.frenteTitulo(nm.art))}</h2>
    <p>${esc(comparacion)} ${esc(L.sonFrase(frenteMedia))} ${esc(L.regimenComun(nm.art))}</p>
    <div class="envoltorio"><table class="cobertura"><thead><tr><th class="num">${esc(TH.puesto)}</th><th>${esc(TH.territorio)}</th><th class="num">${esc(TH.neto)}</th><th class="num">${esc(TH.frente(nm.curt))}</th><th class="num">${esc(TH.tipo)}</th></tr></thead><tbody>${filas19}</tbody></table></div>
    <p class="ayuda">${L.tablaCompleta(esc(B), `/sueldo-neto/${b}/`)}</p>
  </div>
  <div class="tarjeta tarjeta-tabla">
    <h2 class="rotulo">${esc(L.famTitulo(B, nm.en))}</h2>
    <p>${esc(famTexto)}</p>
    <div class="envoltorio"><table class="cobertura"><thead><tr><th>${esc(L.famCols[0])}</th><th class="num">${esc(L.famCols[1])}</th><th class="num">${esc(L.famCols[2])}</th><th class="num">${esc(L.famCols[3])}</th><th class="num">${esc(L.famCols[4])}</th></tr></thead><tbody>${filasFam}</tbody></table></div>
    <p class="ayuda">${esc(L.famPie(euros(s.total)))}</p>
  </div>
  <div class="tarjeta tarjeta-tabla">
    <h2 class="rotulo">${esc(L.cambiaTitulo(nm.en))}</h2>
    <p>${esc(sig ? salto(b, sig) : salto(ant, b))}. ${esc(mil)} ${esc(tramo)}</p>
    <div class="envoltorio"><table class="cobertura"><thead><tr><th>${esc(L.ventCols[0])}</th><th class="num">${esc(L.ventCols[1])}</th><th class="num">${esc(L.ventCols[2])}</th><th class="num">${esc(L.ventCols[3])}</th><th class="num">${esc(L.ventCols[4])}</th></tr></thead><tbody>${filasVentana}</tbody></table></div>
  </div>
  ${faqHtml(L, faq)}
  <p><a class="btn btn-pri" href="/index.html#sueldo-neto" lang="es">${esc(L.calcSueldo)} ${esc(L.enCastellano)}</a> <a class="btn btn-sec" href="/index.html#calculadora" lang="es">${esc(L.calcCompleta(nm.en))} ${esc(L.enCastellano)}</a></p>
  <p class="ayuda">${esc(L.otrosSueldos(nm.en))}: ${vecinos} · <a href="${rutaIrpfI18n(idioma, c)}">${esc(L.enlaceIrpf(nm.en))}</a></p>
  </div>`;
      const title = tituloQueQuepa(L.titleSueldo(B, nm.enc, EJ, euros(f.neto / 14)), `${L.sueldoNeto} ${B} ${nm.enc} (${EJ})`, `${L.sueldoNeto} ${B} ${nm.enc}`);
      let html = layout({
        idioma, jsonld: [jsonLdMigas(migas.map(([n, r2]) => [n, r2])), jsonLdFaq(faq)],
        title, description: L.descSueldo(B, nm.enc,euros(f.neto), euros(f.neto / 12), euros(f.neto / 14), EJ),
        canonical: ruta, breadcrumb: migasHtml(migas), main, generado: gen, ejercicio: EJ
      });
      html = conAlternativas(html, { es: rutaEs, traducciones: alternativasSueldo(b, c), actual: idioma, sitio: SITIO });
      // Indexable si lo es su equivalente castellana (hreflang recíproco con una página indexable);
      // si la castellana lleva noindex, la traducción también.
      const indexable = indexables.has(rutaEs);
      paginas.push({ ruta, html: indexable ? html : noindex(html), indexable, idioma });
    }));
  }
  return paginas;
}

// ---- IRPF por territorio -------------------------------------------------------------------
export function paginasIrpfI18n({ territorios, comparativas, sueldoNeto, conDeducciones = new Set() }) {
  const paginas = [], ej = territorios.ejercicio, gen = territorios.generado;
  const f30s = comparativas.comparativas["30000"], n30 = f30s.length;
  const m30 = { cuota: f30s.reduce((a, x) => a + x.cuota_liquida_total, 0) / n30, tipo: f30s.reduce((a, x) => a + x.cuota_liquida_total / 30000, 0) / n30, primero: f30s[0], ultimo: f30s.at(-1) };
  for (const idioma of Object.keys(IDIOMAS)) {
    const L = DICT[idioma], NM = NOMBRES[idioma], I = IDIOMAS[idioma];
    for (const c of I.territorios) {
      const t = territorios.territorios[c], nm = NM[c], tr = t.escala_combinada.tramos;
      if (t.regimen !== "comun") continue;
      const tMin = tr[0].tipo, tMax = tr.at(-1).tipo, desde = tr.at(-2).hasta;
      const fila30 = f30s.find(x => x.territorio === c);
      const dif30 = Math.round(fila30.cuota_liquida_total) - Math.round(m30.cuota);
      const frente = dif30 === 0 ? L.frenteIrpf.igual : dif30 < 0 ? L.frenteIrpf.menos(euros(-dif30)) : L.frenteIrpf.mas(euros(dif30));
      const filasTr = tr.map((x, i) => `<tr><td>${esc(i === 0 ? L.tramoHasta(euros(x.hasta)) : x.hasta == null ? L.tramoDesde(euros(tr[i - 1].hasta)) : L.tramoDe(euros(tr[i - 1].hasta), euros(x.hasta)))}</td><td class="num">${esc(pctTipo(x.tipo))}</td></tr>`).join("");
      const cita = f => f ? `<p class="ayuda">${esc(L.fuente(f.norma, f.fuente))}</p>` : "";
      const mc = t.minimo_contribuyente;
      const cartaMinimo = mc ? `<div class="tarjeta">
    <h2 class="rotulo">${esc(L.minimoTitulo)}</h2>
    <p>${L.minimoTexto(esc(euros(mc.general_territorio)), mc.tiene_minimo_propio, esc(nm.de))}</p>
    ${mc.tiene_minimo_propio ? cita(mc.fuente_autonomica) : cita(mc.fuente_estatal)}
  </div>` : "";
      const filasComp = comparativas.salarios.map(s => { const x = comparativas.comparativas[String(s)].find(y => y.territorio === c);
        return `<tr><td>${esc(euros(s))}</td><td class="num">${esc(L.puestoDe(x.puesto))}</td><td class="num">${esc(euros(x.cuota_liquida_total))}</td><td class="num">${esc(pctMedio(x.cuota_liquida_total / s))}</td><td>${parrafoEs(`/comparar-sueldo/${s}/`, L.ver19)}</td></tr>`; }).join("");
      const netos = [20000, 25000, 30000, 40000, 60000].filter(b => sueldoNeto.importes_territorio.includes(b));
      const ded = conDeducciones.has(c) ? `<p><a href="/irpf/${SLUG[c]}/deducciones/" lang="es">${esc(L.dedEnlace)} ${esc(nm.de)} ${esc(L.dedLlista)}</a></p>` : "";
      const faq = [
        [L.faqIrpf.q1(nm.en, ej), L.faqIrpf.a1(tr.length, pctTipo(tMin), pctTipo(tMax), euros(desde))],
        [L.faqIrpf.q2(nm.en), L.faqIrpf.a2(euros(fila30.cuota_liquida_total), pctMedio(fila30.cuota_liquida_total / 30000), fila30.puesto)],
        [L.faqIrpf.q3(nm.en), L.faqIrpf.a3(nm.art, nm.art.charAt(0).toUpperCase() + nm.art.slice(1))],
        [L.faqIrpf.q4(nm.en), L.faqIrpf.a4(nm.de)]
      ];
      const ruta = rutaIrpfI18n(idioma, c), rutaEs = `/irpf/${SLUG[c]}/`;
      const migas = [[L.inicio, "/"], [L.irpfPorTerritorio, null], [nm.curt, ruta]];
      const main = `
  <h1>${esc(L.h1Irpf(nm.en, ej))}</h1>
  <p class="respuesta-directa">${L.resumenIrpf(esc(nm.en), ej, esc(pctTipo(tMin)), esc(pctTipo(tMax)), esc(euros(desde)), esc(euros(fila30.cuota_liquida_total)), esc(pctMedio(fila30.cuota_liquida_total / 30000)), fila30.puesto, esc(euros(m30.cuota)), n30)}</p>
  <p class="entradilla">${esc(L.entradillaIrpf(nm.art))}</p>
  <div class="prosa">
  <div class="tarjeta">
    <h2 class="rotulo">${esc(L.tablaTramosTitulo(nm.en, ej))}</h2>
    <table class="cobertura"><thead><tr><th>${esc(L.tramoCab)}</th><th class="num">${esc(L.tipoCab)}</th></tr></thead><tbody>${filasTr}</tbody></table>
    ${cita(t.escala_combinada.fuente_estatal)}${cita(t.escala_combinada.fuente_autonomica)}
  </div>
  <div class="tarjeta" id="frente-a-la-media">
    <h2 class="rotulo">${esc(L.mediaTitulo(nm.en, n30))}</h2>
    <dl class="kpis"><div><dt>${esc(L.mediaKpi.terr(nm.curt))}</dt><dd>${esc(euros(fila30.cuota_liquida_total))}</dd></div><div><dt>${esc(L.mediaKpi.media(n30))}</dt><dd>${esc(euros(m30.cuota))}</dd></div><div><dt>${esc(L.mediaKpi.dif)}</dt><dd>${esc(dif30 === 0 ? "0 €" : (dif30 < 0 ? "−" : "+") + euros(Math.abs(dif30)))}</dd></div></dl>
    <p>${L.mediaTexto(esc(nm.en), esc(euros(fila30.cuota_liquida_total)), esc(frente), n30, esc(euros(m30.cuota)), esc(pctMedio(fila30.cuota_liquida_total / 30000)), esc(pctMedio(m30.tipo)), fila30.puesto, esc(NM[m30.primero.territorio].art), esc(euros(m30.primero.cuota_liquida_total)), esc(NM[m30.ultimo.territorio].art), esc(euros(m30.ultimo.cuota_liquida_total)))}</p>
  </div>
  ${cartaMinimo}
  <div class="tarjeta">
    <h2 class="rotulo">${esc(L.dedTitulo(nm.en))}</h2>
    <p>${esc(L.dedTexto(nm.art, territorios.ejercicio))}</p>
    ${ded}
  </div>
  <div class="tarjeta tarjeta-tabla">
    <h2 class="rotulo">${esc(L.compTitulo(nm.art))}</h2>
    <p class="ayuda">${esc(L.supuestoRef(L.supuestoComp))}</p>
    <div class="envoltorio"><table class="cobertura"><thead><tr>${L.compCols.map((h, i) => i === 4 ? `<th><span class="sr-only">${esc(h)}</span></th>` : `<th${i && i < 4 ? ' class="num"' : ""}>${esc(h)}</th>`).join("")}</tr></thead><tbody>${filasComp}</tbody></table></div>
  </div>
  <div class="tarjeta" id="sueldo-neto">
    <h2 class="rotulo">${esc(L.netoTitulo(nm.en))}</h2>
    <p>${esc(L.netoTexto(sueldoNeto.ejercicio))}</p>
    <ul class="lista-enlaces">${netos.map((b, i) => `<li><a href="${rutaSueldoI18n(idioma, b, c)}">${esc(L.netoAncla[i % L.netoAncla.length](nm.en, euros(b)))}</a></li>`).join("")}</ul>
  </div>
  ${faqHtml(L, faq)}
  <p><a class="btn btn-pri" href="/index.html#calculadora" lang="es">${esc(L.botonCalc(nm.en))} ${esc(L.enCastellano)}</a> <a class="btn btn-sec" href="/index.html#comparar" lang="es">${esc(L.botonComp)} ${esc(L.enCastellano)}</a></p>
  </div>`;
      const title = tituloQueQuepa(L.titleIrpf(nm.curt, ej, pctTipo(tMin), pctTipo(tMax)), `IRPF ${nm.curt} ${ej}`);
      let html = layout({
        idioma, jsonld: [jsonLdMigas(migas), jsonLdFaq(faq)],
        title, description: L.descIrpf(nm.curt, ej, pctTipo(tMin), pctTipo(tMax), euros(fila30.cuota_liquida_total), euros(m30.cuota), n30),
        canonical: ruta, breadcrumb: migasHtml(migas), main, generado: gen, ejercicio: ej
      });
      html = conAlternativas(html, { es: rutaEs, traducciones: alternativasIrpf(c), actual: idioma, sitio: SITIO });
      paginas.push({ ruta, html, indexable: true, idioma });
    }
  }
  return paginas;
}
