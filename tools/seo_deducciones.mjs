// =============================================================================
// Páginas de deducciones por territorio: /irpf/<territorio>/deducciones/
//
// Los datos salen de web/datos/seo_deducciones.json (Rscript tools/generar_datos_seo.R),
// que ya solo trae lo `confirmado`, con fuente primaria y con todos sus supuestos
// confirmados. Aquí se redacta cada supuesto a partir de las claves del DSL de
// params/2025/autonomico.yaml (ver R/06_deducciones.R). Si un supuesto trae una clave que
// este fichero no sabe explicar, la deducción entera no se publica (y se avisa por consola):
// mejor no publicarla que explicarla a medias.
// =============================================================================
import {
  SLUG, HERRAMIENTA, esc, miles, eurosExactos, pctTipo, urlBoe, enlacesBoe,
  layout, jsonLdMigas, jsonLdArticulo, jsonLdFaq, bloqueFaq, migasHtml, NOMBRE_CORTO, MAX_TITULO, MAX_DESCRIPCION, respuestaDirecta, tituloQueQuepa
} from "./seo_comun.mjs";
import { paramsDe, ejemplos, htmlEjemplos, ejemploFamiliar, htmlEjemploFamiliar, tipoDe, conArticulo, conDe, conEn } from "./seo_deduccion_ficha.mjs";
export { conArticulo, conDe, conEn };

const eur = eurosExactos;

export const CAMPO = {
  alquiler_vivienda_pagos: "las cantidades pagadas por el alquiler de la vivienda habitual",
  cuotas_ss_empleada_hogar: "las cotizaciones a la Seguridad Social de la persona empleada del hogar que paga el contribuyente",
  gastos_deporte: "los gastos en ejercicio físico y práctica deportiva",
  intereses_hipoteca_vivienda_habitual: "los intereses pagados en el año por el préstamo hipotecario para la adquisición de la vivienda habitual",
  intereses_prestamo_estudios: "los intereses pagados en el año por préstamos de entidades de crédito para cursar estudios de Grado, Máster o Doctorado, propios, del cónyuge o de los descendientes que dan derecho al mínimo",
  matricula_estudios_joven: "la matrícula de un curso completo de Grado universitario oficial o de un ciclo formativo de grado superior",
  exceso_intereses_hipoteca_euribor: "lo pagado de más en el año en intereses de la hipoteca de la vivienda habitual (a tipo variable, anterior al año y de una vivienda de hasta 390.000 €) respecto de los que habrían salido, mes a mes, con el euríbor de diciembre de 2022",
  donativos_fundaciones_madrid: "las cantidades donadas a fundaciones y a clubes deportivos elementales y básicos inscritos en los registros de la Comunidad de Madrid",
  gastos_arrendador_vivienda: "los gastos de conservación y reparación, formalización del contrato, seguros de daños e impagos y certificado energético de las viviendas que se alquilan",
  precio_adquisicion_vivienda_nacimiento: "lo que costó, con gastos e impuestos, la vivienda habitual (el 10 % repartido en diez años), comprada desde 2023 en los tres años siguientes al nacimiento o la adopción de un hijo",
  precio_adquisicion_vivienda_despoblacion: "lo que costó, con gastos e impuestos, la vivienda habitual (el 10 % repartido en diez años), comprada desde 2024, con menos de 35 años, en un municipio de menos de 2.500 habitantes",
  inversion_nueva_creacion_md: "las cantidades invertidas en la constitución o ampliación de capital de sociedades anónimas o limitadas nuevas o de reciente creación con domicilio en la Comunidad de Madrid",
  inversion_laborales_cooperativas_md: "las cantidades invertidas en la constitución o ampliación de capital de sociedades laborales y cooperativas",
  inversion_universidades_md: "las cantidades invertidas en sociedades creadas o participadas por universidades o centros de investigación",
  inversion_mab: "las cantidades invertidas en ampliaciones de capital u ofertas públicas del segmento de empresas en expansión del Mercado Alternativo Bursátil",
  inversion_nuevo_residente_md: "lo invertido en valores por quien traslada su residencia a la Comunidad de Madrid sin haber residido en España los cinco años anteriores, mantenidos seis años",
  gastos_veterinarios: "los gastos veterinarios obligatorios (vacunas, desparasitación, tratamientos obligatorios y esterilización preceptiva) de animales de compañía adquiridos desde 2025 o de perros de asistencia",
  gastos_cuidado_hijos: "las cantidades pagadas por el cuidado de los hijos (persona empleada del hogar o escuela infantil)",
  gastos_libros_texto: "la compra de libros de texto y material escolar",
  gastos_idiomas_informatica: "las clases extraescolares de idiomas e informática",
  gastos_escolaridad: "los gastos de escolaridad",
  gastos_idiomas: "la enseñanza de idiomas",
  gastos_vestuario_escolar: "el vestuario de uso exclusivo escolar",
  rehabilitacion_vivienda_pagos: "las cantidades pagadas por la rehabilitación de la vivienda habitual",
  donativos_lengua_catalana: "los donativos a entidades que fomentan el uso de la lengua catalana o de la occitana",
  donativos_investigacion: "los donativos a entidades que fomentan la investigación científica y la innovación tecnológica",
  inversion_angel_inversor: "las cantidades invertidas en la constitución o ampliación de capital de sociedades nuevas o de reciente creación con domicilio en Cataluña",
  inversion_angel_inversor_universidades: "las cantidades invertidas en sociedades nuevas creadas o participadas por universidades o centros de investigación",
  inversion_cooperativas_cat: "las aportaciones de capital a cooperativas agrarias o de vivienda",
  gastos_abonos_culturales: "la compra de abonos culturales de empresas o instituciones adheridas al convenio del Abono Cultural Valenciano",
  gastos_guarderia: "los gastos de custodia en guarderías o centros de educación infantil autorizados",
  gastos_estudios_no_superiores: "los gastos de estudios no superiores (libros de texto, material didáctico, transporte, uniforme y comedor escolar)"
};
// circunstancia personal de las deducciones `fija_por_persona_flag`
const FLAG = { enfermedad_celiaca: "enfermedad celíaca diagnosticada" };
// circunstancia del hijo (solo_hijos_con) y del contribuyente (requiere_flag_contribuyente)
const HIJO_CON = { acogimiento_familiar: "menor en acogimiento familiar durante más de 183 días del año", adopcion_internacional: "hijo adoptado en el año en adopción internacional" };
const CONTRIBUYENTE_CON = {
  alta_censo_primera_vez: "Que se dé de alta por primera vez en el censo de empresarios, profesionales y retenedores en el año, y se mantenga al menos un año",
  cambio_residencia_despoblacion: "Que traslade su residencia habitual, con menos de 35 años, a un municipio de menos de 2.500 habitantes, comprando o alquilando la vivienda, y la mantenga ese año y los tres siguientes",
  victima_violencia_terrorismo: "Que el contribuyente tenga la consideración de víctima de violencia doméstica o de terrorismo",
  vivienda_protegida: "Que la vivienda tenga la calificación de protegida"
};
const UNIDAD = { viviendas_vacias_arrendadas: "vivienda que llevaba al menos un año vacía y se alquila con un contrato de tres años o más, en el año del contrato (en proporción a la titularidad)",
  personas_acogidas_mayores: "persona mayor de 65 años (sin parentesco hasta el cuarto grado) o con discapacidad de al menos el 33 % acogida sin contraprestación más de 183 días del año",
  personas_acogidas_mayores_65: "persona mayor de 65 años (sin parentesco hasta el tercer grado) acogida sin contraprestación ni ayudas más de 183 días del año" };
