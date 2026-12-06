# Navarra: cierre de provisionales (2026-12-06). Arts. 68, 68 quater y 68 quinquies, DA 65.ª,
# DT 15.ª, 17.ª y 24.ª del TR IRPF de Navarra (texto consolidado del BOE) y manual teórico de la
# campaña de 2025 de Hacienda Foral. Cálculos a mano en docs/03 («Navarra: cierre de
# provisionales (2026-12-06)»).

nc <- function(miembros, uf = "ninguna", ejercicio = 2025)
  nuevo_hogar("n", "ES-NC", miembros, ejercicio = ejercicio, tipo_unidad_familiar = uf)
sueldo <- function(x) list(dinerarias = x, cotizaciones_ss = 0)
det <- function(l) l$deducciones_autonomicas$detalle
cd <- function(l) l$deducciones_cuota_diferencial$detalle
jub <- function(x) list(dinerarias = x, cotizaciones_ss = 0, pension_jubilacion = TRUE)
viu <- function(x) list(dinerarias = x, cotizaciones_ss = 0, pension_viudedad = TRUE)

test_that("vivienda: límite de 120.000 € de bases para el conjunto de los periodos (art. 62.1.c)", {
  # bases previas 117.000: quedan 3.000 -> DT 15.ª 15 % de 3.000 = 450; la intermedia, nada
  r <- det(liquidar(nc(list(persona("d1", "declarante", 45, capital_mobiliario = list(intereses = 20000),
    vivienda_transitoria_pagos = 5000, vivienda_intermedia_pagos = 4000, vivienda_bases_previas = 117000)))))
  expect_equal(r$vivienda_transitoria, 450)
  expect_null(r$vivienda_intermedia)
  # solo intermedia, 118.500 previas: base 1.500 -> 225
  r <- det(liquidar(nc(list(persona("d1", "declarante", 45, capital_mobiliario = list(intereses = 23900),
    vivienda_intermedia_pagos = 8000, vivienda_bases_previas = 118500)))))
  expect_equal(r$vivienda_intermedia, 225)
  # conjunta: 240.000 para la unidad; 119.000 + 119.000 previas -> 2.000 de base, 300 €
  h <- nc(list(persona("d1", "declarante", 45, trabajo = sueldo(30000), vivienda_transitoria_pagos = 5000, vivienda_bases_previas = 119000),
               persona("d2", "conyuge", 45, trabajo = sueldo(30000), vivienda_bases_previas = 119000)), "biparental")
  expect_equal(det(liquidar(h, modo = "conjunta"))$vivienda_transitoria, 300)
})

test_that("eficiencia energética (DA 65.ª.3): arrastre, subvenciones y tope acumulado de 15.000 €", {
  efi <- function(...) det(liquidar(nc(list(persona("d1", "declarante", 45, trabajo = sueldo(40000), ...)))))$eficiencia_edificio
  expect_equal(efi(eficiencia_energetica_pagos = 3000, eficiencia_energetica_pendiente = 4000), 3000)   # 60 % de 5.000
  expect_equal(efi(eficiencia_energetica_pagos = 8000, ayuda_eficiencia_energetica = 1000), 2400)      # (5.000 − 1.000) × 60 %
  expect_equal(efi(eficiencia_energetica_pagos = 8000, eficiencia_energetica_base_previa = 13000), 1200) # quedan 2.000
  expect_null(efi(eficiencia_energetica_pagos = 8000, eficiencia_energetica_base_previa = 15000))
  # por contribuyente: en conjunta, 5.000 € de base cada uno
  h <- nc(list(persona("d1", "declarante", 45, trabajo = sueldo(40000), eficiencia_energetica_pagos = 6000),
               persona("d2", "conyuge", 45, trabajo = sueldo(40000), eficiencia_energetica_pagos = 6000)), "biparental")
  expect_equal(det(liquidar(h, modo = "conjunta"))$eficiencia_edificio, 6000)
})

