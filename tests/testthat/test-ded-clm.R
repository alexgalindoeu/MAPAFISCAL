# Deducciones autonómicas de Castilla-La Mancha (Ley 8/2013). Ver docs/03_casos_validacion.md.

test_that("CLM: familia monoparental 200 €, base <= 27.000", {
  h <- nuevo_hogar("v","ES-CM", list(persona("d1","declarante",40,
    trabajo=list(dinerarias=25000, cotizaciones_ss=1587)),
    persona("h1","descendiente",7)), tipo_unidad_familiar="monoparental")
  expect_equal(liquidar(h, modo="individual")$deducciones_autonomicas$detalle$familia_monoparental, 200)

  h2 <- nuevo_hogar("v","ES-CM", list(persona("d1","declarante",40,
    trabajo=list(dinerarias=40000, cotizaciones_ss=2540)),
    persona("h1","descendiente",7)), tipo_unidad_familiar="monoparental")
  expect_null(liquidar(h2, modo="individual")$deducciones_autonomicas$detalle$familia_monoparental)
})

test_that("CLM: gastos de guardería 30 %, límite 500 €/hijo < 3", {
  h1 <- persona("h1","descendiente",1); h1$gastos_guarderia <- 3000
  h2 <- persona("h2","descendiente",2); h2$gastos_guarderia <- 1000
  h3 <- persona("h3","descendiente",4); h3$gastos_guarderia <- 2000   # fuera
  h <- nuevo_hogar("v","ES-CM", list(persona("d1","declarante",34,
    trabajo=list(dinerarias=24000, cotizaciones_ss=1524)), h1, h2, h3),
    tipo_unidad_familiar="monoparental")
  # 30% de 3000 = 900 -> 500 ; 30% de 1000 = 300 ; h3 excluido -> 800
  expect_equal(liquidar(h)$deducciones_autonomicas$detalle$gastos_guarderia, 800)
})

test_that("CLM: discapacidad del contribuyente (grado >= 65 %) -> 300 €", {
  mk <- function(grado, renta) {
    p <- persona("d1","declarante",55, discapacidad=grado,
                 trabajo=list(dinerarias=renta, cotizaciones_ss=round(renta*0.0635)))
    liquidar(nuevo_hogar("v","ES-CM", list(p)))$deducciones_autonomicas$detalle$discapacidad_contribuyente
  }
  expect_equal(mk("65_mas", 20000), 300)
  expect_null(mk("33_64", 20000))   # grado insuficiente
  expect_null(mk("65_mas", 40000))  # base > 27.000
})

test_that("CLM: contribuyente > 75 (150 €) y cuidado de ascendiente > 75 (150 €)", {
  h <- nuevo_hogar("v","ES-CM", list(
    persona("d1","declarante",78, trabajo=list(dinerarias=18000, cotizaciones_ss=0)),
    persona("a1","ascendiente",90, rentas_propias=0)))
  d <- liquidar(h, modo="individual")$deducciones_autonomicas$detalle
  expect_equal(d$contribuyente_mayor_75, 150)
  expect_equal(d$cuidado_ascendientes_75, 150)

  # contribuyente de 70 -> no aplica la de mayores de 75
  h2 <- nuevo_hogar("v","ES-CM", list(persona("d1","declarante",70,
    trabajo=list(dinerarias=18000, cotizaciones_ss=0))))
  expect_null(liquidar(h2)$deducciones_autonomicas$detalle$contribuyente_mayor_75)
})

test_that("CLM: acogimiento de menores 500/600 € y de mayores 600 €, con límite de 12.500 € (arts. 7 y 8)", {
  h <- function(s) nuevo_hogar("v","ES-CM", list(persona("d1","declarante",50,
    trabajo=list(dinerarias=s, cotizaciones_ss=round(s * 0.0635)), personas_acogidas_mayores = 1),
    persona("h1","descendiente",4, acogimiento_familiar=TRUE), persona("h2","descendiente",12, acogimiento_familiar=TRUE)),
    tipo_unidad_familiar="monoparental")
  d <- liquidar(h(15000), modo = "individual")$deducciones_autonomicas$detalle
  expect_equal(d$acogimiento_familiar_menores, 1100)          # 500 + 600
  expect_equal(d$acogimiento_no_remunerado_mayores_65, 600)
  d2 <- liquidar(h(20000), modo = "individual")$deducciones_autonomicas$detalle   # bases imponibles 15.570,05 > 12.500
  expect_null(d2$acogimiento_familiar_menores); expect_null(d2$acogimiento_no_remunerado_mayores_65)
})