// deducciones que salen en la página del territorio pero sin página propia (decisión: no crear más páginas)
// «territorio:id»: el mismo id puede tener página en otro territorio
// territorios sin página de deducciones (decisión: no crear más páginas)
const SIN_PAGINA_TERRITORIO = new Set(["ES-AS", "ES-CB", "ES-CM", "ES-EX", "ES-IB", "ES-RI"]);
const SIN_PAGINA = new Set(["ES-AN:asistencia_personas_discapacidad", "ES-AN:familias_enfermedad_celiaca", "ES-AN:gastos_veterinarios",
  // Andalucía al 100 % (2026-12-06): confirmadas con el BOE, salen en la página de Andalucía sin página propia
  ...["arrendamiento_vivienda_habitual", "familia_numerosa_general", "familia_monoparental", "contribuyente_discapacidad",
    "gastos_educativos_idiomas_informatica", "adopcion_internacional", "conyuge_pareja_discapacidad"].map(x => "ES-AN:" + x),
  ...["cuidado_ascendientes", "cuidado_hijos_menores_3_empleada_hogar",
    "familias_dos_descendientes_ingresos_reducidos", "intereses_prestamo_vivienda_jovenes", "adopcion_internacional", "acogimiento_familiar_menores",
    "acogimiento_no_remunerado_mayores", "gastos_arrendamiento_viviendas", "arrendamiento_viviendas_vacias",
    "donativos_fundaciones_clubes_deportivos", "incremento_costes_financiacion_vivienda", "cambio_residencia_municipio_despoblacion",
    "adquisicion_vivienda_municipios_despoblacion", "intereses_prestamos_estudios", "adquisicion_vivienda_por_nacimiento",
    "inversion_entidades_nueva_creacion", "autoempleo_jovenes", "inversion_mab", "nuevos_contribuyentes_extranjero"].map(x => "ES-MD:" + x),
  // pendientes cargados en modo rápido (2026-12-06): en la lista del territorio, sin página propia
  "ES-AR:donaciones_ecologicas_i_d_i", "ES-AR:inversion_mab", "ES-AR:inversion_economia_social", "ES-AS:certificacion_forestal_sostenible", "ES-AS:vehiculos_electricos", "ES-AS:gastos_vitales_hasta_25", "ES-AS:gastos_vitales_26_30", "ES-AS:gastos_vitales_31_35", "ES-AS:inversion_entidades_nueva_creacion", "ES-AS:enfermedad_celiaca", "ES-IB:donaciones_i_d_i", "ES-IB:donaciones_lengua_catalana", "ES-IB:donaciones_tercer_sector", "ES-CN:donaciones_ecologicas", "ES-CN:donaciones_patrimonio_historico", "ES-CN:donaciones_cultura_deporte_investigacion", "ES-CN:inversion_adquisicion_acciones", "ES-CN:contribuyente_discapacidad", "ES-CN:contribuyente_mayor_65", "ES-CB:obras_mejora", "ES-CB:donativos_fundaciones", "ES-CB:donativos_fondo_cantabria_coopera", "ES-CB:inversion_entidades_nueva_creacion", "ES-CB:economia_social", "ES-CM:donativos_cooperacion_social", "ES-CM:donativos_i_d_i", "ES-CM:donativos_patrimonio_cultural", "ES-CM:inversion_sociedades_mercantiles", "ES-CM:inversion_economia_social", "ES-CL:fomento_emprendimiento", "ES-CL:donaciones_fundaciones_cyl", "ES-CL:donaciones_i_d_i", "ES-CL:movilidad_sostenible", "ES-CT:intereses_prestamos_master_doctorado", "ES-CT:inversion_angel_inversor", "ES-CT:inversion_angel_inversor_universidades", "ES-CT:donaciones_medio_ambiente_patrimonio_natural", "ES-EX:inversion_acciones_constitucion_ampliacion", "ES-EX:donaciones_culturales_deportistas", "ES-GA:nuevas_tecnologias_gallegos", "ES-GA:inversion_acciones_nuevas_entidades", "ES-GA:donaciones_i_d_i", "ES-MC:donativos_patrimonio_cultural", "ES-MC:donativos_investigacion_biosanitaria", "ES-MC:inversion_entidades_nueva_creacion", "ES-MC:gastos_ensenanza_idiomas", "ES-MC:gastos_acceso_internet", "ES-MC:cristales_graduados_lentes", "ES-MC:practica_deporte", "ES-MC:practica_deporte_mayores_65", "ES-MC:enfermedades_raras", "ES-MC:inversion_economia_social", "ES-MC:gastos_veterinarios", "ES-RI:vehiculos_electricos", "ES-RI:donaciones_mecenazgo", "ES-RI:conservacion_patrimonio_historico", "ES-RI:enfermos_ela", "ES-RI:cuotas_organizaciones_agrarias", "ES-VC:inversion_entidades_nueva_creacion", "ES-VC:gastos_salud_enfermedades_raras", "ES-VC:gastos_salud_bucodental", "ES-VC:gastos_salud_mental", "ES-VC:gastos_salud_lentes",
  // deducciones de familia compartidas (2026-12-06): en la lista del territorio, sin página propia
  "ES-AR:adopcion_internacional", "ES-AS:adopcion_internacional", "ES-AS:acogimiento_familiar_menores",
  "ES-AS:acogimiento_no_remunerado_mayores_65", "ES-CN:acogimiento_menores", "ES-CB:acogimiento_familiar_menores",
  "ES-CM:acogimiento_familiar_menores", "ES-CM:acogimiento_no_remunerado_mayores_65", "ES-EX:acogimiento_menores",
  "ES-GA:acogimiento_menores", "ES-MC:acogimiento_no_remunerado_mayores", "ES-RI:acogimiento_familiar_menor",
  "ES-RI:enfermedad_celiaca",
  // Comunitat Valenciana (2026-12-06): confirmadas con el BOE y el Manual, en la lista del territorio sin página propia
  ...["familia_numerosa_general", "custodia_guarderias", "contribuyente_discapacidad_65", "arrendamiento_vivienda_habitual",
    "abonos_culturales", "residencia_municipio_despoblamiento"].map(x => "ES-VC:" + x),
  // Castilla y León (2026-12-06): confirmadas con el Manual, en la lista del territorio sin página propia
  ...["nacimiento_adopcion", "arrendamiento_vivienda_habitual_joven", "cuotas_ss_empleada_hogar",
    "contribuyente_discapacidad_65_grado_33"].map(x => "ES-CL:" + x),
  // Castilla y León al 100 % (2026-12-09): en la lista del territorio, sin página propia (noindex, fuera del sitemap)
  ...["partos_adopciones_multiples", "partos_multiples_901", "gastos_adopcion", "gastos_adopcion_internacional",
    "arrendamiento_vivienda_habitual_joven_medio_rural", "adquisicion_rehabilitacion_vivienda_joven_rural",
    "rehabilitacion_subvencionada", "rehabilitacion_medio_rural_alquiler", "vivienda_nueva_construccion",
    "recuperacion_patrimonio_historico_natural"].map(x => "ES-CL:" + x),
  // Navarra, tanda 2: en el motor, sin ficha ni página propia (de momento)
  ...["deduccion_cuotas_sindicales", "deduccion_partidos", "deduccion_cuidado_familiares", "deduccion_mecenazgo",
    "deduccion_renovables", "deduccion_vehiculo", "deduccion_recarga", "deduccion_pension_viudedad",
    "deduccion_nacimiento_cuidado", "deduccion_eficiencia_edificio", "deduccion_vivienda_intermedia",
    "deduccion_emancipacion", "deduccion_pension_jubilacion"].map(x => "ES-NC:" + x)]);
// Territorios cuyas deducciones confirmadas (2026-12-06: cotejo de Asturias, Cantabria, La Rioja
// e Illes Balears) aún no tienen página de deducciones: no se crea ni se enlaza (de momento).
const TERRITORIO_SIN_PAGINA = new Set(["ES-AS", "ES-CB", "ES-CM", "ES-EX", "ES-IB", "ES-RI"]);
const DEDUCCION_POR_ID = { nacimiento_adopcion: "la deducción por nacimiento o adopción", nacimiento_adopcion_antes_2025: "la deducción por nacimiento o adopción",
  familia_numerosa_general: "la deducción por familia numerosa", familia_numerosa_especial: "la deducción por familia numerosa" };
// excluye_hijos_con: hijos que van por otra deducción, incompatible con esta
const HIJOS_EXCLUIDOS = { adopcion_internacional: "Los hijos adoptados en adopción internacional no cuentan aquí: tienen su propia deducción, incompatible con esta." };

// Claves que no hace falta explicar (internas) o que se explican junto con otra.
const INTERNAS = new Set(["id", "norma", "tipo", "grupo", "suma_bases", "base_gate", "prorratea_progenitores",
  "multiple_por_hijo", "campo", "campos", "anios_ventana", "anios_ventana_desde", "importe", "importe_multiple",
  "importes_por_orden", "importe_conjunta", "base_maxima", "limite_pct_cuota_autonomica", "limite_por_hijo_adicional", "base_ahorro_max", "pagos_min_pct_base_imponible", "por_declarante_en_conjunta", "gasto_solo_de_quien_cumple", "porcentaje", "limite", "limite_conjunta", "limite_si_campo", "primer_ciclo",
  "sobre_cuota_integra", "hijos_desde_orden", "edad_hijo_min", "edad_hijo_max", "edad_ascendiente_min",
  "ascendiente_discapacidad", "edad_ascendiente_min_discapacidad", "requiere_minimo_ascendiente",
  "base_max_individual", "base_max_conjunta", "base_min_individual", "base_min_conjunta",
  "miembros_uf_hijos_edad_max", "descendientes_min", "descendientes_max", "descendientes_edad_max_cuenta",
  "prorratea_desempleo"]);
for (const k of ["solo_hijos_con", "incremento_ambos_progenitores", "campo_del_hogar", "multiple_solo_primer_anio", "dependencia_vale",
  "familiar_dependencia", "base_max_pct_base_liquidable", "gasto_solo_de_quien_cumple"]) INTERNAS.add(k);
const EXPLICADAS = new Set(["requiere_parto_multiple", "base_max_municipio", "base_max_unidad_familiar", "requiere_flag_contribuyente", "aplicar_al_final", "requiere_familia_numerosa", "familia_numerosa_categoria", "requiere_familia_numerosa_reciente",
  "requiere_monoparental", "requiere_titulo_monoparental", "requiere_discapacidad_grado", "requiere_trabajo_o_actividad", "municipio_hab_max", "requiere_discapacidad_contribuyente", "requiere_discapacidad_65_de",
  "edad_max", "edad_min", "descendiente_edad_max", "requiere_zona_despoblada", "requiere_progenitores_trabajan",
  "requiere_desempleo", "base_max_por_miembro_uf", "taper_individual", "taper_conjunta", "incremento_municipio",
  "factor_discapacidad", "duplica_hijo_discapacidad", "descendientes_sin_deduccion",
  "requiere_familiar_gastos_asistencia", "requiere_familiar_discapacidad_conviviente", "requiere_actividad_o_prestacion", "flag", "sobre_cuota_liquida_autonomica", "descendientes_con_minimo_min",
  "base_max_progenitores_descendientes", "excluye_hijos_con", "incompatible_con", "edad_min_alt",
  "requiere_conyuge_discapacidad_65_no_declarante", "prorrateo_dias_descendientes", "limite_prorratea_con_derecho"]);

