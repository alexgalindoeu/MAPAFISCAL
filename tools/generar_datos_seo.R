# =============================================================================
# Datos para las páginas SEO por territorio y por sueldo (tools/generar_paginas_seo.mjs).
# Todo sale del motor y de los YAML de params/: no se escribe a mano ninguna cifra
# ni ninguna cita legal.
#
#   Rscript tools/generar_datos_seo.R              # regenera los dos JSON
#   Rscript tools/generar_datos_seo.R --comprobar  # falla si no coinciden con el motor
#
# Genera:
#   web/datos/seo_comparativas.json  — comparativa de los 19 territorios en los sueldos
#                                       de referencia y los del ranking anual (liquidación
#                                       real del motor).
#   web/datos/seo_territorios.json   — escala combinada, mínimo y deducciones de cada
#                                       territorio, con su norma y su fuente.
#   web/datos/seo_deducciones.json   — deducciones publicables (confirmadas y con fuente
#                                       primaria) de cada territorio.
#   web/datos/seo_guias.json         — cifras de las guías (escalas 2025/2026, mínimos,
#                                       planes de pensiones, donativos, obligación de
#                                       declarar y calendario de params/calendario_renta.yaml).
#   web/datos/seo_sueldo_neto.json   — sueldo neto (sueldo_neto() de R/15) por importe y
#                                       territorio en el ejercicio en curso (web/sueldo-neto/),
#                                       con el detalle de cada página por territorio (hijos,
#                                       cónyuge a cargo, 1.000 € más y límites de renta de las
#                                       deducciones autonómicas publicadas).
#   web/datos/seo_sueldo_situacion.json — sueldo neto por situación familiar (pareja con un
#                                       solo sueldo, con 1/2/3 hijos, monoparental, mayor de
#                                       65) y territorio (páginas noindex de web/sueldo-neto/).
# =============================================================================
source("R/cargar.R"); irpfsim_cargar(".")

EJERCICIO <- 2025
SALARIOS <- c(20000, 30000, 40000, 60000, 100000)
# Sueldos del ranking anual para la prensa (/ranking-irpf-comunidades/): se liquidan también
# en la comparativa, pero solo los de SALARIOS tienen página en /comparar-sueldo/.
SALARIOS_RANKING <- c(20000, 30000, 50000, 80000)
SALARIOS_COMPARATIVA <- sort(unique(c(SALARIOS, SALARIOS_RANKING)))
# Cotización del trabajador a la Seguridad Social: la de la orden de cotización del
# ejercicio (cotizaciones_trabajador() de R/15, contrato indefinido), igual que la web.
cotizacion_ss <- function(salario) cotizaciones_trabajador(salario, cargar_parametros("ES-MD", EJERCICIO))

json <- function(x) paste0(as.character(jsonlite::prettify(
  jsonlite::toJSON(x, auto_unbox = TRUE, null = "null", digits = NA), indent = 1)), "")

escribir <- function(x, destino, comprobar, etiqueta) {
  if (comprobar) {
    if (!file.exists(destino)) {
      message(destino, " no existe. Genéralo con `Rscript tools/generar_datos_seo.R`.")
      return(FALSE)
    }
    actual <- gsub("\r", "", readChar(destino, file.size(destino), useBytes = TRUE), fixed = TRUE)
    x$generado <- jsonlite::fromJSON(actual)$generado
    if (!identical(charToRaw(actual), charToRaw(enc2utf8(json(x))))) {
      message(destino, " no coincide con lo que calcula el motor.\n",
              "Regenéralo con `Rscript tools/generar_datos_seo.R` y no lo edites a mano.")
      return(FALSE)
    }
    cat(destino, " coincide con el motor\n", sep = "")
    return(TRUE)
  }
  con <- file(destino, "wb"); writeBin(charToRaw(enc2utf8(json(x))), con); close(con)
  cat(basename(destino), ": ", file.size(destino), " bytes", etiqueta, "\n", sep = "")
  TRUE
}

# -----------------------------------------------------------------------------
# 1) Comparativa de sueldos: liquidación real del motor en los 19 territorios.
# -----------------------------------------------------------------------------
nombre_territorio <- function(t) cargar_parametros(t, EJERCICIO)$jurisdiccion$nombre %||% t

caso_salario <- function(salario) {
  nuevo_hogar("seo", "ES-MD", list(
    persona("d1", "declarante", edad = 40,
            trabajo = list(dinerarias = salario, cotizaciones_ss = cotizacion_ss(salario)))
  ), ejercicio = EJERCICIO)
}

comparativa_salario <- function(salario) {
  d <- comparar_territorios(caso_salario(salario), ejercicio = EJERCICIO)
  d <- d[order(d$cuota_liquida_total), ]
  lapply(seq_len(nrow(d)), function(i) list(
    puesto = i, territorio = d$territorio[i], nombre = nombre_territorio(d$territorio[i]),
    cuota_liquida_total = round(d$cuota_liquida_total[i], 2),
    tipo_medio_efectivo = round(d$tipo_medio_efectivo[i], 4)
  ))
}

seo_comparativas <- list(
  ejercicio = EJERCICIO,
  generado = as.character(Sys.Date()),
  supuesto = paste(
    "Una persona declarante, 40 años, un único rendimiento del trabajo de 12 pagas,",
    "sin cónyuge ni hijos, sin vivienda ni deducciones autonómicas.",
    "Cotización a la Seguridad Social del trabajador según la orden de cotización del",
    "ejercicio (contrato indefinido, con la base máxima y la cotización de solidaridad).",
    "No es una liquidación oficial ni tiene en cuenta tu situación real."
  ),
  salarios = as.list(SALARIOS),
  salarios_ranking = as.list(SALARIOS_RANKING),
  comparativas = setNames(lapply(SALARIOS_COMPARATIVA, comparativa_salario),
                          format(SALARIOS_COMPARATIVA, scientific = FALSE, trim = TRUE))
)

