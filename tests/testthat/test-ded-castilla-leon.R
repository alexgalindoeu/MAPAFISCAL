
test_that("Castilla y León: el 10 % de la base liquidable es conjunto para las donaciones del art. 9 (art. 10.3.b)", {
  d <- persona("d1", "declarante", 40, trabajo = list(dinerarias = 20000, cotizaciones_ss = 1270))
  d$donativos_fundaciones_cyl <- 1000; d$donativos_investigacion <- 1000
  l <- liquidar(nuevo_hogar("cl_don", "ES-CL", list(d)))
  bl <- l$base_liquidable_general + l$base_liquidable_ahorro
  det <- l$deducciones_autonomicas$detalle
  expect_equal(det$donaciones_fundaciones_cyl, 150)
  expect_equal(det$donaciones_i_d_i, round(0.15 * min(1000, 0.10 * bl - 1000), 2))
})
