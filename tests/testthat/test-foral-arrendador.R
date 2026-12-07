# Forales vascos: alquiler como arrendador (art. 32 NF 13/2013 Bizkaia, NF 3/2014 Gipuzkoa y
# NF 33/2013 Araba en la redacción de 2025: NF 2/2025, NF 1/2025 y NF 3/2025). Cálculo a mano en
# docs/03, sección «Forales vascos: fuentes propias y arrendador (2026-12-06)».

inmuebles <- list(
  list(ingresos = 9600, gastos_financieros = 1200, gastos_deducibles = 900, arrendamiento_vivienda = TRUE),
  list(ingresos = 3000, gastos_financieros = 2500, arrendamiento_vivienda = TRUE, tipo_arrendamiento = "zona_tensionada"),
  list(ingresos = 4000, gastos_financieros = 300, arrendamiento_vivienda = TRUE, tipo_arrendamiento = "general"),
  list(ingresos = 2000, gastos_deducibles = 3000))
arrendador <- function(ims = inmuebles)
  persona("d1", "declarante", 50, trabajo = list(dinerarias = 28000, cotizaciones_ss = 1778),
          capital_inmobiliario = ims)

test_that("Los tres territorios: 30 / 70 / 20 % sobre ingresos y neto nunca negativo por inmueble", {
  for (ej in c(2025, 2026)) for (t in c("ES-PV-BI", "ES-PV-SS", "ES-PV-VI")) {
    P <- cargar_parametros(t, ej)
    ci <- P$jurisdiccion$capital_inmobiliario
    expect_equal(c(ci$bonificacion_vivienda_habitual, ci$bonificacion_zona_tensionada,
                   ci$bonificacion_programas_publicos, ci$bonificacion_general), c(0.30, 0.70, 0.70, 0.20))
    # 9.600 × 70 % − 1.200 = 5.520 (los 900 € de otros gastos no se deducen)
    expect_equal(rn_capital_inmobiliario(arrendador(inmuebles[1]), P, "foral_pais_vasco"), 5520)
    # 3.000 × 30 % − 2.500 = −1.600 -> 0
    expect_equal(rn_capital_inmobiliario(arrendador(inmuebles[2]), P, "foral_pais_vasco"), 0)
    # 4.000 × 80 % − 300 = 2.900 (vivienda no arrendada como vivienda permanente)
    expect_equal(rn_capital_inmobiliario(arrendador(inmuebles[3]), P, "foral_pais_vasco"), 2900)
    # local: 2.000 − 3.000 = −1.000 -> 0
    expect_equal(rn_capital_inmobiliario(arrendador(inmuebles[4]), P, "foral_pais_vasco"), 0)
    expect_equal(rn_capital_inmobiliario(arrendador(), P, "foral_pais_vasco"), 8420)
  }
})

test_that("Liquidación completa del arrendador (2025 y 2026)", {
  # RNT 28.000 − 1.778 − 3.000 = 23.222; BI 23.222 + 8.420 = 31.642
  l25 <- liquidar(nuevo_hogar("a", "ES-PV-SS", list(arrendador()), 2025))
  expect_equal(l25$base_liquidable_general, 31642)
  expect_equal(l25$cuota_integra_total, 7973.76)   # 17.720 × 23 % + 13.922 × 28 %
  expect_equal(l25$cuota_liquida_total, 6390.76)   # − 1.583
  l26 <- liquidar(nuevo_hogar("a", "ES-PV-VI", list(arrendador()), 2026))
  expect_equal(l26$cuota_integra_total, 7955.76)   # 18.080 × 23 % + 13.562 × 28 %
  expect_equal(l26$cuota_liquida_total, 6340.76)   # − 1.615
})

test_that("Estado por territorio: Bizkaia confirmado (Renta 2025 de la DFB); Araba guarda el 35 % de despoblación", {
  expect_equal(cargar_parametros("ES-PV-SS", 2025)$jurisdiccion$capital_inmobiliario$estado, "confirmado")
  expect_equal(cargar_parametros("ES-PV-BI", 2025)$jurisdiccion$capital_inmobiliario$estado, "confirmado")
  expect_equal(cargar_parametros("ES-PV-VI", 2026)$jurisdiccion$capital_inmobiliario$bonificacion_vivienda_zona_despoblacion, 0.35)
})

test_that("Deducción por edad en Bizkaia y Araba (65 y 75 años, base entre 20.000 y 30.000)", {
  for (t in c("ES-PV-BI", "ES-PV-VI")) {
    l <- function(e, ej) liquidar(nuevo_hogar("e", t, list(persona("d1", "declarante", e,
                                    trabajo = list(dinerarias = 24000))), ej))
    # BI 24.000 − 3.000 = 21.000; 2025: 385 − 0,0385 × 1.000 y 700 − 0,07 × 1.000
    expect_equal(l(70, 2025)$cuota_liquida_total, 4994 - 1583 - 346.5)
    expect_equal(l(78, 2025)$cuota_liquida_total, 4994 - 1583 - 630)
    # 2026: 393 − 0,0393 × 1.000 y 714 − 0,0714 × 1.000
    expect_equal(l(70, 2026)$cuota_liquida_total, 4976 - 1615 - 353.7)
    expect_equal(l(78, 2026)$cuota_liquida_total, 4976 - 1615 - 642.6)
  }
})