# -----------------------------------------------------------------------------
# 2) Escala combinada, mínimo y deducciones de cada territorio, con su cita legal.
#    Se leen los YAML crudos (no el objeto ya aplanado de cargar_parametros()) para
#    conservar norma/fuente/estado.
# -----------------------------------------------------------------------------
est  <- leer_params(EJERCICIO, "estatal.yaml")
auto <- leer_params(EJERCICIO, "autonomico.yaml")
pv   <- leer_params(EJERCICIO, "foral_pais_vasco.yaml")
nv   <- leer_params(EJERCICIO, "navarra.yaml")

tipo_marginal_en <- function(tramos, x) {
  for (t in tramos) if (x <= t$hasta) return(t$tipo)
  tramos[[length(tramos)]]$tipo
}

# Combina dos escalas marginales (estatal + autonómica) en una sola, tramo a tramo.
combinar_escalas <- function(tramos_a, tramos_b) {
  cotas <- sort(unique(c(sapply(tramos_a, function(x) x$hasta), sapply(tramos_b, function(x) x$hasta))))
  lapply(cotas, function(c) list(
    hasta = if (is.infinite(c)) NULL else c,
    tipo = round(tipo_marginal_en(tramos_a, c) + tipo_marginal_en(tramos_b, c), 4)
  ))
}

tramos_json <- function(tramos) lapply(tramos, function(t) list(
  hasta = if (is.null(t$hasta) || is.infinite(t$hasta)) NULL else t$hasta, tipo = t$tipo
))

deducciones_resumen <- function(da) {
  if (is.null(da)) return(list(modeladas = 0, provisionales = 0, pendientes = 0))
  lista <- da$lista %||% list()
  list(
    modeladas = length(lista),
    provisionales = sum(vapply(lista, function(d) identical(d$estado, "provisional"), logical(1))),
    pendientes = length(Filter(function(p) is.character(p) && substr(p, 1, 1) != "(", da$pendientes %||% list()))
  )
}

datos_territorio_comun <- function(t) {
  a <- auto$territorios[[t]]
  escala <- combinar_escalas(est$escala_general_estatal$tramos, a$escala_general_autonomica$tramos)
  min_auto <- a$minimo_autonomico
  # Solo cuenta como "mínimo propio" si sustituye el general (< 65 años) del art. 57 LIRPF;
  # algunos territorios (p. ej. Illes Balears) solo elevan el incremento por mayores de 65,
  # y otros (Castilla y León, Cataluña, La Rioja) no tocan el mínimo del contribuyente, solo
  # el de descendientes/ascendientes/discapacidad. `[[ ]]` exacto: nada de $ parcial.
  general_propio <- min_auto$minimo_contribuyente[["general"]]
  list(
    territorio = t, nombre = a$nombre, regimen = "comun",
    escala_combinada = list(
      tramos = tramos_json(escala),
      fuente_estatal = list(norma = est$escala_general_estatal$norma, fuente = est$escala_general_estatal$fuente),
      fuente_autonomica = list(norma = a$escala_general_autonomica$norma, fuente = a$escala_general_autonomica$fuente)
    ),
    minimo_contribuyente = list(
      general = est$minimo_contribuyente$general,
      general_territorio = general_propio %||% est$minimo_contribuyente$general,
      tiene_minimo_propio = !is.null(general_propio),
      fuente_estatal = list(norma = est$minimo_contribuyente$norma, fuente = est$minimo_contribuyente$fuente),
      fuente_autonomica = if (!is.null(general_propio)) list(norma = min_auto$norma, fuente = min_auto$fuente) else NULL
    ),
    deducciones = deducciones_resumen(a$deducciones_autonomicas)
  )
}

# Fuente de un bloque común del País Vasco para UN territorio. Si cita a los tres con el
# formato «Bizkaia: … / Gipuzkoa: … / Araba: …», devuelve solo la parte del territorio (NULL
# si no tiene); si no lleva etiquetas, la cita entera. Igual que fuenteDelTerritorio() en
# tools/seo_foral.mjs: la página de un territorio nunca muestra la fuente de otro.
ETIQUETA_PV <- c("ES-PV-BI" = "Bizkaia", "ES-PV-SS" = "Gipuzkoa", "ES-PV-VI" = "Araba")
fuente_del_territorio <- function(t, fuente) {
  if (is.null(fuente) || !(t %in% names(ETIQUETA_PV))) return(fuente)
  partes <- strsplit(fuente, " / ", fixed = TRUE)[[1]]
  etiquetada <- grepl("^(Bizkaia|Gipuzkoa|Araba): ", partes)
  if (!any(etiquetada)) return(fuente)
  propia <- partes[startsWith(partes, paste0(ETIQUETA_PV[[t]], ": "))]
  if (!length(propia)) return(NULL)
  sub("^[^:]+: ", "", propia[[1]])
}

datos_territorio_pv <- function(t, nombre) {
  e <- pv$comun$escala_general_foral
  list(
    territorio = t, nombre = nombre, regimen = "foral_pais_vasco",
    escala_combinada = list(tramos = tramos_json(e$tramos), fuente_estatal = NULL,
                            fuente_autonomica = list(norma = e$norma, fuente = fuente_del_territorio(t, e$fuente))),
    minimo_contribuyente = NULL, deducciones = NULL
  )
}

