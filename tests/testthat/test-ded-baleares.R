# Deducciones autonómicas de les Illes Balears (DL 1/2014). Ver docs/03_casos_validacion.md.

test_that("Balears: nacimiento por orden del hijo (800/1000/1200), límite 52.800 €", {
  h <- nuevo_hogar("v","ES-IB", list(persona("d1","declarante",34,
    trabajo=list(dinerarias=30000, cotizaciones_ss=1905)),
    persona("h1","descendiente",4),
    persona("h2","descendiente",0, nacido_en_ejercicio=TRUE)),
    tipo_unidad_familiar="monoparental")
  # el recién nacido es el 2.º hijo -> 1.000 €
  expect_equal(liquidar(h, modo="individual")$deducciones_autonomicas$detalle$nacimiento, 1000)

  # por encima de 52.800 € -> el 50 % (art. 6 ter): 800 / 2 = 400 €
  h2 <- nuevo_hogar("v","ES-IB", list(persona("d1","declarante",40,
    trabajo=list(dinerarias=70000, cotizaciones_ss=4445)),
    persona("h1","descendiente",0, nacido_en_ejercicio=TRUE)))
  d2 <- liquidar(h2, modo="individual")$deducciones_autonomicas$detalle
  expect_null(d2[["nacimiento"]])
  expect_equal(d2[["nacimiento_50"]], 400)
})

test_that("Balears: libros de texto 100 %, límite 220 €/hijo o 350 € (monoparental con 2 hijos)", {
  h1 <- persona("h1","descendiente",8);  h1$gastos_libros_texto <- 300
  h2 <- persona("h2","descendiente",12); h2$gastos_libros_texto <- 150
  h <- nuevo_hogar("v","ES-IB", list(persona("d1","declarante",42,
    trabajo=list(dinerarias=24000, cotizaciones_ss=1524)), h1, h2),
    tipo_unidad_familiar="monoparental")
  # monoparental con dos hijos: límite de 350 €/hijo (art. 4.4) -> 300 + 150 = 450 (con el
  # general de 220 €/hijo serían 370)
  expect_equal(liquidar(h, modo="individual")$deducciones_autonomicas$detalle[["libros_texto_monoparental"]], 450)
})

test_that("Balears: aprendizaje extraescolar de idiomas 15 %, límite 110 €/hijo", {
  h1 <- persona("h1","descendiente",10); h1$gastos_idiomas_extranjeros <- 1000
  h <- nuevo_hogar("v","ES-IB", list(persona("d1","declarante",40,
    trabajo=list(dinerarias=24000, cotizaciones_ss=1524)), h1),
    tipo_unidad_familiar="monoparental")
  # 15 % de 1000 = 150 -> topado a 110
  expect_equal(liquidar(h, modo="individual")$deducciones_autonomicas$detalle$aprendizaje_idiomas_extranjeros, 110)
})

test_that("Balears: conciliación menores de 6 años 40 %, límite 660 €", {
  d1 <- persona("d1","declarante",40, trabajo=list(dinerarias=24000, cotizaciones_ss=1524))
  d1$gastos_conciliacion_menores <- 2000
  h <- nuevo_hogar("v","ES-IB", list(d1, persona("h1","descendiente",4)),
                   tipo_unidad_familiar="monoparental")
  # 40 % de 2000 = 800 -> topado a 660
  expect_equal(liquidar(h, modo="individual")$deducciones_autonomicas$detalle$conciliacion_menores_6, 660)

  # hijo de 7 años -> no hay menor de 6 -> no aplica
  d2 <- persona("d1","declarante",40, trabajo=list(dinerarias=24000, cotizaciones_ss=1524))
  d2$gastos_conciliacion_menores <- 2000
  h2 <- nuevo_hogar("v","ES-IB", list(d2, persona("h1","descendiente",7)),
                    tipo_unidad_familiar="monoparental")
  expect_null(liquidar(h2, modo="individual")$deducciones_autonomicas$detalle$conciliacion_menores_6)
})

test_that("Balears: arrendamiento de vivienda habitual 15 %, límite 530 € (< 36 años)", {
  h <- nuevo_hogar("v","ES-IB", list(persona("d1","declarante",30,
    trabajo=list(dinerarias=24000, cotizaciones_ss=1524), alquiler_vivienda_pagos=5000)))
  # 15 % de 5000 = 750 -> topado a 530
  expect_equal(liquidar(h)$deducciones_autonomicas$detalle$arrendamiento_vivienda_habitual, 530)
})

