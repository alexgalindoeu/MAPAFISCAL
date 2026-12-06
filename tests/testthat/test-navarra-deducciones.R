# Navarra: alquiler (art. 62.2), emancipación (art. 68 quinquies.A) y pensión de
# jubilación (art. 68.B). Fuente: LF 22/2023 y LF 20/2024 (BOE). Ver docs/03.

nc <- function(miembros, uf = "ninguna") nuevo_hogar("n", "ES-NC", miembros, tipo_unidad_familiar = uf)
ded <- function(h, modo = "individual") liquidar(h, modo = modo)

test_that("alquiler general: 15 % con límite 1.500 € (rentas <= 30.000, alquiler > 10 %)", {
  # rn trabajo = 25.000 − 1.587 = 23.413 (en Navarra la reducción del trabajo va en cuota)
  h <- nc(list(persona("d1", "declarante", 40, trabajo = list(dinerarias = 25000, cotizaciones_ss = 1587),
                       alquiler_vivienda_pagos = 6000)))
  l <- ded(h)
  expect_equal(l$deducciones_autonomicas$detalle$alquiler_vivienda, 900)      # 15 % de 6.000
  expect_null(l$deducciones_cuota_diferencial$detalle$emancipacion)             # 40 años: no
})

test_that("alquiler: sin deducción si las rentas superan 30.000 € o el alquiler no llega al 10 %", {
  alta <- nc(list(persona("d1", "declarante", 40, trabajo = list(dinerarias = 40000, cotizaciones_ss = 2540),
                          alquiler_vivienda_pagos = 9000)))
  expect_null(ded(alta)$deducciones_autonomicas$detalle$alquiler_vivienda)
  poco <- nc(list(persona("d1", "declarante", 40, trabajo = list(dinerarias = 25000, cotizaciones_ss = 1587),
                          alquiler_vivienda_pagos = 2000)))                     # 2.000 < 10 % de 23.413
  expect_null(ded(poco)$deducciones_autonomicas$detalle$alquiler_vivienda)
})

test_that("emancipación (23-34 años en 2025, con el abono pedido): 50 % hasta 280 €/mes, reembolsable, excluye la del art. 62.2", {
  # rn = 20.000 − 1.270 = 18.730 <= 22.000 ; 50 % de 7.200 = 3.600 -> tope 3.360
  h <- nc(list(persona("d1", "declarante", 28, trabajo = list(dinerarias = 20000, cotizaciones_ss = 1270),
                       alquiler_vivienda_pagos = 7200, cobra_emancipa = TRUE)))
  l <- ded(h)
  expect_equal(l$deducciones_cuota_diferencial$detalle$emancipacion, 3360)
  expect_null(l$deducciones_autonomicas$detalle$alquiler_vivienda)
  expect_equal(l$cuota_diferencial, round(l$cuota_liquida_total - 3360, 2))
})

test_that("pensión de jubilación contributiva: complemento hasta 14.490 € con límite de rentas", {
  # con complemento a mínimos (68.B.1) la deducción es 14.490 − cuantía mínima de su clase
  # (12.241,60 €, 65 años o más sin cónyuge) = 2.248,40, aunque declare 12.000 € (manual, pág. 289)
  p1 <- persona("d1", "declarante", 70, pension_complemento_minimos = TRUE, trabajo = list(dinerarias = 12000, cotizaciones_ss = 0,
                                                        pension_jubilacion = TRUE))
  expect_equal(ded(nc(list(p1)))$deducciones_cuota_diferencial$detalle$pension_jubilacion, 2248.40)
  # con 8.000 € de intereses: rentas 21.000 + deducción 1.490 superan 21.619,59 en 870,41
  p2 <- persona("d1", "declarante", 70, trabajo = list(dinerarias = 13000, cotizaciones_ss = 0,
                                                        pension_jubilacion = TRUE),
                capital_mobiliario = list(intereses = 8000))
  expect_equal(ded(nc(list(p2)))$deducciones_cuota_diferencial$detalle$pension_jubilacion, 619.59)
  # un salario (no pensión) no da derecho
  p3 <- persona("d1", "declarante", 60, trabajo = list(dinerarias = 12000, cotizaciones_ss = 762))
  expect_null(ded(nc(list(p3)))$deducciones_cuota_diferencial$detalle$pension_jubilacion)
})

