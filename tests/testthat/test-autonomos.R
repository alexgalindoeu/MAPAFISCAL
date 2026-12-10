# Autónomos: cuota RETA por tramos (art. 308 LGSS; órdenes PJC/178/2025 y PJC/297/2026),
# reducciones del art. 32.2 LIRPF, modelo 130 (art. 110 RIRPF) y retenciones de las facturas
# profesionales (art. 101.5 LIRPF; art. 95.1 RIRPF). Cálculos a mano: docs/03_casos_validacion.md,
# sección «Autónomos».
P25 <- cargar_parametros("ES-MD", 2025)
P26 <- cargar_parametros("ES-MD", 2026)
act <- function(ac, ...) list(id = "d1", rol = "declarante", edad = 40, actividades = ac, ...)

test_that("Cuota RETA: base mínima del tramo de rendimientos computables (93 %, mensual)", {
  # 30.000 × 0,93 / 12 = 2.325 -> tabla general, tramo 6 (base 1.274,51)
  r <- cuota_reta(30000, P25)
  expect_equal(c(r$tramo, r$base), c(6, 1274.51))
  expect_equal(r$cuota_mensual, 400.20)        # 1.274,51 × 31,40 %
  expect_equal(r$cuota_anual, 4802.40)
  expect_equal(cuota_reta(30000, P26)$cuota_mensual, 401.47)   # MEI 0,90 % en 2026: 31,50 %
  r <- cuota_reta(8000, P25)                   # 620 €/mes -> tabla reducida, tramo 1
  expect_equal(r$tabla, "reducida")
  expect_equal(r$cuota_anual, 2462.76)
  expect_equal(cuota_reta(100000, P25)$cuota_anual, 7265.04)   # tramo 12: 1.928,10 × 31,40 %
})

test_that("La cuota RETA se resta como gasto (rendimiento_antes_reta)", {
  expect_equal(rn_actividades(act(list(rendimiento_antes_reta = 30000)), P25), 30000 - 4802.40)
})

test_that("Art. 32.2.1.º: económicamente dependientes", {
  dep <- function(rn, ...) rn_actividades(act(list(metodo = "directa_normal", rendimiento_neto_previo = rn,
                                                   art32_2_dependiente = TRUE, ...)), P25)
  # 15.000: 2.000 + 6.498 − 1,14 × 952,5 = 7.412,15
  expect_equal(dep(15000), 7587.85)
  expect_equal(dep(10000), 10000 - 2000 - 6498)
  expect_equal(dep(5000), 0)                                     # el saldo no queda negativo
  expect_equal(dep(15000, otras_rentas = 7000), 13000)           # rentas > 6.500: solo 2.000
  expect_equal(rn_actividades(act(list(rendimiento_neto_previo = 30000, art32_2_dependiente = TRUE),
                                  discapacidad = "33_64"), P25), 24500)
  # en directa simplificada no hay gastos de difícil justificación
  expect_equal(rn_actividades(act(list(metodo = "directa_simplificada", rendimiento_neto_previo = 15000,
                                       art32_2_dependiente = TRUE)), P25), 7587.85)
})

test_that("Art. 32.2.3.º: rentas inferiores a 12.000 €", {
  expect_equal(rn_actividades(act(list(rendimiento_neto_previo = 9000)), P25), 9000 - 1215)
  expect_equal(rn_actividades(act(list(rendimiento_neto_previo = 7000)), P25), 7000 - 1620)
  expect_equal(rn_actividades(act(list(rendimiento_neto_previo = 13000)), P25), 13000)
  # con 5.000 € de sueldo: rentas 6.000 + 3.000 = 9.000 -> 1.215, pero con la del art. 20
  # (3.000) no puede pasar de 3.700 -> 700
  pe <- act(list(rendimiento_neto_previo = 6000), trabajo = list(dinerarias = 5000))
  expect_equal(rn_actividades(pe, P25), 5300)
  # no se aplica en los territorios forales
  expect_equal(rn_actividades(act(list(rendimiento_neto_previo = 9000)), cargar_parametros("ES-PV-BI", 2025),
                              "foral_pais_vasco"), 9000)
})

test_that("Modelo 130 y retenciones de las facturas profesionales", {
  expect_equal(retencion_factura_profesional(1000, P25), 150)
  expect_equal(retencion_factura_profesional(1000, P25, inicio = TRUE), 70)
  # 40.000 de ingresos, 8.000 de gastos + cuota (5.110,20): 1.344,49 por trimestre
  a <- autonomo_pagos(40000, 8000, P25)
  expect_equal(a$reta$cuota_anual, 5110.20)
  expect_equal(vapply(a$pagos130$trimestres, function(x) x$ingreso, 1), rep(1344.49, 4))
  # profesional con retención del 15 % (6.000 €): las retenciones cubren los pagos
  expect_equal(autonomo_pagos(40000, 8000, P25, profesional = TRUE)$pagos130$total, 0)
  # rendimiento <= 9.000 €: minoración de 100 € por trimestre (art. 110.3.c)
  a <- autonomo_pagos(14000, 3000, P25)
  expect_equal(a$reta$cuota_anual, 2709)
  expect_equal(vapply(a$pagos130$trimestres, function(x) x$ingreso, 1), rep(314.55, 4))
})
