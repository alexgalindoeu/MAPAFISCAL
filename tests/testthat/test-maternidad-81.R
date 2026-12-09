# Deducciones de la cuota diferencial: maternidad (art. 81 LIRPF y art. 60 RIRPF) y familia
# numerosa o personas con discapacidad a cargo (art. 81 bis LIRPF y art. 60 bis RIRPF).
# Cálculo a mano en docs/03_casos_validacion.md, sección «Maternidad y familia numerosa (arts. 81 y 81 bis)».

madre <- function(..., hijos = list(), fn = "no", d1 = list()) {
  m <- do.call(persona, c(list("d1", "declarante", 33,
    trabajo = list(dinerarias = 24000, cotizaciones_ss = 1524)), d1))
  nuevo_hogar("m", "ES-MD", c(list(m), hijos), tipo_unidad_familiar = "monoparental",
              familia_numerosa = fn, ...)
}
dcd <- function(h) liquidar(h)$deducciones_cuota_diferencial$detalle

test_that("Maternidad: 100 € por mes desde el mes de nacimiento (art. 81.3; art. 60.2 RIRPF)", {
  # nacido en mayo: mayo a diciembre = 8 meses × 100 = 800
  expect_equal(dcd(madre(hijos = list(persona("h1", "descendiente", 0, mes_nacimiento = 5))))$maternidad, 800)
  # sin mes de nacimiento: el año entero (como antes)
  expect_equal(dcd(madre(hijos = list(persona("h1", "descendiente", 0))))$maternidad, 1200)
  # el año en que cumple 3 (en abril): enero a marzo = 300
  expect_equal(dcd(madre(hijos = list(persona("h1", "descendiente", 3, mes_nacimiento = 4))))$maternidad, 300)
  # cumple 3 sin mes informado: nada
  expect_null(dcd(madre(hijos = list(persona("h1", "descendiente", 3))))$maternidad)
})

test_that("Maternidad: alta posterior al nacimiento, desde ese mes y 150 € más (art. 81.3)", {
  # hijo de 1 año; 30 días cotizados en septiembre: sep-dic 4 × 100 + 150 = 550
  h <- madre(hijos = list(persona("h1", "descendiente", 1)), d1 = list(mes_requisito_maternidad = 9))
  expect_equal(dcd(h)$maternidad, 550)
})

test_that("Maternidad: incremento por guardería prorrateado y limitado al gasto no subvencionado", {
  # hijo de 2 años, 10 meses de guardería, 1.500 € de gasto: 1.000 × 10/12 = 833,33 -> 1.200 + 833,33
  h <- madre(hijos = list(persona("h1", "descendiente", 2, gastos_guarderia = 1500, meses_guarderia = 10)))
  expect_equal(dcd(h)$maternidad, 2033.33)
  # gasto 600 con ayuda de 200: límite 400 -> 1.600
  h <- madre(hijos = list(persona("h1", "descendiente", 2, gastos_guarderia = 600, ayudas_principado_guarderia = 200)))
  expect_equal(dcd(h)$maternidad, 1600)
  # cumple 3 en marzo: deducción enero-febrero (200) y guardería hasta agosto (8 meses: 666,67)
  h <- madre(hijos = list(persona("h1", "descendiente", 3, mes_nacimiento = 3, gastos_guarderia = 3000)))
  expect_equal(dcd(h)$maternidad, 866.67)
})

test_that("Familia numerosa: 600 € por hijo que excede del mínimo y prorrateo por meses (art. 81 bis)", {
  hijos <- lapply(1:4, function(i) persona(paste0("h", i), "descendiente", 4 + i))
  # general con 4 hijos: 1.200 + 600 = 1.800
  expect_equal(dcd(madre(hijos = hijos, fn = "general"))$familia_numerosa, 1800)
  # título desde julio (6 meses): 900
  h <- madre(hijos = hijos, fn = "general"); h$meses_familia_numerosa <- 6
  expect_equal(dcd(h)$familia_numerosa, 900)
  # límite de cotizaciones totales 500: 500 + 600 (el incremento no se limita) = 1.100
  h <- madre(hijos = hijos, fn = "general", d1 = list(cotizaciones_totales_81bis = 500))
  expect_equal(dcd(h)$familia_numerosa, 1100)
  # sin alta, desempleo ni pensión: no hay derecho
  h <- madre(hijos = hijos, fn = "general"); h$miembros[[1]]$trabajo <- NULL
  expect_null(dcd(h)$familia_numerosa)
})

test_that("Discapacidad a cargo: solo con derecho al mínimo; cónyuge con discapacidad (art. 81 bis.1)", {
  h <- madre(hijos = list(persona("h1", "descendiente", 30, discapacidad = "33_64", rentas_propias = 9000)))
  expect_null(dcd(h)$discapacidad_familiares_cargo)          # rentas > 8.000: sin mínimo
  h <- madre(hijos = list(persona("h1", "descendiente", 30, discapacidad = "33_64")))
  expect_equal(dcd(h)$discapacidad_familiares_cargo, 1200)
  d2 <- persona("d2", "conyuge", 40, discapacidad = "65_mas")
  h <- nuevo_hogar("c", "ES-MD", list(persona("d1", "declarante", 40,
         trabajo = list(dinerarias = 30000, cotizaciones_ss = 1905)), d2), tipo_unidad_familiar = "biparental")
  expect_equal(dcd(h)$conyuge_discapacidad, 1200)
})
