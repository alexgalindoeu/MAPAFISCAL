# Deducciones autonómicas de Extremadura (DL 1/2018). Ver docs/03_casos_validacion.md.

test_that("Extremadura: material escolar 15 € por hijo de 6 a 15 años (renta <= 19.000)", {
  h <- nuevo_hogar("v","ES-EX", list(persona("d1","declarante",40,
    trabajo=list(dinerarias=17000, cotizaciones_ss=1080)),
    persona("h1","descendiente",5), persona("h2","descendiente",7),
    persona("h3","descendiente",12), persona("h4","descendiente",16)),
    tipo_unidad_familiar="monoparental")
  # solo h2 (7) y h3 (12) -> 2 x 15 = 30
  expect_equal(liquidar(h, modo="individual")$deducciones_autonomicas$detalle$material_escolar, 30)

  h2 <- nuevo_hogar("v","ES-EX", list(persona("d1","declarante",40,
    trabajo=list(dinerarias=30000, cotizaciones_ss=1905)),
    persona("h1","descendiente",10)), tipo_unidad_familiar="monoparental")
  expect_null(liquidar(h2, modo="individual")$deducciones_autonomicas$detalle$material_escolar)
})

test_that("Extremadura: partos múltiples 300 € por hijo, solo si parto múltiple", {
  h <- nuevo_hogar("v","ES-EX", list(persona("d1","declarante",34,
    trabajo=list(dinerarias=16000, cotizaciones_ss=1016)),
    persona("h1","descendiente",0, nacido_en_ejercicio=TRUE),
    persona("h2","descendiente",0, nacido_en_ejercicio=TRUE)),
    tipo_unidad_familiar="monoparental", parto_multiple=TRUE)
  expect_equal(liquidar(h, modo="individual")$deducciones_autonomicas$detalle$partos_multiples, 600)

  # sin marcar parto múltiple -> no aplica
  h2 <- nuevo_hogar("v","ES-EX", list(persona("d1","declarante",34,
    trabajo=list(dinerarias=16000, cotizaciones_ss=1016)),
    persona("h1","descendiente",0, nacido_en_ejercicio=TRUE),
    persona("h2","descendiente",0, nacido_en_ejercicio=TRUE)),
    tipo_unidad_familiar="monoparental")
  expect_null(liquidar(h2, modo="individual")$deducciones_autonomicas$detalle$partos_multiples)
})

test_that("Extremadura: cuidado de hijos <= 14 años (10 %, límite 400 €)", {
  d1 <- persona("d1","declarante",38, trabajo=list(dinerarias=17000, cotizaciones_ss=1080))
  d1$gastos_cuidado_hijos <- 5000
  h <- nuevo_hogar("v","ES-EX", list(d1, persona("h1","descendiente",10)),
                   tipo_unidad_familiar="monoparental")
  # 10 % de 5.000 = 500 -> topado a 400
  expect_equal(liquidar(h, modo="individual")$deducciones_autonomicas$detalle$cuidado_hijos_menores_14, 400)

  d2 <- persona("d1","declarante",38, trabajo=list(dinerarias=17000, cotizaciones_ss=1080))
  d2$gastos_cuidado_hijos <- 5000
  h2 <- nuevo_hogar("v","ES-EX", list(d2, persona("h1","descendiente",16)),
                    tipo_unidad_familiar="monoparental")
  expect_null(liquidar(h2, modo="individual")$deducciones_autonomicas$detalle$cuidado_hijos_menores_14)
})

test_that("Extremadura: cuidado de familiares con discapacidad >= 65 % (150 €)", {
  h <- nuevo_hogar("v","ES-EX", list(persona("d1","declarante",45,
    trabajo=list(dinerarias=17000, cotizaciones_ss=1080)),
    persona("h1","descendiente",12, discapacidad="65_mas")),
    tipo_unidad_familiar="monoparental")
  expect_equal(liquidar(h, modo="individual")$deducciones_autonomicas$detalle$cuidado_familiares_discapacidad, 150)

  h2 <- nuevo_hogar("v","ES-EX", list(persona("d1","declarante",45,
    trabajo=list(dinerarias=17000, cotizaciones_ss=1080)),
    persona("h1","descendiente",12, discapacidad="33_64")),
    tipo_unidad_familiar="monoparental")
  expect_null(liquidar(h2, modo="individual")$deducciones_autonomicas$detalle$cuidado_familiares_discapacidad)
})

