# Navarra: reglas propias de la tributación conjunta (arts. 73 y 75 DFL 4/2008, texto
# consolidado del BOE BON-n-2008-90013, y Manual teórico 2025 de la Hacienda Foral, págs. 40 a
# 44). Cálculo a mano en docs/03, «Navarra 2025: ... tributación conjunta».

trab <- function(id, rol, bruto, ss, edad = 40, ...) persona(id, rol, edad, trabajo = list(dinerarias = bruto, cotizaciones_ss = ss), ...)
conj <- function(miembros, uf = "biparental") liquidar(nuevo_hogar("n", "ES-NC", miembros, tipo_unidad_familiar = uf), modo = "conjunta")

test_that("la tarifa se aplica por separado a cada sujeto pasivo y se suman las cuotas (art. 73.3)", {
  l <- conj(list(trab("d1", "declarante", 30000, 1905), trab("d2", "conyuge", 30000, 1905)))
  # 2 × 6.529,23 (escala sobre 28.095 €), no la escala sobre 56.190 € (16.386,83)
  expect_equal(l$cuota_integra_total, 13058.46)
  # − 2 × (1.084 + 150) de mínimo personal − 2 × 700 de deducción por trabajo
  expect_equal(l$cuota_liquida_total, 9190.46)
  ind <- liquidar(nuevo_hogar("n", "ES-NC", list(trab("d1", "declarante", 30000, 1905), trab("d2", "conyuge", 30000, 1905)),
                              tipo_unidad_familiar = "biparental"), modo = "individual")
  expect_equal(ind$cuota_liquida_total, l$cuota_liquida_total)
})

test_that("un cónyuge sin rentas aporta su mínimo personal a la cuota de la unidad", {
  l <- conj(list(trab("d1", "declarante", 30000, 1905), persona("d2", "conyuge", 40)))
  # 6.529,23 − 1.234 − 1.234 − 700
  expect_equal(l$cuota_liquida_total, 3361.23)
})

test_that("hijo con rentas: su tarifa aparte y su mínimo personal hasta su cuota íntegra (art. 73.4)", {
  l <- conj(list(trab("d1", "declarante", 30000, 1905), persona("d2", "conyuge", 40),
                 trab("h1", "descendiente", 5000, 0, edad = 16, rentas_propias = 5000)))
  # cuota del hijo: escala sobre 5.000 = 579,54 + 542 × 22 % = 698,78
  expect_equal(l$cuota_integra_total, 6529.23 + 698.78)
  # mínimos personales: 1.234 + 1.234 + min(1.234, 698,78)
  expect_equal(l$deducciones_autonomicas$detalle$minimo_personal, 1234 + 1234 + 698.78)
  # deducción por trabajo: 700 (padre) + 698,78 (hijo, tope de la escala sobre sus 5.000 €)
  expect_equal(l$deducciones_autonomicas$detalle$trabajo, 1398.78)
  # mínimo familiar: 483 × (1,1976 + 1,40) / 2 = 627,32 (incremento del 19,76 % y del 40 %)
  expect_equal(l$deducciones_autonomicas$detalle$minimo_familiar, 627.32)
  expect_equal(l$cuota_liquida_total, 2035.13)
})

test_that("un hijo sin rentas no tiene mínimo personal en la conjunta", {
  sin <- conj(list(trab("d1", "declarante", 30000, 1905), persona("d2", "conyuge", 40)))
  con <- conj(list(trab("d1", "declarante", 30000, 1905), persona("d2", "conyuge", 40), persona("h1", "descendiente", 5)))
  expect_equal(con$deducciones_autonomicas$detalle$minimo_personal, sin$deducciones_autonomicas$detalle$minimo_personal)
})

test_that("las bases liquidables generales negativas se compensan entre miembros (art. 73.2)", {
  l <- conj(list(trab("d1", "declarante", 30000, 1905),
                 persona("d2", "conyuge", 40, actividades = list(metodo = "directa_normal", rendimiento_neto_previo = -5000))))
  # 28.095 − 5.000 = 23.095 -> 579,54 + 1.225,84 + 2.786,25 + 1.920 × 28 % = 5.129,23
  expect_equal(l$base_liquidable_general, 23095)
  expect_equal(l$cuota_integra_total, 5129.23)
  expect_equal(l$cuota_liquida_total, 5129.23 - 1234 - 1234 - 700)
  expect_equal(compensar_bases_negativas_navarra(c(10000, -3000, 20000, -1000)), c(10000, 0, 16000, 0))
  expect_equal(compensar_bases_negativas_navarra(c(5000, -8000, 2000)), c(0, 0, 0))
})

test_that("alquiler en conjunta: 60.000 € de rentas de la unidad y el 10 % sobre ellas (art. 75.1.ª)", {
  # Ejemplo del manual (pág. 42): Antonio (pensión exenta) y Laura (41.000 € de rendimientos
  # netos del trabajo), 500 € al mes de alquiler pagados a medias: 15 % de 6.000 = 900 €
  m <- list(persona("d1", "declarante", 60, alquiler_vivienda_pagos = 3000),
            trab("d2", "conyuge", 41000, 0, edad = 58, alquiler_vivienda_pagos = 3000))
  expect_equal(conj(m)$deducciones_autonomicas$detalle$alquiler_vivienda, 900)
  # en individual Laura supera los 30.000 € y Antonio no tiene cuota
  ind <- liquidar(nuevo_hogar("n", "ES-NC", m, tipo_unidad_familiar = "biparental"), modo = "individual")
  expect_null(ind$deducciones_autonomicas$detalle$alquiler_vivienda)
})