datos_navarra <- function() {
  e <- nv$escala_general_foral
  list(
    territorio = "ES-NC", nombre = "Comunidad Foral de Navarra", regimen = "foral_navarra",
    escala_combinada = list(tramos = tramos_json(e$tramos), fuente_estatal = NULL,
                            fuente_autonomica = list(norma = e$norma, fuente = e$fuente)),
    minimo_contribuyente = NULL, deducciones = NULL
  )
}

TERRITORIOS_COMUN <- names(auto$territorios)
territorios <- c(
  setNames(lapply(TERRITORIOS_COMUN, datos_territorio_comun), TERRITORIOS_COMUN),
  list(
    "ES-PV-BI" = datos_territorio_pv("ES-PV-BI", "Bizkaia"),
    "ES-PV-SS" = datos_territorio_pv("ES-PV-SS", "Gipuzkoa"),
    "ES-PV-VI" = datos_territorio_pv("ES-PV-VI", "Araba/Álava"),
    "ES-NC" = datos_navarra()
  )
)

seo_territorios <- list(
  ejercicio = EJERCICIO,
  generado = as.character(Sys.Date()),
  territorios = territorios
)

# -----------------------------------------------------------------------------
# 3) Deducciones publicables por territorio (web/irpf/<territorio>/deducciones/).
#    Solo se publica lo que está `confirmado` y cita una fuente primaria (BOE, boletín,
#    Manual Práctico de la AEAT o la Hacienda foral). Y para no dar una idea equivocada de
#    quién tiene derecho, una deducción solo sale si TODOS sus supuestos están confirmados:
#    se descarta si algún supuesto sin confirmar de la misma comunidad comparte con ella el
#    `grupo`, el artículo de la norma o el prefijo del `id` (p. ej. `familia_monoparental`
#    frente a `familia_monoparental_ascendientes_75`), también entre los `pendientes`.
#    Los textos los redacta tools/generar_paginas_seo.mjs a partir de estos datos.
# -----------------------------------------------------------------------------
FUENTE_PRIMARIA <- "BOE-A-|Manual Pr[aá]ctico|agenciatributaria|BOG|BOB|BOTHA|BON\\b|DF Gipuzkoa|DFB|Hacienda Foral"

titulo_aeat <- function(fuente) {
  m <- regmatches(fuente, regexpr("«[^»]+»", fuente))
  # sin el punto final con que la AEAT titula algún apartado («… de menores.»)
  if (length(m)) sub("\\.$", "", substr(m, 2, nchar(m) - 1)) else NA_character_
}
url_aeat <- function(fuente) {
  m <- regmatches(fuente, regexpr("https://sede\\.agenciatributaria\\.gob\\.es/[^ )]+", fuente))
  if (length(m)) m else NA_character_
}
ids_boe <- function(fuente) unique(regmatches(fuente, gregexpr("BOE-A-[0-9]{4}-[0-9]+", fuente))[[1]])
articulo <- function(norma) {
  m <- regmatches(norma, regexpr("Arts?\\. [0-9]+[^ ,]*( (bis|ter|qu[a-z]+))?", norma))
  if (length(m)) sub("[),]+$", "", sub("^Arts?\\. ", "", m)) else NA_character_
}
prefijo_id <- function(id) paste(head(strsplit(id, "_")[[1]], 2), collapse = "_")
relacionados <- function(a, b) !is.na(a) && !is.na(b) &&
  (a == b || startsWith(a, paste0(b, ".")) || startsWith(b, paste0(a, ".")))

es_publicable <- function(d) identical(d$estado, "confirmado") && !is.null(d$fuente) &&
  grepl(FUENTE_PRIMARIA, d$fuente) && !is.na(titulo_aeat(d$fuente))

deducciones_comun <- function(t) {
  a <- auto$territorios[[t]]; da <- a$deducciones_autonomicas
  lista <- da$lista %||% list()
  ok <- Filter(es_publicable, lista)
  if (!length(ok)) return(NULL)
  resto <- Filter(function(d) !es_publicable(d), lista)
  pend <- Filter(function(p) is.character(p) && substr(p, 1, 1) != "(", unlist(da$pendientes %||% list()))
  titulos <- unique(vapply(ok, function(d) titulo_aeat(d$fuente), ""))
  fichas <- list()
  for (tit in titulos) {
    items <- Filter(function(d) identical(titulo_aeat(d$fuente), tit), ok)
    choca <- any(vapply(items, function(d) {
      any(vapply(resto, function(r)
        (!is.null(d$grupo) && identical(d$grupo, r$grupo)) ||
          relacionados(articulo(d$norma), articulo(r$norma)) ||
          identical(prefijo_id(d$id), prefijo_id(r$id)), logical(1))) ||
        any(vapply(pend, function(p) identical(prefijo_id(d$id), prefijo_id(p)), logical(1)))
    }, logical(1)))
    if (choca) next
    fuentes <- vapply(items, function(d) d$fuente, "")
    urls <- unique(na.omit(vapply(fuentes, url_aeat, "", USE.NAMES = FALSE)))
    fichas[[length(fichas) + 1]] <- list(
      titulo = tit,
      url_aeat = if (length(urls)) urls[[1]] else NULL,
      boe = as.list(unique(unlist(lapply(fuentes, ids_boe)))),
      normas = as.list(unique(vapply(items, function(d) d$norma, ""))),
      supuestos = lapply(items, function(d) { d$estado <- NULL; d$fuente <- NULL; d })
    )
  }
  if (!length(fichas)) return(NULL)
  list(territorio = t, nombre = a$nombre, regimen = "comun", fichas = fichas)
}