test_that("Extremadura: arrendamiento de vivienda habitual (30 %, límite 1.000 €)", {
  h <- nuevo_hogar("v","ES-EX", list(persona("d1","declarante",30,
    trabajo=list(dinerarias=20000, cotizaciones_ss=1270), alquiler_vivienda_pagos=6000)))
  # 30 % de 6.000 = 1.800 -> 1.000
  expect_equal(liquidar(h)$deducciones_autonomicas$detalle$arrendamiento_vivienda_habitual, 1000)
})

test_that("Extremadura: acogimiento de menores 250 € por menor, a partes iguales en individual (art. 4)", {
  h <- nuevo_hogar("v","ES-EX", list(
    persona("d1","declarante",45, trabajo=list(dinerarias=30000, cotizaciones_ss=1905)),
    persona("d2","conyuge",44, trabajo=list(dinerarias=26000, cotizaciones_ss=1651)),
    persona("h1","descendiente",8, acogimiento_familiar=TRUE)), tipo_unidad_familiar="biparental")
  expect_equal(liquidar(h, modo="individual")$deducciones_autonomicas$detalle$acogimiento_menores, 125)
  expect_equal(liquidar(h, modo="conjunta")$deducciones_autonomicas$detalle$acogimiento_menores, 250)
})

# --- Deducciones de vivienda compartidas (2026-12-06), ver docs/03_casos_validacion.md ---
pv <- function(id, rol, edad, b, cot, ...) { p <- persona(id, rol, edad, trabajo = list(dinerarias = b, cotizaciones_ss = cot))
  x <- list(...); for (k in names(x)) p[[k]] <- x[[k]]; p }

test_that("Extremadura: primera vivienda de jóvenes y víctimas del terrorismo (art. 8) e intereses (art. 11 quater)", {
  h <- nuevo_hogar("v", "ES-EX", list(pv("d1", "declarante", 30, 24000, 1524, pagos_adquisicion_vivienda_sin_intereses = 6000,
                                         intereses_hipoteca_vivienda_habitual = 1200, primera_vivienda = TRUE)),
                   municipio_habitantes = 1500)
  d <- liquidar(h, modo = "individual")$deducciones_autonomicas$detalle
  expect_equal(d$vivienda_habitual_jovenes_municipio_pequeno, 300)   # 5 % de 6.000
  expect_equal(d$intereses_financiacion_vivienda_jovenes, 250)       # 25 % de 1.000
  h <- nuevo_hogar("v", "ES-EX", list(pv("d1", "declarante", 50, 15000, 953, pagos_adquisicion_vivienda_sin_intereses = 12000,
                                         primera_vivienda = TRUE, vivienda_protegida = TRUE, victima_terrorismo = TRUE)))
  expect_equal(liquidar(h, modo = "individual")$deducciones_autonomicas$detalle$vivienda_habitual_victimas_terrorismo, 271.2)
  h$miembros[[1]]$victima_terrorismo <- FALSE      # con 50 años y sin ser víctima, no
  expect_length(liquidar(h, modo = "individual")$deducciones_autonomicas$detalle, 0)
})

