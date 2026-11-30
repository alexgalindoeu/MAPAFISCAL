# =============================================================================
# irpfsim :: deducciones de la cuota (régimen común)
# =============================================================================

# Deducciones estatales sobre la cuota íntegra (art. 68 y DDTT).
# Devuelve $total_estatal y $total_autonomico (parte de tramo autonómico).
deducciones_estatales <- function(hogar, P, rentas, base_liquidable_total, personas = hogar$miembros) {
  e <- P$estatal
  det <- list()
  tot_est <- 0; tot_aut <- 0

  # Donativos y vivienda: gastos propios de las personas del ámbito liquidado
  # (en individual, solo los del declarante; en conjunta, los de la unidad familiar).
  donativos <- 0; recurrente <- FALSE
  for (m in personas) {
    donativos <- donativos + (m$donativos %||% 0)
    if (isTRUE(m$donativos_recurrentes)) recurrente <- TRUE
  }
  if (donativos > 0) {
    d <- e$deduccion_donativos$ley49_2002
    # art. 69.1: la BASE de la deducción no puede superar el 10 % de la base liquidable
    base <- min(donativos, base_liquidable_total * d$limite_base_liquidable_pct)
    # 45 % en lugar del 40 % si se ha donado a la misma entidad los dos años anteriores
    resto_pct <- if (recurrente) d$resto_porcentaje_recurrente else d$resto_porcentaje
    ded <- min(base, d$tramo1_limite) * d$tramo1_porcentaje +
      max(0, base - d$tramo1_limite) * resto_pct
    det$donativos <- red2(ded)
    tot_est <- tot_est + ded / 2   # reparto 50/50 (simplificado)
    tot_aut <- tot_aut + ded / 2
  }

  # Vivienda habitual — régimen transitorio (adquisición anterior a 2013)
  viv <- 0
  for (m in personas) viv <- viv + (m$vivienda_transitoria_pagos %||% 0)
  if (viv > 0) {
    dv <- e$deduccion_vivienda_transitoria
    base <- min(viv, dv$base_maxima)
    ded_est <- base * dv$porcentaje_estatal
    ded_aut <- base * dv$porcentaje_autonomico_defecto
    det$vivienda_transitoria <- red2(ded_est + ded_aut)
    tot_est <- tot_est + ded_est
    tot_aut <- tot_aut + ded_aut
  }

  list(detalle = det, total_estatal = red2(tot_est), total_autonomico = red2(tot_aut))
}

# Deducciones autonómicas (tramo autonómico) — motor genérico dirigido por datos.
#
# Cada entrada de `deducciones_autonomicas$lista` en params/2025/autonomico.yaml:
#   id, norma, tipo, y campos según el tipo:
#     tipo: "porcentaje_campo"      -> porcentaje * sum(miembros[[campo]]); tope `limite`
#     tipo: "porcentaje_campo_hijo" -> lo anterior, por cada descendiente que cumpla `edad_hijo_max`
#     tipo: "fija_por_hijo_nacido"  -> `importe` por descendiente nacido en el ejercicio
#                                      (age <= `anios_ventana`-1); `importe_multiple` si parto múltiple
#                                      (una vez por el hogar; `multiple_por_hijo: true` -> por
#                                      cada hijo nacido en el parto múltiple)
#     tipo: "fija"                  -> `importe` (una vez)
#   Puertas comunes (todas opcionales):
#     base_max_individual, base_max_conjunta, base_max_unidad_familiar,
#     edad_max, edad_min, requiere_familia_numerosa (TRUE/"especial"),
#     prorratea_progenitores (TRUE -> /2 en individual con 2 declarantes),
#     requiere_desempleo (algún declarante con `desempleado: TRUE`), prorratea_desempleo
#       (importe x meses en desempleo de los declarantes / 12, `meses_desempleo`),
#     requiere_titulo_monoparental ("general"/"especial", hogar$titulo_monoparental),
#     descendientes_sin_deduccion (id de otra deducción: sus descendientes no cuentan en
#       descendientes_min/max),
#     requiere_progenitores_trabajan (todos los declarantes con trabajo o actividad)
#   Modificadores:
#     taper_individual / taper_conjunta: [desde, hasta] -> reducción lineal del importe
#       (o del `limite` en las porcentuales) cuando la base está entre ambos umbrales
#     grupo: variantes excluyentes de una misma deducción; solo se aplica la mayor
#     suma_bases: "imponibles" -> las puertas y el taper usan la suma de bases imponibles
#       general y del ahorro (0435 + 0460) en vez de la de bases liquidables (por defecto);
#     base_gate: "menos_minimo" -> base imponible − mínimo del gravamen autonómico (0520)
#     base_gate: "general_menos_minimo" -> base imponible general − mínimo (0435 − 0519);
#     base_ahorro_max: tope de la base imponible del ahorro; limite_por_hijo_adicional
#     pagos_min_pct_base_imponible (porcentaje_campo): el gasto tiene que superar ese % de la
#       suma de bases imponibles general y del ahorro (0435 + 0460)
#     limite_por_contribuyente (porcentaje_campo): en conjunta, el límite es de cada cónyuge
#     base_max_por_miembro_uf: base de la UF <= importe x nº de miembros (declarantes +
#       descendientes < 18); requiere_familia_numerosa_reciente (hogar$familia_numerosa_reciente)
#     requiere_discapacidad_65_de: "declarantes_o_descendientes" | "contribuyente_o_descendientes"
#     (en fija_por_hijo) hijos_desde_orden: N -> solo cuentan los hijos a partir del N-ésimo
#     (en fija_por_hijo_nacido) anios_ventana_desde: N -> la ventana empieza en el N-ésimo año
#     duplica_hijo_discapacidad (fija_por_hijo[_nacido]): x2 por hijo con discapacidad >= 33 %
#     (en fija_por_hijo_nacido) hijo_discapacidad_grado: G -> solo los nacidos con ese grado;
#     importe_si_varios: importe por hijo cuando dan derecho dos o más
#     descendientes_edad_max_cuenta: E -> descendientes_min/max solo cuentan edad <= E
#     factor_discapacidad: {factor, grado: "33"|"65_mas", de: "contribuyente"|
#       "contribuyente_o_descendientes"|"declarantes_o_descendientes"}
#     miembros_uf_hijos_edad_max (base_max_por_miembro_uf): edad máxima de los hijos que
#       cuentan como miembros de la UF (17 por defecto)
#   fija_por_ascendiente: edad_ascendiente_min, ascendiente_discapacidad (false/"65_mas"),
#     edad_ascendiente_min_discapacidad, requiere_minimo_ascendiente (ver el bloque del tipo)
#   tipo: "porcentaje_campos_hijo" -> varios campos por hijo con límite único por hijo
#     (campos, limite, limite_si_campo, primer_ciclo; ver el bloque del tipo)
# Importe del k-ésimo hijo en `importes_por_orden`: la clave "k" o, si no está, la clave "N+"
# con el mayor N <= k (p. ej. { "1": 265, "2": 265, "3": 530, "4": 796, "5+": 928 }).
importe_por_orden <- function(ipo, k) {
  v <- ipo[[as.character(k)]]
  if (!is.null(v)) return(v)
  abiertas <- grep("^[0-9]+\\+$", names(ipo), value = TRUE)
  n <- as.integer(sub("\\+$", "", abiertas))
  if (!any(n <= k)) return(0)
  ipo[[abiertas[which.max(ifelse(n <= k, n, -Inf))]]]
}

