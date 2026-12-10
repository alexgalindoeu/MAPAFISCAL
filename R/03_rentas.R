# =============================================================================
# irpfsim :: cálculo de rendimientos netos, ganancias (DT 9ª) e integración
# =============================================================================
# Estas funciones son COMUNES a los tres regímenes en cuanto a la definición de
# la renta. Lo que difiere entre regímenes (reducción del trabajo, exención de
# dividendos, coeficientes de actualización) se inyecta vía `P` (parámetros) y el
# argumento `regimen`.
# =============================================================================

# --- Rendimientos del trabajo -------------------------------------------------

# Rendimiento íntegro del trabajo: retribuciones dinerarias y en especie más las
# contribuciones empresariales a sistemas de previsión social imputadas al trabajador
# (art. 17.1.e LIRPF; en el modelo 100 van dentro de los rendimientos del trabajo)
integro_trabajo <- function(pers) {
  tr <- pers$trabajo
  (tr$dinerarias %||% 0) + (tr$especie %||% 0) + (pers$prevision_social$contribucion_empresarial %||% 0)
}

# Rendimiento neto PREVIO a la reducción del trabajo (art. 19: íntegro - gastos)
rn_trabajo_previo <- function(pers, P, regimen = "comun") {
  integro <- integro_trabajo(pers)
  if (is.null(pers$trabajo) && integro == 0) return(list(previo = 0, previo_art20 = 0, integro = 0))
  tr <- pers$trabajo %||% list()
  # rendimiento irregular: reducción del 30 % sobre base máx. (art. 18.2)
  irr <- tr$rendimiento_irregular %||% NULL
  if (!is.null(irr) && (irr$importe %||% 0) > 0 && (irr$anios %||% 0) > 2) {
    red_irr <- min(irr$importe, P$estatal$trabajo_reduccion_irregular$base_maxima) *
      P$estatal$trabajo_reduccion_irregular$porcentaje
    integro <- integro - red_irr
  }
  # prestación de un plan de pensiones cobrada en forma de capital con derecho al régimen
  # transitorio (LIRPF DT 12.ª): reducción del 40 % de la parte que corresponde a lo aportado
  # hasta el 31-12-2006 (art. 17.2.b del TR de la LIRPF en su redacción a esa fecha). El
  # plazo de la DT 12.ª.4 lo comprueba dt12_en_plazo(). En los forales, `prestacion_dt12` es
  # la parte con integración reducida según su norma (`prestaciones_prevision_capital`): País
  # Vasco, el primer cobro en capital, hasta 300.000 €; Navarra, lo aportado hasta 2017.
  dt12 <- tr$prestacion_dt12 %||% 0
  if (dt12 > 0) {
    if (regimen == "comun") integro <- integro - dt12 * P$estatal$prestaciones_prevision_dt12$porcentaje
    else if (!is.null(pc <- P$jurisdiccion$prestaciones_prevision_capital))
      integro <- integro - min(dt12, pc$limite %||% Inf) * pc$porcentaje_reduccion
  }
  # "Otros gastos" del art. 19.2.f (2.000 € genéricos + incrementos): SOLO régimen común.
  # En el País Vasco y Navarra el ajuste equivalente va por la bonificación / reducción
  # propia del trabajo (ver reduccion_trabajo()).
  otros <- 0
  if (regimen == "comun") {
    og <- P$estatal$trabajo_otros_gastos
    otros <- og$generico
    if (isTRUE(tr$movilidad_geografica)) otros <- otros + og$incremento_movilidad_geografica
    if (identical(pers$discapacidad, "33_64") && isTRUE(tr$trabajador_activo_discapacidad))
      otros <- otros + og$incremento_discapacidad_33_64
    if ((identical(pers$discapacidad, "65_mas") || isTRUE(pers$movilidad_reducida)) &&
        isTRUE(tr$trabajador_activo_discapacidad))
      otros <- otros + og$incremento_discapacidad_65_o_movilidad
  }
  # gastos de las letras a) a e) del art. 19.2 (cotizaciones, cuotas sindicales, colegios…)
  previo_art20 <- integro - (tr$cotizaciones_ss %||% 0) - (tr$otros_gastos %||% 0)
  # letra f), con el límite del íntegro minorado en el resto de gastos
  previo <- previo_art20 - min(otros, max(0, previo_art20))
  # previo_art20 es el rendimiento neto que fija la cuantía de la reducción del art. 20
  # (Manual Práctico Renta 2025, Fase 3ª: íntegro − gastos a) a e), sin la letra f)
  list(previo = previo, previo_art20 = previo_art20, integro = integro)
}