# Forales. País Vasco: los bloques `deduccion_*` y la minoración de cuota, con el estado del
# territorio (override) y solo si la fuente es de la Hacienda de ESE territorio (el bloque
# común toma los importes de Gipuzkoa). Navarra: sus bloques `deduccion_*` y el mínimo
# personal (que allí es una deducción de la cuota), con fuente primaria.
HACIENDA_PV <- list("ES-PV-BI" = "DFB|Bizkaia|BOB", "ES-PV-SS" = "Gipuzkoa|BOG",
                    "ES-PV-VI" = "Araba|Álava|DFA|BOTHA")
deducciones_pv <- function(t) {
  ov <- pv$overrides[[t]] %||% list()
  nombres <- grep("^(deduccion_|minoracion_cuota$)", names(pv$comun), value = TRUE)
  bloques <- list()
  for (k in nombres) {
    b <- pv$comun[[k]]
    if (is.list(ov[[k]])) b <- fusionar_params(b, ov[[k]])
    b$fuente <- fuente_del_territorio(t, b$fuente)
    if (!identical(b$estado, "confirmado") || is.null(b$fuente)) next
    if (!grepl(HACIENDA_PV[[t]], b$fuente) || !grepl(FUENTE_PRIMARIA, b$fuente)) next
    bloques[[k]] <- b
  }
  if (!length(bloques)) return(NULL)
  list(territorio = t, nombre = ov$nombre, regimen = "foral_pais_vasco", norma_base = ov$norma_base,
       bloques = bloques)
}
deducciones_navarra <- function() {
  nombres <- grep("^(deduccion_|minimo_personal_deduccion$)", names(nv), value = TRUE)
  bloques <- Filter(function(b) identical(b$estado, "confirmado") && !is.null(b$fuente) &&
                      grepl("BOE-A-|BON\\b|Hacienda Foral", b$fuente), nv[nombres])
  if (!length(bloques)) return(NULL)
  list(territorio = "ES-NC", nombre = "Navarra", regimen = "foral_navarra",
       norma_base = "Decreto Foral Legislativo 4/2008, Texto Refundido de la Ley Foral del IRPF",
       bloques = bloques)
}

ded <- c(lapply(setNames(TERRITORIOS_COMUN, TERRITORIOS_COMUN), deducciones_comun),
         lapply(setNames(names(HACIENDA_PV), names(HACIENDA_PV)), deducciones_pv),
         list("ES-NC" = deducciones_navarra()))
ded <- Filter(Negate(is.null), ded)
seo_deducciones <- list(ejercicio = EJERCICIO, generado = as.character(Sys.Date()), territorios = ded)

# -----------------------------------------------------------------------------
# 4) Datos de las guías (web/guias/*): escalas, mínimos, previsión social, donativos,
#    obligación de declarar y calendario, con su norma y su fuente. De 2026 solo se usa
#    lo que params/2026 ya trae cotejado (estatal y forales; las autonómicas, aún no).
# -----------------------------------------------------------------------------
est26 <- leer_params(2026, "estatal.yaml")
pv26  <- leer_params(2026, "foral_pais_vasco.yaml")
nv26  <- leer_params(2026, "navarra.yaml")
cal   <- yaml::read_yaml("params/calendario_renta.yaml")

escala <- function(b) list(norma = b$norma, fuente = b$fuente %||% NULL, tramos = tramos_json(b$tramos))

minimos_autonomicos <- Filter(Negate(is.null), lapply(TERRITORIOS_COMUN, function(t) {
  m <- auto$territorios[[t]]$minimo_autonomico
  if (is.null(m) || !identical(m$estado, "confirmado")) return(NULL)
  list(territorio = t, nombre = auto$territorios[[t]]$nombre, norma = m$norma, fuente = m$fuente,
       contribuyente = m[["minimo_contribuyente"]], descendientes = m[["minimo_descendientes"]],
       ascendientes = m[["minimo_ascendientes"]], discapacidad = m[["minimo_discapacidad"]])
}))

# Ahorro de aportar a un plan de pensiones: liquidación real del motor con y sin la
# aportación, en el mismo caso de referencia que las comparativas.
APORTACION <- 1500
SALARIOS_PP <- c(30000, 45000, 60000)
caso_pp <- function(salario, aportacion) {
  nuevo_hogar("seo-pp", "ES-MD", list(
    persona("d1", "declarante", edad = 40,
            prevision_social = if (aportacion > 0) list(aportacion_individual = aportacion) else NULL,
            trabajo = list(dinerarias = salario, cotizaciones_ss = cotizacion_ss(salario)))
  ), ejercicio = EJERCICIO)
}
ahorro_pp <- lapply(SALARIOS_PP, function(s) {
  sin <- comparar_territorios(caso_pp(s, 0), ejercicio = EJERCICIO)
  con <- comparar_territorios(caso_pp(s, APORTACION), ejercicio = EJERCICIO)
  lapply(seq_len(nrow(sin)), function(i) list(
    territorio = sin$territorio[i], nombre = nombre_territorio(sin$territorio[i]),
    ahorro = round(sin$cuota_liquida_total[i] - con$cuota_liquida_total[con$territorio == sin$territorio[i]], 2)))
})
names(ahorro_pp) <- format(SALARIOS_PP, scientific = FALSE, trim = TRUE)

