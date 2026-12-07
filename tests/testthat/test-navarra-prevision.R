# Reducción por previsión social de Navarra, supuestos completos (art. 55.1 TR IRPF Navarra,
# redacción vigente en 2025). Cálculos a mano en docs/03_casos_validacion.md.
rs_nc <- function() cargar_parametros("ES-NC", 2025)$jurisdiccion$reduccion_prevision_social

test_that("Navarra: aportaciones del trabajador al plan de empresa según el cuadro (b´.1.º)", {
  rs <- rs_nc()
  x <- function(ps, emp = 1000, integro = 40000) list(list(individual = ps$aportacion_individual %||% 0,
    empresarial = emp, base_limite = 36000, edad = 40, integro_trabajo = integro, ps = ps))
  # sin el dato: 1.500 + 1.000 = 2.500
  expect_equal(reduccion_prevision_navarra(x(list(aportacion_individual = 3000)), rs), 2500)
  # 2.000 al mismo plan: cuadro(1.000) = 1.250 + 0,25 × 500 = 1.375 → límite 1.500 + 2.375 = 3.875
  expect_equal(reduccion_prevision_navarra(x(list(aportacion_individual = 3000, aportacion_trabajador_empleo = 2000)), rs), 3875)
  # más de 60.000 € íntegros: coeficiente 1 → 1.000 → límite 3.500
  expect_equal(reduccion_prevision_navarra(x(list(aportacion_individual = 3000, aportacion_trabajador_empleo = 2000), integro = 70000), rs), 3500)
})

test_that("Navarra: autónomos (4.250), excesos (8.º) y seguros de dependencia (5.000)", {
  rs <- rs_nc()
  x <- function(ps) list(list(individual = ps$aportacion_individual %||% 0, empresarial = 0,
    base_limite = 36000, edad = 40, integro_trabajo = 0, ps = ps))
  expect_equal(reduccion_prevision_navarra(x(list(aportacion_individual = 6000, aportacion_autonomo_empleo = 6000)), rs), 5750)
  expect_equal(reduccion_prevision_navarra(x(list(aportacion_individual = 1000, excesos_anteriores = 2000)), rs), 1500)
  expect_equal(reduccion_prevision_navarra(x(list(aportacion_individual = 1000, seguro_dependencia_empresa = 6000)), rs), 6000)
})

test_that("Navarra: aportación al plan del cónyuge con rendimientos < 8.500 € (9.º)", {
  par <- function(sueldo2) nuevo_hogar("nc_cy", "ES-NC", list(
    persona("d1", "declarante", 45, trabajo = list(dinerarias = 40000, cotizaciones_ss = 2540),
            prevision_social = list(aportacion_individual = 0.01, aportacion_conyuge = 1500)),
    persona("d2", "declarante", 45, trabajo = list(dinerarias = sueldo2, cotizaciones_ss = round(sueldo2 * 0.0635, 2)))),
    tipo_unidad_familiar = "biparental")
  sin <- function(sueldo2) { h <- par(sueldo2); h$miembros[[1]]$prevision_social$aportacion_conyuge <- 0; h }
  bl <- function(h) liquidar(h, modo = "conjunta")$base_liquidable_general
  expect_equal(bl(sin(5000)) - bl(par(5000)), 1000)     # cónyuge con 5.000 €: hasta 1.000
  expect_equal(bl(sin(20000)) - bl(par(20000)), 0)      # cónyuge con 20.000 €: nada
})