# Reducción del trabajo según régimen
reduccion_trabajo <- function(rn_previo, otras_rentas, pers, P, regimen) {
  if (rn_previo <= 0) return(0)
  if (regimen == "comun") {
    a <- P$estatal$trabajo_reduccion_art20
    if (otras_rentas > a$limite_otras_rentas) return(0)
    if (rn_previo <= a$umbral_pleno) return(min(a$importe_maximo, rn_previo))
    if (rn_previo <= a$umbral_intermedio)
      return(max(0, a$importe_maximo - a$coef_tramo1 * (rn_previo - a$umbral_pleno)))
    if (rn_previo <= a$umbral_final)
      return(max(0, a$base_tramo2 - a$coef_tramo2 * (rn_previo - a$umbral_intermedio)))
    return(0)
  }
  if (regimen == "foral_pais_vasco") {
    b <- P$jurisdiccion$bonificacion_trabajo
    base <- if (otras_rentas > b$limite_otras_rentas) b$importe_minimo
            else if (rn_previo < b$umbral_pleno) b$importe_pleno
            else if (rn_previo <= b$umbral_minimo)
              max(b$importe_minimo, b$importe_pleno - b$coef_reduccion * (rn_previo - b$umbral_pleno))
            else b$importe_minimo
    # incremento por discapacidad del trabajador activo
    mult <- 1
    if (identical(pers$discapacidad, "33_64") && isTRUE(pers$trabajo$trabajador_activo_discapacidad))
      mult <- 1 + b$incremento_discapacidad_33_64
    if ((identical(pers$discapacidad, "65_mas") || isTRUE(pers$movilidad_reducida)) &&
        isTRUE(pers$trabajo$trabajador_activo_discapacidad))
      mult <- 1 + b$incremento_discapacidad_65_o_movilidad
    return(min(base * mult, rn_previo))
  }
  # Navarra: el beneficio va por la deducción por trabajo en cuota (art. 62.5),
  # no por reducción de la base -> aquí 0.
  0
}

# Deducción por trabajo en cuota — Navarra (art. 62.5 DFL 4/2008)
deduccion_trabajo_navarra <- function(rnt, pers, P) {
  dt <- P$jurisdiccion$deduccion_trabajo_cuota
  if (is.null(dt) || rnt <= 0) return(0)
  val <- 0
  for (tr in dt$tramos) {
    if (is.infinite(tr$hasta) || rnt <= tr$hasta) {
      val <- tr$base - (tr$coef %||% 0) * (rnt - (tr$desde %||% 0))
      break
    }
  }
  val <- max(0, val)
  if (identical(pers$discapacidad, "33_64") && isTRUE(pers$trabajo$trabajador_activo_discapacidad))
    val <- val * (1 + dt$incremento_discapacidad_33_64)
  if (identical(pers$discapacidad, "65_mas") && isTRUE(pers$trabajo$trabajador_activo_discapacidad))
    val <- val * (1 + dt$incremento_discapacidad_65_mas)
  # tope: escala del art. 59.1 sobre los RNT
  min(val, aplicar_escala(rnt, P$jurisdiccion$escala_general_foral$tramos))
}

