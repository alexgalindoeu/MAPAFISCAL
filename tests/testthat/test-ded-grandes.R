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

test_that("Asturias, libros de texto y material escolar: tramos, familia numerosa y ayudas (art. 14 ter)", {
  hh <- function() list(dgr(bruto = 22000), persona("h1", "descendiente", 8, gastos_libros_texto = 300, ayudas_libros_texto = 10),
                        persona("h2", "descendiente", 4, gastos_libros_texto = 100))
  h <- nuevo_hogar("v", "ES-AS", hh(), tipo_unidad_familiar = "monoparental")
  # base 18.603,10: tramo individual de 10.000,01 a 26.000 -> 25 € por hijo; el de 4 años no está en primaria
  expect_equal(det_aut(h, modo = "individual")$libros_texto_material_escolar, 15)
  expect_equal(det_aut(h, modo = "conjunta")$libros_texto_material_escolar, 65)   # tramo conjunto hasta 20.000 -> 75 €
  hf <- nuevo_hogar("v", "ES-AS", hh(), tipo_unidad_familiar = "monoparental", familia_numerosa = "general")
  expect_equal(det_aut(hf, modo = "individual")$libros_texto_material_escolar_familia_numerosa, 65)   # 75 - 10
})

test_that("Aragón, libros de texto: tramos de base y descendientes con mínimo (art. 110-11)", {
  h <- nuevo_hogar("v", "ES-AR", list(dgr(bruto = 14000), persona("h1", "descendiente", 10, gastos_libros_texto = 200),
    persona("h2", "descendiente", 12, gastos_libros_texto = 200, rentas_propias = 9000)), tipo_unidad_familiar = "monoparental")
  # base 3.808,93 -> 50 € por hijo; h2 no da derecho al mínimo (rentas > 8.000 €)
  expect_equal(det_aut(h, modo = "individual")$libros_texto_material_escolar, 50)
})

test_that("Castilla-La Mancha, libros, idiomas y refuerzo: límite global por hijos y becas (art. 3)", {
  h <- nuevo_hogar("v", "ES-CM", list(dgr(bruto = 16000),
    persona("h1", "descendiente", 9, gastos_libros_texto = 150, gastos_idiomas = 400, ayudas_libros_texto = 20),
    persona("h2", "descendiente", 14, gastos_libros_texto = 30)), tipo_unidad_familiar = "monoparental")
  # (150 + 60) + 30 = 240, límite 100 x 2 hijos = 200, menos 20 de becas
  expect_equal(det_aut(h, modo = "individual")$libros_texto_idiomas_educacion, 180)
})

test_that("Cantabria, cuidado de familiares: edad, discapacidad, rentas e incompatibilidad con nacimiento (art. 2.2)", {
  h <- nuevo_hogar("v", "ES-CB", list(dgr(bruto = 30000),
    persona("h1", "descendiente", 0, nacido_en_ejercicio = TRUE),          # con deducción por nacimiento
    persona("h2", "descendiente", 2),                                       # 100
    persona("h3", "descendiente", 1, discapacidad = "65_mas"),              # 100 + 100 (sin incompatibilidad)
    persona("a1", "ascendiente", 75),                                       # 100
    persona("a2", "ascendiente", 72, rentas_propias = 7000)),               # rentas > 6.000 €
    tipo_unidad_familiar = "monoparental")
  expect_equal(det_aut(h, modo = "individual")$cuidado_familiares, 400)
  # pareja en individual: el ascendiente se reparte; el cónyuge con discapacidad cuenta entero para el otro
  hp <- nuevo_hogar("v", "ES-CB", list(dgr(bruto = 30000), dgr(50, 9000, "d2", "conyuge", discapacidad = "65_mas"),
    persona("a1", "ascendiente", 80)), tipo_unidad_familiar = "biparental")
  # declaración de d1 (la que devuelve el detalle de la individual): 100 / 2 + 100
  expect_equal(det_aut(hp, modo = "individual")$cuidado_familiares, 150)
})