seo_guias <- list(
  ejercicio = EJERCICIO,
  generado = as.character(Sys.Date()),
  escalas = list(
    estatal_2025 = escala(est$escala_general_estatal),
    estatal_2026 = escala(est26$escala_general_estatal),
    ahorro_estatal_2025 = escala(est$escala_ahorro_estatal),
    ahorro_autonomica_2025 = escala(est$escala_ahorro_autonomica),
    ahorro_estatal_2026 = escala(est26$escala_ahorro_estatal),
    ahorro_autonomica_2026 = escala(est26$escala_ahorro_autonomica),
    pais_vasco_2025 = escala(pv$comun$escala_general_foral),
    pais_vasco_2026 = escala(pv26$comun$escala_general_foral),
    navarra_2025 = escala(nv$escala_general_foral),
    navarra_2026 = escala(nv26$escala_general_foral)
  ),
  minimos = list(
    contribuyente = est$minimo_contribuyente, descendientes = est$minimo_descendientes,
    ascendientes = est$minimo_ascendientes, discapacidad = est$minimo_discapacidad,
    contribuyente_2026 = est26$minimo_contribuyente, descendientes_2026 = est26$minimo_descendientes,
    autonomicos = minimos_autonomicos
  ),
  prevision_social = list(
    reduccion = est$reduccion_prevision_social, reduccion_2026 = est26$reduccion_prevision_social,
    aportacion_ejemplo = APORTACION, supuesto = seo_comparativas$supuesto, ahorro = ahorro_pp
  ),
  donativos = list(estatal = est$deduccion_donativos, estatal_2026 = est26$deduccion_donativos),
  obligacion_declarar = list(estatal = est$obligacion_declarar, estatal_2026 = est26$obligacion_declarar),
  calendario = Filter(function(x) identical(x$estado, "confirmado"), cal$campanas)
)

# -----------------------------------------------------------------------------
# 5) Sueldo neto por importe y territorio (web/sueldo-neto/): sueldo_neto() de R/15, el
#    mismo cálculo que la vista #sueldo-neto (paridad en test/sueldo_neto_seo.test.mjs).
#    Soltero sin hijos, 40 años, contrato indefinido, ejercicio en curso. El tipo marginal
#    sale de volver a calcular con 100 € brutos más.
# -----------------------------------------------------------------------------
EJ_NETO <- 2026
# Cada 1.000 € hasta 99.000 € y cada 5.000 € hasta 150.000 € (los de más de 50.000 € salvo
# 55.000, 60.000, ... 100.000 € son páginas nuevas con noindex, fuera de seo_demanda.json).
IMPORTES_ANUALES <- sort(unique(c(seq(15000, 99000, by = 1000), seq(100000, 150000, by = 5000))))
MENSUALES <- c(1200, 1500, 1800, 2000, 2500, 3000)
IMPORTES_NETO <- sort(unique(c(IMPORTES_ANUALES, MENSUALES * 12, MENSUALES * 14)))
# Importes con página por territorio: todos los de la nacional (las que no están en
# tools/seo_demanda.json salen con noindex y fuera del sitemap).
IMPORTES_TERRITORIO <- IMPORTES_NETO
stopifnot(all(IMPORTES_TERRITORIO %in% IMPORTES_NETO))

# sueldo_neto() lee los parámetros en cada llamada; aquí se leen una vez por territorio.
.cargar_parametros_original <- cargar_parametros
.cache_params <- new.env()
cargar_parametros <- function(territorio, ejercicio = 2025) {
  k <- paste(territorio, ejercicio)
  if (is.null(.cache_params[[k]])) .cache_params[[k]] <- .cargar_parametros_original(territorio, ejercicio)
  .cache_params[[k]]
}

TERR_NETO <- c(TERRITORIOS_COMUN, "ES-PV-BI", "ES-PV-SS", "ES-PV-VI", "ES-NC")
ct26 <- est26$cotizaciones_trabajador
P_ss <- cargar_parametros("ES-MD", EJ_NETO)
clave <- function(x) format(x, scientific = FALSE, trim = TRUE)

sueldos_neto <- setNames(lapply(IMPORTES_NETO, function(b) {
  d <- cotizaciones_trabajador_detalle(b, P_ss)
  porT <- setNames(lapply(TERR_NETO, function(t) {
    s <- sueldo_neto(b, t, EJ_NETO)
    s2 <- sueldo_neto(b + 100, t, EJ_NETO)
    list(irpf = s$irpf, neto = s$neto,
         marginal = round((100 - (s2$neto - s$neto)) / 100, 4),
         marginal_irpf = round((s2$irpf - s$irpf) / 100, 4))
  }), TERR_NETO)
  list(ss = list(contingencias_comunes = d$contingencias_comunes, desempleo = d$desempleo,
                 formacion_profesional = d$formacion_profesional, mei = d$mei,
                 solidaridad = d$solidaridad, total = d$total, base_mensual = d$base_mensual),
       territorios = porT)
}), clave(IMPORTES_NETO))

# Detalle de las páginas por territorio (/sueldo-neto/<importe>/<territorio>/), para que
# cada una diga algo propio: el mismo sueldo con hijos o con el cónyuge a cargo, el neto
# exacto con 1.000 € brutos más y, en régimen común, qué deducciones autonómicas publicadas
# (las de web/irpf/<territorio>/deducciones/) dejan entrar por renta con ese sueldo.
#   · hijos: sueldo_neto(hijos = …), lo mismo que la vista #sueldo-neto (familia monoparental).
#   · pareja: matrimonio con el cónyuge sin rentas; liquidar() elige individual o conjunta.
#   · renta: el límite de renta de cada supuesto contra la base que usa esa deducción
#     (la misma elección de base que base_puerta() de R/06_deducciones.R), con la
#     liquidación del ejercicio de las deducciones (EJERCICIO): en individual, la de una
#     persona sin hijos; en conjunta, la de esa persona con un hijo (monoparental).
EDADES_HIJOS <- c(6, 9)
neto_pareja <- function(b, t, hijos = integer()) {
  P <- cargar_parametros(t, EJ_NETO)
  cot <- cotizaciones_trabajador(b, P)
  miembros <- c(list(persona("d1", "declarante", 40, trabajo = list(dinerarias = b, cotizaciones_ss = cot)),
                     persona("c1", "conyuge", 40)),
                lapply(seq_along(hijos), function(i) persona(paste0("h", i), "descendiente", hijos[[i]])))
  liq <- liquidar(nuevo_hogar("neto-pareja", t, miembros, EJ_NETO, tipo_unidad_familiar = "biparental"), P)
  irpf <- red2(liq$cuota_resultante_autoliquidacion - (liq$deducciones_cuota_diferencial$total %||% 0))
  list(irpf = irpf, neto = red2(b - cot - irpf), modo = liq$modo_tributacion_elegido)
}
corto_neto <- function(s) list(irpf = s$irpf, neto = s$neto, modo = s$liquidacion$modo_tributacion_elegido)