# --- Capital inmobiliario ----------------------------------------------------
rn_capital_inmobiliario <- function(pers, P, regimen) {
  inms <- pers$capital_inmobiliario
  if (is.null(inms) || !length(inms)) return(0)
  total <- 0
  for (im in inms) {
    ingresos <- im$ingresos %||% 0
    # gastos_financieros: intereses y demás gastos de financiación más los de reparación y
    # conservación. En régimen común no pueden superar los ingresos íntegros de cada inmueble
    # (art. 23.1.a.1.º LIRPF; el exceso se deduce en los cuatro años siguientes, no modelado)
    gfin     <- im$gastos_financieros %||% 0
    if (regimen == "comun") gfin <- min(gfin, max(0, ingresos))
    gastos   <- (im$gastos_deducibles %||% 0) + gfin
    neto     <- ingresos - gastos
    # Navarra (art. 25 TR IRPF Navarra): los gastos de cada inmueble no pueden superar sus
    # ingresos íntegros (el exceso se arrastra cuatro años, no modelado) y el rendimiento neto
    # positivo de una vivienda se reduce un 50 % (zona tensionada), un 70 % (bolsa pública de
    # alquiler, Nasuvinsa) o un 90 % (las dos cosas), con el contrato inscrito en el Registro.
    if (regimen == "foral_navarra" && !is.null(ci <- P$jurisdiccion$capital_inmobiliario)) {
      if (isTRUE(ci$gastos_hasta_ingresos_por_inmueble)) neto <- max(0, neto)
      if (isTRUE(im$arrendamiento_vivienda) && neto > 0)
        neto <- neto * (1 - (ci$reduccion[[im$tipo_arrendamiento %||% "general"]] %||% 0))
      total <- total + neto
      next
    }
    # País Vasco (art. 32 de las NF del IRPF, redacción de 2025): en las viviendas, bonificación
    # sobre los ingresos íntegros y solo los gastos financieros (sin las primas del seguro de
    # impago, no modeladas); en todos los casos, ni la bonificación ni los gastos pueden dar un
    # rendimiento neto negativo por inmueble (sin arrastre a años siguientes)
    if (regimen == "foral_pais_vasco") {
      ci <- P$jurisdiccion$capital_inmobiliario
      if (isTRUE(im$arrendamiento_vivienda)) {
        pct <- switch(im$tipo_arrendamiento %||% "vivienda_habitual",
                      "zona_tensionada" = ci$bonificacion_zona_tensionada,
                      "programas_publicos" = ci$bonificacion_programas_publicos,
                      "vivienda_habitual" = ci$bonificacion_vivienda_habitual,
                      ci$bonificacion_general)
        neto <- ingresos * (1 - pct) - (im$gastos_financieros %||% 0)
      }
      if (isTRUE(ci$neto_no_negativo_por_inmueble)) neto <- max(0, neto)
      total <- total + neto
      next
    }
    if (isTRUE(im$arrendamiento_vivienda) && neto > 0) {
      if (regimen == "comun") {
        r <- P$estatal$capital_inmobiliario$reduccion_arrendamiento_vivienda
        pct <- switch(im$tipo_arrendamiento %||% "general",
                      "zona_tensionada_bajada" = r$zona_tensionada_bajada_renta,
                      "joven_o_admon" = r$primer_alquiler_joven_o_admon,
                      "rehabilitacion" = r$rehabilitacion_reciente,
                      r$general)
        neto <- neto * (1 - pct)
      }
    }
    total <- total + neto
  }
  total
}

# --- Capital mobiliario ----------------------------------------------------
rn_capital_mobiliario <- function(pers, P, regimen) {
  cm <- pers$capital_mobiliario
  if (is.null(cm)) return(list(ahorro = 0, general = 0))
  dividendos <- cm$dividendos %||% 0
  exencion <- 0
  if (regimen == "foral_pais_vasco")
    exencion <- min(dividendos, P$jurisdiccion$exencion_dividendos$importe %||% 0)
  ahorro <- (dividendos - exencion) + (cm$intereses %||% 0) + (cm$seguros %||% 0) +
            (cm$cesion_terceros_general %||% 0)
  general <- cm$base_general_otros %||% 0   # arrendamiento negocios, PI de terceros, etc.
  list(ahorro = ahorro, general = general)
}

