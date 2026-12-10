/* =============================================================================
 * irpfsim.js — motor de liquidación del IRPF (port del motor R a JavaScript)
 * Fuente única de parámetros: params.json (generado de params/2025/*.yaml).
 * Debe reproducir R/00..08 al céntimo. Ver tools/validar_js.html.
 * ========================================================================== */
(function (global) {
  "use strict";

  const red2 = n => Math.round((n + 1e-9) * 100) / 100;
  // Entradas numéricas del hogar: vacío (undefined, null, NaN) = valor por defecto. Un texto o
  // cualquier otro tipo es un error de quien llama: antes «"30000"» se concatenaba y daba cuotas
  // absurdas. R tampoco opera con texto (error «non-numeric argument»), así que ambos motores fallan.
  const num = (x, d = 0) => {
    if (x === undefined || x === null || Number.isNaN(x)) return d;
    if (typeof x !== "number") throw new TypeError("irpfsim: se esperaba un número y llegó " + JSON.stringify(x));
    return x;
  };

  // Escala progresiva por tramos marginales. tramos: [{hasta|null, tipo}]
  function aplicarEscala(base, tramos) {
    if (!base || base <= 0) return 0;
    let cuota = 0, prev = 0;
    for (const tr of tramos) {
      const lim = tr.hasta;
      if (lim === null || lim === undefined || base <= lim) {
        return cuota + (base - prev) * tr.tipo;
      }
      cuota += (lim - prev) * tr.tipo;
      prev = lim;
    }
    return cuota;
  }
  function tipoMarginal(base, tramos) {
    if (base < 0) base = 0;
    for (const tr of tramos) {
      if (tr.hasta === null || tr.hasta === undefined || base <= tr.hasta) return tr.tipo;
    }
    return tramos[tramos.length - 1].tipo;
  }

  // ---- Rendimientos ---------------------------------------------------------
  // Rendimiento íntegro del trabajo: dinerarias y especie más las contribuciones
  // empresariales a previsión social imputadas al trabajador (art. 17.1.e LIRPF)
  function integroTrabajo(pe) {
    const tr = pe.trabajo || {};
    return num(tr.dinerarias) + num(tr.especie) + num(pe.previsionSocial && pe.previsionSocial.contribucionEmpresarial);
  }

  // Prestación de previsión social cobrada en capital: régimen foral (País Vasco o Navarra)
  function prestacionesCapitalForal(P, regimen) {
    const b = regimen === "foral_pais_vasco" ? P.foral_pv : regimen === "foral_navarra" ? P.navarra : null;
    return b && b.prestaciones_prevision_capital ? b.prestaciones_prevision_capital : null;
  }

  // Rendimiento neto que fija la cuantía de la reducción del art. 20: íntegro − gastos
  // a) a e) del art. 19.2, sin los «otros gastos» de la letra f)
  function rnTrabajoPrevioArt20(pe, P, regimen) {
    let integro = integroTrabajo(pe);
    if (!pe.trabajo && integro === 0) return 0;
    const tr = pe.trabajo || {};
    const irr = tr.rendimientoIrregular;
    if (irr && num(irr.importe) > 0 && num(irr.anios) > 2) {
      integro -= Math.min(irr.importe, 300000) * 0.30;
    }
    // plan de pensiones cobrado en capital con el régimen transitorio de la DT 12.ª LIRPF:
    // reducción del 40 % de lo aportado hasta el 31-12-2006 (solo régimen común; R/03_rentas.R)
    // en los forales, la parte con integración reducida de su norma (R/03_rentas.R)
    const dt12 = num(tr.prestacionDt12);
    if (dt12 > 0) {
      if (regimen === "comun") integro -= dt12 * P.estatal.prestaciones_prevision_dt12.porcentaje;
      else {
        const pc = prestacionesCapitalForal(P, regimen);
        if (pc) integro -= Math.min(dt12, pc.limite == null ? Infinity : pc.limite) * pc.porcentaje_reduccion;
      }
    }
    return integro - num(tr.cotizacionesSs) - num(tr.otrosGastos);
  }

  // Rendimiento neto previo a la reducción (tras la letra f, limitada al íntegro menos
  // el resto de gastos)
  function rnTrabajoPrevio(pe, P, regimen) {
    if (!pe.trabajo && integroTrabajo(pe) === 0) return 0;
    const tr = pe.trabajo || {};
    const previoArt20 = rnTrabajoPrevioArt20(pe, P, regimen);
    let otros = 0;
    if (regimen === "comun") {
      const og = P.estatal.trabajo_otros_gastos;
      otros = og.generico;
      if (tr.movilidadGeografica) otros += og.incremento_movilidad_geografica;
      if (pe.discapacidad === "33_64" && tr.trabajadorActivoDiscapacidad) otros += og.incremento_discapacidad_33_64;
      if ((pe.discapacidad === "65_mas" || pe.movilidadReducida) && tr.trabajadorActivoDiscapacidad)
        otros += og.incremento_discapacidad_65_o_movilidad;
    }
    return previoArt20 - Math.min(otros, Math.max(0, previoArt20));
  }

  function reduccionTrabajo(rnPrevio, otrasRentas, pe, P, regimen) {
    if (rnPrevio <= 0) return 0;
    if (regimen === "comun") {
      const a = P.estatal.trabajo_reduccion_art20;
      if (otrasRentas > a.limite_otras_rentas) return 0;
      if (rnPrevio <= a.umbral_pleno) return Math.min(a.importe_maximo, rnPrevio);
      if (rnPrevio <= a.umbral_intermedio) return Math.max(0, a.importe_maximo - a.coef_tramo1 * (rnPrevio - a.umbral_pleno));
      if (rnPrevio <= a.umbral_final) return Math.max(0, a.base_tramo2 - a.coef_tramo2 * (rnPrevio - a.umbral_intermedio));
      return 0;
    }
    if (regimen === "foral_pais_vasco") {
      const b = P.foral_pv.bonificacion_trabajo;
      let bimp;
      if (otrasRentas > b.limite_otras_rentas) bimp = b.importe_minimo;
      else if (rnPrevio < b.umbral_pleno) bimp = b.importe_pleno;
      else if (rnPrevio <= b.umbral_minimo) bimp = Math.max(b.importe_minimo, b.importe_pleno - b.coef_reduccion * (rnPrevio - b.umbral_pleno));
      else bimp = b.importe_minimo;
      let mult = 1;
      if (pe.discapacidad === "33_64" && pe.trabajo && pe.trabajo.trabajadorActivoDiscapacidad) mult = 1 + b.incremento_discapacidad_33_64;
      if ((pe.discapacidad === "65_mas" || pe.movilidadReducida) && pe.trabajo && pe.trabajo.trabajadorActivoDiscapacidad)
        mult = 1 + b.incremento_discapacidad_65_o_movilidad;
      return Math.min(bimp * mult, rnPrevio);
    }
    return 0; // navarra -> deducción en cuota
  }

  function rnCapitalInmobiliario(pe, P, regimen) {
    const inms = pe.capitalInmobiliario;
    if (!inms || !inms.length) return 0;
    let total = 0;
    for (const im of inms) {
      const ingresos = num(im.ingresos);
      // gastosFinancieros: intereses y reparación/conservación; en común, con el tope de los
      // ingresos íntegros de cada inmueble (art. 23.1.a.1.º LIRPF)
      const gfin = regimen === "comun" ? Math.min(num(im.gastosFinancieros), Math.max(0, ingresos)) : num(im.gastosFinancieros);
      let neto = ingresos - (num(im.gastosDeducibles) + gfin);
      // Navarra (art. 25): gastos hasta los ingresos de cada inmueble y reducción del 50 / 70 / 90 %
      // del neto positivo de una vivienda (R/03_rentas.R)
      const ciNv = regimen === "foral_navarra" && P.navarra.capital_inmobiliario;
      if (ciNv) {
        if (ciNv.gastos_hasta_ingresos_por_inmueble) neto = Math.max(0, neto);
        if (im.arrendamientoVivienda && neto > 0) neto = neto * (1 - num(ciNv.reduccion[im.tipoArrendamiento || "general"]));
        total += neto;
        continue;
      }
      // País Vasco (art. 32): bonificación sobre los ingresos íntegros de la vivienda y solo
      // gastos financieros; rendimiento neto nunca negativo por inmueble (R/03_rentas.R)
      if (regimen === "foral_pais_vasco") {
        const ci = P.foral_pv.capital_inmobiliario;
        if (im.arrendamientoVivienda) {
          const clave = { zona_tensionada: "bonificacion_zona_tensionada", programas_publicos: "bonificacion_programas_publicos",
                          vivienda_habitual: "bonificacion_vivienda_habitual" }[im.tipoArrendamiento || "vivienda_habitual"] || "bonificacion_general";
          neto = ingresos * (1 - ci[clave]) - num(im.gastosFinancieros);
        }
        if (ci.neto_no_negativo_por_inmueble) neto = Math.max(0, neto);
        total += neto;
        continue;
      }
      if (im.arrendamientoVivienda && neto > 0) {
        // porcentajes de params, como rn_capital_inmobiliario() en R; un tipo desconocido
        // toma el general
        if (regimen === "comun") {
          const r = P.estatal.capital_inmobiliario.reduccion_arrendamiento_vivienda;
          const clave = { zona_tensionada_bajada: "zona_tensionada_bajada_renta", joven_o_admon: "primer_alquiler_joven_o_admon",
                          rehabilitacion: "rehabilitacion_reciente" }[im.tipoArrendamiento || "general"] || "general";
          neto = neto * (1 - r[clave]);
        }
      }
      total += neto;
    }
    return total;
  }

  function rnCapitalMobiliario(pe, P, regimen) {
    const cm = pe.capitalMobiliario;
    if (!cm) return { ahorro: 0, general: 0 };
    const div = num(cm.dividendos);
    let exencion = 0;
    if (regimen === "foral_pais_vasco") exencion = Math.min(div, num(P.foral_pv.exencion_dividendos && P.foral_pv.exencion_dividendos.importe, 0));
    return {
      ahorro: (div - exencion) + num(cm.intereses) + num(cm.seguros) + num(cm.cesionTercerosGeneral),
      general: num(cm.baseGeneralOtros)
    };
  }

  // Navarra (arts. 34 a 36): sin reducción por inicio; 5 % sin tope en directa simplificada;
  // 10 / 35 / 45 % en directa especial; nada sobre las subvenciones; sin estimación objetiva
  function rnActividadesNavarra(ac, an) {
    const metodo = ac.metodo || "directa_normal";
    const rnp = metodo === "objetiva" && ac.rendimientoNetoPrevio == null ? num(ac.rendimientoNetoModulos) : num(ac.rendimientoNetoPrevio);
    const de = an.directa_especial || {};
    const pct = metodo === "directa_simplificada" ? num(an.directa_simplificada && an.directa_simplificada.reduccion)
      : metodo === "directa_especial" ? num(de[ac.tipoEspecial || "general"] != null ? de[ac.tipoEspecial || "general"] : de.general) : 0;
    return rnp - pct * Math.max(0, rnp - num(ac.subvenciones));
  }

  // Entradas de `actividades` (R/03_rentas.R): rendimientoAntesReta (el motor calcula y resta
  // la cuota de autónomos), art32_2Dependiente (requisitos del art. 32.2.2.º), otrasRentas,
  // ayudaTerceros.
  function rnActividades(pe, P, regimen, art32_2 = true) {
    let ac = pe.actividades;
    if (!ac) return 0;
    if (ac.rendimientoAntesReta != null)
      ac = Object.assign({}, ac, { rendimientoNetoPrevio: num(ac.rendimientoAntesReta) - cuotaReta(num(ac.rendimientoAntesReta), P).cuotaAnual });
    if (regimen === "foral_navarra" && P.navarra.actividades) return rnActividadesNavarra(ac, P.navarra.actividades);
    if (ac.metodo === "objetiva") return num(ac.rendimientoNetoModulos);
    let rnp = num(ac.rendimientoNetoPrevio);
    const comun = !regimen || regimen === "comun";
    const dependiente = art32_2 && comun && !!ac.art32_2Dependiente;
    if (ac.metodo === "directa_simplificada" && !dependiente) {
      const s = P.estatal.actividades_directa_simplificada;
      rnp -= Math.min(s.gastos_dificil_justificacion_pct * Math.max(0, rnp), s.gastos_dificil_justificacion_max);
    }
    if (comun && art32_2) rnp -= reduccionArt32_2(rnp, Object.assign({}, pe, { actividades: ac }), P, dependiente);
    if (ac.inicioActividad && rnp > 0) {
      const ri = P.estatal.actividades_reduccion_inicio;
      rnp -= Math.min(rnp, ri.rendimiento_maximo) * ri.porcentaje;
    }
    return rnp;
  }

  // Art. 32.2 LIRPF (régimen común); el saldo no puede quedar negativo (4.º)
  function reduccionArt32_2(rn, pe, P, dependiente) {
    if (rn <= 0) return 0;
    const a = P.estatal.actividades_reduccion_art32_2, ac = pe.actividades;
    const otras = num(ac.otrasRentas);
    const tPrevio = rnTrabajoPrevio(pe, P, "comun");
    if (dependiente) {
      const d = a.dependientes;
      let red = d.importe_fijo;
      if (rn < d.umbral_final && Math.max(0, tPrevio) + otras <= d.limite_otras_rentas)
        red += rn <= d.umbral_pleno ? d.importe_maximo : Math.max(0, d.importe_maximo - d.coeficiente * (rn - d.umbral_pleno));
      if (pe.discapacidad === "65_mas" || pe.movilidadReducida || ac.ayudaTerceros) red += d.discapacidad_65_o_ayuda;
      else if (pe.discapacidad === "33_64") red += d.discapacidad;
      return Math.min(red, rn);
    }
    const b = a.rentas_bajas;
    const rentas = rn + Math.max(0, tPrevio) + otras;
    if (rentas >= b.umbral_rentas) return 0;
    let red = rentas <= b.umbral_pleno ? b.importe_maximo : Math.max(0, b.importe_maximo - b.coeficiente * (rentas - b.umbral_pleno));
    const red20 = Math.min(reduccionTrabajo(rnTrabajoPrevioArt20(pe, P, "comun"), rn + otras, pe, P, "comun"), Math.max(0, tPrevio));
    red = Math.min(red, Math.max(0, b.limite_conjunto_art20 - red20));
    return Math.min(red, rn);
  }

  // Cuota de autónomos (RETA) con la base mínima del tramo (R: cuota_reta)
  function cuotaReta(rendimientoAntesCuota, P) {
    const r = P.estatal.reta_cotizacion;
    const mensual = Math.max(0, rendimientoAntesCuota) * (1 - r.gastos_genericos) / 12;
    let tr = null;
    for (const t of r.tramos) {
      const h = t.hasta;
      if (h == null || !Number.isFinite(h) || (t.hasta_excluido ? mensual < h : mensual <= h)) { tr = t; break; }
    }
    const tipo = Object.values(r.tipos).reduce((x, y) => x + y, 0);
    const mes = red2(tr.base_minima * tipo);
    return { tabla: tr.tabla, tramo: tr.tramo, rendimientoMensual: red2(mensual), base: tr.base_minima, tipo,
      cuotaMensual: mes, cuotaAnual: red2(mes * 12) };
  }

  // Retención de una factura profesional (art. 101.5.a LIRPF; art. 95.1 RIRPF)
  function retencionFacturaProfesional(base, P, inicio) {
    const r = P.estatal.retenciones_actividades_profesionales;
    return red2(base * (inicio ? r.inicio : r.general));
  }

  // Modelo 130 (art. 110 RIRPF), trimestres iguales (R: pagos_fraccionados_130)
  function pagosFraccionados130(ingresos, gastos, retenciones, P, rnAnterior) {
    const f = P.estatal.pagos_fraccionados_130;
    retenciones = num(retenciones);
    const rnAnt = rnAnterior == null ? ingresos - gastos : rnAnterior;
    let minor = 0;
    for (const m of f.minoracion) if (rnAnt <= m.hasta) { minor = m.importe; break; }
    let previos = 0, pendiente = 0;
    const trimestres = [];
    for (let t = 1; t <= 4; t++) {
      const rnAcum = (ingresos - gastos) * t / 4;
      const c07 = red2(f.porcentaje_directa * Math.max(0, rnAcum) - retenciones * t / 4 - previos);
      if (c07 > 0) previos += c07;
      const disponible = minor + pendiente, base = Math.max(0, c07);
      const aplicada = Math.min(disponible, base);
      pendiente = disponible - aplicada;
      trimestres.push({ trimestre: t, rendimientoAcumulado: red2(rnAcum), resultado: c07, minoracion: red2(aplicada), ingreso: red2(base - aplicada) });
    }
    return { trimestres, total: red2(trimestres.reduce((x, y) => x + y.ingreso, 0)), minoracionTrimestral: minor };
  }

  // Caso «autónomo» del validador: cuota RETA, rendimiento neto, modelo 130 y retenciones
  function autonomo(o, P) {
    const reta = cuotaReta(num(o.ingresos) - num(o.gastos), P);
    const gastos = num(o.gastos) + reta.cuotaAnual;
    const ret = o.profesional ? retencionFacturaProfesional(num(o.ingresos), P, o.inicio) : 0;
    return { reta, retenciones: ret, pagos130: pagosFraccionados130(num(o.ingresos), gastos, ret, P, o.rnAnterior) };
  }

  // un inmueble { valorCatastral, revisado10Anios } o una lista de ellos (se suman)
  // Navarra no tiene imputación de rentas inmobiliarias (art. 53.a TR)
  function imputacionInmobiliaria(pe, P, regimen) {
    const ii = pe.imputacionInmobiliaria;
    if (!ii) return 0;
    if (regimen === "foral_navarra" && P.navarra.imputacion_rentas_inmobiliarias && P.navarra.imputacion_rentas_inmobiliarias.aplica === false) return 0;
    if (Array.isArray(ii)) return ii.reduce((s, x) => s + imputacionInmobiliaria({ imputacionInmobiliaria: x }, P, regimen), 0);
    const tipo = ii.revisado10Anios ? P.estatal.imputacion_renta_inmobiliaria.tipo_revisado_10_anios
                                    : P.estatal.imputacion_renta_inmobiliaria.tipo_general;
    return num(ii.valorCatastral) * tipo;
  }

  function gananciaElemento(el, P, regimen) {
    if (el.exenta) return { ahorro: 0, general: 0 };
    const ganancia0 = num(el.valorTransmision) - num(el.valorAdquisicion);
    if (el.esTransmision === false) return { ahorro: 0, general: ganancia0 };
    if (ganancia0 <= 0) return { ahorro: ganancia0, general: 0 };
    let ganancia = ganancia0;
    const dt = regimen === "comun" ? P.estatal.dt9_abatimiento : (regimen === "foral_pais_vasco" ? P.foral_pv.dt_abatimiento_pre1994 : P.navarra.dt_abatimiento_pre1994);
    if (dt && el.fechaAdquisicion && new Date(el.fechaAdquisicion) <= new Date(dt.fecha_corte_adquisicion || "1994-12-31")) {
      // sin fecha de transmisión, el 31-12 del ejercicio de los parámetros (= el del hogar)
      const dTot = (new Date(el.fechaTransmision || (P.ejercicio + "-12-31")) - new Date(el.fechaAdquisicion)) / 86400000;
      // corte de la generación: 20-1-2006; en Navarra, 31-12-2006 con los dos días extremos y la
      // proporción a cuatro decimales (DT 7.ª)
      const dPre = Math.round((new Date(dt.fecha_corte_generacion || "2006-01-20") - new Date(el.fechaAdquisicion)) / 86400000) + (dt.dias_inclusivos ? 1 : 0);
      let fracPre = dTot > 0 ? Math.min(1, Math.max(0, dPre / dTot)) : 1;
      if (dt.redondeo_proporcion != null) fracPre = Math.round(fracPre * Math.pow(10, dt.redondeo_proporcion)) / Math.pow(10, dt.redondeo_proporcion);
      const gananciaPre = ganancia * fracPre;
      const anios = Math.ceil((new Date("1996-12-31") - new Date(el.fechaAdquisicion)) / (365.25 * 86400000));
      const exceso = Math.max(0, anios - 2);
      const coef = { inmueble: dt.coeficientes_por_anio_exceso.inmuebles, accion_cotizada: dt.coeficientes_por_anio_exceso.acciones_cotizadas }[el.tipoElemento] || dt.coeficientes_por_anio_exceso.resto;
      let pctRed = Math.min(1, exceso * coef);
      // Navarra: más de 10 / 5 / 8 años a 31-12-1996 -> la parte generada hasta el corte no tributa
      const ns = dt.anios_no_sujecion;
      if (ns) {
        const tope = { inmueble: ns.inmuebles, accion_cotizada: ns.acciones_cotizadas }[el.tipoElemento];
        if (anios > (tope != null ? tope : ns.resto)) pctRed = 1;
      }
      ganancia -= pctRed * gananciaPre;
    }
    return { ahorro: ganancia, general: 0 };
  }

  function integrarCompensar(rendGeneral, ganGeneral, mobAhorro, ganAhorro, P) {
    const ic = P.estatal.integracion_compensacion;
    let sR = rendGeneral, sG = ganGeneral;
    if (sG < 0 && sR > 0) {
      const c = Math.min(-sG, sR * ic.base_general_limite_perdidas_pct);
      sG += c; sR -= c;
    }
    const big = sR + sG;
    let m = mobAhorro, g = ganAhorro;
    if (m < 0 && g > 0) { const c = Math.min(-m, g * ic.base_ahorro_limite_compensacion_pct); m += c; g -= c; }
    else if (g < 0 && m > 0) { const c = Math.min(-g, m * ic.base_ahorro_limite_compensacion_pct); g += c; m -= c; }
    return { big: big, bia: Math.max(0, m + g) };
  }

  // ---- Agregación ---------------------------------------------------------
  function agregarRentas(personas, P, regimen) {
    let trabajoPrevio = 0, capInmob = 0, capMobA = 0, capMobG = 0, actividades = 0, imput = 0;
    let ganA = 0, ganG = 0, psInd = 0, psEmp = 0, pensComp = 0, retenciones = 0, anualidades = 0;
    let otrasRentas = 0;
    const previsionPorPersona = [];   // límites de previsión social: por partícipe (art. 52.1)
    let rendTrabajoActividades = 0;   // rendimientos netos del trabajo (art. 19) y de actividades
    for (const pe of personas) {
      const tPrevio = rnTrabajoPrevio(pe, P, regimen);
      trabajoPrevio += tPrevio;
      const ci = rnCapitalInmobiliario(pe, P, regimen);
      const cm = rnCapitalMobiliario(pe, P, regimen);
      const ac = rnActividades(pe, P, regimen);
      rendTrabajoActividades += tPrevio + ac;
      const im = imputacionInmobiliaria(pe, P, regimen);
      capInmob += ci; capMobA += cm.ahorro; capMobG += cm.general; actividades += ac; imput += im;
      for (const el of (pe.ganancias || [])) {
        const gg = gananciaElemento(el, P, regimen);
        ganA += gg.ahorro; ganG += gg.general;
      }
      ganG += num(pe.gananciasPerdidasNoTransmision);
      otrasRentas += ci + cm.ahorro + cm.general + ac + im;
      if (pe.previsionSocial) {
        const ind = num(pe.previsionSocial.aportacionIndividual), emp = num(pe.previsionSocial.contribucionEmpresarial);
        psInd += ind; psEmp += emp;
        // base del límite del 30 %: trabajo (art. 19, antes de la reducción del art. 20) y actividades
        previsionPorPersona.push({ individual: ind, empresarial: emp, baseLimite: Math.max(0, tPrevio + rnActividades(pe, P, regimen, false)), edad: num(pe.edad, 40),
          integroTrabajo: integroTrabajo(pe), ps: pe.previsionSocial });
      }
      if (pe.reducciones) { pensComp += num(pe.reducciones.pensionesCompensatorias); anualidades += num(pe.reducciones.anualidadesAlimentosHijos); }
      retenciones += num(pe.retenciones);
    }
    let redTrabajo = 0;
    for (const pe of personas) {
      // la cuantía se fija sin la letra f); no puede dejar negativo el rendimiento ya minorado en ella
      const red = reduccionTrabajo(rnTrabajoPrevioArt20(pe, P, regimen), otrasRentas, pe, P, regimen);
      redTrabajo += Math.min(red, Math.max(0, rnTrabajoPrevio(pe, P, regimen)));
    }
    const trabajoNeto = Math.max(0, trabajoPrevio - redTrabajo);
    const rendGeneral = trabajoNeto + capInmob + capMobG + actividades + imput;
    const ic = integrarCompensar(rendGeneral, ganG, capMobA, ganA, P);
    return {
      trabajoNeto, trabajoPrevio, reduccionTrabajo: redTrabajo, capitalInmobiliario: capInmob,
      capitalMobiliarioAhorro: capMobA, capitalMobiliarioGeneral: capMobG, actividades, imputaciones: imput,
      gananciasAhorro: ganA, gananciasGeneral: ganG,
      baseImponibleGeneral: ic.big, baseImponibleAhorro: ic.bia,
      previsionSocialIndividual: psInd, previsionSocialEmpresarial: psEmp, previsionPorPersona, rendTrabajoActividades,
      pensionesCompensatorias: pensComp, anualidadesAlimentos: anualidades, retenciones
    };
  }

  // ---- Mínimo personal y familiar (común) --------------------------------
  function minimoDiscapacidadPersona(p, mdi) {
    if (!p.discapacidad || p.discapacidad === "no") return 0;
    const base = p.discapacidad === "65_mas" ? mdi.grado_65_mas : mdi.grado_33_64;
    const extra = (p.ayudaTerceros || p.movilidadReducida || p.discapacidad === "65_mas") ? mdi.gastos_asistencia : 0;
    return base + extra;
  }

  // ov: `minimo_autonomico` del territorio para el gravamen autonómico (solo los importes
  // que la CCAA modifica; el resto, límites y edades incluidos, es el estatal)
  function minimoPersonalFamiliar(hogar, P, modo, declaranteId, ov) {
    const e = P.estatal, o = ov || {};
    const mc = Object.assign({}, e.minimo_contribuyente, o.minimo_contribuyente);
    const md = Object.assign({}, e.minimo_descendientes, o.minimo_descendientes);
    md.importes = Object.assign({}, e.minimo_descendientes.importes, (o.minimo_descendientes || {}).importes);
    const ma = Object.assign({}, e.minimo_ascendientes, o.minimo_ascendientes);
    const mdi = Object.assign({}, e.minimo_discapacidad, o.minimo_discapacidad);
    const mdiDesc = Object.assign({}, mdi, o.minimo_discapacidad_descendientes);
    // mínimo general: algunas CCAA fijan otro importe para mayores de 65 años (Illes Balears)
    const generalDe = c => (c.edad >= 65 && mc.general_mayor_65 != null) ? mc.general_mayor_65 : mc.general;
    const decs = hogar.miembros.filter(m => m.rol === "declarante" || m.rol === "conyuge");
    const prorrateo = (modo === "individual" && decs.length > 1) ? 0.5 : 1;
    const contribs = modo === "conjunta" ? decs : hogar.miembros.filter(m => m.id === declaranteId);

    let minContrib = 0, minDiscContrib = 0;
    contribs.forEach((c, idx) => {
      if (modo === "conjunta") {
        if (idx === 0) minContrib += generalDe(c);
        if (c.edad >= 65) minContrib += mc.incremento_mayor_65;
        if (c.edad >= 75) minContrib += mc.incremento_mayor_75;
      } else {
        let m = generalDe(c);
        if (c.edad >= 65) m += mc.incremento_mayor_65;
        if (c.edad >= 75) m += mc.incremento_mayor_75;
        minContrib += m;
      }
      minDiscContrib += minimoDiscapacidadPersona(c, mdi);
    });

    let desc = hogar.miembros.filter(m => m.rol === "descendiente")
      .filter(d => num(d.rentasPropias) <= md.limite_rentas_descendiente && (d.edad < md.edad_maxima || (d.discapacidad && d.discapacidad !== "no")));
    let minDesc = 0, minDiscDesc = 0;
    desc.forEach((d, i) => {
      let imp = i === 0 ? md.importes["1"] : i === 1 ? md.importes["2"] : i === 2 ? md.importes["3"] : md.importes["4+"];
      if (d.edad < 3) imp += md.incremento_menor_3_anios;
      const factor = num(d.convivenciaMeses, 12) >= 6 ? 1 : 0.5;
      minDesc += imp * factor * prorrateo;
      minDiscDesc += minimoDiscapacidadPersona(d, mdiDesc) * prorrateo;
    });

    const asc = hogar.miembros.filter(m => m.rol === "ascendiente")
      .filter(a => num(a.rentasPropias) <= ma.limite_rentas_ascendiente && (a.edad >= ma.edad_minima || (a.discapacidad && a.discapacidad !== "no")) && num(a.convivenciaMeses, 12) >= 6);
    let minAsc = 0, minDiscAsc = 0;
    for (const a of asc) {
      let imp = ma.importe;
      if (a.edad >= 75) imp += ma.incremento_mayor_75;
      minAsc += imp * prorrateo;
      minDiscAsc += minimoDiscapacidadPersona(a, mdi) * prorrateo;
    }
    const total = minContrib + minDesc + minAsc + minDiscContrib + minDiscDesc + minDiscAsc;
    return { total, contribuyente: minContrib, descendientes: minDesc, ascendientes: minAsc, discapacidad: minDiscContrib + minDiscDesc + minDiscAsc };
  }

  // ---- Deducciones autonómicas (DSL, común) ------------------------------
  // Importe del k-ésimo hijo en importes_por_orden: la clave "k" o, si no está, la clave "N+"
  // con el mayor N <= k (mismo criterio que importe_por_orden() en R/06_deducciones.R).
  // límite según el tramo de la base (limite_por_tramo_base; ver limite_tramo_base() en R/06_deducciones.R)
  function limiteTramoBase(ltb, esConj, b) {
    for (const t of (esConj ? ltb.conjunta : ltb.individual) || []) if (b <= t.hasta) return t.limite;
    return 0;
  }
  function importePorOrden(ipo, k) {
    if (ipo[String(k)] != null) return ipo[String(k)];
    let mejor = -1;
    for (const c of Object.keys(ipo)) {
      const m = /^([0-9]+)[+]$/.exec(c);
      if (m && +m[1] <= k && +m[1] > mejor) mejor = +m[1];
    }
    return mejor < 0 ? 0 : ipo[mejor + "+"];
  }

  function deduccionesAutonomicas(hogar, terr, P, modo, baseTotal, cuotaIntegraAut, minimo, declaranteId, baseImponible, minimoAut, baseImponibleAhorro, minimoContribDesc, dedEstAut, minimoDesc) {
    minimo = minimo || 0;
    // suma de bases imponibles (0435 + 0460) y mínimo del gravamen autonómico (0520): los usan
    // `suma_bases: imponibles` y `base_gate: menos_minimo` (base imponible − mínimo autonómico)
    const baseImp = baseImponible != null ? baseImponible : baseTotal;
    const minAut = minimoAut != null ? minimoAut : minimo;
    // base_gate: general_menos_minimo -> base imponible general − mínimo personal y familiar
    // (casillas 0435 − 0519; Murcia, art. 1.Trece); base_ahorro_max: tope de la base del ahorro
    const baseAhorro = num(baseImponibleAhorro);
    // base_gate: liquidable_menos_minimo -> base liquidable − mínimo autonómico (0500 + 0510 − 0520; Cantabria)
    const basePuerta = d => d.base_gate === "menos_minimo" ? Math.max(0, baseImp - minAut)
      : d.base_gate === "liquidable_menos_minimo" ? Math.max(0, num(baseTotal) - minAut)
      : d.base_gate === "liquidable_general" ? Math.max(0, num(baseTotal) - baseAhorro)   // 0500 (La Rioja)
      : d.base_gate === "menos_minimo_contribuyente_descendientes" ? Math.max(0, baseImp - num(minimoContribDesc != null ? minimoContribDesc : minimo))
      // base imponible − mínimo por descendientes (Castilla-La Mancha, arts. 9 a 9 quinquies)
      : d.base_gate === "menos_minimo_descendientes" ? Math.max(0, baseImp - num(minimoDesc))
      : d.base_gate === "general_menos_minimo" ? Math.max(0, baseImp - baseAhorro - num(minimo))
      : (d.suma_bases === "imponibles" ? baseImp : baseTotal);
    const da = terr.deducciones_autonomicas;
    if (!da || da.estado === "pendiente" || !da.lista || !da.lista.length) return { detalle: {}, total: 0, estado: da ? da.estado : "pendiente" };
    const esConj = modo === "conjunta";
    const decs = hogar.miembros.filter(m => m.rol === "declarante" || m.rol === "conyuge");
    const nProg = decs.length;
    const desc = hogar.miembros.filter(m => m.rol === "descendiente");
    const asc = hogar.miembros.filter(m => m.rol === "ascendiente");
    // ámbito personal: el declarante liquidado (individual) o todos (conjunta)
    let ambito = (esConj || declaranteId == null) ? decs : decs.filter(p => p.id === declaranteId);
    if (!ambito.length) ambito = decs.slice(0, 1);
    const idsAmbito = new Set(ambito.map(p => p.id));
    const indCompartido = !esConj && nProg > 1;
    // base imponible (general + ahorro) de una persona
    const biPersona = p => { const r = agregarRentas([p], P, "comun"); return r.baseImponibleGeneral + r.baseImponibleAhorro; };
    // unidad familiar (art. 82.1 LIRPF): los dos cónyuges y los hijos menores, se declare como se
    // declare; sin matrimonio, el contribuyente y sus hijos menores. En conjunta, la declaración.
    const decsUf = esConj || hogar.tipoUnidadFamiliar === "biparental" ? decs : ambito;
    const baseImponibleUf = edadMax => esConj ? baseImp
      : decsUf.reduce((s, p) => s + biPersona(p), 0) +
        desc.filter(h => num(h.edad, 99) <= edadMax).reduce((s, h) => { const b = biPersona(h); return s + (b > 0 ? b : num(h.rentasPropias)); }, 0);

    const pasaPersonales = (d, p) => {
      const edad = num(p.edad, 40), disc = !!(p.discapacidad && p.discapacidad !== "no");
      if (d.requiere_discapacidad_grado != null && (p.discapacidad || "no") !== d.requiere_discapacidad_grado) return false;
      if (d.edad_max != null && d.edad_min_alt != null) {
        // exime_edad_discapacidad_grado: solo ese grado exime de la edad (Cantabria, art. 2.1)
        const discEdad = d.exime_edad_discapacidad_grado != null ? (p.discapacidad || "no") === d.exime_edad_discapacidad_grado : disc;
        if (edad >= d.edad_max && edad < d.edad_min_alt && !discEdad) return false;
      } else {
        if (d.edad_max != null && edad >= d.edad_max) return false;
        if (d.edad_min != null && edad < d.edad_min) return false;
      }
      if (d.requiere_discapacidad_contribuyente && !disc && !(d.dependencia_vale && p.dependencia === true)) return false;
      // requiere_flag_contribuyente: circunstancia sí/no de la persona
      // una o varias (lista: todas a la vez)
      if (d.requiere_flag_contribuyente != null && [].concat(d.requiere_flag_contribuyente).some(f => p[camelize(f)] !== true)) return false;
      // excluye_flag_contribuyente: no puede tener esa circunstancia (CyL, art. 6: usuario de residencia pública)
      if (d.excluye_flag_contribuyente != null && [].concat(d.excluye_flag_contribuyente).some(f => p[camelize(f)] === true)) return false;
      if (d.requiere_trabajo_o_actividad && !p.trabajo && !p.actividades) return false;
      // requiere_actividad_o_prestacion: trabajo (o pensión), actividades o desempleo (Madrid, art. 11 bis.4.c)
      if (d.requiere_actividad_o_prestacion && !p.trabajo && !p.actividades && !p.desempleado) return false;
      return true;
    };
    const esFamiliar = d =>
      ["fija_por_hijo", "fija_por_hijo_nacido", "porcentaje_campo_hijo", "porcentaje_campos_hijo", "fija_por_ascendiente", "fija_por_familiar_discapacidad", "fija_por_persona_flag"].includes(d.tipo) ||
      (d.tipo === "fija" && (d.requiere_familia_numerosa != null || d.familia_numerosa_categoria != null ||
        d.requiere_monoparental || d.descendientes_min != null || d.requiere_dependiente_a_cargo ||
        d.requiere_familiar_discapacidad_65 || d.requiere_parto_multiple || d.requiere_hijo_con != null));
    const prorratea = d => d.prorratea_progenitores == null ? esFamiliar(d) : !!d.prorratea_progenitores;
    // descendientes que generan el mínimo por descendientes (mismo filtro que minimoPersonalFamiliar)
    const descendientesConMinimo = () => {
      const md = P.estatal.minimo_descendientes;
      return desc.filter(h => num(h.rentasPropias) <= md.limite_rentas_descendiente &&
        (num(h.edad, 99) < md.edad_maxima || (h.discapacidad && h.discapacidad !== "no")));
    };
    // suma de bases imponibles (general + ahorro) de los declarantes, declaren individual o
    // conjuntamente, y de los descendientes con mínimo (Madrid, art. 14); la del descendiente:
    // la de sus rentas, si constan, o `rentasPropias`
    const baseProgenitoresDescendientes = () => {
      const bi = p => { const r = agregarRentas([p], P, "comun"); return r.baseImponibleGeneral + r.baseImponibleAhorro; };
      return decs.reduce((s, p) => s + bi(p), 0) +
        descendientesConMinimo().reduce((s, h) => { const b = bi(h); return s + (b > 0 ? b : num(h.rentasPropias)); }, 0);
    };
    // descendientes y ascendientes con discapacidad que dan derecho al mínimo por discapacidad
    // (mismos filtros que minimoPersonalFamiliar); gastosAsistencia: solo los que además generan
    // el mínimo por gastos de asistencia (Andalucía, art. 18)
    const familiaresDiscapacidadMinimo = gastosAsistencia => {
      const md = P.estatal.minimo_descendientes, ma = P.estatal.minimo_ascendientes;
      const tieneDisc = p => !!(p.discapacidad && p.discapacidad !== "no");
      let fam = desc.filter(h => tieneDisc(h) && num(h.rentasPropias) <= md.limite_rentas_descendiente)
        .concat(asc.filter(a => tieneDisc(a) && num(a.rentasPropias) <= ma.limite_rentas_ascendiente && num(a.convivenciaMeses, 12) >= 6));
      if (gastosAsistencia) fam = fam.filter(p => p.ayudaTerceros || p.movilidadReducida || p.discapacidad === "65_mas");
      return fam;
    };

    const pasaPuertas = d => {
      const b = basePuerta(d);
      if (d.base_ahorro_max != null && baseAhorro > d.base_ahorro_max) return false;
      // limite_base_mas_campo: base imponible + ese campo del ámbito <= max (Asturias, art. 12.5: alimentos exentos)
      if (d.limite_base_mas_campo != null &&
          baseImp + ambito.reduce((s, p) => s + num(p[camelize(d.limite_base_mas_campo.campo)]), 0) > d.limite_base_mas_campo.max) return false;
      let bmi = d.base_max_individual, bmc = d.base_max_conjunta;
      // base_max_municipio: límites más altos si se reside en un municipio pequeño, y ninguno
      // para la familia numerosa si sin_limite_familia_numerosa (Extremadura, art. 12 bis)
      const bm = d.base_max_municipio;
      if (bm != null && hogar.municipioHabitantes != null && hogar.municipioHabitantes <= bm.hab_max) {
        if (bm.sin_limite_familia_numerosa === true && hogar.familiaNumerosa && hogar.familiaNumerosa !== "no") { bmi = null; bmc = null; }
        else { bmi = bm.individual; bmc = bm.conjunta; }
      }
      if (bmi != null && !esConj && b > bmi) return false;
      if (bmc != null && esConj && b > bmc) return false;
      if (d.base_min_individual != null && !esConj && b < d.base_min_individual) return false;
      if (d.base_min_conjunta != null && esConj && b < d.base_min_conjunta) return false;
      const eUf = num(d.miembros_uf_hijos_edad_max, 17);
      const bUf = d.base_max_unidad_familiar == null && d.base_max_por_miembro_uf == null ? 0
        : d.suma_bases === "imponibles" ? baseImponibleUf(eUf) : baseTotal;
      if (d.base_max_unidad_familiar != null && bUf > d.base_max_unidad_familiar) return false;
      // límite de la UF por miembro (Madrid, art. 18.2): declarantes + descendientes < 18
      if (d.base_max_por_miembro_uf != null &&
          bUf > d.base_max_por_miembro_uf * (decsUf.length + desc.filter(h => num(h.edad, 99) <= eUf).length)) return false;
      // requiere_conyuge_discapacidad_65_no_declarante (Andalucía, art. 17): en conjunta, uno de
      // los dos con discapacidad >= 65 %; en individual, el otro declarante, no obligado a declarar
      if (d.requiere_conyuge_discapacidad_65_no_declarante) {
        const d65 = p => (p.discapacidad || "no") === "65_mas";
        if (decs.length < 2) return false;
        if (esConj) { if (!decs.some(d65)) return false; }
        else if (!decs.some(p => !idsAmbito.has(p.id) && d65(p) && !obligacionDeclararPersona(p, P).obligado)) return false;
      }
      // base_max_progenitores_descendientes / descendientes_con_minimo_min (Madrid, art. 14)
      if (d.base_max_progenitores_descendientes != null && baseProgenitoresDescendientes() > d.base_max_progenitores_descendientes) return false;
      if (d.descendientes_con_minimo_min != null && descendientesConMinimo().length < d.descendientes_con_minimo_min) return false;
      if (d.requiere_familia_numerosa_reciente && !hogar.familiaNumerosaReciente) return false;
      // descendientes_sin_deduccion: no cuentan los que dan derecho a esa otra deducción
      // descendientes_edad_max_cuenta: descendientes_min/max solo cuentan a los de edad <= E
      // descendientes_menores_o_disc_rentas_max: solo cuentan los menores de 18 años o con discapacidad
      // con rentasPropias <= R (Asturias, art. 12.2)
      // Con él, además (art. 12): convive (convivenciaMeses >= 6; con menos, custodia compartida, 12.6) o está
      // internado sin convivir (hijo_sin_convivencia_flag, 12.2.c); y convivir con un descendiente que no da
      // derecho y tiene rentas > R hace perder la deducción (12.4)
      const dmr = d.descendientes_menores_o_disc_rentas_max;
      const hsc = d.hijo_sin_convivencia_flag != null ? camelize(d.hijo_sin_convivencia_flag) : null;
      const convH = h => num(h.convivenciaMeses, 12) >= 6;
      const internoH = h => hsc != null && h[hsc] === true;
      const cualificaH = h => (num(h.edad, 99) < 18 || (h.discapacidad && h.discapacidad !== "no")) &&
        num(h.rentasPropias) <= dmr && (convH(h) || internoH(h));
      if (dmr != null && desc.some(h => convH(h) && !internoH(h) && !cualificaH(h) && num(h.rentasPropias) > dmr)) return false;
      const descN = dmr != null ? desc.filter(cualificaH) : desc;
      let nd = d.descendientes_edad_max_cuenta != null
        ? descN.filter(h => num(h.edad, 99) <= d.descendientes_edad_max_cuenta).length : descN.length;
      if (d.descendientes_sin_deduccion != null) {
        const d2 = da.lista.find(x => x.id === d.descendientes_sin_deduccion);
        if (d2 && pasaPuertas(d2)) {
          const v2 = num(d2.anios_ventana, 1);
          nd = descN.filter(h => !(num(h.edad, 99) <= v2 - 1 || h.nacidoEnEjercicio)).length;
        }
      }
      if (d.descendientes_min != null && nd < d.descendientes_min) return false;
      if (d.descendientes_max != null && nd > d.descendientes_max) return false;
      // con prorrateo_dias_descendientes basta un día con derecho (también el del hijo que cumple la edad en el año)
      if (d.prorrateo_dias_descendientes != null) { if (diasDescendientes(d.prorrateo_dias_descendientes) <= 0) return false; }
      else if (d.descendiente_edad_max != null && !desc.some(h => num(h.edad, 99) <= d.descendiente_edad_max)) return false;
      if (!ambito.some(p => pasaPersonales(d, p))) return false;
      if (d.requiere_familia_numerosa === "especial" && hogar.familiaNumerosa !== "especial") return false;
      if (d.requiere_familia_numerosa === true && (!hogar.familiaNumerosa || hogar.familiaNumerosa === "no")) return false;
      if (d.familia_numerosa_categoria != null) {
        const catH = hogar.familiaNumerosa === "especial" ? "especial"
          : (hogar.familiaNumerosa && hogar.familiaNumerosa !== "no") ? "general" : "no";
        if (catH !== d.familia_numerosa_categoria) return false;
      }
      if (d.requiere_monoparental && hogar.tipoUnidadFamiliar !== "monoparental") return false;
      if (d.requiere_titulo_monoparental != null && (hogar.tituloMonoparental || "no") !== d.requiere_titulo_monoparental) return false;
      if (d.requiere_dependiente_a_cargo) {
        const hayDep = asc.some(p => num(p.edad, 0) >= 75) ||
          asc.concat(desc).some(p => (p.discapacidad || "no") === "65_mas");
        if (!hayDep) return false;
      }
      if (d.requiere_familiar_discapacidad_65 &&
          !asc.concat(desc).some(p => (p.discapacidad || "no") === "65_mas")) return false;
      if (d.requiere_parto_multiple && !hogar.partoMultiple) return false;
      // requiere_hijo_con: algún descendiente con esa circunstancia (CyL, art. 4.4.c)
      if (d.requiere_hijo_con != null && !desc.some(h => h[camelize(d.requiere_hijo_con)] === true)) return false;
      // requiere_familiar_discapacidad_conviviente: descendiente o ascendiente con mínimo y discapacidad,
      // o cónyuge fuera del ámbito con discapacidad y base imponible <= 8.000 € (Madrid, art. 11 bis.2.c y 3)
      if (d.requiere_familiar_discapacidad_conviviente) {
        // familiar_dependencia: también el familiar > 65 años con dependencia (letra b) y el hermano que convive
        const cuida = p => !!(p.discapacidad && p.discapacidad !== "no") || (d.familiar_dependencia && p.dependencia === true && num(p.edad, 0) >= 65);
        const otros = decs.filter(p => !idsAmbito.has(p.id) && cuida(p) && num(p.convivenciaMeses, 12) >= 6 &&
          biPersona(p) <= P.estatal.minimo_descendientes.limite_rentas_descendiente);
        const maF = P.estatal.minimo_ascendientes;
        const ascMinF = asc.filter(a => num(a.rentasPropias) <= maF.limite_rentas_ascendiente &&
          (num(a.edad, 0) >= maF.edad_minima || (a.discapacidad && a.discapacidad !== "no")) && num(a.convivenciaMeses, 12) >= 6);
        const hermano = d.familiar_dependencia && ambito.some(p => p.conviveHermanoDependiente === true);
        if (!descendientesConMinimo().concat(ascMinF).some(cuida) && !otros.length && !hermano) return false;
      }
      // algún familiar con el mínimo por discapacidad y el de gastos de asistencia (Andalucía, art. 18.3)
      if (d.requiere_familiar_gastos_asistencia && !familiaresDiscapacidadMinimo(true).length) return false;
      // discapacidad >= 65 % de un declarante (o de la persona del ámbito) o de un descendiente
      if (d.requiere_discapacidad_65_de != null) {
        const quien = (d.requiere_discapacidad_65_de === "contribuyente_o_descendientes" ? ambito : decs).concat(desc);
        if (!quien.some(p => (p.discapacidad || "no") === "65_mas")) return false;
      }
      // municipio de residencia: población máxima y/o lista oficial de zonas despobladas
      if (d.municipio_hab_max != null && (hogar.municipioHabitantes == null || hogar.municipioHabitantes > d.municipio_hab_max)) return false;
      if (d.requiere_zona_despoblada && !hogar.zonaDespoblada) return false;
      if (d.excluye_zona_despoblada && hogar.zonaDespoblada) return false;
      if (d.municipio_hab_min != null && hogar.municipioHabitantes != null && hogar.municipioHabitantes < d.municipio_hab_min) return false;
      if (d.requiere_desempleo && !decs.some(p => p.desempleado)) return false;
      if (d.requiere_progenitores_trabajan && !decs.every(p => p.trabajo || p.actividades)) return false;
      return true;
    };

    // reducción lineal (taper) entre dos umbrales de base
    const factorTaper = d => {
      const tp = esConj ? d.taper_conjunta : d.taper_individual;
      if (!tp) return 1;
      const b = basePuerta(d);
      if (b <= tp[0]) return 1;
      return Math.max(0, Math.min(1, 1 - (b - tp[0]) / (tp[1] - tp[0])));
    };

    // días del año con derecho por los descendientes (prorrateo_dias_descendientes: {campo, edad_max};
    // Illes Balears, art. 6 bis.5): ver dias_descendientes() en R/06_deducciones.R
    const diasEjAut = (() => { const a = Math.trunc(num(P.ejercicio)); return (a % 4 === 0 && a % 100 !== 0) || a % 400 === 0 ? 366 : 365; })();
    const diasDescendientes = pdd => desc.reduce((s, h) => {
      const e = num(h.edad, 99), v = num(h[camelize(pdd.campo)]);
      if (e <= pdd.edad_max) return s + Math.min(diasEjAut, v > 0 ? v : diasEjAut);
      if (e === pdd.edad_max + 1) return s + Math.min(diasEjAut, Math.max(0, v));
      return s;
    }, 0);
    // limite_prorratea_con_derecho: el otro declarante (individual) también tiene derecho (Illes Balears, art. 6 bis.4)
    const otroConDerecho = d => decs.filter(p => !idsAmbito.has(p.id)).some(p => num(p[camelize(d.campo)]) > 0 &&
      (!d.requiere_trabajo_o_actividad || p.trabajo || p.actividades) &&
      (d.base_max_individual == null || biPersona(p) <= d.base_max_individual));

    const cand = [];
    const usadoComp = {}, usadoBase = {};   // topes compartidos entre deducciones (ver abajo)
    for (const d of da.lista) {
      if (d.aplicar_al_final) continue;
      if (!pasaPuertas(d)) continue;
      let val = 0; let porHijo = {};
      const ft = factorTaper(d);
      let limBase = (esConj && d.limite_conjunta != null) ? d.limite_conjunta : d.limite;
      // limite_familia_numerosa_o_monoparental / limite_por_contribuyente: ver R/06_deducciones.R (C. Valenciana, art. 4.Uno.ac)
      if (d.limite_familia_numerosa_o_monoparental != null && limBase != null &&
          ((hogar.familiaNumerosa || "no") !== "no" || hogar.tipoUnidadFamiliar === "monoparental")) limBase = d.limite_familia_numerosa_o_monoparental;
      if (d.limite_por_contribuyente && esConj && limBase != null) limBase *= ambito.length;
      // limite_por_tramo_base: límite por hijo según el tramo de la base (Asturias, art. 14 ter; Aragón, art. 110-11; CLM, art. 3)
      if (d.limite_por_tramo_base != null) limBase = limiteTramoBase(d.limite_por_tramo_base, esConj, basePuerta(d));
      const taperEnLimite = (d.tipo === "porcentaje_campo" || d.tipo === "porcentaje_campo_hijo") && limBase != null;
      let lim = taperEnLimite ? limBase * ft : limBase;
      // prorrateo_dias_descendientes / limite_prorratea_con_derecho: ver R/06_deducciones.R (Illes Balears, art. 6 bis.4 y 5)
      if (d.prorrateo_dias_descendientes != null && lim != null) lim *= Math.min(1, diasDescendientes(d.prorrateo_dias_descendientes) / diasEjAut);
      if (d.limite_prorratea_con_derecho && indCompartido && lim != null && otroConDerecho(d)) lim /= 2;
      if (d.tipo === "fija") {
        val = num(d.importe);
        // por_declarante_en_conjunta: en conjunta, una vez por cada cónyuge que cumple
        if (d.por_declarante_en_conjunta && esConj) val *= ambito.filter(p => pasaPersonales(d, p)).length;
      }
      else if (d.tipo === "porcentaje_campo") {
        // gasto propio de las personas del ámbito; el de hijos/ascendientes se reparte en individual
        let base = 0;
        // campos_adicionales: otros campos que suman a la base (lo no deducido de años anteriores; Cantabria, art. 2.3)
        const camposBase = [d.campo, ...(d.campos_adicionales || [])];
        for (const m of hogar.miembros) {
          const v = camposBase.reduce((s, c) => s + num(m[camelize(c)]), 0);
          // gasto_solo_de_quien_cumple: solo el del declarante que cumple los requisitos personales (Madrid, art. 12)
          if (m.rol === "declarante" || m.rol === "conyuge") { if (idsAmbito.has(m.id) && (!d.gasto_solo_de_quien_cumple || pasaPersonales(d, m))) base += v; }
          else base += indCompartido ? v / nProg : v;
        }
        const gastoBruto = base;
        // pagos_min_pct_base_imponible: el gasto tiene que superar ese % de 0435 + 0460 (Madrid, art. 8)
        if (d.pagos_min_pct_base_imponible != null && !(base > num(d.pagos_min_pct_base_imponible) * baseImp)) base = 0;
        // valor_max_base: si el valor supera ese importe no hay deducción (CyL, art. 9.g: vehículo de 40.000 €)
        if (d.valor_max_base != null && base > d.valor_max_base) base = 0;
        // base_maxima_por_unidad: la base no pasa de la suma de importe x campo en el ámbito (CyL, art. 8.3: empleos creados)
        if (d.base_maxima_por_unidad != null)
          base = Math.min(base, Object.entries(d.base_maxima_por_unidad).reduce((s, [c, imp]) =>
            s + num(imp) * ambito.reduce((t, p) => t + num(p[camelize(c)]), 0), 0));
        if (d.base_maxima != null) base = Math.min(base, d.base_maxima);
        // base_max_pct_base_liquidable: p. ej. donativos, 10 % de la base liquidable
        if (d.base_max_pct_base_liquidable != null) base = Math.min(base, d.base_max_pct_base_liquidable * baseTotal);
        // base_max_compartida: la suma de las bases con la misma clave (y la de los donativos estatales,
        // si se indica) no pasa de ese % de la base liquidable (Cantabria, art. 2.4)
        const bmc = d.base_max_compartida;
        if (bmc != null) {
          const est = bmc.con_donativos_estatales ? ambito.reduce((s, p) => s + num(p.donativos), 0) : 0;
          const usado = num(usadoBase[bmc.clave]);
          base = Math.min(base, Math.max(0, num(bmc.pct_base_liquidable) * baseTotal - est - usado));
          usadoBase[bmc.clave] = usado + base;
        }
        val = base * num(d.porcentaje);
        // limite_por_hijo_adicional: el límite sube por cada descendiente a partir del segundo;
        // en individual con dos progenitores se reparte (Canarias, art. 7 bis)
        let limC = lim;
        // incremento_limite_discapacidad_65: el límite sube ese importe por cada contribuyente del ámbito
        // con discapacidad >= 65 % (Cantabria, arts. 2.3 y 2.7)
        if (d.incremento_limite_discapacidad_65 != null && limC != null)
          limC += d.incremento_limite_discapacidad_65 * ambito.filter(p => p.discapacidad === "65_mas").length;
        if (d.limite_por_hijo_adicional != null && limC != null) {
          limC += Math.max(0, desc.length - 1) * d.limite_por_hijo_adicional;
          if (indCompartido) limC /= nProg;
        }
        // minora_deduccion_estatal_da58: el límite baja en lo que da la deducción estatal de la DA 58.ª por el
        // mismo vehículo, la de este ejercicio y la ya practicada en otro (CyL, art. 9.g)
        if (d.minora_deduccion_estatal_da58 && limC != null)
          limC = Math.max(0, limC - ambito.reduce((s, p) => s + da58Vehiculo(p, P) + num(p.deduccionDa58OtroEjercicio), 0));
        // minora_incremento_guarderia_estatal: se resta el incremento de la deducción estatal por maternidad
        // (art. 81.2) del límite y de la deducción, con el tope del gasto efectivo (CyL, art. 5.1)
        if (d.minora_incremento_guarderia_estatal) {
          const incG = maternidadEstatal(hogar, P, modo, declaranteId).incrementoGuarderia;
          if (limC != null) limC = Math.max(0, limC - incG);
          val = Math.min(val, Math.max(0, base * num(d.porcentaje) - incG));
        }
        // limite_por_declarante_en_conjunta: en conjunta, el límite vale para cada cónyuge que cumple los
        // requisitos personales, sobre su propio gasto (Asturias, art. 14 sexdecies)
        if (d.limite_por_declarante_en_conjunta && esConj && limC != null)
          val = Math.min(val, ambito.reduce((s, p) => s + (pasaPersonales(d, p)
            ? Math.min(num(d.porcentaje) * num(p[camelize(d.campo)]), limC) : 0), 0));
        else if (limC != null) val = Math.min(val, limC);
        // limite_neto_ayudas: la deducción no pasa de lo pagado menos las ayudas públicas recibidas (CyL, art. 7.5)
        if (d.limite_neto_ayudas != null)
          val = Math.min(val, Math.max(0, gastoBruto - ambito.reduce((s, p) => s + num(p[camelize(d.limite_neto_ayudas)]), 0)));
        if (d.limite_pct_cuota_autonomica != null && cuotaIntegraAut != null && !Number.isNaN(cuotaIntegraAut))
          val = Math.min(val, cuotaIntegraAut * d.limite_pct_cuota_autonomica);
      } else if (d.tipo === "porcentaje_campo_hijo") {
        // prorrata_meses_edad_hijo: el hijo con esa edad a 31-12 cuenta por los meses hasta su cumpleaños (mesNacimiento
        // incluido) sobre 12; campo_ayudas: ayudas percibidas por el hijo, que minoran la deducción tras el límite
        // (Asturias, art. 14 bis.4 y 5)
        // solo_descendientes_con_minimo: solo los hijos que generan el mínimo por descendientes (Aragón, art. 110-11)
        for (const h of (d.solo_descendientes_con_minimo ? descendientesConMinimo() : desc)) {
          if (d.edad_hijo_max != null && num(h.edad, 99) > d.edad_hijo_max) continue;
          // edad_hijo_min: el año en que el hijo cumple esa edad (Castilla-La Mancha, art. 3 bis.3)
          if (d.edad_hijo_min != null && num(h.edad, 99) < d.edad_hijo_min) continue;
          const fh = d.prorrata_meses_edad_hijo != null && num(h.edad, 99) === d.prorrata_meses_edad_hijo
            ? Math.min(12, Math.max(0, num(h.mesNacimiento))) / 12 : 1;
          let v = num(h[camelize(d.campo)]) * num(d.porcentaje);
          if (lim != null) v = Math.min(v, lim);
          v *= fh;
          if (d.campo_ayudas != null) v = Math.max(0, v - num(h[camelize(d.campo_ayudas)]));
          if (d.incompatible_por_hijo_con != null) porHijo[h.id != null ? h.id : String(Object.keys(porHijo).length)] = v;
          val += v;
        }
      } else if (d.tipo === "porcentaje_campos_hijo") {
        // varios gastos por hijo con su porcentaje y un límite único por hijo (Madrid, art. 11)
        // solo_descendientes_con_minimo, edad_hijo_min, limite_global_hijos y campo_ayudas (CLM, art. 3.3): ver R
        const cp = d.campos || {}, lsc = d.limite_si_campo, pc = d.primer_ciclo, lgh = !!d.limite_global_hijos;
        let nConGasto = 0, ayudasH = 0;
        for (const h of (d.solo_descendientes_con_minimo ? descendientesConMinimo() : desc)) {
          if (d.edad_hijo_max != null && num(h.edad, 99) > d.edad_hijo_max) continue;
          if (d.edad_hijo_min != null && num(h.edad, 99) < d.edad_hijo_min) continue;
          const enPc = pc != null && num(h.edad, 99) <= pc.edad_hijo_max;
          const usados = enPc ? [].concat(pc.campos) : Object.keys(cp);
          let v = 0;
          for (const k of usados) v += num(h[camelize(k)]) * num(cp[k]);
          const l = enPc ? pc.limite : (lsc && num(h[camelize(lsc.campo)]) > 0 ? lsc.limite : lim);
          if (lgh) { if (v > 0) nConGasto++; }
          else if (l != null) v = Math.min(v, l);
          if (d.campo_ayudas != null) ayudasH += num(h[camelize(d.campo_ayudas)]);
          val += v;
        }
        if (lgh && lim != null) val = Math.min(val, lim * nConGasto);
        val = Math.max(0, val - ayudasH);
      } else if (d.tipo === "fija_por_hijo_nacido") {
        const ventana = num(d.anios_ventana, 1), desde = num(d.anios_ventana_desde, 1);
        // anios_ventana_desde: la ventana empieza en el N-ésimo ejercicio (edad >= N − 1)
        // excluye_hijos_con: ese hijo tiene otra deducción incompatible (Andalucía, art. 11.5)
        const esNacido = h => (h.acogimientoFamiliar === true && !d.incluye_acogidos) ? false
          : (d.excluye_hijos_con != null && h[camelize(d.excluye_hijos_con)] === true) ? false : desde > 1
          ? (!h.nacidoEnEjercicio && num(h.edad, 99) >= desde - 1 && num(h.edad, 99) <= ventana - 1)
          : (num(h.edad, 99) <= ventana - 1 || h.nacidoEnEjercicio);
        // duplica_hijo_discapacidad: x2 por hijo con discapacidad >= 33 %
        const fHijo = h => (d.duplica_hijo_discapacidad && h.discapacidad && h.discapacidad !== "no") ? 2 : 1;
        if (d.importes_por_orden) {
          const ord = desc.slice().sort((a, b) => num(b.edad, 0) - num(a.edad, 0));
          val = 0;
          ord.forEach((h, k) => { if (esNacido(h)) val += num(importePorOrden(d.importes_por_orden, k + 1)) * fHijo(h); });
          // incremento_discapacidad_posterior: hijo de un ejercicio anterior (menor de cinco años) cuya discapacidad
          // >= 33 % se reconoce ahora: una vez más el importe, con su orden entre los hijos (CyL, art. 4.3)
          if (d.incremento_discapacidad_posterior != null) {
            const fl = camelize(d.incremento_discapacidad_posterior), exf = d.excluye_hijos_con != null ? camelize(d.excluye_hijos_con) : null;
            ord.forEach((h, k) => {
              if (h[fl] === true && h.discapacidad && h.discapacidad !== "no" && !esNacido(h) && num(h.edad, 99) <= 4 &&
                  h.acogimientoFamiliar !== true && !(exf && h[exf] === true)) val += num(importePorOrden(d.importes_por_orden, k + 1));
            });
          }
          // incremento por parto múltiple solo si se fija importe_multiple (La Rioja, art. 32.1)
          if (d.importe_multiple != null && hogar.partoMultiple) {
            const nN = desc.filter(esNacido).length;
            val += d.multiple_por_hijo ? num(d.importe_multiple) * nN : num(d.importe_multiple);
          }
        } else {
          const impH = (esConj && d.importe_conjunta != null) ? d.importe_conjunta : num(d.importe);
          val = desc.filter(esNacido).reduce((s, h) => s + impH * fHijo(h), 0);
          if (hogar.partoMultiple) {
            const im = num(d.importe_multiple != null ? d.importe_multiple : impH);
            // multiple_por_hijo: el incremento es por cada hijo nacido en el parto múltiple
            // multiple_solo_primer_anio: solo por los nacidos en el ejercicio (Madrid, art. 4)
            const nacM = desc.filter(h => esNacido(h) && (!d.multiple_solo_primer_anio || num(h.edad, 99) === 0 || h.nacidoEnEjercicio));
            // con duplica_hijo_discapacidad el incremento también se duplica por hijo con discapacidad >= 33 %
            const nM = d.duplica_hijo_discapacidad ? nacM.reduce((s, h) => s + fHijo(h), 0) : nacM.length;
            val += d.multiple_por_hijo ? im * nM : im;
          }
          // importes_parto_multiple: importe total según el número de hijos del parto múltiple (CLM, art. 1)
          const nNac = desc.filter(esNacido).length;
          if (d.importes_parto_multiple && hogar.partoMultiple && nNac >= 2) val = num(importePorOrden(d.importes_parto_multiple, nNac));
        }
      } else if (d.tipo === "fija_por_hijo") {
        const hh = (d.solo_descendientes_con_minimo ? descendientesConMinimo() : desc).filter(h => (d.edad_hijo_min == null || num(h.edad, 99) >= d.edad_hijo_min) &&
                                    (d.edad_hijo_max == null || num(h.edad, 99) <= d.edad_hijo_max) &&
                                    (d.solo_hijos_con == null || h[camelize(d.solo_hijos_con)] === true) &&
                                    ![].concat(d.excluye_hijos_con || []).some(f => h[camelize(f)] === true));
        // hijos_desde_orden: solo cuentan a partir del N-ésimo
        let nH = Math.max(0, hh.length - (num(d.hijos_desde_orden, 1) - 1));
        // duplica_hijo_discapacidad: cada hijo con discapacidad >= 33 % cuenta dos veces
        if (d.duplica_hijo_discapacidad && nH > 0) nH += hh.slice(-nH).filter(h => h.discapacidad && h.discapacidad !== "no").length;
        val = nH * num(d.importe);
        // importes según el orden (Madrid, art. 6) e incremento si convive con los dos progenitores (art. 5)
        if (d.importes_por_orden) val = hh.reduce((s, h, k) => s + num(importePorOrden(d.importes_por_orden, k + 1)), 0);
        // orden_entre_todos_hijos: orden de nacimiento entre todos los descendientes (Murcia, art. 1.Catorce)
        if (d.importes_por_orden && d.orden_entre_todos_hijos) {
          const ordenados = desc.map((h, k) => [num(h.edad, 99), k]).sort((a, b) => b[0] - a[0] || a[1] - b[1]);
          val = desc.reduce((s, h, k) => hh.includes(h)
            ? s + num(importePorOrden(d.importes_por_orden, ordenados.findIndex(x => x[1] === k) + 1)) : s, 0);
        }
        // prorrata_dias_alta: proporcional a los días de alta (diasAltaSs; el año entero si no consta) (Murcia, art. 1.Catorce.4)
        if (d.prorrata_dias_alta) {
          const dias = ambito.filter(p => pasaPersonales(d, p)).map(p => Math.min(diasEjAut, Math.max(0, num(p.diasAltaSs, diasEjAut))));
          val *= Math.max(0, ...dias) / diasEjAut;
        }
        // meses_edad_rango: por los meses con edad de a a b años el último día del mes (C. Valenciana, art. 4.Uno.f): ver R
        if (d.meses_edad_rango != null) {
          const [a, b] = d.meses_edad_rango;
          val = hh.reduce((s, h) => {
            const e = num(h.edad, 99), m = num(h.mesNacimiento);
            const meses = e > a && e <= b ? 12 : e === a ? (m >= 1 ? 13 - m : 0) : e === b + 1 ? (m >= 1 ? m - 1 : 0) : 0;
            return s + num(d.importe) * meses / 12;
          }, 0);
        }
        if (d.incremento_ambos_progenitores != null && nProg > 1) val *= 1 + d.incremento_ambos_progenitores;
        // reparto por hijo, para la incompatibilidad hijo a hijo (incompatible_por_hijo_con)
        hh.forEach((h, k) => { porHijo[h.id != null ? h.id : String(k)] = val / hh.length; });
      } else if (d.tipo === "fija_por_unidad") {
        // importe por cada unidad del campo (viviendas, personas acogidas); admite fracciones
        val = num(d.importe) * (d.campo_del_hogar ? decs : ambito).reduce((s, p) => s + num(p[camelize(d.campo)]), 0);
      } else if (d.tipo === "fija_por_ascendiente") {
        // por edad o por discapacidad (ascendiente_discapacidad: omitido = cualquier grado,
        // false = no cuenta, "65_mas" = solo ese grado); requiere_minimo_ascendiente: mismo
        // filtro que el mínimo por ascendientes
        const ma = P.estatal.minimo_ascendientes, ad = d.ascendiente_discapacidad;
        const ascCand = d.requiere_minimo_ascendiente
          ? asc.filter(a => num(a.rentasPropias) <= ma.limite_rentas_ascendiente && (a.edad >= ma.edad_minima || (a.discapacidad && a.discapacidad !== "no")) && num(a.convivenciaMeses, 12) >= 6)
          : asc;
        // excluye_familiar_discapacidad_grado: no cuenta el que da derecho al mínimo por discapacidad de ese grado (CLM, art. 5)
        const famEx = d.excluye_familiar_discapacidad_grado != null
          ? familiaresDiscapacidadMinimo(false).filter(p => (p.discapacidad || "no") === d.excluye_familiar_discapacidad_grado) : [];
        const cuenta = ascCand.filter(a => !famEx.includes(a)).filter(a => {
          const disc = a.discapacidad || "no";
          const porDisc = disc !== "no" && ad !== false && (ad == null || disc === ad) &&
            num(a.edad, 0) >= num(d.edad_ascendiente_min_discapacidad, 0);
          return num(a.edad, 0) >= num(d.edad_ascendiente_min, 65) || porDisc;
        }).length;
        val = cuenta * num(d.importe);
      } else if (d.tipo === "fija_por_persona_flag") {
        // importe por cada persona del núcleo familiar (declarantes y descendientes/ascendientes
        // con mínimo) con el flag (Andalucía, art. 22 quater: enfermedad celíaca)
        const ma = P.estatal.minimo_ascendientes, fl = camelize(d.flag);
        const ascMin = asc.filter(a => num(a.rentasPropias) <= ma.limite_rentas_ascendiente &&
          (num(a.edad, 0) >= ma.edad_minima || (a.discapacidad && a.discapacidad !== "no")) && num(a.convivenciaMeses, 12) >= 6);
        val = decs.concat(descendientesConMinimo(), ascMin).filter(p => p[fl] === true).length * num(d.importe);
        // propio_sin_prorrateo: el ámbito cuenta como propio (el cónyuge, solo en conjunta) sin reparto; el de
        // descendientes y ascendientes se reparte entre los progenitores en individual (Asturias, art. 14 novodecies)
        if (d.propio_sin_prorrateo) {
          const nf = l => l.filter(p => p[fl] === true).length;
          val = (nf(ambito) + nf(descendientesConMinimo().concat(ascMin)) / (indCompartido ? nProg : 1)) * num(d.importe);
        }
      } else if (d.tipo === "fija_por_familiar_discapacidad") {
        // importe por cada descendiente o ascendiente con el mínimo por discapacidad (Andalucía, art. 18.1)
        // familiar_discapacidad_grado: solo los de ese grado (CLM, art. 5)
        val = familiaresDiscapacidadMinimo(false).filter(p => d.familiar_discapacidad_grado == null ||
          (p.discapacidad || "no") === d.familiar_discapacidad_grado).length * num(d.importe);
      } else if (d.tipo === "fija_por_dependiente") {
        // por persona dependiente que convive (Murcia, art. 1.Catorce.3 y 5): ver R/06_deducciones.R
        const dg = d.discapacidad_grado || "65_mas", conv = p => num(p.convivenciaMeses, 12) >= 6;
        const na = asc.filter(a => conv(a) && (num(a.edad, 0) >= num(d.edad_ascendiente_min, 75) || (a.discapacidad || "no") === dg)).length;
        const nd = desc.filter(h => conv(h) && (h.discapacidad || "no") === dg &&
          (d.excluye_hijos_edad_max == null || num(h.edad, 99) > d.excluye_hijos_edad_max)).length;
        val = (na + nd) * num(d.importe);
      } else if (d.tipo === "fija_por_familiar_cuidado") {
        // por familiar a cargo (Cantabria, art. 2.2): ver R/06_deducciones.R
        const dg = d.discapacidad_grado || "65_mas", conv = p => num(p.convivenciaMeses, 12) >= 6;
        const dis = p => (p.discapacidad || "no") === dg;
        const rmax = p => dis(p) ? d.rentas_max_discapacidad : d.rentas_max;
        const rentOk = p => rmax(p) == null || num(p.rentasPropias) <= rmax(p);
        const dem = num(d.desc_edad_max, 2);
        let vNac = -1;
        if (d.excluye_hijos_de != null) {
          const d2 = da.lista.find(x => x.id === d.excluye_hijos_de);
          if (d2 && pasaPuertas(d2)) vNac = num(d2.anios_ventana, 1) - 1;
        }
        let n = 0;
        for (const h of desc) {
          const e = num(h.edad, 99);
          if (!rentOk(h)) continue;
          if (e <= dem && (dis(h) || !(vNac >= 0 && e <= vNac))) n++;
          if (dis(h) && (conv(h) || e <= dem)) n++;
        }
        for (const a of asc) {
          if (!rentOk(a) || !conv(a)) continue;
          if (num(a.edad, 0) >= num(d.asc_edad_min, 70)) n++;
          if (dis(a)) n++;
        }
        const cony = esConj ? decs : decs.filter(p => !idsAmbito.has(p.id));
        // el cónyuge solo da derecho a su pareja: no se reparte (se compensa el reparto general de abajo)
        const nC = cony.filter(p => dis(p) && conv(p) && (d.rentas_max_discapacidad == null || biPersona(p) <= d.rentas_max_discapacidad)).length;
        val = (n + nC * (prorratea(d) && indCompartido ? nProg : 1)) * num(d.importe);
      } else if (d.tipo === "fija_por_miembro_uf_discapacidad") {
        // por contribuyente y miembro de la unidad familiar con discapacidad (Illes Balears, art. 6): ver R
        const imps = d.importes || {}, fl = d.flag != null ? camelize(d.flag) : null;
        const miembrosUf = decs.concat(desc.filter(h => num(h.edad, 99) <= num(d.edad_hijo_max, 17)));
        val = miembrosUf.reduce((s, p) => {
          const di = p.discapacidad || "no";
          if (di === "no") return s;
          if (fl && p[fl] === true) return s + Math.max(num(d.importe_flag), num(imps[di]));
          return s + num(imps[di]);
        }, 0);
      }
      if (!taperEnLimite) val *= ft;
      // prorrateo por los meses en desempleo de los declarantes (12 si no se informa)
      if (d.prorratea_desempleo) {
        const meses = decs.reduce((s, p) => s + (p.desempleado ? num(p.mesesDesempleo, 12) : 0), 0);
        val *= Math.min(12, meses) / 12;
      }
      // incremento por residir en un municipio pequeño (p. ej. +20 % en Galicia, < 5.000 hab.)
      const fm = d.incremento_municipio;
      if (fm && hogar.municipioHabitantes != null && hogar.municipioHabitantes <= fm.hab_max) val *= fm.factor;
      // factor_discapacidad: multiplica el importe si alguien del grupo tiene esa discapacidad
      const fd = d.factor_discapacidad;
      if (fd) {
        const grupoFd = fd.de === "contribuyente_o_descendientes" ? ambito.concat(desc)
          : fd.de === "declarantes_o_descendientes" ? decs.concat(desc) : ambito;
        const cumple = p => { const di = p.discapacidad || "no"; return fd.grado === "65_mas" ? di === "65_mas" : di !== "no"; };
        if (grupoFd.some(cumple)) val *= num(fd.factor, 2);
      }
      // limite_compartido: la suma de las deducciones con la misma clave no pasa de ese importe
      // (por unidad familiar; se reparte después si prorratea). Cantabria, arts. 2.12 y 2.13
      if (d.limite_compartido != null) {
        const lc = d.limite_compartido, usado = num(usadoComp[lc.clave]);
        val = Math.min(val, Math.max(0, num(lc.importe) - usado));
        usadoComp[lc.clave] = usado + val;
      }
      if (prorratea(d) && indCompartido) { val /= nProg; for (const k of Object.keys(porHijo)) porHijo[k] /= nProg; }
      if (val > 0) cand.push({ id: d.id || "ded", val, grupo: d.grupo, incompatibleCon: d.incompatible_con,
        incompatiblePorHijoCon: d.incompatible_por_hijo_con, porHijo });
    }
    // variantes excluyentes: por `grupo`, solo la de mayor importe
    const sel = [];
    for (const c of cand) {
      if (c.grupo != null) {
        const rivales = cand.filter(x => x.grupo === c.grupo);
        let mejor = rivales[0];
        for (const x of rivales) if (x.val > mejor.val) mejor = x;
        if (mejor.id !== c.id) continue;
      }
      sel.push(c);
    }
    // incompatible_por_hijo_con: incompatibles respecto de los mismos descendientes (Asturias, art. 14 bis.7 y
    // 14 duodecies.5): por hijo se queda la de mayor importe (empate: esta) y cada una vale la suma de sus hijos
    for (const c of sel) {
      if (c.incompatiblePorHijoCon == null) continue;
      const ot = sel.find(x => x.id === c.incompatiblePorHijoCon);
      if (!ot) continue;
      let va = 0, vo = 0;
      for (const hid of new Set(Object.keys(c.porHijo).concat(Object.keys(ot.porHijo)))) {
        const a = num(c.porHijo[hid]), b = num(ot.porHijo[hid]);
        if (a >= b) va += a; else vo += b;
      }
      c.val = va; ot.val = vo;
    }
    for (let i = sel.length - 1; i >= 0; i--) if (!(sel[i].val > 0)) sel.splice(i, 1);
    // incompatible_con: esta deducción o las de la lista, la opción de mayor importe (empate: esta)
    const quitar = new Set();
    for (const c of sel) {
      const inc = [].concat(c.incompatibleCon || []);
      if (!inc.length || quitar.has(c.id)) continue;
      const otras = sel.filter(x => inc.includes(x.id) && !quitar.has(x.id));
      if (!otras.length) continue;
      if (c.val >= otras.reduce((s, x) => s + x.val, 0)) otras.forEach(x => quitar.add(x.id));
      else quitar.add(c.id);
    }
    let total = 0; const detalle = {};
    for (const c of sel) {
      if (quitar.has(c.id)) continue;
      detalle[c.id] = red2(c.val); total += c.val;
    }
    // porcentaje_de_deduccion (partos o adopciones múltiples, CyL art. 4.4.a-b): un porcentaje de lo que dan las
    // deducciones del grupo `de_grupo`, según el número de hijos nacidos o adoptados en doce meses (los del
    // ejercicio más los que llevan el flag `hijos_12_meses`); ver R/06_deducciones.R
    for (const d of da.lista) {
      if (d.tipo !== "porcentaje_de_deduccion" || !pasaPuertas(d)) continue;
      const exh = d.excluye_hijos_con != null ? camelize(d.excluye_hijos_con) : null;
      const f12 = d.hijos_12_meses != null ? camelize(d.hijos_12_meses) : null;
      const nH = desc.filter(h => !(exh && h[exh] === true) && (h.nacidoEnEjercicio || num(h.edad, 99) === 0 || (f12 && h[f12] === true))).length;
      const pct = num(importePorOrden(d.porcentajes_por_numero, nH));
      const baseD = sel.filter(c => c.grupo === d.de_grupo && !quitar.has(c.id)).reduce((s, c) => s + c.val, 0);
      const val = baseD * pct;
      if (val > 0) { detalle[d.id] = red2(val); total += val; }
    }
    // 2ª pasada: % de la cuota íntegra autonómica (minorada por defecto; completa con sobre_cuota_integra)
    if (cuotaIntegraAut != null && !Number.isNaN(cuotaIntegraAut)) {
      const baseCuota = Math.max(0, cuotaIntegraAut - total);
      for (const d of da.lista) {
        if (d.tipo !== "porcentaje_cuota_autonomica" || !pasaPuertas(d)) continue;
        if (d.min_descendientes != null && desc.length < d.min_descendientes) continue;
        // sobre_cuota_liquida_autonomica: cuota íntegra autonómica menos todas las autonómicas
        // anteriores y la parte autonómica de las estatales (Madrid, art. 14)
        const b = d.sobre_cuota_integra ? Math.max(0, cuotaIntegraAut)
          : d.sobre_cuota_liquida_autonomica ? Math.max(0, cuotaIntegraAut - total - num(dedEstAut))
          : baseCuota;
        // porcentaje_por_nivel_zona: porcentaje según el tipo de zona (riesgo / intensa / extrema; CLM, art. 12 bis)
        const ppz = d.porcentaje_por_nivel_zona;
        let val = b * (ppz ? num(ppz[hogar.nivelDespoblacion] != null ? ppz[hogar.nivelDespoblacion] : ppz.riesgo) : num(d.porcentaje));
        let lim = (esConj && d.limite_conjunta != null) ? d.limite_conjunta : d.limite;
        // por_declarante_en_conjunta: en conjunta, un límite por cada contribuyente que cumpla (Cantabria, art. 2.11.5)
        if (lim != null && d.por_declarante_en_conjunta && esConj) lim *= ambito.filter(p => pasaPersonales(d, p)).length;
        if (lim != null) val = Math.min(val, lim);
        val *= factorTaper(d);
        if (val > 0) { detalle[d.id || "ded"] = red2(val); total += val; }
      }
    }
    // 3ª pasada: las que se aplican después de todas las demás (Madrid, art. 17 bis)
    for (const d of da.lista) {
      if (!d.aplicar_al_final || !pasaPuertas(d)) continue;
      const val = num(d.porcentaje) * ambito.reduce((s, p) => s + num(p[camelize(d.campo)]), 0);
      if (val > 0) { detalle[d.id || "ded"] = red2(val); total += val; }
    }
    return { detalle, total: red2(total), estado: "cargado" };
  }
  const camelize = s => s.replace(/_([a-z])/g, (_, c) => c.toUpperCase());

  // Meses del año en que el hijo da derecho a la deducción por maternidad (art. 81.1 y 81.3 LIRPF;
  // art. 60.2 RIRPF): nacido en el año, desde su mes de nacimiento (sin él, el año entero); con 1 o 2
  // años, los 12; el año en que cumple 3, los anteriores al de su cumpleaños (ninguno sin el mes)
  function mesesMaternidadHijo(h) {
    let mn = num(h.mesNacimiento);
    mn = mn >= 1 && mn <= 12 ? Math.round(mn) : null;
    const e = h.edad != null ? h.edad : 99, r = [];
    const rango = (a, b) => { for (let k = a; k <= b; k++) r.push(k); return r; };
    if (e === 0) return rango(mn == null ? 1 : mn, 12);
    if (e === 1 || e === 2) return rango(1, 12);
    if (e === 3 && mn != null && mn > 1) return rango(1, mn - 1);
    return r;
  }

  // Deducción por maternidad (art. 81 LIRPF) del declarante que se liquida: si aplica, su importe y el
  // incremento por guardería (art. 81.2), que la deducción de Castilla y León (art. 5.1) resta de la suya.
  // 100 €/mes por hijo desde el mes en que la madre cumple los requisitos (mesRequisitoMaternidad) y 150 €
  // más ese mes; guardería: 1.000 €/año por hijo prorrateados por meses (mesesGuarderia; el año en que
  // cumple 3, hasta agosto) con el límite del gasto no subvencionado de ese hijo (art. 81.3)
  function maternidadEstatal(hogar, P, modo, declaranteId) {
    const dm = P.estatal.deduccion_maternidad;
    const nada = { aplica: false, importe: 0, incrementoGuarderia: 0 };
    const decs = hogar.miembros.filter(m => m.rol === "declarante" || m.rol === "conyuge");
    const indCompartido = modo !== "conjunta" && decs.length > 1 && declaranteId != null;
    const titular = decs.find(m => !!(m.trabajo || m.actividades));
    if (!titular || (indCompartido && titular.id !== declaranteId)) return nada;
    const mr = num(titular.mesRequisitoMaternidad);
    const conMes = mr >= 1 && mr <= 12, desde = conMes ? Math.round(mr) : 1;
    const mensual = dm.importe_anual / 12;
    let ded = 0, topes = 0, inc = 0;
    for (const h of hogar.miembros.filter(m => m.rol === "descendiente")) {
      const mm = mesesMaternidadHijo(h).filter(k => k >= desde);
      ded += mensual * mm.length;
      if (conMes && mm.includes(desde)) ded += dm.incremento_mes_cotizacion;
      let mg = (h.edad != null ? h.edad : 99) === dm.edad_maxima_hijo
        ? Array.from({ length: dm.ultimo_mes_guarderia_cumple_3 }, (_, k) => k + 1) : mm;
      mg = mg.filter(k => k >= desde).length;
      if (h.mesesGuarderia != null) mg = Math.min(mg, Math.max(0, Math.round(h.mesesGuarderia)));
      const tope = dm.incremento_guarderia * mg / 12;
      const gasto = Math.max(0, num(h.gastosGuarderia) - num(h.ayudasPrincipadoGuarderia));
      const usa = Math.min(tope, gasto);
      inc += usa; topes += tope - usa;
    }
    const gastoComun = hogar.miembros.filter(m => m.rol !== "descendiente").reduce((s, m) => s + num(m.gastosGuarderia), 0);
    inc += Math.min(gastoComun, topes);
    if (ded <= 0 && inc <= 0) return nada;
    return { aplica: true, importe: ded + inc, incrementoGuarderia: inc };
  }

  // Rentas anuales de una persona, excluidas las exentas (art. 81 bis.1.d)
  function rentasAnualesPersona(m, P) {
    const cm = rnCapitalMobiliario(m, P, "comun");
    return integroTrabajo(m) + cm.ahorro + cm.general + rnCapitalInmobiliario(m, P, "comun") +
      rnActividades(m, P, "comun") + imputacionInmobiliaria(m, P, "comun") + num(m.gananciasPerdidasNoTransmision);
  }

  // Deducciones "impropias" (art. 81 y 81 bis): maternidad, familia numerosa, discapacidad a cargo y
  // cónyuge con discapacidad. Art. 81 bis: derecho con alta, desempleo o pensión; reparto por partes
  // iguales entre los declarantes con derecho; prorrateo por meses; límite de las cotizaciones totales
  // si se informan (cotizacionesTotales81bis), sin los incrementos de familia numerosa
  function deduccionesImpropias(hogar, P, modo, declaranteId) {
    const e = P.estatal, df = e.deduccion_familia_numerosa_y_discapacidad_cargo;
    const detalle = {}; let total = 0;
    const desc = hogar.miembros.filter(m => m.rol === "descendiente");
    const asc = hogar.miembros.filter(m => m.rol === "ascendiente");
    const decs = hogar.miembros.filter(m => m.rol === "declarante" || m.rol === "conyuge");
    const conDerecho = decs.filter(m => !!(m.trabajo || m.actividades) || m.desempleado === true);
    const nDer = conDerecho.length;
    const liquidan = modo !== "conjunta" && decs.length > 1 && declaranteId != null
      ? conDerecho.filter(m => m.id === declaranteId) : conDerecho;
    const meses12 = x => Math.min(12, Math.max(0, x == null ? 12 : num(x))) / 12;
    const limite = (m, v) => { const lc = num(m.cotizacionesTotales81bis); return lc > 0 ? Math.min(v, lc) : v; };
    // maternidad: una sola vez, al primer progenitor con actividad (el motor no registra el sexo)
    const mat = maternidadEstatal(hogar, P, modo, declaranteId);
    if (mat.aplica) { detalle.maternidad = red2(mat.importe); total += mat.importe; }
    if (nDer > 0 && liquidan.length > 0) {
      if (hogar.familiaNumerosa && hogar.familiaNumerosa !== "no") {
        const esp = hogar.familiaNumerosa === "especial";
        const minimo = esp ? df.minimo_hijos_especial : df.minimo_hijos_general;
        const exceso = Math.max(0, desc.length - minimo);
        const f = meses12(hogar.mesesFamiliaNumerosa);
        const base = df.familia_numerosa_general * f / nDer;
        const incr = ((df.familia_numerosa_especial - df.familia_numerosa_general) * (esp ? 1 : 0) +
          exceso * df.incremento_por_hijo_adicional) * f / nDer;
        const val = liquidan.reduce((s, m) => s + (limite(m, base) + incr), 0);
        if (val > 0) { detalle.familiaNumerosa = red2(val); total += val; }
      }
      const md = e.minimo_descendientes, ma = e.minimo_ascendientes;
      const fam = desc.filter(p => num(p.rentasPropias) <= md.limite_rentas_descendiente)
        .concat(asc.filter(p => num(p.rentasPropias) <= ma.limite_rentas_ascendiente))
        .filter(p => p.discapacidad && p.discapacidad !== "no");
      let val = 0;
      for (const p of fam) {
        const u = df.ascendiente_o_descendiente_discapacidad * meses12(p.mesesDiscapacidadCargo) / nDer;
        val += liquidan.reduce((s, m) => s + limite(m, u), 0);
      }
      if (val > 0) { detalle.discapacidadFamiliaresCargo = red2(val); total += val; }
      val = 0;
      for (const m of liquidan) {
        const cy = decs.find(x => x.id !== m.id);
        if (!cy || !cy.discapacidad || cy.discapacidad === "no" || rentasAnualesPersona(cy, P) > df.rentas_conyuge_maximas) continue;
        val += limite(m, df.conyuge_discapacidad);
      }
      if (val > 0) { detalle.conyugeDiscapacidad = red2(val); total += val; }
    }
    return { detalle, total: red2(total) };
  }

  // ---- Pipeline régimen común -------------------------------------------
  function gravarConMinimo(base, minAplic, escala) {
    return Math.max(0, aplicarEscala(base, escala) - aplicarEscala(Math.min(minAplic, base), escala));
  }

  // Deducción por obtención de rendimientos del trabajo (DA 61.ª LIRPF, Ley 5/2025): por
  // persona con rendimientos íntegros de una relación laboral o estatutaria (no pensiones)
  // bajo el umbral final y otras rentas no superiores al límite; limitada a la parte de la
  // cuota íntegra total que corresponde a esos rendimientos (ver estatal.yaml).
  function deduccionRendimientosTrabajo(personas, P, cuotaIntegraTotal) {
    const d = P.estatal.deduccion_obtencion_rendimientos_trabajo;
    if (!d || cuotaIntegraTotal <= 0) return { total: 0, detalle: {} };
    const filas = personas.map(pe => {
      const tr = pe.trabajo || {};
      const rit = integroTrabajo(pe);
      const neto = Math.max(0, rit - num(tr.cotizacionesSs) - num(tr.otrosGastos));
      const laboral = rit > 0 && !tr.pensionJubilacion;
      const cm = rnCapitalMobiliario(pe, P, "comun");
      let gan = num(pe.gananciasPerdidasNoTransmision);
      for (const el of (pe.ganancias || [])) { const g = gananciaElemento(el, P, "comun"); gan += g.ahorro + g.general; }
      const otras = Math.max(0, rnCapitalInmobiliario(pe, P, "comun")) + Math.max(0, cm.ahorro) + Math.max(0, cm.general) +
        Math.max(0, rnActividades(pe, P)) + Math.max(0, imputacionInmobiliaria(pe, P)) + Math.max(0, gan) +
        (laboral ? 0 : neto);
      return { id: pe.id, rit: laboral ? rit : 0, neto: laboral ? neto : 0, otras };
    });
    const denominador = filas.reduce((s, x) => s + x.neto + x.otras, 0);
    const detalle = {};
    let total = 0;
    for (const x of filas) {
      if (x.rit <= 0 || x.rit >= d.umbral_final || x.otras > d.limite_otras_rentas) continue;
      const importe = x.rit <= d.umbral_pleno ? d.importe_maximo : d.importe_maximo - d.coef_reduccion * (x.rit - d.umbral_pleno);
      const limite = denominador > 0 ? cuotaIntegraTotal * x.neto / denominador : 0;
      const v = Math.max(0, Math.min(importe, limite));
      if (v > 0) { detalle[x.id] = red2(v); total += red2(v); }
    }
    return { total, detalle };
  }

  // Deducciones estatales de la cuota (art. 68 LIRPF): donativos a entidades de la Ley 49/2002 y
  // vivienda habitual en régimen transitorio (DT 18.ª). Gastos propios de las personas del
  // ámbito; cada una se reparte entre la cuota estatal y la autonómica.
  function deduccionesEstatales(personas, P, baseLiquidableTotal) {
    const e = P.estatal, detalle = {};
    let totEst = 0, totAut = 0;
    let donativos = 0, recurrente = false;
    for (const m of personas) { donativos += num(m.donativos); if (m.donativosRecurrentes) recurrente = true; }
    if (donativos > 0) {
      const d = e.deduccion_donativos.ley49_2002;
      // art. 69.1: la BASE de la deducción no puede superar el 10 % de la base liquidable
      const base = Math.min(donativos, baseLiquidableTotal * d.limite_base_liquidable_pct);
      const restoPct = recurrente ? d.resto_porcentaje_recurrente : d.resto_porcentaje;
      const ded = Math.min(base, d.tramo1_limite) * d.tramo1_porcentaje + Math.max(0, base - d.tramo1_limite) * restoPct;
      detalle.donativos = red2(ded);
      totEst += ded / 2; totAut += ded / 2;   // 50 % en cada cuota íntegra
    }
    let viv = 0;
    for (const m of personas) viv += num(m.viviendaTransitoriaPagos);
    if (viv > 0) {
      const dv = e.deduccion_vivienda_transitoria;
      const base = Math.min(viv, dv.base_maxima);
      const dEst = base * dv.porcentaje_estatal, dAut = base * dv.porcentaje_autonomico_defecto;
      detalle.viviendaTransitoria = red2(dEst + dAut);
      totEst += dEst; totAut += dAut;
    }
    // DA 58.ª LIRPF: vehículos eléctricos y puntos de recarga; se restan de la cuota íntegra estatal
    const ve = personas.reduce((s, m) => s + da58Vehiculo(m, P), 0);
    if (ve > 0) { detalle.vehiculoElectrico = red2(ve); totEst += ve; }
    const pr = personas.reduce((s, m) => s + da58Recarga(m, P), 0);
    if (pr > 0) { detalle.recargaVehiculoElectrico = red2(pr); totEst += pr; }
    // DA 50.ª LIRPF: obras de eficiencia energética de viviendas; se restan de la cuota íntegra estatal
    const ob = personas.reduce((s, m) => s + da50Obras(m, P), 0);
    if (ob > 0) { detalle.obrasEficienciaEnergetica = red2(ob); totEst += ob; }
    return { detalle, totalEstatal: red2(totEst), totalAutonomico: red2(totAut) };
  }

  // Deducción estatal por obras de eficiencia energética (DA 50.ª LIRPF): ver da50_obras() en R/06_deducciones.R
  function da50Obras(p, P) {
    const de = P.estatal.deduccion_obras_eficiencia_energetica;
    if (!de) return 0;
    const rd = de.reduccion_demanda, rc = de.reduccion_consumo, rb = de.rehabilitacion_edif;
    const d1 = Math.min(rd.base_maxima, Math.max(0, num(p.obrasReduccionDemanda))) * rd.porcentaje;
    const d2 = Math.min(rc.base_maxima, Math.max(0, num(p.obrasConsumoEnergia))) * rc.porcentaje;
    const disp = Math.max(0, rb.base_acumulada_maxima - num(p.obrasRehabilitacionBaseAnterior));
    const d3 = Math.min(rb.base_maxima, disp, Math.max(0, num(p.obrasRehabilitacionEdificio) + num(p.obrasRehabilitacionPendiente))) * rb.porcentaje;
    return d1 + d2 + d3;
  }

  // Deducción estatal de la DA 58.ª LIRPF por un vehículo eléctrico «enchufable» (15 % del valor de
  // adquisición sin ayudas, base máxima 20.000 €), solo si la persona declara que cumple los requisitos
  // (vehiculoDa58); es el mismo campo adquisicionVehiculoElectrico de las deducciones autonómicas.
  function da58Vehiculo(p, P) {
    const dv = P.estatal.deduccion_vehiculos_electricos;
    if (!dv || p.vehiculoDa58 !== true) return 0;
    return Math.min(dv.base_maxima_vehiculo, Math.max(0, num(p.adquisicionVehiculoElectrico) - num(p.ayudasVehiculoElectrico))) * dv.porcentaje;
  }
  // ... y por los sistemas de recarga (DA 58.ª.3): 15 % de lo pagado sin efectivo ni ayudas, base máxima 4.000 €
  function da58Recarga(p, P) {
    const dv = P.estatal.deduccion_vehiculos_electricos;
    if (!dv) return 0;
    return Math.min(dv.base_maxima_punto_recarga, Math.max(0, num(p.recargaVehiculoElectrico) - num(p.ayudasRecargaVehiculoElectrico))) * dv.porcentaje;
  }

  function liquidarComunScope(hogar, terr, P, modo, declaranteId) {
    const personas = modo === "conjunta"
      ? hogar.miembros.filter(m => m.rol === "declarante" || m.rol === "conyuge" || m.rol === "descendiente")
      : hogar.miembros.filter(m => m.id === declaranteId);
    const r = agregarRentas(personas, P, "comun");

    // reducciones de base
    let big = r.baseImponibleGeneral, bia = r.baseImponibleAhorro;
    const rs = P.estatal.reduccion_prevision_social;
    // por partícipe (arts. 51.6 y 52.1): mín(30 % de sus rendimientos netos, 1.500 € + hasta
    // 8.500 € de contribuciones empresariales), también en tributación conjunta
    let redPsTotal = 0;
    for (const x of r.previsionPorPersona || []) {
      const limite = Math.min(rs.limite_general_pct_rend * x.baseLimite,
        rs.limite_general_abs + Math.min(rs.incremento_contribucion_empresarial, x.empresarial));
      redPsTotal += Math.min(x.individual + x.empresarial, limite);
    }
    const redPs = Math.min(redPsTotal, Math.max(0, big)); big -= redPs;
    const redPc = Math.min(r.pensionesCompensatorias, Math.max(0, big)); big -= redPc;
    const restoPc = r.pensionesCompensatorias - redPc; bia = Math.max(0, bia - Math.min(restoPc, bia));
    let redConj = 0;
    if (modo === "conjunta") {
      const rc = P.estatal.reduccion_tributacion_conjunta;
      redConj = hogar.tipoUnidadFamiliar === "monoparental" ? rc.monoparental : rc.biparental;
      const ap = Math.min(redConj, Math.max(0, big)); big -= ap;
      bia = Math.max(0, bia - Math.min(redConj - ap, bia));
    }
    const blg = Math.max(0, big), bla = Math.max(0, bia);

    const mpf = minimoPersonalFamiliar(hogar, P, modo, declaranteId);
    const minimo = mpf.total;
    const eGE = P.estatal.escala_general_estatal, eGA = terr.escala_general_autonomica;
    const eAE = P.estatal.escala_ahorro_estatal, eAA = P.estatal.escala_ahorro_autonomica;
    const minEnGeneral = Math.min(minimo, blg), minEnAhorro = Math.max(0, minimo - blg);
    // mínimo para el gravamen autonómico (importes propios de la CCAA, si los tiene)
    const mpfAut = minimoPersonalFamiliar(hogar, P, modo, declaranteId, terr.minimo_autonomico);
    const minimoAut = mpfAut.total;
    const minAutEnGeneral = Math.min(minimoAut, blg), minAutEnAhorro = Math.max(0, minimoAut - blg);

    let cigEst, cigAut;
    const anual = r.anualidadesAlimentos;
    if (anual > 0 && modo !== "conjunta") {
      const inc = P.estatal.anualidades_alimentos_hijos.incremento_minimo_contribuyente;
      cigEst = Math.max(0, aplicarEscala(anual, eGE) + aplicarEscala(Math.max(0, blg - anual), eGE) - aplicarEscala(Math.min(minimo + inc, blg), eGE));
      cigAut = Math.max(0, aplicarEscala(anual, eGA) + aplicarEscala(Math.max(0, blg - anual), eGA) - aplicarEscala(Math.min(minimoAut + inc, blg), eGA));
    } else {
      cigEst = gravarConMinimo(blg, minEnGeneral, eGE);
      cigAut = gravarConMinimo(blg, minAutEnGeneral, eGA);
    }
    const ciaEst = gravarConMinimo(bla, minEnAhorro, eAE);
    const ciaAut = gravarConMinimo(bla, minAutEnAhorro, eAA);
    const cuotaIntegraEstatal = cigEst + ciaEst;
    const cuotaIntegraAutonomica = cigAut + ciaAut;

    const dedEst = deduccionesEstatales(personas, P, blg + bla);
    const dedAut = deduccionesAutonomicas(hogar, terr, P, modo, blg + bla, cuotaIntegraAutonomica, mpf.total, declaranteId,
      r.baseImponibleGeneral + r.baseImponibleAhorro, minimoAut, r.baseImponibleAhorro, mpf.contribuyente + mpf.descendientes,
      dedEst.totalAutonomico, mpf.descendientes);
    let clEst = Math.max(0, cuotaIntegraEstatal - dedEst.totalEstatal);
    let clAut = Math.max(0, cuotaIntegraAutonomica - dedAut.total - dedEst.totalAutonomico);

    let bonifCm = 0;
    if (terr.bonificacion_residencia) {
      const b = terr.bonificacion_residencia.porcentaje;
      bonifCm = (clEst + clAut) * b;
      clEst *= (1 - b); clAut *= (1 - b);
    }
    const cuotaLiquida = clEst + clAut;
    // DA 61.ª: se resta de la cuota líquida total y da la cuota resultante (no negativa)
    const drt = deduccionRendimientosTrabajo(personas, P, cuotaIntegraEstatal + cuotaIntegraAutonomica);
    drt.total = red2(Math.min(drt.total, cuotaLiquida));
    const cuotaResultante = cuotaLiquida - drt.total;
    const impropias = deduccionesImpropias(hogar, P, modo, declaranteId);
    const cuotaDiferencial = cuotaResultante - r.retenciones - impropias.total;
    const bit = r.baseImponibleGeneral + r.baseImponibleAhorro;

    return {
      modo, regimen: "comun",
      componentesRenta: r,
      baseImponibleGeneral: r.baseImponibleGeneral, baseImponibleAhorro: r.baseImponibleAhorro,
      reduccionesBase: { previsionSocial: redPs, pensionesCompensatorias: redPc, tributacionConjunta: redConj },
      baseLiquidableGeneral: blg, baseLiquidableAhorro: bla,
      minimoPersonalFamiliar: mpf, minimoPersonalFamiliarAutonomico: mpfAut,
      cuotaIntegraEstatal: red2(cuotaIntegraEstatal), cuotaIntegraAutonomica: red2(cuotaIntegraAutonomica),
      cuotaIntegraTotal: red2(cuotaIntegraEstatal + cuotaIntegraAutonomica),
      deduccionesEstatales: dedEst, deduccionesAutonomicas: dedAut, bonificacionResidencia: red2(bonifCm),
      cuotaLiquidaEstatal: red2(clEst), cuotaLiquidaAutonomica: red2(clAut),
      cuotaLiquidaTotal: red2(cuotaLiquida),
      deduccionRendimientosTrabajo: drt,
      cuotaResultanteAutoliquidacion: red2(cuotaResultante),
      retenciones: red2(r.retenciones),
      deduccionesCuotaDiferencial: impropias,
      cuotaDiferencial: red2(cuotaDiferencial),
      tipoMedioEfectivo: bit > 0 ? Math.round(cuotaResultante / bit * 10000) / 10000 : 0
    };
  }

  // ---- País Vasco -------------------------------------------------------
  // Como fusionar_params() de R/01_parametros.R: objetos por clave, listas enteras, null borra.
  function fusionarParams(base, cambios) {
    const out = Object.assign({}, base);
    for (const k of Object.keys(cambios || {})) {
      const v = cambios[k];
      if (v === null) delete out[k];
      else if (v && typeof v === "object" && !Array.isArray(v) && out[k] && typeof out[k] === "object" && !Array.isArray(out[k]))
        out[k] = fusionarParams(out[k], v);
      else out[k] = v;
    }
    return out;
  }

  function liquidarPaisVascoScope(hogar, terrCode, P, modo, declaranteId) {
    // Overrides del territorio sobre el bloque común, como cargar_parametros() en R.
    const ovT = (P.foral_pv.overrides && P.foral_pv.overrides[terrCode]) || {};
    const ovParams = {};
    for (const k of Object.keys(ovT)) if (k !== "nombre" && k !== "norma_base") ovParams[k] = ovT[k];
    const J = fusionarParams(P.foral_pv, ovParams);
    const personas = modo === "conjunta"
      ? hogar.miembros.filter(m => m.rol === "declarante" || m.rol === "conyuge" || m.rol === "descendiente")
      : hogar.miembros.filter(m => m.id === declaranteId);
    const r = agregarRentas(personas, P, "foral_pais_vasco");
    let big = r.baseImponibleGeneral, bia = r.baseImponibleAhorro;
    const redPs = Math.min(reduccionPrevisionPv(r.previsionPorPersona, J.reduccion_prevision_social), Math.max(0, big)); big -= redPs;
    const redPc = Math.min(r.pensionesCompensatorias, Math.max(0, big)); big -= redPc;
    let redConj = 0;
    if (modo === "conjunta") { redConj = J.reduccion_tributacion_conjunta.importe; big = Math.max(0, big - redConj); }
    const blg = Math.max(0, big), bla = Math.max(0, bia);

    const cig = aplicarEscala(blg, J.escala_general_foral);
    const cia = aplicarEscala(bla, J.escala_ahorro_foral);
    const cuotaIntegra = cig + cia;

    let minCuota = J.minoracion_cuota.importe_gipuzkoa || J.minoracion_cuota.importe || 1583;
    const nombre = (P.territorios[terrCode] || {}).nombre;
    if (nombre === "Bizkaia") minCuota = J.minoracion_cuota.importe_bizkaia || minCuota;
    if (nombre === "Araba/Álava") minCuota = J.minoracion_cuota.importe_araba || minCuota;

    const ded = deduccionesForalesPv(hogar, J, modo, blg + bla, ovT, declaranteId);
    const cuotaLiquida = Math.max(0, cuotaIntegra - minCuota - ded.total);
    const bit = r.baseImponibleGeneral + r.baseImponibleAhorro;
    return {
      modo, regimen: "foral_pais_vasco", componentesRenta: r,
      baseImponibleGeneral: r.baseImponibleGeneral, baseImponibleAhorro: r.baseImponibleAhorro,
      reduccionesBase: { previsionSocial: redPs, pensionesCompensatorias: redPc, tributacionConjunta: redConj },
      baseLiquidableGeneral: blg, baseLiquidableAhorro: bla,
      minimoPersonalFamiliar: { total: 0 },
      cuotaIntegraEstatal: 0, cuotaIntegraAutonomica: red2(cuotaIntegra), cuotaIntegraTotal: red2(cuotaIntegra),
      minoracionCuota: red2(minCuota), deduccionesAutonomicas: ded,
      cuotaLiquidaEstatal: 0, cuotaLiquidaAutonomica: red2(cuotaLiquida), cuotaLiquidaTotal: red2(cuotaLiquida),
      deduccionRendimientosTrabajo: { total: 0, detalle: {} }, cuotaResultanteAutoliquidacion: red2(cuotaLiquida),   // DA 61.ª: solo régimen común
      retenciones: red2(r.retenciones), deduccionesCuotaDiferencial: { total: 0, detalle: {} },
      cuotaDiferencial: red2(cuotaLiquida - r.retenciones),
      tipoMedioEfectivo: bit > 0 ? Math.round(cuotaLiquida / bit * 10000) / 10000 : 0
    };
  }

  function deduccionesForalesPv(hogar, J, modo, baseTotal, ovT, declaranteId) {
    ovT = ovT || {};
    const detalle = {}; let total = 0;
    const decs = hogar.miembros.filter(m => m.rol === "declarante" || m.rol === "conyuge");
    const prorr = (modo === "individual" && decs.length > 1) ? 0.5 : 1;
    // personas cuyas circunstancias y gastos propios cuentan en este ámbito
    const ambito = (modo === "conjunta" || declaranteId == null) ? decs : decs.filter(p => p.id === declaranteId);
    const inc6 = num((ovT.deduccion_descendientes && ovT.deduccion_descendientes.incremento_menor_6_anios) != null
      ? ovT.deduccion_descendientes.incremento_menor_6_anios : J.deduccion_descendientes.incremento_menor_6_anios);
    let desc = hogar.miembros.filter(m => m.rol === "descendiente").filter(d => num(d.rentasPropias) <= 8000);
    if (desc.length) {
      let sd = 0;
      desc.forEach((d, i) => {
        const key = i < 4 ? String(i + 1) : "5+";
        let imp = J.deduccion_descendientes.importes[key] || J.deduccion_descendientes.importes["5+"];
        const edad = num(d.edad, 99);
        if (edad < 6) imp += inc6;
        else if (edad < 16) imp += num(J.deduccion_descendientes.incremento_6_a_15_anios);   // Araba, art. 79.2 NF 33/2013
        sd += imp;
      });
      sd *= prorr; detalle.descendientes = red2(sd); total += sd;
    }
    const asc = hogar.miembros.filter(m => m.rol === "ascendiente").filter(a => num(a.rentasPropias) <= 8000 && num(a.convivenciaMeses, 12) >= 6);
    if (asc.length) { const v = asc.length * num(J.deduccion_ascendientes.importe) * prorr; detalle.ascendientes = red2(v); total += v; }
    const dsc = J.deduccion_discapacidad;
    const importeDisc = p => p.discapacidad === "33_64" ? dsc.grado_33_64
      : p.discapacidad === "65_mas" ? (p.ayudaTerceros ? dsc.grado_75_40_puntos_o_gran_dependencia : dsc.grado_65_mas_o_dependencia_moderada) : 0;
    const discTotal = ambito.reduce((s, p) => s + importeDisc(p), 0) + prorr * desc.concat(asc).reduce((s, p) => s + importeDisc(p), 0);
    if (discTotal > 0) { detalle.discapacidad = red2(discTotal); total += discTotal; }
    for (const p of ambito) {
      if (num(p.edad, 0) < 65) continue;
      const cfg = p.edad >= 75 ? J.deduccion_edad.individual.edad_75 : J.deduccion_edad.individual.edad_65;
      const val = baseTotal <= cfg.base_plena ? cfg.importe : baseTotal >= cfg.base_cero ? 0 : Math.max(0, cfg.importe - cfg.coef_reduccion * (baseTotal - cfg.base_plena));
      if (val > 0) { detalle.edad = red2(num(detalle.edad) + val); total += val; }
    }
    // colectivos con porcentaje incrementado (arts. 86 y 87): casilla, familia numerosa o monoparental
    const colectivo = m => !!m.colectivoEspecialVivienda || (hogar.familiaNumerosa || "no") !== "no" || hogar.tipoUnidadFamiliar === "monoparental";
    for (const m of ambito) {
      const alq = num(m.alquilerViviendaPagos);
      if (alq > 0) {
        const da = J.deduccion_alquiler_vivienda;
        const joven = num(m.edad, 99) < num(da.edad_max_incrementada);
        const cfg = joven || colectivo(m) ? da.colectivo_especial : da.general;
        const v = Math.min(alq * cfg.porcentaje, cfg.limite);
        detalle.alquilerVivienda = red2(num(detalle.alquilerVivienda) + v); total += v;
      }
      // compra y cuenta vivienda: base anual común de 8.500 € (R/07_forales.R)
      const adq = num(m.adquisicionViviendaPagos), cv = num(m.cuentaViviendaAportaciones);
      const dq = J.deduccion_adquisicion_vivienda, menor36 = num(m.edad, 99) < 36;
      let baseLibre = dq.cuenta_vivienda && dq.cuenta_vivienda.base_maxima_conjunta != null ? dq.cuenta_vivienda.base_maxima_conjunta : Infinity;
      if (adq > 0) {
        const cfg = menor36 ? dq.menor_36 : colectivo(m) ? dq.colectivo_especial : dq.general;
        const v = Math.min(adq * cfg.porcentaje, cfg.limite_anual);
        baseLibre = Math.max(0, baseLibre - v / cfg.porcentaje);
        detalle.adquisicionVivienda = red2(num(detalle.adquisicionVivienda) + v); total += v;
      }
      if (cv > 0 && dq.cuenta_vivienda) {
        const c = dq.cuenta_vivienda;
        const v = Math.min(cv, baseLibre) * (menor36 ? c.porcentaje_menor_36 : c.porcentaje_general);
        detalle.cuentaVivienda = red2(num(detalle.cuentaVivienda) + v); total += v;
      }
    }
    return { detalle, total: red2(total) };
  }

  // ---- Navarra --------------------------------------------------------
  function deduccionTrabajoNavarra(rnt, pe, P) {
    const dt = P.navarra.deduccion_trabajo_cuota;
    if (!dt || rnt <= 0) return 0;
    let val = 0;
    for (const tr of dt.tramos) {
      if (tr.hasta == null || rnt <= tr.hasta) { val = tr.base - num(tr.coef) * (rnt - num(tr.desde)); break; }
    }
    val = Math.max(0, val);
    if (pe.discapacidad === "33_64" && pe.trabajo && pe.trabajo.trabajadorActivoDiscapacidad) val *= (1 + dt.incremento_discapacidad_33_64);
    if (pe.discapacidad === "65_mas" && pe.trabajo && pe.trabajo.trabajadorActivoDiscapacidad) val *= (1 + dt.incremento_discapacidad_65_mas);
    return Math.min(val, aplicarEscala(rnt, P.navarra.escala_general_foral));
  }

  // Porcentaje de incremento del mínimo por descendientes de Navarra (art. 62.9.b.b´.2.º):
  // 40 % hasta 20.000 € de rentas; entre 20.000 y 30.000 €, 40 − 50 × exceso / 20.000 (dos
  // decimales); nada por encima de 30.000 €.
  function incrementoDescendientesNavarra(rentas, cfg) {
    if (!cfg || rentas > cfg.umbral_final) return 0;
    if (rentas <= cfg.umbral_pleno) return cfg.porcentaje_maximo;
    return red2(cfg.porcentaje_maximo - cfg.coeficiente * (rentas - cfg.umbral_pleno) / cfg.umbral_pleno);
  }

  // Importe por tramos lineales {hasta, base, coef, desde}; por encima del último, cero
  // (incremento del mínimo personal de Navarra desde 2026, art. 62.9.a) c´) a e´)).
  function importePorTramos(x, tramos) {
    for (const tr of tramos)
      if (tr.hasta == null || x <= tr.hasta) return Math.max(0, tr.base - num(tr.coef) * (x - num(tr.desde)));
    return 0;
  }

  // Previsión social foral por persona (R/07_forales.R): País Vasco, arts. 70 a 72 de las NF
  // (5.000 € propias, 8.000 € empleo, tope conjunto); Navarra, art. 55.1.7.º TR (30 % o 50 %
  // desde los 51 años de los rendimientos, y 1.500 € más hasta 8.500 € de la empresa).
  function reduccionPrevisionPv(porPersona, rs) {
    if (!rs) return 0;
    const lim = v => v == null ? Infinity : v;
    return (porPersona || []).reduce((s, x) => s + Math.min(Math.min(x.individual, lim(rs.limite_individual_no_empleo)) +
      Math.min(x.empresarial, lim(rs.limite_individual_empleo)), lim(rs.limite_conjunto)), 0);
  }
  // cuadro de la letra b´).1.º (aportaciones del trabajador al mismo instrumento), como en R
  function cuadroAportacionTrabajadorNavarra(emp, integro, cq) {
    if (!cq) return 0;
    if (integro > cq.integro_coef_1) return emp;
    if (emp <= cq.tramo1_hasta) return emp * cq.coef1;
    if (emp <= cq.tramo2_hasta) return cq.base2 + cq.coef2 * (emp - cq.tramo1_hasta);
    return emp * cq.coef3;
  }
  // + excesos de años anteriores (8.º), seguros colectivos de dependencia (7.º b, 5.000 €),
  // autónomos (4.250 €), solo socios (4.250 €) y aportaciones al cónyuge (9.º, 1.000 €); ver R
  function reduccionPrevisionNavarra(porPersona, rs, rendConyuge = Infinity) {
    if (!rs || rs.limite_general_abs == null) return 0;
    return (porPersona || []).reduce((s, x) => {
      const ps = x.ps || {};
      const pct = num(x.edad) > (rs.edad_porcentaje_incrementado == null ? Infinity : rs.edad_porcentaje_incrementado) ? rs.limite_pct_rend_incrementado : rs.limite_pct_rend;
      const trab = Math.min(num(ps.aportacionTrabajadorEmpleo), cuadroAportacionTrabajadorNavarra(x.empresarial, num(x.integroTrabajo), rs.cuadro_aportacion_trabajador));
      const aut = Math.min(num(ps.aportacionAutonomoEmpleo), num(rs.incremento_autonomos));
      const topeInc = ps.seguroColectivoSoloSocios ? (rs.incremento_solo_socios != null ? rs.incremento_solo_socios : rs.incremento_contribucion_empresarial)
        : rs.incremento_contribucion_empresarial;
      const inc = Math.min(topeInc, x.empresarial + trab + aut);
      const lim = Math.min(pct * x.baseLimite, rs.limite_general_abs + inc);
      let r = Math.min(x.individual + num(ps.excesosAnteriores) + x.empresarial, lim);
      r += Math.min(num(ps.seguroDependenciaEmpresa), num(rs.incremento_seguros_dependencia));
      if (rendConyuge < (rs.rentas_conyuge_maximas == null ? -Infinity : rs.rentas_conyuge_maximas))
        r += Math.min(num(ps.aportacionConyuge), num(rs.limite_aportacion_conyuge));
      return s + r;
    }, 0);
  }

  // Compensación entre sujetos pasivos de la unidad familiar (art. 73.2): las bases liquidables
  // generales negativas se restan de las positivas, por orden de cuantía, de mayor a menor.
  function compensarBasesNegativasNavarra(blg) {
    let negativo = -blg.reduce((s, x) => s + Math.min(0, x), 0);
    const out = blg.map(x => Math.max(0, x));
    const orden = out.map((x, i) => i).sort((a, b) => out[b] - out[a] || a - b);
    for (const i of orden) {
      if (negativo <= 0) break;
      const q = Math.min(out[i], negativo);
      out[i] -= q; negativo -= q;
    }
    return out;
  }

  // Hijos de la unidad familiar de Navarra (art. 71): menores de edad y mayores con curatela
  // representativa (patria potestad prorrogada o rehabilitada)
  function hijosUnidadFamiliarNavarra(hogar, J) {
    const tc = J.tributacion_conjunta || {};
    const edad = tc.mayoria_edad != null ? tc.mayoria_edad : 18;
    return hogar.miembros.filter(m => m.rol === "descendiente" && (num(m.edad, 99) < edad || !!m.curatelaRepresentativa));
  }
  // unidad monoparental (arts. 62.2, 71.1.c y 75.4.ª): sin pareja, con hijos de la unidad que
  // conviven con el sujeto pasivo (sin custodia compartida)
  function monoparentalNavarra(hogar, J) {
    if (hogar.tipoUnidadFamiliar !== "monoparental" || hogar.miembros.filter(m => m.rol === "declarante" || m.rol === "conyuge").length > 1) return false;
    const hijos = hijosUnidadFamiliarNavarra(hogar, J);
    return hijos.length > 0 && hijos.every(d => d.convivenciaMeses == null || num(d.convivenciaMeses) >= 6);
  }
  // incremento por menores (art. 62.9.b): 644 € con menos de 3 años; en la adopción, el año de la
  // inscripción y los dos siguientes (1.170 € si es internacional)
  function incrementoMenorNavarra(d, dd, ejercicio) {
    if (d.anioAdopcion != null) {
      const k = num(ejercicio) - num(d.anioAdopcion);
      if (k < 0 || k >= (dd.adopcion_anios != null ? dd.adopcion_anios : 3)) return 0;
      return d.adopcionInternacional ? num(dd.incremento_adopcion_internacional) : num(dd.incremento_menor_3_anios);
    }
    return num(d.edad, 99) < 3 ? num(dd.incremento_menor_3_anios) : 0;
  }
  // anualidades por alimentos a los hijos (art. 59.3): 6.000 € por hijo, 8.000 € con discapacidad
  function anualidadAlimentosNavarra(p, cfg) {
    const a = num(p.reducciones && p.reducciones.anualidadesAlimentosHijos);
    if (a <= 0 || !cfg) return 0;
    const n = p.hijosConAnualidad != null ? num(p.hijosConAnualidad) : 1;
    const nd = Math.min(n, num(p.hijosConAnualidadDiscapacidad));
    return Math.min(a, cfg.limite_por_hijo * (n - nd) + cfg.limite_hijo_discapacidad * nd);
  }
  // cuantía mínima de la clase de pensión de jubilación (art. 68.B): con 65 años o más, o menos;
  // sin cónyuge, con cónyuge no a cargo o con cónyuge a cargo (R/07_forales.R)
  function pensionMinimaNavarra(p, conConyuge, m) {
    if (!m) return 0;
    const may = num(p.edad, 0) >= 65;
    if (p.pensionConyugeACargo) {
      const v = may ? m.jubilacion_65_conyuge_cargo : m.jubilacion_menor_65_conyuge_cargo;
      return v == null ? Infinity : v;
    }
    return may ? (conConyuge ? m.jubilacion_65_conyuge_no_cargo : m.jubilacion_65)
      : (conConyuge ? m.jubilacion_menor_65_conyuge_no_cargo : m.jubilacion_menor_65);
  }
  // cuantía mínima de la clase de pensión de viudedad (art. 68.A)
  function pensionMinimaViudedadNavarra(p, m) {
    if (!m) return 0;
    const e = num(p.edad, 0);
    if (p.pensionCargasFamiliares) return m.viudedad_cargas_familiares == null ? Infinity : m.viudedad_cargas_familiares;
    return (e >= 65 || p.discapacidad === "65_mas") ? m.viudedad_65 : e >= 60 ? m.viudedad_60_64 : m.viudedad_menor_60;
  }
  const diasEjercicio = ej => { const a = Math.trunc(num(ej)); return (a % 4 === 0 && a % 100 !== 0) || a % 400 === 0 ? 366 : 365; };
  // deducción por pensión de viudedad o de jubilación (art. 68.A y B; 68.C desde 2026): ver
  // deduccion_pension_navarra en R/07_forales.R
  function deduccionPensionNavarra(p, cfg, minima, diasEj, enUf, rentasLim, obligadoPat, limiteB1) {
    const pen = num(p.trabajo && p.trabajo.dinerarias);
    const dias = Math.min(diasEj, p.pensionDias != null ? num(p.pensionDias) : diasEj);
    if (pen <= 0 || dias <= 0) return 0;
    const penAnual = pen * diasEj / dias;
    const comp = !!p.pensionComplementoMinimos, sovi = !!p.pensionSovi;
    const base = comp ? Math.max(penAnual, minima) : penAnual;
    if (!comp && !sovi && penAnual <= minima) return 0;
    if (base >= cfg.umbral) return 0;
    const diasRg = Math.min(dias, num(p.diasRentaGarantizada));
    const d = (cfg.umbral - base) * (dias - diasRg) / diasEj;
    const conLimite = !!cfg.limites_en_todos_los_casos || !comp || (limiteB1 && enUf);
    if (!conLimite) return d;
    if (obligadoPat) return 0;
    const lim = enUf ? cfg.rentas_max_unidad_familiar : cfg.rentas_max_individual;
    return Math.max(0, d - Math.max(0, rentasLim + d - lim));
  }

  function liquidarNavarraScope(hogar, P, modo, declaranteId) {
    const J = P.navarra;
    // en conjunta, los declarantes y después los hijos, en el mismo orden que el motor R
    // en conjunta, los cónyuges y los hijos de la unidad familiar (art. 71), como el motor R
    const personas = modo === "conjunta"
      ? hogar.miembros.filter(m => m.rol === "declarante" || m.rol === "conyuge").concat(hijosUnidadFamiliarNavarra(hogar, J))
      : hogar.miembros.filter(m => m.id === declaranteId);
    const r = agregarRentas(personas, P, "foral_navarra");
    // Bases liquidables de cada sujeto pasivo (art. 73.1): previsión social (art. 55.1.7.º) y,
    // después, pensiones compensatorias, cada uno sobre su base imponible general (R/07_forales.R)
    const bases = personas.map(p => {
      const rp = agregarRentas([p], P, "foral_navarra");
      const big = rp.baseImponibleGeneral;
      // rendimientos del cónyuge, para las aportaciones a su favor (art. 55.1.9.º)
      const decsH = hogar.miembros.filter(m => m.rol === "declarante" || m.rol === "conyuge");
      const cy = decsH.filter(m => m.id !== p.id);
      const rc = cy.length && decsH.some(m => m.id === p.id) ? agregarRentas([cy[0]], P, "foral_navarra").rendTrabajoActividades : Infinity;
      const ps = Math.min(reduccionPrevisionNavarra(rp.previsionPorPersona, J.reduccion_prevision_social, rc), Math.max(0, big));
      const pc = Math.min(rp.pensionesCompensatorias, Math.max(0, big - ps));
      return { blg: big - ps - pc, bla: rp.baseImponibleAhorro, ps, pc, anualidad: anualidadAlimentosNavarra(p, J.anualidades_alimentos_hijos) };
    });
    const redPsNv = bases.reduce((s, b) => s + b.ps, 0);
    const redPcNv = bases.reduce((s, b) => s + b.pc, 0);
    const blgI = compensarBasesNegativasNavarra(bases.map(b => b.blg));
    const blaI = bases.map(b => b.bla);
    const blg = blgI.reduce((s, x) => s + x, 0);
    const bla = blaI.reduce((s, x) => s + x, 0);
    // tarifa y tipo del ahorro por separado a cada sujeto pasivo; la cuota íntegra de la unidad
    // familiar es la suma de las cuotas individuales (art. 73.3)
    // anualidades por alimentos a los hijos (art. 59.3): escala por separado si son menores que la base
    const escalaGeneralNv = (b, a) => a > 0 && a < b ? aplicarEscala(a, J.escala_general_foral) + aplicarEscala(b - a, J.escala_general_foral) : aplicarEscala(b, J.escala_general_foral);
    const cuotaInd = personas.map((p, i) => escalaGeneralNv(blgI[i], bases[i].anualidad) + aplicarEscala(blaI[i], J.escala_ahorro_foral));
    const cuotaIntegra = cuotaInd.reduce((s, x) => s + x, 0);
    let dedTrabajo = 0;
    for (const pe of personas) {
      const rnt = rnTrabajoPrevio(pe, P, "foral_navarra");
      if (rnt > 0) dedTrabajo += deduccionTrabajoNavarra(rnt, pe, P);
    }
    const mp = J.minimo_personal_deduccion;
    const baseTotal = blg + bla;
    const decsNv = hogar.miembros.filter(m => m.rol === "declarante" || m.rol === "conyuge");
    // contribuyentes del ámbito: en individual, el declarante que se liquida (no el primero)
    const contribsNv = modo === "conjunta" ? decsNv
      : (declaranteId != null ? decsNv.filter(m => m.id === declaranteId) : decsNv.slice(0, 1));
    let dedMin = 0;
    // rentas de cada sujeto pasivo: su base imponible (el motor no modela rentas exentas)
    const rentasSp = p => { const rr = agregarRentas([p], P, "foral_navarra"); return rr.baseImponibleGeneral + rr.baseImponibleAhorro; };
    const minimoPersonalDe = c => {
      let m = num(mp.importe_general);
      // incremento por rentas: por tramos lineales desde 2026 (LF 17/2025); hasta 2025, fijo bajo el umbral
      const rs = rentasSp(c);
      if (mp.incremento_rentas) m += red2(importePorTramos(rs, mp.incremento_rentas));
      else if (rs <= num(mp.umbral_rentas_bajas)) m += num(mp.incremento_rentas_bajas);
      // 264 € desde los 65 años o 585 € desde los 75 (uno u otro)
      const edad = num(c.edad, 0);
      m += edad >= 75 ? num(mp.incremento_75) : edad >= 65 ? num(mp.incremento_65) : 0;
      if (c.discapacidad === "33_64") m += num(mp.incremento_discapacidad_33_64);
      if (c.discapacidad === "65_mas") m += num(mp.incremento_discapacidad_65_mas);
      return m;
    };
    for (const c of contribsNv) {
      let m = minimoPersonalDe(c);
      // unidad monoparental en tributación conjunta (art. 75.4.ª)
      if (modo === "conjunta" && monoparentalNavarra(hogar, J)) m += num(mp.incremento_monoparental_conjunta);
      dedMin += m;
    }
    // en conjunta, mínimo personal de cada hijo de la unidad, hasta su cuota íntegra individual (art. 73.4)
    if (modo === "conjunta") personas.forEach((p, i) => {
      if (p.rol === "descendiente") dedMin += Math.min(minimoPersonalDe(p), cuotaInd[i]);
    });

    // mínimo familiar — art. 62.9.b (prorrateo entre progenitores en individual)
    const mf = J.minimo_familiar_deduccion;
    const prorrNv = (modo === "individual" && hogar.miembros.filter(m => m.rol === "declarante" || m.rol === "conyuge").length > 1) ? 0.5 : 1;
    let dedFam = 0;
    if (mf) {
      const limR = num(mf.limite_rentas_familiar, 8000);
      // solteros menores de 30 años (o con discapacidad, a cualquier edad) y rentas <= IPREM
      const descNv = hogar.miembros.filter(m => m.rol === "descendiente" && num(m.rentasPropias) <= limR &&
        (num(m.edad, 0) < num(mf.edad_maxima_descendiente, 30) || (m.discapacidad && m.discapacidad !== "no")));
      // incremento del ordinal 1.º por las rentas de cada sujeto pasivo (art. 62.9.b.b´.2.º): cada
      // uno lo aplica sobre su parte; en conjunta, media de los factores de los sujetos pasivos
      const factorDe = p => 1 + incrementoDescendientesNavarra(rentasSp(p), mf.incremento_rentas_descendientes) / 100;
      const sps = modo === "conjunta" ? decsNv : contribsNv;
      const factorInc = sps.length ? sps.reduce((s, p) => s + factorDe(p), 0) / sps.length : 1;
      descNv.forEach((d, i) => {
        const key = i < 5 ? String(i + 1) : "6+";
        let imp = num(mf.descendientes.importes[key] != null ? mf.descendientes.importes[key] : mf.descendientes.importes["6+"]);
        imp += incrementoMenorNavarra(d, mf.descendientes, P.ejercicio);
        let disc = 0;
        if (d.discapacidad === "33_64") disc = num(mf.descendientes.incremento_discapacidad_33_64);
        if (d.discapacidad === "65_mas") disc = num(mf.descendientes.incremento_discapacidad_65_mas);
        // custodia compartida: se prorratea con el otro progenitor (art. 62.9)
        const fc = d.convivenciaMeses != null && num(d.convivenciaMeses) < 6 ? (mf.prorrateo_custodia_compartida != null ? mf.prorrateo_custodia_compartida : 0.5) : 1;
        dedFam += (imp * prorrNv * factorInc + disc * prorrNv) * fc;
      });
      hogar.miembros.filter(m => m.rol === "ascendiente" && num(m.rentasPropias) <= limR &&
        (num(m.edad, 0) >= 65 || (m.discapacidad && m.discapacidad !== "no"))).forEach(a => {
        let imp = num(a.edad, 0) >= 75 ? num(mf.ascendientes.importe_75) : num(mf.ascendientes.importe_65);
        if (a.discapacidad === "33_64") imp += num(mf.ascendientes.incremento_discapacidad_33_64);
        if (a.discapacidad === "65_mas") imp += num(mf.ascendientes.incremento_discapacidad_65_mas);
        dedFam += imp * prorrNv;
      });
    }

    const bit = r.baseImponibleGeneral + r.baseImponibleAhorro;
    const cuotaDisponible = Math.max(0, cuotaIntegra - dedMin - dedFam - dedTrabajo);

    // unidad familiar (art. 71): sus rentas miden los límites «de la unidad familiar» de los arts.
    // 68 y 68 quinquies, también en individual (R/07_forales.R)
    const hijosUf = hijosUnidadFamiliarNavarra(hogar, J);
    const enUf = decsNv.length > 1 || hijosUf.length > 0;
    const rentasUf = decsNv.concat(hijosUf).reduce((s, p) => s + rentasSp(p), 0);

    // emancipación (art. 68 quinquies.A, cuota diferencial): con el abono anticipado pedido, de 23 a
    // 34 años (35 desde 2026), alquiler de hasta 700 €/mes, rentas de 3.000 a 22.000 € (33.000 € la
    // unidad familiar): 50 % con 280 €/mes por vivienda, repartido entre los titulares
    // las rentas: parte general de la base imponible del ejercicio de referencia
    // (rentasReferenciaEmancipa) o, si no se da, del propio; con varios titulares se divide el
    // límite del C.7 (250 € en 2025, 280 € desde 2026)
    const de = J.deduccion_emancipacion;
    let dedEman = 0;
    const conEman = [];
    const alqVivienda = decsNv.reduce((s, p) => s + num(p.alquilerViviendaPagos), 0);
    const rentasEman = q => q.rentasReferenciaEmancipa != null ? num(q.rentasReferenciaEmancipa) : agregarRentas([q], P, "foral_navarra").baseImponibleGeneral;
    if (de) for (const p of contribsNv) {
      const pagos = num(p.alquilerViviendaPagos);
      if (!p.cobraEmancipa || pagos <= 0) continue;
      const e = num(p.edad, 0);
      const mes = p.alquilerMensual != null ? num(p.alquilerMensual) : alqVivienda / 12;
      const titulares = p.titularesAlquiler != null ? num(p.titularesAlquiler) : Math.max(1, decsNv.filter(q => num(q.alquilerViviendaPagos) > 0).length);
      const rp = rentasEman(p);
      const rentasOk = rp >= num(de.rentas_min) && (enUf ? decsNv.concat(hijosUf).reduce((s, q) => s + rentasEman(q), 0) <= de.rentas_max_unidad_familiar : rp <= de.rentas_max_individual);
      if (e < de.edad_min || e > de.edad_max || mes > (de.alquiler_maximo_mensual == null ? Infinity : de.alquiler_maximo_mensual) || !rentasOk) continue;
      const limMes = titulares > 1 && de.limite_mensual_reparto != null ? de.limite_mensual_reparto : de.limite_mensual_vivienda;
      dedEman += 12 * Math.min(de.porcentaje * mes, limMes) / titulares;
      conEman.push(p.id);
    }

    // alquiler (art. 62.2, cuota) por sujeto pasivo; en conjunta, 60.000 € y el 10 % sobre las
    // rentas de la unidad familiar (art. 75.1.ª); quien cobra la emancipación no la aplica
    const da = J.deduccion_alquiler_vivienda;
    let dedAlq = 0;
    const alq = contribsNv.reduce((s, p) => s + num(p.alquilerViviendaPagos), 0);
    if (alq > 0 && da) {
      const rentasMax = modo === "conjunta" && da.rentas_max_conjunta != null ? da.rentas_max_conjunta : da.rentas_max;
      if (bit <= rentasMax && alq > da.umbral_esfuerzo * bit) for (const p of contribsNv) {
        const pagos = num(p.alquilerViviendaPagos);
        if (pagos <= 0 || conEman.includes(p.id)) continue;
        const joven = num(p.edad, 99) < da.joven_o_monoparental.edad_max || monoparentalNavarra(hogar, J);
        const cfg = joven ? da.joven_o_monoparental : da.general;
        dedAlq += Math.min(pagos * cfg.porcentaje, cfg.limite);
      }
      dedAlq = Math.min(dedAlq, cuotaDisponible);
    }

    // pensiones de jubilación (art. 68.B, cuota diferencial): sin complemento a mínimos, la pensión
    // tiene que superar la mínima; límite de la unidad familiar con las rentas de todos sus miembros
    const diasEj = diasEjercicio(P.ejercicio);
    const obligadoPat = p => enUf ? decsNv.concat(hijosUf).some(q => !!q.obligadoPatrimonio) : !!p.obligadoPatrimonio;
    const dp = J.deduccion_pension_jubilacion;
    let dedPen = 0;
    if (dp) for (const p of contribsNv) {
      if (!(p.trabajo && p.trabajo.pensionJubilacion)) continue;
      const minima = p.pensionSovi ? 0 : pensionMinimaNavarra(p, decsNv.length > 1, dp.minimas);
      dedPen += deduccionPensionNavarra(p, dp, minima, diasEj, enUf, enUf ? rentasUf : rentasSp(p), obligadoPat(p), true);
    }

    // pensiones de viudedad (art. 68.A, cuota diferencial): A.1 con complemento, sin límite de
    // rentas en 2025; A.2 por encima de la mínima de su clase; A.3 SOVI (R/07_forales.R)
    const dpv = J.deduccion_pension_viudedad;
    let dedViu = 0;
    if (dpv) for (const p of contribsNv) {
      if (!(p.trabajo && p.trabajo.pensionViudedad)) continue;
      const minima = p.pensionSovi ? 0 : pensionMinimaViudedadNavarra(p, dpv.minimas);
      dedViu += deduccionPensionNavarra(p, dpv, minima, diasEj, enUf, enUf ? rentasUf : rentasSp(p), obligadoPat(p), false);
    }

    // prestación por nacimiento y cuidado de menor (art. 68 quater, cuota diferencial)
    const dn = J.deduccion_nacimiento_cuidado;
    let dedNac = 0;
    if (dn) for (const p of contribsNv) {
      const pr = num(p.prestacionNacimiento);
      if (pr <= 0) continue;
      const pct = red2(Math.max(0, dn.porcentaje - dn.coeficiente * Math.max(0, rentasSp(p) - dn.umbral) / dn.umbral));
      dedNac += pr * pct / 100;
    }

    // donaciones (art. 62.4 y DFL 2/2023, art. 16): 25 %; base hasta el 25 % de la base liquidable
    // del ámbito (art. 64.1; en conjunta, la de toda la unidad, art. 75.2.ª)
    // vivienda habitual adquirida antes de 2013 (DT 15.ª; art. 62.1.a y g a 31-12-2012): 15 %, 18 %
    // con dos o más hijos menores, 30 % familia numerosa o monoparental acreditada; base hasta
    // 7.000 € (15.000 € en conjunta)
    // límite para el conjunto de los periodos (art. 62.1.c y 75.2.ª a 31-12-2017): 120.000 €
    // (240.000 € en conjunta) menos las bases ya deducidas (viviendaBasesPrevias)
    const dv = J.deduccion_vivienda_transitoria;
    let dedViv = 0;
    const spsViv = modo === "conjunta" ? decsNv : contribsNv;
    const limTotalViv = dv ? (modo === "conjunta" ? dv.limite_bases_total_conjunta : dv.limite_bases_total_individual) : null;
    const huecoViv = Math.max(0, (limTotalViv == null ? Infinity : limTotalViv) - spsViv.reduce((s, p) => s + num(p.viviendaBasesPrevias), 0));
    const viv = Math.min(huecoViv, personas.reduce((s, p) => s + num(p.viviendaTransitoriaPagos), 0));
    if (viv > 0 && dv && dv.porcentaje_general != null) {
      const hijosUf = hogar.miembros.filter(m => m.rol === "descendiente" && num(m.edad, 99) < 18).length;
      const fnOMono = (hogar.familiaNumerosa && hogar.familiaNumerosa !== "no") || (hogar.tituloMonoparental && hogar.tituloMonoparental !== "no");
      const pct = fnOMono ? dv.porcentaje_familia_numerosa : hijosUf >= dv.hijos_minimos ? dv.porcentaje_dos_hijos : dv.porcentaje_general;
      const baseMax = modo === "conjunta" ? dv.base_maxima_conjunta : dv.base_maxima_individual;
      dedViv = Math.min(Math.min(viv, baseMax) * pct, Math.max(0, cuotaDisponible - dedAlq));
    }

    // vivienda comprada de 2013 a 2017 (DT 17.ª y 24.ª): DT 15.ª con base máxima compartida y
    // solo si la «suma de bases» es inferior al límite (R/07_forales.R)
    const di = J.deduccion_vivienda_intermedia;
    let dedVii = 0;
    const vii = personas.reduce((s, p) => s + num(p.viviendaIntermediaPagos), 0);
    if (vii > 0 && di && dv && dv.porcentaje_general != null) {
      const hijosUfV = hogar.miembros.filter(m => m.rol === "descendiente" && num(m.edad, 99) < 18).length;
      const fnMono = (hogar.familiaNumerosa && hogar.familiaNumerosa !== "no") || (hogar.tituloMonoparental && hogar.tituloMonoparental !== "no");
      const pctV = fnMono ? dv.porcentaje_familia_numerosa : hijosUfV >= dv.hijos_minimos ? dv.porcentaje_dos_hijos : dv.porcentaje_general;
      const baseMaxV = modo === "conjunta" ? dv.base_maxima_conjunta : dv.base_maxima_individual;
      const limDesc = mf && mf.limite_rentas_familiar != null ? mf.limite_rentas_familiar : 8000;
      const edadMaxD = mf && mf.edad_maxima_descendiente != null ? mf.edad_maxima_descendiente : 30;
      const descV = hogar.miembros.filter(m => m.rol === "descendiente" && num(m.rentasPropias) <= limDesc &&
        (num(m.edad, 0) < edadMaxD || (m.discapacidad && m.discapacidad !== "no")));
      const tabla = modo === "conjunta" ? di.limite_conjunta : di.limite_individual;
      let limite = (fnMono || descV.length >= 3) ? tabla.tres_o_numerosa : descV.length >= 1 ? tabla.uno_dos_descendientes : tabla.general;
      const spsV = modo === "conjunta" ? decsNv : contribsNv;
      for (const p of spsV) limite += num((di.incremento_sujeto || {})[p.discapacidad || "no"]);
      const incD = (di.incremento_descendiente || {})[modo === "conjunta" ? "conjunta" : "individual"] || {};
      for (const d of descV) limite += num(incD[d.discapacidad || "no"]);
      const sumaBases = bases.reduce((s, b, i) => s + blgI[i] + b.ps + blaI[i], 0);
      if (sumaBases < limite) {
        const baseRest = Math.max(0, Math.min(baseMaxV, huecoViv) - Math.min(viv, baseMaxV));
        dedVii = Math.min(Math.min(vii, baseRest) * pctV, Math.max(0, cuotaDisponible - dedAlq - dedViv));
      }
    }
    const dedViv15 = dedViv;
    dedViv += dedVii;

    // cuidado de familiares (art. 62.9.c): 75 % de las cuotas de empleador de la persona empleada
    // del hogar; en pareja, la mitad cada uno, o el total si solo uno cumple (R/07_forales.R)
    const dc = J.deduccion_cuidado_familiares;
    let dedCui = 0;
    const pagadoCui = decsNv.reduce((s, p) => s + num(p.cuotasEmpleadaHogar), 0);
    if (pagadoCui > 0 && dc && dc.porcentaje != null) {
      const limRc = mf && mf.limite_rentas_familiar != null ? mf.limite_rentas_familiar : 8000;
      const comunCui = hogar.miembros.some(m => m.rol === "descendiente" && num(m.edad, 99) < dc.edad_hijo_max) ||
        hogar.miembros.some(m => m.rol === "ascendiente" && num(m.rentasPropias) <= limRc && (num(m.edad, 0) >= 65 || (m.discapacidad && m.discapacidad !== "no")));
      const cumpleCui = p => comunCui || num(p.edad, 0) >= dc.edad_propia || p.discapacidad === dc.discapacidad_propia;
      const nCui = decsNv.filter(cumpleCui).length;
      if (nCui > 0) for (const p of contribsNv) if (cumpleCui(p)) dedCui += dc.porcentaje * pagadoCui / nCui;
      dedCui = Math.min(dedCui, Math.max(0, cuotaDisponible - dedAlq - dedViv));
    }

    // bases con el límite conjunto del 25 % de la base liquidable (art. 64.1; 75.2.ª en conjunta):
    // donaciones (62.4), cuotas sindicales (62.6) y partidos (62.8); primero las de mayor porcentaje
    const b25 = [];
    const add25 = (clave, base, pct) => { if (base > 0 && pct != null) b25.push({ clave, base, pct }); };
    const dd = J.deduccion_donativos || {};
    add25("donativos", personas.reduce((s, p) => s + num(p.donativos), 0), dd.porcentaje);
    const ds = J.deduccion_cuotas_sindicales;
    if (ds) add25("cuotasSindicales", personas.reduce((s, p) => s + (num(p.trabajo && p.trabajo.dinerarias) > 0 ? Math.min(num(p.cuotasSindicales), ds.base_maxima) : 0), 0), ds.porcentaje);
    const dpp = J.deduccion_partidos;
    if (dpp) add25("partidos", personas.reduce((s, p) => s + Math.min(num(p.cuotasPartidos), dpp.base_maxima), 0), dpp.porcentaje);
    // mecenazgo de Navarra (DFL 2/2023): 80 % de los primeros 250 € y 40 % del resto
    const dm = J.deduccion_mecenazgo;
    if (dm) {
      add25("mecenazgo", personas.reduce((s, p) => s + Math.min(num(p.mecenazgoNavarra), dm.primer_tramo), 0), dm.pct_primer_tramo);
      add25("mecenazgo", personas.reduce((s, p) => s + Math.max(0, num(p.mecenazgoNavarra) - dm.primer_tramo), 0), dm.pct_resto);
    }
    // renovables (62.12), vehículos (62.13) y puntos de recarga (62.14), por sujeto pasivo
    const dr = J.deduccion_renovables, dv13 = J.deduccion_vehiculo, dk = J.deduccion_recarga;
    for (const p of personas) {
      const inv = Math.max(0, num(p.inversionRenovables) - num(p.ayudaRenovables));
      if (dr && inv > 0)
        add25("renovables", inv, Math.min(dr.maximo, dr.base + [].concat(p.tipoRenovables || []).reduce((s, t) => s + num(dr.incrementos[t]), 0)));
      const precio = num(p.compraVehiculoElectrico);
      if (dv13 && precio > 0) {
        const bv = Math.max(0, Math.min(precio, dv13.bases[p.categoriaVehiculo || "m1_n1"]) - num(p.ayudaVehiculo));
        const bajas = enUf ? rentasUf <= dv13.rentas_unidad : rentasSp(p) <= dv13.rentas_individual;
        const pv = p.vehiculoHibrido ? (bajas ? dv13.hibrido_rentas : dv13.hibrido) : (bajas ? dv13.electrico_rentas : dv13.electrico);
        add25("vehiculo", bv, pv);
      }
      const rec = num(p.instalacionRecarga);
      if (dk && rec > 0) {
        const kw = num(p.potenciaRecarga);
        const pk = kw > dk.kw_alta ? dk.alta : kw >= dk.kw_media ? dk.media : dk.general;
        const tope = kw <= dk.kw_alta ? dk.base_normal : kw <= dk.kw_50 ? dk.base_hasta_50kw : dk.base_mas_50kw;
        add25("recarga", Math.min(rec, tope), pk);
      }
    }
    const ded25 = {};
    if (b25.length) {
      const lc = J.limite_conjunto_bases_25;
      let cupo = (lc && lc.porcentaje_base_liquidable != null ? lc.porcentaje_base_liquidable : dd.limite_base_liquidable_pct) * (blg + bla);
      let restoCuota = Math.max(0, cuotaDisponible - dedAlq - dedViv - dedCui);
      for (const x of b25.slice().sort((a, b) => b.pct - a.pct)) {
        const b = Math.min(x.base, Math.max(0, cupo)); cupo -= b;
        const d = Math.min(b * x.pct, restoCuota); restoCuota -= d;
        ded25[x.clave] = (ded25[x.clave] || 0) + d;
      }
    }
    const ded25Total = Object.values(ded25).reduce((s, v) => s + v, 0);

    let cuotaLiquida = Math.max(0, cuotaDisponible - dedAlq - dedViv - dedCui - ded25Total);
    // eficiencia energética del edificio (DA 65.ª, apdo. 3, en 2025): 60 %, por contribuyente;
    // pagado en el año más lo pendiente de años anteriores, hasta 5.000 €, menos subvenciones
    // exentas, sin pasar de 15.000 € acumulados; hasta la cuota líquida (R/07_forales.R)
    const de65 = J.deduccion_eficiencia_edificio;
    let dedEfi = 0;
    if (de65 && de65.porcentaje != null) {
      const acumEfi = de65.base_maxima_acumulada == null ? Infinity : de65.base_maxima_acumulada;
      const baseEfi = personas.reduce((s, p) => {
        const pagado = num(p.eficienciaEnergeticaPagos) + num(p.eficienciaEnergeticaPendiente);
        if (pagado <= 0) return s;
        const b = Math.max(0, Math.min(pagado, de65.base_maxima_anual) - num(p.ayudaEficienciaEnergetica));
        return s + Math.min(b, Math.max(0, acumEfi - num(p.eficienciaEnergeticaBasePrevia)));
      }, 0);
      dedEfi = Math.min(baseEfi * de65.porcentaje, cuotaLiquida);
      cuotaLiquida -= dedEfi;
    }
    const dedCd = dedEman + dedPen + dedViu + dedNac;
    const detCd = {};
    if (dedEman > 0) detCd.emancipacion = red2(dedEman);
    if (dedPen > 0) detCd.pensionJubilacion = red2(dedPen);
    if (dedViu > 0) detCd.pensionViudedad = red2(dedViu);
    if (dedNac > 0) detCd.nacimientoCuidado = red2(dedNac);
    const detAut = { minimoPersonal: red2(dedMin), minimoFamiliar: red2(dedFam), trabajo: red2(dedTrabajo) };
    if (dedAlq > 0) detAut.alquilerVivienda = red2(dedAlq);
    if (dedViv15 > 0) detAut.viviendaTransitoria = red2(dedViv15);
    if (dedVii > 0) detAut.viviendaIntermedia = red2(dedVii);
    if (dedCui > 0) detAut.cuidadoFamiliares = red2(dedCui);
    for (const k of Object.keys(ded25)) if (ded25[k] > 0) detAut[k] = red2(ded25[k]);
    if (dedEfi > 0) detAut.eficienciaEdificio = red2(dedEfi);
    return {
      modo, regimen: "foral_navarra", componentesRenta: r,
      baseImponibleGeneral: r.baseImponibleGeneral, baseImponibleAhorro: r.baseImponibleAhorro,
      reduccionesBase: { previsionSocial: redPsNv, pensionesCompensatorias: redPcNv }, baseLiquidableGeneral: blg, baseLiquidableAhorro: bla,
      minimoPersonalFamiliar: { total: red2(dedMin + dedFam) },
      cuotaIntegraEstatal: 0, cuotaIntegraAutonomica: red2(cuotaIntegra), cuotaIntegraTotal: red2(cuotaIntegra),
      deduccionesAutonomicas: { total: red2(dedMin + dedFam + dedTrabajo + dedAlq + dedViv + dedCui + ded25Total + dedEfi), detalle: detAut },
      cuotaLiquidaEstatal: 0, cuotaLiquidaAutonomica: red2(cuotaLiquida), cuotaLiquidaTotal: red2(cuotaLiquida),
      deduccionRendimientosTrabajo: { total: 0, detalle: {} }, cuotaResultanteAutoliquidacion: red2(cuotaLiquida),   // DA 61.ª: solo régimen común
      retenciones: red2(r.retenciones), deduccionesCuotaDiferencial: { total: red2(dedCd), detalle: detCd },
      cuotaDiferencial: red2(cuotaLiquida - r.retenciones - dedCd),
      tipoMedioEfectivo: bit > 0 ? Math.round(cuotaLiquida / bit * 10000) / 10000 : 0
    };
  }

  // ---- Dispatcher ----------------------------------------------------
  function combinarIndividuales(lst) {
    if (lst.length === 1) return lst[0];
    const base = JSON.parse(JSON.stringify(lst[0]));
    const campos = ["baseImponibleGeneral", "baseImponibleAhorro", "baseLiquidableGeneral", "baseLiquidableAhorro",
      "cuotaIntegraEstatal", "cuotaIntegraAutonomica", "cuotaIntegraTotal", "cuotaLiquidaEstatal", "cuotaLiquidaAutonomica",
      "cuotaLiquidaTotal", "cuotaResultanteAutoliquidacion", "retenciones", "cuotaDiferencial"];
    for (const c of campos) base[c] = red2(lst.reduce((s, x) => s + num(x[c]), 0));
    // detalle de deducciones de todos los declarantes (solo informativo: las cuotas ya van sumadas)
    const sumaDetalle = k => {
      const out = { detalle: {}, total: 0 };
      for (const x of lst) {
        const d = x[k]; if (!d) continue;
        out.total += num(d.total);
        for (const [kk, v] of Object.entries(d.detalle || {})) out.detalle[kk] = red2(num(out.detalle[kk]) + num(v));
      }
      out.total = red2(out.total);
      return out;
    };
    base.deduccionesAutonomicas = Object.assign({}, lst[0].deduccionesAutonomicas, sumaDetalle("deduccionesAutonomicas"));
    base.deduccionesCuotaDiferencial = sumaDetalle("deduccionesCuotaDiferencial");
    const est = { detalle: {}, totalEstatal: 0, totalAutonomico: 0 };
    for (const x of lst) {
      const d = x.deduccionesEstatales; if (!d) continue;
      est.totalEstatal = red2(est.totalEstatal + num(d.totalEstatal)); est.totalAutonomico = red2(est.totalAutonomico + num(d.totalAutonomico));
      for (const [k, v] of Object.entries(d.detalle || {})) est.detalle[k] = red2(num(est.detalle[k]) + num(v));
    }
    base.deduccionesEstatales = est;
    base.deduccionRendimientosTrabajo = sumaDetalle("deduccionRendimientosTrabajo");
    base.minoracionCuota = red2(lst.reduce((s, x) => s + num(x.minoracionCuota), 0));
    const bit = base.baseImponibleGeneral + base.baseImponibleAhorro;
    base.tipoMedioEfectivo = bit > 0 ? Math.round(base.cuotaResultanteAutoliquidacion / bit * 10000) / 10000 : 0;
    base.modo = "individual";
    return base;
  }

  // ---- Obligación de declarar (art. 96 LIRPF, régimen común) -----------------
  // Por declarante. Mismas simplificaciones que el motor R (R/14_obligacion.R): ganancias
  // como no sometidas a retención y actividad económica = alta en el RETA.
  function obligacionDeclararPersona(pe, P) {
    const o = P.estatal.obligacion_declarar, tr = pe.trabajo;
    const trabajo = integroTrabajo(pe);
    const otrosPagadores = tr ? num(tr.otrosPagadores) : 0;
    const cm = pe.capitalMobiliario;
    const capitalRet = cm ? Object.values(cm).reduce((s, v) => s + (typeof v === "number" ? Math.max(0, v) : 0), 0) : 0;
    const imput = imputacionInmobiliaria(pe, P);
    const alquileres = (pe.capitalInmobiliario || []).reduce((s, im) => s + Math.max(0, num(im.ingresos)), 0);
    const act = rnActividades(pe, P);
    const hayActividad = !!pe.actividades;
    const gan = (pe.ganancias || []).map(el => num(el.valorTransmision) - num(el.valorAdquisicion));
    gan.push(num(pe.gananciasPerdidasNoTransmision));
    const ganancias = gan.filter(g => g > 0).reduce((s, g) => s + g, 0);
    const perdidas = -gan.filter(g => g < 0).reduce((s, g) => s + g, 0);
    const paraAplicar = [];
    if (num(pe.viviendaTransitoriaPagos) > 0) paraAplicar.push("vivienda_transitoria");
    const ps = pe.previsionSocial;
    if (ps && num(ps.aportacionIndividual) + num(ps.contribucionEmpresarial) > 0) paraAplicar.push("prevision_social");
    const limiteTrabajo = otrosPagadores > o.segundo_pagador_umbral ? o.trabajo_varios_pagadores : o.trabajo_un_pagador;
    const altaReta = pe.altaReta != null ? !!pe.altaReta : hayActividad;
    const res = (obligado, motivo) => ({ obligado, motivo, limiteTrabajo, paraAplicar });
    if (altaReta) return res(true, "alta_reta");
    const soloAbc = alquileres === 0 && !hayActividad && ganancias === 0 && perdidas === 0;
    if (soloAbc && trabajo <= limiteTrabajo && capitalRet <= o.capital_y_ganancias_con_retencion &&
        imput <= o.rentas_inmobiliarias_imputadas) return res(false, "limites");
    const total = trabajo + capitalRet + alquileres + Math.max(0, act) + ganancias;
    if (total <= o.rentas_totales_minimas && perdidas < o.perdidas_patrimoniales_maximas) return res(false, "rentas_minimas");
    const motivo = trabajo > limiteTrabajo ? "trabajo" : capitalRet > o.capital_y_ganancias_con_retencion ? "capital"
      : imput > o.rentas_inmobiliarias_imputadas ? "imputaciones" : "otras_rentas";
    return res(true, motivo);
  }
  function obligacionDeclarar(hogar, P, regimen, cuotaDiferencial) {
    if (regimen !== "comun") return { obligado: null, convienePresentar: null, porPersona: {} };
    const porPersona = {};
    for (const d of hogar.miembros.filter(m => m.rol === "declarante" || m.rol === "conyuge"))
      porPersona[d.id] = obligacionDeclararPersona(d, P);
    const obligado = Object.values(porPersona).some(x => x.obligado);
    return { obligado, convienePresentar: !obligado && cuotaDiferencial < 0, porPersona };
  }

  function liquidar(hogar, P, modo) {
    modo = modo || "auto";
    const terrCode = hogar.territorio;
    const terr = P.territorios[terrCode];
    if (!terr) throw new Error("territorio desconocido: " + terrCode);
    const regimen = terr.regimen;
    const fscope = regimen === "comun" ? (h, m, id) => liquidarComunScope(h, terr, P, m, id)
      : regimen === "foral_pais_vasco" ? (h, m, id) => liquidarPaisVascoScope(h, terrCode, P, m, id)
      : (h, m, id) => liquidarNavarraScope(h, P, m, id);

    const decs = hogar.miembros.filter(m => m.rol === "declarante" || m.rol === "conyuge");
    const puedeConjunta = hogar.tipoUnidadFamiliar === "biparental" || hogar.tipoUnidadFamiliar === "monoparental";
    const res = {};
    if (modo === "auto" || modo === "individual")
      res.individual = combinarIndividuales(decs.map(d => fscope(hogar, "individual", d.id)));
    if ((modo === "auto" || modo === "conjunta") && puedeConjunta)
      res.conjunta = fscope(hogar, "conjunta", null);

    let elegido;
    if (modo === "conjunta" && res.conjunta) elegido = "conjunta";
    else if (modo === "individual") elegido = "individual";
    // la modalidad se elige por la cuota resultante (cuota líquida menos la DA 61.ª)
    else if (res.conjunta && res.conjunta.cuotaResultanteAutoliquidacion < res.individual.cuotaResultanteAutoliquidacion) elegido = "conjunta";
    else elegido = "individual";

    const liq = res[elegido];
    liq.territorio = terrCode;
    liq.territorioNombre = terr.nombre;
    liq.ejercicio = P.ejercicio;
    liq.modoTributacionElegido = elegido;
    liq.comparativa = { individual: res.individual ? res.individual.cuotaResultanteAutoliquidacion : null, conjunta: res.conjunta ? res.conjunta.cuotaResultanteAutoliquidacion : null };
    liq.obligacionDeclarar = obligacionDeclarar(hogar, P, regimen, liq.cuotaDiferencial);
    return liq;
  }

  function compararTerritorios(hogar, P, territorios) {
    territorios = territorios || Object.keys(P.territorios);
    return territorios.map(t => {
      const h = Object.assign({}, hogar, { territorio: t });
      try {
        const liq = liquidar(h, P, "auto");
        return {
          territorio: t, nombre: P.territorios[t].nombre, regimen: P.territorios[t].regimen,
          cuotaLiquidaTotal: liq.cuotaLiquidaTotal, cuotaResultanteAutoliquidacion: liq.cuotaResultanteAutoliquidacion,
          tipoMedioEfectivo: liq.tipoMedioEfectivo,
          cuotaDiferencial: liq.cuotaDiferencial, modo: liq.modoTributacionElegido,
          baseImponible: red2(liq.baseImponibleGeneral + liq.baseImponibleAhorro)
        };
      } catch (e) { return null; }
    }).filter(Boolean).sort((a, b) => a.cuotaResultanteAutoliquidacion - b.cuotaResultanteAutoliquidacion);
  }

  // ---- Optimizador (palancas de ahorro) --------------------------------
  function optimizar(hogar, P, opts) {
    opts = opts || {};
    const pasos = opts.pasosPlan || [500, 1000, 1500, 2000, 3000, 5000, 8000];
    const liq0 = liquidar(hogar, P, "auto");
    const cuota0 = liq0.cuotaResultanteAutoliquidacion;
    const recs = [];
    const fmt = n => String(Math.round(n)).replace(/\B(?=(\d{3})+(?!\d))/g, ".");

    // 1. individual vs conjunta
    if (liq0.comparativa.conjunta != null && liq0.comparativa.individual != null) {
      const dif = Math.abs(liq0.comparativa.conjunta - liq0.comparativa.individual);
      const mejor = liq0.comparativa.conjunta < liq0.comparativa.individual ? "conjunta" : "individual";
      if (dif >= 1) recs.push({
        id: "modo", categoria: "declaracion",
        titulo: "Presentar declaración " + mejor,
        detalle: "Individual " + fmt(liq0.comparativa.individual) + " € vs. conjunta " + fmt(liq0.comparativa.conjunta) + " €.",
        ahorro: red2(dif), yaAplicado: liq0.modoTributacionElegido === mejor
      });
    }

    // 2. plan de pensiones — punto de saturación
    const d1 = hogar.miembros.find(m => m.rol === "declarante");
    const simulaPlan = paso => {
      const h2 = JSON.parse(JSON.stringify(hogar));
      const m = h2.miembros.find(x => x.id === d1.id);
      m.previsionSocial = m.previsionSocial || { aportacionIndividual: 0 };
      m.previsionSocial.aportacionIndividual = num(m.previsionSocial.aportacionIndividual) + paso;
      return liquidar(h2, P, "auto").cuotaResultanteAutoliquidacion;
    };
    let mejorPaso = 0, mejorAhorro = 0;
    for (const p of pasos) { const a = cuota0 - simulaPlan(p); if (a > mejorAhorro + 0.5) { mejorAhorro = a; mejorPaso = p; } }
    if (mejorAhorro > 0.5) {
      // menor paso que alcanza ~el máximo
      let pOpt = mejorPaso;
      for (const p of pasos) if (cuota0 - simulaPlan(p) >= mejorAhorro - 0.5) { pOpt = p; break; }
      recs.push({
        id: "plan_pensiones", categoria: "prevision",
        titulo: "Aportar ~" + fmt(pOpt) + " € a un plan de pensiones / EPSV",
        detalle: "Reduce tu cuota en " + fmt(mejorAhorro) + " €/año (≈" + Math.round(mejorAhorro / pOpt * 100) + " % de lo aportado). Por encima ya no ahorra más este año.",
        ahorro: red2(mejorAhorro)
      });
    }

    // 3. traslados — mejores territorios, sin duplicar cuota (Ceuta≈Melilla)
    const cmp = compararTerritorios(hogar, P);
    const vistos = new Set();
    cmp.filter(c => c.territorio !== hogar.territorio && c.cuotaResultanteAutoliquidacion < cuota0 - 1)
       .filter(c => { const k = Math.round(c.cuotaResultanteAutoliquidacion); if (vistos.has(k)) return false; vistos.add(k); return true; })
       .slice(0, 3).forEach(c => recs.push({
      id: "traslado_" + c.territorio, categoria: "territorio",
      titulo: "Residencia fiscal en " + c.nombre + (c.nombre === "Ceuta" ? " o Melilla" : ""),
      detalle: "Con la misma situación pagarías " + fmt(c.cuotaResultanteAutoliquidacion) + " € (requiere residencia efectiva > 183 días/año y centro de intereses económicos allí).",
      ahorro: red2(cuota0 - c.cuotaResultanteAutoliquidacion)
    }));

    // 4. deducciones autonómicas potenciales no usadas (agrupadas, máx. 3)
    const terr = P.territorios[hogar.territorio];
    const da = terr && terr.deducciones_autonomicas;
    if (da && da.estado === "cargado") {
      const potenc = [];
      for (const d of (da.lista || [])) {
        if (d.tipo === "porcentaje_campo" && d.campo) {
          const ya = hogar.miembros.reduce((s, m) => s + num(m[camelize(d.campo)]), 0);
          if (ya === 0 && !potenc.some(p => p.campo === d.campo)) potenc.push(d);
        }
      }
      potenc.slice(0, 3).forEach(d => recs.push({
        id: "ded_" + d.id, categoria: "deduccion_potencial",
        titulo: "Deducción autonómica: " + d.id.replace(/_/g, " ").replace(/gastos educativos/, "gastos educativos"),
        detalle: "Si tienes este gasto y cumples los requisitos de renta/edad de " + terr.nombre + ", deduce el " + Math.round((d.porcentaje || 0) * 100) + " %" + (d.limite ? " (límite " + fmt(d.limite) + " €)" : "") + ".",
        ahorro: null
      }));
    }

    recs.sort((a, b) => (b.ahorro == null ? -1 : b.ahorro) - (a.ahorro == null ? -1 : a.ahorro));
    return { cuotaActual: red2(cuota0), recomendaciones: recs };
  }

  // ---- Cotizaciones del trabajador y sueldo neto (R/15_sueldo_neto.R) ---------------
  // Base mensual = bruto anual / 12, hasta la base máxima (por debajo de la base mínima de
  // jornada completa se entiende jornada parcial y se cotiza por la retribución); el exceso
  // sobre la base máxima paga la cotización adicional de solidaridad por tramos.
  function cotizacionesTrabajadorDetalle(brutoAnual, P, tipoContrato) {
    tipoContrato = tipoContrato || "indefinido";
    if (tipoContrato !== "indefinido" && tipoContrato !== "temporal") throw new Error("tipoContrato debe ser 'indefinido' o 'temporal'");
    const ct = (P.estatal || P).cotizaciones_trabajador;
    if (!ct) throw new Error("faltan los parámetros cotizaciones_trabajador");
    const t = ct.tipos;
    const mensual = Math.max(0, num(brutoAnual)) / 12;
    const base = Math.min(mensual, ct.base_maxima_mensual);
    const tDes = tipoContrato === "temporal" ? t.desempleo_temporal : t.desempleo_indefinido;
    const tipo = t.contingencias_comunes + t.formacion_profesional + t.mei + tDes;
    let sol = 0, desde = ct.base_maxima_mensual;
    for (const tr of ct.solidaridad.tramos) {
      const hasta = tr.hasta == null ? Infinity : tr.hasta;
      if (mensual > desde) sol += (Math.min(mensual, hasta) - desde) * tr.tipo;
      desde = hasta;
    }
    return {
      baseMensual: red2(base), tipo,
      contingenciasComunes: red2(12 * base * t.contingencias_comunes), desempleo: red2(12 * base * tDes),
      formacionProfesional: red2(12 * base * t.formacion_profesional), mei: red2(12 * base * t.mei),
      ordinaria: red2(12 * base * tipo), solidaridad: red2(12 * sol), total: red2(12 * base * tipo + 12 * sol)
    };
  }
  const cotizacionesTrabajador = (brutoAnual, P, tipoContrato) => cotizacionesTrabajadorDetalle(brutoAnual, P, tipoContrato).total;

  // IRPF del año: cuota resultante menos las deducciones de la cuota diferencial (= cuota
  // diferencial con retenciones nulas). Sueldo neto tras la declaración, no la nómina.
  const irpfAnual = liq => red2(liq.cuotaResultanteAutoliquidacion - num(liq.deduccionesCuotaDiferencial && liq.deduccionesCuotaDiferencial.total));
  function hogarAsalariado(o, P) {
    const cot = cotizacionesTrabajador(o.bruto, P, o.tipoContrato);
    const hijos = o.hijos || [];
    const d1 = { id: "d1", rol: "declarante", edad: num(o.edad, 40),
      trabajo: o.bruto > 0 ? { dinerarias: o.bruto, cotizacionesSs: cot } : null,
      previsionSocial: num(o.aportacionPlan) > 0 ? { aportacionIndividual: o.aportacionPlan } : null,
      donativos: num(o.donativos), donativosRecurrentes: !!o.donativosRecurrentes };
    return {
      cotizaciones: cot,
      hogar: { territorio: o.territorio, ejercicio: P.ejercicio, tipoUnidadFamiliar: hijos.length ? "monoparental" : "ninguna", familiaNumerosa: "no",
        miembros: [d1].concat(hijos.map((e, i) => ({ id: "h" + (i + 1), rol: "descendiente", edad: e, rentasPropias: 0, nacidoEnEjercicio: e === 0 }))) }
    };
  }
  // o: { bruto, territorio, edad, hijos: [edades], tipoContrato, aportacionPlan, donativos }
  function sueldoNeto(o, P) {
    const { cotizaciones, hogar } = hogarAsalariado(o, P);
    const liq = liquidar(hogar, P, "auto");
    const irpf = irpfAnual(liq);
    return { bruto: o.bruto, cotizaciones, irpf, neto: red2(o.bruto - cotizaciones - irpf), liquidacion: liq };
  }

  // ---- Pensión pública neta (pension_neta() de R/15_sueldo_neto.R) ---------------------
  // Rendimiento del trabajo (art. 17.2.a).1.ª LIRPF) sin cotizaciones del perceptor; neto =
  // bruto − IRPF del año («en la Renta»). Exenta (art. 7.f) LIRPF): neto = bruto.
  // o: { bruto, territorio, edad, pagas (12|14), exenta }
  function pensionNeta(o, P) {
    const pe = P.estatal.pensiones;
    if (!pe) throw new Error("faltan los parámetros pensiones");
    const pagas = num(o.pagas, 14), bruto = num(o.bruto);
    if (!pe.pagas_admitidas.includes(pagas)) throw new Error("número de pagas no admitido: " + pagas);
    if (pe.mei_pensionistas && pe.mei_pensionistas.aplica) throw new Error("el MEI de pensionistas no está modelado");
    const base = o.exenta || bruto <= 0 ? 0 : bruto;
    const d1 = { id: "d1", rol: "declarante", edad: num(o.edad, 65),
      trabajo: base > 0 ? { dinerarias: base, cotizacionesSs: 0, pensionJubilacion: true } : null };
    const liq = liquidar({ territorio: o.territorio, ejercicio: P.ejercicio, tipoUnidadFamiliar: "ninguna", familiaNumerosa: "no", miembros: [d1] }, P, "auto");
    const irpf = irpfAnual(liq), neto = red2(bruto - irpf);
    return { bruto, irpf, neto, pagas, brutoPaga: red2(bruto / pagas), netoPaga: red2(neto / pagas), liquidacion: liq };
  }

  // ---- Rescate de un plan de pensiones, régimen común (R/16_rescate_plan.R) ------------
  // Rendimiento del trabajo (art. 17.2.a.3.º LIRPF); en capital, reducción del 40 % de lo
  // aportado hasta el 31-12-2006 (DT 12.ª) en un único ejercicio y en los plazos de la DT 12.ª.4.
  function dt12EnPlazo(anioContingencia, anioCobro, P) {
    const d = P.estatal.prestaciones_prevision_dt12;
    if (anioContingencia == null || !Number.isFinite(+anioContingencia) || anioCobro < anioContingencia) return false;
    if (anioContingencia >= d.anio_regimen_2015) return anioCobro <= anioContingencia + d.plazo_desde_2015_anios;
    if (anioContingencia >= d.anio_regimen_2011) return anioCobro <= anioContingencia + d.plazo_2011_2014_anios;
    return anioCobro <= d.ultimo_anio_anterior_2011;
  }
  // o: { territorio, antes2007, despues2007, otrosIngresos, tipoOtros ("pension"|"sueldo"),
  //      edad, anioContingencia, anios }. Se cobra desde el ejercicio de P.
  function rescatePlan(o, P) {
    const terr = P.territorios[o.territorio];
    const reg = terr && terr.regimen, pc = terr && reg !== "comun" ? prestacionesCapitalForal(P, reg) : null;
    if (!terr || (reg !== "comun" && !pc)) throw new Error("el rescate del plan no está en el motor para este territorio");
    const anios = Math.max(1, Math.min(30, Math.trunc(num(o.anios, 5)) || 1));
    const antes = Math.max(0, num(o.antes2007)), despues = Math.max(0, num(o.despues2007)), otros = num(o.otrosIngresos);
    const cot = o.tipoOtros === "sueldo" ? cotizacionesTrabajador(otros, P) : 0;
    const irpf = (rescate, dt12) => {
      const tot = otros + rescate;
      const d1 = { id: "d1", rol: "declarante", edad: num(o.edad, 65),
        trabajo: tot > 0 ? { dinerarias: tot, cotizacionesSs: cot, prestacionDt12: dt12 } : null };
      return irpfAnual(liquidar({ territorio: o.territorio, ejercicio: P.ejercicio, tipoUnidadFamiliar: "ninguna", familiaNumerosa: "no", miembros: [d1] }, P, "auto"));
    };
    const anio = o.anioContingencia == null ? P.ejercicio : o.anioContingencia;
    const enPlazo = reg === "comun" ? dt12EnPlazo(anio, P.ejercicio, P) : reg === "foral_pais_vasco" ? true : foralNcEnPlazo(anio, P.ejercicio, pc);
    const sin = irpf(0, 0);
    const extra = (cobros, dt12) => {
      const anual = cobros.map((c, i) => red2(irpf(c, i === 0 ? dt12 : 0) - sin));
      return { extra: red2(anual.reduce((s, x) => s + x, 0)), anual, cobros };
    };
    const tot = antes + despues, limPc = pc && pc.limite != null ? pc.limite : Infinity;
    let dt12, mixto;
    if (reg === "foral_pais_vasco") {
      // País Vasco: primer cobro en capital al 60 % hasta 300.000 €; mixto = eso en capital y el resto en renta
      const cap = Math.min(tot, limPc), resto = tot - cap;
      dt12 = tot;
      mixto = extra(Array.from({ length: anios }, (_, i) => resto / anios + (i === 0 ? cap : 0)), cap);
    } else {
      dt12 = enPlazo ? antes : 0;
      mixto = extra(Array.from({ length: anios }, (_, i) => despues / anios + (i === 0 ? antes : 0)), dt12);
    }
    const r = { capital: extra([tot], dt12), renta: extra(Array.from({ length: anios }, () => tot / anios), 0), mixto };
    const pct = reg === "comun" ? P.estatal.prestaciones_prevision_dt12.porcentaje : pc.porcentaje_reduccion;
    const reduccion = red2(Math.min(dt12, reg === "comun" ? Infinity : limPc) * pct);
    const corte = reg === "comun" ? 2007 : reg === "foral_navarra" ? pc.anio_corte_aportaciones : null;
    let mejor = "capital";
    for (const k of ["renta", "mixto"]) if (r[k].extra < r[mejor].extra - 0.005) mejor = k;
    return Object.assign({ enPlazo, reduccion, regimen: reg, corte, irpfSin: sin, anios, mejor }, r);
  }
  // Navarra (DT 25.ª TR IRPF): contingencias desde 2018, ese año o los dos siguientes; antes, hasta 2020
  function foralNcEnPlazo(anioContingencia, anioCobro, pc) {
    if (anioContingencia == null || !Number.isFinite(+anioContingencia) || anioCobro < anioContingencia) return false;
    if (anioContingencia >= pc.anio_regimen) return anioCobro <= anioContingencia + pc.plazo_anios;
    return anioCobro <= pc.ultimo_anio_anterior;
  }

  const api = { aplicarEscala, tipoMarginal, liquidar, compararTerritorios, optimizar,
    cotizacionesTrabajador, cotizacionesTrabajadorDetalle, irpfAnual, sueldoNeto, pensionNeta, dt12EnPlazo, rescatePlan,
    cuotaReta, retencionFacturaProfesional, pagosFraccionados130, autonomo };
  if (typeof module !== "undefined" && module.exports) module.exports = api;
  global.irpfsim = api;
})(typeof window !== "undefined" ? window : this);
