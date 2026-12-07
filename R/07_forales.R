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
  # en conjunta, sujetos pasivos: los cónyuges y los hijos de la unidad familiar (art. 71: menores
  # de edad o con curatela representativa); los hijos mayores declaran por su cuenta
  personas <- if (modo == "conjunta") c(declarantes(hogar), hijos_unidad_familiar_navarra(hogar, J))
  else Filter(function(m) m$id == declarante_id, hogar$miembros)

  rentas <- agregar_rentas(personas, P, regimen)
  # Bases liquidables de cada sujeto pasivo (art. 73.1): previsión social (art. 55.1.7.º) y,
  # después, pensiones compensatorias, cada uno sobre su propia base imponible general.
  bases <- lapply(personas, function(p) {
    r <- agregar_rentas(list(p), P, regimen)
    big <- r$base_imponible_general
    # rendimientos del cónyuge, para las aportaciones a su favor (art. 55.1.9.º)
    cy <- Filter(function(m) m$id != p$id, declarantes(hogar))
    rc <- if (length(cy) && p$id %in% vapply(declarantes(hogar), function(m) m$id, ""))
      agregar_rentas(list(cy[[1]]), P, regimen)$rend_trabajo_actividades else Inf
    ps <- min(reduccion_prevision_navarra(r$prevision_por_persona, J$reduccion_prevision_social, rc), max(0, big))
    pc <- min(r$pensiones_compensatorias, max(0, big - ps))
    list(id = p$id, blg = big - ps - pc, bla = r$base_imponible_ahorro, ps = ps, pc = pc,
         anualidad = anualidad_alimentos_navarra(p, J$anualidades_alimentos_hijos))
  })
  red_ps_nv <- sum(vapply(bases, function(b) b$ps, numeric(1)))
  red_pc_nv <- sum(vapply(bases, function(b) b$pc, numeric(1)))
  blg_i <- compensar_bases_negativas_navarra(vapply(bases, function(b) b$blg, numeric(1)))
  bla_i <- vapply(bases, function(b) b$bla, numeric(1))
  blg <- sum(blg_i)
  bla <- sum(bla_i)

  # Tarifa y tipo del ahorro aplicados por separado a cada sujeto pasivo; la cuota íntegra de
  # la unidad familiar es la suma de las cuotas individuales (art. 73.3).
  # Anualidades por alimentos a los hijos (art. 59.3): si son menores que la base liquidable
  # general, la escala se aplica por separado a las anualidades y al resto de la base.
  escala_general_nv <- function(b, a) {
    esc <- J$escala_general_foral$tramos
    if (a > 0 && a < b) aplicar_escala(a, esc) + aplicar_escala(b - a, esc) else aplicar_escala(b, esc)
  }
  cuota_ind <- vapply(seq_along(personas), function(i)
    escala_general_nv(blg_i[i], bases[[i]]$anualidad) + aplicar_escala(bla_i[i], J$escala_ahorro_foral$tramos),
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
    if (modo == "conjunta" && monoparental_navarra(hogar, J))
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
      imp <- imp + incremento_menor_navarra(d, dd, P$meta$ejercicio)
      disc <- 0
      if (identical(d$discapacidad, "33_64")) disc <- dd$incremento_discapacidad_33_64 %||% 0
      if (identical(d$discapacidad, "65_mas")) disc <- dd$incremento_discapacidad_65_mas %||% 0
      # custodia compartida (el hijo convive menos de medio año con el sujeto pasivo): se prorratea
      # con el otro progenitor (art. 62.9; manual, pág. 228)
      fc <- if ((d$convivencia_meses %||% 12) < 6) mf$prorrateo_custodia_compartida %||% 0.5 else 1
      ded_fam <- ded_fam + (imp * prorr_nv * factor_inc + disc * prorr_nv) * fc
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

  # Unidad familiar (art. 71): los cónyuges o la pareja estable y los hijos de la unidad. Sus
  # rentas (base imponible de cada miembro; el motor no modela las exentas) son las que miden los
  # límites «de la unidad familiar» de los arts. 68 y 68 quinquies, también en individual.
  hijos_uf <- hijos_unidad_familiar_navarra(hogar, J)
  en_uf <- length(declarantes(hogar)) > 1 || length(hijos_uf) > 0
  rentas_uf <- sum(vapply(c(declarantes(hogar), hijos_uf), rentas_sp, numeric(1)))

  # Emancipación (art. 68 quinquies.A, cuota diferencial): solo quien ha pedido el abono
  # anticipado (EmanciPA), de 23 a 34 años en 2025 (35 desde 2026), con un alquiler de hasta
  # 700 €/mes y rentas de 3.000 € a 22.000 € (33.000 € las de toda la unidad familiar): el 50 %
  # del alquiler con un máximo de 280 €/mes. Con varios titulares del contrato, el 50 % de la
  # renta, o el límite del C.7 (250 € en 2025, 280 € desde 2026), se divide entre todos ellos.
  # Las rentas son la parte general de la base imponible (A.3 y C.2) del ejercicio cuyo plazo de
  # declaración había acabado al pedir el abono: `rentas_referencia_emancipa` de cada miembro, o,
  # si no se da, la del propio ejercicio. Los requisitos del C.3 (otra vivienda, ahorro, bienes,
  # parentesco con el arrendador) los comprueba el departamento de vivienda al conceder el abono:
  # van en `cobra_emancipa`.
  de <- J$deduccion_emancipacion; ded_eman <- 0; con_eman <- character()
  alq_vivienda <- sum(vapply(declarantes(hogar), function(p) p$alquiler_vivienda_pagos %||% 0, numeric(1)))
  rentas_eman <- function(q) q$rentas_referencia_emancipa %||% agregar_rentas(list(q), P, regimen)$base_imponible_general
  if (!is.null(de)) for (p in contribs_nv) {
    pagos <- p$alquiler_vivienda_pagos %||% 0
    if (!isTRUE(p$cobra_emancipa) || pagos <= 0) next
    e <- p$edad %||% 0
    mes <- p$alquiler_mensual %||% (alq_vivienda / 12)
    titulares <- p$titulares_alquiler %||%
      max(1, sum(vapply(declarantes(hogar), function(q) (q$alquiler_vivienda_pagos %||% 0) > 0, logical(1))))
    rp <- rentas_eman(p)
    rentas_ok <- rp >= (de$rentas_min %||% 0) &&
      (if (en_uf) sum(vapply(c(declarantes(hogar), hijos_uf), rentas_eman, numeric(1))) <= de$rentas_max_unidad_familiar
       else rp <= de$rentas_max_individual)
    if (e < de$edad_min || e > de$edad_max || mes > (de$alquiler_maximo_mensual %||% Inf) || !rentas_ok) next
    lim_mes <- if (titulares > 1) de$limite_mensual_reparto %||% de$limite_mensual_vivienda else de$limite_mensual_vivienda
    ded_eman <- ded_eman + 12 * min(de$porcentaje * mes, lim_mes) / titulares
    con_eman <- c(con_eman, p$id)
  }

  # Alquiler (art. 62.2, cuota), por sujeto pasivo: 15 % con el máximo de 1.500 €, o 20 % y
  # 1.600 € si tiene menos de 30 años o forma parte de una unidad monoparental; rentas de hasta
  # 30.000 € y alquiler de más del 10 % de ellas. En conjunta, 60.000 € y el 10 % sobre las rentas
  # de la unidad familiar (art. 75.1.ª; manual, págs. 42 y 233). Quien cobra la emancipación no
  # la aplica (en conjunta, el otro cónyuge sí).
  da <- J$deduccion_alquiler_vivienda; ded_alq <- 0
  alq <- sum(vapply(contribs_nv, function(p) p$alquiler_vivienda_pagos %||% 0, numeric(1)))
  if (alq > 0 && !is.null(da)) {
    rentas_max <- if (modo == "conjunta") da$rentas_max_conjunta %||% da$rentas_max else da$rentas_max
    if (bit <= rentas_max && alq > da$umbral_esfuerzo * bit) for (p in contribs_nv) {
      pagos <- p$alquiler_vivienda_pagos %||% 0
      if (pagos <= 0 || p$id %in% con_eman) next
      joven <- (p$edad %||% 99) < da$joven_o_monoparental$edad_max || monoparental_navarra(hogar, J)
      cfg <- if (joven) da$joven_o_monoparental else da$general
      ded_alq <- ded_alq + min(pagos * cfg$porcentaje, cfg$limite)
    }
    ded_alq <- min(ded_alq, cuota_disponible)
  }

  # Pensiones de jubilación (art. 68.B, cuota diferencial): la diferencia hasta 14.490 € (15.400 €
  # en 2026). Sin complemento a mínimos (B.2), la pensión tiene que superar la mínima. El límite
  # de rentas es el de la unidad familiar (28.980 €) si el pensionista forma parte de una, medido
  # con las rentas de todos sus miembros también en individual; si no, 21.619,59 € (en 2025, no
  # para la pensión con complemento a mínimos, B.1). Lo que lo supera reduce la deducción.
  # Normas comunes y cálculo en `deduccion_pension_navarra`.
  dias_ej <- dias_ejercicio(P$meta$ejercicio)
  obligado_pat <- function(p) if (en_uf)
    any(vapply(c(declarantes(hogar), hijos_uf), function(q) isTRUE(q$obligado_patrimonio), logical(1)))
    else isTRUE(p$obligado_patrimonio)
  dp <- J$deduccion_pension_jubilacion; ded_pen <- 0
  if (!is.null(dp)) for (p in contribs_nv) {
    if (!isTRUE(p$trabajo$pension_jubilacion)) next
    minima <- if (isTRUE(p$pension_sovi)) 0 else pension_minima_navarra(p, length(declarantes(hogar)) > 1, dp$minimas)
    ded_pen <- ded_pen + deduccion_pension_navarra(p, dp, minima, dias_ej, en_uf,
                                                   if (en_uf) rentas_uf else rentas_sp(p), obligado_pat(p), TRUE)
  }

  # Pensiones de viudedad (art. 68.A, cuota diferencial): la diferencia hasta 14.490 € (15.400 €
  # desde 2026). Con complemento a mínimos (A.1), sin límite de rentas en 2025; sin él (A.2), la
  # pensión tiene que superar la mínima de su clase, y el SOVI (A.3) no la exige; en los dos,
  # límite de 21.619,59 € (28.980 € las rentas de la unidad familiar), contando la deducción.
  dpv <- J$deduccion_pension_viudedad; ded_viu <- 0
  if (!is.null(dpv)) for (p in contribs_nv) {
    if (!isTRUE(p$trabajo$pension_viudedad)) next
    minima <- if (isTRUE(p$pension_sovi)) 0 else pension_minima_viudedad_navarra(p, dpv$minimas)
    ded_viu <- ded_viu + deduccion_pension_navarra(p, dpv, minima, dias_ej, en_uf,
                                                   if (en_uf) rentas_uf else rentas_sp(p), obligado_pat(p), FALSE)
  }

  # Prestación por nacimiento y cuidado de menor (art. 68 quater, cuota diferencial): 25 % con
  # rentas de hasta 30.000 €; por encima, 25 − 10 × (rentas − 30.000) / 30.000 puntos. La
  # prestación tributa como trabajo y va también en el sueldo. El tope de la base (68 quater.4: la
  # prestación máxima de la Seguridad Social por hijo) no se modela: una prestación de la
  # Seguridad Social no puede superarlo; solo importaría en las de mutualidades alternativas.
  dn <- J$deduccion_nacimiento_cuidado; ded_nac <- 0
  if (!is.null(dn)) for (p in contribs_nv) {
    pr <- p$prestacion_nacimiento %||% 0
    if (pr <= 0) next
    pct <- red2(max(0, dn$porcentaje - dn$coeficiente * max(0, rentas_sp(p) - dn$umbral) / dn$umbral))
    ded_nac <- ded_nac + pr * pct / 100
  }

  # Donaciones (art. 62.4 y DFL 2/2023, art. 16): 25 % de lo donado; la base no pasa del 25 % de
  # la base liquidable del ámbito (art. 64.1; en conjunta, la de toda la unidad, art. 75.2.ª)
  # Vivienda habitual adquirida antes de 2013 (DT 15.ª y art. 62.1.a y g a 31-12-2012): 15 %,
  # 18 % con dos o más hijos en la unidad familiar, 30 % para familias numerosas o monoparentales
  # acreditadas; base hasta 7.000 € (15.000 € en conjunta). Pagos del ámbito.
  # Límite para el conjunto de los periodos impositivos (art. 62.1.c y 75.2.ª, redacción a
  # 31-12-2017): las bases ya deducidas en años anteriores (`vivienda_bases_previas` de cada sujeto
  # pasivo) y las de este año no pueden pasar de 120.000 € (240.000 € la unidad familiar en
  # conjunta). Vale para los dos regímenes transitorios a la vez.
  dv <- J$deduccion_vivienda_transitoria; ded_viv <- 0
  sps_viv <- if (modo == "conjunta") declarantes(hogar) else contribs_nv
  lim_total_viv <- if (modo == "conjunta") dv$limite_bases_total_conjunta else dv$limite_bases_total_individual
  hueco_viv <- max(0, (lim_total_viv %||% Inf) -
                     sum(vapply(sps_viv, function(p) p$vivienda_bases_previas %||% 0, numeric(1))))
  viv <- min(hueco_viv, sum(vapply(personas, function(p) p$vivienda_transitoria_pagos %||% 0, numeric(1))))
  if (viv > 0 && !is.null(dv$porcentaje_general)) {
    # hijos de la unidad familiar (art. 71): los menores de edad
    hijos_uf <- length(Filter(function(d) (d$edad %||% 99) < 18, descendientes(hogar)))
    pct <- if (!identical(hogar$familia_numerosa %||% "no", "no") || !identical(hogar$titulo_monoparental %||% "no", "no"))
             dv$porcentaje_familia_numerosa
           else if (hijos_uf >= dv$hijos_minimos) dv$porcentaje_dos_hijos else dv$porcentaje_general
    base_max <- if (modo == "conjunta") dv$base_maxima_conjunta else dv$base_maxima_individual
    ded_viv <- min(min(viv, base_max) * pct, max(0, cuota_disponible - ded_alq))
  }

  # Vivienda comprada de 2013 a 2017 (DT 17.ª y 24.ª): los mismos porcentajes y la misma base
  # máxima que la DT 15.ª (compartida con ella), solo si la «suma de bases» (bases imponibles
  # general y del ahorro menos las pensiones compensatorias) es INFERIOR al límite, que depende
  # de los descendientes y sube por cada sujeto pasivo o descendiente con discapacidad.
  di <- J$deduccion_vivienda_intermedia; ded_vii <- 0
  vii <- sum(vapply(personas, function(p) p$vivienda_intermedia_pagos %||% 0, numeric(1)))
  if (vii > 0 && !is.null(di) && !is.null(dv$porcentaje_general)) {
    hijos_uf_v <- length(Filter(function(d) (d$edad %||% 99) < 18, descendientes(hogar)))
    fn_mono <- !identical(hogar$familia_numerosa %||% "no", "no") || !identical(hogar$titulo_monoparental %||% "no", "no")
    pct_v <- if (fn_mono) dv$porcentaje_familia_numerosa
             else if (hijos_uf_v >= dv$hijos_minimos) dv$porcentaje_dos_hijos else dv$porcentaje_general
    base_max_v <- if (modo == "conjunta") dv$base_maxima_conjunta else dv$base_maxima_individual
    lim_desc <- (mf$limite_rentas_familiar %||% 8000)
    desc_v <- Filter(function(d) (d$rentas_propias %||% 0) <= lim_desc &&
                       ((d$edad %||% 0) < (mf$edad_maxima_descendiente %||% 30) || !identical(d$discapacidad %||% "no", "no")),
                     descendientes(hogar))
    tabla <- if (modo == "conjunta") di$limite_conjunta else di$limite_individual
    limite <- if (fn_mono || length(desc_v) >= 3) tabla$tres_o_numerosa
              else if (length(desc_v) >= 1) tabla$uno_dos_descendientes else tabla$general
    sps_v <- if (modo == "conjunta") declarantes(hogar) else contribs_nv
    for (p in sps_v) limite <- limite + (di$incremento_sujeto[[p$discapacidad %||% "no"]] %||% 0)
    inc_d <- if (modo == "conjunta") di$incremento_descendiente$conjunta else di$incremento_descendiente$individual
    for (d in desc_v) limite <- limite + (inc_d[[d$discapacidad %||% "no"]] %||% 0)
    suma_bases <- sum(vapply(seq_along(bases), function(i) blg_i[i] + bases[[i]]$ps + bla_i[i], numeric(1)))
    if (suma_bases < limite) {
      base_rest <- max(0, min(base_max_v, hueco_viv) - min(viv, base_max_v))
      ded_vii <- min(min(vii, base_rest) * pct_v, max(0, cuota_disponible - ded_alq - ded_viv))
    }
  }
  ded_viv15 <- ded_viv
  ded_viv <- ded_viv + ded_vii

  # Cuidado de familiares (art. 62.9.c): 75 % de las cuotas de empleador pagadas a la Seguridad
  # Social por la persona empleada del hogar que cuida de un hijo menor de 16 años, de un
  # ascendiente o persona con discapacidad por los que se aplica el mínimo familiar, o del propio
  # sujeto pasivo con 65 años o más o una discapacidad del 65 % o más. Sin tope ni límite de
  # rentas. En pareja, la mitad cada uno; si solo uno cumple las condiciones, el total (manual,
  # pág. 231). No modelados: suegros, hermanos o tíos convivientes.
  dc <- J$deduccion_cuidado_familiares; ded_cui <- 0
  pagado_cui <- sum(vapply(declarantes(hogar), function(p) p$cuotas_empleada_hogar %||% 0, numeric(1)))
  if (pagado_cui > 0 && !is.null(dc$porcentaje)) {
    comun_cui <- any(vapply(descendientes(hogar), function(d) (d$edad %||% 99) < dc$edad_hijo_max, logical(1))) ||
      any(vapply(ascendientes(hogar), function(a) (a$rentas_propias %||% 0) <= (mf$limite_rentas_familiar %||% 8000) &&
                   ((a$edad %||% 0) >= 65 || !identical(a$discapacidad %||% "no", "no")), logical(1)))
    cumple_cui <- function(p) comun_cui || (p$edad %||% 0) >= dc$edad_propia || identical(p$discapacidad, dc$discapacidad_propia)
    n_cui <- sum(vapply(declarantes(hogar), cumple_cui, logical(1)))
    if (n_cui > 0) for (p in contribs_nv)
      if (cumple_cui(p)) ded_cui <- ded_cui + dc$porcentaje * pagado_cui / n_cui
    ded_cui <- min(ded_cui, max(0, cuota_disponible - ded_alq - ded_viv))
  }

  # Deducciones cuyas bases comparten el límite del 25 % de la base liquidable (art. 64.1; en
  # conjunta, la suma de las de todos los miembros, art. 75.2.ª): donaciones (62.4), cuotas
  # sindicales (62.6, solo con rendimientos del trabajo) y cuotas y aportaciones a partidos
  # (62.8), con 600 € de base máxima por sujeto pasivo. La norma no fija el orden: se llenan
  # primero las de mayor porcentaje (el más favorable; orden provisional).
  b25 <- list()
  add25 <- function(clave, base, pct) if (base > 0 && !is.null(pct)) b25[[length(b25) + 1]] <<- list(clave = clave, base = base, pct = pct)
  dd <- J$deduccion_donativos
  add25("donativos", sum(vapply(personas, function(p) p$donativos %||% 0, numeric(1))), dd$porcentaje)
  ds <- J$deduccion_cuotas_sindicales
  if (!is.null(ds)) add25("cuotas_sindicales", sum(vapply(personas, function(p)
    if ((p$trabajo$dinerarias %||% 0) > 0) min(p$cuotas_sindicales %||% 0, ds$base_maxima) else 0, numeric(1))), ds$porcentaje)
  dpp <- J$deduccion_partidos
  if (!is.null(dpp)) add25("partidos", sum(vapply(personas, function(p) min(p$cuotas_partidos %||% 0, dpp$base_maxima), numeric(1))), dpp$porcentaje)
  # Mecenazgo social, medioambiental, deportivo y cultural (DFL 2/2023): 80 % de los primeros
  # 250 € y 40 % del resto (el motor trata lo donado como un solo tipo de mecenazgo)
  dm <- J$deduccion_mecenazgo
  if (!is.null(dm)) {
    mec <- vapply(personas, function(p) p$mecenazgo_navarra %||% 0, numeric(1))
    add25("mecenazgo", sum(pmin(mec, dm$primer_tramo)), dm$pct_primer_tramo)
    add25("mecenazgo", sum(pmax(0, mec - dm$primer_tramo)), dm$pct_resto)
  }
  # Renovables (62.12), vehículos eléctricos o híbridos enchufables nuevos (62.13) y puntos de
  # recarga (62.14), por sujeto pasivo; las subvenciones exentas se restan de la base (en los
  # vehículos, después del tope de su categoría)
  dr <- J$deduccion_renovables; dv13 <- J$deduccion_vehiculo; dk <- J$deduccion_recarga
  for (p in personas) {
    inv <- max(0, (p$inversion_renovables %||% 0) - (p$ayuda_renovables %||% 0))
    if (!is.null(dr) && inv > 0)
      add25("renovables", inv, min(dr$maximo, dr$base + sum(vapply(as.character(unlist(p$tipo_renovables)),
                                                                  function(t) dr$incrementos[[t]] %||% 0, numeric(1)))))
    precio <- p$compra_vehiculo_electrico %||% 0
    if (!is.null(dv13) && precio > 0) {
      bv <- max(0, min(precio, dv13$bases[[p$categoria_vehiculo %||% "m1_n1"]]) - (p$ayuda_vehiculo %||% 0))
      bajas <- if (en_uf) rentas_uf <= dv13$rentas_unidad else rentas_sp(p) <= dv13$rentas_individual
      pv <- if (isTRUE(p$vehiculo_hibrido)) (if (bajas) dv13$hibrido_rentas else dv13$hibrido)
            else if (bajas) dv13$electrico_rentas else dv13$electrico
      add25("vehiculo", bv, pv)
    }
    rec <- p$instalacion_recarga %||% 0
    if (!is.null(dk) && rec > 0) {
      kw <- p$potencia_recarga %||% 0
      pk <- if (kw > dk$kw_alta) dk$alta else if (kw >= dk$kw_media) dk$media else dk$general
      tope <- if (kw <= dk$kw_alta) dk$base_normal else if (kw <= dk$kw_50) dk$base_hasta_50kw else dk$base_mas_50kw
      add25("recarga", min(rec, tope), pk)
    }
  }
  ded25 <- list()
  if (length(b25)) {
    cupo <- (J$limite_conjunto_bases_25$porcentaje_base_liquidable %||% dd$limite_base_liquidable_pct) * (blg + bla)
    resto_cuota <- max(0, cuota_disponible - ded_alq - ded_viv - ded_cui)
    for (x in b25[order(-vapply(b25, function(x) x$pct, numeric(1)))]) {
      b <- min(x$base, max(0, cupo)); cupo <- cupo - b
      d <- min(b * x$pct, resto_cuota); resto_cuota <- resto_cuota - d
      ded25[[x$clave]] <- (ded25[[x$clave]] %||% 0) + d
    }
  }
  ded_25 <- sum(vapply(ded25, identity, numeric(1)))

  cuota_liquida <- max(0, cuota_disponible - ded_alq - ded_viv - ded_cui - ded_25)
  # Eficiencia energética del edificio (DA 65.ª, apdo. 3, en 2025): 60 % de lo pagado por obras de
  # mejora en el edificio residencial, por contribuyente: lo pagado en el año más lo que quedó sin
  # deducir de años anteriores por pasar de la base anual (`eficiencia_energetica_pendiente`),
  # hasta 5.000 €, menos las subvenciones exentas (`ayuda_eficiencia_energetica`, art. 64.4), y sin
  # que la base acumulada pase de 15.000 € (`eficiencia_energetica_base_previa`: bases deducidas en
  # años anteriores). Es de las «otras deducciones» que se restan de la cuota líquida con el mínimo
  # de cero (manual, pág. 292): no se devuelve.
  de65 <- J$deduccion_eficiencia_edificio; ded_efi <- 0
  if (!is.null(de65$porcentaje)) {
    base_efi <- sum(vapply(personas, function(p) {
      pagado <- (p$eficiencia_energetica_pagos %||% 0) + (p$eficiencia_energetica_pendiente %||% 0)
      if (pagado <= 0) return(0)
      b <- max(0, min(pagado, de65$base_maxima_anual) - (p$ayuda_eficiencia_energetica %||% 0))
      min(b, max(0, (de65$base_maxima_acumulada %||% Inf) - (p$eficiencia_energetica_base_previa %||% 0)))
    }, numeric(1)))
    ded_efi <- min(base_efi * de65$porcentaje, cuota_liquida)
    cuota_liquida <- cuota_liquida - ded_efi
  }
  ded_cd <- ded_eman + ded_pen + ded_viu + ded_nac
  cuota_diferencial <- cuota_liquida - rentas$retenciones - ded_cd
  tme <- if (bit > 0) cuota_liquida / bit else 0
  det_cd <- list()
  if (ded_eman > 0) det_cd$emancipacion <- red2(ded_eman)
  if (ded_pen > 0) det_cd$pension_jubilacion <- red2(ded_pen)
  if (ded_viu > 0) det_cd$pension_viudedad <- red2(ded_viu)
  if (ded_nac > 0) det_cd$nacimiento_cuidado <- red2(ded_nac)
  det_aut <- list(minimo_personal = red2(ded_min), minimo_familiar = red2(ded_fam), trabajo = red2(ded_trabajo))
  if (ded_alq > 0) det_aut$alquiler_vivienda <- red2(ded_alq)
  if (ded_viv15 > 0) det_aut$vivienda_transitoria <- red2(ded_viv15)
  if (ded_vii > 0) det_aut$vivienda_intermedia <- red2(ded_vii)
  if (ded_cui > 0) det_aut$cuidado_familiares <- red2(ded_cui)
  for (k in names(ded25)) if (ded25[[k]] > 0) det_aut[[k]] <- red2(ded25[[k]])
  if (ded_efi > 0) det_aut$eficiencia_edificio <- red2(ded_efi)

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
    deducciones_autonomicas = list(total = red2(ded_min + ded_fam + ded_trabajo + ded_alq + ded_viv + ded_cui + ded_25 + ded_efi),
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
# Además (redacción vigente en 2025):
# - el incremento de 8.500 € admite las aportaciones del trabajador al MISMO instrumento hasta el
#   cuadro de la letra b´).1.º (2,5 × contribución hasta 500 €; 1.250 + 0,25 × exceso hasta
#   1.500 €; 1 × contribución por encima; coeficiente 1 con más de 60.000 € íntegros del trabajo)
#   y las de autónomos a planes sectoriales o simplificados hasta 4.250 € (b´).2.º), con 8.500 €
#   entre los dos; 4.250 € si son seguros colectivos solo de socios;
# - los excesos de los cinco años anteriores (8.º) cuentan como aportaciones del año;
# - límite propio de 5.000 € para seguros colectivos de dependencia pagados por la empresa (7.º b);
# - aportaciones a favor del cónyuge con rendimientos netos del trabajo y de actividades por debajo
#   de 8.500 €: hasta 1.000 € (9.º). `rend_conyuge`: los de ese cónyuge (Inf si no hay).
cuadro_aportacion_trabajador_navarra <- function(emp, integro, cq) {
  if (is.null(cq)) return(0)
  if (integro > cq$integro_coef_1) return(emp)
  if (emp <= cq$tramo1_hasta) return(emp * cq$coef1)
  if (emp <= cq$tramo2_hasta) return(cq$base2 + cq$coef2 * (emp - cq$tramo1_hasta))
  emp * cq$coef3
}
reduccion_prevision_navarra <- function(por_persona, rs, rend_conyuge = Inf) {
  if (is.null(rs) || is.null(rs$limite_general_abs)) return(0)
  tot <- 0
  for (x in por_persona %||% list()) {
    ps <- x$ps %||% list()
    pct <- if ((x$edad %||% 0) > (rs$edad_porcentaje_incrementado %||% Inf)) rs$limite_pct_rend_incrementado else rs$limite_pct_rend
    trab <- min(ps$aportacion_trabajador_empleo %||% 0,
                cuadro_aportacion_trabajador_navarra(x$empresarial, x$integro_trabajo %||% 0, rs$cuadro_aportacion_trabajador))
    aut <- min(ps$aportacion_autonomo_empleo %||% 0, rs$incremento_autonomos %||% 0)
    tope_inc <- if (isTRUE(ps$seguro_colectivo_solo_socios)) rs$incremento_solo_socios %||% rs$incremento_contribucion_empresarial
                else rs$incremento_contribucion_empresarial
    inc <- min(tope_inc, x$empresarial + trab + aut)
    lim <- min(pct * x$base_limite, rs$limite_general_abs + inc)
    tot <- tot + min(x$individual + (ps$excesos_anteriores %||% 0) + x$empresarial, lim)
    tot <- tot + min(ps$seguro_dependencia_empresa %||% 0, rs$incremento_seguros_dependencia %||% 0)
    if (rend_conyuge < (rs$rentas_conyuge_maximas %||% -Inf))
      tot <- tot + min(ps$aportacion_conyuge %||% 0, rs$limite_aportacion_conyuge %||% 0)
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

# Hijos de la unidad familiar de Navarra (art. 71 TR IRPF Navarra): los menores de edad y los
# mayores con la patria potestad prorrogada o rehabilitada (curatela representativa).
hijos_unidad_familiar_navarra <- function(hogar, J) {
  edad <- J$tributacion_conjunta$mayoria_edad %||% 18
  Filter(function(d) (d$edad %||% 99) < edad || isTRUE(d$curatela_representativa), descendientes(hogar))
}

# Unidad monoparental de Navarra (arts. 62.2, 71.1.c y 75.4.ª): el padre o la madre sin pareja con
# hijos de la unidad familiar que conviven con él (sin custodia compartida).
monoparental_navarra <- function(hogar, J) {
  if (!identical(hogar$tipo_unidad_familiar, "monoparental") || length(declarantes(hogar)) > 1) return(FALSE)
  hijos <- hijos_unidad_familiar_navarra(hogar, J)
  length(hijos) > 0 && all(vapply(hijos, function(d) (d$convivencia_meses %||% 12) >= 6, logical(1)))
}

# Incremento del mínimo por descendientes menores (art. 62.9.b): 644 € los menores de 3 años; en
# la adopción, el año de la inscripción y los dos siguientes, sea cual sea la edad (1.170 € si es
# internacional).
incremento_menor_navarra <- function(d, dd, ejercicio) {
  if (!is.null(d$anio_adopcion)) {
    k <- as.integer(ejercicio) - as.integer(d$anio_adopcion)
    if (k < 0 || k >= (dd$adopcion_anios %||% 3)) return(0)
    return(if (isTRUE(d$adopcion_internacional)) dd$incremento_adopcion_internacional %||% 0 else dd$incremento_menor_3_anios %||% 0)
  }
  if ((d$edad %||% 99) < 3) dd$incremento_menor_3_anios %||% 0 else 0
}

# Anualidades por alimentos a los hijos de Navarra (art. 59.3): hasta 6.000 € por hijo (8.000 €
# con discapacidad del 33 % o más). Sin el número de hijos, se toma uno.
anualidad_alimentos_navarra <- function(p, cfg) {
  a <- p$reducciones$anualidades_alimentos_hijos %||% 0
  if (a <= 0 || is.null(cfg)) return(0)
  n <- p$hijos_con_anualidad %||% 1
  nd <- min(n, p$hijos_con_anualidad_discapacidad %||% 0)
  min(a, cfg$limite_por_hijo * (n - nd) + cfg$limite_hijo_discapacidad * nd)
}

# Cuantía mínima de la clase de pensión de jubilación (art. 68.B): con 65 años o más, o menos;
# sin cónyuge, con cónyuge no a cargo o con cónyuge a cargo (`pension_conyuge_a_cargo`).
pension_minima_navarra <- function(p, con_conyuge, m) {
  if (is.null(m)) return(0)
  may <- (p$edad %||% 0) >= 65
  if (isTRUE(p$pension_conyuge_a_cargo))
    return((if (may) m$jubilacion_65_conyuge_cargo else m$jubilacion_menor_65_conyuge_cargo) %||% Inf)
  if (may) (if (con_conyuge) m$jubilacion_65_conyuge_no_cargo else m$jubilacion_65)
  else (if (con_conyuge) m$jubilacion_menor_65_conyuge_no_cargo else m$jubilacion_menor_65)
}

# Cuantía mínima de la clase de pensión de viudedad (art. 68.A): con cargas familiares
# (`pension_cargas_familiares`), con 65 años o más o discapacidad del 65 % o más, de 60 a 64 o
# menos de 60.
pension_minima_viudedad_navarra <- function(p, m) {
  if (is.null(m)) return(0)
  e <- p$edad %||% 0
  if (isTRUE(p$pension_cargas_familiares)) return(m$viudedad_cargas_familiares %||% Inf)
  if (e >= 65 || identical(p$discapacidad, "65_mas")) m$viudedad_65 else if (e >= 60) m$viudedad_60_64 else m$viudedad_menor_60
}

# Días del ejercicio (366 en los bisiestos).
dias_ejercicio <- function(ejercicio) {
  a <- as.integer(ejercicio)
  if ((a %% 4 == 0 && a %% 100 != 0) || a %% 400 == 0) 366 else 365
}

# Deducción por pensión de viudedad o de jubilación de Navarra (art. 68.A y B; desde 2026, con las
# normas generales del 68.C) para el sujeto pasivo `p`. `pen` es lo cobrado en el año por todas sus
# pensiones (la concurrente se suma), con el complemento por maternidad o de brecha de género.
#   - con complemento a mínimos (A.1, B.1): la diferencia entre el umbral y la cuantía mínima de su
#     clase (o la suma de las pensiones, si es mayor);
#   - sin complemento (A.2, B.2): solo si la pensión supera la mínima de su clase; SOVI (A.3, B.3):
#     sin ese requisito. En los dos, la diferencia entre el umbral y la pensión.
#   - Pensión de parte del año (`pension_dias`): se eleva al año y la deducción se prorratea por los
#     días con derecho a cobrarla; los días con renta garantizada o ingreso mínimo vital
#     (`dias_renta_garantizada`, que se suponen dentro de esos días) no dan deducción.
#   - Límite de rentas: las del sujeto pasivo (o, si forma parte de una unidad familiar, las de toda
#     ella), con la pensión y la propia deducción, no pueden pasar del límite; el exceso reduce la
#     deducción. Con él, el requisito de que nadie esté obligado a declarar por el Impuesto sobre el
#     Patrimonio (`obligado_patrimonio`). En 2025 no se aplican al A.1, y al B.1 solo en unidad
#     familiar; desde 2026, a todos (`limites_en_todos_los_casos`).
deduccion_pension_navarra <- function(p, cfg, minima, dias_ej, en_uf, rentas_lim, obligado_pat, limite_b1) {
  pen <- p$trabajo$dinerarias %||% 0
  dias <- min(dias_ej, p$pension_dias %||% dias_ej)
  if (pen <= 0 || dias <= 0) return(0)
  pen_anual <- pen * dias_ej / dias
  comp <- isTRUE(p$pension_complemento_minimos); sovi <- isTRUE(p$pension_sovi)
  base <- if (comp) max(pen_anual, minima) else pen_anual
  if (!comp && !sovi && pen_anual <= minima) return(0)
  if (base >= cfg$umbral) return(0)
  dias_rg <- min(dias, p$dias_renta_garantizada %||% 0)
  d <- (cfg$umbral - base) * (dias - dias_rg) / dias_ej
  con_limite <- isTRUE(cfg$limites_en_todos_los_casos) || !comp || (limite_b1 && en_uf)
  if (!con_limite) return(d)
  if (obligado_pat) return(0)
  lim <- if (en_uf) cfg$rentas_max_unidad_familiar else cfg$rentas_max_individual
  max(0, d - max(0, rentas_lim + d - lim))
}
