# =============================================================================
# irpfsim :: módulos forales — País Vasco (3 TH) y Navarra
# =============================================================================
# Estructura distinta del régimen común:
#   - tarifa foral única (sin escala estatal + autonómica)
#   - circunstancias familiares -> deducción de cuota (no mínimo en base)
# =============================================================================

# ---------------------------------------------------------------------------
# PAÍS VASCO
# ---------------------------------------------------------------------------
liquidar_pais_vasco_scope <- function(hogar, P, modo, declarante_id = NULL) {
  regimen <- "foral_pais_vasco"
  J <- P$jurisdiccion
  personas <- if (modo == "conjunta")
    c(declarantes(hogar), Filter(function(m) m$rol == "descendiente", hogar$miembros))
  else Filter(function(m) m$id == declarante_id, hogar$miembros)

  rentas <- agregar_rentas(personas, P, regimen)
  big <- rentas$base_imponible_general
  bia <- rentas$base_imponible_ahorro

  # Reducciones de la base imponible general
  red_ps <- min(reduccion_prevision_pv(rentas$prevision_por_persona, J$reduccion_prevision_social), max(0, big))
  big <- big - red_ps
  red_pc <- min(rentas$pensiones_compensatorias, max(0, big))
  big <- big - red_pc
  red_conj <- 0
  if (modo == "conjunta") {
    red_conj <- J$reduccion_tributacion_conjunta$importe
    big <- max(0, big - red_conj)
  }
  blg <- max(0, big); bla <- max(0, bia)

  # Cuota íntegra: tarifa foral única
  cig <- aplicar_escala(blg, J$escala_general_foral$tramos %||% J$escala_general_foral)
  cia <- aplicar_escala(bla, J$escala_ahorro_foral$tramos %||% J$escala_ahorro_foral)
  cuota_integra <- cig + cia

  # Minoración de cuota
  min_cuota_importe <- J$minoracion_cuota$importe_gipuzkoa %||% J$minoracion_cuota$importe %||% 1583
  if (J$nombre == "Bizkaia")     min_cuota_importe <- J$minoracion_cuota$importe_bizkaia %||% min_cuota_importe
  if (J$nombre == "Araba/Álava") min_cuota_importe <- J$minoracion_cuota$importe_araba %||% min_cuota_importe
  n_autoliq <- if (modo == "conjunta") 1 else 1
  minoracion <- min_cuota_importe * n_autoliq

  # Deducciones familiares y personales
  ded <- deducciones_forales_pv(hogar, J, modo, blg + bla, declarante_id)

  cuota_liquida <- max(0, cuota_integra - minoracion - ded$total)
  cuota_diferencial <- cuota_liquida - rentas$retenciones

  bit <- rentas$base_imponible_general + rentas$base_imponible_ahorro
  tme <- if (bit > 0) cuota_liquida / bit else 0

  list(
    modo = modo,
    componentes_renta = rentas,
    base_imponible_general = rentas$base_imponible_general,
    base_imponible_ahorro = rentas$base_imponible_ahorro,
    reducciones_base = list(prevision_social = red_ps, pensiones_compensatorias = red_pc,
                            tributacion_conjunta = red_conj),
    base_liquidable_general = blg,
    base_liquidable_ahorro = bla,
    minimo_personal_familiar = list(total = 0, nota = "Régimen foral: circunstancias familiares vía deducción de cuota"),
    cuota_integra_estatal = 0,
    cuota_integra_autonomica = red2(cuota_integra),
    cuota_integra_total = red2(cuota_integra),
    minoracion_cuota = red2(minoracion),
    deducciones_autonomicas = ded,
    deducciones_estatales = list(total_estatal = 0, total_autonomico = 0, detalle = list()),
    cuota_liquida_estatal = 0,
    cuota_liquida_autonomica = red2(cuota_liquida),
    cuota_liquida_total = red2(cuota_liquida),
    deduccion_rendimientos_trabajo = list(total = 0, detalle = list()),   # DA 61.ª: solo régimen común
    cuota_resultante_autoliquidacion = red2(cuota_liquida),
    retenciones = red2(rentas$retenciones),
    deducciones_cuota_diferencial = list(total = 0, detalle = list()),
    cuota_diferencial = red2(cuota_diferencial),
    tipo_medio_efectivo = round(tme, 4)
  )
}