test_that("emancipación (68 quinquies.A.3): rentas = parte general de la base imponible del ejercicio de referencia", {
  p <- function(...) cd(liquidar(nc(list(persona("d1", "declarante", 26, alquiler_vivienda_pagos = 7200, cobra_emancipa = TRUE, ...)))))$emancipacion
  # 18.000 de sueldo y 10.000 de intereses: la parte especial del ahorro no cuenta
  expect_equal(p(trabajo = sueldo(18000), capital_mobiliario = list(intereses = 10000)), 3360)
  # 25.000 este año, pero 20.000 en el ejercicio de referencia de la solicitud
  expect_equal(p(trabajo = sueldo(25000), rentas_referencia_emancipa = 20000), 3360)
  expect_null(p(trabajo = sueldo(20000), rentas_referencia_emancipa = 23000))
})

test_that("pensión de jubilación (68.B): días, renta garantizada, Patrimonio, cónyuge a cargo y SOVI", {
  l <- function(..., ej = 2025) cd(liquidar(nc(list(persona("d1", "declarante", 70, ...)), ejercicio = ej)))$pension_jubilacion
  # medio año con complemento: (14.490 − 12.241,60) × 182 / 365
  expect_equal(l(trabajo = jub(6000), pension_complemento_minimos = TRUE, pension_dias = 182), 1121.12)
  # 73 días con renta garantizada: 2.248,40 × 292 / 365
  expect_equal(l(trabajo = jub(12241.60), pension_complemento_minimos = TRUE, dias_renta_garantizada = 73), 1798.72)
  # Patrimonio: sin deducción en B.2; en B.1 sin unidad familiar no se exige en 2025, sí en 2026
  expect_null(l(trabajo = jub(13000), obligado_patrimonio = TRUE))
  expect_equal(l(trabajo = jub(12241.60), pension_complemento_minimos = TRUE, obligado_patrimonio = TRUE), 2248.40)
  expect_null(l(trabajo = jub(13106.80), pension_complemento_minimos = TRUE, obligado_patrimonio = TRUE, ej = 2026))
  # SOVI de vejez (B.3): sin requisito de pensión mínima
  expect_equal(l(trabajo = jub(7840), pension_sovi = TRUE), 6650)
  # 2026: 15.400 − 13.106,80
  expect_equal(l(trabajo = jub(13106.80), pension_complemento_minimos = TRUE, ej = 2026), 2293.20)
  # cónyuge a cargo: la mínima (15.786,40 €) supera el umbral
  h <- nc(list(persona("d1", "declarante", 70, trabajo = jub(14000), pension_conyuge_a_cargo = TRUE),
               persona("d2", "conyuge", 68)), "biparental")
  expect_null(cd(liquidar(h, modo = "individual"))$pension_jubilacion)
})

test_that("pensión de viudedad (68.A): cargas familiares y 2026 con límite de rentas también en A.1", {
  v <- function(..., ej = 2025, edad = 55) cd(liquidar(nc(list(persona("d1", "declarante", edad, ...)), ejercicio = ej)))$pension_viudedad
  expect_null(v(trabajo = viu(9275), pension_complemento_minimos = TRUE, pension_cargas_familiares = TRUE))
  expect_equal(v(trabajo = viu(9931.60), pension_complemento_minimos = TRUE, ej = 2026), 5468.40)
  # 2026, con 10.000 € de intereses: 19.931,60 + 5.468,40 − 21.619,59 = 3.780,41 de exceso
  expect_equal(v(trabajo = viu(9931.60), pension_complemento_minimos = TRUE, capital_mobiliario = list(intereses = 10000), ej = 2026), 1687.99)
  # 2025: A.1 sin límite de rentas
  expect_equal(v(trabajo = viu(9275), pension_complemento_minimos = TRUE, capital_mobiliario = list(intereses = 10000)), 5215)
})
