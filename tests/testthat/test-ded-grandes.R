# Deducciones autonómicas de mayor alcance añadidas el 2026-12-09. Cálculo a mano en
# docs/03_casos_validacion.md, «Deducciones de mayor alcance (2026-12-09)».

dgr <- function(edad = 38, bruto = 17000, id = "d1", rol = "declarante", ...)
  persona(id, rol, edad, trabajo = list(dinerarias = bruto, cotizaciones_ss = round(bruto * 0.0635, 2)), ...)
det_aut <- function(h, ...) liquidar(h, ...)$deducciones_autonomicas$detalle

test_that("Murcia, mujeres trabajadoras: orden entre todos los hijos y persona dependiente (art. 1.Catorce)", {
  h <- nuevo_hogar("v", "ES-MC", list(dgr(mujer_trabajadora_alta = TRUE),
    persona("h1", "descendiente", 19), persona("h2", "descendiente", 10),
    persona("h3", "descendiente", 6, discapacidad = "65_mas"), persona("a1", "ascendiente", 80)),
    tipo_unidad_familiar = "monoparental")
  d <- det_aut(h)
  # h1 (19 años) es el 1.º y no da derecho; h2 es el 2.º (350 €) y h3 el 3.º (400 €), una sola vez
  expect_equal(d$mujeres_trabajadoras_hijos, 750)
  expect_equal(d$mujeres_trabajadoras_dependientes, 400)   # el ascendiente de 80 años
  # sin la circunstancia de alta, nada
  h0 <- nuevo_hogar("v", "ES-MC", list(dgr(), persona("h2", "descendiente", 10)), tipo_unidad_familiar = "monoparental")
  expect_null(det_aut(h0)$mujeres_trabajadoras_hijos)
})

test_that("Murcia, mujeres trabajadoras: días de alta, convivencia y límite de renta", {
  h <- nuevo_hogar("v", "ES-MC", list(dgr(mujer_trabajadora_alta = TRUE, dias_alta_ss = 146),
    persona("h1", "descendiente", 10), persona("a1", "ascendiente", 60, discapacidad = "65_mas", convivencia_meses = 4)),
    tipo_unidad_familiar = "monoparental")
  d <- det_aut(h)
  expect_equal(d$mujeres_trabajadoras_hijos, 120)        # 300 x 146 / 365
  expect_null(d$mujeres_trabajadoras_dependientes)       # convive menos de 183 días
  h2 <- nuevo_hogar("v", "ES-MC", list(dgr(bruto = 50000, mujer_trabajadora_alta = TRUE), persona("h1", "descendiente", 3)),
    tipo_unidad_familiar = "monoparental")
  expect_null(det_aut(h2)$mujeres_trabajadoras_hijos)    # bases > 40.000 € (también en conjunta)
  # pareja en individual: es de la mujer, sin reparto
  hp <- nuevo_hogar("v", "ES-MC", list(dgr(mujer_trabajadora_alta = TRUE), dgr(40, 15000, "d2", "conyuge"),
    persona("h1", "descendiente", 3), persona("h2", "descendiente", 1)), tipo_unidad_familiar = "biparental")
  r <- liquidar(hp, modo = "individual")
  expect_equal(r$deducciones_autonomicas$detalle$mujeres_trabajadoras_hijos, 650)
})