deducciones_forales_pv <- function(hogar, J, modo, base_total, declarante_id = NULL) {
  det <- list(); total <- 0
  prorr <- if (modo == "individual" && length(declarantes(hogar)) > 1) 0.5 else 1
  # personas cuyas circunstancias y gastos propios cuentan en este ámbito
  decs <- declarantes(hogar)
  ambito <- if (modo == "conjunta" || is.null(declarante_id)) decs
            else Filter(function(p) identical(p$id, declarante_id), decs)

  # Descendientes (importes crecientes por orden)
  dd <- J$deduccion_descendientes
  desc <- descendientes(hogar)
  desc <- Filter(function(d) (d$rentas_propias %||% 0) <= 8000, desc)
  if (length(desc)) {
    sd <- 0
    for (i in seq_along(desc)) {
      key <- if (i <= 4) as.character(i) else "5+"
      imp <- dd$importes[[key]] %||% dd$importes[["5+"]]
      edad <- desc[[i]]$edad %||% 99
      if (edad < 6) imp <- imp + (dd$incremento_menor_6_anios %||% 0)
      else if (edad < 16) imp <- imp + (dd$incremento_6_a_15_anios %||% 0)   # Araba, art. 79.2 NF 33/2013
      sd <- sd + imp
    }
    sd <- sd * prorr
    det$descendientes <- red2(sd); total <- total + sd
  }

  # Ascendientes
  asc <- Filter(function(a) (a$rentas_propias %||% 0) <= 8000 &&
                  (a$convivencia_meses %||% 12) >= 6, ascendientes(hogar))
  if (length(asc)) {
    v <- length(asc) * (J$deduccion_ascendientes$importe %||% 0) * prorr
    det$ascendientes <- red2(v); total <- total + v
  }

  # Discapacidad: la propia (personas del ámbito) y la de familiares (prorrateada)
  dsc <- J$deduccion_discapacidad
  importe_disc <- function(p) {
    if (identical(p$discapacidad, "33_64")) dsc$grado_33_64
    else if (identical(p$discapacidad, "65_mas"))
      (if (isTRUE(p$ayuda_terceros)) dsc$grado_75_40_puntos_o_gran_dependencia
       else dsc$grado_65_mas_o_dependencia_moderada)
    else 0
  }
  disc_total <- sum(vapply(ambito, importe_disc, numeric(1))) +
    prorr * sum(vapply(c(desc, asc), importe_disc, numeric(1)))
  if (disc_total > 0) { det$discapacidad <- red2(disc_total); total <- total + disc_total }

  # Edad (65 / 75 años): cada contribuyente del ámbito
  de <- J$deduccion_edad
  for (p in ambito) {
    if ((p$edad %||% 0) < 65) next
    cfg <- if (p$edad >= 75) de$individual$edad_75 else de$individual$edad_65
    base_ded <- base_total
    val <- if (base_ded <= cfg$base_plena) cfg$importe
           else if (base_ded >= cfg$base_cero) 0
           else max(0, cfg$importe - cfg$coef_reduccion * (base_ded - cfg$base_plena))
    if (val > 0) { det$edad <- red2((det$edad %||% 0) + val); total <- total + val }
  }

  # Alquiler / adquisición de vivienda habitual: pagos propios de las personas del ámbito
  # Colectivos con porcentaje incrementado (arts. 86 y 87): la casilla de la persona, la
  # familia numerosa y la unidad monoparental
  colectivo <- function(m) isTRUE(m$colectivo_especial_vivienda) ||
    !identical(hogar$familia_numerosa %||% "no", "no") || identical(hogar$tipo_unidad_familiar, "monoparental")
  for (m in ambito) {
    alq <- m$alquiler_vivienda_pagos %||% 0
    if (alq > 0) {
      da <- J$deduccion_alquiler_vivienda
      joven <- (m$edad %||% 99) < (da$edad_max_incrementada %||% 0)
      cfg <- if (joven || colectivo(m)) da$colectivo_especial else da$general
      v <- min(alq * cfg$porcentaje, cfg$limite)
      det$alquiler_vivienda <- red2((det$alquiler_vivienda %||% 0) + v); total <- total + v
    }
    # Compra y cuenta vivienda: base anual común de 8.500 € (1.530 / 1.955 € de deducción)
    adq <- m$adquisicion_vivienda_pagos %||% 0
    cv <- m$cuenta_vivienda_aportaciones %||% 0
    dq <- J$deduccion_adquisicion_vivienda
    menor36 <- (m$edad %||% 99) < 36
    base_libre <- dq$cuenta_vivienda$base_maxima_conjunta %||% Inf
    if (adq > 0) {
      cfg <- if (menor36) dq$menor_36 else if (colectivo(m)) dq$colectivo_especial else dq$general
      v <- min(adq * cfg$porcentaje, cfg$limite_anual)
      base_libre <- max(0, base_libre - v / cfg$porcentaje)
      det$adquisicion_vivienda <- red2((det$adquisicion_vivienda %||% 0) + v); total <- total + v
    }
    if (cv > 0 && !is.null(dq$cuenta_vivienda)) {
      ccv <- dq$cuenta_vivienda
      v <- min(cv, base_libre) * (if (menor36) ccv$porcentaje_menor_36 else ccv$porcentaje_general)
      det$cuenta_vivienda <- red2((det$cuenta_vivienda %||% 0) + v); total <- total + v
    }
  }

  list(detalle = det, total = red2(total))
}