const hijos = n => n === 1 ? "un hijo" : `${n} hijos`;
const edadHijos = e => e === 17 ? " menores de edad" : e === 2 ? " menores de 3 años" : ` de ${e} años o menos`;
const conQuien = de => ({ contribuyente: "el contribuyente", contribuyente_o_descendientes: "el contribuyente o alguno de los hijos",
  declarantes_o_descendientes: "alguno de los cónyuges o de los hijos" }[de]);

function etiquetaBase(d) {
  if (d.base_gate === "menos_minimo") return "la base imponible total menos el mínimo personal y familiar";
  if (d.base_gate === "menos_minimo_descendientes") return "la base imponible total menos el mínimo por descendientes";
  if (d.base_gate === "menos_minimo_contribuyente_descendientes") return "la base imponible total menos el mínimo del contribuyente y el mínimo por descendientes";
  if (d.base_gate === "liquidable_general") return "la base liquidable general";
  if (d.base_gate === "liquidable_menos_minimo") return "la base liquidable total menos el mínimo personal y familiar";
  if (d.base_gate === "general_menos_minimo") return "la base imponible general menos el mínimo personal y familiar";
  if (d.suma_bases === "imponibles") return "la suma de las bases imponibles general y del ahorro";
  return "la suma de las bases liquidables general y del ahorro";
}
function rango(min, max) {
  const m = min != null ? eur(Math.floor(min)) : null;
  if (m && max != null) return `sea superior a ${m} y no supere ${eur(max)}`;
  if (m) return `sea superior a ${m}`;
  return `no supere ${eur(max)}`;
}

// importes_por_orden: { "1": a, "2": b, "3+": c } -> «a por el primer hijo, b por el segundo y c
// por el tercero y siguientes» (cualquier número de claves; la última, «N+»).
const ORDINAL = ["", "primer", "segundo", "tercero", "cuarto", "quinto", "sexto", "séptimo", "octavo"];
function textoPorOrden(o) {
  const claves = Object.keys(o).filter(c => o[c] > 0).sort((a, b) => parseInt(a) - parseInt(b));
  if (!claves.length) return null;
  const partes = claves.map((c, i) => {
    const n = parseInt(c), ord = ORDINAL[n];
    if (!ord) return null;
    return `${eur(o[c])} por el ${i === 0 ? ord + " hijo" : ord}${c.endsWith("+") ? " y siguientes" : ""}`;
  });
  if (partes.includes(null)) return null;
  return partes.length > 1 ? partes.slice(0, -1).join(", ") + " y " + partes[partes.length - 1] : partes[0];
}

function cuanto(d) {
  const lim = d.limite != null ? `, con un máximo de ${eur(d.limite)}${d.limite_conjunta != null ? ` (${eur(d.limite_conjunta)} en tributación conjunta)` : ""}` : "";
  switch (d.tipo) {
    case "fija": return eur(d.importe) + (d.por_declarante_en_conjunta ? " (en tributación conjunta, por cada cónyuge que cumpla los requisitos)" : "");
    case "fija_por_unidad":
      if (!UNIDAD[d.campo]) return null;
      return `${eur(d.importe)} por cada ${UNIDAD[d.campo]}`;
    case "fija_por_hijo": {
      if (d.solo_hijos_con != null) {
        const q = HIJO_CON[d.solo_hijos_con], o = d.importes_por_orden;
        if (!q) return null;
        let t = o ? `Por cada ${q}: ${Object.entries(o).map(([k, v]) => `${eur(v)} por el ${parseInt(k) === 1 ? "primero" : ORDINAL[parseInt(k)]}${k.endsWith("+") ? " y siguientes" : ""}`).join(", ").replace(/, ([^,]*)$/, " y $1")}`
          : `${eur(d.importe)} por cada ${q}`;
        if (d.incremento_ambos_progenitores) t += `, un ${pctTipo(d.incremento_ambos_progenitores)} más si convive con los dos padres adoptivos`;
        return t;
      }
      let s = `${eur(d.importe)} por cada hijo`;
      if (d.hijos_desde_orden) s += ` a partir del ${d.hijos_desde_orden}.º`;
      if (d.edad_hijo_min != null && d.edad_hijo_max != null) s += ` de entre ${d.edad_hijo_min} y ${d.edad_hijo_max} años`;
      else if (d.edad_hijo_max != null) s += ` de ${d.edad_hijo_max} años o menos`;
      else if (d.edad_hijo_min != null) s += ` de ${d.edad_hijo_min} años o más`;
      return s;
    }
    case "fija_por_hijo_nacido": {
      const o = d.importes_por_orden;
      let s = o ? textoPorOrden(o)
                : `${eur(d.importe)} por cada hijo${d.importe_conjunta != null ? ` (${eur(d.importe_conjunta)} en tributación conjunta)` : ""}`;
      if (!s) return null;
      const desde = d.anios_ventana_desde || 1, hasta = d.anios_ventana || 1;
      if (desde > 1) s += `, en cada uno de los ${hasta - desde + 1} años siguientes al del nacimiento o la adopción`;
      else if (hasta === 1) s += " nacido o adoptado en el año";
      else if (hasta === 3) s += " nacido o adoptado, en el año del nacimiento o la adopción y en los dos siguientes";
      else return null;
      if (d.importe_multiple) s += d.multiple_por_hijo
        ? `; en partos o adopciones múltiples, ${eur(d.importe_multiple)} más por cada hijo${d.multiple_solo_primer_anio ? " el primer año" : ""}`
        : `; en partos o adopciones múltiples, ${eur(d.importe_multiple)} más`;
      return s;
    }
    case "fija_por_ascendiente": {
      let s = `${eur(d.importe)} por cada ascendiente de ${d.edad_ascendiente_min ?? 65} años o más`;
      if (d.ascendiente_discapacidad === "65_mas") s += ` o mayor de ${(d.edad_ascendiente_min_discapacidad ?? 1) - 1} años con un grado de discapacidad igual o superior al 65 %`;
      else if (d.ascendiente_discapacidad == null) s += " o con un grado de discapacidad igual o superior al 33 %";
      else if (d.ascendiente_discapacidad !== false) return null;
      if (d.requiere_minimo_ascendiente) s += " que dé derecho al mínimo por ascendientes";
      return s;
    }
    case "fija_por_persona_flag":
      if (!FLAG[d.flag]) return null;
      return `${eur(d.importe)} por cada persona del núcleo familiar (el contribuyente, su cónyuge o pareja de hecho inscrita y los descendientes y ascendientes que le dan derecho al mínimo) con ${FLAG[d.flag]}`;
    case "fija_por_familiar_discapacidad":
      return `${eur(d.importe)} por cada descendiente o ascendiente con discapacidad que dé derecho al mínimo por discapacidad`;
    case "porcentaje_campo":
      if (!CAMPO[d.campo]) return null;
      return `${pctTipo(d.porcentaje)} de ${CAMPO[d.campo]}${d.base_maxima != null ? ` (con una base máxima de ${eur(d.base_maxima)})` : ""}${lim}${d.limite_por_hijo_adicional != null ? ` más ${eur(d.limite_por_hijo_adicional)} por cada hijo a partir del segundo` : ""}${d.limite_pct_cuota_autonomica != null ? `, sin superar el ${pctTipo(d.limite_pct_cuota_autonomica)} de la cuota íntegra autonómica` : ""}`;
    case "porcentaje_campo_hijo":
      if (!CAMPO[d.campo]) return null;
      if (d.edad_hijo_min != null && d.edad_hijo_min !== d.edad_hijo_max) return null;
      return `${pctTipo(d.porcentaje)} de ${CAMPO[d.campo]} de cada hijo${d.edad_hijo_min != null && d.edad_hijo_min === d.edad_hijo_max ? ` que cumple ${d.edad_hijo_max} años en el año` : d.edad_hijo_max != null ? ` de ${d.edad_hijo_max} años o menos` : ""}${d.limite != null ? `, con un máximo de ${eur(d.limite)} por hijo` : ""}`;
    case "porcentaje_campos_hijo": {
      const partes = Object.entries(d.campos).map(([k, p]) => CAMPO[k] ? `${pctTipo(p)} de ${CAMPO[k]}` : null);
      if (partes.includes(null)) return null;
      const lista = partes.slice(0, -1).join(", ") + " y " + partes[partes.length - 1];
      let s = `${lista} de cada hijo, con un máximo de ${eur(d.limite)} por hijo`;
      if (d.limite_si_campo) { if (!CAMPO[d.limite_si_campo.campo]) return null; s += `, que sube a ${eur(d.limite_si_campo.limite)} si hay gastos por ${CAMPO[d.limite_si_campo.campo].replace(/^los gastos de /, "")}`; }
      if (d.primer_ciclo) {
        const pc = d.primer_ciclo, cs = [].concat(pc.campos);
        if (cs.some(k => !CAMPO[k])) return null;
        s += `; por los hijos${edadHijos(pc.edad_hijo_max)} solo cuentan ${cs.map(k => CAMPO[k]).join(" y ")}, con un máximo de ${eur(pc.limite)} por hijo`;
      }
      return s;
    }
    case "porcentaje_cuota_autonomica":
      if (d.sobre_cuota_liquida_autonomica) return `${pctTipo(d.porcentaje)} de la cuota íntegra autonómica una vez restadas las demás deducciones autonómicas y la parte autonómica de las deducciones estatales${lim}`;
      return `${pctTipo(d.porcentaje)} de la cuota ${d.sobre_cuota_integra ? "íntegra " : ""}autonómica${lim}`;
    default: return null;
  }
}

