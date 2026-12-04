# Navarra, tanda 2: deducciones de la cuota que faltaban (arts. 62.6, 62.8, 62.9.c, 62.12 a 62.14,
# 64.1, 68.A, 68 quater, DA 65.ª y DT 17.ª y 24.ª). Manual teórico de la campaña de 2025 de
# Hacienda Foral de Navarra. Cálculos a mano en docs/03 («Navarra, tanda 2»).

nc <- function(miembros, uf = "ninguna") nuevo_hogar("n", "ES-NC", miembros, tipo_unidad_familiar = uf)
sueldo <- function(x) list(dinerarias = x, cotizaciones_ss = 0)
det <- function(l) l[["deducciones_autonomicas"]][["detalle"]]
cd <- function(l) l[["deducciones_cuota_diferencial"]][["detalle"]]
P_nc <- cargar_parametros("ES-NC", 2025)
scope <- function(h, id) liquidar_navarra_scope(h, P_nc, "individual", id)

test_that("cuidado de familiares (62.9.c): 75 % de la cuota de empleador; en pareja, la mitad cada uno", {
  mono <- nc(list(persona("d1", "declarante", 40, trabajo = sueldo(30000), cuotas_empleada_hogar = 3000),
                  persona("h1", "descendiente", 5)), "monoparental")
  expect_equal(det(liquidar(mono, modo = "individual"))[["cuidado_familiares"]], 2250)
  pareja <- nc(list(persona("d1", "declarante", 40, trabajo = sueldo(30000), cuotas_empleada_hogar = 3000),
                    persona("d2", "conyuge", 40, trabajo = sueldo(30000)), persona("h1", "descendiente", 5)), "biparental")
  expect_equal(det(scope(pareja, "d1"))[["cuidado_familiares"]], 1125)
  expect_equal(det(scope(pareja, "d2"))[["cuidado_familiares"]], 1125)
  expect_equal(det(liquidar(pareja, modo = "conjunta"))[["cuidado_familiares"]], 2250)
  # sin hijos: solo cumple el de 70 años, que deduce el total
  mayor <- nc(list(persona("d1", "declarante", 70, trabajo = sueldo(30000)),
                   persona("d2", "conyuge", 50, trabajo = sueldo(30000), cuotas_empleada_hogar = 3000)), "biparental")
  expect_equal(det(scope(mayor, "d1"))[["cuidado_familiares"]], 2250)
  expect_null(det(scope(mayor, "d2"))[["cuidado_familiares"]])
  # hijo de 16 años y nadie mayor: no hay deducción
  h16 <- nc(list(persona("d1", "declarante", 40, trabajo = sueldo(30000), cuotas_empleada_hogar = 3000),
                 persona("h1", "descendiente", 16)), "monoparental")
  expect_null(det(liquidar(h16, modo = "individual"))[["cuidado_familiares"]])
})

test_that("cuotas sindicales (62.6) y partidos (62.8): 15 % con 600 € de base", {
  l <- function(...) det(liquidar(nc(list(persona("d1", "declarante", 40, trabajo = sueldo(30000), ...)))))
  expect_equal(l(cuotas_sindicales = 300)[["cuotas_sindicales"]], 45)
  expect_equal(l(cuotas_sindicales = 800)[["cuotas_sindicales"]], 90)
  expect_equal(l(cuotas_partidos = 200)[["partidos"]], 30)
  expect_equal(l(cuotas_partidos = 1000)[["partidos"]], 90)
  # sin rendimientos del trabajo no hay deducción por cuotas sindicales
  sin_trabajo <- nc(list(persona("d1", "declarante", 40, capital_mobiliario = list(intereses = 30000), cuotas_sindicales = 300)))
  expect_null(det(liquidar(sin_trabajo))[["cuotas_sindicales"]])
})

test_that("límite conjunto del 25 % de la base liquidable (64.1): primero el mayor porcentaje", {
  # base liquidable 20.000: cupo de 5.000; donación de 6.000 -> 25 % de 5.000 = 1.250
  l <- det(liquidar(nc(list(persona("d1", "declarante", 40, trabajo = sueldo(20000), donativos = 6000, cuotas_sindicales = 600)))))
  expect_equal(l[["donativos"]], 1250)
  expect_null(l[["cuotas_sindicales"]])      # el cupo se agota con la donación (25 % > 15 %)
})

test_that("mecenazgo de Navarra: 80 % de los primeros 250 € y 40 % del resto", {
  l <- function(x) det(liquidar(nc(list(persona("d1", "declarante", 40, trabajo = sueldo(30000), mecenazgo_navarra = x)))))
  expect_equal(l(400)[["mecenazgo"]], 260)    # 200 + 0,40 × 150
  expect_equal(l(100)[["mecenazgo"]], 80)
})

test_that("vehículo eléctrico (62.13): 30 % o 35 % según rentas, dentro del cupo del 25 %", {
  l <- function(s, ...) det(liquidar(nc(list(persona("d1", "declarante", 40, trabajo = sueldo(s), ...)))))
  # rentas 40.000 > 30.000: 30 %; cupo 0,25 × 40.000 = 10.000 -> 3.000
  expect_equal(l(40000, compra_vehiculo_electrico = 40000)[["vehiculo"]], 3000)
  # rentas 24.000: 35 %; cupo 6.000 -> 2.100
  expect_equal(l(24000, compra_vehiculo_electrico = 40000)[["vehiculo"]], 2100)
  # híbrido enchufable con rentas altas: 5 % de 35.000 - 5.000 de ayuda = 1.500
  expect_equal(l(200000, compra_vehiculo_electrico = 40000, vehiculo_hibrido = TRUE, ayuda_vehiculo = 5000)[["vehiculo"]], 1500)
  # ciclomotor (L1e-L2e): base máxima 5.000; 35 % -> 1.750
  expect_equal(l(29000, compra_vehiculo_electrico = 12000, categoria_vehiculo = "l1_l2")[["vehiculo"]], 1750)
})