test_that("mínimo personal en individual: cada declarante con su edad", {
  h <- nc(list(persona("d1", "declarante", 40, trabajo = list(dinerarias = 30000, cotizaciones_ss = 1905)),
               persona("d2", "conyuge", 70, trabajo = list(dinerarias = 30000, cotizaciones_ss = 1905))),
          uf = "biparental")
  P <- cargar_parametros("ES-NC")
  m1 <- liquidar_navarra_scope(h, P, "individual", "d1")$deducciones_autonomicas$detalle$minimo_personal
  m2 <- liquidar_navarra_scope(h, P, "individual", "d2")$deducciones_autonomicas$detalle$minimo_personal
  expect_equal(m2 - m1, P$jurisdiccion$minimo_personal_deduccion$incremento_65)   # +264 € por tener >= 65
})

# Donaciones (docs/03, «Navarra 2025: ... donativos»): 25 % (DFL 2/2023, art. 16), base hasta el
# 25 % de la base liquidable (art. 64.1 TR; en conjunta, de toda la unidad, art. 75.2.ª).
test_that("donativos: 25 % de lo donado", {
  h <- nc(list(persona("d1", "declarante", 40, trabajo = list(dinerarias = 30000, cotizaciones_ss = 1905),
                       donativos = 600)))
  l <- ded(h)
  expect_equal(l$deducciones_autonomicas$detalle$donativos, 150)
  expect_equal(l$cuota_liquida_total, 4595.23 - 150)
})

test_that("donativos: la base no pasa del 25 % de la base liquidable", {
  # 18.000 € de intereses (base liquidable del ahorro): base máxima 4.500 -> 25 % = 1.125
  h <- nc(list(persona("d1", "declarante", 40, capital_mobiliario = list(intereses = 18000), donativos = 10000)))
  l <- ded(h)
  expect_equal(l$base_liquidable_ahorro, 18000)
  expect_equal(l$deducciones_autonomicas$detalle$donativos, 1125)
})

test_that("donativos en conjunta: el límite es el 25 % de la suma de bases de la unidad (art. 75.2.ª)", {
  m <- list(persona("d1", "declarante", 40, trabajo = list(dinerarias = 30000, cotizaciones_ss = 1905)),
            persona("d2", "conyuge", 40, trabajo = list(dinerarias = 4000, cotizaciones_ss = 0), donativos = 5000))
  h <- nc(m, uf = "biparental")
  # conjunta: bases 28.095 + 4.000 = 32.095 -> base máxima 8.023,75; 25 % de 5.000 = 1.250
  expect_equal(ded(h, "conjunta")$deducciones_autonomicas$detalle$donativos, 1250)
  # individual de d2: base máxima 25 % de 4.000 = 1.000, deducción 250, pero su cuota
  # (579,54 + 0 ...) menos mínimos y trabajo es cero
  P <- cargar_parametros("ES-NC")
  expect_null(liquidar_navarra_scope(h, P, "individual", "d2")$deducciones_autonomicas$detalle$donativos)
})

# Familia numerosa (docs/03, «Navarra 2025: familia numerosa»): el art. 62 del TR no tiene
# deducción propia y la del art. 81 bis LIRPF es del régimen común.
test_that("familia numerosa: en Navarra 2025 no hay deducción propia en la cuota", {
  P <- cargar_parametros("ES-NC")
  expect_identical(P$jurisdiccion$deduccion_familia_numerosa$estado, "no_aplica")
  expect_match(P$jurisdiccion$deduccion_familia_numerosa$fuente, "BON-n-2008-90013")
  miembros <- list(persona("d1", "declarante", 42, trabajo = list(dinerarias = 40000, cotizaciones_ss = 2540)),
                   persona("d2", "conyuge", 40),
                   persona("h1", "descendiente", 10), persona("h2", "descendiente", 6), persona("h3", "descendiente", 2))
  for (modo in c("individual", "conjunta")) {
    sin <- liquidar(nuevo_hogar("n", "ES-NC", miembros, tipo_unidad_familiar = "biparental"), modo = modo)
    con <- liquidar(nuevo_hogar("n", "ES-NC", miembros, tipo_unidad_familiar = "biparental",
                                familia_numerosa = "general", titulo_familia_numerosa = TRUE), modo = modo)
    expect_equal(con$cuota_diferencial, sin$cuota_diferencial)
    expect_null(con$deducciones_cuota_diferencial$detalle$familia_numerosa)
  }
})