function requisitos(d) {
  const r = [];
  const fn = d.requiere_familia_numerosa;
  if (fn === true) r.push("Tener el título de familia numerosa");
  else if (fn === "especial") r.push("Tener el título de familia numerosa de categoría especial");
  else if (fn != null) return null;
  const fc = d.familia_numerosa_categoria;
  if (fc === "general") r.push("Ser familia numerosa de categoría general");
  else if (fc === "especial") r.push("Ser familia numerosa de categoría especial");
  else if (fc === "no") r.push("No ser familia numerosa");
  else if (fc != null) return null;
  if (d.requiere_familia_numerosa_reciente) r.push("Haber obtenido el título de familia numerosa con efectos desde el 1 de enero de 2023: se aplica el año en que se obtiene y los dos siguientes");
  if (d.requiere_parto_multiple) r.push("Que se trate de un parto o una adopción múltiple");
  if (d.requiere_monoparental) r.push("Ser familia monoparental");
  if (d.requiere_titulo_monoparental) r.push(`Tener el título de familia monoparental de categoría ${d.requiere_titulo_monoparental}`);
  if (d.requiere_discapacidad_grado != null) {
    if (d.requiere_discapacidad_grado === "33_64") r.push("Que el contribuyente tenga un grado de discapacidad igual o superior al 33 % e inferior al 65 %");
    else if (d.requiere_discapacidad_grado === "65_mas") r.push("Que el contribuyente tenga un grado de discapacidad igual o superior al 65 %");
    else return null;
  }
  if (d.requiere_discapacidad_contribuyente) r.push("Que el contribuyente tenga un grado de discapacidad igual o superior al 33 %" + (d.dependencia_vale ? " o un grado de dependencia reconocido" : ""));
  if (d.requiere_flag_contribuyente != null) {
    if (!CONTRIBUYENTE_CON[d.requiere_flag_contribuyente]) return null;
    r.push(CONTRIBUYENTE_CON[d.requiere_flag_contribuyente]);
  }
  if (d.base_max_pct_base_liquidable != null) r.push(`Que la base de la deducción no supere el ${pctTipo(d.base_max_pct_base_liquidable)} de la base liquidable`);
  if (d.aplicar_al_final) r.push("Se aplica después del resto de deducciones; lo que no cabe en la cuota puede pasar a los cinco años siguientes");
  if (d.requiere_discapacidad_65_de) {
    const q = conQuien(d.requiere_discapacidad_65_de); if (!q) return null;
    r.push(`Que ${q} tenga un grado de discapacidad igual o superior al 65 %`);
  }
  // edad_min_alt: también vale tener esa edad o más (Andalucía, art. 10.1: menores de 35 o mayores de 65)
  if (d.edad_max != null && d.edad_min_alt != null) r.push(`Que el contribuyente tenga menos de ${d.edad_max} años o ${d.edad_min_alt} o más`);
  else if (d.edad_max != null) r.push(`Que el contribuyente tenga menos de ${d.edad_max} años`);
  if (d.requiere_conyuge_discapacidad_65_no_declarante)
    r.push("Que el cónyuge o la pareja de hecho inscrita tenga un grado de discapacidad igual o superior al 65 % y no presente declaración individual");
  if (d.edad_min != null) r.push(`Que el contribuyente tenga ${d.edad_min} años o más`);
  if (d.descendientes_min != null || d.descendientes_max != null) {
    const a = d.descendientes_min, b = d.descendientes_max;
    const que = d.descendientes_edad_max_cuenta != null ? edadHijos(d.descendientes_edad_max_cuenta) : "";
    if (a != null && a === b) r.push(`Tener ${hijos(a)}${que}`);
    else if (a != null && b != null) r.push(`Tener entre ${a} y ${b} hijos${que}`);
    else if (a != null) r.push(`Tener al menos ${hijos(a)}${que}`);
    else r.push(`Tener ${b} hijos${que} como máximo`);
  }
  if (d.descendientes_con_minimo_min != null) r.push(`Tener al menos ${hijos(d.descendientes_con_minimo_min)} que den derecho al mínimo por descendientes`);
  if (d.descendiente_edad_max != null) r.push(`Tener algún hijo${edadHijos(d.descendiente_edad_max).replace("menores", "menor")}`);
  if (d.requiere_trabajo_o_actividad) r.push("Obtener rendimientos del trabajo (también pensiones) o de actividades económicas");
  if (d.municipio_hab_max != null) r.push(`Residir en un municipio de menos de ${miles(String(d.municipio_hab_max + 1))} habitantes`);
  if (d.requiere_zona_despoblada) r.push("Residir en uno de los municipios que la comunidad considera en riesgo de despoblación");
  if (d.requiere_familiar_discapacidad_conviviente) r.push(d.familiar_dependencia
    ? "Convivir con un descendiente o ascendiente que dé derecho al mínimo, con el cónyuge o con un hermano (estos dos, con rentas de hasta 8.000 €) que tenga un grado de discapacidad igual o superior al 33 % o sea mayor de 65 años con un grado de dependencia"
    : "Convivir con un descendiente o ascendiente que dé derecho al mínimo, o con el cónyuge, con un grado de discapacidad igual o superior al 33 % (el cónyuge, con rentas de hasta 8.000 €)");
  if (d.requiere_actividad_o_prestacion) r.push("Que el empleador trabaje por cuenta propia o ajena o cobre una pensión o una prestación por desempleo");
  if (d.requiere_familiar_gastos_asistencia) r.push("Que algún descendiente o ascendiente con discapacidad necesite la ayuda de terceras personas y dé derecho al mínimo por gastos de asistencia");
  if (d.requiere_progenitores_trabajan) r.push("Que los progenitores obtengan rendimientos del trabajo o de actividades económicas");
  if (d.requiere_desempleo) r.push(`Que algún progenitor esté en desempleo e inscrito como demandante de empleo${d.prorratea_desempleo ? " (el importe se prorratea por los meses en esa situación)" : ""}`);
  const base = etiquetaBase(d);
  const ind = [d.base_min_individual, d.base_max_individual], conj = [d.base_min_conjunta, d.base_max_conjunta];
  if (ind.some(v => v != null) || conj.some(v => v != null)) {
    const ri = ind.some(v => v != null) ? rango(...ind) : null, rc = conj.some(v => v != null) ? rango(...conj) : null;
    if (ri && rc && ri === rc) r.push(`Que ${base} ${ri}, en tributación individual o conjunta`);
    else if (ri && rc) r.push(`Que ${base} ${ri} en tributación individual (en conjunta, que ${rc.replace(/^sea /, "sea ")})`);
    else if (ri) r.push(`Que ${base} ${ri} en tributación individual`);
    else r.push(`Que ${base} ${rc} en tributación conjunta`);
  }
  if (d.base_max_municipio) {
    const m = d.base_max_municipio;
    r.push(`Si se reside en un municipio de menos de ${miles(String(m.hab_max + 1))} habitantes, el límite sube a ${eur(m.individual)} en tributación individual y ${eur(m.conjunta)} en conjunta${m.sin_limite_familia_numerosa ? ", y no hay límite para la familia numerosa" : ""}`);
  }
  if (d.base_max_unidad_familiar != null) r.push(`Que ${base} de la unidad familiar no supere ${eur(d.base_max_unidad_familiar)}`);
  if (d.base_max_por_miembro_uf != null) r.push(`Que ${base} de la unidad familiar no supere ${eur(d.base_max_por_miembro_uf)} por cada miembro de la unidad familiar`);
  if (d.base_max_progenitores_descendientes != null) r.push(`Que la suma de las bases imponibles general y del ahorro de los contribuyentes con derecho al mínimo por esos hijos (declaren individual o conjuntamente) y de los propios hijos no supere ${eur(d.base_max_progenitores_descendientes)}`);
  if (d.base_ahorro_max != null) r.push(`Que la base imponible del ahorro no supere ${eur(d.base_ahorro_max)}`);
  if (d.pagos_min_pct_base_imponible != null) r.push(`Que lo pagado supere el ${pctTipo(d.pagos_min_pct_base_imponible)} de la base imponible (general más ahorro)`);
  return r;
}

