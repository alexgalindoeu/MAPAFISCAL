// =============================================================================
// Versiones en catalán (Cataluña, Illes Balears, Comunitat Valenciana) y en gallego (Galicia)
// de las páginas de sueldo neto por territorio y de IRPF por territorio. Esquema en
// docs/paginas_ca_gl.md.
//
// Este fichero solo tiene datos y textos (diccionario por idioma): configuración de rutas,
// nombres de territorio, cabecera y pie, fechas y los textos de las plantillas. La maqueta de
// las páginas está en tools/seo_i18n_paginas.mjs. Aquí no se importa nada de seo_comun.mjs
// (lo importa él) para no crear un ciclo. Las cifras salen siempre de los datos del motor.
//
// Terminología: la de la AEAT en sus versiones en catalán/valenciano y gallego y la de los
// gobiernos autonómicos («Impost sobre la renda de les persones físiques», «base liquidable»,
// «retenció», «tram», «mínim personal i familiar»; «Imposto sobre a renda das persoas físicas»,
// «retención», «tramo», «mínimo persoal e familiar»). La Comunitat Valenciana usa el mismo
// catalán: la Generalitat Valenciana emplea los mismos términos tributarios.
// =============================================================================

export const IDIOMAS = {
  ca: {
    lang: "ca", etiqueta: "Català", locale: "ca_ES", prefijo: "/ca",
    territorios: ["ES-CT", "ES-IB", "ES-VC"],
    prep: "a", slugs: { sueldoNeto: "sou-net", irpf: "irpf" },
    slugTerritorio: { "ES-CT": "catalunya", "ES-IB": "illes-balears", "ES-VC": "comunitat-valenciana" }
  },
  gl: {
    lang: "gl", etiqueta: "Galego", locale: "gl_ES", prefijo: "/gl",
    territorios: ["ES-GA"],
    prep: "en", slugs: { sueldoNeto: "soldo-neto", irpf: "irpf" },
    slugTerritorio: { "ES-GA": "galicia" }
  }
};
export const ETIQUETA_ES = "Castellano";

// ---- rutas ------------------------------------------------------------------------
export const rutaSueldoI18n = (idioma, b, c) => `${IDIOMAS[idioma].prefijo}/${IDIOMAS[idioma].slugs.sueldoNeto}/${b}/${IDIOMAS[idioma].slugTerritorio[c]}/`;
export const rutaIrpfI18n = (idioma, c) => `${IDIOMAS[idioma].prefijo}/${IDIOMAS[idioma].slugs.irpf}/${IDIOMAS[idioma].slugTerritorio[c]}/`;
// Idiomas en que está traducida una página de territorio (para los enlaces entre versiones).
export const idiomasDe = c => Object.keys(IDIOMAS).filter(i => IDIOMAS[i].territorios.includes(c));
export const alternativasSueldo = (b, c, slugEs) => idiomasDe(c).map(i => ({ lang: i, etiqueta: IDIOMAS[i].etiqueta, ruta: rutaSueldoI18n(i, b, c) }));
export const alternativasIrpf = c => idiomasDe(c).map(i => ({ lang: i, etiqueta: IDIOMAS[i].etiqueta, ruta: rutaIrpfI18n(i, c) }));

// ---- nombres de los 19 territorios --------------------------------------------------
// nom: nombre en el cuerpo; curt: en tablas y títulos; de / en: con preposición y artículo.
const N = (nom, curt, de, en) => ({ nom, curt, de, en });
export const NOMBRES = {
  ca: {
    "ES-AN": N("Andalusia", "Andalusia", "d'Andalusia", "a Andalusia"),
    "ES-AR": N("Aragó", "Aragó", "d'Aragó", "a Aragó"),
    "ES-AS": N("Principat d'Astúries", "Astúries", "del Principat d'Astúries", "al Principat d'Astúries"),
    "ES-IB": N("Illes Balears", "Balears", "de les Illes Balears", "a les Illes Balears"),
    "ES-CN": N("Canàries", "Canàries", "de les Canàries", "a les Canàries"),
    "ES-CB": N("Cantàbria", "Cantàbria", "de Cantàbria", "a Cantàbria"),
    "ES-CM": N("Castella-la Manxa", "Castella-la Manxa", "de Castella-la Manxa", "a Castella-la Manxa"),
    "ES-CL": N("Castella i Lleó", "Castella i Lleó", "de Castella i Lleó", "a Castella i Lleó"),
    "ES-CT": N("Catalunya", "Catalunya", "de Catalunya", "a Catalunya"),
    "ES-EX": N("Extremadura", "Extremadura", "d'Extremadura", "a Extremadura"),
    "ES-GA": N("Galícia", "Galícia", "de Galícia", "a Galícia"),
    "ES-MD": N("Comunitat de Madrid", "Madrid", "de la Comunitat de Madrid", "a la Comunitat de Madrid"),
    "ES-MC": N("Regió de Múrcia", "Múrcia", "de la Regió de Múrcia", "a la Regió de Múrcia"),
    "ES-RI": N("La Rioja", "La Rioja", "de La Rioja", "a La Rioja"),
    "ES-VC": N("Comunitat Valenciana", "Comunitat Valenciana", "de la Comunitat Valenciana", "a la Comunitat Valenciana"),
    "ES-PV-BI": N("Bizkaia", "Bizkaia", "de Bizkaia", "a Bizkaia"),
    "ES-PV-SS": N("Gipuzkoa", "Gipuzkoa", "de Gipuzkoa", "a Gipuzkoa"),
    "ES-PV-VI": N("Àlaba", "Àlaba", "d'Àlaba", "a Àlaba"),
    "ES-NC": N("Comunitat Foral de Navarra", "Navarra", "de la Comunitat Foral de Navarra", "a la Comunitat Foral de Navarra")
  },
  gl: {
    "ES-AN": N("Andalucía", "Andalucía", "de Andalucía", "en Andalucía"),
    "ES-AR": N("Aragón", "Aragón", "de Aragón", "en Aragón"),
    "ES-AS": N("Principado de Asturias", "Asturias", "do Principado de Asturias", "no Principado de Asturias"),
    "ES-IB": N("Illas Baleares", "Baleares", "das Illas Baleares", "nas Illas Baleares"),
    "ES-CN": N("Canarias", "Canarias", "de Canarias", "en Canarias"),
    "ES-CB": N("Cantabria", "Cantabria", "de Cantabria", "en Cantabria"),
    "ES-CM": N("Castela-A Mancha", "Castela-A Mancha", "de Castela-A Mancha", "en Castela-A Mancha"),
    "ES-CL": N("Castela e León", "Castela e León", "de Castela e León", "en Castela e León"),
    "ES-CT": N("Cataluña", "Cataluña", "de Cataluña", "en Cataluña"),
    "ES-EX": N("Estremadura", "Estremadura", "de Estremadura", "en Estremadura"),
    "ES-GA": N("Galicia", "Galicia", "de Galicia", "en Galicia"),
    "ES-MD": N("Comunidade de Madrid", "Madrid", "da Comunidade de Madrid", "na Comunidade de Madrid"),
    "ES-MC": N("Rexión de Murcia", "Murcia", "da Rexión de Murcia", "na Rexión de Murcia"),
    "ES-RI": N("A Rioja", "A Rioja", "da Rioja", "na Rioja"),
    "ES-VC": N("Comunidade Valenciana", "Comunidade Valenciana", "da Comunidade Valenciana", "na Comunidade Valenciana"),
    "ES-PV-BI": N("Bizkaia", "Bizkaia", "de Bizkaia", "en Bizkaia"),
    "ES-PV-SS": N("Gipuzkoa", "Gipuzkoa", "de Gipuzkoa", "en Gipuzkoa"),
    "ES-PV-VI": N("Álava", "Álava", "de Álava", "en Álava"),
    "ES-NC": N("Comunidade Foral de Navarra", "Navarra", "da Comunidade Foral de Navarra", "na Comunidade Foral de Navarra")
  }
};