# --- Actividades económicas ------------------------------------------------
# Entradas de `actividades` (además de metodo / rendimiento_neto_previo / inicio_actividad):
#   rendimiento_antes_reta  ingresos − gastos SIN la cuota de autónomos: el motor calcula la
#                           cuota (base mínima del tramo, cuota_reta()) y la resta como gasto.
#   art32_2_dependiente     TRUE si se cumplen los requisitos del art. 32.2.2.º LIRPF (cliente
#                           único no vinculado o TRADE, gastos <= 30 %, sin rendimientos del
#                           trabajo, >= 70 % de ingresos con retención...): reducción del 1.º.
#   otras_rentas            rentas no exentas distintas del trabajo y de las actividades (para
#                           los límites de 6.500 € del 1.º.a y de 12.000 € del 3.º).
rn_actividades <- function(pers, P, regimen = "comun", art32_2 = TRUE) {
  ac <- pers$actividades
  if (is.null(ac)) return(0)
  if (!is.null(ac$rendimiento_antes_reta))
    ac$rendimiento_neto_previo <- ac$rendimiento_antes_reta - cuota_reta(ac$rendimiento_antes_reta, P)$cuota_anual
  metodo <- ac$metodo %||% "directa_normal"
  if (regimen == "foral_navarra" && !is.null(P$jurisdiccion$actividades))
    return(rn_actividades_navarra(ac, metodo, P$jurisdiccion$actividades))
  if (metodo == "objetiva") {
    if (is.null(ac$rendimiento_neto_modulos)) {
      registrar_aviso("Actividad en estimación objetiva sin `rendimiento_neto_modulos`: subsistema de módulos PENDIENTE (Orden HFP 2025). Se toma 0.")
      return(0)
    }
    return(ac$rendimiento_neto_modulos)
  }
  rnp <- ac$rendimiento_neto_previo %||% 0
  dependiente <- art32_2 && regimen == "comun" && isTRUE(ac$art32_2_dependiente)
  # la reducción del art. 32.2.1.º es incompatible con los gastos de difícil justificación
  if (metodo == "directa_simplificada" && !dependiente) {
    s <- P$estatal$actividades_directa_simplificada
    rnp <- rnp - min(s$gastos_dificil_justificacion_pct * max(0, rnp),
                     s$gastos_dificil_justificacion_max)
  }
  if (regimen == "comun" && art32_2) rnp <- rnp - reduccion_art32_2(rnp, pers, P, dependiente)
  if (isTRUE(ac$inicio_actividad) && rnp > 0) {
    ri <- P$estatal$actividades_reduccion_inicio
    rnp <- rnp - min(rnp, ri$rendimiento_maximo) * ri$porcentaje
  }
  rnp
}

# Art. 32.2 LIRPF: reducción del rendimiento neto de actividades (régimen común). El saldo
# no puede quedar negativo (4.º).
reduccion_art32_2 <- function(rn, pers, P, dependiente) {
  if (rn <= 0) return(0)
  a <- P$estatal$actividades_reduccion_art32_2
  ac <- pers$actividades
  otras <- ac$otras_rentas %||% 0
  tp <- rn_trabajo_previo(pers, P, "comun")
  if (dependiente) {
    d <- a$dependientes
    red <- d$importe_fijo
    if (rn < d$umbral_final && max(0, tp$previo) + otras <= d$limite_otras_rentas)
      red <- red + if (rn <= d$umbral_pleno) d$importe_maximo
                   else max(0, d$importe_maximo - d$coeficiente * (rn - d$umbral_pleno))
    if (identical(pers$discapacidad, "65_mas") || isTRUE(pers$movilidad_reducida) || isTRUE(ac$ayuda_terceros))
      red <- red + d$discapacidad_65_o_ayuda
    else if (identical(pers$discapacidad, "33_64")) red <- red + d$discapacidad
    return(min(red, rn))
  }
  b <- a$rentas_bajas
  rentas <- rn + max(0, tp$previo) + otras
  if (rentas >= b$umbral_rentas) return(0)
  red <- if (rentas <= b$umbral_pleno) b$importe_maximo
         else max(0, b$importe_maximo - b$coeficiente * (rentas - b$umbral_pleno))
  # conjuntamente con la reducción del art. 20, como máximo 3.700 €
  red20 <- min(reduccion_trabajo(tp$previo_art20, rn + otras, pers, P, "comun"), max(0, tp$previo))
  red <- min(red, max(0, b$limite_conjunto_art20 - red20))
  min(red, rn)
}