# ---------------------------------------------------------------------------
# NAVARRA
# ---------------------------------------------------------------------------
liquidar_navarra_scope <- function(hogar, P, modo, declarante_id = NULL) {
  regimen <- "foral_navarra"
  J <- P$jurisdiccion
  personas <- if (modo == "conjunta")
    c(declarantes(hogar), Filter(function(m) m$rol == "descendiente", hogar$miembros))
  else Filter(function(m) m$id == declarante_id, hogar$miembros)

  rentas <- agregar_rentas(personas, P, regimen)
  # Bases liquidables de cada sujeto pasivo (art. 73.1): previsión social (art. 55.1.7.º) y,
  # después, pensiones compensatorias, cada uno sobre su propia base imponible general.
  bases <- lapply(personas, function(p) {
    r <- agregar_rentas(list(p), P, regimen)
    big <- r$base_imponible_general
    ps <- min(reduccion_prevision_navarra(r$prevision_por_persona, J$reduccion_prevision_social), max(0, big))
    pc <- min(r$pensiones_compensatorias, max(0, big - ps))
    list(id = p$id, blg = big - ps - pc, bla = r$base_imponible_ahorro, ps = ps, pc = pc)
  })
  red_ps_nv <- sum(vapply(bases, function(b) b$ps, numeric(1)))
  red_pc_nv <- sum(vapply(bases, function(b) b$pc, numeric(1)))
  blg_i <- compensar_bases_negativas_navarra(vapply(bases, function(b) b$blg, numeric(1)))
  bla_i <- vapply(bases, function(b) b$bla, numeric(1))
  blg <- sum(blg_i)
  bla <- sum(bla_i)

  # Tarifa y tipo del ahorro aplicados por separado a cada sujeto pasivo; la cuota íntegra de
  # la unidad familiar es la suma de las cuotas individuales (art. 73.3).
  cuota_ind <- vapply(seq_along(personas), function(i)
    aplicar_escala(blg_i[i], J$escala_general_foral$tramos) + aplicar_escala(bla_i[i], J$escala_ahorro_foral$tramos),
    numeric(1))
  cuota_integra <- sum(cuota_ind)

  # Deducción por trabajo en cuota (art. 62.5) — por perceptor
  ded_trabajo <- 0
  for (pe in personas) {
    rnt <- rn_trabajo_previo(pe, P, "foral_navarra")$previo
    if (rnt > 0) ded_trabajo <- ded_trabajo + deduccion_trabajo_navarra(rnt, pe, P)
  }

  # Deducción por mínimo personal (importe fijo; mayor para bases bajas) — art. 62.9.a
  mp <- J$minimo_personal_deduccion
  base_total <- blg + bla
  n_contrib <- if (modo == "conjunta") length(declarantes(hogar)) else 1
  ded_min <- 0
  # contribuyentes del ámbito: en individual, el declarante que se liquida (no el primero)
  contribs_nv <- if (modo == "conjunta" || is.null(declarante_id)) declarantes(hogar)
                 else Filter(function(p) identical(p$id, declarante_id), declarantes(hogar))
  if (modo != "conjunta" && is.null(declarante_id)) contribs_nv <- declarantes(hogar)[1]
  # rentas de cada sujeto pasivo: su base imponible (el motor no modela rentas exentas)
  rentas_sp <- function(p) { r <- agregar_rentas(list(p), P, "foral_navarra")
                             r$base_imponible_general + r$base_imponible_ahorro }
  minimo_personal_de <- function(c) {
    m <- mp$importe_general %||% 0
    # incremento por rentas: por tramos lineales desde 2026 (art. 62.9.a) c') a e'), LF 17/2025);
    # hasta 2025, importe fijo si las rentas no superan el umbral
    rs <- rentas_sp(c)
    m <- m + if (!is.null(mp[["incremento_rentas"]])) red2(importe_por_tramos(rs, mp[["incremento_rentas"]]))
             else if (rs <= (mp$umbral_rentas_bajas %||% 0)) mp$incremento_rentas_bajas %||% 0 else 0
    # 264 € desde los 65 años o 585 € desde los 75 (uno u otro)
    edad <- c$edad %||% 0
    m <- m + (if (edad >= 75) mp$incremento_75 %||% 0 else if (edad >= 65) mp$incremento_65 %||% 0 else 0)
    if (identical(c$discapacidad, "33_64")) m <- m + (mp$incremento_discapacidad_33_64 %||% 0)
    if (identical(c$discapacidad, "65_mas")) m <- m + (mp$incremento_discapacidad_65_mas %||% 0)
    m
  }
  for (c in contribs_nv) {
    m <- minimo_personal_de(c)
    # unidad monoparental en tributación conjunta (art. 75.4.ª)
    if (modo == "conjunta" && identical(hogar$tipo_unidad_familiar, "monoparental"))
      m <- m + (mp$incremento_monoparental_conjunta %||% 0)
    ded_min <- ded_min + m
  }
  # En conjunta, cada hijo de la unidad familiar es sujeto pasivo con su mínimo personal, que no
  # puede exceder de su cuota íntegra individual (art. 73.4): sin rentas, cero.
  if (modo == "conjunta") for (i in seq_along(personas)) {
    if (!identical(personas[[i]]$rol, "descendiente")) next
    ded_min <- ded_min + min(minimo_personal_de(personas[[i]]), cuota_ind[i])
  }

  # Deducción por mínimo familiar — art. 62.9.b (descendientes y ascendientes).
  # Prorrateo entre progenitores en tributación individual (art. 62.9).
  mf <- J$minimo_familiar_deduccion
  prorr_nv <- if (modo == "individual" && length(declarantes(hogar)) > 1) 0.5 else 1
  ded_fam <- 0
  if (!is.null(mf)) {
    dd <- mf$descendientes
    # solteros menores de 30 años (o con discapacidad, a cualquier edad) y rentas <= IPREM
    desc_nv <- Filter(function(d) (d$rentas_propias %||% 0) <= (mf$limite_rentas_familiar %||% 8000) &&
                        ((d$edad %||% 0) < (mf$edad_maxima_descendiente %||% 30) || !identical(d$discapacidad %||% "no", "no")),
                      descendientes(hogar))
    # incremento del ordinal 1.º por las rentas de cada sujeto pasivo (art. 62.9.b.b´.2.º): cada
    # uno lo aplica sobre su parte; en conjunta, media de los factores de los sujetos pasivos
    factor_de <- function(p) 1 + incremento_descendientes_navarra(rentas_sp(p), mf$incremento_rentas_descendientes) / 100
    sps <- if (modo == "conjunta") declarantes(hogar) else contribs_nv
    factor_inc <- if (length(sps)) mean(vapply(sps, factor_de, numeric(1))) else 1
    for (i in seq_along(desc_nv)) {
      d <- desc_nv[[i]]
      key <- if (i <= 5) as.character(i) else "6+"
      imp <- dd$importes[[key]] %||% dd$importes[["6+"]] %||% 0
      if ((d$edad %||% 99) < 3) imp <- imp + (dd$incremento_menor_3_anios %||% 0)
      disc <- 0
      if (identical(d$discapacidad, "33_64")) disc <- dd$incremento_discapacidad_33_64 %||% 0
      if (identical(d$discapacidad, "65_mas")) disc <- dd$incremento_discapacidad_65_mas %||% 0
      ded_fam <- ded_fam + imp * prorr_nv * factor_inc + disc * prorr_nv
    }
    aa <- mf$ascendientes
    asc_nv <- Filter(function(a) (a$rentas_propias %||% 0) <= (mf$limite_rentas_familiar %||% 8000) &&
                       ((a$edad %||% 0) >= 65 || a$discapacidad != "no"), ascendientes(hogar))
    for (a in asc_nv) {
      imp <- if ((a$edad %||% 0) >= 75) (aa$importe_75 %||% 0) else (aa$importe_65 %||% 0)
      if (identical(a$discapacidad, "33_64")) imp <- imp + (aa$incremento_discapacidad_33_64 %||% 0)
      if (identical(a$discapacidad, "65_mas")) imp <- imp + (aa$incremento_discapacidad_65_mas %||% 0)
      ded_fam <- ded_fam + imp * prorr_nv
    }
  } else {
    registrar_aviso("[ES-NC] mínimo familiar no cargado.")
  }

  bit <- rentas$base_imponible_general + rentas$base_imponible_ahorro
  cuota_disponible <- max(0, cuota_integra - ded_min - ded_fam - ded_trabajo)

  # Alquiler (art. 62.2, cuota) y emancipación (art. 68 quinquies.A, cuota diferencial):
  # incompatibles entre sí; se aplica la más favorable. Pagos propios del ámbito.
  alq <- sum(vapply(contribs_nv, function(p) p$alquiler_vivienda_pagos %||% 0, numeric(1)))
  da <- J$deduccion_alquiler_vivienda; de <- J$deduccion_emancipacion
  ded_alq <- 0; ded_eman <- 0
  if (alq > 0 && !is.null(da)) {
    joven <- any(vapply(contribs_nv, function(p) (p$edad %||% 99) < da$joven_o_monoparental$edad_max, logical(1))) ||
      identical(hogar$tipo_unidad_familiar, "monoparental")
    cfg <- if (joven) da$joven_o_monoparental else da$general
    # en conjunta, 60.000 € de rentas para la unidad familiar (art. 75.1.ª) y el 10 % sobre las
    # rentas de todos sus miembros (manual de Hacienda Foral, ejemplo de Antonio y Laura)
    rentas_max <- if (modo == "conjunta") da$rentas_max_conjunta %||% da$rentas_max else da$rentas_max
    if (bit <= rentas_max && alq > da$umbral_esfuerzo * bit)
      ded_alq <- min(alq * cfg$porcentaje, cfg$limite, cuota_disponible)
  }
  if (alq > 0 && !is.null(de)) {
    edad_ok <- any(vapply(contribs_nv, function(p) {
      e <- p$edad %||% 0; e >= de$edad_min && e <= de$edad_max }, logical(1)))
    en_uf <- length(declarantes(hogar)) > 1 || length(descendientes(hogar)) > 0
    lim_r <- if (en_uf) de$rentas_max_unidad_familiar else de$rentas_max_individual
    if (edad_ok && bit <= lim_r) ded_eman <- min(alq * de$porcentaje, 12 * de$limite_mensual)
  }
  if (ded_eman > 0 && ded_eman >= ded_alq) ded_alq <- 0 else ded_eman <- 0

  # Pensión de jubilación contributiva (art. 68.B, cuota diferencial): hasta 14.490 €
  dp <- J$deduccion_pension_jubilacion; ded_pen <- 0
  if (!is.null(dp)) for (p in contribs_nv) {
    tr <- p$trabajo
    pen <- tr$dinerarias %||% 0
    if (isTRUE(tr$pension_jubilacion) && pen > 0 && pen < dp$umbral) {
      d <- dp$umbral - pen
      lim <- if (length(declarantes(hogar)) > 1) dp$rentas_max_unidad_familiar else dp$rentas_max_individual
      exceso <- (bit + d) - lim
      if (exceso > 0) d <- max(0, d - exceso)
      ded_pen <- ded_pen + d
    }
  }

  # Donaciones (art. 62.4 y DFL 2/2023, art. 16): 25 % de lo donado; la base no pasa del 25 % de
  # la base liquidable del ámbito (art. 64.1; en conjunta, la de toda la unidad, art. 75.2.ª)
  # Vivienda habitual adquirida antes de 2013 (DT 15.ª y art. 62.1.a y g a 31-12-2012): 15 %,
  # 18 % con dos o más hijos en la unidad familiar, 30 % para familias numerosas o monoparentales
  # acreditadas; base hasta 7.000 € (15.000 € en conjunta). Pagos del ámbito.
  dv <- J$deduccion_vivienda_transitoria; ded_viv <- 0
  viv <- sum(vapply(personas, function(p) p$vivienda_transitoria_pagos %||% 0, numeric(1)))
  if (viv > 0 && !is.null(dv$porcentaje_general)) {
    # hijos de la unidad familiar (art. 71): los menores de edad
    hijos_uf <- length(Filter(function(d) (d$edad %||% 99) < 18, descendientes(hogar)))
    pct <- if (!identical(hogar$familia_numerosa %||% "no", "no") || !identical(hogar$titulo_monoparental %||% "no", "no"))
             dv$porcentaje_familia_numerosa
           else if (hijos_uf >= dv$hijos_minimos) dv$porcentaje_dos_hijos else dv$porcentaje_general
    base_max <- if (modo == "conjunta") dv$base_maxima_conjunta else dv$base_maxima_individual
    ded_viv <- min(min(viv, base_max) * pct, max(0, cuota_disponible - ded_alq))
  }

  dd <- J$deduccion_donativos; ded_don <- 0
  donado <- sum(vapply(personas, function(p) p$donativos %||% 0, numeric(1)))
  if (donado > 0 && !is.null(dd$porcentaje))
    ded_don <- min(min(donado, dd$limite_base_liquidable_pct * (blg + bla)) * dd$porcentaje,
                   max(0, cuota_disponible - ded_alq - ded_viv))

  cuota_liquida <- max(0, cuota_disponible - ded_alq - ded_viv - ded_don)
  ded_cd <- ded_eman + ded_pen
  cuota_diferencial <- cuota_liquida - rentas$retenciones - ded_cd
  tme <- if (bit > 0) cuota_liquida / bit else 0
  det_cd <- list()
  if (ded_eman > 0) det_cd$emancipacion <- red2(ded_eman)
  if (ded_pen > 0) det_cd$pension_jubilacion <- red2(ded_pen)
  det_aut <- list(minimo_personal = red2(ded_min), minimo_familiar = red2(ded_fam), trabajo = red2(ded_trabajo))
  if (ded_alq > 0) det_aut$alquiler_vivienda <- red2(ded_alq)
  if (ded_viv > 0) det_aut$vivienda_transitoria <- red2(ded_viv)
  if (ded_don > 0) det_aut$donativos <- red2(ded_don)

  list(
    modo = modo,
    componentes_renta = rentas,
    base_imponible_general = rentas$base_imponible_general,
    base_imponible_ahorro = rentas$base_imponible_ahorro,
    reducciones_base = list(prevision_social = red_ps_nv, pensiones_compensatorias = red_pc_nv),
    base_liquidable_general = blg,
    base_liquidable_ahorro = bla,
    minimo_personal_familiar = list(total = red2(ded_min + ded_fam),
      nota = "Navarra: mínimo personal y familiar como deducción de cuota"),
    cuota_integra_estatal = 0,
    cuota_integra_autonomica = red2(cuota_integra),
    cuota_integra_total = red2(cuota_integra),
    deducciones_autonomicas = list(total = red2(ded_min + ded_fam + ded_trabajo + ded_alq + ded_viv + ded_don),
      detalle = det_aut),
    deducciones_estatales = list(total_estatal = 0, total_autonomico = 0, detalle = list()),
    cuota_liquida_estatal = 0,
    cuota_liquida_autonomica = red2(cuota_liquida),
    cuota_liquida_total = red2(cuota_liquida),
    deduccion_rendimientos_trabajo = list(total = 0, detalle = list()),   # DA 61.ª: solo régimen común
    cuota_resultante_autoliquidacion = red2(cuota_liquida),
    retenciones = red2(rentas$retenciones),
    deducciones_cuota_diferencial = list(total = red2(ded_cd), detalle = det_cd),
    cuota_diferencial = red2(cuota_diferencial),
    tipo_medio_efectivo = round(tme, 4)
  )
}