// art: nombre con artículo, para el sujeto y detrás de «que» («la Comunitat Valenciana»);
// enc: forma corta con preposición, para títulos («a Balears»). Se completan aquí para no
// repetirlos en cada línea.
const ART = {
  ca: { "ES-AS": "el Principat d'Astúries", "ES-IB": "les Illes Balears", "ES-CN": "les Canàries", "ES-MD": "la Comunitat de Madrid", "ES-MC": "la Regió de Múrcia", "ES-VC": "la Comunitat Valenciana", "ES-NC": "la Comunitat Foral de Navarra" },
  gl: { "ES-AS": "o Principado de Asturias", "ES-IB": "as Illas Baleares", "ES-MD": "a Comunidade de Madrid", "ES-MC": "a Rexión de Murcia", "ES-RI": "a Rioja", "ES-VC": "a Comunidade Valenciana", "ES-NC": "a Comunidade Foral de Navarra" }
};
for (const i of Object.keys(NOMBRES)) for (const [c, n] of Object.entries(NOMBRES[i])) {
  n.art = ART[i][c] || n.nom;
  n.enc = n.curt === n.nom ? n.en : `${IDIOMAS[i].prep} ${n.curt}`;
}

// ---- fechas -----------------------------------------------------------------------
const MESES = {
  ca: ["gener", "febrer", "març", "abril", "maig", "juny", "juliol", "agost", "setembre", "octubre", "novembre", "desembre"],
  gl: ["xaneiro", "febreiro", "marzo", "abril", "maio", "xuño", "xullo", "agosto", "setembro", "outubro", "novembro", "decembro"]
};
export function fechaLarga(iso, idioma) {
  const [a, m, d] = iso.split("-").map(Number), mes = MESES[idioma][m - 1];
  // catalán: «1 d'abril de 2026», «9 de desembre de 2026»
  const de = idioma === "ca" && /^[aeiouàèéíòóú]/i.test(mes) ? "d'" : "de ";
  return `${d} ${de}${mes} de ${a}`;
}
// Marca de la fecha larga de cada idioma (la sustituye fecharContenido, como la castellana).
export const marcaFechaLarga = idioma => `@@FECHA_CONTENIDO_LARGA_${idioma.toUpperCase()}@@`;

// ---- cabecera, pie y avisos comunes ---------------------------------------------------
// Los enlaces comunes llevan a las secciones castellanas (todavía no hay versión traducida):
// van marcados con lang="es".
const es = (href, txt) => `<a href="${href}" lang="es">${txt}</a>`;
export const CHROME = {
  ca: {
    enlaceCalcular: "Calcula el teu cas", alternativaEs: ETIQUETA_ES,
    sigue: "Segueix-nos", pestana: "(s'obre en una pestanya nova)",
    nav: [["/index.html#calculadora", "Calculadora"], ["/index.html#comparar", "Comparar territoris"], ["/irpf/", "IRPF per territori"], ["/guias/", "Guies"], ["/vivienda/", "Habitatge"], ["/autonomos/", "Autònoms"]],
    aviso: "Mapafiscal ofereix estimacions amb finalitat informativa. No és una liquidació oficial ni assessorament fiscal.",
    pieNav: {
      calcula: ["Calcula", [["/sueldo-neto/", "Sou net segons el teu brut"], ["/cuanto-me-devuelve/", "Quant et retorna Hisenda?"], ["/comparar-ofertas/", "Comparar dues ofertes de feina"]]],
      descubre: ["Descobreix", [["/comparar-sueldo/", "On es paga menys IRPF"], ["/irpf/", "IRPF de la teva comunitat"], ["/guias/", "Guies de l'IRPF"]]],
      mapafiscal: ["Mapafiscal", [["/sobre-mapafiscal/", "Sobre Mapafiscal"], ["/validacion/", "Com comprovem els càlculs"], ["/contacto/", "Contacte"]]]
    },
    fechas: (gen, act, ej) => `Normativa revisada el ${gen} · Contingut actualitzat el ${act}${ej ? ` · Exercici ${ej} (renda que es declara el ${+ej + 1})` : ""}`,
    actualizado: "Actualitzat el",
    legal: [["/legal/aviso-legal.html", "Avís legal"], ["/legal/privacidad.html", "Privadesa"], ["/legal/condiciones.html", "Condicions"], ["/legal/cookies.html", "Cookies"]],
    confianza: (gen, casos, ej) => [`Exercici ${ej}`, `Revisat el ${gen}`, `${es("/validacion/", `Càlculs verificats amb ${casos} casos del motor de referència`)}`, `Fonts: BOE i butlletins oficials · ${es("/metodologia/", "Metodologia")}`],
    confianzaAria: "Sobre aquests càlculs", pieAria: "Més de Mapafiscal", seccionesAria: "Seccions",
    traducidaAviso: "Aquesta pàgina és una versió en català de la pàgina en castellà. Les xifres surten del mateix motor de càlcul."
  },
  gl: {
    enlaceCalcular: "Calcula o teu caso", alternativaEs: ETIQUETA_ES,
    sigue: "Séguenos", pestana: "(ábrese noutra lapela)",
    nav: [["/index.html#calculadora", "Calculadora"], ["/index.html#comparar", "Comparar territorios"], ["/irpf/", "IRPF por territorio"], ["/guias/", "Guías"], ["/vivienda/", "Vivenda"], ["/autonomos/", "Autónomos"]],
    aviso: "Mapafiscal ofrece estimacións con fins informativos. Non é unha liquidación oficial nin asesoramento fiscal.",
    pieNav: {
      calcula: ["Calcula", [["/sueldo-neto/", "Soldo neto segundo o teu bruto"], ["/cuanto-me-devuelve/", "Canto che devolve Facenda?"], ["/comparar-ofertas/", "Comparar dúas ofertas de traballo"]]],
      descubre: ["Descubre", [["/comparar-sueldo/", "Onde se paga menos IRPF"], ["/irpf/", "IRPF da túa comunidade"], ["/guias/", "Guías do IRPF"]]],
      mapafiscal: ["Mapafiscal", [["/sobre-mapafiscal/", "Sobre Mapafiscal"], ["/validacion/", "Como comprobamos os cálculos"], ["/contacto/", "Contacto"]]]
    },
    fechas: (gen, act, ej) => `Normativa revisada o ${gen} · Contido actualizado o ${act}${ej ? ` · Exercicio ${ej} (renda que se declara en ${+ej + 1})` : ""}`,
    actualizado: "Actualizado o",
    legal: [["/legal/aviso-legal.html", "Aviso legal"], ["/legal/privacidad.html", "Privacidade"], ["/legal/condiciones.html", "Condicións"], ["/legal/cookies.html", "Cookies"]],
    confianza: (gen, casos, ej) => [`Exercicio ${ej}`, `Revisado o ${gen}`, `${es("/validacion/", `Cálculos verificados con ${casos} casos do motor de referencia`)}`, `Fontes: BOE e boletíns oficiais · ${es("/metodologia/", "Metodoloxía")}`],
    confianzaAria: "Sobre estes cálculos", pieAria: "Máis de Mapafiscal", seccionesAria: "Seccións",
    traducidaAviso: "Esta páxina é unha versión en galego da páxina en castelán. As cifras saen do mesmo motor de cálculo."
  }
};