# Cuota de autónomos (RETA) con la base mínima del tramo de rendimientos (art. 308 LGSS y la
# orden de cotización del año). Rendimiento computable: el rendimiento antes de la cuota
# menos el 7 % de gastos genéricos, en promedio mensual.
cuota_reta <- function(rendimiento_antes_cuota, P) {
  r <- P$estatal$reta_cotizacion
  mensual <- max(0, rendimiento_antes_cuota) * (1 - r$gastos_genericos) / 12
  tr <- NULL
  for (t in r$tramos) {
    h <- t$hasta
    if (is.null(h) || is.infinite(h) || (if (isTRUE(t$hasta_excluido)) mensual < h else mensual <= h)) { tr <- t; break }
  }
  tipo <- sum(unlist(r$tipos))
  mes <- red2(tr$base_minima * tipo)
  list(tabla = tr$tabla, tramo = tr$tramo, rendimiento_mensual = red2(mensual), base = tr$base_minima,
       tipo = tipo, cuota_mensual = mes, cuota_anual = red2(mes * 12))
}

# Retención de una factura de actividad profesional (art. 101.5.a LIRPF; art. 95.1 RIRPF):
# 15 %, o 7 % en el año de inicio y los dos siguientes.
retencion_factura_profesional <- function(base, P, inicio = FALSE) {
  r <- P$estatal$retenciones_actividades_profesionales
  red2(base * if (isTRUE(inicio)) r$inicio else r$general)
}

# Pagos fraccionados del modelo 130 (art. 110 RIRPF, estimación directa), con ingresos,
# gastos y retenciones repartidos por igual entre los cuatro trimestres. `rn_anterior`:
# rendimiento neto del ejercicio anterior, para la minoración del art. 110.3.c.
# Por trimestre: 20 % del rendimiento acumulado − retenciones acumuladas − pagos de los
# trimestres anteriores (casilla 07, sin la minoración); después, la minoración, cuyo exceso
# pasa a los trimestres siguientes.
pagos_fraccionados_130 <- function(ingresos, gastos, retenciones = 0, P, rn_anterior = NULL) {
  f <- P$estatal$pagos_fraccionados_130
  rn_ant <- rn_anterior %||% (ingresos - gastos)
  minor <- 0
  for (m in f$minoracion) if (rn_ant <= m$hasta) { minor <- m$importe; break }
  previos <- 0; pendiente <- 0; out <- list()
  for (t in 1:4) {
    rn_acum <- (ingresos - gastos) * t / 4
    c07 <- red2(f$porcentaje_directa * max(0, rn_acum) - retenciones * t / 4 - previos)
    if (c07 > 0) previos <- previos + c07
    disponible <- minor + pendiente
    base <- max(0, c07)
    aplicada <- min(disponible, base)
    pendiente <- disponible - aplicada
    out[[t]] <- list(trimestre = t, rendimiento_acumulado = red2(rn_acum), resultado = c07,
                     minoracion = red2(aplicada), ingreso = red2(base - aplicada))
  }
  list(trimestres = out, total = red2(sum(vapply(out, function(x) x$ingreso, numeric(1)))), minoracion_trimestral = minor)
}

