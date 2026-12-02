# Navarra: unidad familiar (art. 71), monoparental, custodia compartida, anualidades por
# alimentos (art. 59.3) y adopción (art. 62.9.b): errores E13 a E17 de la ficha de Navarra.
# Cálculos en docs/03 (sección Navarra).

nc <- function(miembros, uf = "ninguna") nuevo_hogar("n", "ES-NC", miembros, tipo_unidad_familiar = uf)
sueldo <- function(x) list(dinerarias = x, cotizaciones_ss = 0)
esc <- function(b) aplicar_escala(b, cargar_parametros("ES-NC", 2025)$jurisdiccion$escala_general_foral$tramos)

test_that("E13: en conjunta, los hijos mayores de edad no son sujetos pasivos", {
  h <- nc(list(persona("d1", "declarante", 50, trabajo = sueldo(30000)), persona("d2", "conyuge", 50),
               persona("h1", "descendiente", 22, trabajo = sueldo(12000))), "biparental")
  l <- liquidar(h, modo = "conjunta")
  expect_equal(l$base_imponible_general, 30000)                       # sin los 12.000 del hijo
  h2 <- nc(list(persona("d1", "declarante", 50, trabajo = sueldo(30000)), persona("d2", "conyuge", 50),
                persona("h1", "descendiente", 22, trabajo = sueldo(12000), curatela_representativa = TRUE)), "biparental")
  expect_equal(liquidar(h2, modo = "conjunta")$base_imponible_general, 42000)
})

test_that("E14: monoparental (668 € y alquiler al 20 %) solo con hijos menores y sin custodia compartida", {
  mono <- function(edad, conv = 12) nc(list(persona("d1", "declarante", 45, trabajo = sueldo(28000), alquiler_vivienda_pagos = 6000),
                                            persona("h1", "descendiente", edad, convivencia_meses = conv)), "monoparental")
  l <- liquidar(mono(10), modo = "conjunta")
  expect_equal(l$deducciones_autonomicas$detalle$alquiler_vivienda, 1200)   # 20 % de 6.000
  l <- liquidar(mono(20), modo = "conjunta")                                 # hijo de 20: no hay unidad monoparental
  expect_equal(l$deducciones_autonomicas$detalle$alquiler_vivienda, 900)
  expect_equal(l$deducciones_autonomicas$detalle$minimo_personal, 1084 + 150)
  l <- liquidar(mono(10, 0), modo = "conjunta")                              # custodia compartida
  expect_equal(l$deducciones_autonomicas$detalle$alquiler_vivienda, 900)
  expect_equal(l$deducciones_autonomicas$detalle$minimo_personal, 1084 + 150)
})

test_that("E15: custodia compartida, el mínimo por descendiente a la mitad", {
  h <- function(conv) nc(list(persona("d1", "declarante", 45, trabajo = sueldo(40000)),
                              persona("h1", "descendiente", 10, convivencia_meses = conv)))
  expect_equal(liquidar(h(12))$deducciones_autonomicas$detalle$minimo_familiar, 483)
  expect_equal(liquidar(h(0))$deducciones_autonomicas$detalle$minimo_familiar, 241.5)
})

test_that("E16: anualidades por alimentos a los hijos, escala por separado (manual, pág. 219)", {
  # base 36.000 y 7.500 a dos hijos: 6.642,63 + 1.248,78 = 7.891,41
  expect_equal(round(esc(28500) + esc(7500), 2), 7891.41)
  h <- nc(list(persona("d1", "declarante", 45, capital_mobiliario = list(base_general_otros = 36000),
                       reducciones = list(anualidades_alimentos_hijos = 7500), hijos_con_anualidad = 2)))
  expect_equal(liquidar(h)$cuota_integra_total, 7891.41)
  # base 30.000; 8.000 a un hijo, cuentan 6.000: 5.382,63 + 918,78 = 6.301,41 (sin la regla, 7.062,63)
  h <- nc(list(persona("d1", "declarante", 45, capital_mobiliario = list(base_general_otros = 30000),
                       reducciones = list(anualidades_alimentos_hijos = 8000))))
  expect_equal(liquidar(h)$cuota_integra_total, 6301.41)
})

test_that("E17: adopción, incremento el año de inscripción y los dos siguientes (1.170 € internacional)", {
  h <- function(...) nc(list(persona("d1", "declarante", 45, trabajo = sueldo(60000)), persona("h1", "descendiente", 6, ...)))
  expect_equal(liquidar(h(anio_adopcion = 2025, adopcion_internacional = TRUE))$deducciones_autonomicas$detalle$minimo_familiar, 1653)
  expect_equal(liquidar(h(anio_adopcion = 2023))$deducciones_autonomicas$detalle$minimo_familiar, 1127)
  expect_equal(liquidar(h(anio_adopcion = 2022))$deducciones_autonomicas$detalle$minimo_familiar, 483)
  expect_equal(liquidar(h())$deducciones_autonomicas$detalle$minimo_familiar, 483)
})