// Cabecera y pie traducidos (sustituyen a los castellanos en layout()).
export function navI18n(idioma) {
  const C = CHROME[idioma];
  return C.nav.map(([h, t]) => `<a href="${h}" lang="es">${t}</a>`).join("\n      ");
}
export function pieNavI18n(idioma) {
  const C = CHROME[idioma];
  return Object.values(C.pieNav).map(([tit, enl]) => `<div class="pie-col"><p class="pie-tit">${tit}</p><ul>${enl.map(([h, t]) => `<li><a href="${h}" lang="es">${t}</a></li>`).join("")}</ul></div>`).join("");
}
export function legalI18n(idioma) {
  return CHROME[idioma].legal.map(([h, t]) => `<a href="${h}" lang="es">${t}</a>`).join(" · ");
}

// Enlaces entre versiones: <link rel="alternate" hreflang> en <head> (la versión castellana
// y cada traducción, cada una con las demás y consigo misma) y un enlace discreto en la
// cabecera («Català», «Galego», «Castellano»). Se aplica a una página ya maquetada, así las
// plantillas castellanas no cambian. `es`: ruta castellana; `traducciones`: [{lang, etiqueta, ruta}];
// `actual`: idioma de la página ("es" por defecto).
export function conAlternativas(html, { es: rutaEs, traducciones, actual = "es", sitio }) {
  const enlaces = [{ lang: "es", etiqueta: ETIQUETA_ES, ruta: rutaEs }, ...traducciones];
  // x-default: la versión castellana (la de quien no tiene idioma preferido entre los publicados).
  const links = [...enlaces, { lang: "x-default", ruta: rutaEs }].map(e => `<link rel="alternate" hreflang="${e.lang}" href="${sitio}${e.ruta}">`).join("\n");
  const otros = enlaces.filter(e => e.lang !== actual).map(e => `<a class="idioma-alt" href="${e.ruta}" hreflang="${e.lang}" lang="${e.lang}" title="${e.etiqueta}">${e.etiqueta}</a>`).join(" ");
  return html.replace(/(<link rel="canonical"[^>]*>)/, `$1\n${links}`)
    .replace('<div class="appbar-der">', `<div class="appbar-der">\n      ${otros}`);
}

