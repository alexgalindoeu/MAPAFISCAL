# =============================================================================
# irpfsim :: deducciones de la cuota (régimen común)
# =============================================================================

# Deducción estatal por la compra de un vehículo eléctrico «enchufable» o de pila de combustible
# (DA 58.ª.1 LIRPF) de una persona: 15 % del valor de adquisición (con gastos y tributos, sin las
# ayudas públicas), con base máxima de 20.000 €. Solo si declara que el vehículo cumple los
# requisitos de la DA 58.ª.2 (`vehiculo_da58`); el campo es el mismo `adquisicion_vehiculo_electrico`
# de las deducciones autonómicas.
da58_vehiculo <- function(p, P) {
  dv <- P$estatal$deduccion_vehiculos_electricos
  if (is.null(dv) || !isTRUE(p$vehiculo_da58)) return(0)
  base <- min(dv$base_maxima_vehiculo,
              max(0, (p$adquisicion_vehiculo_electrico %||% 0) - (p$ayudas_vehiculo_electrico %||% 0)))
  base * dv$porcentaje
}
# ... y por los sistemas de recarga instalados (DA 58.ª.3): 15 % de lo pagado (sin efectivo ni
# ayudas), con base máxima anual de 4.000 €.
da58_recarga <- function(p, P) {
  dv <- P$estatal$deduccion_vehiculos_electricos
  if (is.null(dv)) return(0)
  min(dv$base_maxima_punto_recarga, max(0, (p$recarga_vehiculo_electrico %||% 0) -
                                          (p$ayudas_recarga_vehiculo_electrico %||% 0))) * dv$porcentaje
}