test_that("Extremadura 2026 (Ley 2/2026): art. 8 al 10 % en municipios pequeños e intereses sin límite para la familia numerosa", {
  h <- nuevo_hogar("v", "ES-EX", list(pv("d1", "declarante", 30, 60000, 3810, pagos_adquisicion_vivienda_sin_intereses = 6000,
                                         intereses_hipoteca_vivienda_habitual = 1200, primera_vivienda = TRUE),
                                      persona("h1", "descendiente", 8), persona("h2", "descendiente", 5), persona("h3", "descendiente", 3)),
                   ejercicio = 2026, municipio_habitantes = 1500, familia_numerosa = "general", tipo_unidad_familiar = "monoparental")
  d <- liquidar(h, modo = "individual")$deducciones_autonomicas$detalle
  expect_equal(d$vivienda_habitual_jovenes_municipio_pequeno_familia_numerosa, 600)   # 10 % de 6.000
  expect_equal(d$intereses_financiacion_vivienda_jovenes_familia_numerosa, 250)
})

test_that("Extremadura: límites de renta del art. 12 bis y de los arts. 6 y 9 (cotejo con el Manual 2025)", {
  mat <- function(renta, municipio = NULL, fn = "no") {
    hijos <- lapply(1:3, function(i) persona(paste0("h", i), "descendiente", 5 + 2 * i))
    h <- nuevo_hogar("v","ES-EX", c(list(persona("d1","declarante",40,
      trabajo=list(dinerarias=renta, cotizaciones_ss=round(renta*0.0635)))), hijos),
      tipo_unidad_familiar="monoparental", familia_numerosa=fn, municipio_habitantes=municipio)
    liquidar(h, modo="individual")$deducciones_autonomicas$detalle$material_escolar
  }
  # 23.000 €: base imponible 23.000 − 1.461 − 2.000 = 19.539 > 19.000 -> no aplica en general
  expect_null(mat(23000))
  # en un municipio de menos de 3.000 habitantes el límite es 28.000: 3 hijos de 7, 9 y 11 años -> 45 €
  expect_equal(mat(23000, municipio = 1500), 45)
  # 40.000 € en municipio pequeño: sin familia numerosa no aplica; con familia numerosa no hay límite
  expect_null(mat(40000, municipio = 1500))
  expect_equal(mat(40000, municipio = 1500, fn = "general"), 45)

  # Alquiler (art. 9): límite de 28.000 € de bases imponibles: 25.000 € de trabajo -> aplica
  p <- persona("d1","declarante",30, trabajo=list(dinerarias=25000, cotizaciones_ss=1588))
  p$alquiler_vivienda_pagos <- 3000
  d <- liquidar(nuevo_hogar("v","ES-EX", list(p)))$deducciones_autonomicas$detalle
  expect_equal(d$arrendamiento_vivienda_habitual, 900)   # 30 % de 3.000
})

# --- Pendientes cargados en modo rápido (2026-12-06): ver docs/03_casos_validacion.md ---
ded_rapido_ex <- function(campos, edad = 40, bruto = 60000, modo = "individual", municipio = NULL,
                       discapacidad = "no", hijo = NULL) {
  d <- persona("d1", "declarante", edad, discapacidad = discapacidad,
               trabajo = list(dinerarias = bruto, cotizaciones_ss = round(bruto * 0.0635, 2)))
  for (k in names(campos)) d[[k]] <- campos[[k]]
  m <- list(d)
  if (!is.null(hijo)) m <- c(m, list(hijo))
  h <- nuevo_hogar("rapido", "ES-EX", m, municipio_habitantes = municipio,
                   tipo_unidad_familiar = if (is.null(hijo)) "ninguna" else "monoparental")
  liquidar(h, modo = modo)$deducciones_autonomicas$detalle
}

test_that("Extremadura: inversión en sociedades y donaciones culturales (arts. 11 y 11 quinquies) [modo rápido]", {
  expect_equal(ded_rapido_ex(list(inversion_nueva_creacion = 30000))$inversion_acciones_constitucion_ampliacion, 4000)
  expect_equal(ded_rapido_ex(list(donativos_cultura_deporte = 1000))$donaciones_culturales_deportistas, 200)
  expect_equal(ded_rapido_ex(list(donativos_cultura_deporte = 5000))$donaciones_culturales_deportistas, 500)
})