# --- Deducciones de vivienda compartidas (2026-12-06), ver docs/03_casos_validacion.md ---
pv <- function(id, rol, edad, b, cot, ...) { p <- persona(id, rol, edad, trabajo = list(dinerarias = b, cotizaciones_ss = cot))
  x <- list(...); for (k in names(x)) p[[k]] <- x[[k]]; p }

test_that("Illes Balears: alquiler por traslado laboral a otra isla (art. 4 quinquies)", {
  h <- nuevo_hogar("v", "ES-IB", list(pv("d1", "declarante", 35, 30000, 1905, alquiler_traslado_isla_ib = 4000)))
  expect_equal(liquidar(h, modo = "individual")$deducciones_autonomicas$detalle$arrendamiento_traslado_laboral, 440)
})

test_that("Balears: cotejo 2025 — 4.º hijo 1.400 €, alquiler al 20 % (menor de 30) y límite de familia numerosa", {
  h <- nuevo_hogar("v","ES-IB", list(persona("d1","declarante",38, trabajo=list(dinerarias=30000, cotizaciones_ss=1905)),
    persona("h1","descendiente",9), persona("h2","descendiente",7), persona("h3","descendiente",4),
    persona("h4","descendiente",0, nacido_en_ejercicio=TRUE)), tipo_unidad_familiar="monoparental", familia_numerosa="general")
  expect_equal(liquidar(h, modo="individual")$deducciones_autonomicas$detalle[["nacimiento"]], 1400)
  joven <- nuevo_hogar("v","ES-IB", list(persona("d1","declarante",28,
    trabajo=list(dinerarias=26000, cotizaciones_ss=1651), alquiler_vivienda_pagos=6000)))
  expect_equal(liquidar(joven)$deducciones_autonomicas$detalle[["arrendamiento_vivienda_habitual_menores_30"]], 650)  # 20 % de 6.000 = 1.200 -> 650
  # 65 años trabajando: ya no aplica (exige no ejercer actividad; no modelado -> fuera)
  mayor <- nuevo_hogar("v","ES-IB", list(persona("d1","declarante",66,
    trabajo=list(dinerarias=26000, cotizaciones_ss=1651), alquiler_vivienda_pagos=6000)))
  expect_length(liquidar(mayor)$deducciones_autonomicas$detalle, 0)
  # familia numerosa general con base imponible de ~35.000 €: entra por el límite de 39.600 €
  fn <- nuevo_hogar("v","ES-IB", list(persona("d1","declarante",40,
    trabajo=list(dinerarias=39500, cotizaciones_ss=2508), alquiler_vivienda_pagos=3000),
    persona("h1","descendiente",5), persona("h2","descendiente",8), persona("h3","descendiente",11)),
    tipo_unidad_familiar="monoparental", familia_numerosa="general")
  expect_equal(liquidar(fn, modo="individual")$deducciones_autonomicas$detalle[["arrendamiento_vivienda_habitual_fn_general"]], 600)
})

# --- Pendientes cargados en modo rápido (2026-12-06): ver docs/03_casos_validacion.md ---
ded_rapido_ib <- function(campos, edad = 40, bruto = 60000, modo = "individual", municipio = NULL,
                       discapacidad = "no", hijo = NULL) {
  d <- persona("d1", "declarante", edad, discapacidad = discapacidad,
               trabajo = list(dinerarias = bruto, cotizaciones_ss = round(bruto * 0.0635, 2)))
  for (k in names(campos)) d[[k]] <- campos[[k]]
  m <- list(d)
  if (!is.null(hijo)) m <- c(m, list(hijo))
  h <- nuevo_hogar("rapido", "ES-IB", m, municipio_habitantes = municipio,
                   tipo_unidad_familiar = if (is.null(hijo)) "ninguna" else "monoparental")
  liquidar(h, modo = modo)$deducciones_autonomicas$detalle
}

test_that("Illes Balears: donaciones a I+D, lengua catalana y tercer sector (arts. 5, 5 quater y 5 quinquies) [modo rápido]", {
  expect_equal(ded_rapido_ib(list(donativos_investigacion = 1000))$donaciones_i_d_i, 250)
  expect_equal(ded_rapido_ib(list(donativos_lengua_catalana = 1000))$donaciones_lengua_catalana, 150)
  expect_equal(ded_rapido_ib(list(donativos_tercer_sector = 1000))$donaciones_tercer_sector, 41.25)
})
