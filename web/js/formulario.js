/* =============================================================================
 * Mapafiscal — formulario de la calculadora (vista #calculadora).
 *
 * Todo lo que la persona rellena vive en un «estado» plano y serializable:
 *   estadoInicial()            estado por defecto
 *   hogarDesdeEstado(e, ctx)   estado -> hogar en la forma que consume irpfsim.js
 *   estadoDesdeHogar(h)        hogar guardado («Mis clientes») -> estado (admite hogares antiguos)
 *   avisos(e, ctx)             validaciones amables (negativos, importes raros, fechas)
 *   camposTerritorio(t, P)     gastos con deducción autonómica que pide cada territorio
 *   montar(opciones)           pinta el formulario en el navegador y lo mantiene al día
 * Las funciones puras se prueban en Node (test/formulario.test.mjs). app.js usa montar() y
 * hogarDesdeEstado() desde construirHogar() y rellenarFormulario().
 * ========================================================================== */
(function () {
  "use strict";

  // ---- utilidades -----------------------------------------------------------
  const n = v => { const x = typeof v === "number" ? v : parseFloat(v); return Number.isFinite(x) ? x : 0; };
  const pos = v => Math.max(0, n(v));
  // importe para un campo data-importe, en formato español (js/importe.js); sin el módulo, tal cual
  const imp = v => (typeof window !== "undefined" && window.MapafiscalImporte) ? window.MapafiscalImporte.formatearImporte(v) : (v == null ? "" : String(v));
  const esc = s => String(s == null ? "" : s).replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
  const camel = s => s.replace(/_([a-z])/g, (_, c) => c.toUpperCase());
  const snake = s => s.replace(/[A-Z]/g, c => "_" + c.toLowerCase());
  const red2 = x => Math.round(x * 100) / 100;

  // ---- estado ---------------------------------------------------------------
  function personaInicial(salario) {
    return {
      edad: 34, discapacidad: "no", movilidadReducida: false, ayudaTerceros: false,
      desempleado: false, mesesDesempleo: 12, diasAltaSs: 0,
      // trabajo o pensión
      salario: salario || 0, pension: false, ss: 0, ssManual: false, otrosPagadores: 0, especie: 0,
      otrosGastos: 0, movilidad: false, activoDiscapacidad: false, irregularImporte: 0, irregularAnios: 0,
      retenciones: 0,
      // capital mobiliario
      intereses: 0, dividendos: 0, seguros: 0,
      // capital inmobiliario e imputación
      inmuebles: [], catastralRevisado: 0, catastralOtro: 0,
      // actividad económica
      actMetodo: "no", actIngresos: 0, actGastos: 0, actModulos: 0, actInicio: false,
      // ganancias y pérdidas
      ventas: [], premios: 0,
      // reducciones
      planIndividual: 0, planEmpresa: 0, planMismoEmpresa: 0, planAutonomo: 0, planExcesos: 0, planConyuge: 0, planDependencia: 0, compensatoria: 0, alimentos: 0,
      // vivienda y donativos
      obrasReduccionDemanda: 0, obrasConsumoEnergia: 0, obrasRehabilitacionEdificio: 0, obrasRehabilitacionPendiente: 0, obrasRehabilitacionBaseAnterior: 0,
      alquiler: 0, hipoteca: 0, compra: 0, cuentaVivienda: 0, colectivoEspecial: false, donativos: 0, donativosRec: false
    };
  }
  function estadoInicial() {
    return {
      territorio: "ES-MD", municipio: "", despoblada: false, nivelDespoblacion: "riesgo",
      pareja: "no", ver: "d1",
      personas: { d1: personaInicial(32000), d2: personaInicial(0) },
      hijos: [], ascendientes: [],
      familiaNumerosa: "no", fnReciente: false, tituloMonoparental: "no", partoMultiple: false, mesesFn: 0, mesAltaMaternidad: 0,
      gastos: {}
    };
  }
  const inmuebleInicial = () => ({ ingresos: 0, financieros: 0, gastos: 0, amortizacion: 0, tipo: "general" });
  const ventaInicial = ej => ({ tipo: "accion_cotizada", adquisicion: 0, transmision: 0, fechaAdq: "", fechaTrans: (ej || 2025) + "-06-30", exenta: false });
  const hijoInicial = () => ({ edad: 5, discapacidad: "no", compartida: false, rentas: 0, gastos: {} });
  const ascendienteInicial = () => ({ edad: 78, discapacidad: "no", rentas: 0 });

  // cotizaciones del trabajador: las estimadas salvo que la persona escriba las suyas
  function cotizaciones(p, ctx) {
    if (p.ssManual) return pos(p.ss);
    if (p.pension) return 0;
    return ctx && ctx.cotizar ? Math.round(ctx.cotizar(pos(p.salario))) : 0;
  }

  // ---- estado -> hogar ------------------------------------------------------
  const OBRAS_DA50 = ["obrasReduccionDemanda", "obrasConsumoEnergia", "obrasRehabilitacionEdificio", "obrasRehabilitacionPendiente", "obrasRehabilitacionBaseAnterior"];
  function miembroDeclarante(id, rol, p, ctx) {
    const ej = (ctx && ctx.ejercicio) || 2025;
    const disc = ["33_64", "65_mas"].includes(p.discapacidad) ? p.discapacidad : "no";
    const m = { id, rol, edad: pos(p.edad) || 40, discapacidad: disc };
    if (disc !== "no" && p.movilidadReducida) m.movilidadReducida = true;
    if (disc !== "no" && p.ayudaTerceros) m.ayudaTerceros = true;
    for (const f of Object.keys(FLAGS_PERSONA)) if (p[camel(f)] === true) m[camel(f)] = true;
    m.desempleado = !!p.desempleado;
    if (p.desempleado) m.mesesDesempleo = Math.max(1, Math.min(12, Math.round(n(p.mesesDesempleo)) || 12));
    // días de alta de la mujer trabajadora (Murcia, art. 1.Catorce.4); sin dato, el año entero
    if (m.mujerTrabajadoraAlta && pos(p.diasAltaSs) > 0) m.diasAltaSs = Math.min(366, Math.round(pos(p.diasAltaSs)));

    const salario = pos(p.salario), especie = pos(p.especie);
    m.trabajo = null;
    if (salario > 0 || especie > 0) {
      const t = { dinerarias: salario, cotizacionesSs: cotizaciones(p, ctx), pensionJubilacion: !!p.pension,
        ...(p.pensionViudedad ? { pensionViudedad: true } : {}),
        otrosPagadores: Math.min(pos(p.otrosPagadores), salario) };
      if (especie) t.especie = especie;
      if (pos(p.otrosGastos)) t.otrosGastos = pos(p.otrosGastos);
      if (p.movilidad) t.movilidadGeografica = true;
      if (disc !== "no" && p.activoDiscapacidad) t.trabajadorActivoDiscapacidad = true;
      if (pos(p.irregularImporte) > 0) t.rendimientoIrregular = { importe: pos(p.irregularImporte), anios: pos(p.irregularAnios) };
      m.trabajo = t;
    }
    const cm = { intereses: pos(p.intereses), dividendos: pos(p.dividendos), seguros: pos(p.seguros) };
    m.capitalMobiliario = cm.intereses || cm.dividendos || cm.seguros ? cm : null;

    const inms = (p.inmuebles || []).filter(i => pos(i.ingresos) || pos(i.financieros) || pos(i.gastos) || pos(i.amortizacion)).map(i => {
      const viv = i.tipo && i.tipo !== "no_vivienda";
      const x = { ingresos: pos(i.ingresos), gastosFinancieros: pos(i.financieros),
        gastosDeducibles: red2(pos(i.gastos) + pos(i.amortizacion)), arrendamientoVivienda: !!viv,
        otrosGastos: pos(i.gastos), amortizacion: pos(i.amortizacion) };   // desglose para volver a rellenar
      if (viv) x.tipoArrendamiento = i.tipo;
      return x;
    });
    m.capitalInmobiliario = inms.length ? inms : null;
    const imp = [];
    if (pos(p.catastralRevisado)) imp.push({ valorCatastral: pos(p.catastralRevisado), revisado10Anios: true });
    if (pos(p.catastralOtro)) imp.push({ valorCatastral: pos(p.catastralOtro), revisado10Anios: false });
    if (imp.length) m.imputacionInmobiliaria = imp;

    m.actividades = null;
    if (p.actMetodo === "objetiva") m.actividades = { metodo: "objetiva", rendimientoNetoModulos: n(p.actModulos) };
    else if (p.actMetodo === "directa_simplificada" || p.actMetodo === "directa_normal" || p.actMetodo === "directa_especial") {
      m.actividades = { metodo: p.actMetodo, rendimientoNetoPrevio: red2(pos(p.actIngresos) - pos(p.actGastos)),
        ingresos: pos(p.actIngresos), gastos: pos(p.actGastos) };
      if (p.actMetodo === "directa_especial") m.actividades.tipoEspecial = p.actTipoEspecial || "general";
      if (p.actInicio) m.actividades.inicioActividad = true;
    }

    m.ganancias = (p.ventas || []).filter(v => pos(v.transmision) || pos(v.adquisicion)).map(v => {
      const g = { valorTransmision: pos(v.transmision), valorAdquisicion: pos(v.adquisicion),
        fechaAdquisicion: v.fechaAdq || "2020-01-15", fechaTransmision: v.fechaTrans || ej + "-06-30",
        tipoElemento: v.tipo || "accion_cotizada", esTransmision: true };
      if (v.exenta) g.exenta = true;
      return g;
    });
    if (pos(p.premios)) m.gananciasPerdidasNoTransmision = pos(p.premios);

    const psExtra = {};   // Navarra, art. 55.1 (solo se piden allí)
    [["planMismoEmpresa", "aportacionTrabajadorEmpleo"], ["planAutonomo", "aportacionAutonomoEmpleo"], ["planExcesos", "excesosAnteriores"],
     ["planConyuge", "aportacionConyuge"], ["planDependencia", "seguroDependenciaEmpresa"]].forEach(([k, c]) => { if (pos(p[k])) psExtra[c] = pos(p[k]); });
    m.previsionSocial = pos(p.planIndividual) || pos(p.planEmpresa) || Object.keys(psExtra).length
      ? Object.assign({ aportacionIndividual: pos(p.planIndividual) }, pos(p.planEmpresa) ? { contribucionEmpresarial: pos(p.planEmpresa) } : {}, psExtra) : null;
    if (pos(p.compensatoria) || pos(p.alimentos))
      m.reducciones = { pensionesCompensatorias: pos(p.compensatoria), anualidadesAlimentosHijos: pos(p.alimentos) };
    if (pos(p.alimentos) && pos(p.hijosAlimentos) >= 1) m.hijosConAnualidad = Math.round(pos(p.hijosAlimentos));
    if (pos(p.alimentos) && pos(p.hijosAlimentosDisc) >= 1) m.hijosConAnualidadDiscapacidad = Math.round(pos(p.hijosAlimentosDisc));

    m.alquilerViviendaPagos = pos(p.alquiler);
    // Navarra: emancipación (art. 68 quinquies.A) solo con el abono anticipado pedido; titulares
    // del contrato para repartir los 280 € al mes por vivienda
    if (p.cobraEmancipa) m.cobraEmancipa = true;
    if (pos(p.titularesAlquiler) >= 1) m.titularesAlquiler = Math.round(pos(p.titularesAlquiler));
    if (p.complementoMinimos) m.pensionComplementoMinimos = true;
    if (p.pensionSovi) m.pensionSovi = true;
    if (pos(p.prestacionNacimiento)) m.prestacionNacimiento = pos(p.prestacionNacimiento);   // Navarra, art. 68 quater
    // Navarra: cuotas sindicales (62.6), partidos (62.8) y cuidado de familiares (62.9.c)
    for (const k of ["cuotasSindicales", "cuotasPartidos", "cuotasEmpleadaHogar"]) if (pos(p[k])) m[k] = pos(p[k]);
    // Navarra: mecenazgo, renovables (62.12), vehículo eléctrico (62.13) y recarga (62.14)
    for (const k of ["mecenazgoNavarra", "inversionRenovables", "ayudaRenovables", "compraVehiculoElectrico", "ayudaVehiculo", "instalacionRecarga", "potenciaRecarga"])
      if (pos(p[k])) m[k] = pos(p[k]);
    const tiposRen = [["renSinEmisiones", "sin_emisiones"], ["renBateria", "bateria"], ["renCompartido", "compartido"]].filter(([k]) => p[k]).map(([, t]) => t);
    if (pos(p.inversionRenovables) && tiposRen.length) m.tipoRenovables = tiposRen;
    if (pos(p.compraVehiculoElectrico)) { if (p.vehiculoHibrido) m.vehiculoHibrido = true; if (p.categoriaVehiculo && p.categoriaVehiculo !== "m1_n1") m.categoriaVehiculo = p.categoriaVehiculo; }
    m.adquisicionViviendaPagos = pos(p.compra);
    if (pos(p.cuentaVivienda)) m.cuentaViviendaAportaciones = pos(p.cuentaVivienda);
    m.viviendaTransitoriaPagos = pos(p.hipoteca);
    // obras de eficiencia energética (DA 50.ª LIRPF)
    for (const k of OBRAS_DA50) if (pos(p[k])) m[k] = pos(p[k]);
    // Navarra: vivienda comprada de 2013 a 2017 (DT 17.ª y 24.ª) y eficiencia energética (DA 65.ª)
    if (pos(p.viviendaIntermedia)) m.viviendaIntermediaPagos = pos(p.viviendaIntermedia);
    if (pos(p.eficienciaEnergetica)) m.eficienciaEnergeticaPagos = pos(p.eficienciaEnergetica);
    if (p.colectivoEspecial) m.colectivoEspecialVivienda = true;
    m.donativos = pos(p.donativos);
    m.donativosRecurrentes = !!p.donativosRec;
    m.retenciones = pos(p.retenciones);
    if (pos(p.cotizaciones81bis)) m.cotizacionesTotales81bis = pos(p.cotizaciones81bis);   // límite del art. 81 bis.2
    return m;
  }

  function hogarDesdeEstado(e, ctx) {
    ctx = ctx || {};
    const ej = ctx.ejercicio || 2025;
    const pareja = e.pareja === "si";
    const d1 = miembroDeclarante("d1", "declarante", e.personas.d1, ctx);
    for (const [c, v] of Object.entries(e.gastos || {})) if (pos(v) > 0) d1[camel(c)] = pos(v);
    const miembros = [d1];
    if (pareja) miembros.push(miembroDeclarante("d2", "conyuge", e.personas.d2, ctx));
    const hijos = e.hijos || [];
    hijos.forEach((h, i) => {
      const edad = Math.max(0, Math.min(40, Math.round(n(h.edad))));
      const m = { id: "h" + (i + 1), rol: "descendiente", edad, rentasPropias: pos(h.rentas), nacidoEnEjercicio: edad === 0 };
      if (["33_64", "65_mas"].includes(h.discapacidad)) m.discapacidad = h.discapacidad;
      if (h.compartida) m.convivenciaMeses = 0;      // custodia compartida: el mínimo se reparte (factor 0,5)
      if (pos(h.mesNacimiento) >= 1 && pos(h.mesNacimiento) <= 12) m.mesNacimiento = Math.round(pos(h.mesNacimiento));   // mes de nacimiento (Asturias, art. 14 bis.4; maternidad, art. 81.3)
      // meses completos de guardería (art. 81.3 LIRPF); en blanco, todos los posibles
      if (edad <= 3 && pos(h.mesesGuarderia) >= 1 && pos(h.mesesGuarderia) <= 12) m.mesesGuarderia = Math.round(pos(h.mesesGuarderia));
      for (const f of Object.keys(FLAGS_PERSONA)) if (h[camel(f)] === true) m[camel(f)] = true;
      if (m.adopcionInternacional || m.adopcionInscrita) m.nacidoEnEjercicio = true;   // adoptado en el ejercicio
      if (pos(h.anioAdopcion) > 1900) m.anioAdopcion = Math.round(pos(h.anioAdopcion));   // Navarra: año de inscripción
      for (const [c, v] of Object.entries(h.gastos || {})) if (pos(v) > 0) m[camel(c)] = pos(v);
      // días del año con menos de 6 años (Illes Balears, art. 6 bis.5): solo del nacido, adoptado o
      // acogido en el año (edad 0) o del que cumple 6; en blanco, el motor no prorratea
      if ((edad === 0 || edad === 6) && pos(h.diasMenorSeis) > 0) m.diasMenorSeis = Math.min(366, Math.round(pos(h.diasMenorSeis)));
      miembros.push(m);
    });
    (e.ascendientes || []).forEach((a, i) => {
      const m = { id: "a" + (i + 1), rol: "ascendiente", edad: Math.round(pos(a.edad)), rentasPropias: pos(a.rentas) };
      if (["33_64", "65_mas"].includes(a.discapacidad)) m.discapacidad = a.discapacidad;
      for (const f of Object.keys(FLAGS_PERSONA)) if (a[camel(f)] === true) m[camel(f)] = true;
      miembros.push(m);
    });
    const hab = parseInt(e.municipio, 10);
    const fn = ["general", "especial"].includes(e.familiaNumerosa) ? e.familiaNumerosa : "no";
    const h = {
      territorio: e.territorio, ejercicio: ej,
      tipoUnidadFamiliar: pareja ? "biparental" : (hijos.length ? "monoparental" : "ninguna"),
      familiaNumerosa: fn,
      familiaNumerosaReciente: fn !== "no" && !!e.fnReciente,
      municipioHabitantes: Number.isFinite(hab) && hab > 0 ? hab : null,
      zonaDespoblada: !!e.despoblada,
      nivelDespoblacion: e.despoblada && ["intensa", "extrema"].includes(e.nivelDespoblacion) ? e.nivelDespoblacion : "no",
      tituloMonoparental: hijos.length && ["general", "especial"].includes(e.tituloMonoparental) ? e.tituloMonoparental : "no",
      miembros
    };
    if (e.partoMultiple && hijos.filter(x => Math.round(n(x.edad)) === 0).length >= 2) h.partoMultiple = true;
    // art. 81 bis: meses con título de familia numerosa (en blanco, el año entero)
    if (fn !== "no" && pos(e.mesesFn) >= 1 && pos(e.mesesFn) < 12) h.mesesFamiliaNumerosa = Math.round(pos(e.mesesFn));
    // art. 81.3: mes en que la madre cumplió 30 días cotizados tras darse de alta después del nacimiento
    const madre = miembros.find(m => (m.rol === "declarante" || m.rol === "conyuge") && (m.trabajo || m.actividades));
    if (madre && pos(e.mesAltaMaternidad) >= 1 && pos(e.mesAltaMaternidad) <= 12) madre.mesRequisitoMaternidad = Math.round(pos(e.mesAltaMaternidad));
    return h;
  }

  // ---- hogar -> estado (también hogares guardados con el formulario antiguo) -------------
  const CONOCIDOS = new Set([...OBRAS_DA50, "id", "rol", "edad", "discapacidad", "movilidadReducida", "ayudaTerceros", "desempleado", "mesesDesempleo", "diasAltaSs",
    "trabajo", "capitalMobiliario", "capitalInmobiliario", "imputacionInmobiliaria", "actividades", "ganancias",
    "gananciasPerdidasNoTransmision", "previsionSocial", "reducciones", "alquilerViviendaPagos", "adquisicionViviendaPagos", "cuentaViviendaAportaciones",
    "viviendaTransitoriaPagos", "viviendaIntermediaPagos", "eficienciaEnergeticaPagos", "colectivoEspecialVivienda", "donativos", "donativosRecurrentes", "retenciones",
    "rentasPropias", "nacidoEnEjercicio", "convivenciaMeses", "mesNacimiento", "diasMenorSeis", "mesesGuarderia", "mesRequisitoMaternidad", "cotizacionesTotales81bis"]);
  function personaDesdeMiembro(m) {
    const p = personaInicial(0);
    if (!m) return p;
    const t = m.trabajo || {}, cm = m.capitalMobiliario || {}, ac = m.actividades, ps = m.previsionSocial || {}, rd = m.reducciones || {};
    Object.assign(p, {
      edad: m.edad != null ? m.edad : 40, discapacidad: m.discapacidad || "no",
      movilidadReducida: !!m.movilidadReducida, ayudaTerceros: !!m.ayudaTerceros,
      desempleado: !!m.desempleado, mesesDesempleo: m.mesesDesempleo || 12, diasAltaSs: n(m.diasAltaSs),
      salario: n(t.dinerarias), pension: !!t.pensionJubilacion, pensionViudedad: !!t.pensionViudedad, pensionSovi: !!m.pensionSovi,
      prestacionNacimiento: n(m.prestacionNacimiento), ss: n(t.cotizacionesSs), ssManual: !!m.trabajo,
      otrosPagadores: n(t.otrosPagadores), especie: n(t.especie), otrosGastos: n(t.otrosGastos),
      movilidad: !!t.movilidadGeografica, activoDiscapacidad: !!t.trabajadorActivoDiscapacidad,
      irregularImporte: n(t.rendimientoIrregular && t.rendimientoIrregular.importe),
      irregularAnios: n(t.rendimientoIrregular && t.rendimientoIrregular.anios),
      retenciones: n(m.retenciones),
      intereses: n(cm.intereses), dividendos: n(cm.dividendos), seguros: n(cm.seguros),
      premios: n(m.gananciasPerdidasNoTransmision),
      planIndividual: n(ps.aportacionIndividual), planEmpresa: n(ps.contribucionEmpresarial),
      planMismoEmpresa: n(ps.aportacionTrabajadorEmpleo), planAutonomo: n(ps.aportacionAutonomoEmpleo), planExcesos: n(ps.excesosAnteriores),
      planConyuge: n(ps.aportacionConyuge), planDependencia: n(ps.seguroDependenciaEmpresa),
      compensatoria: n(rd.pensionesCompensatorias), alimentos: n(rd.anualidadesAlimentosHijos),
      alquiler: n(m.alquilerViviendaPagos), hipoteca: n(m.viviendaTransitoriaPagos), compra: n(m.adquisicionViviendaPagos), cuentaVivienda: n(m.cuentaViviendaAportaciones),
      colectivoEspecial: !!m.colectivoEspecialVivienda, donativos: n(m.donativos), donativosRec: !!m.donativosRecurrentes,
      hijosAlimentos: n(m.hijosConAnualidad), hijosAlimentosDisc: n(m.hijosConAnualidadDiscapacidad),
      cobraEmancipa: !!m.cobraEmancipa, titularesAlquiler: n(m.titularesAlquiler), complementoMinimos: !!m.pensionComplementoMinimos,
      cuotasSindicales: n(m.cuotasSindicales), cuotasPartidos: n(m.cuotasPartidos), cuotasEmpleadaHogar: n(m.cuotasEmpleadaHogar),
      mecenazgoNavarra: n(m.mecenazgoNavarra), inversionRenovables: n(m.inversionRenovables), ayudaRenovables: n(m.ayudaRenovables),
      renSinEmisiones: (m.tipoRenovables || []).includes("sin_emisiones"), renBateria: (m.tipoRenovables || []).includes("bateria"),
      renCompartido: (m.tipoRenovables || []).includes("compartido"),
      compraVehiculoElectrico: n(m.compraVehiculoElectrico), ayudaVehiculo: n(m.ayudaVehiculo), vehiculoHibrido: !!m.vehiculoHibrido,
      categoriaVehiculo: m.categoriaVehiculo || "m1_n1", instalacionRecarga: n(m.instalacionRecarga), potenciaRecarga: n(m.potenciaRecarga),
      viviendaIntermedia: n(m.viviendaIntermediaPagos), eficienciaEnergetica: n(m.eficienciaEnergeticaPagos),
      cotizaciones81bis: n(m.cotizacionesTotales81bis)
    });
    for (const k of OBRAS_DA50) p[k] = n(m[k]);
    for (const k of flagsDe(m)) p[k] = true;
    p.inmuebles = (m.capitalInmobiliario || []).map(i => {
      const amort = n(i.amortizacion);
      return { ingresos: n(i.ingresos), financieros: n(i.gastosFinancieros),
        gastos: i.otrosGastos != null ? n(i.otrosGastos) : red2(n(i.gastosDeducibles) - amort), amortizacion: amort,
        tipo: i.arrendamientoVivienda ? (i.tipoArrendamiento || "general") : "no_vivienda" };
    });
    const imp = m.imputacionInmobiliaria ? [].concat(m.imputacionInmobiliaria) : [];
    for (const x of imp) {
      if (x.revisado10Anios) p.catastralRevisado += n(x.valorCatastral); else p.catastralOtro += n(x.valorCatastral);
    }
    if (ac) {
      p.actMetodo = ["objetiva", "directa_normal", "directa_especial"].includes(ac.metodo) ? ac.metodo : "directa_simplificada";
      if (ac.metodo === "directa_especial") p.actTipoEspecial = ac.tipoEspecial || "general";
      if (p.actMetodo === "objetiva") p.actModulos = n(ac.rendimientoNetoModulos);
      else if (ac.ingresos != null) { p.actIngresos = n(ac.ingresos); p.actGastos = n(ac.gastos); }
      else { p.actIngresos = n(ac.rendimientoNetoPrevio); p.actGastos = 0; }
      p.actInicio = !!ac.inicioActividad;
    }
    p.ventas = (m.ganancias || []).filter(g => g.esTransmision !== false).map(g => ({
      tipo: g.tipoElemento || "accion_cotizada", adquisicion: n(g.valorAdquisicion), transmision: n(g.valorTransmision),
      fechaAdq: g.fechaAdquisicion || "", fechaTrans: g.fechaTransmision || "", exenta: !!g.exenta }));
    return p;
  }
  function gastosLibres(m) {
    const g = {};
    for (const [k, v] of Object.entries(m || {})) if (!CONOCIDOS.has(k) && typeof v === "number") g[snake(k)] = v;
    return g;
  }
  function estadoDesdeHogar(h) {
    const e = estadoInicial();
    const ms = h.miembros || [];
    const d1 = ms.find(m => m.rol === "declarante"), d2 = ms.find(m => m.rol === "conyuge");
    e.territorio = h.territorio || e.territorio;
    e.municipio = h.municipioHabitantes != null ? String(h.municipioHabitantes) : "";
    e.despoblada = !!h.zonaDespoblada;
    e.nivelDespoblacion = ["intensa", "extrema"].includes(h.nivelDespoblacion) ? h.nivelDespoblacion : "riesgo";
    e.pareja = d2 ? "si" : "no";
    e.personas.d1 = personaDesdeMiembro(d1);
    e.personas.d2 = d2 ? personaDesdeMiembro(d2) : personaInicial(0);
    e.gastos = gastosLibres(d1);
    e.hijos = ms.filter(m => m.rol === "descendiente").map(m => ({ edad: n(m.edad), discapacidad: m.discapacidad || "no",
      compartida: m.convivenciaMeses != null && n(m.convivenciaMeses) < 6, rentas: n(m.rentasPropias), gastos: gastosLibres(m),
      ...(m.anioAdopcion != null ? { anioAdopcion: n(m.anioAdopcion) } : {}),
      ...(m.mesNacimiento != null ? { mesNacimiento: n(m.mesNacimiento) } : {}),
      ...(m.mesesGuarderia != null ? { mesesGuarderia: n(m.mesesGuarderia) } : {}),
      ...(m.diasMenorSeis != null ? { diasMenorSeis: n(m.diasMenorSeis) } : {}),
      ...Object.fromEntries(flagsDe(m).map(k => [k, true])) }));
    e.ascendientes = ms.filter(m => m.rol === "ascendiente").map(m => ({ edad: n(m.edad), discapacidad: m.discapacidad || "no", rentas: n(m.rentasPropias),
      ...Object.fromEntries(flagsDe(m).map(k => [k, true])) }));
    e.familiaNumerosa = h.familiaNumerosa || "no";
    e.fnReciente = !!h.familiaNumerosaReciente;
    e.tituloMonoparental = h.tituloMonoparental || "no";
    e.partoMultiple = !!h.partoMultiple;
    e.mesesFn = h.mesesFamiliaNumerosa != null ? n(h.mesesFamiliaNumerosa) : 0;
    const madre = [d1, d2].find(m => m && m.mesRequisitoMaternidad != null);
    e.mesAltaMaternidad = madre ? n(madre.mesRequisitoMaternidad) : 0;
    return e;
  }

  // ---- lecturas del hogar para el resultado ------------------------------------------------
  const declarantes = h => h.miembros.filter(m => m.rol === "declarante" || m.rol === "conyuge");
  function retencionesHogar(h) { return red2(declarantes(h).reduce((s, m) => s + n(m.retenciones), 0)); }
  // ingresos del hogar para la barra de reparto: brutos del trabajo y del ahorro, netos de
  // alquileres y actividades (lo que queda tras sus gastos) y ganancias positivas
  function ingresosBrutos(h) {
    let s = 0;
    for (const m of declarantes(h)) {
      if (m.trabajo) s += n(m.trabajo.dinerarias) + n(m.trabajo.especie);
      if (m.capitalMobiliario) s += n(m.capitalMobiliario.intereses) + n(m.capitalMobiliario.dividendos) + n(m.capitalMobiliario.seguros);
      for (const i of m.capitalInmobiliario || []) s += Math.max(0, n(i.ingresos) - n(i.gastosFinancieros) - n(i.gastosDeducibles));
      if (m.actividades) s += Math.max(0, m.actividades.metodo === "objetiva" ? n(m.actividades.rendimientoNetoModulos) : n(m.actividades.rendimientoNetoPrevio));
      for (const g of m.ganancias || []) if (!g.exenta) s += Math.max(0, n(g.valorTransmision) - n(g.valorAdquisicion));
      s += Math.max(0, n(m.gananciasPerdidasNoTransmision));
    }
    return red2(s);
  }

  // ---- validaciones amables ----------------------------------------------------------------
  // devuelve [{ k: ruta del campo o null, texto }]; los negativos ya se toman como 0
  function avisos(e, ctx) {
    ctx = ctx || {};
    const ej = ctx.ejercicio || 2025, out = [];
    const quien = id => e.pareja === "si" ? (id === "d1" ? "Tú: " : "Tu pareja: ") : "";
    const ids = e.pareja === "si" ? ["d1", "d2"] : ["d1"];
    const negativo = (obj, ruta, q) => {
      for (const [k, v] of Object.entries(obj)) {
        if (typeof v === "number" && v < 0 && !["actModulos"].includes(k)) out.push({ k: ruta + k, texto: (q || "") + "no se admiten importes negativos: se toma 0." });
      }
    };
    for (const id of ids) {
      const p = e.personas[id], r = `personas.${id}.`, q = quien(id);
      negativo(p, r, q);
      const sal = pos(p.salario), ss = cotizaciones(p, ctx);
      if (pos(p.edad) && (p.edad < 16 || p.edad > 110)) out.push({ k: r + "edad", texto: q + "revisa la edad." });
      if (sal > 0 && ss > sal * 0.1 + 100) out.push({ k: r + "ss", texto: q + "las cotizaciones superan el 10 % del bruto; lo normal es en torno al 6,5 %." });
      if (sal > 0 && sal < 1000) out.push({ k: r + "salario", texto: q + "el salario es el bruto de todo el año, no el de un mes." });
      if (pos(p.otrosPagadores) > sal) out.push({ k: r + "otrosPagadores", texto: q + "lo cobrado de otros pagadores no puede superar el total del salario." });
      const ingresos = sal + pos(p.especie) + pos(p.intereses) + pos(p.dividendos) + pos(p.seguros) + pos(p.actIngresos) +
        (p.inmuebles || []).reduce((s, i) => s + pos(i.ingresos), 0);
      if (pos(p.retenciones) > 0 && pos(p.retenciones) > ingresos * 0.5) out.push({ k: r + "retenciones", texto: q + "las retenciones superan la mitad de los ingresos: revisa el importe." });
      if (pos(p.planIndividual) > 1500 && !pos(p.planEmpresa)) out.push({ k: r + "planIndividual", texto: q + "solo reducen la base 1.500 € de aportación propia (más si tu empresa aporta)." });
      if (pos(p.otrosGastos) > 2000) out.push({ k: r + "otrosGastos", texto: q + "estos gastos (cuotas sindicales, colegio profesional, defensa jurídica) suelen ser pequeños; los 2.000 € generales ya se aplican solos." });
      (p.inmuebles || []).forEach((i, j) => {
        negativo(i, `${r}inmuebles.${j}.`, q);
        if (pos(i.financieros) > pos(i.ingresos)) out.push({ k: `${r}inmuebles.${j}.financieros`, texto: `${q}inmueble ${j + 1}: los intereses y la reparación solo se deducen hasta los ingresos; el exceso, en los cuatro años siguientes.` });
      });
      (p.ventas || []).forEach((v, j) => {
        negativo(v, `${r}ventas.${j}.`, q);
        if (v.fechaTrans && !String(v.fechaTrans).startsWith(String(ej))) out.push({ k: `${r}ventas.${j}.fechaTrans`, texto: `${q}venta ${j + 1}: la fecha de venta debería ser de ${ej}.` });
        if (v.fechaAdq && v.fechaTrans && v.fechaAdq > v.fechaTrans) out.push({ k: `${r}ventas.${j}.fechaAdq`, texto: `${q}venta ${j + 1}: la compra es posterior a la venta.` });
        if ((pos(v.transmision) || pos(v.adquisicion)) && !v.fechaAdq) out.push({ k: `${r}ventas.${j}.fechaAdq`, texto: `${q}venta ${j + 1}: indica la fecha de compra (cuenta si es anterior a 1995).` });
      });
    }
    (e.hijos || []).forEach((h, j) => {
      negativo(h, `hijos.${j}.`);
      if (n(h.edad) >= 25 && (h.discapacidad || "no") === "no") out.push({ k: `hijos.${j}.edad`, texto: `Hijo ${j + 1}: con 25 años o más solo da derecho al mínimo si tiene discapacidad.` });
      if (pos(h.rentas) > 8000) out.push({ k: `hijos.${j}.rentas`, texto: `Hijo ${j + 1}: con más de 8.000 € de rentas propias no da derecho al mínimo por descendientes.` });
    });
    (e.ascendientes || []).forEach((a, j) => {
      negativo(a, `ascendientes.${j}.`);
      if (n(a.edad) < 65 && (a.discapacidad || "no") === "no") out.push({ k: `ascendientes.${j}.edad`, texto: `Ascendiente ${j + 1}: con menos de 65 años solo cuenta si tiene discapacidad.` });
      if (pos(a.rentas) > 8000) out.push({ k: `ascendientes.${j}.rentas`, texto: `Ascendiente ${j + 1}: con más de 8.000 € de rentas propias no da derecho al mínimo.` });
    });
    if (e.familiaNumerosa !== "no" && (e.hijos || []).length < 2) out.push({ k: "familiaNumerosa", texto: "La familia numerosa suele tener al menos dos o tres hijos: añádelos en la lista." });
    return out.map(a => ({ k: a.k, texto: a.texto.charAt(0).toUpperCase() + a.texto.slice(1) }));
  }

  // ---- gastos con deducción autonómica que pide cada territorio ------------------------------
  const ETIQUETAS = {
    gastos_guarderia: "Guardería o escuela infantil",
    gastos_idiomas_informatica: "Clases de idiomas o informática",
    gastos_idiomas_extranjeros: "Clases extraescolares de idiomas",
    gastos_libros_texto: "Libros de texto y material escolar",
    ayudas_libros_texto: "Becas y ayudas públicas recibidas este año por esos libros, material o estudios de este hijo",
    gastos_clases_refuerzo: "Clases de refuerzo o apoyo fuera del colegio",
    cuotas_ss_empleada_hogar: "Cotizaciones a la Seguridad Social de empleada del hogar",
    gastos_empleada_hogar: "Salario de la persona que cuida de tus hijos en casa",
    gastos_escuela_infantil_cyl: "Escuela infantil o guardería (hijos de 0 a 3 años)",
    gastos_cuidado_hijos: "Cuidado de hijos pequeños (guardería o cuidador)",
    gastos_conciliacion_menores: "Cuidado de hijos menores de 6 años",
    gastos_deporte: "Gimnasio, clubes y actividades deportivas",
    intereses_hipoteca_vivienda_habitual: "Intereses de la hipoteca de tu vivienda habitual",
    gastos_veterinarios: "Veterinario de tu animal de compañía (vacunas, desparasitación, esterilización)",
    gastos_emancipacion: "Gastos de emancipación (mudanza, mobiliario, fianza)",
    gastos_estudios_no_superiores: "Gastos de estudios no universitarios de tus hijos",
    gastos_enfermedad: "Gastos de enfermedad (consultas, dentista, óptica)",
    gastos_escolaridad: "Escolaridad en educación obligatoria",
    gastos_idiomas: "Clases de idiomas extranjeros",
    gastos_vestuario_escolar: "Uniformes y vestuario escolar",
    gastos_internet: "Conexión a internet (jóvenes emancipados)",
    gastos_luz_gas: "Luz y gas de la vivienda (jóvenes emancipados)",
    gastos_abonos_culturales: "Abonos culturales (teatro, música, cine)",
    rehabilitacion_vivienda_pagos: "Obras de rehabilitación de tu vivienda habitual",
    donativos_lengua_catalana: "Donativos para el fomento de la lengua catalana",
    donativos_investigacion: "Donativos a centros de investigación",
    inversion_angel_inversor: "Inversión en empresas de nueva creación",
    inversion_angel_inversor_universidades: "Inversión en empresas de nueva creación creadas o participadas por universidades o centros de investigación",
    inversion_cooperativas_cat: "Aportaciones al capital de cooperativas",
    intereses_prestamo_estudios: "Intereses de un préstamo para estudios universitarios (tuyos, de tu cónyuge o de tus hijos)",
    matricula_estudios_joven: "Matrícula de grado o FP superior, si tienes menos de 30 años y trabajas (al menos 300 días de alta)",
    exceso_intereses_hipoteca_euribor: "Hipoteca variable: lo que has pagado de más en intereses respecto del euríbor de diciembre de 2022 (vivienda de hasta 390.000 €)",
    donativos_fundaciones_madrid: "Donativos a fundaciones y clubes deportivos inscritos en la Comunidad de Madrid",
    gastos_arrendador_vivienda: "Si alquilas una vivienda: reparaciones, contrato, seguros y certificado energético",
    viviendas_vacias_arrendadas: "Viviendas que llevaban un año vacías y alquilaste este año (si tienes una parte, pon la parte: 0,5)",
    personas_acogidas_mayores: "Personas mayores de 65 años o con discapacidad que acoges sin cobrar (no familiares si son mayores)",
    personas_acogidas_mayores_65: "Personas mayores de 65 años que acoges sin cobrar ni ayudas (sin parentesco hasta el tercer grado)",
    precio_adquisicion_vivienda_nacimiento: "Precio de la vivienda comprada desde 2023 en los tres años siguientes a nacer o adoptar un hijo (con gastos e impuestos)",
    precio_adquisicion_vivienda_despoblacion: "Precio de la vivienda comprada desde 2024, con menos de 35 años, en un municipio de menos de 2.500 habitantes",
    inversion_nueva_creacion_md: "Inversión en acciones de empresas nuevas o recientes de Madrid",
    inversion_laborales_cooperativas_md: "Inversión en sociedades laborales o cooperativas",
    inversion_universidades_md: "Inversión en empresas de universidades o centros de investigación",
    inversion_mab: "Inversión en empresas en expansión del mercado alternativo bursátil",
    inversion_nuevo_residente_md: "Inversiones al trasladarte a Madrid desde el extranjero (sin residir en España los cinco años anteriores)",
    pagos_vivienda_habitual_an: "Compra o rehabilitación de tu vivienda habitual, si tienes menos de 35 años o es vivienda protegida: lo pagado este año (con la hipoteca: capital, intereses y gastos)",
    gastos_defensa_juridica_laboral: "Abogado en un juicio laboral (despido, fin de contrato o reclamación de cantidades)",
    donativos_ecologicos_an: "Donativos a entidades de defensa del medio ambiente inscritas en Andalucía",
    inversion_nueva_creacion_an: "Inversión en acciones de empresas andaluzas nuevas o que amplían capital",
    inversion_universidades_an: "Inversión en empresas creadas o participadas por universidades o centros de investigación",
    pagos_adquisicion_vivienda_habitual: "Compra o rehabilitación de tu vivienda habitual: lo pagado este año (entrada, cuotas de la hipoteca con sus intereses y gastos)",
    pagos_adquisicion_vivienda_sin_intereses: "Compra de tu vivienda habitual: lo pagado este año sin contar los intereses (entrada, capital de la hipoteca y gastos)",
    pagos_nueva_vivienda_familia_numerosa: "Familia numerosa: compra de una vivienda habitual más grande (10 % más de superficie) o ampliación, en los 5 años siguientes a serlo o a nacer o adoptar un hijo: lo pagado este año",
    alquiler_traslado_actividad_vc: "Alquiler de una vivienda por trabajar en otro municipio, a más de 50 km de donde vivías (si no lo paga la empresa)",
    alquiler_traslado_isla_ib: "Alquiler de una vivienda por traslado temporal de tu empresa a otra isla (hasta 3 años)",
    donativos_ecologicos_investigacion_ar: "Donativos a entidades aragonesas de medio ambiente o de investigación científica",
    inversion_economia_social: "Aportaciones para ser socio de cooperativas u otras entidades de economía social de tu comunidad",
    inversion_nueva_creacion: "Inversión en acciones de empresas nuevas o que amplían capital, con sede en tu comunidad",
    gastos_certificacion_forestal: "Certificación de gestión forestal sostenible de tus montes",
    adquisicion_vehiculo_electrico: "Compra de un vehículo eléctrico o híbrido enchufable nuevo (lo pagado este año, sin ayudas)",
    gastos_vitales_joven: "Gastos de vivienda, suministros, estudios, transporte, tecnología, deporte y cultura hechos con 35 años o menos (si cumples 36 este año, solo los anteriores a tu cumpleaños)",
    ayudas_principado_guarderia: "Ayudas del Principado de Asturias recibidas este año por el cuidado de este hijo (conciliación, 0 a 3 años)",
    anualidades_alimentos_exentas: "Anualidades por alimentos exentas que recibes para tus hijos (fijadas por resolución judicial)",
    donativos_tercer_sector: "Donativos a entidades del tercer sector de acción social",
    donativos_ecologicos: "Donativos a entidades de defensa del medio ambiente de tu comunidad",
    donativos_patrimonio_cultural: "Donativos para conservar el patrimonio cultural o histórico de tu comunidad",
    donativos_cultura_deporte: "Donativos a entidades culturales, deportivas o de investigación de tu comunidad (o patrocinio de deportistas)",
    obras_mejora_vivienda_cb: "Obras de mejora en viviendas de tu propiedad en Cantabria (eficiencia, accesibilidad, instalaciones)",
    obras_mejora_pendientes_cb: "Obras de mejora pagadas en 2023 o 2024 que no pudiste deducir por pasar del límite",
    gastos_idiomas_extraescolares_cb: "Clases de idiomas extraescolares de tus hijos en edad de enseñanza obligatoria (pagadas sin efectivo)",
    donaciones_economia_social_actividad_cb: "Donaciones a cooperativas u otras entidades de economía social de Cantabria para su actividad",
    donaciones_economia_social_fomento_cb: "Donaciones a entidades de economía social de Cantabria para fomentar y difundir la economía social",
    donativos_fundaciones_cb: "Donativos a fundaciones de Cantabria o a asociaciones de apoyo a personas con discapacidad",
    donativos_cantabria_coopera: "Donativos al Fondo Cantabria Coopera",
    donativos_cooperacion_social_cm: "Donativos a entidades de cooperación internacional, lucha contra la pobreza o ayuda a personas con discapacidad",
    donativos_fundaciones_cyl: "Donativos a fundaciones de Castilla y León o para su patrimonio histórico o natural",
    intereses_prestamo_master_agaur: "Intereses de préstamos de la AGAUR para estudios de máster o doctorado",
    gastos_alta_internet: "Internet de alta velocidad contratado este año por primera vez (alta y cuotas)",
    donativos_mecenazgo: "Donativos a proyectos de mecenazgo de tu comunidad",
    donativos_investigacion_biosanitaria: "Donativos para investigación biosanitaria",
    gastos_gafas_hijos: "Gafas graduadas o lentillas de tus hijos menores de 12 años",
    gastos_enfermedades_raras: "Tratamiento y cuidado de una enfermedad rara (tuya o de tu familia)",
    gastos_patrimonio_historico_propio: "Obras de conservación en bienes del patrimonio histórico de tu propiedad",
    gastos_ela: "Diagnóstico y tratamiento de la ELA (tuya o de tu familia)",
    cuotas_organizacion_agraria: "Cuotas a una organización profesional agraria",
    gastos_bucodental: "Dentista (tratamientos no estéticos)",
    gastos_salud_mental: "Atención de salud mental (psicología, psiquiatría)",
    empleo_incremento_plantilla: "Empleos creados en la empresa en la que inviertes: aumento de plantilla (personas/año)",
    empleo_contratos_autonomos_dependientes: "Contratos con autónomos económicamente dependientes de esa empresa",
    empleo_altas_familiares_colaboradores: "Altas de familiares colaboradores en esa empresa",
    gastos_gafas_lentillas: "Gafas graduadas, lentillas y líquidos de limpieza",
    ayudas_alquiler_vivienda: "Ayudas públicas que has cobrado por el alquiler de este año (por ejemplo, el bono alquiler joven)",
    pagos_vivienda_joven_rural_cyl: "Compra o rehabilitación de tu primera vivienda en un municipio pequeño, si tienes menos de 36 años: lo pagado este año (con la hipoteca: capital, intereses y gastos), hasta 10.000 €",
    rehabilitacion_subvencionada_cyl: "Obras de eficiencia energética, ahorro de agua o accesibilidad de tu vivienda habitual con subvención de un plan de vivienda: lo pagado, si cobras la subvención este año",
    rehabilitacion_alquiler_rural_cyl: "Rehabilitación de una vivienda de un municipio pequeño para alquilarla (hasta 300 € al mes): lo pagado en las obras",
    inversion_patrimonio_cyl: "Obras de restauración o rehabilitación de inmuebles de interés cultural, o actuaciones en espacios naturales protegidos (Red Natura 2000), de tu propiedad en Castilla y León",
    pagos_vivienda_nueva_construccion_cyl: "Vivienda nueva comprada con visado del proyecto entre septiembre de 2011 y diciembre de 2012: lo pagado este año (régimen transitorio)",
    ayudas_vehiculo_electrico: "Ayudas públicas (plan MOVES) que has cobrado o vas a cobrar por ese vehículo eléctrico",
    deduccion_da58_otro_ejercicio: "Deducción estatal por ese mismo vehículo eléctrico que ya aplicaste en otro año (si pagaste una parte a cuenta antes de matricularlo)"
  };
  // campos que se cuentan por unidades, no en euros
  const UNIDADES = new Set(["empleo_incremento_plantilla", "empleo_contratos_autonomos_dependientes", "empleo_altas_familiares_colaboradores", "viviendas_vacias_arrendadas", "personas_acogidas_mayores", "personas_acogidas_mayores_65"]);
  // campos poco frecuentes: se agrupan en un desplegable para no alargar el paso de gastos
  const POCO_FRECUENTES = new Set(["exceso_intereses_hipoteca_euribor", "viviendas_vacias_arrendadas", "personas_acogidas_mayores", "personas_acogidas_mayores_65",
    "gastos_arrendador_vivienda", "donativos_fundaciones_madrid", "precio_adquisicion_vivienda_nacimiento",
    "precio_adquisicion_vivienda_despoblacion", "inversion_nueva_creacion_md", "inversion_laborales_cooperativas_md",
    "inversion_universidades_md", "inversion_mab", "inversion_nuevo_residente_md", "gastos_defensa_juridica_laboral",
    "donativos_ecologicos_an", "inversion_nueva_creacion_an", "inversion_universidades_an",
    "pagos_nueva_vivienda_familia_numerosa", "alquiler_traslado_actividad_vc", "alquiler_traslado_isla_ib",
    "donativos_ecologicos_investigacion_ar", "inversion_economia_social", "inversion_nueva_creacion", "empleo_incremento_plantilla", "empleo_contratos_autonomos_dependientes", "empleo_altas_familiares_colaboradores", "gastos_certificacion_forestal", "adquisicion_vehiculo_electrico", "donativos_tercer_sector", "donativos_ecologicos", "donativos_patrimonio_cultural", "donativos_cultura_deporte", "obras_mejora_vivienda_cb", "obras_mejora_pendientes_cb", "donaciones_economia_social_actividad_cb", "donaciones_economia_social_fomento_cb", "donativos_fundaciones_cb", "donativos_cantabria_coopera", "donativos_cooperacion_social_cm", "donativos_fundaciones_cyl", "ayudas_alquiler_vivienda", "pagos_vivienda_joven_rural_cyl", "rehabilitacion_subvencionada_cyl", "rehabilitacion_alquiler_rural_cyl", "inversion_patrimonio_cyl", "pagos_vivienda_nueva_construccion_cyl", "ayudas_vehiculo_electrico", "deduccion_da58_otro_ejercicio", "intereses_prestamo_master_agaur", "gastos_alta_internet", "donativos_mecenazgo", "donativos_investigacion_biosanitaria", "gastos_enfermedades_raras", "gastos_patrimonio_historico_propio", "gastos_ela", "cuotas_organizacion_agraria", "anualidades_alimentos_exentas"]);
  const etiqueta = c => ETIQUETAS[c] || c.replace(/_/g, " ").replace(/^./, m => m.toUpperCase());
  // circunstancias personales (sí/no) que piden algunas deducciones autonómicas (tipo
  // `fija_por_persona_flag`): se preguntan a cada persona del hogar solo en esos territorios
  const FLAGS_PERSONA = {
    enfermedad_celiaca: "Enfermedad celíaca diagnosticada (con informe médico oficial)",
    dependencia: "Grado de dependencia reconocido",
    discapacidad_intelectual_mental: "Discapacidad intelectual o mental reconocida de manera permanente (grado de 33 % o más)",
    acogimiento_familiar: "Está en acogimiento familiar (más de 183 días del año)",
    adopcion_internacional: "Adoptado este año en adopción internacional",
    alta_censo_primera_vez: "Alta por primera vez como autónomo este año (censo de Hacienda), menos de 35 años",
    cambio_residencia_despoblacion: "Traslado, este año o el anterior y con menos de 35 años, a un municipio de menos de 2.500 habitantes",
    convive_hermano_dependiente: "Convive con un hermano con discapacidad, o mayor de 65 años y dependiente, con rentas de hasta 8.000 €",
    victima_violencia_terrorismo: "Víctima de violencia doméstica o de terrorismo (con reconocimiento oficial)",
    vivienda_protegida: "La vivienda habitual que compras o rehabilitas tiene la calificación de protegida",
    primera_vivienda: "La vivienda habitual que compras es tu primera vivienda (no has tenido antes la mitad o más de otra)",
    vivienda_nueva_construccion: "Compras una vivienda nueva (primera venta en los 3 años siguientes a la obra nueva) o rehabilitas la tuya",
    compra_vivienda_en_ejercicio: "Has comprado o rehabilitado la vivienda habitual este año",
    hipoteca_interes_variable: "La hipoteca de tu vivienda habitual es a tipo variable",
    victima_terrorismo: "Víctima del terrorismo, o cónyuge o hijo que convivía con ella (con reconocimiento oficial)",
    ayuda_nacimiento_cyl: "La Junta de Castilla y León te ha concedido el Bono Nacimiento (u otra ayuda de nacimiento o adopción) por este hijo; en un parto múltiple, márcalo en todos los hermanos",
    discapacidad_reconocida_posterior: "Nació en un año anterior (tiene menos de 5 años) y este año le han reconocido una discapacidad de 33 % o más",
    nacimiento_12_meses: "Nació o se adoptó el año anterior, dentro de los 12 meses de otro hijo nacido o adoptado este año",
    parto_multiple_anterior: "Hijo de un parto múltiple o adopción simultánea de los dos años anteriores, sin nuevo parto múltiple este año",
    adopcion_inscrita: "Adopción nacional inscrita este año en el Registro Civil",
    vivienda_municipio_rural_cyl: "Tu vivienda habitual está en un municipio o entidad local menor de Castilla y León de hasta 10.000 habitantes (3.000 si está a menos de 30 km de la capital de la provincia), según la lista oficial de la Junta",
    vivienda_valor_menor_150000: "La vivienda vale menos de 150.000 € a efectos del impuesto que grava su compra",
    vivienda_desde_2023: "La compraste o rehabilitaste desde el 1-1-2023 (si fue antes y ya aplicabas la deducción, también: régimen transitorio, con los requisitos que cumplías entonces)",
    patrimonio_aumenta_inversion: "Tu patrimonio al acabar el año supera al del principio al menos en lo que has invertido en la vivienda (sin contar intereses ni gastos de financiación)",
    rehabilitada_municipio_rural_cyl: "La vivienda rehabilitada está en un municipio o entidad local menor de Castilla y León de hasta 10.000 habitantes (3.000 si está a menos de 30 km de la capital de la provincia)",
    rehabilitada_valor_menor_150000: "La vivienda rehabilitada vale menos de 150.000 € a efectos del impuesto que grava su compra",
    rehabilitada_alquiler_cumple_cyl: "Los cinco años siguientes a las obras la vivienda está alquilada (u ofertada) a quien no es familiar hasta el 3.er grado, por no más de 300 € al mes y con la fianza depositada",
    vivienda_visado_2011_2012: "Es tu primera vivienda, nueva, con el visado del proyecto entre el 1-9-2011 y el 31-12-2012, y este es el año de tu primer pago o uno de los cuatro siguientes",
    usuario_residencia_publica: "Usuario de una residencia pública o concertada de la Comunidad",
    vehiculo_da58: "El vehículo eléctrico cumple los requisitos de la deducción estatal (modelo de la base del IDAE, precio máximo del plan MOVES, matriculado este año y sin uso profesional)",
    internado_centro: "No vive contigo: está internado en un centro especializado y depende económicamente de ti",
    discapacidad_psiquica: "Discapacidad psíquica reconocida (grado de 33 % o más)",
    mujer_trabajadora_alta: "Mujer dada de alta en la Seguridad Social o en una mutualidad por un trabajo por cuenta propia o ajena",
    convive_otra_persona: "Vives con otra persona adulta que no es hijo tuyo ni ascendiente que te dé derecho al mínimo (pareja de hecho, amigos, compañeros de piso…)"
  };
  // a quién se pregunta cada circunstancia (por defecto, a todos): d = declarantes, h = hijos, a = ascendientes
  const FLAG_DE = { acogimiento_familiar: "h", adopcion_internacional: "h", alta_censo_primera_vez: "d",
    cambio_residencia_despoblacion: "d", convive_hermano_dependiente: "d", victima_violencia_terrorismo: "d", vivienda_protegida: "d",
    primera_vivienda: "d", discapacidad_intelectual_mental: "d", vivienda_nueva_construccion: "d", compra_vivienda_en_ejercicio: "d", hipoteca_interes_variable: "d", victima_terrorismo: "d",
    ayuda_nacimiento_cyl: "h", discapacidad_reconocida_posterior: "h", nacimiento_12_meses: "h", parto_multiple_anterior: "h", adopcion_inscrita: "h",
    vivienda_municipio_rural_cyl: "d", vivienda_valor_menor_150000: "d", vivienda_desde_2023: "d", patrimonio_aumenta_inversion: "d",
    rehabilitada_municipio_rural_cyl: "d", rehabilitada_valor_menor_150000: "d", rehabilitada_alquiler_cumple_cyl: "d", vivienda_visado_2011_2012: "d",
    usuario_residencia_publica: "d", vehiculo_da58: "d",
    internado_centro: "h", convive_otra_persona: "d", mujer_trabajadora_alta: "d", discapacidad_psiquica: "dh" };
  const flagsPara = (ctx, quien) => ((ctx.campos && ctx.campos.persona) || []).filter(f => (FLAG_DE[f] || "dha").includes(quien));
  const flagsDe = m => Object.keys(FLAGS_PERSONA).map(camel).filter(k => m && m[k] === true);

  // { hogar: [campo], hijo: [[campo, edadMax]] }. El alquiler de la vivienda habitual tiene
  // su propio campo. En régimen común, con hijos de menos de 3 años, la guardería cuenta
  // además para el incremento de la deducción por maternidad (art. 81.2 LIRPF).
  function camposTerritorio(terr, opciones) {
    const lista = (terr && terr.deducciones_autonomicas && terr.deducciones_autonomicas.lista) || [];
    const hogar = new Map(), hijo = new Map(), persona = new Set(), extras = new Set(), prorrata = new Set();
    // `prorrateo_dias_descendientes`: se piden los días con derecho del hijo (Illes Balears, art. 6 bis.5)
    const dias = lista.some(d => d.prorrateo_dias_descendientes && d.prorrateo_dias_descendientes.campo === "dias_menor_seis");
    for (const d of lista) {
      for (const f of [d.solo_hijos_con, d.hijo_sin_convivencia_flag].concat(d.requiere_flag_contribuyente)) if (f && FLAGS_PERSONA[f]) persona.add(f);
      // circunstancias que excluyen o suman (CyL): residencia pública, ayudas de nacimiento, hijos de partos múltiples...
      for (const f of [].concat(d.excluye_flag_contribuyente || [], d.excluye_hijos_con || [], d.requiere_hijo_con || [],
        d.incremento_discapacidad_posterior || [], d.hijos_12_meses || [])) if (FLAGS_PERSONA[f]) extras.add(f);
      if (d.limite_neto_ayudas) hogar.set(d.limite_neto_ayudas, true);   // ayudas públicas que se restan del límite
      if (d.minora_deduccion_estatal_da58) {   // deducción estatal por el mismo vehículo (DA 58.ª LIRPF)
        extras.add("vehiculo_da58"); hogar.set("ayudas_vehiculo_electrico", true); hogar.set("deduccion_da58_otro_ejercicio", true);
      }
      if (d.limite_base_mas_campo) hogar.set(d.limite_base_mas_campo.campo, true);   // p. ej. anualidades por alimentos exentas (Asturias, art. 12.5)
      if (d.prorrata_meses_edad_hijo != null) prorrata.add(d.prorrata_meses_edad_hijo);
      if (d.meses_edad_rango) { prorrata.add(d.meses_edad_rango[0]); prorrata.add(d.meses_edad_rango[1] + 1); }   // mes de nacimiento (C. Valenciana, art. 4.Uno.f)
      if (d.familiar_dependencia || d.dependencia_vale) persona.add("dependencia");
      if (d.familiar_dependencia) persona.add("convive_hermano_dependiente");
      if (d.tipo === "fija_por_persona_flag") { if (FLAGS_PERSONA[d.flag]) persona.add(d.flag); continue; }
      if (d.tipo === "fija_por_miembro_uf_discapacidad" && FLAGS_PERSONA[d.flag]) persona.add(d.flag);   // discapacidad psíquica (Illes Balears, art. 6)
      if (d.tipo === "porcentaje_campos_hijo") {
        const max = d.edad_hijo_max != null ? d.edad_hijo_max : 25;
        for (const c of Object.keys(d.campos || {}).concat(d.campo_ayudas ? [d.campo_ayudas] : [])) { const prev = hijo.get(c); hijo.set(c, prev == null ? max : Math.max(prev, max)); }
        continue;
      }
      if (!d.campo || d.campo === "alquiler_vivienda_pagos") continue;
      if (d.tipo === "porcentaje_campo_hijo") {
        const prev = hijo.get(d.campo), max = d.edad_hijo_max != null ? d.edad_hijo_max : 25;
        hijo.set(d.campo, prev == null ? max : Math.max(prev, max));
        if (d.campo_ayudas) { const pa = hijo.get(d.campo_ayudas); hijo.set(d.campo_ayudas, pa == null ? max : Math.max(pa, max)); }   // ayudas por hijo (Asturias, art. 14 bis.5)
      } else if (d.tipo === "porcentaje_campo" || d.tipo === "fija_por_unidad") {
        hogar.set(d.campo, true);
        for (const c of (d.campos_adicionales || [])) hogar.set(c, true);   // p. ej. lo pendiente de años anteriores
        for (const c of Object.keys(d.base_maxima_por_unidad || {})) hogar.set(c, true);   // p. ej. los empleos creados (CyL, art. 8.3)
      }
    }
    if (opciones && opciones.menor3 && terr && terr.regimen === "comun" && !hogar.has("gastos_guarderia") && !hijo.has("gastos_guarderia"))
      hogar.set("gastos_guarderia", true);
    for (const f of extras) persona.add(f);   // al final, para no alterar el orden de las demás
    return { hogar: [...hogar.keys()], hijo: [...hijo.entries()], persona: [...persona], prorrata: [...prorrata], diasMenorSeis: dias };
  }

  // ---- plantillas -----------------------------------------------------------------------------
  const DISC = [["no", "Ninguna"], ["33_64", "33 % – 64 %"], ["65_mas", "65 % o más"]];
  const opciones = (lista, val) => lista.map(([v, t]) => `<option value="${esc(v)}"${String(val) === v ? " selected" : ""}>${esc(t)}</option>`).join("");
  const idDe = k => "f_" + k.replace(/\./g, "_");
  // ids históricos del declarante principal (los usan la portada y otras partes de app.js)
  const IDS = { "personas.d1.salario": "f-salario", "personas.d1.ss": "f-ss", "personas.d1.pension": "f-pension",
    "personas.d1.retenciones": "f-retenciones", "personas.d1.edad": "f-edad", "personas.d1.discapacidad": "f-discapacidad" };
  const idCampo = k => IDS[k] || idDe(k);

  function get(obj, ruta) { return ruta.split(".").reduce((o, k) => (o == null ? undefined : o[k]), obj); }
  function set(obj, ruta, v) {
    const ks = ruta.split("."); let o = obj;
    for (let i = 0; i < ks.length - 1; i++) { if (o[ks[i]] == null) o[ks[i]] = {}; o = o[ks[i]]; }
    o[ks[ks.length - 1]] = v;
  }

  function importe(e, k, etq, ayuda, extra) {
    const v = get(e, k), id = idCampo(k);
    return `<div class="campo"><label for="${id}">${etq}</label>
      <div class="con-sufijo"><input type="text" data-importe id="${id}" data-k="${k}" min="0" step="${(extra && extra.step) || 10}" inputmode="decimal" value="${imp(n(v))}"${ayuda ? ` aria-describedby="${id}-ay"` : ""}><span>€</span></div>
      ${ayuda ? `<p class="ayuda" id="${id}-ay">${ayuda}</p>` : ""}</div>`;
  }
  function numero(e, k, etq, attrs, ayuda) {
    const id = idCampo(k);
    return `<div class="campo"><label for="${id}">${etq}</label><input type="number" id="${id}" data-k="${k}" ${attrs || ""} inputmode="numeric" value="${n(get(e, k))}">${ayuda ? `<p class="ayuda">${ayuda}</p>` : ""}</div>`;
  }
  function casilla(e, k, texto) {
    const id = idCampo(k);
    return `<label class="casilla"><input type="checkbox" id="${id}" data-k="${k}"${get(e, k) ? " checked" : ""}> <span>${texto}</span></label>`;
  }
  function selector(e, k, etq, lista, ayuda) {
    const id = idCampo(k);
    return `<div class="campo"><label for="${id}">${etq}</label><select id="${id}" data-k="${k}">${opciones(lista, get(e, k))}</select>${ayuda ? `<p class="ayuda">${ayuda}</p>` : ""}</div>`;
  }
  function fecha(e, k, etq) {
    const id = idCampo(k);
    return `<div class="campo"><label for="${id}">${etq}</label><input type="date" id="${id}" data-k="${k}" value="${esc(get(e, k) || "")}"></div>`;
  }
  // sección desplegable: abierta si la persona la abrió o si ya tiene datos
  function desplegable(id, titulo, conDatos, abiertos, cuerpo, resumen) {
    const abierto = abiertos.has(id) || (conDatos && !abiertos.has("!" + id));
    return `<details class="mas seccion-form" data-sec="${id}"${abierto ? " open" : ""}><summary>${titulo}${conDatos ? ' <span class="chip chip-datos">con datos</span>' : ""}</summary>
      ${resumen ? `<p class="ayuda seccion-ayuda">${resumen}</p>` : ""}${cuerpo}</details>`;
  }

  function htmlDatosPersonales(e, id, ctx) {
    const r = `personas.${id}.`, p = e.personas[id], tu = id === "d1";
    let h = `<div class="rejilla2">${numero(e, r + "edad", tu ? "Tu edad" : "Su edad", 'min="16" max="110" step="1"')}
      ${selector(e, r + "discapacidad", "Discapacidad reconocida", DISC)}</div>`;
    if (p.discapacidad !== "no") {
      h += casilla(e, r + "movilidadReducida", "Movilidad reducida o necesidad de ayuda para desplazarse") +
        casilla(e, r + "ayudaTerceros", "Necesita ayuda de terceras personas (o grado de dependencia)");
    }
    // «vives con otra persona» solo tiene sentido para quien tiene hijos y no tiene pareja (familia monoparental)
    for (const f of flagsPara(ctx, "d")) if (f !== "convive_otra_persona" || (tu && e.hijos.length && e.pareja !== "si")) h += casilla(e, r + camel(f), FLAGS_PERSONA[f]);
    if (p.mujerTrabajadoraAlta && flagsPara(ctx, "d").includes("mujer_trabajadora_alta"))
      h += numero(e, r + "diasAltaSs", `Días de alta en ${ctx.ejercicio}`, 'min="0" max="366" step="1"', "Déjalo en 0 si estuviste de alta todo el año.");
    h += casilla(e, r + "desempleado", tu ? "Estoy en desempleo e inscrito como demandante de empleo" : "Está en desempleo e inscrito como demandante de empleo");
    if (p.desempleado) h += numero(e, r + "mesesDesempleo", `Meses de ${ctx.ejercicio} en desempleo`, 'min="1" max="12" step="1"');
    return h;
  }

  function tiposArrendamiento(regimen) {
    if (regimen === "foral_pais_vasco") return [["no_vivienda", "No es vivienda (local, garaje, temporada)"], ["vivienda_habitual", "Vivienda habitual del inquilino (bonificación 30 %)"],
      ["zona_tensionada", "Vivienda en zona tensionada (70 %)"], ["programas_publicos", "Vivienda en programas públicos de alquiler (70 %)"]];
    // Navarra (art. 25.2): reducción solo con el contrato inscrito en el Registro de Contratos de
    // Arrendamiento de Vivienda de Navarra
    if (regimen === "foral_navarra") return [["no_vivienda", "No es vivienda (local, garaje, temporada)"],
      ["general", "Vivienda sin contrato registrado o fuera de zona tensionada"], ["zona_tensionada", "Vivienda en zona tensionada con contrato registrado (50 %)"],
      ["bolsa_publica", "A través de Nasuvinsa, la bolsa pública de alquiler (70 %)"], ["bolsa_publica_zona_tensionada", "Nasuvinsa en zona tensionada (90 %)"]];
    return [["no_vivienda", "No es vivienda (local, garaje, temporada)"], ["general", "Vivienda: reducción general del 50 %"],
      ["zona_tensionada_bajada", "Zona tensionada con rebaja de la renta (90 %)"], ["joven_o_admon", "Primer alquiler a joven de 18 a 35 años o a la Administración (70 %)"],
      ["rehabilitacion", "Vivienda rehabilitada en los dos años anteriores (60 %)"]];
  }

  function htmlIngresos(e, id, ctx, abiertos) {
    const r = `personas.${id}.`, p = e.personas[id], tu = id === "d1", ej = ctx.ejercicio, reg = ctx.regimen;
    const ssAuto = !p.ssManual;
    const ssVal = cotizaciones(p, ctx);
    let h = `<h3 class="subtitulo-form">Trabajo o pensión</h3>
      ${importe(e, r + "salario", "Salario o pensión bruta anual", "Retribuciones dinerarias íntegras del certificado de retenciones de tu empresa o de la Seguridad Social.", { step: 100 })}
      ${casilla(e, r + "pension", "Es una pensión de jubilación de la Seguridad Social")}
      ${reg === "foral_navarra" ? casilla(e, r + "pensionViudedad", "Es una pensión de viudedad") : ""}
      ${reg === "foral_navarra" && (p.pension || p.pensionViudedad) ? casilla(e, r + "complementoMinimos", "La pensión lleva complemento a mínimos") : ""}
      ${reg === "foral_navarra" && p.pensionViudedad ? casilla(e, r + "pensionSovi", "Es una pensión del SOVI") : ""}
      ${reg === "foral_navarra" ? importe(e, r + "prestacionNacimiento", "Prestación por nacimiento y cuidado de menor cobrada", "Súmala también al salario: en Navarra tributa, y se deduce el 25 % (menos con rentas de más de 30.000 €).", { step: 100 }) : ""}
      <div class="campo"><label for="${idCampo(r + "ss")}">Cotizaciones a la Seguridad Social</label>
        <div class="con-sufijo"><input type="text" data-importe id="${idCampo(r + "ss")}" data-k="${r}ss" min="0" step="10" inputmode="decimal" value="${imp(ssVal)}" aria-describedby="${idCampo(r + "ss")}-ay"><span>€</span></div>
        <p class="ayuda" id="${idCampo(r + "ss")}-ay">${ssAuto ? `Estimadas con los tipos del trabajador de ${ej} (contrato indefinido). Cámbialas si las conoces: vienen en tu certificado de retenciones.`
          : `Importe introducido. <button class="btn btn-txt btn-sm" type="button" data-accion="ss-auto" data-p="${id}">Volver a estimarlas</button>`}</p></div>
      ${importe(e, r + "retenciones", "Retenciones e ingresos a cuenta del año", "Suma las de todos tus certificados (trabajo, banco, alquileres) y los pagos fraccionados de los modelos 130 o 131.", { step: 50 })}`;
    const masTrabajo = pos(p.otrosPagadores) || pos(p.especie) || pos(p.otrosGastos) || p.movilidad || p.activoDiscapacidad || pos(p.irregularImporte);
    h += desplegable(id + "-trabajo", "Más datos del trabajo", masTrabajo, abiertos,
      importe(e, r + "otrosPagadores", "Del salario, lo cobrado del segundo pagador y siguientes", "Solo cambia si estás obligado a declarar.", { step: 100 }) +
      importe(e, r + "especie", "Retribución en especie (coche, seguro médico, vivienda…)", "Casilla «En especie» del certificado: valoración más ingreso a cuenta.", { step: 50 }) +
      importe(e, r + "otrosGastos", "Cuotas sindicales, colegio profesional obligatorio y defensa jurídica", reg === "comun" ? "Los 2.000 € de «otros gastos» generales ya se aplican solos." : null) +
      (reg === "comun" ? casilla(e, r + "movilidad", `Acepté un trabajo en otro municipio y cambié de residencia (movilidad geográfica, ${ej} o el año anterior)`) : "") +
      (p.discapacidad !== "no" ? casilla(e, r + "activoDiscapacidad", "Trabajador en activo con discapacidad (aumenta los gastos deducibles del trabajo)") : "") +
      `<div class="rejilla2">${importe(e, r + "irregularImporte", "Ingresos generados en más de dos años", "Indemnizaciones o bonus plurianuales: se reducen un 30 %.", { step: 100 })}
        ${numero(e, r + "irregularAnios", "Años en que se generaron", 'min="0" max="40" step="1"')}</div>`);

    const conMob = pos(p.intereses) || pos(p.dividendos) || pos(p.seguros);
    h += desplegable(id + "-mob", "¿Tienes cuentas, dividendos o seguros?", conMob, abiertos,
      `<div class="rejilla2">${importe(e, r + "intereses", "Intereses de cuentas y depósitos")}${importe(e, r + "dividendos", "Dividendos")}</div>` +
      importe(e, r + "seguros", "Rendimientos de seguros de vida o rentas", "La diferencia entre lo cobrado y lo aportado. Vienen en la información fiscal de tu banco o aseguradora."),
      "Ingresos íntegros, antes de retenciones: los da el banco en su información fiscal anual.");

    const tipos = tiposArrendamiento(reg);
    const inms = (p.inmuebles || []).map((i, j) => {
      const k = `${r}inmuebles.${j}.`;
      return `<li class="tarjeta-item"><div class="item-cab"><span class="item-n">Inmueble ${j + 1}</span>
          <button class="btn btn-txt btn-sm" type="button" data-quitar="${r}inmuebles" data-i="${j}" aria-label="Quitar inmueble ${j + 1}">Quitar</button></div>
        ${selector(e, k + "tipo", "Tipo de alquiler", tipos)}
        <div class="rejilla2">${importe(e, k + "ingresos", "Rentas cobradas en el año", null, { step: 100 })}
          ${importe(e, k + "financieros", "Intereses de la hipoteca y reparaciones", null, { step: 50 })}
          ${importe(e, k + "gastos", "IBI, comunidad, seguro y otros gastos", null, { step: 50 })}
          ${importe(e, k + "amortizacion", "Amortización", "3 % del valor de la construcción (sin el suelo).", { step: 50 })}</div></li>`;
    }).join("");
    // Navarra no tiene imputación de rentas inmobiliarias (art. 53.a TR IRPF Navarra)
    const sinImput = reg === "foral_navarra";
    const conInm = (p.inmuebles || []).length || (!sinImput && (pos(p.catastralRevisado) || pos(p.catastralOtro)));
    h += desplegable(id + "-inm", sinImput ? "¿Tienes pisos o locales alquilados?" : "¿Tienes pisos o locales alquilados, o a tu disposición?", conInm, abiertos,
      `<ul class="lista-items">${inms}</ul><button class="btn btn-sec btn-sm" type="button" data-anadir="${r}inmuebles">+ Añadir inmueble alquilado</button>` +
      (sinImput ? '<p class="ayuda">En Navarra los inmuebles vacíos o de segunda residencia no tributan: no hay imputación de rentas.</p>' : `
      <p class="gastos-titulo">Inmuebles a tu disposición (segunda residencia o vacíos)</p>
      <div class="rejilla2">${importe(e, r + "catastralRevisado", "Valor catastral revisado en los últimos diez años", "Tributa el 1,1 %.", { step: 1000 })}
        ${importe(e, r + "catastralOtro", "Valor catastral del resto", "Tributa el 2 %.", { step: 1000 })}</div>
      <p class="ayuda">Viene en el recibo del IBI. Pon tu parte (según tu porcentaje de propiedad) y, si no estuvo vacío todo el año, la proporción de días.</p>`));

    const conAct = p.actMetodo !== "no";
    // Navarra (arts. 34 a 36 TR): sin módulos desde 2021 (los sustituye la directa especial), sin
    // reducción por inicio de actividad y el 5 % de la directa simplificada sin tope
    const nv = reg === "foral_navarra";
    let act = selector(e, r + "actMetodo", "Método de estimación", [["no", "No tengo actividad económica"], ["directa_simplificada", "Estimación directa simplificada"],
      ["directa_normal", "Estimación directa normal"], nv ? ["directa_especial", "Estimación directa especial"] : ["objetiva", "Estimación objetiva (módulos)"]]);
    if (p.actMetodo === "directa_simplificada" || p.actMetodo === "directa_normal" || (nv && p.actMetodo === "directa_especial")) {
      if (p.actMetodo === "directa_especial")
        act += selector(e, r + "actTipoEspecial", "Tipo de actividad", [["general", "Otra actividad (10 %)"], ["agraria", "Agricultura, ganadería o forestal (35 %)"],
          ["transporte_mercancias", "Transporte de mercancías por carretera (45 %)"]]);
      act += `<div class="rejilla2">${importe(e, r + "actIngresos", "Ingresos del año", null, { step: 100 })}
        ${importe(e, r + "actGastos", p.actMetodo === "directa_especial" ? "Gastos deducibles, sin amortizaciones ni provisiones" : "Gastos deducibles (incluida tu cuota de autónomo)", null, { step: 100 })}</div>` +
        (p.actMetodo === "directa_simplificada" ? (nv ? '<p class="ayuda">Restamos solos los gastos de difícil justificación (5 % del rendimiento neto).</p>'
          : '<p class="ayuda">Restamos solos los gastos de difícil justificación (5 %, hasta 2.000 €).</p>') : "") +
        (p.actMetodo === "directa_especial" ? '<p class="ayuda">Restamos solos el porcentaje de gastos de la estimación directa especial (art. 36.B).</p>' : "") +
        (nv ? "" : casilla(e, r + "actInicio", "Empecé la actividad hace menos de dos años (reducción del 20 %)"));
    } else if (p.actMetodo === "objetiva") {
      act += importe(e, r + "actModulos", "Rendimiento neto de módulos", "El que resulta de los módulos de tu actividad (Orden de módulos del ejercicio).", { step: 100 });
    }
    h += desplegable(id + "-act", "¿Eres autónomo?", conAct, abiertos, act);

    const ventas = (p.ventas || []).map((v, j) => {
      const k = `${r}ventas.${j}.`;
      return `<li class="tarjeta-item"><div class="item-cab"><span class="item-n">Venta ${j + 1}</span>
          <button class="btn btn-txt btn-sm" type="button" data-quitar="${r}ventas" data-i="${j}" aria-label="Quitar venta ${j + 1}">Quitar</button></div>
        ${selector(e, k + "tipo", "Qué vendiste", [["accion_cotizada", "Acciones cotizadas"], ["fondo", "Fondos de inversión"], ["inmueble", "Un inmueble"], ["otro", "Otro bien o derecho"]])}
        <div class="rejilla2">${importe(e, k + "adquisicion", "Lo que te costó, con gastos", null, { step: 100 })}
          ${importe(e, k + "transmision", "Lo que obtuviste, menos gastos", null, { step: 100 })}
          ${fecha(e, k + "fechaAdq", "Fecha de compra")}${fecha(e, k + "fechaTrans", "Fecha de venta")}</div>
        ${v.tipo === "inmueble" ? casilla(e, k + "exenta", "Ganancia exenta (vivienda habitual vendida con 65 años o más, o reinvertida en otra vivienda habitual)") : ""}</li>`;
    }).join("");
    h += desplegable(id + "-gan", "¿Vendiste acciones, fondos o un inmueble? ¿Algún premio?", (p.ventas || []).length || pos(p.premios), abiertos,
      `<ul class="lista-items">${ventas}</ul><button class="btn btn-sec btn-sm" type="button" data-anadir="${r}ventas">+ Añadir venta</button>
      <p class="ayuda">Si compraste antes de 1995, la fecha sirve para aplicar los coeficientes de abatimiento (DT 9.ª LIRPF). Una pérdida también cuenta: pon lo que obtuviste aunque sea menos.</p>` +
      importe(e, r + "premios", "Premios, ayudas públicas y otras ganancias que no vienen de una venta", "Las loterías del Estado no van aquí: tienen su propio gravamen especial.", { step: 50 }));

    h += desplegable(id + "-red", "Planes de pensiones y pagos a tu ex o a tus hijos", pos(p.planIndividual) || pos(p.planEmpresa) || pos(p.compensatoria) || pos(p.alimentos), abiertos,
      `<div class="rejilla2">${importe(e, r + "planIndividual", reg === "foral_pais_vasco" ? "Tus aportaciones a planes de pensiones o EPSV" : "Tus aportaciones a planes de pensiones", null, { step: 100 })}
        ${importe(e, r + "planEmpresa", "Lo que aporta tu empresa a tu plan", "Viene en el certificado de retenciones; suma también como salario en especie.", { step: 100 })}</div>` +
      (reg === "foral_navarra" ? `<div class="rejilla2">${importe(e, r + "planMismoEmpresa", "De tus aportaciones, las hechas al plan de empresa", "Elevan el límite de 1.500 € según lo que aporte la empresa.", { step: 100 })}
        ${importe(e, r + "planAutonomo", "De tus aportaciones, las de autónomo a planes sectoriales o simplificados", "Elevan el límite hasta 4.250 €.", { step: 100 })}</div>
      <div class="rejilla2">${importe(e, r + "planExcesos", "Aportaciones de los cinco años anteriores que no pudiste reducir", "Por pasar del límite de aquellos años.", { step: 100 })}
        ${importe(e, r + "planConyuge", "Aportaciones al plan de tu cónyuge", "Hasta 1.000 € si gana menos de 8.500 € del trabajo y de actividades.", { step: 100 })}</div>
      <div class="rejilla2">${importe(e, r + "planDependencia", "Seguro colectivo de dependencia pagado por tu empresa", "Límite propio de 5.000 €.", { step: 100 })}</div>` : "") +
      `<div class="rejilla2">${importe(e, r + "compensatoria", "Pensión compensatoria a tu excónyuge", "Fijada por resolución judicial.", { step: 100 })}
        ${importe(e, r + "alimentos", "Anualidades por alimentos a tus hijos", "Fijadas por resolución judicial.", { step: 100 })}</div>` +
      (reg === "foral_navarra" && pos(p.alimentos) ? `<div class="rejilla2">${numero(e, r + "hijosAlimentos", "¿A cuántos hijos pagas pensión de alimentos?", 'min="1" max="10" step="1"')}
        ${numero(e, r + "hijosAlimentosDisc", "De ellos, con discapacidad del 33 % o más", 'min="0" max="10" step="1"')}</div>` : ""));

    let viv = importe(e, r + "alquiler", `Alquiler de tu vivienda habitual pagado en ${ej}`, null, { step: 50 });
    if (reg === "foral_navarra" && pos(p.alquiler) > 0) {
      const ed = n(p.edad);
      if (ed >= 23 && ed <= 35) viv += casilla(e, r + "cobraEmancipa", "Cobro la ayuda EmanciPA del Gobierno de Navarra (abono anticipado de la deducción por emancipación)");
      viv += numero(e, r + "titularesAlquiler", "Personas que firman el contrato de alquiler", 'min="1" max="10" step="1"');
    }
    if (reg === "comun") viv += importe(e, r + "hipoteca", "Hipoteca de tu vivienda habitual comprada antes de 2013", `Capital, intereses y seguros vinculados pagados en ${ej} (régimen transitorio).`, { step: 100 });
    if (reg === "foral_navarra") viv += importe(e, r + "hipoteca", "Préstamo de tu vivienda habitual comprada antes de 2013", `Capital, intereses y seguros vinculados pagados en ${ej}: deduces el 15 % (18 % con dos hijos menores, 30 % familia numerosa o monoparental), con 7.000 € de base.`, { step: 100 }) +
      importe(e, r + "viviendaIntermedia", "Préstamo de tu vivienda habitual comprada entre 2013 y 2017", "Mismos porcentajes, y la base de 7.000 € se comparte con la de antes de 2013. Solo si tus bases no llegan a 24.000 € (más con hijos o discapacidad).", { step: 100 }) +
      importe(e, r + "eficienciaEnergetica", `Pagado en ${ej} por obras de eficiencia energética del edificio de tu vivienda`, "Con certificado de eficiencia energética antes de 2026: deduces el 60 %, con 5.000 € de base al año.", { step: 100 });
    if (reg === "foral_pais_vasco") viv += importe(e, r + "compra", `Pagos por la compra de tu vivienda habitual en ${ej}`, "Deducción foral por adquisición de vivienda.", { step: 100 }) +
      importe(e, r + "cuentaVivienda", `Lo que ingresaste en ${ej} en tu cuenta vivienda`, "Depósito separado para comprar tu vivienda habitual: deduce el 18 % (23 % si tienes menos de 36 años), con una base de 8.500 € al año que comparte con la compra. Tienes 6 años para comprar (10 si la abriste con menos de 36); si no, devuelves lo deducido con intereses.", { step: 100 }) +
      casilla(e, r + "colectivoEspecial", "Pertenezco a un colectivo con deducción mayor (discapacidad de al menos el 65 %, dependencia o víctima de violencia)");
    if (reg === "comun") viv += desplegable(id + "-obras", "Obras de eficiencia energética en tu vivienda", OBRAS_DA50.some(k => pos(p[k])), abiertos,
      importe(e, r + "obrasReduccionDemanda", "Obras que reducen la demanda de calefacción y refrigeración (al menos un 7 %)", `Lo pagado, sin ayudas públicas ni efectivo, si el certificado de eficiencia energética posterior es de ${ej}: deduces el 20 %, con 5.000 € de base.`, { step: 100 }) +
      importe(e, r + "obrasConsumoEnergia", "Obras que reducen el consumo de energía primaria no renovable (30 %) o dan la clase A o B", `Igual: deduces el 40 %, con 7.500 € de base. Una misma obra no da las dos deducciones.`, { step: 100 }) +
      importe(e, r + "obrasRehabilitacionEdificio", `Tu parte de la rehabilitación energética del edificio pagada en ${ej}`, "Con certificado del edificio: deduces el 60 %, con 5.000 € de base al año.", { step: 100 }) +
      `<div class="rejilla2">${importe(e, r + "obrasRehabilitacionPendiente", "De esa rehabilitación, lo pagado antes y aún no deducido", null, { step: 100 })}
        ${importe(e, r + "obrasRehabilitacionBaseAnterior", "Base ya deducida en años anteriores por esa rehabilitación", "Entre todos los años no pasa de 15.000 €.", { step: 100 })}</div>`) +
      importe(e, r + "donativos", "Donativos a ONG y fundaciones de la Ley 49/2002", "Los que tu ONG comunica a Hacienda (certificado de donaciones).") +
      casilla(e, r + "donativosRec", `Doné a la misma entidad en ${ej - 2} y ${ej - 1} sin bajar el importe`);
    h += desplegable(id + "-viv", reg === "comun" ? "Tu vivienda y tus donativos" : "Tu vivienda", pos(p.alquiler) || pos(p.hipoteca) || pos(p.compra) || pos(p.cuentaVivienda) || pos(p.donativos) || pos(p.viviendaIntermedia) || pos(p.eficienciaEnergetica) || OBRAS_DA50.some(k => pos(p[k])), abiertos, viv);
    if (reg === "foral_navarra") {
      const otras = ["cuotasSindicales", "cuotasPartidos", "cuotasEmpleadaHogar", "mecenazgoNavarra", "inversionRenovables", "compraVehiculoElectrico", "instalacionRecarga"];
      h += desplegable(id + "-nvotras", "Otras deducciones de Navarra", otras.some(k => pos(p[k])), abiertos,
        `<div class="rejilla2">${importe(e, r + "cuotasSindicales", `Cuotas pagadas al sindicato en ${ej}`, "Deduces el 15 %, con 600 € de base, si cobras un sueldo o una pensión.")}
          ${importe(e, r + "cuotasPartidos", `Cuotas o donaciones a partidos políticos en ${ej}`, "Deduces el 15 %, con 600 € de base.")}</div>` +
        importe(e, r + "cuotasEmpleadaHogar", "Seguridad Social que pagas como empleador por quien cuida en casa a un menor de 16 años, a un mayor o a alguien con discapacidad", "Solo la parte del empleador, no la de la trabajadora. Deduces el 75 %; en pareja, la mitad cada uno.", { step: 50 }) +
        importe(e, r + "mecenazgoNavarra", "Donaciones de mecenazgo a proyectos o entidades reconocidos por el Gobierno de Navarra", "Cultura, social, deporte o medio ambiente: deduces el 80 % de los primeros 250 € y el 40 % del resto.") +
        `<div class="rejilla2">${importe(e, r + "inversionRenovables", "Placas solares u otra instalación renovable para autoconsumo, con informe de Industria", null, { step: 100 })}
          ${importe(e, r + "ayudaRenovables", "Ayuda pública exenta recibida para esa instalación", null, { step: 100 })}</div>` +
        (pos(p.inversionRenovables) ? casilla(e, r + "renSinEmisiones", "Produce electricidad sin emisiones (fotovoltaica, eólica…)") + casilla(e, r + "renBateria", "Tiene batería de más de 2 kWh") +
          casilla(e, r + "renCompartido", "Autoconsumo compartido o comunidad energética") : "") +
        `<div class="rejilla2">${importe(e, r + "compraVehiculoElectrico", `Precio de un coche o moto eléctrico o híbrido enchufable nuevo comprado en ${ej}`, null, { step: 100 })}
          ${importe(e, r + "ayudaVehiculo", "Ayuda pública exenta para comprarlo", null, { step: 100 })}</div>` +
        (pos(p.compraVehiculoElectrico) ? casilla(e, r + "vehiculoHibrido", "Es híbrido enchufable (no eléctrico puro)") +
          selector(e, r + "categoriaVehiculo", "Tipo de vehículo", [["m1_n1", "Turismo o furgoneta"], ["l1_l2", "Ciclomotor o triciclo"], ["l3_l5", "Moto"], ["l6_l7", "Cuadriciclo"]]) : "") +
        `<div class="rejilla2">${importe(e, r + "instalacionRecarga", "Punto de recarga instalado, con informe de Industria", null, { step: 100 })}
          ${numero(e, r + "potenciaRecarga", "Potencia del punto de recarga (kW)", 'min="0" step="0.1"')}</div>`);
    }
    return h;
  }

  function htmlFamilia(e, ctx) {
    const ej = ctx.ejercicio;
    const hijos = e.hijos.map((x, i) => {
      const k = `hijos.${i}.`;
      const extras = (ctx.campos.hijo || []).filter(([, max]) => n(x.edad) <= max).map(([c]) => importe(e, k + "gastos." + c, esc(etiqueta(c)))).join("");
      return `<li class="tarjeta-item"><div class="item-cab"><span class="item-n">Hijo ${i + 1}</span>
          <button class="btn btn-txt btn-sm" type="button" data-quitar="hijos" data-i="${i}" aria-label="Quitar hijo ${i + 1}">Quitar</button></div>
        <div class="rejilla2">${numero(e, k + "edad", "Edad a 31 de diciembre", 'min="0" max="40" step="1"', n(x.edad) === 0 ? `Nacido o adoptado en ${ej}` : "")}
          ${selector(e, k + "discapacidad", "Discapacidad", DISC)}</div>
        ${casilla(e, k + "compartida", "Custodia compartida con su otro progenitor (fuera de tu unidad familiar)")}
        ${flagsPara(ctx, "h").map(f => casilla(e, k + camel(f), FLAGS_PERSONA[f])).join("")}
        ${(ctx.campos.prorrata || []).includes(Math.round(n(x.edad))) || (ctx.regimen === "comun" && [0, 3].includes(Math.round(n(x.edad))))
          ? numero(e, k + "mesNacimiento", "Mes en que nació (1 a 12)", 'min="1" max="12" step="1"', Math.round(n(x.edad)) === 0
            ? "La deducción por maternidad cuenta desde el mes de nacimiento. En blanco, el año entero."
            : "Con esta edad, las deducciones por maternidad y de guardería cuentan los meses hasta que cumplió 3 años.") : ""}
        ${ctx.regimen === "comun" && n(x.edad) <= 3 ? numero(e, k + "mesesGuarderia", "Meses completos pagados de guardería o escuela infantil", 'min="0" max="12" step="1"',
          "Para el incremento de la deducción por maternidad (hasta 1.000 € al año, por meses). En blanco, todos los meses posibles.") : ""}
        ${ctx.regimen === "foral_navarra" ? numero(e, k + "anioAdopcion", "Si es adoptado, año de inscripción de la adopción", 'min="1990" max="2100" step="1"') +
          (pos(x.anioAdopcion) > 1900 && !flagsPara(ctx, "h").includes("adopcion_internacional") ? casilla(e, k + "adopcionInternacional", "Adopción internacional") : "") : ""}
        ${ctx.campos.diasMenorSeis && (n(x.edad) === 0 || n(x.edad) === 6) ? numero(e, k + "diasMenorSeis", `Días de ${ej} en los que tuvo menos de 6 años`, 'min="0" max="366" step="1"',
          n(x.edad) === 0 ? "Desde el nacimiento, la adopción o el acogimiento. Si lo dejas en 0, cuenta el año entero en la deducción por conciliación."
            : "Hasta que cumplió 6 años. Si lo dejas en 0, no cuenta en la deducción por conciliación.") : ""}
        ${importe(e, k + "rentas", "Sus rentas anuales, si tiene", "Con más de 8.000 € no da derecho al mínimo.", { step: 100 })}
        ${extras ? `<div class="item-gastos">${extras}</div>` : ""}</li>`;
    }).join("");
    const ascs = e.ascendientes.map((a, i) => {
      const k = `ascendientes.${i}.`;
      return `<li class="tarjeta-item"><div class="item-cab"><span class="item-n">Ascendiente ${i + 1}</span>
          <button class="btn btn-txt btn-sm" type="button" data-quitar="ascendientes" data-i="${i}" aria-label="Quitar ascendiente ${i + 1}">Quitar</button></div>
        <div class="rejilla2">${numero(e, k + "edad", "Edad", 'min="0" max="120" step="1"')}${selector(e, k + "discapacidad", "Discapacidad", DISC)}</div>
        ${flagsPara(ctx, "a").map(f => casilla(e, k + camel(f), FLAGS_PERSONA[f])).join("")}
        ${importe(e, k + "rentas", "Sus rentas anuales (pensión incluida)", "Con más de 8.000 € no da derecho al mínimo.", { step: 100 })}</li>`;
    }).join("");
    const nacidos = e.hijos.filter(x => Math.round(n(x.edad)) === 0).length;
    let h = `<div class="campo"><span class="etiqueta">Hijos y descendientes que viven contigo</span>
        <ul class="lista-items" aria-live="polite">${hijos}</ul>
        <button class="btn btn-sec btn-sm" type="button" data-anadir="hijos" id="btn-hijo">+ Añadir hijo</button></div>
      <div class="campo"><span class="etiqueta">Padres o abuelos que conviven contigo al menos seis meses</span>
        <ul class="lista-items" aria-live="polite">${ascs}</ul>
        <button class="btn btn-sec btn-sm" type="button" data-anadir="ascendientes">+ Añadir ascendiente</button></div>
      ${selector(e, "familiaNumerosa", "Familia numerosa", [["no", "No"], ["general", "General"], ["especial", "Especial"]], "Según el título en vigor a 31 de diciembre.")}`;
    if (ctx.pideFnReciente && e.familiaNumerosa !== "no") h += casilla(e, "fnReciente", `Obtuvimos el título de familia numerosa con efectos de ${ej - 2} o posterior (lo exige la deducción de la Comunidad de Madrid)`);
    if (ctx.pideTituloMonoparental && e.hijos.length && e.pareja !== "si") h += selector(e, "tituloMonoparental", "Título autonómico de familia monoparental", [["no", "No tengo"], ["general", "Categoría general"], ["especial", "Categoría especial"]]);
    if (nacidos >= 2) h += casilla(e, "partoMultiple", `Los nacidos en ${ej} son de un parto o adopción múltiple`);
    if (ctx.regimen === "comun") {
      // deducción por maternidad (art. 81): alta posterior al nacimiento
      if (e.hijos.some(x => n(x.edad) <= 3)) h += numero(e, "mesAltaMaternidad", `Si la madre empezó a trabajar después del nacimiento: mes de ${ej} en que cumplió 30 días cotizados (1 a 12)`,
        'min="0" max="12" step="1"', "La deducción por maternidad cuenta desde ese mes, con 150 € más. En blanco, todo el año.");
      // art. 81 bis: meses con título y límite de cotizaciones
      if (e.familiaNumerosa !== "no") h += numero(e, "mesesFn", `Meses de ${ej} con título de familia numerosa`, 'min="0" max="12" step="1"', "En blanco, el año entero.");
      const fam = e.familiaNumerosa !== "no" || e.hijos.concat(e.ascendientes).some(x => x.discapacidad && x.discapacidad !== "no") ||
        (e.pareja === "si" && ["33_64", "65_mas"].includes(e.personas.d2.discapacidad));
      if (fam) h += `<div class="rejilla2">${importe(e, "personas.d1.cotizaciones81bis", "Tus cotizaciones y cuotas totales a la Seguridad Social o mutualidad del año (íntegras, sin bonificaciones)",
          "Límite de las deducciones por familia numerosa o discapacidad a cargo. En blanco, sin límite.", { step: 100 })}
        ${e.pareja === "si" ? importe(e, "personas.d2.cotizaciones81bis", "Cotizaciones totales de tu pareja", null, { step: 100 }) : ""}</div>`;
    }
    return h;
  }

  function htmlGastosTerritorio(e, ctx, abiertos) {
    const campos = ctx.campos.hogar || [];
    const campo = c => UNIDADES.has(c) ? numero(e, "gastos." + c, esc(etiqueta(c)), 'min="0" max="20" step="any"') : importe(e, "gastos." + c, esc(etiqueta(c)));
    const raros = campos.filter(c => POCO_FRECUENTES.has(c));
    if (!campos.length && !(ctx.campos.hijo || []).length) return `<p class="ayuda">En ${esc(ctx.nombre)} no hay deducciones autonómicas por gastos que tengas que indicar aparte.</p>`;
    let h = campos.filter(c => !POCO_FRECUENTES.has(c)).map(campo).join("");
    if (raros.length) h += desplegable("gastos-raros", "Otras deducciones menos frecuentes", raros.some(c => pos((e.gastos || {})[c])), abiertos || new Set(),
      raros.map(campo).join(""), "Vivienda, alquiler de pisos, donativos, acogimiento e inversiones.");
    if ((ctx.campos.hijo || []).length) h += `<p class="ayuda">Los gastos de cada hijo (${ctx.campos.hijo.map(([c]) => esc(etiqueta(c).toLowerCase())).join(", ")}) se indican en su ficha, en el paso 2.</p>`;
    return h;
  }

  // ---- montaje en el navegador ------------------------------------------------------------
  // opciones: { raiz: elemento del formulario, contexto: () => ctx, alCambiar: () => void }
  // ctx: { ejercicio, regimen, nombre, terr (objeto del territorio), cotizar, pideFnReciente, pideTituloMonoparental }
  function montar(op) {
    const raiz = op.raiz;
    let e = estadoInicial();
    const abiertos = new Set();
    const zona = nombre => raiz.querySelector(`[data-zona="${nombre}"]`);
    const ctxCompleto = () => {
      const c = op.contexto();
      c.campos = camposTerritorio(c.terr, { menor3: e.hijos.some(h => n(h.edad) < 3) });
      return c;
    };

    // los campos fijos de index.html (territorio, municipio, casado…) mandan sobre el estado,
    // salvo al rellenar un hogar guardado, en que el estado se escribe en ellos
    function pintar(escribirFijos) {
      for (const el of raiz.querySelectorAll("[data-k]")) if (el.closest("[data-zona]") == null) (escribirFijos ? escribir : leer)(el);
      const ctx = ctxCompleto();
      const foco = document.activeElement && raiz.contains(document.activeElement) ? document.activeElement.dataset.k || document.activeElement.dataset.foco : null;
      const pareja = e.pareja === "si";
      if (!pareja) e.ver = "d1";
      zona("personal").innerHTML = htmlDatosPersonales(e, "d1", ctx);
      zona("pareja").hidden = !pareja;
      zona("pareja").innerHTML = pareja ? `<p class="subtitulo-form">Tu cónyuge</p>${htmlDatosPersonales(e, "d2", ctx)}
        <p class="ayuda">Sus ingresos y gastos se rellenan en el paso 3, en «Tu cónyuge».</p>` : "";
      zona("familia").innerHTML = htmlFamilia(e, ctx);
      zona("quien").hidden = !pareja;
      zona("quien").innerHTML = pareja ? `<span class="etiqueta" id="lbl-quien">¿De quién son los datos que rellenas?</span>
        <div class="segmentado" role="radiogroup" aria-labelledby="lbl-quien">
          <label><input type="radio" name="ver" data-k="ver" value="d1"${e.ver === "d1" ? " checked" : ""} data-foco="ver-d1"><span>Tú</span></label>
          <label><input type="radio" name="ver" data-k="ver" value="d2"${e.ver === "d2" ? " checked" : ""} data-foco="ver-d2"><span>Tu cónyuge</span></label></div>` : "";
      zona("ingresos").innerHTML = htmlIngresos(e, e.ver, ctx, abiertos);
      zona("gastos").innerHTML = htmlGastosTerritorio(e, ctx, abiertos);
      pintarAvisos(ctx);
      if (foco) {
        const el = raiz.querySelector(`[data-k="${foco}"]:not([type="radio"])`) || raiz.querySelector(`[data-foco="${foco}"]`);
        if (el) el.focus({ preventScroll: true });
      }
    }
    function pintarAvisos(ctx) {
      const lista = avisos(e, ctx || ctxCompleto());
      raiz.querySelectorAll("[aria-invalid]").forEach(el => el.removeAttribute("aria-invalid"));
      for (const a of lista) if (a.k) { const el = raiz.querySelector(`[data-k="${a.k}"]`); if (el) el.setAttribute("aria-invalid", "true"); }
      const z = zona("avisos");
      z.hidden = !lista.length;
      z.innerHTML = lista.length ? `<p class="avisos-form-tit">Revisa estos datos</p><ul>${lista.map(a => `<li>${esc(a.texto)}</li>`).join("")}</ul>` : "";
    }
    // estado -> elemento (campos estáticos de index.html: territorio, municipio…)
    function escribir(el) {
      const v = get(e, el.dataset.k);
      if (el.type === "checkbox") el.checked = !!v;
      else if (el.type === "radio") el.checked = el.value === String(v);
      else el.value = v == null ? "" : (el.hasAttribute && el.hasAttribute("data-importe") && typeof v === "number" ? imp(v) : v);
    }
    // elemento -> estado
    function leer(el) {
      const k = el.dataset.k;
      if (!k) return;
      let v;
      if (el.type === "checkbox") v = el.checked;
      else if (el.type === "radio") { if (!el.checked) return; v = el.value; }
      // importes en formato español (js/importe.js): el municipio vacío sigue siendo "" (no 0)
      else if (el.hasAttribute("data-importe") && typeof window !== "undefined" && window.MapafiscalImporte)
        v = k === "municipio" ? (el.value.trim() === "" ? "" : String(window.MapafiscalImporte.valor(el))) : window.MapafiscalImporte.valor(el);
      else if (el.type === "number" && k !== "municipio") v = el.value === "" ? 0 : n(el.value);
      else v = el.value;
      if (/\.ss$/.test(k)) set(e, k.replace(/ss$/, "ssManual"), true);
      set(e, k, v);
    }
    // cambios que alteran qué campos se muestran: se vuelve a pintar al terminar de escribir
    const ESTRUCTURA = /(^ver$|^pareja$|^familiaNumerosa$|^territorio$|discapacidad$|desempleado$|actMetodo$|\.tipo$|hijos\.\d+\.edad$)/;
    raiz.addEventListener("input", ev => {
      const el = ev.target;
      if (!el.dataset || !el.dataset.k) return;
      leer(el);
      // las cotizaciones estimadas siguen al salario mientras no se escriban a mano
      const m = el.dataset.k.match(/^personas\.(d1|d2)\.(salario|pension)$/);
      if (m && !e.personas[m[1]].ssManual) {
        const ss = raiz.querySelector(`[data-k="personas.${m[1]}.ss"]`);
        if (ss) ss.value = imp(cotizaciones(e.personas[m[1]], op.contexto()));
      }
      if ((el.type === "checkbox" || el.type === "radio" || el.tagName === "SELECT") && ESTRUCTURA.test(el.dataset.k)) pintar();
      else pintarAvisos();
      op.alCambiar();
    });
    raiz.addEventListener("change", ev => {
      const el = ev.target;
      if (el.dataset && el.dataset.k && el.type === "number" && /hijos\.\d+\.edad$/.test(el.dataset.k)) pintar();
    });
    raiz.addEventListener("click", ev => {
      const b = ev.target.closest("button[data-anadir], button[data-quitar], button[data-accion]");
      if (!b) return;
      const ej = op.contexto().ejercicio;
      if (b.dataset.anadir) {
        const ruta = b.dataset.anadir, lista = get(e, ruta);
        const nuevo = /inmuebles$/.test(ruta) ? inmuebleInicial() : /ventas$/.test(ruta) ? ventaInicial(ej)
          : ruta === "hijos" ? hijoInicial() : ascendienteInicial();
        lista.push(nuevo);
        pintar();
        const primero = raiz.querySelector(`[data-k^="${ruta}.${lista.length - 1}."]`);
        if (primero) primero.focus();
      } else if (b.dataset.quitar) {
        get(e, b.dataset.quitar).splice(+b.dataset.i, 1);
        pintar();
        const btn = raiz.querySelector(`[data-anadir="${b.dataset.quitar}"]`);
        if (btn) btn.focus();
      } else if (b.dataset.accion === "ss-auto") {
        e.personas[b.dataset.p].ssManual = false;
        pintar();
      }
      op.alCambiar();
    });
    raiz.addEventListener("toggle", ev => {
      const d = ev.target;
      if (!d.dataset || !d.dataset.sec) return;
      if (d.open) { abiertos.add(d.dataset.sec); abiertos.delete("!" + d.dataset.sec); }
      else { abiertos.delete(d.dataset.sec); abiertos.add("!" + d.dataset.sec); }
    }, true);

    return {
      get estado() { return e; },
      pintar,
      hogar: () => hogarDesdeEstado(e, op.contexto()),
      rellenar(h) { e = estadoDesdeHogar(h); abiertos.clear(); pintar(true); },
      fijar(ruta, v) { set(e, ruta, v); pintar(); },
      leerTodo() { for (const el of raiz.querySelectorAll("[data-k]")) leer(el); }
    };
  }

  const api = { estadoInicial, personaInicial, hogarDesdeEstado, estadoDesdeHogar, avisos, camposTerritorio, etiqueta,
    ingresosBrutos, retencionesHogar, cotizaciones, montar,
    plantillas: { htmlIngresos, htmlFamilia, htmlDatosPersonales, htmlGastosTerritorio, tiposArrendamiento } };
  if (typeof module !== "undefined" && module.exports) module.exports = api;
  if (typeof window !== "undefined") window.formularioIrpf = api;
})();
