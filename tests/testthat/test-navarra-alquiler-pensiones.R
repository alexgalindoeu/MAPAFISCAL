# Navarra: emancipación (art. 68 quinquies.A), alquiler de vivienda (art. 62.2) y pensiones de
# jubilación (art. 68.B): errores E8 a E12 de la ficha de Navarra. Ejemplos del Manual teórico
# Renta 2025 de Hacienda Foral de Navarra, págs. 233 y 234. Cálculos en docs/03 (sección Navarra).

nc <- function(miembros, uf = "ninguna", ejercicio = 2025)
  nuevo_hogar("n", "ES-NC", miembros, ejercicio = ejercicio, tipo_unidad_familiar = uf)
sueldo <- function(x) list(dinerarias = x, cotizaciones_ss = 0)
det <- function(l) l$deducciones_autonomicas$detalle
cd <- function(l) l$deducciones_cuota_diferencial$detalle

test_that("E8: emancipación hasta los 34 años en 2025 y hasta los 35 en 2026", {
  p <- function(edad) persona("d1", "declarante", edad, trabajo = sueldo(18000), alquiler_vivienda_pagos = 7200, cobra_emancipa = TRUE)
  expect_equal(cd(liquidar(nc(list(p(34)))))$emancipacion, 3360)
  expect_null(cd(liquidar(nc(list(p(35)))))$emancipacion)
  expect_equal(cd(liquidar(nc(list(p(35)), ejercicio = 2026)))$emancipacion, 3360)
})

test_that("E9: emancipación solo con el abono pedido, alquiler <= 700 €/mes, rentas >= 3.000 y 280 € por vivienda", {
  p <- function(...) persona("d1", "declarante", 26, trabajo = sueldo(18000), ...)
  # 600 €/mes, un titular: 12 × 280 = 3.360
  expect_equal(cd(liquidar(nc(list(p(alquiler_vivienda_pagos = 7200, cobra_emancipa = TRUE)))))$emancipacion, 3360)
  # sin haber pedido el abono anticipado no hay derecho: va por el art. 62.2 (20 % hasta 1.600 €)
  l <- liquidar(nc(list(p(alquiler_vivienda_pagos = 7200))))
  expect_null(cd(l)$emancipacion); expect_equal(det(l)$alquiler_vivienda, 1440)
  # 750 €/mes: más de 700
  expect_null(cd(liquidar(nc(list(p(alquiler_vivienda_pagos = 9000, cobra_emancipa = TRUE)))))$emancipacion)
  # rentas inferiores a 3.000 €
  expect_null(cd(liquidar(nc(list(persona("d1", "declarante", 26, trabajo = sueldo(2500), alquiler_vivienda_pagos = 4800,
                                          cobra_emancipa = TRUE)))))$emancipacion)
  # dos titulares, 650 €/mes en total: en 2025 se divide el límite del C.7 (250 €): 125 €/mes,
  # 1.500 € cada uno; desde 2026, 280 €: 1.680 € cada uno (LF 17/2025)
  dos <- function(ej) liquidar(nc(list(persona("d1", "declarante", 26, trabajo = sueldo(15000), alquiler_vivienda_pagos = 3900,
                                               cobra_emancipa = TRUE, alquiler_mensual = 650, titulares_alquiler = 2)), ejercicio = ej))
  expect_equal(cd(dos(2025))$emancipacion, 1500)
  expect_equal(cd(dos(2026))$emancipacion, 1680)
  # con 400 €/mes el 50 % (200 €) no llega al límite: 100 €/mes cada uno
  expect_equal(cd(liquidar(nc(list(persona("d1", "declarante", 26, trabajo = sueldo(15000), alquiler_vivienda_pagos = 2400,
                                           cobra_emancipa = TRUE, alquiler_mensual = 400, titulares_alquiler = 2)))))$emancipacion, 1200)
  # pareja (unidad familiar): las rentas de los dos cuentan para el límite de 33.000 €
  pareja <- function(s2) nc(list(persona("d1", "declarante", 26, trabajo = sueldo(15000), alquiler_vivienda_pagos = 3900, cobra_emancipa = TRUE),
                                 persona("d2", "conyuge", 27, trabajo = sueldo(s2), alquiler_vivienda_pagos = 3900)), "biparental")
  expect_equal(cd(liquidar(pareja(15000), modo = "individual"))$emancipacion, 1500)   # 2 titulares: 250 / 2 × 12
  expect_null(cd(liquidar(pareja(20000), modo = "individual"))$emancipacion)   # 35.000 > 33.000
})

