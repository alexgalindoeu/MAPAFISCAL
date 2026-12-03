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