deducciones_autonomicas <- function(hogar, P, rentas, modo = "individual", base_total = 0,
                                    cuota_integra_autonomica = NA_real_, minimo = 0,
                                    declarante_id = NULL, minimo_autonomico = minimo,
                                    minimo_contrib_desc = minimo) {
  da <- P$jurisdiccion$deducciones_autonomicas
  if (is.null(da) || identical(da$estado, "pendiente") ||
      !length(da$lista %||% list())) {
    if (!identical(da$estado, "cargado"))
      registrar_aviso(sprintf("[%s] deducciones autonómicas no cargadas: cuota autonómica sin minorar.",
                              P$meta$territorio))
    return(list(detalle = list(), total = 0, estado = da$estado %||% "pendiente"))
  }

  es_conj <- modo == "conjunta"
  n_prog  <- length(declarantes(hogar))
  base_ind <- base_total
  base_uf  <- base_total   # aproximación: base del ámbito liquidado (ver docs/02_cobertura §5.4)
  # Suma de las bases IMPONIBLES general y del ahorro (casillas 0435 + 0460), antes de las
  # reducciones: la usan las puertas con `suma_bases: imponibles` y `base_gate: menos_minimo`
  # (base imponible − mínimo personal y familiar del gravamen autonómico, casilla 0520).
  base_imp <- if (is.null(rentas$base_imponible_general)) base_total else
    rentas$base_imponible_general + (rentas$base_imponible_ahorro %||% 0)
  base_ahorro <- rentas$base_imponible_ahorro %||% 0
  base_puerta <- function(d) {
    if (identical(g(d, "base_gate"), "menos_minimo")) return(max(0, base_imp - minimo_autonomico))
    # base imponible − (mínimo del contribuyente + mínimo por descendientes) (0435 + 0460 −
    # 0511 − 0513; Aragón, arts. 110-2 y 110-5)
    if (identical(g(d, "base_gate"), "menos_minimo_contribuyente_descendientes"))
      return(max(0, base_imp - minimo_contrib_desc))
    # base imponible GENERAL − mínimo personal y familiar (0435 − 0519; Murcia, art. 1.Trece)
    if (identical(g(d, "base_gate"), "general_menos_minimo")) return(max(0, base_imp - base_ahorro - minimo))
    if (identical(g(d, "suma_bases"), "imponibles")) return(base_imp)
    base_ind
  }
  desc <- descendientes(hogar)

  # Ámbito personal: en individual, el declarante que se liquida; en conjunta, todos.
  # Los requisitos personales (edad, discapacidad) se exigen a esa(s) persona(s): en
  # conjunta basta con que los cumpla uno de los cónyuges.
  decs <- declarantes(hogar)
  ambito <- if (es_conj || is.null(declarante_id)) decs else Filter(function(p) identical(p$id, declarante_id), decs)
  if (!length(ambito)) ambito <- decs[1]
  ids_ambito <- vapply(ambito, function(p) p$id %||% "", character(1))
  ind_compartido <- !es_conj && n_prog > 1      # individual con dos progenitores

  # `g(d, k)` accede a `d[[k]]` con coincidencia EXACTA (evita el partial matching de `$`,
  # p. ej. d$limite resolviendo a d$limite_pct_cuota_autonomica).
  g <- function(d, k) d[[k]]

  pasa_personales <- function(d, p) {
    edad <- p$edad %||% 40
    disc <- !identical(p$discapacidad %||% "no", "no")
    dg <- g(d, "requiere_discapacidad_grado")
    if (!is.null(dg) && !identical(p$discapacidad %||% "no", dg)) return(FALSE)
    if (!is.null(g(d,"edad_max")) && !is.null(g(d,"edad_min_alt"))) {
      if (edad >= g(d,"edad_max") && edad < g(d,"edad_min_alt") && !disc) return(FALSE)
    } else {
      if (!is.null(g(d,"edad_max")) && edad >= g(d,"edad_max")) return(FALSE)
      if (!is.null(g(d,"edad_min")) && edad <  g(d,"edad_min")) return(FALSE)
    }
    if (isTRUE(g(d,"requiere_discapacidad_contribuyente")) && !disc) return(FALSE)
    # `requiere_trabajo_o_actividad`: la persona obtiene rendimientos del trabajo (también
    # pensiones) o de actividades económicas (Aragón, art. 110-14)
    if (isTRUE(g(d,"requiere_trabajo_o_actividad")) && is.null(p$trabajo) && is.null(p$actividades)) return(FALSE)
    # `requiere_viudedad_anios: N`: la persona quedó viuda en el ejercicio o en los N − 1
    # anteriores (`anio_viudedad`; Cataluña, art. 612-2: el año y los dos siguientes)
    rva <- g(d, "requiere_viudedad_anios")
    if (!is.null(rva)) {
      av <- suppressWarnings(as.integer(p$anio_viudedad %||% NA))
      dif <- as.integer(hogar$ejercicio %||% P$meta$ejercicio) - av
      if (is.na(dif) || dif < 0 || dif >= rva) return(FALSE)
    }
    TRUE
  }

  # Deducciones familiares: en individual con dos progenitores se reparten por mitades
  # (regla general de las leyes autonómicas). `prorratea_progenitores: false` lo impide.
  es_familiar <- function(d) {
    tipo <- g(d, "tipo")
    tipo %in% c("fija_por_hijo", "fija_por_hijo_nacido", "porcentaje_campo_hijo",
                "porcentaje_campos_hijo", "fija_por_ascendiente") ||
      (identical(tipo, "fija") && (!is.null(g(d,"requiere_familia_numerosa")) ||
         !is.null(g(d,"familia_numerosa_categoria")) || isTRUE(g(d,"requiere_monoparental")) ||
         !is.null(g(d,"descendientes_min")) || isTRUE(g(d,"requiere_dependiente_a_cargo")) ||
         isTRUE(g(d,"requiere_familiar_discapacidad_65")) || isTRUE(g(d,"requiere_parto_multiple"))))
  }
  prorratea <- function(d) {
    pp <- g(d, "prorratea_progenitores")
    if (is.null(pp)) es_familiar(d) else isTRUE(pp)
  }

  pasa_puertas <- function(d) {
    b <- base_puerta(d)
    # `base_ahorro_max`: la base imponible del ahorro no puede superar ese importe
    if (!is.null(g(d,"base_ahorro_max")) && base_ahorro > g(d,"base_ahorro_max")) return(FALSE)
    if (!is.null(g(d,"base_max_individual")) && !es_conj && b > g(d,"base_max_individual")) return(FALSE)
    if (!is.null(g(d,"base_max_conjunta"))   &&  es_conj && b > g(d,"base_max_conjunta"))   return(FALSE)
    if (!is.null(g(d,"base_min_individual")) && !es_conj && b < g(d,"base_min_individual")) return(FALSE)
    if (!is.null(g(d,"base_min_conjunta"))   &&  es_conj && b < g(d,"base_min_conjunta"))   return(FALSE)
    b_uf <- if (identical(g(d, "suma_bases"), "imponibles")) base_imp else base_uf
    if (!is.null(g(d,"base_max_unidad_familiar")) && b_uf > g(d,"base_max_unidad_familiar")) return(FALSE)
    # límite de la UF proporcional a sus miembros (Madrid, art. 18.2 DL 1/2010): miembros =
    # declarantes + descendientes menores de 18 (aproximación de la unidad familiar)
    bpm <- g(d, "base_max_por_miembro_uf")
    if (!is.null(bpm)) {
      e_uf <- g(d, "miembros_uf_hijos_edad_max") %||% 17   # Galicia (libros): hijos < 25 -> 24
      n_uf <- length(decs) + sum(vapply(desc, function(h) (h$edad %||% 99) <= e_uf, logical(1)))
      if (b_uf > bpm * n_uf) return(FALSE)
    }
    if (isTRUE(g(d, "requiere_familia_numerosa_reciente")) &&
        !isTRUE(hogar$familia_numerosa_reciente)) return(FALSE)
    # `descendientes_edad_max_cuenta: E`: descendientes_min/max solo cuentan a los de edad <= E
    # (Galicia: «dos o más hijos menores de edad», «dos o más hijos de 3 o menos años»)
    emc <- g(d, "descendientes_edad_max_cuenta")
    # `descendientes_con_minimo`: solo cuentan los que dan derecho al mínimo por descendientes
    # (rentas y edad, como en R/04_minimos.R; Cataluña, art. 612-2.2)
    desc_n <- desc
    if (isTRUE(g(d, "descendientes_con_minimo"))) {
      md <- P$estatal$minimo_descendientes
      desc_n <- Filter(function(h) (h$rentas_propias %||% 0) <= md$limite_rentas_descendiente &&
                         ((h$edad %||% 99) < md$edad_maxima || (h$discapacidad %||% "no") != "no"), desc)
    }
    nd <- if (is.null(emc)) length(desc_n) else sum(vapply(desc_n, function(h) (h$edad %||% 99) <= emc, logical(1)))
    # `descendientes_sin_deduccion: <id>`: no cuentan los descendientes que dan derecho a
    # la deducción <id> de la misma lista, si esta pasa sus puertas (C. Valenciana, art.
    # 4.Uno.aa: los incrementos por despoblamiento son incompatibles con los de nacimiento)
    sd <- g(d, "descendientes_sin_deduccion")
    if (!is.null(sd)) {
      d2 <- Find(function(x) identical(g(x, "id"), sd), da$lista)
      if (!is.null(d2) && pasa_puertas(d2)) {
        v2 <- g(d2, "anios_ventana") %||% 1
        nd <- sum(vapply(desc, function(h) !((h$edad %||% 99) <= v2 - 1 || isTRUE(h$nacido_en_ejercicio)),
                         logical(1)))
      }
    }
    if (!is.null(g(d,"descendientes_min")) && nd < g(d,"descendientes_min")) return(FALSE)
    if (!is.null(g(d,"descendientes_max")) && nd > g(d,"descendientes_max")) return(FALSE)
    if (!is.null(g(d,"descendiente_edad_max")) &&
        !any(vapply(desc, function(h) (h$edad %||% 99) <= g(d,"descendiente_edad_max"), logical(1))))
      return(FALSE)
    if (!any(vapply(ambito, function(p) pasa_personales(d, p), logical(1)))) return(FALSE)
    rfn <- g(d,"requiere_familia_numerosa")
    if (!is.null(rfn)) {
      if (identical(rfn, "especial") && hogar$familia_numerosa != "especial") return(FALSE)
      if (isTRUE(rfn) && hogar$familia_numerosa == "no") return(FALSE)
    }
    fnc <- g(d, "familia_numerosa_categoria")   # coincidencia EXACTA de categoría
    if (!is.null(fnc)) {
      cat_h <- if (hogar$familia_numerosa == "especial") "especial"
               else if (hogar$familia_numerosa != "no") "general" else "no"
      if (!identical(cat_h, fnc)) return(FALSE)
    }
    if (isTRUE(g(d,"requiere_monoparental")) && hogar$tipo_unidad_familiar != "monoparental") return(FALSE)
    rtm <- g(d, "requiere_titulo_monoparental")   # título autonómico, categoría exacta
    if (!is.null(rtm) && !identical(hogar$titulo_monoparental %||% "no", rtm)) return(FALSE)
    if (isTRUE(g(d,"requiere_dependiente_a_cargo"))) {
      # persona dependiente = ascendiente >= 75 años, o ascendiente/descendiente con
      # grado de discapacidad >= 65 % ("65_mas"), cualquiera que sea su edad.
      asc <- ascendientes(hogar)
      hay_dep <- any(vapply(asc, function(p) (p$edad %||% 0) >= 75, logical(1))) ||
        any(vapply(c(asc, desc), function(p)
          identical(p$discapacidad %||% "no", "65_mas"), logical(1)))
      if (!hay_dep) return(FALSE)
    }
    if (isTRUE(g(d,"requiere_familiar_discapacidad_65"))) {
      hay <- any(vapply(c(ascendientes(hogar), desc), function(p)
        identical(p$discapacidad %||% "no", "65_mas"), logical(1)))
      if (!hay) return(FALSE)
    }
    if (isTRUE(g(d,"requiere_parto_multiple")) && !isTRUE(hogar$parto_multiple)) return(FALSE)
    # discapacidad >= 65 % de algún declarante (o, con "contribuyente_o_descendientes", de la
    # persona del ámbito liquidado) o de algún descendiente (CyL art. 3; Galicia art. 5.Tres)
    r65 <- g(d, "requiere_discapacidad_65_de")
    if (!is.null(r65)) {
      quien <- c(if (identical(r65, "contribuyente_o_descendientes")) ambito else decs, desc)
      if (!any(vapply(quien, function(p) identical(p$discapacidad %||% "no", "65_mas"), logical(1))))
        return(FALSE)
    }
    # municipio de residencia: población máxima y/o lista oficial de zonas despobladas
    mh <- g(d, "municipio_hab_max")
    if (!is.null(mh) && (is.null(hogar$municipio_habitantes) || hogar$municipio_habitantes > mh)) return(FALSE)
    if (isTRUE(g(d, "requiere_zona_despoblada")) && !isTRUE(hogar$zona_despoblada)) return(FALSE)
    if (isTRUE(g(d, "excluye_zona_despoblada")) && isTRUE(hogar$zona_despoblada)) return(FALSE)
    mhm <- g(d, "municipio_hab_min")          # variante "general" que excluye a los municipios pequeños
    if (!is.null(mhm) && !is.null(hogar$municipio_habitantes) && hogar$municipio_habitantes < mhm) return(FALSE)
    # algún progenitor/declarante en desempleo e inscrito como demandante de empleo
    if (isTRUE(g(d,"requiere_desempleo")) &&
        !any(vapply(declarantes(hogar), function(p) isTRUE(p$desempleado), logical(1)))) return(FALSE)
    # todos los progenitores que conviven obtienen rendimientos del trabajo o de actividades
    if (isTRUE(g(d,"requiere_progenitores_trabajan")) &&
        !all(vapply(declarantes(hogar), function(p) !is.null(p$trabajo) || !is.null(p$actividades),
                    logical(1)))) return(FALSE)
    TRUE
  }

  # Reducción lineal ("taper") del importe o del límite cuando la base está entre dos
  # umbrales: factor = 1 − (b − desde) / (hasta − desde), acotado a [0, 1].
  # YAML: taper_individual: [desde, hasta]; taper_conjunta: [desde, hasta].
  factor_taper <- function(d) {
    tp <- if (es_conj) g(d, "taper_conjunta") else g(d, "taper_individual")
    if (is.null(tp)) return(1)
    tp <- unlist(tp)
    b <- base_puerta(d)
    if (b <= tp[1]) return(1)
    max(0, min(1, 1 - (b - tp[1]) / (tp[2] - tp[1])))
  }

  # Candidatos de la 1ª pasada; `grupo` agrupa variantes excluyentes de una misma
  # deducción (p. ej. alquiler general / joven / discapacidad): se aplica la mayor.
  cand <- list()
  for (d in da$lista) {
    if (!pasa_puertas(d)) next
    tipo <- g(d, "tipo"); val <- 0
    porc <- g(d, "porcentaje") %||% 0
    lim  <- if (es_conj && !is.null(g(d, "limite_conjunta"))) g(d, "limite_conjunta") else g(d, "limite")
    campo <- g(d, "campo") %||% ""
    ft <- factor_taper(d)
    taper_en_limite <- tipo %in% c("porcentaje_campo", "porcentaje_campo_hijo") && !is.null(lim)
    if (taper_en_limite) lim <- lim * ft

    if (identical(tipo, "fija")) {
      val <- g(d, "importe") %||% 0
      # `por_declarante_en_conjunta`: en conjunta, una vez por cada cónyuge que cumple los
      # requisitos personales (Aragón, arts. 110-14 y 160-2.8)
      if (isTRUE(g(d, "por_declarante_en_conjunta")) && es_conj)
        val <- val * sum(vapply(ambito, function(p) pasa_personales(d, p), logical(1)))

    } else if (identical(tipo, "porcentaje_campo")) {
      # gasto propio de las personas del ámbito; el que figura en hijos/ascendientes se
      # reparte entre los progenitores en individual
      base <- sum(vapply(hogar$miembros, function(m) {
        v <- m[[campo]] %||% 0
        es_decl <- (m$rol %||% "") %in% c("declarante", "conyuge")
        if (es_decl) { if ((m$id %||% "") %in% ids_ambito) v else 0 }
        else if (ind_compartido) v / n_prog else v
      }, numeric(1)))
      # `pagos_min_pct_base_imponible`: solo hay deducción si el gasto supera ese porcentaje
      # de la base imponible general + la del ahorro (0435 + 0460) (Madrid, art. 8: 20 %)
      umb <- g(d, "pagos_min_pct_base_imponible")
      if (!is.null(umb) && !(base > umb * base_imp)) base <- 0
      if (!is.null(g(d,"base_maxima"))) base <- min(base, g(d,"base_maxima"))
      val <- base * porc
      # `limite_por_hijo_adicional`: el límite sube ese importe por cada descendiente a partir
      # del segundo; en individual con dos progenitores el límite se reparte (Canarias, art. 7 bis)
      lpa <- g(d, "limite_por_hijo_adicional")
      if (!is.null(lpa) && !is.null(lim)) {
        lim <- lim + max(0, length(desc) - 1) * lpa
        if (ind_compartido) lim <- lim / n_prog
      }
      if (!is.null(lim)) val <- min(val, lim)
      # `limite_por_contribuyente`: en conjunta, el límite (y la base máxima) es de cada
      # cónyuge: cada uno con su gasto y la parte igual del de los demás miembros
      # (C. Valenciana, art. 4.Uno.ac: «El límite de deducción se establecerá por contribuyente»)
      if (isTRUE(g(d, "limite_por_contribuyente")) && es_conj && length(ambito) > 1) {
        otros <- sum(vapply(hogar$miembros, function(m)
          if ((m$rol %||% "") %in% c("declarante", "conyuge")) 0 else (m[[campo]] %||% 0), numeric(1)))
        val <- sum(vapply(ambito, function(p) {
          b <- (p[[campo]] %||% 0) + otros / length(ambito)
          if (!is.null(g(d,"base_maxima"))) b <- min(b, g(d,"base_maxima"))
          v <- b * porc
          if (!is.null(lim)) v <- min(v, lim)
          v
        }, numeric(1)))
      }
      tpc <- g(d, "limite_pct_cuota_autonomica")
      if (!is.null(tpc) && !is.na(cuota_integra_autonomica))
        val <- min(val, cuota_integra_autonomica * tpc)

    } else if (identical(tipo, "porcentaje_campo_hijo")) {
      for (h in desc) {
        if (!is.null(g(d,"edad_hijo_max")) && (h$edad %||% 99) > g(d,"edad_hijo_max")) next
        v <- (h[[campo]] %||% 0) * porc
        if (!is.null(lim)) v <- min(v, lim)
        val <- val + v
      }

    } else if (identical(tipo, "porcentaje_campos_hijo")) {
      # varios gastos por hijo, cada uno con su porcentaje (`campos: {campo: porcentaje}`),
      # y un único límite por hijo: `limite`, que sube a `limite_si_campo$limite` si el hijo
      # tiene gasto en `limite_si_campo$campo`; `primer_ciclo`: hasta `edad_hijo_max` solo
      # cuentan sus `campos` y el límite es el suyo (Madrid, art. 11 DL 1/2010)
      cp <- g(d, "campos"); lsc <- g(d, "limite_si_campo"); pc <- g(d, "primer_ciclo")
      for (h in desc) {
        if (!is.null(g(d,"edad_hijo_max")) && (h$edad %||% 99) > g(d,"edad_hijo_max")) next
        en_pc <- !is.null(pc) && (h$edad %||% 99) <= pc$edad_hijo_max
        usados <- if (en_pc) unlist(pc$campos) else names(cp)
        v <- sum(vapply(usados, function(k) (h[[k]] %||% 0) * cp[[k]], numeric(1)))
        l <- if (en_pc) pc$limite
             else if (!is.null(lsc) && (h[[lsc$campo]] %||% 0) > 0) lsc$limite
             else lim
        if (!is.null(l)) v <- min(v, l)
        val <- val + v
      }

    } else if (identical(tipo, "fija_por_hijo_nacido")) {
      ventana <- (g(d,"anios_ventana") %||% 1)
      # `anios_ventana_desde: N`: la ventana empieza en el N-ésimo ejercicio (edad >= N − 1),
      # p. ej. los dos años siguientes al nacimiento (Galicia, art. 5.Dos.2)
      desde <- g(d, "anios_ventana_desde") %||% 1
      es_nacido <- function(h) {
        if (desde > 1) return(!isTRUE(h$nacido_en_ejercicio) && (h$edad %||% 99) >= desde - 1 &&
                                (h$edad %||% 99) <= ventana - 1)
        (h$edad %||% 99) <= ventana - 1 || isTRUE(h$nacido_en_ejercicio)
      }
      # `duplica_hijo_discapacidad`: x2 por cada hijo con discapacidad >= 33 % (Galicia 5.Dos.4)
      f_hijo <- function(h) if (isTRUE(g(d, "duplica_hijo_discapacidad")) &&
                                 !identical(h$discapacidad %||% "no", "no")) 2 else 1
      # `hijo_discapacidad_grado: G`: solo cuentan los nacidos con esa discapacidad;
      # `importe_si_varios`: importe por hijo si hay dos o más que dan derecho (C. Valenciana,
      # art. 4.Uno.c: 246 € si es el único, 303 € si convive con otro que dé derecho)
      hdg <- g(d, "hijo_discapacidad_grado")
      if (!is.null(hdg)) {
        es_nac0 <- es_nacido
        es_nacido <- function(h) es_nac0(h) && identical(h$discapacidad %||% "no", hdg)
      }
      nacidos <- Filter(es_nacido, desc)
      ipo <- g(d, "importes_por_orden")
      if (!is.null(ipo)) {
        ord <- order(vapply(desc, function(h) -(h$edad %||% 0), numeric(1)))
        for (k in seq_along(desc)) if (es_nacido(desc[[ord[k]]])) {
          val <- val + importe_por_orden(ipo, k) * f_hijo(desc[[ord[k]]])
        }
      } else {
        imp_h <- if (es_conj && !is.null(g(d,"importe_conjunta"))) g(d,"importe_conjunta") else (g(d,"importe") %||% 0)
        if (!is.null(g(d, "importe_si_varios")) && length(nacidos) >= 2) imp_h <- g(d, "importe_si_varios")
        val <- sum(vapply(nacidos, function(h) imp_h * f_hijo(h), numeric(1)))
        if (isTRUE(hogar$parto_multiple)) {
          im <- g(d,"importe_multiple") %||% imp_h
          # `multiple_por_hijo`: el incremento es por cada hijo nacido en el parto múltiple,
          # no una sola vez por el hogar (p. ej. Andalucía, art. 11.3 Ley 5/2021)
          val <- val + if (isTRUE(g(d, "multiple_por_hijo"))) im * length(nacidos) else im
        }
      }

    } else if (identical(tipo, "fija_por_hijo")) {
      hh <- Filter(function(h) (is.null(g(d,"edad_hijo_min")) || (h$edad %||% 99) >= g(d,"edad_hijo_min")) &&
                               (is.null(g(d,"edad_hijo_max")) || (h$edad %||% 99) <= g(d,"edad_hijo_max")), desc)
      # `hijos_desde_orden: N`: solo cuentan a partir del N-ésimo (p. ej. 1.000 € desde el sexto)
      n_h <- max(0, length(hh) - ((g(d, "hijos_desde_orden") %||% 1) - 1))
      if (isTRUE(g(d, "duplica_hijo_discapacidad")))   # cada hijo con discapacidad >= 33 % cuenta dos veces
        n_h <- n_h + sum(vapply(utils::tail(hh, n_h), function(h) !identical(h$discapacidad %||% "no", "no"), logical(1)))
      val <- n_h * (g(d,"importe") %||% 0)

    } else if (identical(tipo, "fija_por_ascendiente")) {
      # cuenta el ascendiente por edad (`edad_ascendiente_min`) o por discapacidad;
      # `ascendiente_discapacidad`: omitido -> cualquier grado y edad; false -> no cuenta;
      # "65_mas" -> solo ese grado. `edad_ascendiente_min_discapacidad`: edad mínima de la
      # vía por discapacidad. `requiere_minimo_ascendiente`: solo los ascendientes que generan
      # el mínimo por ascendientes (mismo filtro que minimo_personal_familiar(), R/04_minimos.R).
      ma <- P$estatal$minimo_ascendientes
      ad <- g(d, "ascendiente_discapacidad")
      asc <- ascendientes(hogar)
      if (isTRUE(g(d, "requiere_minimo_ascendiente")))
        asc <- Filter(function(a) {
          (a$rentas_propias %||% 0) <= ma$limite_rentas_ascendiente &&
            (a$edad >= ma$edad_minima || a$discapacidad != "no") &&
            (a$convivencia_meses %||% 12) >= 6
        }, asc)
      cuenta <- sum(vapply(asc, function(a) {
        disc <- a$discapacidad %||% "no"
        por_disc <- !identical(disc, "no") && !isFALSE(ad) && (is.null(ad) || identical(disc, ad)) &&
          (a$edad %||% 0) >= (g(d, "edad_ascendiente_min_discapacidad") %||% 0)
        (a$edad %||% 0) >= (g(d,"edad_ascendiente_min") %||% 65) || por_disc
      }, logical(1)))
      val <- cuenta * (g(d,"importe") %||% 0)
    }

    if (!taper_en_limite) val <- val * ft
    # prorrateo por el tiempo en desempleo: suma de los meses de los declarantes en
    # desempleo (12 si no se informa), con el límite del año (C. Valenciana, art. 4.Uno.v)
    if (isTRUE(g(d, "prorratea_desempleo"))) {
      meses <- sum(vapply(declarantes(hogar), function(p)
        if (isTRUE(p$desempleado)) (p$meses_desempleo %||% 12) else 0, numeric(1)))
      val <- val * min(12, meses) / 12
    }
    # incremento por residir en un municipio pequeño (p. ej. +20 % en Galicia, < 5.000 hab.)
    fm <- g(d, "incremento_municipio")
    if (!is.null(fm) && !is.null(hogar$municipio_habitantes) && hogar$municipio_habitantes <= fm$hab_max)
      val <- val * fm$factor
    # `factor_discapacidad: {factor, grado, de}`: multiplica el importe si alguien del grupo
    # tiene la discapacidad (grado "33" = cualquiera >= 33 %; "65_mas") (Galicia 5.Tres, 5.Siete)
    fd <- g(d, "factor_discapacidad")
    if (!is.null(fd)) {
      grupo_fd <- switch(fd$de %||% "contribuyente",
                         contribuyente = ambito,
                         contribuyente_o_descendientes = c(ambito, desc),
                         declarantes_o_descendientes = c(decs, desc))
      cumple <- function(p) {
        di <- p$discapacidad %||% "no"
        if (identical(fd$grado, "65_mas")) identical(di, "65_mas") else !identical(di, "no")
      }
      if (any(vapply(grupo_fd, cumple, logical(1)))) val <- val * (fd$factor %||% 2)
    }
    if (prorratea(d) && ind_compartido) val <- val / n_prog
    if (val > 0) cand[[length(cand) + 1]] <- list(id = g(d,"id") %||% "ded", val = val,
                                                  grupo = g(d, "grupo"))
  }

  total <- 0; det <- list()
  for (k in seq_along(cand)) {
    cc <- cand[[k]]
    if (!is.null(cc$grupo)) {
      rivales <- Filter(function(x) identical(x$grupo, cc$grupo), cand)
      mejor <- which.max(vapply(rivales, function(x) x$val, numeric(1)))
      if (!identical(rivales[[mejor]]$id, cc$id)) next
    }
    det[[cc$id]] <- red2(cc$val); total <- total + cc$val
  }

  # Segunda pasada: deducciones como % de la cuota íntegra autonómica.
  # Por defecto sobre la cuota ya minorada por las deducciones anteriores; con
  # `sobre_cuota_integra: true` sobre la cuota íntegra autonómica completa.
  if (!is.na(cuota_integra_autonomica)) {
    base_cuota <- max(0, cuota_integra_autonomica - total)
    for (d in da$lista) {
      if (!identical(g(d,"tipo"), "porcentaje_cuota_autonomica")) next
      if (!pasa_puertas(d)) next
      if (!is.null(g(d,"min_descendientes")) && length(desc) < g(d,"min_descendientes")) next
      b <- if (isTRUE(g(d,"sobre_cuota_integra"))) max(0, cuota_integra_autonomica) else base_cuota
      val <- b * (g(d,"porcentaje") %||% 0)
      lim <- if (es_conj && !is.null(g(d,"limite_conjunta"))) g(d,"limite_conjunta") else g(d,"limite")
      if (!is.null(lim)) val <- min(val, lim)
      val <- val * factor_taper(d)
      if (val > 0) { det[[g(d,"id") %||% "ded"]] <- red2(val); total <- total + val }
    }
  }

  list(detalle = det, total = red2(total), estado = "cargado")
}

