# Navarra: deducción transitoria por inversión en vivienda habitual adquirida antes de 2013
# (DT 15.ª DFL 4/2008 y art. 62.1.a y g en su redacción a 31-12-2012; texto consolidado del BOE
# BON-n-2008-90013). Manual teórico 2025 de la Hacienda Foral, págs. 43 y 235 a 245. Cálculo a
# mano en docs/03, «Navarra 2025: ... vivienda».

trab <- function(id, rol, bruto, ss, edad = 40, ...) persona(id, rol, edad, trabajo = list(dinerarias = bruto, cotizaciones_ss = ss), ...)
viv <- function(l) l$deducciones_autonomicas$detalle$vivienda_transitoria

test_that("15 % con una base máxima de 7.000 € en individual", {
  l <- liquidar(nuevo_hogar("n", "ES-NC", list(trab("d1", "declarante", 30000, 1905, vivienda_transitoria_pagos = 9000))))
  expect_equal(viv(l), 1050)                      # 15 % de 7.000
  expect_equal(l$cuota_liquida_total, 4595.23 - 1050)
  l2 <- liquidar(nuevo_hogar("n", "ES-NC", list(trab("d1", "declarante", 30000, 1905, vivienda_transitoria_pagos = 4000))))
  expect_equal(viv(l2), 600)                      # 15 % de 4.000
})

test_that("18 % con dos o más hijos menores en la unidad familiar, también en individual", {
  m <- list(trab("d1", "declarante", 30000, 1905, vivienda_transitoria_pagos = 9000), trab("d2", "conyuge", 30000, 1905),
            persona("h1", "descendiente", 8), persona("h2", "descendiente", 4))
  h <- nuevo_hogar("n", "ES-NC", m, tipo_unidad_familiar = "biparental")
  P <- cargar_parametros("ES-NC")
  expect_equal(viv(liquidar_navarra_scope(h, P, "individual", "d1")), 1260)   # 18 % de 7.000
  expect_equal(viv(liquidar_navarra_scope(h, P, "conjunta")), 1620)           # 18 % de 9.000 (tope 15.000)
  # con un solo hijo menor (el otro, de 20 años, ya no es de la unidad familiar): 15 %
  m[[4]] <- persona("h2", "descendiente", 20)
  h1 <- nuevo_hogar("n", "ES-NC", m, tipo_unidad_familiar = "biparental")
  expect_equal(viv(liquidar_navarra_scope(h1, P, "individual", "d1")), 1050)
})

test_that("ejemplo de don Alfredo (manual, pág. 43): 30 % por familia numerosa, 2.100 € o 4.500 €", {
  # viudo con dos hijos menores; 12.500 € de amortización y 7.500 € de intereses en 2025
  m <- list(trab("d1", "declarante", 60000, 3810, vivienda_transitoria_pagos = 20000),
            persona("h1", "descendiente", 12), persona("h2", "descendiente", 9))
  h <- nuevo_hogar("n", "ES-NC", m, tipo_unidad_familiar = "monoparental", familia_numerosa = "general",
                   titulo_familia_numerosa = TRUE)
  expect_equal(viv(liquidar(h, modo = "individual")), 2100)   # 30 % de 7.000
  expect_equal(viv(liquidar(h, modo = "conjunta")), 4500)     # 30 % de 15.000
})

test_that("familia monoparental acreditada (LF 5/2019): 30 %", {
  m <- list(trab("d1", "declarante", 30000, 1905, vivienda_transitoria_pagos = 9000), persona("h1", "descendiente", 6))
  h <- nuevo_hogar("n", "ES-NC", m, tipo_unidad_familiar = "monoparental", titulo_monoparental = "general")
  expect_equal(viv(liquidar(h, modo = "individual")), 2100)
})

test_that("la deducción no pasa de la cuota que queda", {
  l <- liquidar(nuevo_hogar("n", "ES-NC", list(trab("d1", "declarante", 12000, 762, vivienda_transitoria_pagos = 9000))))
  expect_equal(l$cuota_liquida_total, 0)
  expect_lte(viv(l) %||% 0, 1050)
})