# Base con la que cada supuesto compara su límite de renta (espejo de base_puerta()).
puerta_renta <- function(d, l) {
  bimp <- l$base_imponible_general + l$base_imponible_ahorro
  m <- l$minimo_personal_familiar
  tipo <- if (identical(d$base_gate, "menos_minimo")) "imponible_menos_minimo"
    else if (identical(d$base_gate, "menos_minimo_contribuyente_descendientes")) "imponible_menos_minimo_contribuyente_descendientes"
    else if (identical(d$base_gate, "menos_minimo_descendientes")) "imponible_menos_minimo_descendientes"
    else if (identical(d$base_gate, "general_menos_minimo")) "general_menos_minimo"
    else if (identical(d$base_gate, "liquidable_menos_minimo")) "liquidable_menos_minimo"
    else if (identical(d$base_gate, "liquidable_general")) "liquidable_general"
    else if (identical(d$suma_bases, "imponibles")) "imponible" else "liquidable"
  valor <- switch(tipo,
    imponible_menos_minimo = max(0, bimp - l$minimo_personal_familiar_autonomico$total),
    imponible_menos_minimo_contribuyente_descendientes = max(0, bimp - m$contribuyente - m$descendientes),
    imponible_menos_minimo_descendientes = max(0, bimp - m$descendientes),
    general_menos_minimo = max(0, l$base_imponible_general - m$total),
    liquidable_general = l$base_liquidable_general,
    liquidable_menos_minimo = max(0, l$base_liquidable_general + l$base_liquidable_ahorro -
                                    l$minimo_personal_familiar_autonomico$total),
    imponible = bimp,
    liquidable = l$base_liquidable_general + l$base_liquidable_ahorro)
  list(tipo = tipo, valor = round(valor, 2))
}
# Estado de un límite: "fuera", "reducida" (dentro del tramo de reducción lineal) o "entra".
estado_limite <- function(valor, lim, tp) {
  tp <- unlist(tp)
  if (valor > lim) "fuera" else if (length(tp) == 2 && valor > tp[1]) "reducida" else "entra"
}
renta_deducciones <- function(b, t) {
  fichas <- ded[[t]]$fichas
  P <- cargar_parametros(t, EJERCICIO)
  # individual: la persona sola; conjunta: la misma persona con un hijo (familia
  # monoparental), la unidad familiar más pequeña que puede declarar en conjunta
  l <- sueldo_neto(b, t, EJERCICIO)$liquidacion
  cot <- cotizaciones_trabajador(b, P)
  hc <- nuevo_hogar("renta-conjunta", t, list(
    persona("d1", "declarante", 40, trabajo = list(dinerarias = b, cotizaciones_ss = cot)),
    persona("h1", "descendiente", EDADES_HIJOS[1])), EJERCICIO, tipo_unidad_familiar = "monoparental")
  lc <- liquidar(hc, P, "conjunta")
  lapply(fichas, function(f) {
    puertas <- list(); sin_limite <- FALSE
    for (d in f$supuestos) {
      lim <- d[["base_max_individual"]]; bpm <- d[["base_max_por_miembro_uf"]]
      if (is.null(lim) && is.null(bpm)) { sin_limite <- TRUE; next }
      pb <- puerta_renta(d, l)
      p <- if (!is.null(bpm)) {
        # unidad familiar: el límite es por miembro; cuántos miembros hacen falta para entrar
        base_uf <- if (identical(d$suma_bases, "imponibles")) l$base_imponible_general + l$base_imponible_ahorro
                   else l$base_liquidable_general + l$base_liquidable_ahorro
        list(base = pb$tipo, valor = round(base_uf, 2), por_miembro = bpm, miembros = max(1, ceiling(base_uf / bpm)))
      } else {
        tp <- unlist(d[["taper_individual"]])
        limc <- d[["base_max_conjunta"]]
        conj <- if (!is.null(limc)) {
          pc <- puerta_renta(d, lc); tpc <- unlist(d[["taper_conjunta"]])
          c(list(valor = pc$valor, limite = limc, estado = estado_limite(pc$valor, limc, tpc)),
            if (length(tpc) == 2) list(reduccion_desde = tpc[1]) else NULL)
        }
        c(list(base = pb$tipo, valor = pb$valor, limite = lim, estado = estado_limite(pb$valor, lim, tp)),
          if (length(tp) == 2) list(reduccion_desde = tp[1]) else NULL,
          if (!is.null(conj)) list(conjunta = conj) else NULL)
      }
      if (!any(vapply(puertas, function(q) identical(q, p), logical(1)))) puertas[[length(puertas) + 1]] <- p
    }
    list(titulo = f$titulo, sin_limite = sin_limite, puertas = puertas)
  })
}
TERR_RENTA <- names(Filter(function(x) identical(x$regimen, "comun"), ded))
detalle_neto <- setNames(lapply(IMPORTES_TERRITORIO, function(b) {
  setNames(lapply(TERR_NETO, function(t) {
    c(list(hijo1 = corto_neto(sueldo_neto(b, t, EJ_NETO, hijos = EDADES_HIJOS[1])),
           hijos2 = corto_neto(sueldo_neto(b, t, EJ_NETO, hijos = EDADES_HIJOS)),
           pareja = neto_pareja(b, t),
           pareja_hijos2 = neto_pareja(b, t, EDADES_HIJOS),
           mas_1000 = corto_neto(sueldo_neto(b + 1000, t, EJ_NETO))[c("irpf", "neto")]),
      if (t %in% TERR_RENTA) list(renta = renta_deducciones(b, t)) else NULL)
  }), TERR_NETO)
}), clave(IMPORTES_TERRITORIO))

