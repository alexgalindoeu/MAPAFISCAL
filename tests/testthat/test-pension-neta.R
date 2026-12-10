# Pensión pública neta (pension_neta() de R/15_sueldo_neto.R). Cálculo a mano:
# docs/03_casos_validacion.md, caso P-a / P-b (pensión de 20.000 € en Madrid, 2026).

test_that("P-a: pensión de 20.000 € en Madrid a los 68 años (2026)", {
  s <- pension_neta(20000, "ES-MD", 2026, edad = 68, pagas = 14)
  l <- s$liquidacion
  expect_equal(l$base_liquidable_general, 18000)     # 20.000 − 2.000 (art. 19.2.f); art. 20: 0
  expect_equal(l$minimo_personal_familiar$total, 6700)
  expect_equal(l$cuota_integra_estatal, 1212.25)
  expect_equal(l$cuota_integra_autonomica, 1020.80)
  expect_equal(s$irpf, 2233.05)
  expect_equal(s$neto, 17766.95)
  expect_equal(s$neto_paga, 1269.07)
  expect_equal(pension_neta(20000, "ES-MD", 2026, edad = 68, pagas = 12)$neto_paga, 1480.58)
})

test_that("P-b: la misma pensión a los 76 años (mínimo incrementado, art. 58 LIRPF)", {
  s <- pension_neta(20000, "ES-MD", 2026, edad = 76)
  expect_equal(s$liquidacion$minimo_personal_familiar$total, 8100)
  expect_equal(s$irpf, 1972.33)
})

test_that("Sin cotizaciones del perceptor: tributa más que un sueldo del mismo bruto", {
  expect_gt(pension_neta(30000, "ES-MD", 2026)$irpf, sueldo_neto(30000, "ES-MD", 2026, edad = 65)$irpf)
})

test_that("Pensión exenta (art. 7.f LIRPF) y pagas no admitidas", {
  s <- pension_neta(25000, "ES-AN", 2026, exenta = TRUE)
  expect_equal(s$irpf, 0)
  expect_equal(s$neto, 25000)
  expect_error(pension_neta(20000, "ES-MD", 2026, pagas = 13), "pagas")
})

test_that("El MEI de pensionistas sigue pendiente y no se aplica", {
  P <- cargar_parametros("ES-MD", 2026)
  expect_false(isTRUE(P$estatal$pensiones$mei_pensionistas$aplica))
  expect_equal(P$estatal$pensiones$mei_pensionistas$estado, "pendiente")
})