function notas(d) {
  const n = [];
  const base = etiquetaBase(d);
  if (d.taper_individual) {
    const [a, b] = d.taper_individual;
    let s = `El importe se reduce de forma lineal cuando ${base} está entre ${eur(a)} y ${eur(b)} en tributación individual`;
    if (d.taper_conjunta) s += ` (entre ${eur(d.taper_conjunta[0])} y ${eur(d.taper_conjunta[1])} en conjunta)`;
    n.push(s + ".");
  }
  if (d.incremento_municipio) n.push(`Es un ${pctTipo(d.incremento_municipio.factor - 1)} mayor si se reside en un municipio de menos de ${miles(String(d.incremento_municipio.hab_max + 1))} habitantes.`);
  if (d.factor_discapacidad) {
    const f = d.factor_discapacidad, q = conQuien(f.de);
    if (!q) return null;
    n.push(`El importe se ${f.factor === 2 ? "duplica" : `multiplica por ${f.factor}`} si ${q} tiene un grado de discapacidad igual o superior al ${f.grado === "65_mas" ? "65" : "33"} %.`);
  }
  if (d.duplica_hijo_discapacidad) n.push("Cada hijo con un grado de discapacidad igual o superior al 33 % cuenta el doble.");
  if (d.prorrateo_dias_descendientes) n.push(`Si todos los hijos nacen, se adoptan o se acogen en el año, o cumplen ${d.prorrateo_dias_descendientes.edad_max + 1} años en él, el límite se prorratea por los días en que han tenido ${d.prorrateo_dias_descendientes.edad_max} años o menos.`);
  if (d.limite_prorratea_con_derecho) n.push("Si los dos progenitores tienen derecho y declaran por separado, el límite se reparte entre ellos a partes iguales.");
  if (d.descendientes_sin_deduccion) {
    const q = DEDUCCION_POR_ID[d.descendientes_sin_deduccion]; if (!q) return null;
    n.push(`No cuentan los hijos por los que se aplica ${q}.`);
  }
  if (d.excluye_hijos_con) {
    const q = HIJOS_EXCLUIDOS[d.excluye_hijos_con]; if (!q) return null;
    n.push(q);
  }
  if (d.incompatible_con) {
    const qs = [...new Set([].concat(d.incompatible_con).map(id => DEDUCCION_POR_ID[id]))];
    if (qs.includes(undefined)) return null;
    n.push(`Es incompatible con ${qs.join(" y con ")}: se aplica la que dé más deducción.`);
  }
  return n;
}

// Mismo criterio que R/06_deducciones.R (es_familiar / prorratea): reparto entre progenitores.
function esFamiliar(d) {
  if (d.prorratea_progenitores != null) return !!d.prorratea_progenitores;
  return ["fija_por_hijo", "fija_por_hijo_nacido", "porcentaje_campo_hijo", "porcentaje_campos_hijo", "fija_por_ascendiente", "fija_por_familiar_discapacidad", "fija_por_persona_flag"].includes(d.tipo) ||
    (d.tipo === "fija" && (d.requiere_familia_numerosa != null || d.familia_numerosa_categoria != null || d.requiere_monoparental || d.descendientes_min != null));
}

// Redacta una deducción; null si alguna clave no se sabe explicar.
export function redactarFicha(f) {
  const supuestos = [];
  for (const d of f.supuestos) {
    const desconocidas = Object.keys(d).filter(k => !INTERNAS.has(k) && !EXPLICADAS.has(k));
    const c = cuanto(d), r = requisitos(d), n = notas(d);
    if (desconocidas.length || !c || !r || !n) return { error: `${d.id}: ${desconocidas.join(", ") || "tipo o valor sin texto"}` };
    supuestos.push({ id: d.id, cuanto: c.replace(/ de el /g, " del "), requisitos: r, notas: n, familiar: esFamiliar(d), grupo: d.grupo });
  }
  const grupos = supuestos.filter(s => s.grupo).map(s => s.grupo);
  return {
    titulo: f.titulo, normas: f.normas, boe: f.boe || [], url_aeat: f.url_aeat, supuestos,
    excluyentes: grupos.length > 1 && new Set(grupos).size < grupos.length,
    // Variantes que solo difieren en la categoría de familia numerosa son excluyentes de por sí.
    acumulables: supuestos.length > 1 && !grupos.length &&
      new Set(f.supuestos.map(d => d.familia_numerosa_categoria ?? "-")).size < f.supuestos.length,
    reparto: supuestos.some(s => s.familiar)
  };
}

export function htmlFicha(r, enlace) {
  const cuerpo = r.supuestos.map(s => `<div class="supuesto">
      <p class="supuesto-importe">${esc(s.cuanto.charAt(0).toUpperCase() + s.cuanto.slice(1))}.</p>
      ${s.requisitos.length ? `<ul>${s.requisitos.map(q => `<li>${esc(q)}.</li>`).join("")}</ul>` : ""}
      ${s.notas.map(q => `<p class="ayuda">${esc(q)}</p>`).join("")}
    </div>`).join("");
  const extra = [];
  if (r.excluyentes) extra.push("Estos supuestos no se suman: se aplica el que dé más deducción.");
  if (r.acumulables) extra.push("Si se cumplen varios supuestos, sus importes se suman.");
  if (r.reparto) extra.push("Si dos contribuyentes tienen derecho y declaran por separado, se la reparten a partes iguales.");
  const fuentes = [
    ...r.boe.map(id => `<a href="${urlBoe(id)}" rel="noopener">${esc(id)}</a>`),
    r.url_aeat ? `<a href="${esc(r.url_aeat)}" rel="noopener">Manual práctico de la AEAT</a>` : null
  ].filter(Boolean);
  return `<div class="tarjeta ficha-deduccion">
    <h2 class="rotulo">${esc(r.titulo)}</h2>
    ${cuerpo}
    ${extra.map(q => `<p class="ayuda">${esc(q)}</p>`).join("")}
    <p class="fuente">Norma: ${esc(r.normas.join("; "))}.${fuentes.length ? ` Fuente: ${fuentes.join(" · ")}.` : ""}</p>${enlace ? `
    <p><a href="${enlace}">Requisitos, ejemplo y preguntas sobre esta deducción</a></p>` : ""}
  </div>`;
}

// Slug de la página propia de cada deducción: /irpf/<territorio>/deducciones/<slug>/.
export function slugDeduccion(texto) {
  const s = String(texto).replace(/^deduccion_/, "").replace(/^(Por|Para) (el |la |los |las )?/i, "")
    .normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "");
  if (s.length <= 60) return s;
  return s.slice(0, 61).replace(/-[^-]*$/, "");
}

// ---- forales ----------------------------------------------------------------------
// URL de la fuente principal de params/2025/foral_pais_vasco.yaml (cabecera del fichero).
// Enlaces de las fuentes forales oficiales, por el texto que las cita en `fuente`. Cada página
// territorial enlaza solo su propia Hacienda o su boletín (fuente_del_territorio()).
const URL_FUENTE_FORAL = {
  "DF Gipuzkoa": "https://www.gipuzkoa.eus/es/web/ogasuna/impuestos/modelo/109/2025/bonificaciones-reducciones-deducciones-tabla-gravamen",
  "BOB n.º 249, 30-12-2023": "https://www.bizkaia.eus/documents/842933/0/I-1528_cas.pdf/417f75aa-bcf5-8ea4-278c-86ed90661bc4?t=1704719801925",
  "BOB n.º 75, 22-04-2025": "https://www.bizkaia.eus/lehendakaritza/Bao_bob/2025/04/22/I-441_cas.pdf?hash=f8e0e7c517a42c8b3e17d401fe6f54a2",
  "BOTHA n.º 147, 30-12-2024": "https://www.araba.eus/botha/Boletines/2024/147/2024_147_04143_C.pdf"
};
const IMPORTE_MINORACION = { "ES-PV-BI": "importe_bizkaia", "ES-PV-SS": "importe_gipuzkoa", "ES-PV-VI": "importe_araba" };
const ordenHijos = o => `${eur(o["1"])} por el primero, ${eur(o["2"])} por el segundo, ${eur(o["3"])} por el tercero, ${eur(o["4"])} por el cuarto y ${eur(o["5+"])} por el quinto y siguientes`;