test_that("E12: alquiler en conjunta por sujeto pasivo (manual, págs. 233 y 234)", {
  # 233 (1): 29.000 y 36.000, 45 años, 7.000 de alquiler a medias: conjunta 0; individual 525 y 0
  h <- nc(list(persona("d1", "declarante", 45, trabajo = sueldo(29000), alquiler_vivienda_pagos = 3500),
               persona("d2", "conyuge", 45, trabajo = sueldo(36000), alquiler_vivienda_pagos = 3500)), "biparental")
  expect_null(det(liquidar(h, modo = "conjunta"))$alquiler_vivienda)
  expect_equal(det(liquidar(h, modo = "individual"))$alquiler_vivienda, 525)
  # 233 (2): 28 y 31 años, 22.000 y 36.000, 18.000 a medias: conjunta 1.600 + 1.350 = 2.950; individual 1.600
  h <- nc(list(persona("d1", "declarante", 28, trabajo = sueldo(22000), alquiler_vivienda_pagos = 9000),
               persona("d2", "conyuge", 31, trabajo = sueldo(36000), alquiler_vivienda_pagos = 9000)), "biparental")
  expect_equal(det(liquidar(h, modo = "conjunta"))$alquiler_vivienda, 2950)
  expect_equal(det(liquidar(h, modo = "individual"))$alquiler_vivienda, 1600)
  # 234 (3): 22.000 y 29.500; ella paga los 11.000: 1.500 en las dos modalidades
  h <- nc(list(persona("d1", "declarante", 40, trabajo = sueldo(22000), alquiler_vivienda_pagos = 11000),
               persona("d2", "conyuge", 40, trabajo = sueldo(29500))), "biparental")
  expect_equal(det(liquidar(h, modo = "conjunta"))$alquiler_vivienda, 1500)
  expect_equal(det(liquidar(h, modo = "individual"))$alquiler_vivienda, 1500)
  # 234 (4): madre de 29 años con un hijo de 6; 45.000; alquiler de 8.400: conjunta 1.600; individual 0
  h <- nc(list(persona("d1", "declarante", 29, trabajo = sueldo(45000), alquiler_vivienda_pagos = 8400),
               persona("h1", "descendiente", 6)), "monoparental")
  expect_equal(det(liquidar(h, modo = "conjunta"))$alquiler_vivienda, 1600)
  expect_null(det(liquidar(h, modo = "individual"))$alquiler_vivienda)
})

test_that("E10-E11: pensión de jubilación con la pensión mínima y el límite de la unidad familiar", {
  pen <- function(x, edad = 70, ...) persona("d1", "declarante", edad, trabajo = list(dinerarias = x, cotizaciones_ss = 0, pension_jubilacion = TRUE), ...)
  # sin unidad familiar: 13.000 + 8.000 de intereses; 1.490 − (22.490 − 21.619,59) = 619,59
  l <- liquidar(nc(list(pen(13000, capital_mobiliario = list(intereses = 8000)))))
  expect_equal(cd(l)$pension_jubilacion, 619.59)
  # E11: 11.000 a los 70 sin complemento, por debajo de la mínima (12.241,60): 0
  expect_null(cd(liquidar(nc(list(pen(11000)))))$pension_jubilacion)
  # con complemento a mínimos (68.B.1): 14.490 − 12.241,60 (mínima de su clase), sin límite de
  # rentas sin unidad familiar
  l <- liquidar(nc(list(pen(11000, pension_complemento_minimos = TRUE, capital_mobiliario = list(intereses = 15000)))))
  expect_equal(cd(l)$pension_jubilacion, 2248.40)
  # E10: en unidad familiar, en individual también cuentan las rentas del cónyuge (28.980 €)
  h <- function(s2) nc(list(pen(13000), persona("d2", "conyuge", 68, trabajo = sueldo(s2))), "biparental")
  expect_null(cd(liquidar(h(16000), modo = "individual"))$pension_jubilacion)                 # exceso 1.510
  expect_equal(cd(liquidar(h(14600), modo = "individual"))$pension_jubilacion, 1380)           # exceso 110
})