# Compensación entre los sujetos pasivos de una unidad familiar de Navarra (art. 73.2 TR IRPF
# Navarra): las bases liquidables generales negativas de unos se restan de las positivas de los
# otros, por orden de cuantía, de mayor a menor. Devuelve las bases ya compensadas (>= 0); lo
# que no se puede compensar queda para ejercicios siguientes (no se modela).
compensar_bases_negativas_navarra <- function(blg) {
  negativo <- -sum(pmin(0, blg))
  out <- pmax(0, blg)
  for (i in order(-out)) {
    if (negativo <= 0) break
    q <- min(out[i], negativo)
    out[i] <- out[i] - q; negativo <- negativo - q
  }
  out
}

# Reducción por aportaciones a previsión social en el País Vasco (arts. 70 a 72 de las NF del
# IRPF), por persona: aportaciones propias hasta `limite_individual_no_empleo` (5.000 €),
# contribuciones empresariales (sistemas de empleo) hasta `limite_individual_empleo` (8.000 €)
# y las dos juntas hasta `limite_conjunto` (12.000 € en 2025; 10.000 € desde 2026). Sin
# límite porcentual sobre los rendimientos.
reduccion_prevision_pv <- function(por_persona, rs) {
  if (is.null(rs)) return(0)
  tot <- 0
  for (x in por_persona %||% list())
    tot <- tot + min(min(x$individual, rs$limite_individual_no_empleo %||% Inf) +
                       min(x$empresarial, rs$limite_individual_empleo %||% Inf),
                     rs$limite_conjunto %||% Inf)
  tot
}