const FORAL = {
  minoracion_cuota: (b, t) => b[IMPORTE_MINORACION[t]] == null ? null : ["Minoración general de la cuota",
    [`${eur(b[IMPORTE_MINORACION[t]])} por contribuyente, que se restan de la cuota íntegra.`]],
  deduccion_descendientes: b => ["Por descendientes",
    [`${ordenHijos(b.importes)}.`, `${eur(b.incremento_menor_6_anios)} más por cada descendiente menor de 6 años.`]],
  deduccion_anualidades_alimentos_hijos: b => ["Por anualidades por alimentos a los hijos",
    [`${pctTipo(b.porcentaje)} de las anualidades pagadas por decisión judicial, con un límite por hijo de ${ordenHijos(b.limites).replace(/ por el /g, " para el ")}.`]],
  deduccion_ascendientes: b => ["Por ascendientes", [`${eur(b.importe)} por cada ascendiente que conviva con el contribuyente y le dé derecho a la deducción.`]],
  deduccion_discapacidad: b => ["Por discapacidad o dependencia", [
    `${eur(b.grado_33_64)} con un grado de discapacidad de entre el 33 % y el 64 %.`,
    `${eur(b.grado_65_mas_o_dependencia_moderada)} con un grado igual o superior al 65 %, o con dependencia moderada.`,
    `${eur(b.grado_75_15_39_puntos_o_dependencia_severa)} con un grado igual o superior al 75 % y entre 15 y 39 puntos de ayuda de terceras personas, o con dependencia severa.`,
    `${eur(b.grado_75_40_puntos_o_gran_dependencia)} con un grado igual o superior al 75 % y 40 o más puntos de ayuda de terceras personas, o con gran dependencia.`]],
  deduccion_edad: b => ["Por edad", [
    `${eur(b.individual.edad_65.importe)} para los mayores de 65 años y ${eur(b.individual.edad_75.importe)} para los mayores de 75 (no se suman).`,
    `En tributación individual, entera si la base imponible no pasa de ${eur(b.individual.edad_65.base_plena)}; se reduce de forma lineal hasta desaparecer en ${eur(b.individual.edad_65.base_cero)}.`,
    `En conjunta, por cada contribuyente con esa edad, si la base imponible no pasa de ${eur(b.conjunta.edad_65.base_plena)}.`]],
  deduccion_viudedad: b => ["Por viudedad", [
    `${eur(b.importe)}, entera si la base imponible no pasa de ${eur(b.base_plena)}; se reduce de forma lineal hasta desaparecer en ${eur(b.base_cero)}.`,
    "No se puede sumar a la deducción por edad."]],
  deduccion_alquiler_vivienda: b => ["Por alquiler de la vivienda habitual", [
    `${pctTipo(b.general.porcentaje)} de lo pagado, con un máximo de ${eur(b.general.limite)} al año.`,
    `${pctTipo(b.colectivo_especial.porcentaje)}, con un máximo de ${eur(b.colectivo_especial.limite)}, para los menores de 36 años, las familias numerosas, las familias monoparentales y los demás colectivos que fija la norma foral.`]],
  deduccion_adquisicion_vivienda: b => ["Por adquisición de vivienda habitual", [
    `${pctTipo(b.general.porcentaje)} de lo invertido, con un máximo de ${eur(b.general.limite_anual)} al año.`,
    `${pctTipo(b.menor_36.porcentaje)}, con un máximo de ${eur(b.menor_36.limite_anual)} al año, para los menores de 36 años, las familias numerosas, las familias monoparentales y los demás colectivos que fija la norma foral.`,
    `En toda la vida del contribuyente se pueden deducir como máximo ${eur(b.credito_fiscal_vital)}.`]],
  deduccion_patrimonio_protegido: b => ["Por aportaciones a patrimonios protegidos de personas con discapacidad",
    [`${pctTipo(b.porcentaje)} de las aportaciones, con un máximo de ${eur(b.limite_anual)} al año.`]],
  // Navarra
  minimo_personal_deduccion: b => ["Por mínimo personal", [
    `${eur(b.importe_general)} por contribuyente, que se restan de la cuota: en Navarra el mínimo personal es una deducción, no una reducción de la base.`,
    `${eur(b.incremento_rentas_bajas)} más si las rentas del contribuyente no superan ${eur(b.umbral_rentas_bajas)}.`,
    `${eur(b.incremento_65)} más desde los 65 años, o ${eur(b.incremento_75)} desde los 75 (no se suman).`,
    `${eur(b.incremento_discapacidad_33_64)} más con un grado de discapacidad de entre el 33 % y el 64 %, o ${eur(b.incremento_discapacidad_65_mas)} con un grado igual o superior al 65 %.`]],
  deduccion_vivienda_transitoria: b => ["Por inversión en vivienda habitual (compras anteriores a 2013)", [
    `${pctTipo(b.porcentaje_general)} de lo pagado en el año por la vivienda habitual (amortización, intereses y gastos del préstamo), con una base máxima de ${eur(b.base_maxima_individual)} al año en declaración individual y ${eur(b.base_maxima_conjunta)} en conjunta.`,
    `${pctTipo(b.porcentaje_dos_hijos)} si la unidad familiar tiene ${b.hijos_minimos} o más hijos, y ${pctTipo(b.porcentaje_familia_numerosa)} para las familias numerosas y las monoparentales acreditadas, declaren en individual o en conjunta.`,
    "Es un régimen transitorio: solo para viviendas compradas o rehabilitadas antes de 2013 (o con obras o pagos iniciados antes), en las condiciones vigentes a 31 de diciembre de 2012 y sin límite de rentas. Las compras de 2013 a 2017 tienen sus propios regímenes, con límite de rentas."]],
  deduccion_donativos_navarra: b => ["Por donaciones", [
    `${pctTipo(b.porcentaje)} de lo donado a fundaciones, asociaciones de utilidad pública, ONG de desarrollo y demás entidades del régimen especial de mecenazgo (o de uno equivalente en otra administración).`,
    `La base de la deducción no puede pasar del ${pctTipo(b.limite_base_liquidable_pct)} de la base liquidable del contribuyente; en declaración conjunta, de la suma de las de toda la unidad familiar.`,
    "El mecenazgo social, medioambiental, deportivo y cultural, con entidades y proyectos declarados por el Gobierno de Navarra, tiene porcentajes propios."]],
  deduccion_alquiler_navarra: b => ["Por alquiler de la vivienda habitual", [
    `${pctTipo(b.general.porcentaje)} de lo pagado, con un máximo de ${eur(b.general.limite)} al año.`,
    `${pctTipo(b.joven_o_monoparental.porcentaje)}, con un máximo de ${eur(b.joven_o_monoparental.limite)}, para los menores de ${b.joven_o_monoparental.edad_max} años y las familias monoparentales.`,
    `Requisitos: que las rentas del contribuyente no superen ${eur(b.rentas_max)} y que el alquiler supere el ${pctTipo(b.umbral_esfuerzo)} de esas rentas.`,
    ...(b.rentas_max_conjunta != null ? [`En declaración conjunta, el límite es de ${eur(b.rentas_max_conjunta)} para toda la unidad familiar, y el alquiler tiene que superar el ${pctTipo(b.umbral_esfuerzo)} de las rentas de todos sus miembros.`] : [])]]
};

export function fichaForal(clave, b, t, regimen, enlace) {
  const PROPIAS_NAVARRA = { deduccion_alquiler_vivienda: "deduccion_alquiler_navarra", deduccion_donativos: "deduccion_donativos_navarra" };
  const k = regimen === "foral_navarra" && PROPIAS_NAVARRA[clave] ? PROPIAS_NAVARRA[clave] : clave;
  if (!FORAL[k]) return { error: `${t} ${clave}: bloque sin texto` };
  let r;
  try { r = FORAL[k](b, t); } catch (e) { return { error: `${t} ${clave}: ${e.message}` }; }
  if (!r || r.some(x => x == null) || r[1].some(x => /undefined|NaN/.test(x))) return { error: `${t} ${clave}: faltan datos` };
  const urls = Object.entries(URL_FUENTE_FORAL).filter(([p]) => (b.fuente || "").includes(p));
  const fuentes = [...enlacesBoe(b.fuente), ...urls.map(([p, u]) => `<a href="${u}" rel="noopener">${esc(p)}</a>`)];
  const fuente = `<p class="fuente">Norma: ${esc(b.norma)}. Fuente: ${esc(b.fuente)}${fuentes.length ? ` (${fuentes.join(" · ")})` : ""}.</p>`;
  return { html: `<div class="tarjeta ficha-deduccion">
    <h2 class="rotulo">${esc(r[0])}</h2>
    <div class="supuesto"><ul>${r[1].map(q => `<li>${esc(q)}</li>`).join("")}</ul></div>
    ${fuente}${enlace ? `
    <p><a href="${enlace}">Requisitos, ejemplo y preguntas sobre esta deducción</a></p>` : ""}
  </div>`, titulo: r[0], lineas: r[1], fuente, norma: b.norma };
}

// ---- tabla resumen (régimen común) -------------------------------------------------------
// Cuantía y límite en corto de cada supuesto, para la tabla de arriba; el detalle (requisitos,
// reducciones por renta, incrementos) está en la ficha de cada deducción.
// Base del porcentaje en corto; por defecto, «del gasto».
const BASE_CORTA = { precio_adquisicion_vivienda_nacimiento: "del precio, cada año", precio_adquisicion_vivienda_despoblacion: "del precio, cada año",
  intereses_prestamo_estudios: "de los intereses", intereses_hipoteca_vivienda_habitual: "de los intereses", exceso_intereses_hipoteca_euribor: "de lo pagado de más", donativos_fundaciones_madrid: "de lo donado",
  inversion_nueva_creacion_md: "de lo invertido", inversion_laborales_cooperativas_md: "de lo invertido", inversion_universidades_md: "de lo invertido", inversion_mab: "de lo invertido", inversion_nuevo_residente_md: "de lo invertido",
  alquiler_vivienda_pagos: "de lo pagado", donativos_lengua_catalana: "de lo donado", donativos_investigacion: "de lo donado",
  inversion_angel_inversor: "de lo invertido", inversion_angel_inversor_universidades: "de lo invertido", inversion_cooperativas_cat: "de lo aportado", rehabilitacion_vivienda_pagos: "de lo invertido" };