# -----------------------------------------------------------------------------
# 5 bis) Sueldo neto × situación familiar × territorio (web/sueldo-neto/<bruto>/<territorio>/
#    <situacion>/, páginas noindex y fuera del sitemap; tools/seo_sueldo_situacion.mjs).
#    Las situaciones, ordenadas por frecuencia de hogares según el INE (EPF, tabla 73838), y
#    sus supuestos están en docs/situaciones_familiares.md. Un solo sueldo en el hogar: el
#    declarante cobra el bruto de la página y su cónyuge (si lo hay) no tiene rentas.
#    La liquidación es la de liquidar() con modo automático (individual o conjunta, la mejor).
# -----------------------------------------------------------------------------
IMPORTES_SITUACION <- c(18000, 20000, 22000, 24000, 25000, 28000, 30000, 32000, 35000, 36000,
                        40000, 45000, 50000, 60000)
stopifnot(all(IMPORTES_SITUACION %in% IMPORTES_TERRITORIO))
EDAD_MAYOR <- 66
EDADES_FAMILIA <- c(6, 9, 12)   # edades de los hijos: el 1.º, el 2.º y el 3.º
# slug, tipo de hogar del INE, pareja (cónyuge sin rentas), edad del declarante, hijos
SITUACIONES <- list(
  list(slug = "pareja-un-sueldo", hogar_ine = "Pareja sin hijos", pareja = TRUE, edad = 40, hijos = 0),
  list(slug = "pareja-con-1-hijo", hogar_ine = "Pareja con 1 hijo", pareja = TRUE, edad = 40, hijos = 1),
  list(slug = "pareja-con-2-hijos", hogar_ine = "Pareja con 2 hijos", pareja = TRUE, edad = 40, hijos = 2),
  list(slug = "mayor-65", hogar_ine = "Persona sola de 65 o más años", pareja = FALSE, edad = EDAD_MAYOR, hijos = 0),
  list(slug = "monoparental", hogar_ine = "Un adulto con hijos", pareja = FALSE, edad = 40, hijos = 1)
)
# Pendiente (no entra en esta tanda): «pareja con 3 o más hijos» (INE 5,72 % de los hogares). Con 3 hijos
# la calculadora web supone familia numerosa general y, en declaración individual, R y JS reparten la
# deducción entre los dos cónyuges de forma distinta en el resultado de nivel superior (R: solo el
# declarante; JS: la suma). Hasta aclararlo, sin esa situación.
minimos_vista <- function(l) {
  m <- l$minimo_personal_familiar
  if (is.null(m) || !is.list(m)) return(NULL)
  m[intersect(c("total", "contribuyente", "descendientes", "ascendientes"), names(m))]
}
resumen_liq <- function(l, cot, b) {
  irpf <- red2(l$cuota_resultante_autoliquidacion - (l$deducciones_cuota_diferencial$total %||% 0))
  ded <- l$deducciones_autonomicas$detalle %||% list()
  ded <- ded[vapply(ded, function(x) is.numeric(x) && x != 0, NA)]
  list(irpf = irpf, neto = red2(b - cot - irpf), modo = l$modo_tributacion_elegido,
       cuota_individual = l$comparativa$individual %||% NULL, cuota_conjunta = l$comparativa$conjunta %||% NULL,
       minimos = minimos_vista(l),
       reduccion_conjunta = l$reducciones_base$tributacion_conjunta %||% 0,
       deducciones = lapply(names(ded), function(k) list(id = k, importe = red2(ded[[k]]))),
       cuota_diferencial_deducciones = red2(l$deducciones_cuota_diferencial$total %||% 0))
}
liq_situacion <- function(b, t, s) {
  P <- cargar_parametros(t, EJ_NETO)
  cot <- cotizaciones_trabajador(b, P)
  hijos <- if (s$hijos > 0) EDADES_FAMILIA[seq_len(s$hijos)] else integer()
  d1 <- persona("d1", "declarante", s$edad, trabajo = list(dinerarias = b, cotizaciones_ss = cot))
  desc <- lapply(seq_along(hijos), function(i) persona(paste0("h", i), "descendiente", hijos[[i]]))
  if (s$pareja) {
    h <- nuevo_hogar("situacion", t, c(list(d1, persona("c1", "conyuge", s$edad)), desc), EJ_NETO,
                     tipo_unidad_familiar = "biparental")
  } else {
    h <- nuevo_hogar("situacion", t, c(list(d1), desc), EJ_NETO,
                     tipo_unidad_familiar = if (length(hijos)) "monoparental" else "ninguna")
  }
  resumen_liq(liquidar(h, P), cot, b)
}
situaciones_neto <- setNames(lapply(IMPORTES_SITUACION, function(b) {
  setNames(lapply(TERR_NETO, function(t) {
    x <- setNames(lapply(SITUACIONES, function(s) liq_situacion(b, t, s)),
                  vapply(SITUACIONES, function(s) s$slug, ""))
    # la persona sola, sin hijos, de 40 años: el punto de comparación de todas las páginas
    x[["base"]] <- liq_situacion(b, t, list(pareja = FALSE, edad = 40, hijos = 0))
    x
  }), TERR_NETO)
}), clave(IMPORTES_SITUACION))

