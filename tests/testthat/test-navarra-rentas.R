# Navarra: definición de las rentas (errores E1 a E7 de la ficha de Navarra). Imputación de
# rentas inmobiliarias (no existe), actividades económicas (arts. 34 a 36), alquiler de
# inmuebles (art. 25) y DT 7.ª. Fuentes: texto consolidado del DFL 4/2008 en el BOE y Manual
# teórico Renta 2025 de Hacienda Foral de Navarra. Cálculos en docs/03 (sección Navarra).

nc <- function(miembros, uf = "ninguna") nuevo_hogar("n", "ES-NC", miembros, tipo_unidad_familiar = uf)
md <- function(miembros) nuevo_hogar("m", "ES-MD", miembros)
rentas_nc <- function(...) liquidar(nc(list(persona("d1", "declarante", 50, ...))))$componentes_renta

test_that("E1: Navarra no imputa rentas inmobiliarias (en régimen común, sí)", {
  expect_equal(rentas_nc(imputacion_inmobiliaria = list(valor_catastral = 100000))$imputaciones, 0)
  expect_equal(rentas_nc(imputacion_inmobiliaria = list(list(valor_catastral = 100000, revisado_10_anios = TRUE),
                                                        list(valor_catastral = 50000)))$imputaciones, 0)
  l <- liquidar(md(list(persona("d1", "declarante", 50, imputacion_inmobiliaria = list(valor_catastral = 100000)))))
  expect_equal(l$componentes_renta$imputaciones, 2000)          # común: 2 % de 100.000
})

test_that("E2-E4: actividades en Navarra (sin reducción por inicio, 5 % sin tope, directa especial)", {
  act <- function(...) rentas_nc(actividades = list(...))$actividades
  expect_equal(act(metodo = "directa_simplificada", rendimiento_neto_previo = 30000), 28500)
  expect_equal(act(metodo = "directa_simplificada", rendimiento_neto_previo = 60000), 57000)   # común: 58.000
  expect_equal(act(metodo = "directa_normal", rendimiento_neto_previo = 20000, inicio_actividad = TRUE), 20000)
  expect_equal(act(metodo = "directa_especial", rendimiento_neto_previo = 20000), 18000)
  expect_equal(act(metodo = "directa_especial", rendimiento_neto_previo = 20000, tipo_especial = "agraria"), 13000)
  expect_equal(act(metodo = "directa_especial", rendimiento_neto_previo = 20000, tipo_especial = "transporte_mercancias"), 11000)
  # los porcentajes no se aplican a las subvenciones (art. 36.D): 30.000 − 5 % de 26.000
  expect_equal(act(metodo = "directa_simplificada", rendimiento_neto_previo = 30000, subvenciones = 4000), 28700)
  # sin estimación objetiva: se calcula en directa normal
  expect_equal(act(metodo = "objetiva", rendimiento_neto_modulos = 9000), 9000)
  # en régimen común se mantienen el tope de 2.000 € y la reducción por inicio
  l <- liquidar(md(list(persona("d1", "declarante", 50, actividades = list(metodo = "directa_simplificada", rendimiento_neto_previo = 60000)))))
  expect_equal(l$componentes_renta$actividades, 58000)
})

test_that("E5-E6: alquiler de inmuebles en Navarra (gastos hasta los ingresos y reducción del art. 25.2)", {
  ci <- function(...) rentas_nc(capital_inmobiliario = list(...))$capital_inmobiliario
  # ejemplo de Olite del manual (pág. 99): vivienda 7.200 − 5.841 y local 9.600 − 648, sin reducción
  expect_equal(ci(list(ingresos = 7200, gastos_deducibles = 5841, arrendamiento_vivienda = TRUE, tipo_arrendamiento = "general"),
                  list(ingresos = 9600, gastos_deducibles = 648)), 1359 + 8952)
  # los gastos no pueden dejar negativo el rendimiento de cada inmueble
  expect_equal(ci(list(ingresos = 3000, gastos_deducibles = 4000)), 0)
  expect_equal(ci(list(ingresos = 3000, gastos_deducibles = 4000), list(ingresos = 5000, gastos_financieros = 1000)), 4000)
  viv <- function(tipo) ci(list(ingresos = 7200, gastos_deducibles = 5841, arrendamiento_vivienda = TRUE, tipo_arrendamiento = tipo))
  expect_equal(viv("zona_tensionada"), 679.5)
  expect_equal(viv("bolsa_publica"), 407.7)
  expect_equal(viv("bolsa_publica_zona_tensionada"), 135.9)
})

test_that("E7: DT 7.ª con corte a 31-12-2006, sin límite de 400.000 € y no sujeción por antigüedad", {
  g <- function(...) rentas_nc(ganancias = list(list(...)))$ganancias_ahorro
  # manual, pág. 172: comprado el 30-5-1992 por 40.000 y vendido el 30-9-2025 por 300.000
  expect_equal(round(g(valor_transmision = 300000, valor_adquisicion = 40000, fecha_adquisicion = "1992-05-30",
                       fecha_transmision = "2025-09-30", tipo_elemento = "inmueble"), 2), 222069.79)
  # inmueble de 1985: 12 años a 31-12-1996 (más de 10): la parte generada hasta 2006 no tributa
  d_tot <- as.numeric(as.Date("2025-06-30") - as.Date("1985-06-10"))
  d_pre <- as.numeric(as.Date("2006-12-31") - as.Date("1985-06-10")) + 1
  esperado <- 100000 - 100000 * round(d_pre / d_tot, 4)
  expect_equal(g(valor_transmision = 150000, valor_adquisicion = 50000, fecha_adquisicion = "1985-06-10",
                 fecha_transmision = "2025-06-30", tipo_elemento = "inmueble"), esperado)
  # sin límite de valor de transmisión: una venta de 600.000 € también se reduce
  expect_lt(g(valor_transmision = 600000, valor_adquisicion = 40000, fecha_adquisicion = "1992-05-30",
              fecha_transmision = "2025-09-30", tipo_elemento = "inmueble"), 560000)
  # comprado el 31-12-1994: ya no está en el régimen transitorio
  expect_equal(g(valor_transmision = 300000, valor_adquisicion = 40000, fecha_adquisicion = "1994-12-31",
                 fecha_transmision = "2025-09-30", tipo_elemento = "inmueble"), 260000)
})