const listaO = xs => xs.length > 1 ? xs.slice(0, -1).join(", ") + " o " + xs[xs.length - 1] : xs[0];
function cuantiaCorta(d) {
  switch (d.tipo) {
    case "fija": return [d.importe, eur(d.importe), ""];
    case "fija_por_unidad": return [d.importe, eur(d.importe), d.campo === "viviendas_vacias_arrendadas" ? "por vivienda" : "por persona"];
    case "fija_por_hijo": {
      const v = d.importes_por_orden ? Object.values(d.importes_por_orden) : [d.importe];
      const a = Math.min(...v), b = Math.max(...v);
      return [a, a === b ? eur(a) : `de ${eur(a)} a ${eur(b)}`, d.solo_hijos_con === "acogimiento_familiar" ? "por menor" : "por hijo"];
    }
    case "fija_por_hijo_nacido": {
      const v = d.importes_por_orden ? Object.values(d.importes_por_orden) : [d.importe];
      const a = Math.min(...v), b = Math.max(...v);
      return [a, a === b ? eur(a) : `de ${eur(a)} a ${eur(b)}`, "por hijo nacido o adoptado"];
    }
    case "fija_por_ascendiente": return [d.importe, eur(d.importe), "por ascendiente"];
    case "fija_por_familiar_discapacidad": return [d.importe, eur(d.importe), "por familiar con discapacidad"];
    case "fija_por_persona_flag": return [d.importe, eur(d.importe), "por persona de la familia"];
    case "porcentaje_campo": return [d.porcentaje, pctTipo(d.porcentaje), BASE_CORTA[d.campo] || "del gasto"];
    case "porcentaje_campo_hijo": return [d.porcentaje, pctTipo(d.porcentaje), "del gasto por hijo"];
    case "porcentaje_campos_hijo": {
      const v = [...new Set(Object.values(d.campos))].sort((a, b) => a - b);
      return [v[0], listaO(v.map(pctTipo)), "del gasto por hijo"];
    }
    case "porcentaje_cuota_autonomica": return [d.porcentaje, pctTipo(d.porcentaje), `de la cuota ${d.sobre_cuota_integra ? "íntegra " : ""}autonómica`];
    default: return null;
  }
}
function limiteCorto(d) {
  const por = /_hijo$/.test(d.tipo) ? " por hijo" : "";
  const l = [];
  if (d.limite != null) l.push(eur(d.limite) + por + (d.limite_conjunta != null ? ` (${eur(d.limite_conjunta)} en conjunta)` : "") +
    (d.limite_por_hijo_adicional != null ? ` más ${eur(d.limite_por_hijo_adicional)} por hijo desde el segundo` : ""));
  if (d.limite_pct_cuota_autonomica != null) l.push(`${pctTipo(d.limite_pct_cuota_autonomica)} de la cuota íntegra autonómica`);
  if (d.base_maxima != null) l.push(`base máxima de ${eur(d.base_maxima)}`);
  return l.length ? l.join("; ") : null;
}
// Une los supuestos de una deducción: «50 % o 100 % de la cuota íntegra autonómica».
export function resumenFicha(f) {
  const porUnidad = new Map(), limites = [];
  for (const d of f.supuestos) {
    const c = cuantiaCorta(d);
    if (!c) return null;
    const [orden, txt, unidad] = c;
    if (!porUnidad.has(unidad)) porUnidad.set(unidad, new Map());
    porUnidad.get(unidad).set(txt, orden);
    const l = limiteCorto(d);
    if (l && !limites.includes(l)) limites.push(l);
  }
  const cuantia = [...porUnidad].map(([u, m]) => listaO([...m].sort((a, b) => a[1] - b[1]).map(([t]) => t)) + (u ? " " + u : "")).join("; ");
  return { cuantia, limite: limites.length ? listaO(limites) : null };
}

// «Las más usadas»: las de alcance más general (vivienda, hijos, estudios), en este orden.
const TIPOS_USADAS = ["alquiler", "nacimiento", "cuidado-hijos", "material-escolar", "gastos-educativos", "familia-numerosa", "monoparental"];

// ---- página de régimen común ------------------------------------------------------------
// Arriba, la tabla con todas las deducciones (cuantía, límite y enlace a su ficha); luego «Las
// más usadas» con un ejemplo del motor cuando cuadra al céntimo con la norma, las fichas
// completas y las preguntas frecuentes.
function paginaDeduccionesComun(codigo, t, fichas, generado, ejercicio) {
  const slug = SLUG[codigo], nombre = t.nombre, de = conDe(nombre), en = conEn(nombre), el = conArticulo(nombre), corto = NOMBRE_CORTO[codigo], nf = fichas.length, ej = ejercicio;
  const ruta = `/irpf/${slug}/deducciones/`, base = ruta;
  const P = paramsDe(ej);
  const title = tituloQueQuepa(`Deducciones autonómicas ${corto} renta ${ej}: lista y cuantías`,
    `Deducciones autonómicas ${corto} renta ${ej}: cuantías`, `Deducciones autonómicas ${corto} renta ${ej}`);
  const nombres = fichas.map(f => f.titulo.replace(/^(Por|Para) /, "").replace(/\s*\(.*?\)/g, "").toLowerCase());
  const armar = k => `Deducciones autonómicas de ${corto} en la renta ${ej}: ${nombres.slice(0, k).join(", ")}… Cuantía, límite y requisitos de cada una.`;
  let k = 3; while (k > 1 && armar(k).length > MAX_DESCRIPCION) k--;
  let description = armar(k);
  if (description.length > MAX_DESCRIPCION) description = `Lista de las deducciones autonómicas de ${corto} en la renta ${ej}, con la cuantía, el límite, los requisitos y la norma de cada una.`;
  const migas = [["Inicio", "/"], ["IRPF por territorio", "/irpf/"], [nombre, `/irpf/${slug}/`], ["Deducciones", ruta]];
  const enlace = (f, txt = f.titulo) => f.slug ? `<a href="${base}${f.slug}/">${esc(txt)}</a>` : esc(txt);

  // tabla resumen
  const resumen = new Map(fichas.map(f => [f, resumenFicha(f.ficha) || { cuantia: f.redaccion.supuestos.map(x => x.cuanto).join("; "), limite: null }]));
  const filas = fichas.map(f => { const r = resumen.get(f); return `<tr><td>${enlace(f)}</td><td>${esc(r.cuantia)}</td><td>${r.limite ? esc(r.limite) : "—"}</td></tr>`; }).join("");
  const cartaTabla = `<div class="tarjeta tarjeta-tabla" id="lista">
    <h2 class="rotulo">Lista de deducciones autonómicas ${esc(de)} (renta ${ej})</h2>
    <div class="envoltorio"><table class="cobertura"><thead><tr><th>Deducción</th><th>Cuantía o porcentaje</th><th>Límite</th></tr></thead><tbody>${filas}</tbody></table></div>
    <p class="ayuda">«—»: importe fijo o sin máximo en euros. Los requisitos (renta máxima, edad, residencia en determinados municipios) y las reducciones por renta están en la ficha de cada deducción. Cuando hablamos de hijos nos referimos a los descendientes que dan derecho al mínimo por descendientes.</p>
  </div>`;

  // las más usadas, con ejemplo del motor
  const usadas = [...new Set(TIPOS_USADAS.flatMap(tp => fichas.filter(f => f.slug && tipoDe(f.titulo) === tp)))].slice(0, 4);
  let primerEjemplo = null;
  const bloquesUsadas = usadas.map(f => {
    const r = resumen.get(f);
    const ex = ejemplos(codigo, f.ficha, P);
    const fam = ex.length ? null : ejemploFamiliar(codigo, f.ficha, P);
    let ejemplo = "";
    if (ex.length) {
      ejemplo = htmlEjemplos(ex.slice(0, 1), CAMPO[ex[0].d.campo]);
      primerEjemplo ??= { f, txt: `Con un sueldo bruto de ${eur(ex[0].salario)} y ${eur(ex[0].gasto)} de gasto deducible (${CAMPO[ex[0].d.campo]}), la cuota del IRPF baja ${eur(ex[0].delta)}, según el motor de Mapafiscal.` };
    } else if (fam) {
      ejemplo = htmlEjemploFamiliar(fam, fam.campo ? CAMPO[fam.campo] : "");
      primerEjemplo ??= { f, txt: `Una familia monoparental con ${fam.nacido ? `un hijo nacido en ${fam.ejercicio}` : `un hijo de ${fam.edadHijo} años`} y un sueldo bruto de ${eur(fam.salario)} se deduce ${eur(fam.importe)}, según el motor de Mapafiscal.` };
    }
    return `<h3>${enlace(f)}</h3>
    <p>${esc(r.cuantia.charAt(0).toUpperCase() + r.cuantia.slice(1))}${r.limite ? `, con un límite de ${esc(r.limite)}` : ""}.</p>
    ${ejemplo}`;
  });
  const cartaUsadas = usadas.length ? `<div class="tarjeta" id="mas-usadas">
    <h2 class="rotulo">Las más usadas</h2>
    <p class="ayuda">Las de alcance más general de esta lista: vivienda, hijos y estudios. Los ejemplos salen del mismo motor que la calculadora, con la normativa de ${ej}, y solo se muestran si el importe coincide al céntimo con el de la norma.</p>
    ${bloquesUsadas.join("\n    ")}
  </div>` : "";

  const lista = fichas.map(f => `${f.titulo.charAt(0).toLowerCase() + f.titulo.slice(1)} (${resumen.get(f).cuantia})`);
  const faq = [
    [`¿Qué deducciones autonómicas hay ${en} en la renta ${ej}?`, `Mapafiscal recoge ${nf === 1 ? "esta deducción autonómica" : `estas ${nf} deducciones autonómicas`} ${de} para la declaración de la renta de ${ej} (la que se presenta en ${ej + 1}): ${lista.length > 1 ? lista.slice(0, -1).join("; ") + " y " + lista[lista.length - 1] : lista[0]}. Cada una tiene su ficha con los requisitos y la norma; el manual práctico de la AEAT recoge el catálogo completo.`],
    [`¿Cómo se aplican las deducciones autonómicas ${de}?`, `Se restan de la parte autonómica de la cuota del IRPF, no de la estatal, en el apartado de deducciones autonómicas de la declaración de la renta. Solo las aplica quien tiene su residencia habitual ${en} en el año, que es la comunidad en la que pasa más días (art. 72 de la Ley del IRPF).`],
    ...(primerEjemplo ? [[`¿Cuánto se ahorra con la ${nombreFaq(primerEjemplo.f.titulo)} ${en}?`, primerEjemplo.txt]] : []),
    [`¿La bonificación del IBI es una deducción de la renta ${en}?`, `No. El IBI (impuesto sobre bienes inmuebles) es un impuesto municipal, no forma parte del IRPF: sus bonificaciones las regula cada ayuntamiento en su ordenanza fiscal y se piden al ayuntamiento, no en la declaración de la renta. Por eso no figuran entre las deducciones autonómicas ${de}.`]
  ];

  const main = `
  <h1>Deducciones autonómicas ${esc(de)} en la renta ${ej}</h1>
  ${respuestaDirecta(`${esc(el.charAt(0).toUpperCase() + el.slice(1))} tiene en la renta de ${ej} (la que se presenta en ${ej + 1}) estas <b>${nf === 1 ? "1 deducción autonómica" : nf + " deducciones autonómicas"}</b> con importe publicado en Mapafiscal (${esc(nombres.slice(0, 2).join(" y "))}${nf > 2 ? ", entre otras" : ""}). La tabla recoge la cuantía y el límite de cada una.`)}
  <p class="entradilla">Las comunidades de régimen común pueden aprobar deducciones propias, que se restan de la parte autonómica de la cuota. Estas son deducciones ${esc(de)} para la declaración de la renta de ${ej}, con su cuantía, su límite, sus requisitos principales y la norma que las regula.</p>
  <div class="prosa">
  ${cartaTabla}
  ${cartaUsadas}
  ${fichas.map(f => f.html).join("\n  ")}
  ${bloqueFaq(faq)}
  <p><a class="btn btn-pri" href="${HERRAMIENTA.calculadora}">Calcula tu renta ${esc(en)} con tus deducciones</a> <a class="btn btn-sec" href="/irpf/${slug}/">IRPF ${esc(en)}: tramos y tipo medio</a></p>
  <p class="ayuda">Más guías: <a href="/guias/cambiar-de-comunidad-irpf/">en qué comunidad haces la renta</a> · <a href="/guias/minimo-personal-familiar/">mínimo personal y familiar</a> · <a href="/guias/deduccion-donativos/">deducción por donativos</a> · <a href="/guias/plan-pensiones-desgravar/">cuánto desgrava un plan de pensiones</a>.</p>
  </div>`;
  return {
    ruta, titulos: fichas.map(f => f.titulo), fichas,
    html: layout({
      title, description, canonical: ruta, breadcrumb: migasHtml(migas), main, generado,
      css: ["/css/guias.css"],
      jsonld: [jsonLdMigas(migas), jsonLdFaq(faq), jsonLdArticulo({ titulo: `Deducciones autonómicas ${de} en la renta ${ej}`, descripcion: description, ruta, generado })]
    })
  };
}
// «Por alquiler de la vivienda habitual» -> «deducción por alquiler de la vivienda habitual».
const nombreFaq = titulo => /^(Por|Para) /.test(titulo) ? "deducción " + titulo.charAt(0).toLowerCase() + titulo.slice(1) : titulo.charAt(0).toLowerCase() + titulo.slice(1);