// =============================================================================
// Diccionario de las plantillas por idioma. Las entradas con función reciben las cifras ya
// formateadas por la plantilla (en euros, porcentajes…): el diccionario no calcula nada.
// =============================================================================
const C1 = t => t.charAt(0).toUpperCase() + t.slice(1);
export const DICT = {
  ca: {
    // --- comunes
    sueldoNeto: "Sou net", irpfPorTerritorio: "IRPF per territori", inicio: "Inici",
    brutos: b => `${b} bruts`, ejercicio: "exercici",
    // --- sueldo neto por territorio
    h1Sueldo: (B, a, EJ) => `Sou net de ${B} bruts ${a} (${EJ})`,
    titleSueldo: (B, aCurt, EJ, mes) => `Sou net ${B} ${aCurt} (${EJ}): ${mes}/mes`,
    descSueldo: (B, a, neto, n12, n14, EJ) => `${B} bruts ${a} són ${neto} nets l'any ${EJ}: ${n12} al mes en 12 pagues o ${n14} en 14. Desglossament d'IRPF i Seguretat Social i comparació amb els 19 territoris.`,
    intro: [
      (B, a, neto, n12, n14, EJ) => `Amb un sou de ${B} bruts l'any ${a}, et queden <b>${neto} nets</b>: ${n12} al mes en 12 pagues o ${n14} en 14 pagues.`,
      (B, a, neto, n12, n14, EJ) => `${B} bruts anuals es queden en <b>${neto} nets</b> ${a} el ${EJ}. Al mes són ${n14} si cobres 14 pagues i ${n12} si en cobres 12.`
    ],
    equivale: eq => ` Equival a ${eq.join(" o a ")}.`,
    brutoMes12: m => `${m} bruts al mes en 12 pagues`, brutoMes14: m => `${m} bruts al mes en 14 pagues`,
    kpiNeto: "Net anual", kpi12: "Al mes, 12 pagues", kpi14: "Al mes, 14 pagues",
    supuesto: (edad, EJ) => `Persona soltera, sense fills, de ${edad} anys (menor de 65), amb contracte indefinit i sense altres rendes, a l'exercici ${EJ}. El net és el que queda després de la declaració de la renda, no la retenció de la nòmina.`,
    lecturaTitulo: "Què diu aquesta xifra",
    lectura: {
      igualTodos: (B, cero) => `Amb ${B} bruts el net és el mateix als 19 territoris${cero ? ": la quota de l'IRPF surt a zero a tots i només es paga Seguretat Social" : ""}.`,
      primero: (B, a, dif) => `Amb ${B} bruts, a cap territori queda més net que ${a}: ${dif} l'any per sobre de la mitjana dels 19.`,
      ultimo: (B, a, dif) => `Amb ${B} bruts, a cap territori queda menys net que ${a}: ${dif} l'any per sota de la mitjana dels 19.`,
      alto: (B, a, puesto, dif) => `${B} bruts rendeixen més ${a} que a gairebé qualsevol altre lloc: lloc ${puesto} de 19, ${dif} l'any per sobre de la mitjana.`,
      bajo: (a, puesto, dif) => `${a[0].toUpperCase() + a.slice(1)} és entre els territoris on aquest sou deixa menys net (lloc ${puesto} de 19): ${dif} l'any per sota de la mitjana.`,
      medio: (a, puesto, txt) => `${a[0].toUpperCase() + a.slice(1)} queda a la zona mitjana amb aquest sou (lloc ${puesto} de 19), ${txt}.`,
      casiMedia: "pràcticament a la mitjana", porEncima: d => `${d} per sobre de la mitjana`, porDebajo: d => `${d} per sota de la mitjana`,
      mil: (neto, mitad) => `D'una pujada de 1.000 € bruts te'n quedarien ${neto}${mitad === 2 ? ": més de la meitat se n'aniria en IRPF i cotitzacions" : mitad === 1 ? ": gairebé la meitat se n'aniria en IRPF i cotitzacions" : ""}.`,
      hijos: dif => `Amb dos fills i sense parella, el net puja ${dif} l'any.`
    },
    // del bruto al neto
    brutoNetoTitulo: "Del brut al net", brutoAnual: "Sou brut anual",
    ss: { contingencias_comunes: "Contingències comunes", desempleo: "Atur", formacion_profesional: "Formació professional", mei: "Mecanisme d'equitat intergeneracional", solidaridad: "Cotització addicional de solidaritat" },
    ssTotal: "Seguretat Social", irpfAnio: "IRPF de l'any", tipoMedioBruto: "tipus mitjà sobre el brut", netoAnualFila: "Sou net anual",
    cargaTexto: (tot, marg, margIrpf) => `Entre IRPF i Seguretat Social se'n va el ${tot} del brut. De cada 100 € més de sou, ${marg} se n'anirien en impostos i cotitzacions (${margIrpf} d'IRPF): és el teu tipus marginal.`,
    topeSs: (mes, max) => ` El teu sou mensual prorratejat (${mes}) supera la base màxima de cotització (${max} al mes): per sobre només es paga la cotització de solidaritat.`,
    notaSs: n => `Seguretat Social del treballador: ${n}.`,
    // ranking
    frenteTitulo: a => `${C1(a)} davant dels altres 18 territoris`,
    compPrimero: (a, dif, segundo) => `${C1(a)} és el territori on més net queda amb aquest sou: ${dif} l'any més que ${segundo}, el segon.`,
    compUltimo: (a, dif, primero) => `${C1(a)} és, amb aquest sou, el territori on menys net queda: ${dif} l'any menys que ${primero}.`,
    compMedio: (a, puesto, primero, dMejor, ultimo, dPeor) => `${C1(a)} queda al lloc ${puesto} de 19 (de més a menys net). El primer és ${primero}, que deixa ${dMejor} més l'any; l'últim, ${ultimo}, ${dPeor} menys.`,
    frenteMedia: { igual: "pràcticament el mateix que la mitjana dels 19 territoris", mas: d => `${d} més que la mitjana dels 19 territoris`, menos: d => `${d} menys que la mitjana dels 19 territoris` },
    sonFrase: f => `Són ${f}.`,
    regimenComun: a => `${C1(a)}: l'IRPF suma l'escala estatal i l'autonòmica, que és la que canvia d'una comunitat a una altra.`,
    thRanking: { puesto: "Lloc", territorio: "Territori", neto: "Net anual", frente: c => `Davant de ${c}`, tipo: "Tipus mitjà sobre el brut" },
    tablaCompleta: (B, href) => `Taula completa: <a href="${href}" lang="es">${B} als 19 territoris</a> (en castellà).`,
    // familia
    famTitulo: (B, a) => `${B} ${a} amb fills o amb parella a càrrec`,
    famCasos: (e1, e2) => [
      "Sense fills ni parella (el cas d'aquesta pàgina)", `Sense parella, amb un fill de ${e1} anys`, `Sense parella, amb dos fills de ${e1} i ${e2} anys`,
      "Casat o casada, amb el cònjuge sense ingressos", `Casat o casada, cònjuge sense ingressos i dos fills de ${e1} i ${e2} anys`],
    modo: { conjunta: "declaració conjunta", individual: "declaració individual" },
    famCols: ["Situació", "IRPF de l'any", "Net anual", "Al mes (14 pagues)", "Davant de sense fills"],
    famTexto: (a, B, e1, e2, reb, rebTxt, rebMes, rebUn, cero) => reb > 0
      ? `${a[0].toUpperCase() + a.slice(1)}, amb ${B} bruts, criar sol o sola dos fills de ${e1} i ${e2} anys rebaixa l'IRPF de l'any en ${rebTxt} (${rebMes} al mes)${cero ? ", fins a deixar-lo a zero" : ""}; amb un, en ${rebUn}.`
      : `${a[0].toUpperCase() + a.slice(1)}, amb ${B} bruts, els fills no rebaixen l'IRPF: la quota ja és tan baixa que el mínim per descendents no té de on restar.`,
    famPie: ss => `Mateix sou brut, mateixa Seguretat Social (${ss}); només canvia la família. Sense parella, el motor aplica la reducció de les famílies monoparentals; amb cònjuge, tria la declaració individual o la conjunta, la que surti millor.`,
    // 1.000 euros más y tramo
    cambiaTitulo: a => `Si el sou canvia ${a}`,
    salto: (a, x0, x1, db, dn, per100) => `${a}, passar de ${x0} a ${x1} bruts (${db} més) puja el net en ${dn} l'any: te'n quedes ${per100} de cada 100 € de la pujada`,
    mil: (a, B1000, neto, irpf, ss) => `Amb 1.000 € bruts més l'any (${B1000}), ${a} el net puja ${neto}: ${irpf === "0 €" ? `l'IRPF continua a zero i només es paga Seguretat Social (${ss})` : `l'IRPF se'n du ${irpf} i la Seguretat Social ${ss}`}.`,
    tramoCero: (B, a) => `Amb ${B} bruts ${a} la quota de l'IRPF de l'any surt a zero: només es paga Seguretat Social.`,
    tramoPeq: irpf => `Amb aquest sou l'IRPF de l'any és petit (${irpf}) i un euro més no el canvia: el teu tipus marginal d'IRPF és 0.`,
    tramoMarg: (marg, medio) => `El teu últim euro tributa a l'IRPF al ${marg}, davant d'un tipus mitjà sobre el brut del ${medio}: el tipus marginal només s'aplica al que excedeix del tram anterior, no a tot el sou.`,
    ventCols: ["Brut anual", "Net anual", "Al mes (14 pagues)", "IRPF", "Marginal IRPF"],
    // faq
    faqTitulo: "Preguntes freqüents",
    faq: {
      q1: (B, a) => `Quant són ${B} bruts en nets al mes ${a}?`,
      a1: (EJ, n12, n14, neto) => `L'exercici ${EJ}, uns ${n12} al mes en 12 pagues o ${n14} en 14 pagues (${neto} nets l'any), per a una persona soltera, sense fills i amb contracte indefinit.`,
      q2: (B, a) => `Quant IRPF es paga amb ${B} ${a}?`,
      a2: (irpf, medio, ss, tot) => `${irpf} l'any, un tipus mitjà del ${medio} sobre el brut. Amb la Seguretat Social (${ss}), el total és el ${tot}.`,
      q3: "Coincideix amb el que veuré a la nòmina?",
      a3: "No exactament: la nòmina aplica una retenció a compte, que pot ser una mica més gran o més petita. La diferència es regularitza a la declaració de la renda; aquest net és el que queda després.",
      q4: "I si tinc fills o un contracte temporal?",
      a4: (reb, B, a, e1, e2, n1, n2, npar) => reb
        ? `Sí que canvia. Amb ${B} bruts ${a} i sense parella, amb un fill de ${e1} anys el net anual és ${n1} i amb dos (${e1} i ${e2} anys), ${n2}. Casat o casada amb el cònjuge sense ingressos, ${npar}. Amb un contracte temporal es cotitza una mica més per atur; la calculadora de sou net ho calcula amb la teva situació.`
        : `Amb ${B} bruts ${a} els fills gairebé no canvien l'IRPF, que ja és molt baix. Amb un contracte temporal es cotitza una mica més per atur; la calculadora de sou net ho calcula amb la teva situació.`
    },
    // enlaces
    calcSueldo: "Calcula el teu sou net amb fills, edat o contracte temporal", calcCompleta: a => `Calculadora completa de l'IRPF ${a}`, enCastellano: "(en castellà)",
    otrosSueldos: a => `Altres sous ${a}`,
    enlaceIrpf: a => `IRPF ${a}`,
    nacional: B => `${B} als 19 territoris`,
    // --- IRPF por territorio
    h1Irpf: (a, ej) => `IRPF i renda ${a} ${ej}: trams, tipus i comparativa`,
    titleIrpf: (corto, ej, tMin, tMax) => `IRPF ${corto} ${ej}: trams del ${tMin} al ${tMax}`,
    descIrpf: (corto, ej, tMin, tMax, cuota, media, n) => `IRPF a ${corto} ${ej}: trams del ${tMin} al ${tMax}. Amb 30.000 € pagues ${cuota}; la mitjana dels ${n} és ${media}. Tipus i comparativa.`,
    resumenIrpf: (a, ej, tMin, tMax, desde, cuota, medio, puesto, media, n) => `${a[0].toUpperCase() + a.slice(1)} l'IRPF de ${ej} va del <b>${tMin}</b> al <b>${tMax}</b> (escala estatal i autonòmica sumades); el tipus màxim s'aplica des de ${desde} de base liquidable. Amb 30.000 € bruts l'any, una persona sense fills paga <b>${cuota}</b> d'IRPF (tipus mitjà sobre el sou brut del ${medio}), el lloc ${puesto} de 19. La mitjana dels ${n} territoris és de ${media}.`,
    entradillaIrpf: (a) => `${a[0].toUpperCase() + a.slice(1)} tributa en règim comú: l'Estat fixa l'escala general i la comunitat autònoma fixa la seva pròpia escala autonòmica, que se suma a l'estatal. La taula següent ja les combina.`,
    tablaTramosTitulo: (a, ej) => `Taula de trams de l'IRPF ${a} ${ej} (estatal + autonòmic)`,
    tramoCab: "Tram de la base liquidable general", tipoCab: "Tipus marginal",
    tramoHasta: x => `Fins a ${x}`, tramoDesde: x => `Des de ${x}`, tramoDe: (x, y) => `De ${x} a ${y}`,
    fuente: (norma, fuente) => `Norma: ${norma}.${fuente ? ` Font: ${fuente}.` : ""}`,
    minimoTitulo: "Mínim personal",
    minimoTexto: (m, propio, de) => `El mínim del contribuent (menor de 65 anys, sense fills ni ascendents a càrrec) és de <b>${m}</b>${propio ? `, un import propi ${de}` : ", el mateix que fixa l'Estat (art. 57 LIRPF)"}. Puja si tens fills, ascendents a càrrec o discapacitat.`,
    mediaTitulo: (a, n) => `IRPF ${a} davant de la mitjana dels ${n} territoris`,
    mediaKpi: { terr: c => `${c}, 30.000 €`, media: n => `Mitjana dels ${n}`, dif: "Diferència l'any" },
    mediaTexto: (a, cuota, frente, n, media, medio, medioMedia, puesto, primero, cPrimero, ultimo, cUltimo) => `Amb 30.000 € bruts l'any, ${a} es paguen <b>${cuota}</b> d'IRPF: ${frente} dels ${n} territoris fiscals (${media}). El tipus mitjà sobre el sou brut és del ${medio}, davant del ${medioMedia} de mitjana. Ocupa el lloc ${puesto} de ${n}, de més barat a més car: el més barat és ${primero} (${cPrimero}) i el més car, ${ultimo} (${cUltimo}).`,
    frenteIrpf: { igual: "el mateix que la mitjana", menos: d => `${d} menys que la mitjana`, mas: d => `${d} més que la mitjana` },
    compTitulo: a => `Com queda ${a} davant dels altres 18 territoris?`,
    compCols: ["Sou brut", "Lloc (de més barat a més car)", "Quota líquida", "Tipus mitjà sobre el brut", "Acció"],
    puestoDe: p => `${p} de 19`, ver19: "Veure els 19",
    supuestoRef: s => `Cas de referència: ${s}`,
    supuestoComp: "Una persona declarant, 40 anys, un únic rendiment del treball de 12 pagues, sense cònjuge ni fills, sense habitatge ni deduccions autonòmiques. Cotització a la Seguretat Social del treballador segons l'ordre de cotització de l'exercici (contracte indefinit, amb la base màxima i la cotització de solidaritat). No és una liquidació oficial ni té en compte la teva situació real.",
    dedTitulo: a => `Deduccions autonòmiques ${a}`,
    dedTexto: (el, ej) => `A més de la seva escala, ${el} aprova deduccions pròpies que es resten de la part autonòmica de la quota. La calculadora les aplica quan indiques la teva situació familiar i les teves despeses. Llista de deduccions autonòmiques en la renda ${ej}, amb les seves quanties:`,
    dedEnlace: "Deduccions autonòmiques", dedLlista: "(en castellà)",
    netoTitulo: a => `Sou net ${a}`,
    netoTexto: EJ => `El que queda del sou brut després de l'IRPF i la Seguretat Social, en 12 i 14 pagues (exercici ${EJ}):`,
    netoAncla: [(a, b) => `Sou net de ${b} ${a}`, (a, b) => `${b} bruts en nets ${a}`, (a, b) => `Quant es cobra amb ${b} ${a}`, (a, b) => `Nòmina neta amb ${b} ${a}`, (a, b) => `${b} bruts l'any ${a}: net al mes`],
    faqIrpf: {
      q1: (a, ej) => `Quins són els trams de l'IRPF ${a} el ${ej}?`,
      a1: (n, tMin, tMax, desde) => `${n} trams, del ${tMin} al ${tMax}, ja sumades l'escala estatal i l'autonòmica. El tipus màxim s'aplica a la base liquidable general que passa de ${desde}.`,
      q2: a => `Quant IRPF es paga amb 30.000 € ${a}?`,
      a2: (cuota, medio, puesto) => `${cuota} l'any (tipus mitjà sobre el sou brut del ${medio}) per a una persona de 40 anys, sense fills i amb un sol pagador. És el lloc ${puesto} de 19 territoris, de més barat a més car.`,
      q3: a => `Qui fixa l'IRPF ${a}?`,
      a3: (el, El) => `L'Estat fixa l'escala estatal i ${el} la seva escala autonòmica, que se suma a l'estatal. ${El} també aprova les seves pròpies deduccions autonòmiques.`,
      q4: a => `Com es fa la declaració de la renda ${a}?`,
      a4: de => `Com en tot el règim comú, es presenta davant l'Agència Tributària (AEAT). La declaració aplica l'escala estatal, l'escala autonòmica ${de} i, si compleixes els requisits, les seves deduccions autonòmiques.`
    },
    botonCalc: a => `Calcula el teu cas real ${a}`, botonComp: "Compara'l amb els altres 18 territoris"
  },

  gl: {
    sueldoNeto: "Soldo neto", irpfPorTerritorio: "IRPF por territorio", inicio: "Inicio",
    brutos: b => `${b} brutos`, ejercicio: "exercicio",
    h1Sueldo: (B, a, EJ) => `Soldo neto de ${B} brutos ${a} (${EJ})`,
    titleSueldo: (B, aCurt, EJ, mes) => `Soldo neto ${B} ${aCurt} (${EJ}): ${mes}/mes`,
    descSueldo: (B, a, neto, n12, n14, EJ) => `${B} brutos ${a} son ${neto} netos ao ano en ${EJ}: ${n12} ao mes en 12 pagas ou ${n14} en 14. Desglose de IRPF e Seguridade Social e comparación cos 19 territorios.`,
    intro: [
      (B, a, neto, n12, n14, EJ) => `Cun soldo de ${B} brutos ao ano ${a}, quedan <b>${neto} netos</b>: ${n12} ao mes en 12 pagas ou ${n14} en 14 pagas.`,
      (B, a, neto, n12, n14, EJ) => `${B} brutos anuais quedan en <b>${neto} netos</b> ${a} en ${EJ}. Ao mes son ${n14} se cobras 14 pagas e ${n12} se cobras 12.`
    ],
    equivale: eq => ` Equivale a ${eq.join(" ou a ")}.`,
    brutoMes12: m => `${m} brutos ao mes en 12 pagas`, brutoMes14: m => `${m} brutos ao mes en 14 pagas`,
    kpiNeto: "Neto anual", kpi12: "Ao mes, 12 pagas", kpi14: "Ao mes, 14 pagas",
    supuesto: (edad, EJ) => `Persoa solteira, sen fillos, de ${edad} anos (menor de 65), con contrato indefinido e sen outras rendas, no exercicio ${EJ}. O neto é o que queda despois da declaración da renda, non a retención da nómina.`,
    lecturaTitulo: "O que di esta cifra",
    lectura: {
      igualTodos: (B, cero) => `Con ${B} brutos o neto é o mesmo nos 19 territorios${cero ? ": a cota do IRPF sae a cero en todos e só se paga Seguridade Social" : ""}.`,
      primero: (B, a, dif) => `Con ${B} brutos, en ningún territorio queda máis neto que ${a}: ${dif} ao ano por riba da media dos 19.`,
      ultimo: (B, a, dif) => `Con ${B} brutos, en ningún territorio queda menos neto que ${a}: ${dif} ao ano por debaixo da media dos 19.`,
      alto: (B, a, puesto, dif) => `${B} brutos rinden máis ${a} que en case calquera outro sitio: posto ${puesto} de 19, ${dif} ao ano por riba da media.`,
      bajo: (a, puesto, dif) => `${a[0].toUpperCase() + a.slice(1)} está entre os territorios onde menos neto deixa este soldo (posto ${puesto} de 19): ${dif} ao ano por debaixo da media.`,
      medio: (a, puesto, txt) => `${a[0].toUpperCase() + a.slice(1)} queda na zona media con este soldo (posto ${puesto} de 19), ${txt}.`,
      casiMedia: "practicamente na media", porEncima: d => `${d} por riba da media`, porDebajo: d => `${d} por debaixo da media`,
      mil: (neto, mitad) => `Dunha subida de 1.000 € brutos quedaríanche ${neto}${mitad === 2 ? ": máis da metade iríase en IRPF e cotizacións" : mitad === 1 ? ": case a metade iríase en IRPF e cotizacións" : ""}.`,
      hijos: dif => `Con dous fillos e sen parella, o neto sobe ${dif} ao ano.`
    },
    brutoNetoTitulo: "Do bruto ao neto", brutoAnual: "Soldo bruto anual",
    ss: { contingencias_comunes: "Continxencias comúns", desempleo: "Desemprego", formacion_profesional: "Formación profesional", mei: "Mecanismo de equidade intergeneracional", solidaridad: "Cotización adicional de solidariedade" },
    ssTotal: "Seguridade Social", irpfAnio: "IRPF do ano", tipoMedioBruto: "tipo medio sobre o bruto", netoAnualFila: "Soldo neto anual",
    cargaTexto: (tot, marg, margIrpf) => `Entre IRPF e Seguridade Social vaise o ${tot} do bruto. De cada 100 € máis de soldo, ${marg} irían en impostos e cotizacións (${margIrpf} de IRPF): é o teu tipo marxinal.`,
    topeSs: (mes, max) => ` O teu soldo mensual prorrateado (${mes}) supera a base máxima de cotización (${max} ao mes): por riba só se paga a cotización de solidariedade.`,
    notaSs: n => `Seguridade Social do traballador: ${n}.`,
    frenteTitulo: a => `${C1(a)} fronte aos outros 18 territorios`,
    compPrimero: (a, dif, segundo) => `${C1(a)} é o territorio onde máis neto queda con este soldo: ${dif} ao ano máis que ${segundo}, o segundo.`,
    compUltimo: (a, dif, primero) => `${C1(a)} é, con este soldo, o territorio onde menos neto queda: ${dif} ao ano menos que ${primero}.`,
    compMedio: (a, puesto, primero, dMejor, ultimo, dPeor) => `${C1(a)} queda no posto ${puesto} de 19 (de máis a menos neto). O primeiro é ${primero}, que deixa ${dMejor} máis ao ano; o último, ${ultimo}, ${dPeor} menos.`,
    frenteMedia: { igual: "practicamente o mesmo que a media dos 19 territorios", mas: d => `${d} máis que a media dos 19 territorios`, menos: d => `${d} menos que a media dos 19 territorios` },
    sonFrase: f => `Son ${f}.`,
    regimenComun: a => `${C1(a)}: o IRPF suma a escala estatal e a autonómica, que é a que cambia dunha comunidade a outra.`,
    thRanking: { puesto: "Posto", territorio: "Territorio", neto: "Neto anual", frente: c => `Fronte a ${c}`, tipo: "Tipo medio sobre o bruto" },
    tablaCompleta: (B, href) => `Táboa completa: <a href="${href}" lang="es">${B} nos 19 territorios</a> (en castelán).`,
    famTitulo: (B, a) => `${B} ${a} con fillos ou con parella a cargo`,
    famCasos: (e1, e2) => [
      "Sen fillos nin parella (o caso desta páxina)", `Sen parella, cun fillo de ${e1} anos`, `Sen parella, con dous fillos de ${e1} e ${e2} anos`,
      "Casado ou casada, co cónxuxe sen ingresos", `Casado ou casada, cónxuxe sen ingresos e dous fillos de ${e1} e ${e2} anos`],
    modo: { conjunta: "declaración conxunta", individual: "declaración individual" },
    famCols: ["Situación", "IRPF do ano", "Neto anual", "Ao mes (14 pagas)", "Fronte a sen fillos"],
    famTexto: (a, B, e1, e2, reb, rebTxt, rebMes, rebUn, cero) => reb > 0
      ? `${a[0].toUpperCase() + a.slice(1)}, con ${B} brutos, criar só ou soa a dous fillos de ${e1} e ${e2} anos reduce o IRPF do ano en ${rebTxt} (${rebMes} ao mes)${cero ? ", ata deixalo en cero" : ""}; cun, en ${rebUn}.`
      : `${a[0].toUpperCase() + a.slice(1)}, con ${B} brutos, os fillos non reducen o IRPF: a cota xa é tan baixa que o mínimo por descendentes non ten de onde restar.`,
    famPie: ss => `Mesmo soldo bruto, mesma Seguridade Social (${ss}); só cambia a familia. Sen parella, o motor aplica a redución das familias monoparentais; con cónxuxe, escolle a declaración individual ou a conxunta, a que saia mellor.`,
    cambiaTitulo: a => `Se o soldo cambia ${a}`,
    salto: (a, x0, x1, db, dn, per100) => `${a}, pasar de ${x0} a ${x1} brutos (${db} máis) sobe o neto en ${dn} ao ano: quedas con ${per100} de cada 100 € da subida`,
    mil: (a, B1000, neto, irpf, ss) => `Con 1.000 € brutos máis ao ano (${B1000}), ${a} o neto sobe ${neto}: ${irpf === "0 €" ? `o IRPF segue a cero e só se paga Seguridade Social (${ss})` : `o IRPF lévase ${irpf} e a Seguridade Social ${ss}`}.`,
    tramoCero: (B, a) => `Con ${B} brutos ${a} a cota do IRPF do ano sae a cero: só se paga Seguridade Social.`,
    tramoPeq: irpf => `Con este soldo o IRPF do ano é pequeno (${irpf}) e un euro máis non o cambia: o teu tipo marxinal de IRPF é 0.`,
    tramoMarg: (marg, medio) => `O teu último euro tributa no IRPF ao ${marg}, fronte a un tipo medio sobre o bruto do ${medio}: o tipo marxinal só se aplica ao que excede do tramo anterior, non a todo o soldo.`,
    ventCols: ["Bruto anual", "Neto anual", "Ao mes (14 pagas)", "IRPF", "Marxinal IRPF"],
    faqTitulo: "Preguntas frecuentes",
    faq: {
      q1: (B, a) => `Canto son ${B} brutos en netos ao mes ${a}?`,
      a1: (EJ, n12, n14, neto) => `En ${EJ}, uns ${n12} ao mes en 12 pagas ou ${n14} en 14 pagas (${neto} netos ao ano), para unha persoa solteira, sen fillos e con contrato indefinido.`,
      q2: (B, a) => `Canto IRPF se paga con ${B} ${a}?`,
      a2: (irpf, medio, ss, tot) => `${irpf} ao ano, un tipo medio do ${medio} sobre o bruto. Coa Seguridade Social (${ss}), o total é o ${tot}.`,
      q3: "Coincide co que verei na nómina?",
      a3: "Non exactamente: a nómina aplica unha retención a conta, que pode ser algo maior ou menor. A diferenza regularízase na declaración da renda; este neto é o que queda despois dela.",
      q4: "E se teño fillos ou un contrato temporal?",
      a4: (reb, B, a, e1, e2, n1, n2, npar) => reb
        ? `Si cambia. Con ${B} brutos ${a} e sen parella, cun fillo de ${e1} anos o neto anual é ${n1} e con dous (${e1} e ${e2} anos), ${n2}. Casado ou casada co cónxuxe sen ingresos, ${npar}. Cun contrato temporal cotízase algo máis por desemprego; a calculadora de soldo neto calcúlao coa túa situación.`
        : `Con ${B} brutos ${a} os fillos apenas cambian o IRPF, que xa é moi baixo. Cun contrato temporal cotízase algo máis por desemprego; a calculadora de soldo neto calcúlao coa túa situación.`
    },
    calcSueldo: "Calcula o teu soldo neto con fillos, idade ou contrato temporal", calcCompleta: a => `Calculadora completa do IRPF ${a}`, enCastellano: "(en castelán)",
    otrosSueldos: a => `Outros soldos ${a}`,
    enlaceIrpf: a => `IRPF ${a}`,
    nacional: B => `${B} nos 19 territorios`,
    h1Irpf: (a, ej) => `IRPF e renda ${a} ${ej}: tramos, tipos e comparativa`,
    titleIrpf: (corto, ej, tMin, tMax) => `IRPF ${corto} ${ej}: tramos do ${tMin} ao ${tMax}`,
    descIrpf: (corto, ej, tMin, tMax, cuota, media, n) => `IRPF en ${corto} ${ej}: tramos do ${tMin} ao ${tMax}. Con 30.000 € pagas ${cuota}; a media dos ${n} é ${media}. Tipos e comparativa.`,
    resumenIrpf: (a, ej, tMin, tMax, desde, cuota, medio, puesto, media, n) => `${a[0].toUpperCase() + a.slice(1)} o IRPF de ${ej} vai do <b>${tMin}</b> ao <b>${tMax}</b> (escala estatal e autonómica sumadas); o tipo máximo aplícase desde ${desde} de base liquidable. Con 30.000 € brutos ao ano, unha persoa sen fillos paga <b>${cuota}</b> de IRPF (tipo medio sobre o soldo bruto do ${medio}), o posto ${puesto} de 19. A media dos ${n} territorios é de ${media}.`,
    entradillaIrpf: a => `${a[0].toUpperCase() + a.slice(1)} tributa en réxime común: o Estado fixa a escala xeral e a comunidade autónoma fixa a súa propia escala autonómica, que se suma á estatal. A táboa seguinte xa as combina.`,
    tablaTramosTitulo: (a, ej) => `Táboa de tramos do IRPF ${a} ${ej} (estatal + autonómico)`,
    tramoCab: "Tramo da base liquidable xeral", tipoCab: "Tipo marxinal",
    tramoHasta: x => `Ata ${x}`, tramoDesde: x => `Desde ${x}`, tramoDe: (x, y) => `De ${x} a ${y}`,
    fuente: (norma, fuente) => `Norma: ${norma}.${fuente ? ` Fonte: ${fuente}.` : ""}`,
    minimoTitulo: "Mínimo persoal",
    minimoTexto: (m, propio, de) => `O mínimo do contribuínte (menor de 65 anos, sen fillos nin ascendentes a cargo) é de <b>${m}</b>${propio ? `, un importe propio ${de}` : ", o mesmo que fixa o Estado (art. 57 LIRPF)"}. Sobe se tes fillos, ascendentes a cargo ou discapacidade.`,
    mediaTitulo: (a, n) => `IRPF ${a} fronte á media dos ${n} territorios`,
    mediaKpi: { terr: c => `${c}, 30.000 €`, media: n => `Media dos ${n}`, dif: "Diferenza ao ano" },
    mediaTexto: (a, cuota, frente, n, media, medio, medioMedia, puesto, primero, cPrimero, ultimo, cUltimo) => `Con 30.000 € brutos ao ano, ${a} pagan <b>${cuota}</b> de IRPF: ${frente} dos ${n} territorios fiscais (${media}). O tipo medio sobre o soldo bruto é do ${medio}, fronte ao ${medioMedia} de media. Ocupa o posto ${puesto} de ${n}, de máis barato a máis caro: o máis barato é ${primero} (${cPrimero}) e o máis caro, ${ultimo} (${cUltimo}).`,
    frenteIrpf: { igual: "o mesmo que a media", menos: d => `${d} menos que a media`, mas: d => `${d} máis que a media` },
    compTitulo: a => `Como queda ${a} fronte aos outros 18 territorios?`,
    compCols: ["Soldo bruto", "Posto (de máis barato a máis caro)", "Cota líquida", "Tipo medio sobre o bruto", "Acción"],
    puestoDe: p => `${p} de 19`, ver19: "Ver os 19",
    supuestoRef: s => `Caso de referencia: ${s}`,
    supuestoComp: "Unha persoa declarante, 40 anos, un único rendemento do traballo de 12 pagas, sen cónxuxe nin fillos, sen vivenda nin deducións autonómicas. Cotización á Seguridade Social do traballador segundo a orde de cotización do exercicio (contrato indefinido, coa base máxima e a cotización de solidariedade). Non é unha liquidación oficial nin ten en conta a túa situación real.",
    dedTitulo: a => `Deducións autonómicas ${a}`,
    dedTexto: (el, ej) => `Ademais da súa escala, ${el} aproba deducións propias que se restan da parte autonómica da cota. A calculadora aplícaas cando indicas a túa situación familiar e os teus gastos. Lista de deducións autonómicas na renda ${ej}, coas súas contías:`,
    dedEnlace: "Deducións autonómicas", dedLlista: "(en castelán)",
    netoTitulo: a => `Soldo neto ${a}`,
    netoTexto: EJ => `O que queda do soldo bruto despois do IRPF e a Seguridade Social, en 12 e 14 pagas (exercicio ${EJ}):`,
    netoAncla: [(a, b) => `Soldo neto de ${b} ${a}`, (a, b) => `${b} brutos en netos ${a}`, (a, b) => `Canto se cobra con ${b} ${a}`, (a, b) => `Nómina neta con ${b} ${a}`, (a, b) => `${b} brutos ao ano ${a}: neto ao mes`],
    faqIrpf: {
      q1: (a, ej) => `Cales son os tramos do IRPF ${a} en ${ej}?`,
      a1: (n, tMin, tMax, desde) => `${n} tramos, do ${tMin} ao ${tMax}, xa sumadas a escala estatal e a autonómica. O tipo máximo aplícase á base liquidable xeral que pasa de ${desde}.`,
      q2: a => `Canto IRPF se paga con 30.000 € ${a}?`,
      a2: (cuota, medio, puesto) => `${cuota} ao ano (tipo medio sobre o soldo bruto do ${medio}) para unha persoa de 40 anos, sen fillos e cun só pagador. É o posto ${puesto} de 19 territorios, de máis barato a máis caro.`,
      q3: a => `Quen fixa o IRPF ${a}?`,
      a3: (el, El) => `O Estado fixa a escala estatal e ${el} a súa escala autonómica, que se suma á estatal. ${El} tamén aproba as súas propias deducións autonómicas.`,
      q4: a => `Como se fai a declaración da renda ${a}?`,
      a4: de => `Como en todo o réxime común, preséntase ante a Axencia Tributaria (AEAT). A declaración aplica a escala estatal, a escala autonómica ${de} e, se cumpres os requisitos, as súas deducións autonómicas.`
    },
    botonCalc: a => `Calcula o teu caso real ${a}`, botonComp: "Compáraos cos outros 18 territorios"
  }
};