# Reducción por aportaciones a previsión social en Navarra (art. 55.1.7.º TR IRPF Navarra),
# por partícipe: el menor de (a') el 30 % de sus rendimientos netos del trabajo y de
# actividades (50 % desde los 51 años) y (b') 1.500 € más hasta 8.500 € de contribuciones
# empresariales.
reduccion_prevision_navarra <- function(por_persona, rs) {
  if (is.null(rs) || is.null(rs$limite_general_abs)) return(0)
  tot <- 0
  for (x in por_persona %||% list()) {
    pct <- if ((x$edad %||% 0) > (rs$edad_porcentaje_incrementado %||% Inf)) rs$limite_pct_rend_incrementado else rs$limite_pct_rend
    lim <- min(pct * x$base_limite, rs$limite_general_abs + min(rs$incremento_contribucion_empresarial, x$empresarial))
    tot <- tot + min(x$individual + x$empresarial, lim)
  }
  tot
}

# Porcentaje de incremento del mínimo por descendientes de Navarra según las rentas del sujeto
# pasivo (art. 62.9.b.b´.2.º): 40 % hasta 20.000 €; entre 20.000 y 30.000 €, 40 − 50 × exceso /
# 20.000 (redondeado a dos decimales); nada por encima de 30.000 €.
incremento_descendientes_navarra <- function(rentas, cfg) {
  if (is.null(cfg) || rentas > cfg$umbral_final) return(0)
  if (rentas <= cfg$umbral_pleno) return(cfg$porcentaje_maximo)
  red2(cfg$porcentaje_maximo - cfg$coeficiente * (rentas - cfg$umbral_pleno) / cfg$umbral_pleno)
}

# Importe por tramos lineales {hasta, base, coef, desde}: el del primer tramo cuyo `hasta` no
# se supera; por encima del último, cero. Incremento del mínimo personal de Navarra desde 2026
# (art. 62.9.a) c´) a e´) TR IRPF Navarra, LF 17/2025).
importe_por_tramos <- function(x, tramos) {
  for (tr in tramos)
    if (is.infinite(tr$hasta) || x <= tr$hasta)
      return(max(0, tr$base - (tr$coef %||% 0) * (x - (tr$desde %||% 0))))
  0
}