# Navarra (arts. 34 a 36 TR IRPF Navarra): sin reducción por inicio de actividad; en directa
# simplificada, el 5 % del rendimiento neto positivo sin tope (art. 36.A.3); en directa especial,
# el 10 % (35 % agrícola, 45 % transporte de mercancías) (art. 36.B). Los porcentajes no se
# aplican a las subvenciones (art. 36.D). La estimación objetiva no existe desde 2021: si llega
# una actividad en módulos se calcula en directa normal, con aviso.
rn_actividades_navarra <- function(ac, metodo, an) {
  rnp <- ac$rendimiento_neto_previo %||% 0
  if (metodo == "objetiva") {
    registrar_aviso("[ES-NC] En Navarra no hay estimación objetiva desde 2021 (la sustituye la directa especial): la actividad se calcula en estimación directa normal.")
    rnp <- ac$rendimiento_neto_previo %||% ac$rendimiento_neto_modulos %||% 0
  }
  pct <- switch(metodo,
                directa_simplificada = an$directa_simplificada$reduccion %||% 0,
                directa_especial = an$directa_especial[[ac$tipo_especial %||% "general"]] %||% an$directa_especial$general %||% 0,
                0)
  rnp - pct * max(0, rnp - (ac$subvenciones %||% 0))
}

# --- Imputación de rentas inmobiliarias -----------------------------------
# imputacion_inmobiliaria: un inmueble list(valor_catastral, revisado_10_anios) o una lista
# de ellos (p. ej. uno con valor catastral revisado y otro sin revisar), que se suman
# Navarra no tiene imputación de rentas inmobiliarias (art. 53.a TR IRPF Navarra): bloque
# `imputacion_rentas_inmobiliarias` con `aplica: false`.
imputacion_inmobiliaria <- function(pers, P, regimen = "comun") {
  ii <- pers$imputacion_inmobiliaria
  if (is.null(ii) || !length(ii)) return(0)
  if (regimen == "foral_navarra" && isFALSE(P$jurisdiccion$imputacion_rentas_inmobiliarias$aplica)) return(0)
  if (is.null(names(ii))) return(sum(vapply(ii, function(x)
    imputacion_inmobiliaria(list(imputacion_inmobiliaria = x), P, regimen), numeric(1))))
  tipo <- if (isTRUE(ii$revisado_10_anios)) P$estatal$imputacion_renta_inmobiliaria$tipo_revisado_10_anios
          else P$estatal$imputacion_renta_inmobiliaria$tipo_general
  (ii$valor_catastral %||% 0) * tipo
}

# --- Ganancias patrimoniales + DT 9ª (abatimiento pre-1994) --------------
.anio <- function(fecha) as.integer(substr(as.character(fecha), 1, 4))

ganancia_elemento <- function(el, P, regimen) {
  if (isTRUE(el$exenta)) return(list(ahorro = 0, general = 0))
  vt <- el$valor_transmision %||% 0
  va <- el$valor_adquisicion %||% 0
  ganancia <- vt - va
  es_transmision <- el$es_transmision %||% TRUE
  if (!es_transmision) return(list(ahorro = 0, general = ganancia))
  if (ganancia <= 0) return(list(ahorro = ganancia, general = 0))  # pérdida -> ahorro

  # DT 9ª: solo si adquirido antes de 1994-12-31
  dt <- if (regimen == "comun") P$estatal$dt9_abatimiento else P$jurisdiccion$dt_abatimiento_pre1994
  if (!is.null(dt) && !is.null(el$fecha_adquisicion) &&
      as.Date(el$fecha_adquisicion) <= as.Date(dt$fecha_corte_adquisicion)) {
    # parte de la ganancia generada hasta 2006-01-20 (prorrateo lineal por días)
    # sin fecha de transmisión, el 31-12 del ejercicio de los parámetros (= el del hogar)
    f_trans <- el$fecha_transmision %||% sprintf("%d-12-31", as.integer(P$meta$ejercicio))
    d_total <- as.numeric(as.Date(f_trans) - as.Date(el$fecha_adquisicion))
    # fecha de corte de la generación: 20-1-2006 (común y País Vasco); 31-12-2006 en Navarra
    # (DT 7.ª TR IRPF Navarra), contando los dos días extremos y con la proporción redondeada a
    # cuatro decimales (manual de Hacienda Foral, ejemplo de la pág. 172)
    d_pre   <- as.numeric(as.Date(dt$fecha_corte_generacion %||% "2006-01-20") - as.Date(el$fecha_adquisicion)) +
      (if (isTRUE(dt$dias_inclusivos)) 1 else 0)
    frac_pre <- if (d_total > 0) min(1, max(0, d_pre / d_total)) else 1
    if (!is.null(dt$redondeo_proporcion)) frac_pre <- round(frac_pre, dt$redondeo_proporcion)
    ganancia_pre <- ganancia * frac_pre
    # años de permanencia (redondeo al alza) que exceden de 2 a 1996-12-31
    anios <- ceiling(as.numeric(as.Date("1996-12-31") - as.Date(el$fecha_adquisicion)) / 365.25)
    exceso <- max(0, anios - 2)
    coef <- switch(el$tipo_elemento %||% "resto",
                   "inmueble" = dt$coeficientes_por_anio_exceso$inmuebles,
                   "accion_cotizada" = dt$coeficientes_por_anio_exceso$acciones_cotizadas,
                   dt$coeficientes_por_anio_exceso$resto)
    pct_red <- min(1, exceso * coef)
    # Navarra: con más de 10 (inmuebles), 5 (acciones cotizadas) u 8 años (resto) a 31-12-1996,
    # la parte generada hasta la fecha de corte no tributa
    if (!is.null(ns <- dt$anios_no_sujecion)) {
      tope <- switch(el$tipo_elemento %||% "resto", "inmueble" = ns$inmuebles,
                     "accion_cotizada" = ns$acciones_cotizadas, ns$resto)
      if (anios > tope) pct_red <- 1
    }
    reduccion <- pct_red * ganancia_pre
    # límite de 400.000 € de valor de transmisión acumulado: se controla fuera (aquí se marca)
    ganancia <- ganancia - reduccion
  }
  list(ahorro = ganancia, general = 0)
}