# Qué son las deducciones que aparecen (id → título, norma y estado), con los datos de params/.
meta_deduccion <- function(t, id) {
  j <- cargar_parametros(t, EJ_NETO)$jurisdiccion
  d <- Filter(function(x) identical(x$id, id), j$deducciones_autonomicas$lista %||% list())
  d <- if (length(d)) d[[1]] else
    j[[paste0("deduccion_", id)]] %||% j[[id]] %||% j[[paste0(id, "_deduccion")]] %||% j[[paste0("deduccion_", id, "_cuota")]]
  if (is.null(d)) return(list(norma = NULL, estado = NULL, titulo = NULL))
  # título de la ficha solo en régimen común y si la deducción es publicable (confirmada, fuente primaria)
  tit <- if (t %in% TERRITORIOS_COMUN && is.character(d$fuente) && es_publicable(d)) titulo_aeat(d$fuente) else NA_character_
  list(titulo = if (is.na(tit)) NULL else tit, norma = d$norma, estado = d$estado)
}
deducciones_vistas <- lapply(setNames(TERR_NETO, TERR_NETO), function(t) {
  ids <- unique(unlist(lapply(situaciones_neto, function(porB)
    lapply(porB[[t]], function(s) vapply(s$deducciones, function(d) d$id, "")))))
  setNames(lapply(ids, function(id) meta_deduccion(t, id)), ids)
})
P_sit <- cargar_parametros("ES-MD", EJ_NETO)$estatal
normativa_sit <- lapply(list(minimo_contribuyente = "minimo_contribuyente", minimo_descendientes = "minimo_descendientes",
                             reduccion_tributacion_conjunta = "reduccion_tributacion_conjunta"),
                        function(k) P_sit[[k]][intersect(c("norma", "fuente", "estado", "general", "incremento_mayor_65",
                                                          "importes", "incremento_menor_3_anios", "biparental", "monoparental"),
                                                        names(P_sit[[k]]))])
seo_sueldo_situacion <- list(
  ejercicio = EJ_NETO,
  generado = as.character(Sys.Date()),
  supuesto = list(edad = 40, edad_mayor = EDAD_MAYOR, edades_hijos = as.list(EDADES_FAMILIA),
                  tipo_contrato = "indefinido", conyuge_sin_rentas = TRUE),
  situaciones = lapply(SITUACIONES, function(s) s[c("slug", "hogar_ine", "pareja", "edad", "hijos")]),
  importes = as.list(IMPORTES_SITUACION),
  normativa = normativa_sit,
  deducciones = deducciones_vistas,
  territorios = situaciones_neto
)

cargar_parametros <- .cargar_parametros_original

seo_sueldo_neto <- list(
  ejercicio = EJ_NETO,
  generado = as.character(Sys.Date()),
  supuesto = list(edad = 40, hijos = 0, tipo_contrato = "indefinido"),
  cotizaciones = list(norma = ct26$norma, fuente = ct26$fuente, tipos = ct26$tipos,
                      base_maxima_mensual = ct26$base_maxima_mensual),
  nombres = setNames(lapply(TERR_NETO, function(t) territorios[[t]]$nombre), TERR_NETO),
  importes_anuales = as.list(IMPORTES_ANUALES),
  importes_territorio = as.list(IMPORTES_TERRITORIO),
  mensuales = as.list(MENSUALES),
  sueldos = sueldos_neto,
  detalle = list(
    edades_hijos = as.list(EDADES_HIJOS),
    ejercicio_deducciones = EJERCICIO,
    territorios = detalle_neto
  )
)

# -----------------------------------------------------------------------------
comprobar <- "--comprobar" %in% commandArgs(trailingOnly = TRUE)
ok1 <- escribir(seo_comparativas, "web/datos/seo_comparativas.json", comprobar,
                paste(", ejercicio", EJERCICIO, ",", length(SALARIOS), "sueldos de referencia"))
ok2 <- escribir(seo_territorios, "web/datos/seo_territorios.json", comprobar,
                paste(", ejercicio", EJERCICIO, ",", length(territorios), "territorios"))
ok3 <- escribir(seo_deducciones, "web/datos/seo_deducciones.json", comprobar,
                paste(", ejercicio", EJERCICIO, ",", length(ded), "territorios con deducciones publicables"))
ok4 <- escribir(seo_guias, "web/datos/seo_guias.json", comprobar, ", datos de las guías")
ok5 <- escribir(seo_sueldo_neto, "web/datos/seo_sueldo_neto.json", comprobar,
                paste(", ejercicio", EJ_NETO, ",", length(IMPORTES_NETO), "importes x", length(TERR_NETO), "territorios"))
ok6 <- escribir(seo_sueldo_situacion, "web/datos/seo_sueldo_situacion.json", comprobar,
                paste(", ejercicio", EJ_NETO, ",", length(IMPORTES_SITUACION), "importes x", length(TERR_NETO), "territorios x", length(SITUACIONES), "situaciones"))
if (comprobar && !(ok1 && ok2 && ok3 && ok4 && ok5 && ok6)) quit(status = 1)