test_that("Illes Balears, discapacidad de declarantes y descendientes (art. 6)", {
  h <- nuevo_hogar("v", "ES-IB", list(dgr(bruto = 25000, discapacidad = "33_64"),
    persona("h1", "descendiente", 10, discapacidad = "33_64", discapacidad_psiquica = TRUE),
    persona("h2", "descendiente", 20, discapacidad = "65_mas")), tipo_unidad_familiar = "monoparental")
  # 88 (física 33-64 %) + 165 (psíquica); el hijo de 20 años no es de la unidad familiar
  expect_equal(det_aut(h, modo = "individual")$discapacidad_declarantes_descendientes, 253)
  # el cónyuge con discapacidad cuenta en la declaración individual del otro, entera
  hp <- nuevo_hogar("v", "ES-IB", list(dgr(bruto = 25000), dgr(45, 12000, "d2", "conyuge", discapacidad = "65_mas")),
    tipo_unidad_familiar = "biparental")
  expect_equal(det_aut(hp, modo = "individual")$discapacidad_declarantes_descendientes, 165)
})

test_that("Castilla-La Mancha, discapacidad de ascendientes o descendientes (art. 5)", {
  h <- nuevo_hogar("v", "ES-CM", list(dgr(bruto = 20000),
    persona("a1", "ascendiente", 80, discapacidad = "65_mas"), persona("a2", "ascendiente", 78),
    persona("h1", "descendiente", 30, discapacidad = "65_mas", rentas_propias = 5000)), tipo_unidad_familiar = "ninguna")
  d <- det_aut(h, modo = "individual")
  expect_equal(d$discapacidad_ascendientes_descendientes, 600)   # a1 y h1
  expect_equal(d$cuidado_ascendientes_75, 150)                    # solo a2: a1 da la del art. 5
})

test_that("C. Valenciana, conciliación: meses con 3 o 4 años y madre de alta (art. 4.Uno.f)", {
  h <- nuevo_hogar("v", "ES-VC", list(dgr(bruto = 25000, mujer_trabajadora_alta = TRUE),
    persona("h1", "descendiente", 4), persona("h2", "descendiente", 3, mes_nacimiento = 4),
    persona("h3", "descendiente", 5, mes_nacimiento = 3), persona("h4", "descendiente", 5)),
    tipo_unidad_familiar = "monoparental")
  # 460 + 460 x 9/12 + 460 x 2/12 + 0 (sin mes de nacimiento)
  expect_equal(det_aut(h, modo = "individual")$conciliacion_trabajo_vida_familiar, 881.67)
  h0 <- nuevo_hogar("v", "ES-VC", list(dgr(bruto = 25000), persona("h1", "descendiente", 4)), tipo_unidad_familiar = "monoparental")
  expect_null(det_aut(h0, modo = "individual")$conciliacion_trabajo_vida_familiar)
})

test_that("Estatal, obras de eficiencia energética de viviendas (DA 50.ª LIRPF)", {
  h <- nuevo_hogar("v", "ES-MD", list(dgr(bruto = 40000, obras_reduccion_demanda = 6000, obras_consumo_energia = 3000,
    obras_rehabilitacion_edificio = 4000, obras_rehabilitacion_pendiente = 3000, obras_rehabilitacion_base_anterior = 12000)))
  r <- liquidar(h)
  # 20 % de 5.000 + 40 % de 3.000 + 60 % de mín(5.000; 15.000 − 12.000; 7.000)
  expect_equal(r$deducciones_estatales$detalle$obras_eficiencia_energetica, 4000)
  # Apartado 6: se resta de la cuota íntegra ESTATAL, sin reparto 50/50 y sin pasar de ella. Con
  # 40.000 € la cuota íntegra estatal es 3.883,60 €: la cuota líquida estatal queda en 0 y la cuota
  # solo baja 3.883,60 € (los 116,40 € restantes se pierden; no se trasladan a la autonómica)
  r0 <- liquidar(nuevo_hogar("v", "ES-MD", list(dgr(bruto = 40000))))
  expect_equal(r$cuota_integra_estatal, 3883.6)
  expect_equal(r$cuota_liquida_estatal, 0)
  expect_equal(r$cuota_liquida_autonomica, r0$cuota_liquida_autonomica)
  expect_equal(r0$cuota_liquida_total - r$cuota_liquida_total, 3883.6)
})