# Deducciones "impropias" (art. 81 y 81 bis): maternidad, familia numerosa,
# discapacidad de familiares a cargo. Pueden generar devolución.
deducciones_impropias <- function(hogar, P, rentas, modo = "conjunta", declarante_id = NULL) {
  e <- P$estatal
  det <- list(); total <- 0
  decs <- declarantes(hogar)
  n_prog <- length(decs)
  ind_compartido <- modo != "conjunta" && n_prog > 1 && !is.null(declarante_id)
  trabaja <- function(m) !is.null(m$trabajo) || !is.null(m$actividades)

  # Maternidad (art. 81): corresponde a la madre que trabaja. El motor no registra el
  # sexo: en individual se atribuye al primer progenitor con actividad (una sola vez).
  hijos_menores_3 <- sum(vapply(descendientes(hogar), function(d) d$edad < 3, logical(1)))
  madre_trabaja <- if (ind_compartido) {
    titular <- Filter(trabaja, decs)
    length(titular) > 0 && identical(titular[[1]]$id, declarante_id)
  } else any(vapply(decs, trabaja, logical(1)))
  if (hijos_menores_3 > 0 && madre_trabaja) {
    dm <- e$deduccion_maternidad
    val <- hijos_menores_3 * dm$importe_anual
    guarderia <- sum(vapply(hogar$miembros, function(m) m$gastos_guarderia %||% 0, numeric(1)))
    if (guarderia > 0) val <- val + min(guarderia, dm$incremento_guarderia * hijos_menores_3)
    det$maternidad <- red2(val); total <- total + val
    registrar_aviso("Deducción por maternidad: estado PROVISIONAL.")
  }

  # Familia numerosa
  if (hogar$familia_numerosa != "no") {
    df <- e$deduccion_familia_numerosa_y_discapacidad_cargo
    val <- if (hogar$familia_numerosa == "especial") df$familia_numerosa_especial
           else df$familia_numerosa_general
    n_desc <- length(descendientes(hogar))
    umbral <- if (hogar$familia_numerosa == "especial") 6 else 4
    if (n_desc > umbral) val <- val + (n_desc - umbral + 1) * df$incremento_por_hijo_adicional
    if (ind_compartido) val <- val / n_prog     # art. 81 bis.3: prorrateo por partes iguales
    det$familia_numerosa <- red2(val); total <- total + val
  }

  # Discapacidad de ascendiente/descendiente a cargo
  n_disc_fam <- sum(vapply(c(descendientes(hogar), ascendientes(hogar)),
                           function(p) p$discapacidad != "no", logical(1)))
  if (n_disc_fam > 0) {
    df <- e$deduccion_familia_numerosa_y_discapacidad_cargo
    val <- n_disc_fam * df$ascendiente_o_descendiente_discapacidad
    if (ind_compartido) val <- val / n_prog
    det$discapacidad_familiares_cargo <- red2(val); total <- total + val
  }

  list(detalle = det, total = red2(total))
}