# Deducción estatal por obras de mejora de la eficiencia energética de viviendas (DA 50.ª LIRPF) de una
# persona, con el certificado expedido en el ejercicio: 20 % de lo pagado por reducir la demanda de
# calefacción y refrigeración (base máxima 5.000 €), 40 % por mejorar el consumo de energía primaria no
# renovable (7.500 €) y 60 % por la rehabilitación energética del edificio (5.000 € al año, con lo no
# deducido de años anteriores y una base acumulada de 15.000 €). Los importes son ya netos de ayudas.
da50_obras <- function(p, P) {
  de <- P$estatal$deduccion_obras_eficiencia_energetica
  if (is.null(de)) return(0)
  rd <- de$reduccion_demanda; rc <- de$reduccion_consumo; rb <- de$rehabilitacion_edif
  d1 <- min(rd$base_maxima, max(0, p$obras_reduccion_demanda %||% 0)) * rd$porcentaje
  d2 <- min(rc$base_maxima, max(0, p$obras_consumo_energia %||% 0)) * rc$porcentaje
  disp <- max(0, rb$base_acumulada_maxima - (p$obras_rehabilitacion_base_anterior %||% 0))
  d3 <- min(rb$base_maxima, disp, max(0, (p$obras_rehabilitacion_edificio %||% 0) +
                                        (p$obras_rehabilitacion_pendiente %||% 0))) * rb$porcentaje
  d1 + d2 + d3
}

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

  # DA 58.ª LIRPF: vehículos eléctricos y puntos de recarga; se restan de la cuota íntegra estatal
  # (apartado 5), una vez aplicadas las demás
  ve <- sum(vapply(personas, function(m) da58_vehiculo(m, P), numeric(1)))
  if (ve > 0) { det$vehiculo_electrico <- red2(ve); tot_est <- tot_est + ve }
  pr <- sum(vapply(personas, function(m) da58_recarga(m, P), numeric(1)))
  if (pr > 0) { det$recarga_vehiculo_electrico <- red2(pr); tot_est <- tot_est + pr }
  # DA 50.ª LIRPF: obras de eficiencia energética; se restan de la cuota íntegra estatal (apartado 6)
  ob <- sum(vapply(personas, function(m) da50_obras(m, P), numeric(1)))
  if (ob > 0) { det$obras_eficiencia_energetica <- red2(ob); tot_est <- tot_est + ob }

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
#     base_gate: "liquidable_menos_minimo" -> base liquidable − ese mínimo (0500 + 0510 − 0520)
#     base_gate: "liquidable_general" -> base liquidable general (0500): la total menos la del ahorro
#     base_gate: "general_menos_minimo" -> base imponible general − mínimo (0435 − 0519);
#     base_ahorro_max: tope de la base imponible del ahorro; limite_por_hijo_adicional
#     gasto_solo_de_quien_cumple (porcentaje_campo): solo el gasto del declarante que cumple
#       los requisitos personales (edad, discapacidad), no el de su cónyuge en conjunta
#     pagos_min_pct_base_imponible (porcentaje_campo): el gasto tiene que superar ese % de la
#       suma de bases imponibles general y del ahorro (0435 + 0460)
#     base_max_por_miembro_uf: base de la UF <= importe x nº de miembros (declarantes +
#       descendientes < 18); requiere_familia_numerosa_reciente (hogar$familia_numerosa_reciente)
#     requiere_discapacidad_65_de: "declarantes_o_descendientes" | "contribuyente_o_descendientes"
#     (en fija_por_hijo) hijos_desde_orden: N -> solo cuentan los hijos a partir del N-ésimo
#     (en fija_por_hijo_nacido) anios_ventana_desde: N -> la ventana empieza en el N-ésimo año
#     duplica_hijo_discapacidad (fija_por_hijo[_nacido]): x2 por hijo con discapacidad >= 33 %
#     descendientes_edad_max_cuenta: E -> descendientes_min/max solo cuentan edad <= E
#     descendientes_menores_o_disc_rentas_max: R -> descendientes_min/max solo cuentan menores de 18 años
#       o con discapacidad con rentas_propias <= R (Asturias, art. 12.2)
#     limite_por_declarante_en_conjunta (porcentaje_campo): en conjunta el límite se aplica a cada
#       cónyuge que cumple los requisitos personales, no una vez por declaración (Asturias, art. 14 sexdecies)
#     factor_discapacidad: {factor, grado: "33"|"65_mas", de: "contribuyente"|
#       "contribuyente_o_descendientes"|"declarantes_o_descendientes"}
#     miembros_uf_hijos_edad_max (base_max_por_miembro_uf): edad máxima de los hijos que
#       cuentan como miembros de la UF (17 por defecto)
#   valor_max_base (porcentaje_campo): si el gasto/valor supera ese importe no hay deducción
#     (CyL, art. 9.g: vehículo de 40.000 € como máximo)
#   base_maxima_por_unidad (porcentaje_campo): { campo: importe }: la base no pasa de la suma de
#     importe x valor del campo en las personas del ámbito (CyL, art. 8.3: inversión computable
#     según los empleos creados); sin esos campos a > 0 la base es 0
#   minora_incremento_guarderia_estatal (porcentaje_campo): resta del límite y de la deducción el
#     incremento de la deducción estatal por maternidad por guardería (art. 81.2; CyL, art. 5.1),
#     con el tope del gasto efectivo
#   porcentaje_cuota_autonomica: sobre_cuota_liquida_autonomica (cuota íntegra autonómica
#     menos el resto de deducciones autonómicas y la parte autonómica de las estatales);
#     base_max_progenitores_descendientes (suma de bases imponibles de los declarantes y de los
#     descendientes con mínimo); descendientes_con_minimo_min (Madrid, art. 14)
#   excluye_flag_contribuyente: <campo> o lista: circunstancia(s) que impiden la deducción (Asturias, art. 12.1)
#   limite_base_mas_campo: {campo, max}: base imponible (0435 + 0460) + ese campo del ámbito <= max (Asturias, art. 12.5)
#   hijo_sin_convivencia_flag (con descendientes_menores_o_disc_rentas_max): flag del hijo que cuenta sin convivir
#     (internado, art. 12.2.c); con ese parámetro los hijos con `convivencia_meses` < 6 (custodia compartida) no
#     cuentan (12.6) y convivir con un descendiente sin derecho y con rentas > R hace perder la deducción (12.4)
#   porcentaje_campo_hijo: prorrata_meses_edad_hijo: E (el hijo con esa edad a 31-12 cuenta `mes_nacimiento`/12 y
#     deducción y límite se reducen igual), campo_ayudas (ayudas del hijo, restan tras el límite; Asturias, art. 14 bis.4-5)
#   incompatible_por_hijo_con: id: incompatible con esa otra deducción respecto de los mismos hijos: por hijo se queda la
#     de mayor importe (Asturias, art. 14 bis.7 y 14 duodecies.5)
#   fija_por_persona_flag: `importe` por cada persona del núcleo familiar (declarantes y
#     descendientes/ascendientes con mínimo) con `flag` (p. ej. enfermedad_celiaca) a TRUE
#     `propio_sin_prorrateo`: solo el ámbito cuenta como propio (el cónyuge, solo en conjunta) y el
#     prorrateo entre progenitores es solo para descendientes y ascendientes (Asturias, art. 14 novodecies)
#   fija_por_familiar_discapacidad: `importe` por cada descendiente o ascendiente con
#     discapacidad que genera el mínimo por descendientes o ascendientes (Andalucía, art. 18.1)
#   requiere_familiar_discapacidad_conviviente: descendiente o ascendiente con mínimo y
#     discapacidad, o cónyuge (fuera del ámbito) con discapacidad y base imponible <= 8.000 €;
#   requiere_actividad_o_prestacion: trabajo (o pensión), actividades o desempleo (Madrid, 11 bis)
#   requiere_familiar_gastos_asistencia: alguno de ellos genera además el mínimo por gastos de
#     asistencia (ayuda de terceros, movilidad reducida o grado >= 65 %) (Andalucía, art. 18.3)
#   requiere_flag_contribuyente: <campo> o [<campo>, ...]: circunstancia(s) sí/no de la persona
#     (p. ej. alta_censo_primera_vez), junto con los demás requisitos personales; con una lista,
#     tienen que darse todas
#   base_gate: "menos_minimo_descendientes" -> base imponible − mínimo por descendientes (CLM, art. 9)
#   dependencia_vale (con requiere_discapacidad_contribuyente): también vale un grado de
#     dependencia reconocido (`dependencia`); familiar_dependencia (con
#     requiere_familiar_discapacidad_conviviente): también el familiar > 65 años con dependencia
#   excluye_hijos_con: <campo> (fija_por_hijo_nacido): esos hijos no cuentan (tienen otra
#     deducción incompatible, p. ej. adopcion_internacional en Andalucía, art. 11.5)
#   incompatible_con: [ids]: se aplica esta o las de la lista, la opción de mayor importe
#   requiere_conyuge_discapacidad_65_no_declarante: cónyuge con discapacidad >= 65 % que no
#     declara (en individual, no obligado a declarar) (Andalucía, art. 17)
#   solo_hijos_con: <campo> (fija_por_hijo): solo los descendientes con esa circunstancia (p. ej.
#     acogimiento_familiar); importes_por_orden e incremento_ambos_progenitores
#   multiple_solo_primer_anio (fija_por_hijo_nacido): el incremento por parto múltiple, solo el
#     año del nacimiento; incluye_acogidos: los menores en acogimiento familiar también cuentan
#   fija_por_unidad: `importe` por cada unidad de `campo` (admite fracciones); campo_del_hogar:
#     el campo se suma entre todos los declarantes
#   base_max_pct_base_liquidable (porcentaje_campo): tope de la base sobre la base liquidable
#   prorrateo_dias_descendientes: {campo, edad_max}: el límite se prorratea por los días del año con
#     descendientes de edad <= edad_max (`campo` del hijo: días; Illes Balears, art. 6 bis.5)
#   limite_prorratea_con_derecho (porcentaje_campo): en individual, el límite se reparte por mitades si
#     el otro declarante también tiene derecho (Illes Balears, art. 6 bis.4)
#   aplicar_al_final (porcentaje_campo): se aplica después de todas las demás (Madrid, art. 17 bis)
#   fija_por_ascendiente: edad_ascendiente_min, ascendiente_discapacidad (false/"65_mas"),
#     edad_ascendiente_min_discapacidad, requiere_minimo_ascendiente (ver el bloque del tipo)
#   tipo: "porcentaje_campos_hijo" -> varios campos por hijo con límite único por hijo
#     (campos, limite, limite_si_campo, primer_ciclo; ver el bloque del tipo)
#   limite_por_tramo_base: límite por hijo según el tramo de la base (porcentaje_campo[s]_hijo);
#     solo_descendientes_con_minimo, limite_global_hijos (ver los bloques de los tipos)
#   fija_por_hijo: orden_entre_todos_hijos, prorrata_dias_alta (`dias_alta_ss`)
#   fija_por_dependiente (Murcia), fija_por_familiar_cuidado (Cantabria),
#     fija_por_miembro_uf_discapacidad (Illes Balears): ver el bloque de cada tipo
#   fija_por_familiar_discapacidad: familiar_discapacidad_grado; fija_por_ascendiente:
#     excluye_familiar_discapacidad_grado
# Importe del k-ésimo hijo en `importes_por_orden`: la clave "k" o, si no está, la clave "N+"
# con el mayor N <= k (p. ej. { "1": 265, "2": 265, "3": 530, "4": 796, "5+": 928 }).
limite_tramo_base <- function(ltb, es_conj, b) {
  for (t in (if (es_conj) ltb$conjunta else ltb$individual))
    if (b <= t$hasta) return(t$limite)
  0
}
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
                                    minimo_contrib_desc = minimo,
                                    deducciones_estatales_autonomicas = 0,
                                    minimo_descendientes = 0) {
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
    # base LIQUIDABLE (general + ahorro) − mínimo del gravamen autonómico (0500 + 0510 − 0520;
    # Cantabria, art. 2 DL 62/2008)
    if (identical(g(d, "base_gate"), "liquidable_menos_minimo")) return(max(0, base_ind - minimo_autonomico))
    # base liquidable GENERAL (0500), aproximada como la liquidable total menos la base del ahorro
    # (La Rioja, art. 32: «base liquidable general sometida a tributación según el art. 50»)
    if (identical(g(d, "base_gate"), "liquidable_general")) return(max(0, base_ind - base_ahorro))
    # base imponible − (mínimo del contribuyente + mínimo por descendientes) (0435 + 0460 −
    # 0511 − 0513; Aragón, arts. 110-2 y 110-5)
    if (identical(g(d, "base_gate"), "menos_minimo_contribuyente_descendientes"))
      return(max(0, base_imp - minimo_contrib_desc))
    # base imponible − mínimo por descendientes (0435 + 0460 − 0513; Castilla-La Mancha, arts. 9 a
    # 9 quinquies Ley 8/2013)
    if (identical(g(d, "base_gate"), "menos_minimo_descendientes"))
      return(max(0, base_imp - minimo_descendientes))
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

  # Base imponible (general + ahorro) de una persona
  bi_persona <- function(p) { r <- agregar_rentas(list(p), P, "comun")
    r$base_imponible_general + r$base_imponible_ahorro }
  # Unidad familiar (art. 82.1 LIRPF): con cónyuge, los dos cónyuges y los hijos menores, se
  # declare como se declare; sin matrimonio, el contribuyente y los hijos menores que conviven
  # con él. En conjunta, la base es la de la declaración.
  decs_uf <- if (es_conj || identical(hogar$tipo_unidad_familiar, "biparental")) decs else ambito
  base_imponible_uf <- function(edad_max) {
    if (es_conj) return(base_imp)
    menores <- Filter(function(h) (h$edad %||% 99) <= edad_max, desc)
    sum(vapply(decs_uf, bi_persona, numeric(1))) +
      sum(vapply(menores, function(h) { b <- bi_persona(h); if (b > 0) b else (h$rentas_propias %||% 0) }, numeric(1)))
  }

  pasa_personales <- function(d, p) {
    edad <- p$edad %||% 40
    disc <- !identical(p$discapacidad %||% "no", "no")
    dg <- g(d, "requiere_discapacidad_grado")
    if (!is.null(dg) && !identical(p$discapacidad %||% "no", dg)) return(FALSE)
    if (!is.null(g(d,"edad_max")) && !is.null(g(d,"edad_min_alt"))) {
      # `exime_edad_discapacidad_grado`: solo ese grado exime de la edad (Cantabria, art. 2.1)
      ge <- g(d, "exime_edad_discapacidad_grado")
      disc_edad <- if (is.null(ge)) disc else identical(p$discapacidad %||% "no", ge)
      if (edad >= g(d,"edad_max") && edad < g(d,"edad_min_alt") && !disc_edad) return(FALSE)
    } else {
      if (!is.null(g(d,"edad_max")) && edad >= g(d,"edad_max")) return(FALSE)
      if (!is.null(g(d,"edad_min")) && edad <  g(d,"edad_min")) return(FALSE)
    }
    if (isTRUE(g(d,"requiere_discapacidad_contribuyente")) && !disc &&
        !(isTRUE(g(d,"dependencia_vale")) && isTRUE(p$dependencia))) return(FALSE)
    # una circunstancia o una lista de ellas (todas a la vez, p. ej. [primera_vivienda,
    # vivienda_protegida] en Extremadura, art. 8)
    for (rfc in unlist(g(d, "requiere_flag_contribuyente"))) if (!isTRUE(p[[rfc]])) return(FALSE)
    # `excluye_flag_contribuyente`: no puede tener esa circunstancia (CyL, art. 6: «no sean usuarios
    # de residencias públicas o concertadas de la Comunidad»)
    for (efc in unlist(g(d, "excluye_flag_contribuyente"))) if (isTRUE(p[[efc]])) return(FALSE)
    # `requiere_trabajo_o_actividad`: la persona obtiene rendimientos del trabajo (también
    # pensiones) o de actividades económicas (Aragón, art. 110-14)
    if (isTRUE(g(d,"requiere_trabajo_o_actividad")) && is.null(p$trabajo) && is.null(p$actividades)) return(FALSE)
    # `requiere_actividad_o_prestacion`: actividad por cuenta propia o ajena, pensión o prestación
    # por desempleo (trabajo, que incluye las pensiones, actividades o `desempleado`) (Madrid, art. 11 bis.4.c)
    if (isTRUE(g(d,"requiere_actividad_o_prestacion")) && is.null(p$trabajo) && is.null(p$actividades) &&
        !isTRUE(p$desempleado)) return(FALSE)
    TRUE
  }

  # Deducciones familiares: en individual con dos progenitores se reparten por mitades
  # (regla general de las leyes autonómicas). `prorratea_progenitores: false` lo impide.
  es_familiar <- function(d) {
    tipo <- g(d, "tipo")
    tipo %in% c("fija_por_hijo", "fija_por_hijo_nacido", "porcentaje_campo_hijo",
                "porcentaje_campos_hijo", "fija_por_ascendiente", "fija_por_familiar_discapacidad",
                "fija_por_persona_flag") ||
      (identical(tipo, "fija") && (!is.null(g(d,"requiere_familia_numerosa")) ||
         !is.null(g(d,"familia_numerosa_categoria")) || isTRUE(g(d,"requiere_monoparental")) ||
         !is.null(g(d,"descendientes_min")) || isTRUE(g(d,"requiere_dependiente_a_cargo")) ||
         isTRUE(g(d,"requiere_familiar_discapacidad_65")) || isTRUE(g(d,"requiere_parto_multiple")) ||
         !is.null(g(d,"requiere_hijo_con"))))
  }
  # Descendientes y ascendientes con discapacidad que dan derecho al mínimo por discapacidad
  # de la normativa estatal: los que generan el mínimo por descendientes o por ascendientes
  # (mismos filtros que minimo_personal_familiar(), R/04_minimos.R) y tienen discapacidad.
  # `gastos_asistencia = TRUE`: solo los que además generan el mínimo por gastos de
  # asistencia (ayuda de terceros, movilidad reducida o grado >= 65 %) (Andalucía, art. 18)
  familiares_discapacidad_minimo <- function(gastos_asistencia = FALSE) {
    md <- P$estatal$minimo_descendientes; ma <- P$estatal$minimo_ascendientes
    dd <- Filter(function(h) !identical(h$discapacidad %||% "no", "no") &&
                   (h$rentas_propias %||% 0) <= md$limite_rentas_descendiente, desc)
    aa <- Filter(function(a) !identical(a$discapacidad %||% "no", "no") &&
                   (a$rentas_propias %||% 0) <= ma$limite_rentas_ascendiente &&
                   (a$convivencia_meses %||% 12) >= 6, ascendientes(hogar))
    fam <- c(dd, aa)
    if (gastos_asistencia)
      fam <- Filter(function(p) isTRUE(p$ayuda_terceros) || isTRUE(p$movilidad_reducida) ||
                      identical(p$discapacidad, "65_mas"), fam)
    fam
  }

  # Descendientes que generan el mínimo por descendientes (mismo filtro que
  # minimo_personal_familiar(), R/04_minimos.R)
  descendientes_con_minimo <- function() {
    md <- P$estatal$minimo_descendientes
    Filter(function(h) (h$rentas_propias %||% 0) <= md$limite_rentas_descendiente &&
             ((h$edad %||% 99) < md$edad_maxima || !identical(h$discapacidad %||% "no", "no")), desc)
  }
  # Suma de las bases imponibles (general + ahorro) de los declarantes del hogar, declaren
  # individual o conjuntamente, y de los descendientes que generan el mínimo (Madrid, art. 14
  # DL 1/2010). Base de cada descendiente: la de sus rentas, si constan; si no, `rentas_propias`.
  base_progenitores_descendientes <- function() {
    bi <- function(p) { r <- agregar_rentas(list(p), P, "comun")
      r$base_imponible_general + r$base_imponible_ahorro }
    sum(vapply(decs, bi, numeric(1))) +
      sum(vapply(descendientes_con_minimo(), function(h) {
        b <- bi(h); if (b > 0) b else (h$rentas_propias %||% 0) }, numeric(1)))
  }

  prorratea <- function(d) {
    pp <- g(d, "prorratea_progenitores")
    if (is.null(pp)) es_familiar(d) else isTRUE(pp)
  }

  pasa_puertas <- function(d) {
    b <- base_puerta(d)
    # `base_ahorro_max`: la base imponible del ahorro no puede superar ese importe
    if (!is.null(g(d,"base_ahorro_max")) && base_ahorro > g(d,"base_ahorro_max")) return(FALSE)
    # `limite_base_mas_campo: {campo, max}`: la suma de bases imponibles (0435 + 0460) y de ese
    # campo de las personas del ámbito no puede pasar de `max` (Asturias, art. 12.5: anualidades
    # por alimentos exentas)
    lbc <- g(d, "limite_base_mas_campo")
    if (!is.null(lbc) && base_imp + sum(vapply(ambito, function(p) p[[lbc$campo]] %||% 0, numeric(1))) > lbc$max)
      return(FALSE)
    bmi <- g(d,"base_max_individual"); bmc <- g(d,"base_max_conjunta")
    # `base_max_municipio`: límites más altos si se reside en un municipio pequeño, y ninguno
    # para la familia numerosa si `sin_limite_familia_numerosa` (Extremadura, art. 12 bis)
    bm <- g(d, "base_max_municipio")
    if (!is.null(bm) && !is.null(hogar$municipio_habitantes) && hogar$municipio_habitantes <= bm$hab_max) {
      if (isTRUE(bm$sin_limite_familia_numerosa) && !identical(hogar$familia_numerosa %||% "no", "no")) {
        bmi <- NULL; bmc <- NULL
      } else { bmi <- bm$individual; bmc <- bm$conjunta }
    }
    if (!is.null(bmi) && !es_conj && b > bmi) return(FALSE)
    if (!is.null(bmc) &&  es_conj && b > bmc) return(FALSE)
    if (!is.null(g(d,"base_min_individual")) && !es_conj && b < g(d,"base_min_individual")) return(FALSE)
    if (!is.null(g(d,"base_min_conjunta"))   &&  es_conj && b < g(d,"base_min_conjunta"))   return(FALSE)
    e_uf <- g(d, "miembros_uf_hijos_edad_max") %||% 17   # Galicia (libros): hijos < 25 -> 24
    b_uf <- if (is.null(g(d,"base_max_unidad_familiar")) && is.null(g(d,"base_max_por_miembro_uf"))) 0
            else if (identical(g(d, "suma_bases"), "imponibles")) base_imponible_uf(e_uf) else base_uf
    if (!is.null(g(d,"base_max_unidad_familiar")) && b_uf > g(d,"base_max_unidad_familiar")) return(FALSE)
    # límite de la UF proporcional a sus miembros (Madrid, art. 18.2 DL 1/2010): miembros =
    # declarantes + descendientes menores de 18 (aproximación de la unidad familiar)
    bpm <- g(d, "base_max_por_miembro_uf")
    if (!is.null(bpm)) {
      n_uf <- length(decs_uf) + sum(vapply(desc, function(h) (h$edad %||% 99) <= e_uf, logical(1)))
      if (b_uf > bpm * n_uf) return(FALSE)
    }
    # `base_max_progenitores_descendientes`: suma de bases imponibles de los progenitores y de
    # los descendientes con mínimo (Madrid, art. 14); `descendientes_con_minimo_min`: número
    # mínimo de descendientes que generan el mínimo por descendientes
    # `requiere_conyuge_discapacidad_65_no_declarante`: cónyuge o pareja con discapacidad >= 65 %
    # que no presenta declaración individual (Andalucía, art. 17). En conjunta basta con que uno
    # de los dos la tenga; en individual, el otro declarante la tiene y no declara, lo que el
    # motor aproxima como «no obligado a declarar» (art. 96 LIRPF, R/14_obligacion.R).
    if (isTRUE(g(d, "requiere_conyuge_discapacidad_65_no_declarante"))) {
      d65 <- function(p) identical(p$discapacidad %||% "no", "65_mas")
      if (length(decs) < 2) return(FALSE)
      if (es_conj) { if (!any(vapply(decs, d65, logical(1)))) return(FALSE) }
      else {
        otros <- Filter(function(p) !((p$id %||% "") %in% ids_ambito), decs)
        if (!any(vapply(otros, function(p) d65(p) && !isTRUE(obligacion_declarar_persona(p, P)$obligado),
                        logical(1)))) return(FALSE)
      }
    }
    bpd <- g(d, "base_max_progenitores_descendientes")
    if (!is.null(bpd) && base_progenitores_descendientes() > bpd) return(FALSE)
    dcm <- g(d, "descendientes_con_minimo_min")
    if (!is.null(dcm) && length(descendientes_con_minimo()) < dcm) return(FALSE)
    if (isTRUE(g(d, "requiere_familia_numerosa_reciente")) &&
        !isTRUE(hogar$familia_numerosa_reciente)) return(FALSE)
    # `descendientes_edad_max_cuenta: E`: descendientes_min/max solo cuentan a los de edad <= E
    # (Galicia: «dos o más hijos menores de edad», «dos o más hijos de 3 o menos años»)
    emc <- g(d, "descendientes_edad_max_cuenta")
    # `descendientes_menores_o_disc_rentas_max: R`: en descendientes_min/max solo cuentan los
    # menores de edad o con discapacidad cuyas rentas anuales (`rentas_propias`) no pasan de R
    # (Asturias, art. 12.2: hijos menores, o mayores con discapacidad, con rentas <= 8.000 €)
    dmr <- g(d, "descendientes_menores_o_disc_rentas_max")
    # Con `dmr`, además (Asturias, art. 12): el descendiente tiene que convivir con el contribuyente
    # (`convivencia_meses` >= 6; con menos es custodia compartida, art. 12.6) o, sin convivir, estar
    # internado en un centro especializado (`hijo_sin_convivencia_flag`, art. 12.2.c); y la convivencia
    # con un descendiente que no da derecho y tiene rentas > `dmr` hace perder la deducción (art. 12.4)
    hsc <- g(d, "hijo_sin_convivencia_flag")
    conv_h <- function(h) (h$convivencia_meses %||% 12) >= 6
    interno_h <- function(h) !is.null(hsc) && isTRUE(h[[hsc]])
    cualifica_h <- function(h) ((h$edad %||% 99) < 18 || !identical(h$discapacidad %||% "no", "no")) &&
      (h$rentas_propias %||% 0) <= dmr && (conv_h(h) || interno_h(h))
    if (!is.null(dmr) && any(vapply(desc, function(h) conv_h(h) && !interno_h(h) && !cualifica_h(h) &&
                                    (h$rentas_propias %||% 0) > dmr, logical(1)))) return(FALSE)
    desc_n <- if (is.null(dmr)) desc else Filter(cualifica_h, desc)
    nd <- if (is.null(emc)) length(desc_n) else sum(vapply(desc_n, function(h) (h$edad %||% 99) <= emc, logical(1)))
    # `descendientes_sin_deduccion: <id>`: no cuentan los descendientes que dan derecho a
    # la deducción <id> de la misma lista, si esta pasa sus puertas (C. Valenciana, art.
    # 4.Uno.aa: los incrementos por despoblamiento son incompatibles con los de nacimiento)
    sd <- g(d, "descendientes_sin_deduccion")
    if (!is.null(sd)) {
      d2 <- Find(function(x) identical(g(x, "id"), sd), da$lista)
      if (!is.null(d2) && pasa_puertas(d2)) {
        v2 <- g(d2, "anios_ventana") %||% 1
        nd <- sum(vapply(desc_n, function(h) !((h$edad %||% 99) <= v2 - 1 || isTRUE(h$nacido_en_ejercicio)),
                         logical(1)))
      }
    }
    if (!is.null(g(d,"descendientes_min")) && nd < g(d,"descendientes_min")) return(FALSE)
    if (!is.null(g(d,"descendientes_max")) && nd > g(d,"descendientes_max")) return(FALSE)
    # con `prorrateo_dias_descendientes`, basta un día con derecho (también el del hijo que cumple
    # la edad en el año); sin él, un descendiente de edad <= descendiente_edad_max a 31-12
    pdd <- g(d, "prorrateo_dias_descendientes")
    if (!is.null(pdd)) { if (dias_descendientes(pdd) <= 0) return(FALSE) }
    else if (!is.null(g(d,"descendiente_edad_max")) &&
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
    # `requiere_hijo_con: <flag>`: algún descendiente con esa circunstancia (CyL, art. 4.4.c: hijos
    # de un parto múltiple o adopción simultánea de los dos años anteriores)
    rhc <- g(d, "requiere_hijo_con")
    if (!is.null(rhc) && !any(vapply(desc, function(h) isTRUE(h[[rhc]]), logical(1)))) return(FALSE)
    # algún descendiente o ascendiente que genera el mínimo por discapacidad y el de gastos de
    # asistencia (Andalucía, art. 18.3 Ley 5/2021)
    # `requiere_familiar_discapacidad_conviviente`: convive con un descendiente o ascendiente con
    # mínimo y discapacidad >= 33 %, o con el cónyuge (el otro declarante, fuera del ámbito
    # liquidado) con discapacidad >= 33 % y base imponible <= 8.000 € (Madrid, art. 11 bis.2.c y 3)
    # Con `familiar_dependencia` también el familiar > 65 años con grado de dependencia (letra b)
    # y, en las dos letras, el hermano que convive (`convive_hermano_dependiente`, del declarante)
    if (isTRUE(g(d, "requiere_familiar_discapacidad_conviviente"))) {
      cuida <- function(p) !identical(p$discapacidad %||% "no", "no") ||
        (isTRUE(g(d, "familiar_dependencia")) && isTRUE(p$dependencia) && (p$edad %||% 0) >= 65)
      otros <- Filter(function(p) !((p$id %||% "") %in% ids_ambito) && cuida(p) && (p$convivencia_meses %||% 12) >= 6 &&
                        bi_persona(p) <= P$estatal$minimo_descendientes$limite_rentas_descendiente, decs)
      ma <- P$estatal$minimo_ascendientes
      asc_min <- Filter(function(a) (a$rentas_propias %||% 0) <= ma$limite_rentas_ascendiente &&
                          ((a$edad %||% 0) >= ma$edad_minima || !identical(a$discapacidad %||% "no", "no")) &&
                          (a$convivencia_meses %||% 12) >= 6, ascendientes(hogar))
      hermano <- isTRUE(g(d, "familiar_dependencia")) &&
        any(vapply(ambito, function(p) isTRUE(p$convive_hermano_dependiente), logical(1)))
      if (!length(Filter(cuida, c(descendientes_con_minimo(), asc_min))) && !length(otros) && !hermano) return(FALSE)
    }
    if (isTRUE(g(d, "requiere_familiar_gastos_asistencia")) &&
        !length(familiares_discapacidad_minimo(gastos_asistencia = TRUE))) return(FALSE)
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

  # Días del año con derecho por los descendientes (`prorrateo_dias_descendientes: {campo,
  # edad_max}`; Illes Balears, art. 6 bis.5): el de edad <= edad_max a 31 de diciembre cuenta los
  # días de `campo` (si se ha nacido, adoptado o acogido en el año) o, sin el dato, el año entero;
  # el que cumple edad_max + 1 en el año, solo los días de `campo` (0 sin el dato). Factor: la
  # suma de días entre los del ejercicio, hasta 1 (prorratear no puede subir el límite).
  dias_descendientes <- function(pdd) {
    dias_ej <- dias_ejercicio(P$meta$ejercicio)
    sum(vapply(desc, function(h) {
      e <- h$edad %||% 99; v <- h[[pdd$campo]]
      if (e <= pdd$edad_max) min(dias_ej, if (!is.null(v) && v > 0) v else dias_ej)
      else if (e == pdd$edad_max + 1) min(dias_ej, max(0, v %||% 0))
      else 0
    }, numeric(1)))
  }
  factor_dias_descendientes <- function(pdd)
    min(1, dias_descendientes(pdd) / dias_ejercicio(P$meta$ejercicio))

  # `limite_prorratea_con_derecho`: el otro declarante (individual) también tiene derecho a la
  # deducción: ha pagado gasto propio (`campo`), obtiene rendimientos del trabajo o de actividades
  # si se exigen, y su base imponible (0435 + 0460) no pasa del límite individual.
  otro_con_derecho <- function(d) {
    otros <- Filter(function(p) !((p$id %||% "") %in% ids_ambito), decs)
    bmi <- g(d, "base_max_individual")
    any(vapply(otros, function(p) (p[[g(d, "campo")]] %||% 0) > 0 &&
                 (!isTRUE(g(d, "requiere_trabajo_o_actividad")) || !is.null(p$trabajo) || !is.null(p$actividades)) &&
                 (is.null(bmi) || bi_persona(p) <= bmi), logical(1)))
  }

  # Candidatos de la 1ª pasada; `grupo` agrupa variantes excluyentes de una misma
  # deducción (p. ej. alquiler general / joven / discapacidad): se aplica la mayor.
  cand <- list()
  usado_comp <- list(); usado_base <- list()   # topes compartidos entre deducciones (ver abajo)
  for (d in da$lista) {
    if (isTRUE(g(d, "aplicar_al_final"))) next
    if (!pasa_puertas(d)) next
    tipo <- g(d, "tipo"); val <- 0; por_hijo <- list()
    porc <- g(d, "porcentaje") %||% 0
    lim  <- if (es_conj && !is.null(g(d, "limite_conjunta"))) g(d, "limite_conjunta") else g(d, "limite")
    campo <- g(d, "campo") %||% ""
    # `limite_familia_numerosa_o_monoparental`: límite distinto para la familia numerosa o
    # monoparental (C. Valenciana, art. 4.Uno.ac).1); `limite_por_contribuyente`: en conjunta, un
    # límite por cada declarante (ac, «el límite de deducción se establecerá por contribuyente»)
    lfm <- g(d, "limite_familia_numerosa_o_monoparental")
    if (!is.null(lfm) && !is.null(lim) &&
        (!identical(hogar$familia_numerosa %||% "no", "no") || identical(hogar$tipo_unidad_familiar, "monoparental")))
      lim <- lfm
    if (isTRUE(g(d, "limite_por_contribuyente")) && es_conj && !is.null(lim)) lim <- lim * length(ambito)
    # `limite_por_tramo_base: {individual: [{hasta, limite}], conjunta: [...]}`: el límite (por hijo)
    # depende del tramo de la base de la puerta; por encima del último tramo, 0 (Asturias, art. 14 ter;
    # Aragón, art. 110-11; Castilla-La Mancha, art. 3)
    ltb <- g(d, "limite_por_tramo_base")
    if (!is.null(ltb)) lim <- limite_tramo_base(ltb, es_conj, base_puerta(d))
    ft <- factor_taper(d)
    taper_en_limite <- tipo %in% c("porcentaje_campo", "porcentaje_campo_hijo") && !is.null(lim)
    if (taper_en_limite) lim <- lim * ft
    # `prorrateo_dias_descendientes: {campo, edad_max}`: el límite se prorratea por la suma de los
    # días del año en que los descendientes han tenido edad <= edad_max (Illes Balears, art. 6 bis.5)
    pdd <- g(d, "prorrateo_dias_descendientes")
    if (!is.null(pdd) && !is.null(lim)) lim <- lim * factor_dias_descendientes(pdd)
    # `limite_prorratea_con_derecho`: en individual, si el otro declarante también tiene derecho a
    # la deducción, el límite se reparte por partes iguales (Illes Balears, art. 6 bis.4)
    if (isTRUE(g(d, "limite_prorratea_con_derecho")) && ind_compartido && !is.null(lim) &&
        otro_con_derecho(d)) lim <- lim / 2

    if (identical(tipo, "fija")) {
      val <- g(d, "importe") %||% 0
      # `por_declarante_en_conjunta`: en conjunta, una vez por cada cónyuge que cumple los
      # requisitos personales (Aragón, arts. 110-14 y 160-2.8)
      if (isTRUE(g(d, "por_declarante_en_conjunta")) && es_conj)
        val <- val * sum(vapply(ambito, function(p) pasa_personales(d, p), logical(1)))

    } else if (identical(tipo, "porcentaje_campo")) {
      # gasto propio de las personas del ámbito; el que figura en hijos/ascendientes se
      # reparte entre los progenitores en individual
      # `campos_adicionales`: otros campos que suman a la base (p. ej. lo no deducido de años
      # anteriores por exceder el límite; Cantabria, art. 2.3)
      campos_base <- c(campo, unlist(g(d, "campos_adicionales")))
      base <- sum(vapply(hogar$miembros, function(m) {
        v <- sum(vapply(campos_base, function(cb) m[[cb]] %||% 0, numeric(1)))
        es_decl <- (m$rol %||% "") %in% c("declarante", "conyuge")
        # `gasto_solo_de_quien_cumple`: solo cuenta el gasto del declarante que cumple los
        # requisitos personales (p. ej. la edad; Madrid, art. 12: «será este contribuyente el
        # único que pueda aplicar la deducción»)
        if (es_decl) { if ((m$id %||% "") %in% ids_ambito &&
                           (!isTRUE(g(d, "gasto_solo_de_quien_cumple")) || pasa_personales(d, m))) v else 0 }
        else if (ind_compartido) v / n_prog else v
      }, numeric(1)))
      gasto_bruto <- base
      # `pagos_min_pct_base_imponible`: solo hay deducción si el gasto supera ese porcentaje
      # de la base imponible general + la del ahorro (0435 + 0460) (Madrid, art. 8: 20 %)
      umb <- g(d, "pagos_min_pct_base_imponible")
      if (!is.null(umb) && !(base > umb * base_imp)) base <- 0
      vmb <- g(d, "valor_max_base")
      if (!is.null(vmb) && base > vmb) base <- 0
      bpu <- g(d, "base_maxima_por_unidad")
      if (!is.null(bpu))
        base <- min(base, sum(vapply(names(bpu), function(cu)
          bpu[[cu]] * sum(vapply(ambito, function(p) p[[cu]] %||% 0, numeric(1))), numeric(1))))
      if (!is.null(g(d,"base_maxima"))) base <- min(base, g(d,"base_maxima"))
      bpl <- g(d, "base_max_pct_base_liquidable")   # p. ej. donativos: 10 % de la base liquidable
      if (!is.null(bpl)) base <- min(base, bpl * base_total)
      # `base_max_compartida: {clave, pct_base_liquidable, con_donativos_estatales}`: la suma de
      # las bases de las deducciones con la misma clave (y, si se indica, la de los donativos
      # estatales del art. 68.3 LIRPF) no pasa de ese % de la base liquidable (Cantabria, art. 2.4)
      bmc <- g(d, "base_max_compartida")
      if (!is.null(bmc)) {
        est <- if (isTRUE(bmc$con_donativos_estatales))
          sum(vapply(ambito, function(p) p$donativos %||% 0, numeric(1))) else 0
        usado <- usado_base[[bmc$clave]] %||% 0
        base <- min(base, max(0, bmc$pct_base_liquidable * base_total - est - usado))
        usado_base[[bmc$clave]] <- usado + base
      }
      val <- base * porc
      # `incremento_limite_discapacidad_65`: el límite sube ese importe por cada contribuyente
      # del ámbito con discapacidad >= 65 % (Cantabria, arts. 2.3 y 2.7)
      ild <- g(d, "incremento_limite_discapacidad_65")
      if (!is.null(ild) && !is.null(lim))
        lim <- lim + ild * sum(vapply(ambito, function(p) identical(p$discapacidad %||% "no", "65_mas"), logical(1)))
      # `limite_por_hijo_adicional`: el límite sube ese importe por cada descendiente a partir
      # del segundo; en individual con dos progenitores el límite se reparte (Canarias, art. 7 bis)
      lpa <- g(d, "limite_por_hijo_adicional")
      if (!is.null(lpa) && !is.null(lim)) {
        lim <- lim + max(0, length(desc) - 1) * lpa
        if (ind_compartido) lim <- lim / n_prog
      }
      # `minora_deduccion_estatal_da58`: el límite baja en lo que da la deducción estatal de la DA 58.ª
      # LIRPF por el mismo vehículo, la de este ejercicio (`vehiculo_da58`) y la ya practicada en otro
      # (`deduccion_da58_otro_ejercicio`) (CyL, art. 9.g: «minorará el importe máximo de 4.000 euros»)
      if (isTRUE(g(d, "minora_deduccion_estatal_da58")) && !is.null(lim))
        lim <- max(0, lim - sum(vapply(ambito, function(p)
          da58_vehiculo(p, P) + (p$deduccion_da58_otro_ejercicio %||% 0), numeric(1))))
      if (isTRUE(g(d, "minora_incremento_guarderia_estatal"))) {
        inc_g <- maternidad_estatal(hogar, P, modo, declarante_id)$incremento_guarderia
        if (!is.null(lim)) lim <- max(0, lim - inc_g)
        val <- min(val, max(0, base * porc - inc_g))
      }
      # `limite_por_declarante_en_conjunta`: en conjunta, el límite vale para cada cónyuge que
      # cumple los requisitos personales, sobre su propio gasto (Asturias, art. 14 sexdecies:
      # «para cada uno de ellos y no por declaración»)
      if (isTRUE(g(d, "limite_por_declarante_en_conjunta")) && es_conj && !is.null(lim))
        val <- min(val, sum(vapply(ambito, function(p) if (pasa_personales(d, p))
          min(porc * (p[[campo]] %||% 0), lim) else 0, numeric(1))))
      if (!is.null(lim) && !(isTRUE(g(d, "limite_por_declarante_en_conjunta")) && es_conj)) val <- min(val, lim)
      # `limite_neto_ayudas: <campo>`: la deducción no pasa de lo pagado menos las ayudas públicas
      # recibidas por ese concepto (CyL, art. 7.5: alquiler de jóvenes)
      lna <- g(d, "limite_neto_ayudas")
      if (!is.null(lna))
        val <- min(val, max(0, gasto_bruto - sum(vapply(ambito, function(p) p[[lna]] %||% 0, numeric(1)))))
      tpc <- g(d, "limite_pct_cuota_autonomica")
      if (!is.null(tpc) && !is.na(cuota_integra_autonomica))
        val <- min(val, cuota_integra_autonomica * tpc)

    } else if (identical(tipo, "porcentaje_campo_hijo")) {
      # `prorrata_meses_edad_hijo: E`: el hijo que tiene esa edad a 31-12 (el año en que cumple E) cuenta
      # por los meses hasta su cumpleaños, `mes_nacimiento` incluido, sobre 12 (0 si no se informa), y la
      # deducción y su límite se reducen en esa proporción; `campo_ayudas`: ayudas percibidas por ese
      # hijo, que minoran la deducción una vez aplicado el límite (Asturias, art. 14 bis.4 y 5)
      pme <- g(d, "prorrata_meses_edad_hijo"); campo_ay <- g(d, "campo_ayudas")
      # `solo_descendientes_con_minimo`: solo los hijos que generan el mínimo por descendientes (Aragón, art. 110-11)
      for (h in (if (isTRUE(g(d, "solo_descendientes_con_minimo"))) descendientes_con_minimo() else desc)) {
        if (!is.null(g(d,"edad_hijo_max")) && (h$edad %||% 99) > g(d,"edad_hijo_max")) next
        # `edad_hijo_min`: el año en que el hijo cumple esa edad (Castilla-La Mancha, art. 3 bis.3)
        if (!is.null(g(d,"edad_hijo_min")) && (h$edad %||% 99) < g(d,"edad_hijo_min")) next
        fh <- if (!is.null(pme) && identical(as.numeric(h$edad %||% 99), as.numeric(pme)))
          min(12, max(0, h$mes_nacimiento %||% 0)) / 12 else 1
        v <- (h[[campo]] %||% 0) * porc
        if (!is.null(lim)) v <- min(v, lim)
        v <- v * fh
        if (!is.null(campo_ay)) v <- max(0, v - (h[[campo_ay]] %||% 0))
        if (!is.null(g(d, "incompatible_por_hijo_con"))) por_hijo[[as.character(h$id %||% length(por_hijo))]] <- v
        val <- val + v
      }

    } else if (identical(tipo, "porcentaje_campos_hijo")) {
      # varios gastos por hijo, cada uno con su porcentaje (`campos: {campo: porcentaje}`),
      # y un único límite por hijo: `limite`, que sube a `limite_si_campo$limite` si el hijo
      # tiene gasto en `limite_si_campo$campo`; `primer_ciclo`: hasta `edad_hijo_max` solo
      # cuentan sus `campos` y el límite es el suyo (Madrid, art. 11 DL 1/2010)
      # `solo_descendientes_con_minimo` y `edad_hijo_min` como en porcentaje_campo_hijo; `limite_global_hijos`:
      # el límite por hijo se multiplica por los hijos con gasto y se aplica a la suma, y `campo_ayudas`
      # (de los hijos) minora el total (Castilla-La Mancha, art. 3.3)
      cp <- g(d, "campos"); lsc <- g(d, "limite_si_campo"); pc <- g(d, "primer_ciclo")
      lgh <- isTRUE(g(d, "limite_global_hijos")); n_con_gasto <- 0; ayudas_h <- 0
      for (h in (if (isTRUE(g(d, "solo_descendientes_con_minimo"))) descendientes_con_minimo() else desc)) {
        if (!is.null(g(d,"edad_hijo_max")) && (h$edad %||% 99) > g(d,"edad_hijo_max")) next
        if (!is.null(g(d,"edad_hijo_min")) && (h$edad %||% 99) < g(d,"edad_hijo_min")) next
        en_pc <- !is.null(pc) && (h$edad %||% 99) <= pc$edad_hijo_max
        usados <- if (en_pc) unlist(pc$campos) else names(cp)
        v <- sum(vapply(usados, function(k) (h[[k]] %||% 0) * cp[[k]], numeric(1)))
        l <- if (en_pc) pc$limite
             else if (!is.null(lsc) && (h[[lsc$campo]] %||% 0) > 0) lsc$limite
             else lim
        if (lgh) { if (v > 0) n_con_gasto <- n_con_gasto + 1 }
        else if (!is.null(l)) v <- min(v, l)
        if (!is.null(g(d, "campo_ayudas"))) ayudas_h <- ayudas_h + (h[[g(d, "campo_ayudas")]] %||% 0)
        val <- val + v
      }
      if (lgh && !is.null(lim)) val <- min(val, lim * n_con_gasto)
      val <- max(0, val - ayudas_h)

    } else if (identical(tipo, "fija_por_hijo_nacido")) {
      ventana <- (g(d,"anios_ventana") %||% 1)
      # `anios_ventana_desde: N`: la ventana empieza en el N-ésimo ejercicio (edad >= N − 1),
      # p. ej. los dos años siguientes al nacimiento (Galicia, art. 5.Dos.2)
      desde <- g(d, "anios_ventana_desde") %||% 1
      es_nacido <- function(h) {
        # el menor en acogimiento familiar no es un hijo nacido o adoptado
        if (isTRUE(h$acogimiento_familiar) && !isTRUE(g(d, "incluye_acogidos"))) return(FALSE)
        # `excluye_hijos_con: <campo>`: ese hijo no cuenta aquí porque tiene su propia deducción,
        # incompatible con esta (Andalucía, art. 11.5: adopción internacional del art. 12)
        exh <- g(d, "excluye_hijos_con")
        if (!is.null(exh) && isTRUE(h[[exh]])) return(FALSE)
        if (desde > 1) return(!isTRUE(h$nacido_en_ejercicio) && (h$edad %||% 99) >= desde - 1 &&
                                (h$edad %||% 99) <= ventana - 1)
        (h$edad %||% 99) <= ventana - 1 || isTRUE(h$nacido_en_ejercicio)
      }
      # `duplica_hijo_discapacidad`: x2 por cada hijo con discapacidad >= 33 % (Galicia 5.Dos.4)
      f_hijo <- function(h) if (isTRUE(g(d, "duplica_hijo_discapacidad")) &&
                                 !identical(h$discapacidad %||% "no", "no")) 2 else 1
      nacidos <- Filter(es_nacido, desc)
      ipo <- g(d, "importes_por_orden")
      if (!is.null(ipo)) {
        ord <- order(vapply(desc, function(h) -(h$edad %||% 0), numeric(1)))
        for (k in seq_along(desc)) if (es_nacido(desc[[ord[k]]])) {
          val <- val + importe_por_orden(ipo, k) * f_hijo(desc[[ord[k]]])
        }
        # `incremento_discapacidad_posterior: <flag>`: el hijo nacido en un ejercicio anterior (menor
        # de cinco años) cuya discapacidad >= 33 % se reconoce en este ejercicio: se practica ahora el
        # incremento (una vez más el importe) con el orden que tiene entre los hijos (CyL, art. 4.3)
        idp <- g(d, "incremento_discapacidad_posterior")
        if (!is.null(idp)) for (k in seq_along(desc)) {
          h <- desc[[ord[k]]]
          if (isTRUE(h[[idp]]) && !identical(h$discapacidad %||% "no", "no") && !es_nacido(h) &&
              (h$edad %||% 99) <= 4 && !isTRUE(h$acogimiento_familiar) &&
              !(!is.null(g(d, "excluye_hijos_con")) && isTRUE(h[[g(d, "excluye_hijos_con")]])))
            val <- val + importe_por_orden(ipo, k)
        }
        # con importes por orden, el incremento por parto múltiple solo si se fija
        # `importe_multiple` (La Rioja, art. 32.1: 60 € más por cada hijo)
        im_o <- g(d, "importe_multiple")
        if (!is.null(im_o) && isTRUE(hogar$parto_multiple))
          val <- val + if (isTRUE(g(d, "multiple_por_hijo"))) im_o * length(nacidos) else im_o
      } else {
        imp_h <- if (es_conj && !is.null(g(d,"importe_conjunta"))) g(d,"importe_conjunta") else (g(d,"importe") %||% 0)
        val <- sum(vapply(nacidos, function(h) imp_h * f_hijo(h), numeric(1)))
        if (isTRUE(hogar$parto_multiple)) {
          im <- g(d,"importe_multiple") %||% imp_h
          # `multiple_por_hijo`: el incremento es por cada hijo nacido en el parto múltiple,
          # no una sola vez por el hogar (p. ej. Andalucía, art. 11.3 Ley 5/2021)
          # `multiple_solo_primer_anio`: solo por los nacidos en el ejercicio (Madrid, art. 4)
          nac_m <- if (isTRUE(g(d, "multiple_solo_primer_anio")))
            Filter(function(h) (h$edad %||% 99) == 0 || isTRUE(h$nacido_en_ejercicio), nacidos) else nacidos
          # con `duplica_hijo_discapacidad` el incremento también se duplica por cada hijo con
          # discapacidad >= 33 %: la ley duplica «las cuantías» (Galicia, art. 5.Dos.4: 360 -> 720)
          n_m <- if (isTRUE(g(d, "duplica_hijo_discapacidad")))
            sum(vapply(nac_m, f_hijo, numeric(1))) else length(nac_m)
          val <- val + if (isTRUE(g(d, "multiple_por_hijo"))) im * n_m else im
        }
        # `importes_parto_multiple`: importe TOTAL según el número de hijos del parto o adopción
        # múltiple ({ "2": 500, "3+": 900 }); sustituye al cálculo anterior (Castilla-La Mancha,
        # art. 1 Ley 8/2013: 100 / 500 / 900 € por partos de uno, dos, tres o más hijos)
        ipm <- g(d, "importes_parto_multiple")
        if (!is.null(ipm) && isTRUE(hogar$parto_multiple) && length(nacidos) >= 2)
          val <- importe_por_orden(ipm, length(nacidos))
      }

    } else if (identical(tipo, "fija_por_hijo")) {
      hh <- Filter(function(h) (is.null(g(d,"edad_hijo_min")) || (h$edad %||% 99) >= g(d,"edad_hijo_min")) &&
                               (is.null(g(d,"edad_hijo_max")) || (h$edad %||% 99) <= g(d,"edad_hijo_max")) &&
                               (is.null(g(d,"solo_hijos_con")) || isTRUE(h[[g(d,"solo_hijos_con")]])) &&
                               !any(vapply(unlist(g(d,"excluye_hijos_con")), function(f) isTRUE(h[[f]]), logical(1))),
                 if (isTRUE(g(d, "solo_descendientes_con_minimo"))) descendientes_con_minimo() else desc)
      # `hijos_desde_orden: N`: solo cuentan a partir del N-ésimo (p. ej. 1.000 € desde el sexto)
      n_h <- max(0, length(hh) - ((g(d, "hijos_desde_orden") %||% 1) - 1))
      if (isTRUE(g(d, "duplica_hijo_discapacidad")))   # cada hijo con discapacidad >= 33 % cuenta dos veces
        n_h <- n_h + sum(vapply(utils::tail(hh, n_h), function(h) !identical(h$discapacidad %||% "no", "no"), logical(1)))
      val <- n_h * (g(d,"importe") %||% 0)
      # importes según el orden (Madrid, art. 6: 1.º, 2.º y 3.º o sucesivos menores acogidos)
      ipo_h <- g(d, "importes_por_orden")
      if (!is.null(ipo_h)) val <- sum(vapply(seq_along(hh), function(k) importe_por_orden(ipo_h, k), numeric(1)))
      # `orden_entre_todos_hijos`: el orden de cada hijo es el de nacimiento entre TODOS los descendientes,
      # den derecho o no (Murcia, art. 1.Catorce; Manual: «computándose todos ellos»)
      if (!is.null(ipo_h) && isTRUE(g(d, "orden_entre_todos_hijos"))) {
        rk <- rank(-vapply(desc, function(h) as.numeric(h$edad %||% 99), numeric(1)), ties.method = "first")
        val <- sum(vapply(seq_along(desc), function(k) {
          h <- desc[[k]]
          if (any(vapply(hh, function(x) identical(x, h), logical(1)))) importe_por_orden(ipo_h, rk[k]) else 0
        }, numeric(1)))
      }
      # `prorrata_dias_alta`: proporcional a los días de alta en la Seguridad Social o mutualidad
      # (`dias_alta_ss` de quien cumple; el año entero si no se informa) (Murcia, art. 1.Catorce.4)
      if (isTRUE(g(d, "prorrata_dias_alta"))) {
        dej <- dias_ejercicio(P$meta$ejercicio)
        quien <- Filter(function(p) pasa_personales(d, p), ambito)
        val <- val * max(0, vapply(quien, function(p) min(dej, max(0, p$dias_alta_ss %||% dej)), numeric(1))) / dej
      }
      # `meses_edad_rango: [a, b]`: por los meses en que el hijo tiene de a a b años el último día del mes
      # (cumpleaños en `mes_nacimiento`: ese mes ya cuenta la edad nueva; sin el dato, el año en que cumple
      # a o b + 1 no cuenta) (C. Valenciana, art. 4.Uno.f: «mayor de tres años y menor de cinco años»)
      mer <- unlist(g(d, "meses_edad_rango"))
      if (!is.null(mer)) val <- sum(vapply(hh, function(h) {
        e <- h$edad %||% 99; m <- h$mes_nacimiento %||% 0
        meses <- if (e > mer[1] && e <= mer[2]) 12
                 else if (e == mer[1]) (if (m >= 1) 13 - m else 0)
                 else if (e == mer[2] + 1) (if (m >= 1) m - 1 else 0) else 0
        (g(d, "importe") %||% 0) * meses / 12
      }, numeric(1)))
      # el hijo convive con los dos progenitores: incremento (Madrid, art. 5: 50 %)
      iap <- g(d, "incremento_ambos_progenitores")
      if (!is.null(iap) && n_prog > 1) val <- val * (1 + iap)
      # reparto por hijo, para la incompatibilidad hijo a hijo (`incompatible_por_hijo_con`)
      if (length(hh)) for (h in hh) por_hijo[[as.character(h$id %||% length(por_hijo))]] <- val / length(hh)

    } else if (identical(tipo, "fija_por_unidad")) {
      # `importe` por cada unidad de `campo` (viviendas, personas acogidas); una vivienda de la
      # que se tiene la mitad son 0,5 unidades
      quien_u <- if (isTRUE(g(d, "campo_del_hogar"))) decs else ambito
      val <- (g(d, "importe") %||% 0) * sum(vapply(quien_u, function(p) p[[campo]] %||% 0, numeric(1)))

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
      # `excluye_familiar_discapacidad_grado`: no cuenta el ascendiente que da derecho al mínimo por
      # discapacidad con ese grado (tiene otra deducción preferente; Castilla-La Mancha, art. 5)
      efd <- g(d, "excluye_familiar_discapacidad_grado")
      if (!is.null(efd)) {
        fam_d <- Filter(function(p) identical(p$discapacidad %||% "no", efd), familiares_discapacidad_minimo())
        asc <- Filter(function(a) !any(vapply(fam_d, function(x) identical(x, a), logical(1))), asc)
      }
      cuenta <- sum(vapply(asc, function(a) {
        disc <- a$discapacidad %||% "no"
        por_disc <- !identical(disc, "no") && !isFALSE(ad) && (is.null(ad) || identical(disc, ad)) &&
          (a$edad %||% 0) >= (g(d, "edad_ascendiente_min_discapacidad") %||% 0)
        (a$edad %||% 0) >= (g(d,"edad_ascendiente_min") %||% 65) || por_disc
      }, logical(1)))
      val <- cuenta * (g(d,"importe") %||% 0)

    } else if (identical(tipo, "fija_por_persona_flag")) {
      # `importe` por cada persona del núcleo familiar con `flag: TRUE`: los declarantes del
      # hogar y los descendientes y ascendientes que generan el mínimo (Andalucía, art. 22
      # quater: enfermedad celíaca). Familiar: en individual con dos declarantes, a partes
      # iguales (los dos tienen derecho por cada persona del núcleo)
      fl <- g(d, "flag")
      ma <- P$estatal$minimo_ascendientes
      asc_min <- Filter(function(a) (a$rentas_propias %||% 0) <= ma$limite_rentas_ascendiente &&
                          ((a$edad %||% 0) >= ma$edad_minima || !identical(a$discapacidad %||% "no", "no")) &&
                          (a$convivencia_meses %||% 12) >= 6, ascendientes(hogar))
      nucleo <- c(decs, descendientes_con_minimo(), asc_min)
      val <- sum(vapply(nucleo, function(p) isTRUE(p[[fl]]), logical(1))) * (g(d, "importe") %||% 0)
      # `propio_sin_prorrateo: true` (con `prorratea_progenitores: false`): el contribuyente cuenta
      # a sí mismo, y a su cónyuge solo en conjunta (los del ámbito); su flag no se reparte, solo
      # el de los descendientes y ascendientes, a partes iguales entre los progenitores que
      # declaran por separado (Asturias, art. 14 novodecies)
      if (isTRUE(g(d, "propio_sin_prorrateo"))) {
        nf <- function(l) sum(vapply(l, function(p) isTRUE(p[[fl]]), logical(1)))
        val <- (nf(ambito) + nf(c(descendientes_con_minimo(), asc_min)) / (if (ind_compartido) n_prog else 1)) *
          (g(d, "importe") %||% 0)
      }

    } else if (identical(tipo, "fija_por_familiar_discapacidad")) {
      # `importe` por cada descendiente o ascendiente que da derecho al mínimo por
      # discapacidad (Andalucía, art. 18.1 Ley 5/2021); familiar: se prorratea
      # `familiar_discapacidad_grado`: solo los de ese grado (Castilla-La Mancha, art. 5: >= 65 %)
      fdg <- g(d, "familiar_discapacidad_grado")
      fam <- familiares_discapacidad_minimo()
      if (!is.null(fdg)) fam <- Filter(function(p) identical(p$discapacidad %||% "no", fdg), fam)
      val <- length(fam) * (g(d, "importe") %||% 0)

    } else if (identical(tipo, "fija_por_dependiente")) {
      # `importe` por cada persona dependiente que convive con el contribuyente más de 183 días
      # (`convivencia_meses` >= 6): ascendiente de `edad_ascendiente_min` años o más, o ascendiente o
      # descendiente con discapacidad `discapacidad_grado`; `excluye_hijos_edad_max`: esos descendientes
      # ya cuentan como hijos en otra cuantía de la misma deducción (Murcia, art. 1.Catorce.3 y 5)
      dg <- g(d, "discapacidad_grado") %||% "65_mas"; ehm <- g(d, "excluye_hijos_edad_max")
      conv <- function(p) (p$convivencia_meses %||% 12) >= 6
      na <- sum(vapply(ascendientes(hogar), function(a) conv(a) &&
        ((a$edad %||% 0) >= (g(d, "edad_ascendiente_min") %||% 75) || identical(a$discapacidad %||% "no", dg)), logical(1)))
      nd <- sum(vapply(desc, function(h) conv(h) && identical(h$discapacidad %||% "no", dg) &&
        (is.null(ehm) || (h$edad %||% 99) > ehm), logical(1)))
      val <- (na + nd) * (g(d, "importe") %||% 0)

    } else if (identical(tipo, "fija_por_familiar_cuidado")) {
      # `importe` por cada familiar (Cantabria, art. 2.2): descendiente de `desc_edad_max` años o menos,
      # ascendiente de `asc_edad_min` o más, y ascendiente, descendiente o cónyuge con discapacidad
      # `discapacidad_grado` (otro `importe` más: cuentan las dos condiciones); convivencia de más de
      # 183 días (no se exige a los menores de tres años) y rentas de hasta `rentas_max`
      # (`rentas_max_discapacidad` con discapacidad). `excluye_hijos_de: <id>`: los hijos con derecho a
      # esa deducción (nacimiento, dentro de su `anios_ventana`) no cuentan por la edad.
      imp <- g(d, "importe") %||% 0; dg <- g(d, "discapacidad_grado") %||% "65_mas"
      conv <- function(p) (p$convivencia_meses %||% 12) >= 6
      dis <- function(p) identical(p$discapacidad %||% "no", dg)
      rmax <- function(p) if (dis(p)) g(d, "rentas_max_discapacidad") else g(d, "rentas_max")
      rent_ok <- function(p) is.null(rmax(p)) || (p$rentas_propias %||% 0) <= rmax(p)
      ehd <- g(d, "excluye_hijos_de"); v_nac <- -1
      if (!is.null(ehd)) {
        d2 <- Find(function(x) identical(g(x, "id"), ehd), da$lista)
        if (!is.null(d2) && pasa_puertas(d2)) v_nac <- (g(d2, "anios_ventana") %||% 1) - 1
      }
      n <- 0
      for (h in desc) {
        e <- h$edad %||% 99
        if (!rent_ok(h)) next
        # el hijo con discapacidad no pierde la cuantía por edad (no hay incompatibilidad para él)
        if (e <= (g(d, "desc_edad_max") %||% 2) && (dis(h) || !(v_nac >= 0 && e <= v_nac))) n <- n + 1
        if (dis(h) && (conv(h) || e <= (g(d, "desc_edad_max") %||% 2))) n <- n + 1
      }
      for (a in ascendientes(hogar)) {
        if (!rent_ok(a) || !conv(a)) next
        if ((a$edad %||% 0) >= (g(d, "asc_edad_min") %||% 70)) n <- n + 1
        if (dis(a)) n <- n + 1
      }
      # cónyuge con discapacidad: el otro declarante (en conjunta, cada uno lo es del otro)
      cony <- if (es_conj) decs else Filter(function(p) !((p$id %||% "") %in% ids_ambito), decs)
      # el cónyuge solo da derecho a su pareja: no se reparte (se compensa el reparto general de abajo)
      n_c <- sum(vapply(cony, function(p) dis(p) && conv(p) &&
        (is.null(g(d, "rentas_max_discapacidad")) || bi_persona(p) <= g(d, "rentas_max_discapacidad")), logical(1)))
      val <- (n + n_c * (if (prorratea(d) && ind_compartido) n_prog else 1)) * imp

    } else if (identical(tipo, "fija_por_miembro_uf_discapacidad")) {
      # por cada contribuyente y miembro de la unidad familiar con discapacidad (los declarantes del
      # hogar, también el cónyuge que declara por separado, y los hijos de `edad_hijo_max` años o
      # menos): `importes` por grado ("33_64", "65_mas") y `importe_flag` si tiene `flag` (discapacidad
      # psíquica >= 33 %) (Illes Balears, art. 6)
      imps <- g(d, "importes"); fl <- g(d, "flag")
      miembros_uf <- c(decs, Filter(function(h) (h$edad %||% 99) <= (g(d, "edad_hijo_max") %||% 17), desc))
      val <- sum(vapply(miembros_uf, function(p) {
        di <- p$discapacidad %||% "no"
        if (identical(di, "no")) return(0)
        if (!is.null(fl) && isTRUE(p[[fl]])) return(max(g(d, "importe_flag") %||% 0, imps[[di]] %||% 0))
        imps[[di]] %||% 0
      }, numeric(1)))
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
    # `limite_compartido: {clave, importe}`: la suma de las deducciones con la misma clave no
    # pasa de ese importe (por unidad familiar; se reparte después si prorratea). Cantabria,
    # arts. 2.12 (economía social, 3.000 €) y 2.13 (libros e idiomas, 200 €)
    lc <- g(d, "limite_compartido")
    if (!is.null(lc)) {
      usado <- usado_comp[[lc$clave]] %||% 0
      val <- min(val, max(0, lc$importe - usado))
      usado_comp[[lc$clave]] <- usado + val
    }
    if (prorratea(d) && ind_compartido) { val <- val / n_prog; por_hijo <- lapply(por_hijo, function(x) x / n_prog) }
    if (val > 0) cand[[length(cand) + 1]] <- list(id = g(d,"id") %||% "ded", val = val,
                                                  grupo = g(d, "grupo"),
                                                  incompatible_con = g(d, "incompatible_con"),
                                                  incompatible_por_hijo_con = g(d, "incompatible_por_hijo_con"),
                                                  por_hijo = por_hijo)
  }

  sel <- list()
  for (k in seq_along(cand)) {
    cc <- cand[[k]]
    if (!is.null(cc$grupo)) {
      rivales <- Filter(function(x) identical(x$grupo, cc$grupo), cand)
      mejor <- which.max(vapply(rivales, function(x) x$val, numeric(1)))
      if (!identical(rivales[[mejor]]$id, cc$id)) next
    }
    sel[[length(sel) + 1]] <- cc
  }
  # `incompatible_por_hijo_con: id`: las dos deducciones son incompatibles respecto de los mismos
  # descendientes (Asturias, art. 14 bis.7 y 14 duodecies.5; Manual: «por contribuyente y respecto de
  # los mismos descendientes»): para cada hijo se queda la de mayor importe (empate: esta) y cada
  # deducción pasa a valer la suma de los hijos que le tocan
  for (k in seq_along(sel)) {
    cc <- sel[[k]]; oid <- cc$incompatible_por_hijo_con
    if (is.null(oid)) next
    j <- which(vapply(sel, function(x) identical(x$id, oid), logical(1)))
    if (!length(j)) next
    ot <- sel[[j[1]]]
    hijos_ids <- union(names(cc$por_hijo), names(ot$por_hijo))
    va <- 0; vo <- 0
    for (hid in hijos_ids) {
      a <- cc$por_hijo[[hid]] %||% 0; b <- ot$por_hijo[[hid]] %||% 0
      if (a >= b) va <- va + a else vo <- vo + b
    }
    sel[[k]]$val <- va; sel[[j[1]]]$val <- vo
  }
  sel <- Filter(function(x) x$val > 0, sel)
  # `incompatible_con: [ids]`: o se aplica esta deducción o las de la lista, la opción de mayor
  # importe (Andalucía, art. 11.5: nacimiento frente a familia numerosa del art. 14); empate: esta
  quitar <- character(0)
  for (cc in sel) {
    inc <- unlist(cc$incompatible_con)
    if (is.null(inc) || cc$id %in% quitar) next
    otras <- Filter(function(x) x$id %in% inc && !(x$id %in% quitar), sel)
    if (!length(otras)) next
    if (cc$val >= sum(vapply(otras, function(x) x$val, numeric(1))))
      quitar <- c(quitar, vapply(otras, function(x) x$id, character(1)))
    else quitar <- c(quitar, cc$id)
  }
  total <- 0; det <- list()
  for (cc in sel) {
    if (cc$id %in% quitar) next
    det[[cc$id]] <- red2(cc$val); total <- total + cc$val
  }

  # `porcentaje_de_deduccion` (partos o adopciones múltiples, CyL art. 4.4.a-b): un porcentaje de lo
  # que sale de las deducciones del `grupo` indicado en `de_grupo` (nacimiento o adopción), según el
  # número de hijos nacidos o adoptados en doce meses: los del ejercicio (`nacido_en_ejercicio` o
  # edad 0) más los que tienen el flag `hijos_12_meses` (nacidos en el año anterior, dentro de los
  # doce meses de otro). `porcentajes_por_numero` es una tabla como `importes_por_orden`; los hijos con
  # `excluye_hijos_con` (ayuda autonómica de nacimiento concedida) no cuentan.
  for (d in da$lista) {
    if (!identical(g(d, "tipo"), "porcentaje_de_deduccion") || !pasa_puertas(d)) next
    exh <- g(d, "excluye_hijos_con"); f12 <- g(d, "hijos_12_meses")
    n_h <- sum(vapply(desc, function(h) {
      if (!is.null(exh) && isTRUE(h[[exh]])) return(FALSE)
      isTRUE(h$nacido_en_ejercicio) || (h$edad %||% 99) == 0 || (!is.null(f12) && isTRUE(h[[f12]]))
    }, logical(1)))
    pct <- importe_por_orden(g(d, "porcentajes_por_numero"), n_h)
    base_d <- sum(vapply(Filter(function(cc) identical(cc$grupo, g(d, "de_grupo")) && !(cc$id %in% quitar), sel),
                         function(cc) cc$val, numeric(1)))
    val <- base_d * pct
    if (val > 0) { det[[g(d, "id")]] <- red2(val); total <- total + val }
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
      # `sobre_cuota_liquida_autonomica`: sobre la cuota íntegra autonómica menos TODAS las
      # deducciones autonómicas anteriores (también las de esta 2ª pasada que van antes en la
      # lista) y la parte autonómica de las estatales (Madrid, art. 14 DL 1/2010)
      b <- if (isTRUE(g(d,"sobre_cuota_integra"))) max(0, cuota_integra_autonomica)
           else if (isTRUE(g(d, "sobre_cuota_liquida_autonomica")))
             max(0, cuota_integra_autonomica - total - deducciones_estatales_autonomicas)
           else base_cuota
      # `porcentaje_por_nivel_zona`: porcentaje según el tipo de zona del municipio
      # (`hogar$nivel_despoblacion`: riesgo / intensa / extrema; Castilla-La Mancha, art. 12 bis)
      ppz <- g(d, "porcentaje_por_nivel_zona")
      porc_z <- if (!is.null(ppz)) (ppz[[hogar$nivel_despoblacion %||% "riesgo"]] %||% ppz[["riesgo"]]) else (g(d,"porcentaje") %||% 0)
      val <- b * porc_z
      lim <- if (es_conj && !is.null(g(d,"limite_conjunta"))) g(d,"limite_conjunta") else g(d,"limite")
      # `por_declarante_en_conjunta`: en conjunta, un límite por cada contribuyente que cumpla
      # (Cantabria, art. 2.11.5)
      if (!is.null(lim) && isTRUE(g(d, "por_declarante_en_conjunta")) && es_conj)
        lim <- lim * sum(vapply(ambito, function(p) pasa_personales(d, p), logical(1)))
      if (!is.null(lim)) val <- min(val, lim)
      val <- val * factor_taper(d)
      if (val > 0) { det[[g(d,"id") %||% "ded"]] <- red2(val); total <- total + val }
    }
  }

  # Tercera pasada: las que se aplican después de todas las demás (Madrid, art. 17 bis)
  for (d in da$lista) {
    if (!isTRUE(g(d, "aplicar_al_final")) || !pasa_puertas(d)) next
    val <- (g(d,"porcentaje") %||% 0) *
      sum(vapply(ambito, function(p) p[[g(d, "campo")]] %||% 0, numeric(1)))
    if (val > 0) { det[[g(d,"id") %||% "ded"]] <- red2(val); total <- total + val }
  }

  list(detalle = det, total = red2(total), estado = "cargado")
}

# Meses del año en que el hijo da derecho a la deducción por maternidad (art. 81.1 y 81.3 LIRPF;
# art. 60.2 RIRPF: situación el último día de cada mes, y cuenta el mes en que se cumplen los
# requisitos). Nacido en el año (edad 0): desde su mes de nacimiento (`mes_nacimiento`; sin él, el año
# entero); con 1 o 2 años, los 12; el año en que cumple 3, los meses anteriores al de su cumpleaños
# (ninguno si no se informa el mes).
meses_maternidad_hijo <- function(h) {
  mn <- h$mes_nacimiento %||% 0
  mn <- if (mn >= 1 && mn <= 12) round(mn) else NA
  e <- h$edad %||% 99
  if (e == 0) seq(if (is.na(mn)) 1 else mn, 12)
  else if (e %in% c(1, 2)) 1:12
  else if (e == 3 && !is.na(mn) && mn > 1) seq_len(mn - 1)
  else integer(0)
}

# Deducción por maternidad (art. 81 LIRPF) del declarante que se liquida: devuelve si aplica, su
# importe total y el incremento por gastos de guardería (art. 81.2), que algunas deducciones
# autonómicas (Castilla y León, art. 5.1) restan de la suya.
#   - 100 €/mes por hijo (importe_anual / 12) en los meses de `meses_maternidad_hijo` desde el mes en
#     que la madre cumple los requisitos (`mes_requisito_maternidad`, 1-12: alta posterior al
#     nacimiento con 30 días cotizados; sin él, todo el año), y 150 € más ese mes (art. 81.3).
#   - Guardería (art. 81.2 y 81.3): 1.000 €/año por hijo prorrateados por los meses con gasto por mes
#     completo (`meses_guarderia` del hijo; sin él, todos los posibles), que en el año en que cumple 3
#     llegan hasta agosto; límite: el gasto no subvencionado de ese hijo (`gastos_guarderia` menos
#     `ayudas_principado_guarderia`). El gasto anotado en un declarante (no en un hijo) se reparte
#     entre los hijos hasta sus topes.
maternidad_estatal <- function(hogar, P, modo = "conjunta", declarante_id = NULL) {
  dm <- P$estatal$deduccion_maternidad
  nada <- list(aplica = FALSE, importe = 0, incremento_guarderia = 0)
  decs <- declarantes(hogar)
  ind_compartido <- modo != "conjunta" && length(decs) > 1 && !is.null(declarante_id)
  trabaja <- function(m) !is.null(m$trabajo) || !is.null(m$actividades)
  titular <- Filter(trabaja, decs)
  if (!length(titular)) return(nada)
  titular <- titular[[1]]
  if (ind_compartido && !identical(titular$id, declarante_id)) return(nada)
  mr <- titular$mes_requisito_maternidad %||% 0
  desde <- if (mr >= 1 && mr <= 12) round(mr) else 1
  mensual <- dm$importe_anual / 12
  ded <- 0; topes <- 0; inc <- 0
  for (h in descendientes(hogar)) {
    mm <- meses_maternidad_hijo(h)
    mm <- mm[mm >= desde]
    ded <- ded + mensual * length(mm)
    if (mr >= 1 && mr <= 12 && desde %in% mm) ded <- ded + dm$incremento_mes_cotizacion
    # meses posibles de guardería: los de la deducción y, el año en que cumple 3, hasta agosto
    mg <- if (identical(as.numeric(h$edad %||% 99), as.numeric(dm$edad_maxima_hijo)))
      seq_len(dm$ultimo_mes_guarderia_cumple_3) else mm
    mg <- length(mg[mg >= desde])
    if (!is.null(h$meses_guarderia)) mg <- min(mg, max(0, round(h$meses_guarderia)))
    tope <- dm$incremento_guarderia * mg / 12
    gasto <- max(0, (h$gastos_guarderia %||% 0) - (h$ayudas_principado_guarderia %||% 0))
    usa <- min(tope, gasto)
    inc <- inc + usa; topes <- topes + (tope - usa)
  }
  gasto_comun <- sum(vapply(Filter(function(m) m$rol != "descendiente", hogar$miembros),
                            function(m) m$gastos_guarderia %||% 0, numeric(1)))
  inc <- inc + min(gasto_comun, topes)
  if (ded <= 0 && inc <= 0) return(nada)
  list(aplica = TRUE, importe = ded + inc, incremento_guarderia = inc)
}

# Deducciones "impropias" (art. 81 y 81 bis): maternidad, familia numerosa,
# discapacidad de familiares a cargo y cónyuge con discapacidad. Pueden generar devolución.
# Art. 81 bis: tiene derecho quien está de alta (trabajo o actividad) o cobra desempleo o pensión;
# entre los declarantes con derecho se reparte por partes iguales; se prorratea por meses
# (`meses_familia_numerosa` del hogar; `meses_discapacidad_cargo` del familiar; 12 por defecto) y cada
# deducción tiene como límite las cotizaciones totales del contribuyente si se informan
# (`cotizaciones_totales_81bis`), sin contar los incrementos de familia numerosa.
deducciones_impropias <- function(hogar, P, rentas, modo = "conjunta", declarante_id = NULL) {
  e <- P$estatal
  df <- e$deduccion_familia_numerosa_y_discapacidad_cargo
  det <- list(); total <- 0
  decs <- declarantes(hogar)
  con_derecho <- Filter(function(m) !is.null(m$trabajo) || !is.null(m$actividades) ||
                          isTRUE(m$desempleado), decs)
  n_der <- length(con_derecho)
  # en individual, solo el declarante del ámbito; en conjunta (o declarante único), todos
  liquidan <- if (modo != "conjunta" && length(decs) > 1 && !is.null(declarante_id))
    Filter(function(m) identical(m$id, declarante_id), con_derecho) else con_derecho
  meses12 <- function(x) min(12, max(0, x %||% 12)) / 12
  limite <- function(m, v) { lc <- m$cotizaciones_totales_81bis %||% 0; if (lc > 0) min(v, lc) else v }

  # Maternidad (art. 81): corresponde a la madre. El motor no registra el sexo: se atribuye al
  # primer progenitor con actividad (una sola vez).
  mat <- maternidad_estatal(hogar, P, modo, declarante_id)
  if (mat$aplica) { det$maternidad <- red2(mat$importe); total <- total + mat$importe }

  if (n_der > 0 && length(liquidan) > 0) {
    # Familia numerosa (letra c)
    if (hogar$familia_numerosa != "no") {
      esp <- hogar$familia_numerosa == "especial"
      minimo <- if (esp) df$minimo_hijos_especial else df$minimo_hijos_general
      exceso <- max(0, length(descendientes(hogar)) - minimo)
      f <- meses12(hogar$meses_familia_numerosa)
      base <- df$familia_numerosa_general * f / n_der
      incr <- ((df$familia_numerosa_especial - df$familia_numerosa_general) * esp +
               exceso * df$incremento_por_hijo_adicional) * f / n_der
      val <- sum(vapply(liquidan, function(m) limite(m, base) + incr, numeric(1)))
      if (val > 0) { det$familia_numerosa <- red2(val); total <- total + val }
    }
    # Descendientes y ascendientes con discapacidad con derecho al mínimo (letras a y b);
    # el límite se aplica a cada uno por separado
    md <- e$minimo_descendientes; ma <- e$minimo_ascendientes
    fam <- c(Filter(function(p) (p$rentas_propias %||% 0) <= md$limite_rentas_descendiente, descendientes(hogar)),
             Filter(function(p) (p$rentas_propias %||% 0) <= ma$limite_rentas_ascendiente, ascendientes(hogar)))
    fam <- Filter(function(p) (p$discapacidad %||% "no") != "no", fam)
    val <- 0
    for (p in fam) {
      u <- df$ascendiente_o_descendiente_discapacidad * meses12(p$meses_discapacidad_cargo) / n_der
      val <- val + sum(vapply(liquidan, function(m) limite(m, u), numeric(1)))
    }
    if (val > 0) { det$discapacidad_familiares_cargo <- red2(val); total <- total + val }
    # Cónyuge con discapacidad con rentas no superiores a 8.000 € (letra d): del contribuyente
    # cuyo cónyuge la tiene (no se reparte)
    val <- 0
    for (m in liquidan) {
      cy <- Filter(function(x) !identical(x$id, m$id), decs)
      if (!length(cy)) next
      cy <- cy[[1]]
      if ((cy$discapacidad %||% "no") == "no" || rentas_anuales_persona(cy, P) > df$rentas_conyuge_maximas) next
      val <- val + limite(m, df$conyuge_discapacidad)
    }
    if (val > 0) { det$conyuge_discapacidad <- red2(val); total <- total + val }
  }

  list(detalle = det, total = red2(total))
}

# Rentas anuales de una persona, excluidas las exentas (art. 81 bis.1.d): íntegros del trabajo,
# capital, actividades, imputaciones y ganancias que no proceden de transmisiones.
rentas_anuales_persona <- function(m, P) {
  cm <- rn_capital_mobiliario(m, P, "comun")
  integro_trabajo(m) + cm$ahorro + cm$general + rn_capital_inmobiliario(m, P, "comun") +
    rn_actividades(m, P, "comun") + imputacion_inmobiliaria(m, P, "comun") +
    (m$ganancias_perdidas_no_transmision %||% 0)
}