test_that("renovables (62.12) y puntos de recarga (62.14)", {
  l <- function(s, ...) det(liquidar(nc(list(persona("d1", "declarante", 40, trabajo = sueldo(s), ...)))))
  # fotovoltaica con batería: 15 + 10 + 10 = 35 -> tope 30 %
  expect_equal(l(34000, inversion_renovables = 8000, tipo_renovables = c("sin_emisiones", "bateria"))[["renovables"]], 2400)
  expect_equal(l(20000, inversion_renovables = 8000, tipo_renovables = c("sin_emisiones", "bateria"))[["renovables"]], 1500)
  expect_equal(l(34000, inversion_renovables = 8000)[["renovables"]], 1200)          # solo el 15 %
  expect_equal(l(30000, instalacion_recarga = 1500, potencia_recarga = 7.4)[["recarga"]], 255)
  expect_equal(l(30000, instalacion_recarga = 6000, potencia_recarga = 11)[["recarga"]], 850)
  expect_equal(l(30000, instalacion_recarga = 1000, potencia_recarga = 3.7)[["recarga"]], 150)
})

test_that("límite del 25 % con mecenazgo y vehículo: primero el mayor porcentaje", {
  # base liquidable 20.000: cupo 5.000; mecenazgo 250 al 80 % = 200; vehículo (35 %) sobre 4.750
  l <- det(liquidar(nc(list(persona("d1", "declarante", 40, trabajo = sueldo(20000), mecenazgo_navarra = 250,
                                    compra_vehiculo_electrico = 30000)))))
  expect_equal(l[["mecenazgo"]], 200)
  expect_equal(l[["vehiculo"]], 1662.5)
})

test_that("viudedad (68.A): O25 y supuestos A.1 a A.3", {
  viu <- function(edad, pen, ...) cd(liquidar(nc(list(persona("d1", "declarante", edad,
    trabajo = list(dinerarias = pen, cotizaciones_ss = 0, pension_viudedad = TRUE), ...)))))[["pension_viudedad"]]
  expect_equal(viu(55, 9275, pension_complemento_minimos = TRUE), 5215)       # O25, manual pág. 287
  expect_equal(viu(62, 11452, pension_complemento_minimos = TRUE), 3038)
  expect_null(viu(62, 11000))                                                  # A.2 por debajo de la mínima (11.452)
  # A.2: 13.000 + 8.000 de intereses: 21.000 + 1.490 superan 21.619,59 en 870,41
  expect_equal(viu(62, 13000, capital_mobiliario = list(intereses = 8000)), 619.59)
  expect_equal(viu(70, 7840, pension_sovi = TRUE), 6650)                       # A.3 SOVI
})

test_that("prestación por nacimiento y cuidado (68 quater): O20 y reducción por rentas", {
  nac <- function(s, pr) cd(liquidar(nc(list(persona("d1", "declarante", 32, trabajo = sueldo(s),
                                                     prestacion_nacimiento = pr)))))[["nacimiento_cuidado"]]
  expect_equal(nac(18000 + 3360, 3360), 840)                                   # O20, manual pág. 53
  expect_equal(nac(45000, 6000), 1200)                                         # 25 − 10 × 15.000 / 30.000 = 20 %
  expect_null(nac(105000, 6000))                                               # llega a 0 en 105.000
})

test_that("vivienda comprada de 2013 a 2017 (DT 17.ª y 24.ª): límite de suma de bases y base compartida", {
  vii <- function(int, ..., hijos = list()) det(liquidar(nc(c(list(persona("d1", "declarante", 45,
    capital_mobiliario = list(intereses = int), vivienda_intermedia_pagos = 8000, ...)), hijos))))[["vivienda_intermedia"]]
  expect_equal(vii(23900), 1050)                                               # 15 % de 7.000 (ficha §5.2)
  expect_null(vii(24000))                                                      # tiene que ser INFERIOR a 24.000
  expect_equal(vii(26000, hijos = list(persona("h1", "descendiente", 8))), 1050)   # 27.000 con un hijo
  expect_equal(vii(26000, discapacidad = "33_64"), 1050)                       # 24.000 + 3.000 por discapacidad
  # base de 7.000 compartida con la DT 15.ª: 5.000 antes de 2013 y 4.000 después
  r <- det(liquidar(nc(list(persona("d1", "declarante", 45, capital_mobiliario = list(intereses = 20000),
    vivienda_transitoria_pagos = 5000, vivienda_intermedia_pagos = 4000)))))
  expect_equal(r[["vivienda_transitoria"]], 750)
  expect_equal(r[["vivienda_intermedia"]], 300)
})

test_that("eficiencia energética del edificio (DA 65.ª): 60 % con 5.000 € de base, hasta la cuota líquida", {
  efi <- function(s, pagos) det(liquidar(nc(list(persona("d1", "declarante", 45, trabajo = sueldo(s),
                                                         eficiencia_energetica_pagos = pagos)))))[["eficiencia_edificio"]]
  expect_equal(efi(40000, 8000), 3000)
  expect_equal(efi(40000, 2000), 1200)
  expect_equal(efi(40000, 4000), 2400)                                         # ficha §5.2
  sin <- liquidar(nc(list(persona("d1", "declarante", 45, trabajo = sueldo(40000)))))
  con <- liquidar(nc(list(persona("d1", "declarante", 45, trabajo = sueldo(40000), eficiencia_energetica_pagos = 8000))))
  expect_equal(sin[["cuota_liquida_total"]] - con[["cuota_liquida_total"]], 3000)
})