# --- Deducciones de vivienda compartidas (2026-12-06), ver docs/03_casos_validacion.md ---
pv <- function(id, rol, edad, b, cot, ...) { p <- persona(id, rol, edad, trabajo = list(dinerarias = b, cotizaciones_ss = cot))
  x <- list(...); for (k in names(x)) p[[k]] <- x[[k]]; p }

test_that("CLM: alquiler por colectivos (arts. 9 a 9 quinquies) e intereses de la primera vivienda (art. 12)", {
  # monoparental: 15 % de 5.000 = 750 -> 500; gana a la de familia monoparental (200 €, art. 13.3.b)
  h <- nuevo_hogar("v", "ES-CM", list(pv("d1", "declarante", 40, 18000, 1143, alquiler_vivienda_pagos = 5000),
                                      persona("h1", "descendiente", 8)), tipo_unidad_familiar = "monoparental")
  d <- liquidar(h, modo = "individual")$deducciones_autonomicas$detalle
  expect_equal(d$arrendamiento_familias_monoparentales, 500)
  expect_null(d$familia_monoparental)
  # joven en municipio de 2.000 habitantes: 20 % de 4.000 = 800 -> 612 (la de 500 € queda fuera por el grupo)
  h <- nuevo_hogar("v", "ES-CM", list(pv("d1", "declarante", 30, 14000, 889, alquiler_vivienda_pagos = 4000)),
                   municipio_habitantes = 2000)
  d <- liquidar(h, modo = "individual")$deducciones_autonomicas$detalle
  expect_equal(d$arrendamiento_vivienda_habitual_joven_municipio_pequeno, 612)
  expect_null(d[["arrendamiento_vivienda_habitual_joven"]])
  # base imponible − mínimo por descendientes > 12.500 -> sin deducción por alquiler
  h <- nuevo_hogar("v", "ES-CM", list(pv("d1", "declarante", 30, 30000, 1905, alquiler_vivienda_pagos = 4000)))
  expect_null(liquidar(h, modo = "individual")$deducciones_autonomicas$detalle$arrendamiento_vivienda_habitual_joven)
  # intereses (hipoteca variable, primera vivienda): base 26.095 -> límite de 100 €
  h <- nuevo_hogar("v", "ES-CM", list(pv("d1", "declarante", 35, 30000, 1905, intereses_hipoteca_vivienda_habitual = 800,
                                         primera_vivienda = TRUE, hipoteca_interes_variable = TRUE)))
  d <- liquidar(h, modo = "individual")$deducciones_autonomicas$detalle
  expect_equal(d$intereses_primera_vivienda_40_renta_media, 100)
  expect_null(d[["intereses_primera_vivienda_40"]])
  # sin hipoteca variable: no aplica (las dos circunstancias a la vez)
  h$miembros[[1]]$hipoteca_interes_variable <- FALSE
  expect_null(liquidar(h, modo = "individual")$deducciones_autonomicas$detalle$intereses_primera_vivienda_40_renta_media)
})