# --- Integración y compensación (arts. 47-49) ---------------------------
integrar_compensar <- function(rend_general, ganancias_generales,
                               rend_mobil_ahorro, ganancias_ahorro, P) {
  ic <- P$estatal$integracion_compensacion
  # BASE GENERAL: rendimientos+imputaciones ilimitado; pérdidas patrimoniales
  # no derivadas de transmisión compensan hasta el 25 % del saldo positivo.
  saldo_rend_gen <- rend_general
  saldo_gan_gen  <- ganancias_generales
  if (saldo_gan_gen < 0 && saldo_rend_gen > 0) {
    comp <- min(-saldo_gan_gen, saldo_rend_gen * ic$base_general_limite_perdidas_pct)
    saldo_gan_gen  <- saldo_gan_gen + comp
    saldo_rend_gen <- saldo_rend_gen - comp
  }
  big <- saldo_rend_gen + saldo_gan_gen
  # BASE DEL AHORRO: compensación cruzada rendimientos<->ganancias hasta el 25 %.
  s_mob <- rend_mobil_ahorro
  s_gan <- ganancias_ahorro
  if (s_mob < 0 && s_gan > 0) {
    comp <- min(-s_mob, s_gan * ic$base_ahorro_limite_compensacion_pct)
    s_mob <- s_mob + comp; s_gan <- s_gan - comp
  } else if (s_gan < 0 && s_mob > 0) {
    comp <- min(-s_gan, s_mob * ic$base_ahorro_limite_compensacion_pct)
    s_gan <- s_gan + comp; s_mob <- s_mob - comp
  }
  bia <- s_mob + s_gan
  list(base_imponible_general = big, base_imponible_ahorro = max(0, bia))
}

# Cuota RETA, retención de las facturas y modelo 130 de un autónomo con `ingresos` y `gastos`
# (sin la cuota) anuales (↔ irpfsim.autonomo en web/js/irpfsim.js).
autonomo_pagos <- function(ingresos, gastos, P, profesional = FALSE, inicio = FALSE, rn_anterior = NULL) {
  reta <- cuota_reta(ingresos - gastos, P)
  ret <- if (isTRUE(profesional)) retencion_factura_profesional(ingresos, P, inicio) else 0
  list(reta = reta, retenciones = ret,
       pagos130 = pagos_fraccionados_130(ingresos, gastos + reta$cuota_anual, ret, P, rn_anterior))
}