// ---- página ---------------------------------------------------------------------------
export function paginaDeducciones(codigo, t, generado, avisos, ejercicio = 2025) {
  if (TERRITORIO_SIN_PAGINA.has(codigo)) return null;
  const slug = SLUG[codigo], nombre = t.nombre;
  const fichas = [], usados = new Set();
  const base = `/irpf/${SLUG[codigo]}/deducciones/`;
  const slugUnico = txt => { let s = slugDeduccion(txt), n = 2; while (usados.has(s)) s = `${slugDeduccion(txt)}-${n++}`; usados.add(s); return s; };
  if (t.regimen === "comun") {
    for (const f of t.fichas) {
      const r = redactarFicha(f);
      if (r.error) { avisos.push(`${codigo}: «${f.titulo}» no se publica (${r.error})`); continue; }
      // Página propia solo si la fuente primaria va enlazada (si no, queda solo en la lista).
      const sinPagina = f.supuestos.some(d => SIN_PAGINA.has(codigo + ":" + d.id));
      const slug = !sinPagina && (r.boe.length || r.url_aeat) ? slugUnico(f.titulo) : null;
      if (!slug && !sinPagina) avisos.push(`${codigo}: «${f.titulo}» sin página propia (fuente sin enlace)`);
      fichas.push({ titulo: r.titulo, html: htmlFicha(r, slug && base + slug + "/"), slug, redaccion: r, ficha: f });
    }
  } else {
    for (const [k, b] of Object.entries(t.bloques)) {
      if (SIN_PAGINA.has(codigo + ":" + k)) continue;
      const r = fichaForal(k, b, codigo, t.regimen);
      if (r.error) { avisos.push(r.error); continue; }
      const slug = /href="https?:/.test(r.html) ? slugUnico(k) : null;
      if (!slug) { avisos.push(`${codigo}: «${r.titulo}» sin página propia (fuente sin enlace)`); fichas.push(r); continue; }
      const conEnlace = fichaForal(k, b, codigo, t.regimen, base + slug + "/");
      fichas.push({ ...conEnlace, slug, clave: k, bloque: b });
    }
  }
  if (!fichas.length || SIN_PAGINA_TERRITORIO.has(codigo)) return null;

  const comun = t.regimen === "comun";
  if (comun) return paginaDeduccionesComun(codigo, t, fichas, generado, ejercicio);
  const ruta = `/irpf/${slug}/deducciones/`;
  const corto = NOMBRE_CORTO[codigo], nf = fichas.length;
  const largo = `Deducciones autonómicas ${corto} 2025: importes y requisitos`;
  const title = comun ? (largo.length <= MAX_TITULO ? largo : `Deducciones autonómicas ${corto} 2025`) : `Deducciones IRPF ${corto} 2025: forales, con importes`;
  // Descripción: cifra + primeras deducciones, recortada para que quepa entera.
  const ejemplos = fichas.map(f => f.titulo.replace(/^(Por|Para) /, "").replace(/\s*\(.*?\)/g, "").toLowerCase());
  const armar = k => comun
    ? `Deducciones autonómicas de ${corto} en la renta 2025: ${ejemplos.slice(0, k).join(", ")}… Importes, requisitos y norma. Calculadora gratis.`
    : `Deducciones del IRPF foral de ${corto} en 2025: ${ejemplos.slice(0, k).join(", ")}… Importes, límites y norma foral. Calculadora gratis.`;
  let k = 3; while (k > 1 && armar(k).length > MAX_DESCRIPCION) k--;
  let description = armar(k);
  if (description.length > MAX_DESCRIPCION) description = comun ? `Deducciones autonómicas de ${corto} en la renta 2025, con importes, requisitos y la norma de cada una. Calculadora gratis.` : `Deducciones del IRPF foral de ${corto} en 2025, con importes, límites y la norma foral de cada una. Calculadora gratis.`;
  const migas = [["Inicio", "/"], ["IRPF por territorio", "/irpf/"], [nombre, `/irpf/${slug}/`], ["Deducciones", ruta]];
  const intro = comun
    ? `<p class="entradilla">Las comunidades de régimen común pueden aprobar deducciones propias, que se restan de la parte autonómica de la cuota. Estas son deducciones de ${esc(nombre)} para la declaración de la renta de 2025 (la que se presenta en 2026), con su importe, sus requisitos principales y la norma que las regula.</p>`
    : `<p class="entradilla">${esc(nombre)} tiene su propio IRPF foral: en lugar del mínimo personal y familiar y de las deducciones autonómicas del régimen común, aplica sus propias deducciones en la cuota. Estas son algunas de las principales del ejercicio 2025, con su importe y su norma${t.norma_base ? ` (${esc(t.norma_base)})` : ""}.</p>`;
  const main = `
  <h1>Deducciones ${comun ? "autonómicas" : "del IRPF"} de ${esc(nombre)} 2025</h1>
  ${respuestaDirecta(`esta página recoge <b>${nf === 1 ? "1 deducción" : nf + " deducciones"}</b> ${comun ? "autonómicas" : "forales"} de ${esc(nombre)} para la renta de 2025 (${esc(ejemplos.slice(0, 2).join(" y "))}${nf > 2 ? ", entre otras" : ""}), cada una con su importe, sus requisitos y su norma oficial.`)}
  ${intro}
  <div class="prosa">
  <div class="tarjeta indice-fichas"><h2 class="rotulo">En esta página</h2><ul>${fichas.map(f => `<li>${f.slug ? `<a href="${base}${f.slug}/">${esc(f.titulo)}</a>` : esc(f.titulo)}</li>`).join("")}</ul>
  <p class="ayuda">${comun ? "Cuando hablamos de hijos nos referimos a los descendientes que dan derecho al mínimo por descendientes. " : ""}Cada deducción enlaza su norma y su fuente oficial, donde están los requisitos completos.</p></div>
  ${fichas.map(f => f.html).join("\n  ")}
  <p><a class="btn btn-pri" href="${HERRAMIENTA.calculadora}">Calcula tu renta en ${esc(nombre)} con tus deducciones</a> <a class="btn btn-sec" href="/irpf/${slug}/">Tramos y mínimo en ${esc(nombre)}</a></p>
  <p class="ayuda">Más guías: <a href="/guias/minimo-personal-familiar/">mínimo personal y familiar</a> · <a href="/guias/deduccion-donativos/">deducción por donativos</a> · <a href="/guias/plan-pensiones-desgravar/">cuánto desgrava un plan de pensiones</a>.</p>
  </div>`;
  return {
    ruta, titulos: fichas.map(f => f.titulo), fichas,
    html: layout({
      title, description, canonical: ruta, breadcrumb: migasHtml(migas), main, generado,
      css: ["/css/guias.css"],
      jsonld: [jsonLdMigas(migas), jsonLdArticulo({ titulo: `Deducciones ${comun ? "autonómicas" : "del IRPF"} de ${nombre} 2025`, descripcion: description, ruta, generado })]
    })
  };
}