test_that("CLM: cotejo con el Manual 2025 (familia numerosa con discapacidad, guardería a los 3 años, alquiler joven)", {
  # Art. 2.2: familia numerosa 300 € (general) / 900 € (especial) con un descendiente con discapacidad >= 65 %
  fn <- function(cat, disc) {
    hijos <- lapply(1:3, function(i) persona(paste0("h", i), "descendiente", 3 * i,
                                              discapacidad = if (i == 1) disc else "no"))
    h <- nuevo_hogar("v","ES-CM", c(list(persona("d1","declarante",45,
      trabajo=list(dinerarias=20000, cotizaciones_ss=1270))), hijos),
      tipo_unidad_familiar="monoparental", familia_numerosa=cat)
    d <- liquidar(h, modo="individual")$deducciones_autonomicas$detalle
    sum(unlist(d[grepl("^familia_numerosa", names(d))]))
  }
  expect_equal(fn("general", "no"), 200)
  expect_equal(fn("general", "65_mas"), 300)
  expect_equal(fn("especial", "no"), 400)
  expect_equal(fn("especial", "65_mas"), 900)

  # Art. 3 bis.3: el año en que el hijo cumple 3 años, límite de 250 €
  h3 <- persona("h1","descendiente",3); h3$gastos_guarderia <- 2000
  h <- nuevo_hogar("v","ES-CM", list(persona("d1","declarante",34,
    trabajo=list(dinerarias=24000, cotizaciones_ss=1524)), h3), tipo_unidad_familiar="monoparental")
  d <- liquidar(h, modo="individual")$deducciones_autonomicas$detalle
  expect_equal(d$gastos_guarderia_3_anios, 250)   # 30 % de 2.000 = 600 -> 250
  expect_null(d[["gastos_guarderia"]])

  # Art. 9.3.b: base imponible total − mínimo por descendientes <= 12.500 € (sin hijos: la base imponible)
  alq <- function(renta) {
    p <- persona("d1","declarante",30, trabajo=list(dinerarias=renta, cotizaciones_ss=round(renta*0.0635)))
    p$alquiler_vivienda_pagos <- 6000
    liquidar(nuevo_hogar("v","ES-CM", list(p)))$deducciones_autonomicas$detalle$arrendamiento_vivienda_habitual_joven
  }
  expect_equal(alq(14000), 500)   # 14.000 − 889 − 2.000 − reducción del art. 20 < 12.500; 15 % de 6.000 = 900 -> 500
  expect_null(alq(20000))         # 20.000 − 1.270 − 2.000 = 16.730 > 12.500

  # Art. 6.2: el ascendiente cuenta solo por tener más de 75 años, no por discapacidad
  h <- nuevo_hogar("v","ES-CM", list(
    persona("d1","declarante",50, trabajo=list(dinerarias=18000, cotizaciones_ss=1143)),
    persona("a1","ascendiente",70, discapacidad="65_mas", rentas_propias=0)))
  expect_null(liquidar(h, modo="individual")$deducciones_autonomicas$detalle$cuidado_ascendientes_75)
})

# --- Pendientes cargados en modo rápido (2026-12-06): ver docs/03_casos_validacion.md ---
ded_rapido_cm <- function(campos, edad = 40, bruto = 60000, modo = "individual", municipio = NULL,
                       discapacidad = "no", hijo = NULL) {
  d <- persona("d1", "declarante", edad, discapacidad = discapacidad,
               trabajo = list(dinerarias = bruto, cotizaciones_ss = round(bruto * 0.0635, 2)))
  for (k in names(campos)) d[[k]] <- campos[[k]]
  m <- list(d)
  if (!is.null(hijo)) m <- c(m, list(hijo))
  h <- nuevo_hogar("rapido", "ES-CM", m, municipio_habitantes = municipio,
                   tipo_unidad_familiar = if (is.null(hijo)) "ninguna" else "monoparental")
  liquidar(h, modo = modo)$deducciones_autonomicas$detalle
}

test_that("Castilla-La Mancha: donativos, sociedades mercantiles y economía social (arts. 10, 11, 11 bis, 12 sexies y 12 septies) [modo rápido]", {
  expect_equal(ded_rapido_cm(list(donativos_cooperacion_social_cm = 1000))$donativos_cooperacion_social, 150)
  expect_equal(ded_rapido_cm(list(donativos_investigacion = 1000))$donativos_i_d_i, 150)
  expect_equal(ded_rapido_cm(list(donativos_patrimonio_cultural = 1000))$donativos_patrimonio_cultural, 150)
  expect_equal(ded_rapido_cm(list(inversion_nueva_creacion = 30000))$inversion_sociedades_mercantiles, 4000)
  expect_equal(ded_rapido_cm(list(inversion_economia_social = 10000))$inversion_economia_social, 2000)
})

test_that("CLM: nacimiento 100 / 500 / 900 € según el parto sea de 1, 2 o 3+ hijos (art. 1)", {
  nac <- function(n, multiple) {
    hijos <- lapply(seq_len(n), function(i) persona(paste0("h", i), "descendiente", 0, nacido_en_ejercicio = TRUE))
    h <- nuevo_hogar("v", "ES-CM", c(list(persona("d1","declarante",36,
      trabajo=list(dinerarias=25000, cotizaciones_ss=1587))), hijos),
      tipo_unidad_familiar="monoparental", parto_multiple = multiple)
    liquidar(h, modo="individual")$deducciones_autonomicas$detalle$nacimiento_adopcion
  }
  expect_equal(nac(1, FALSE), 100)
  expect_equal(nac(2, TRUE), 500)
  expect_equal(nac(3, TRUE), 900)
})
