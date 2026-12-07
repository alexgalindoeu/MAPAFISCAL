# Deducciones autonómicas de Cantabria (DL 62/2008). Ver docs/03_casos_validacion.md.
# Los límites de renta se aplican sobre base liquidable − mínimo personal y familiar.

test_that("Cantabria: nacimiento 1.400 € (ventana de 3 años), con prorrateo en individual", {
  h <- nuevo_hogar("v","ES-CB", list(persona("d1","declarante",34,
    trabajo=list(dinerarias=25000, cotizaciones_ss=1587)),
    persona("h1","descendiente",1)), tipo_unidad_familiar="monoparental")
  expect_equal(liquidar(h, modo="individual")$deducciones_autonomicas$detalle$nacimiento_adopcion, 1400)

  h2 <- nuevo_hogar("v","ES-CB", c(list(
    persona("d1","declarante",34, trabajo=list(dinerarias=25000, cotizaciones_ss=1587)),
    persona("d2","conyuge",33, trabajo=list(dinerarias=23000, cotizaciones_ss=1461))),
    list(persona("h1","descendiente",1))), tipo_unidad_familiar="biparental")
  expect_equal(liquidar(h2, modo="individual")$deducciones_autonomicas$detalle$nacimiento_adopcion, 700)
})

test_that("Cantabria: familias monoparentales 200 € (base − MPF < 31.485)", {
  h <- nuevo_hogar("v","ES-CB", list(persona("d1","declarante",40,
    trabajo=list(dinerarias=30000, cotizaciones_ss=1905)),
    persona("h1","descendiente",8)), tipo_unidad_familiar="monoparental")
  expect_equal(liquidar(h, modo="individual")$deducciones_autonomicas$detalle$familias_monoparentales, 200)

  h2 <- nuevo_hogar("v","ES-CB", list(persona("d1","declarante",40,
    trabajo=list(dinerarias=60000, cotizaciones_ss=3810)),
    persona("h1","descendiente",8)), tipo_unidad_familiar="monoparental")
  expect_null(liquidar(h2, modo="individual")$deducciones_autonomicas$detalle$familias_monoparentales)
})

test_that("Cantabria: gastos de guardería (15 %, límite 300 €/hijo < 3)", {
  h1 <- persona("h1","descendiente",1); h1$gastos_guarderia <- 3000
  h <- nuevo_hogar("v","ES-CB", list(persona("d1","declarante",35,
    trabajo=list(dinerarias=28000, cotizaciones_ss=1778)), h1),
    tipo_unidad_familiar="monoparental")
  expect_equal(liquidar(h)$deducciones_autonomicas$detalle$gastos_guarderia, 300)
})

test_that("Cantabria: gastos de enfermedad (10 %, límite 500 €, base − MPF < 22.946)", {
  d1 <- persona("d1","declarante",45, trabajo=list(dinerarias=25000, cotizaciones_ss=1587))
  d1$gastos_enfermedad <- 8000
  h <- nuevo_hogar("v","ES-CB", list(d1))
  expect_equal(liquidar(h)$deducciones_autonomicas$detalle$gastos_enfermedad, 500)

  d2 <- persona("d1","declarante",45, trabajo=list(dinerarias=50000, cotizaciones_ss=3175))
  d2$gastos_enfermedad <- 8000
  expect_null(liquidar(nuevo_hogar("v","ES-CB", list(d2)))$deducciones_autonomicas$detalle$gastos_enfermedad)
})

test_that("Cantabria: gastos de educación — libros de texto 100 %, límite 200 €", {
  h1 <- persona("h1","descendiente",10); h1$gastos_libros_texto <- 500
  h <- nuevo_hogar("v","ES-CB", list(persona("d1","declarante",40,
    trabajo=list(dinerarias=28000, cotizaciones_ss=1778)), h1),
    tipo_unidad_familiar="monoparental")
  expect_equal(liquidar(h, modo="individual")$deducciones_autonomicas$detalle$gastos_educacion_libros, 200)
})

test_that("Cantabria: arrendamiento de vivienda habitual (10 %, límite 300 €, < 36 años)", {
  h <- nuevo_hogar("v","ES-CB", list(persona("d1","declarante",30,
    trabajo=list(dinerarias=25000, cotizaciones_ss=1587), alquiler_vivienda_pagos=5000)))
  expect_equal(liquidar(h)$deducciones_autonomicas$detalle$arrendamiento_vivienda_habitual, 300)
})

test_that("Cantabria: acogimiento familiar 240 € por menor con tope de 1.200 € (art. 2.5)", {
  h <- function(n) nuevo_hogar("v","ES-CB", c(list(persona("d1","declarante",45,
    trabajo=list(dinerarias=30000, cotizaciones_ss=1905))),
    lapply(seq_len(n), function(i) persona(paste0("h", i), "descendiente", 5 + i, acogimiento_familiar = TRUE))),
    tipo_unidad_familiar="monoparental")
  expect_equal(liquidar(h(2))$deducciones_autonomicas$detalle$acogimiento_familiar_menores, 480)
  expect_equal(liquidar(h(6))$deducciones_autonomicas$detalle$acogimiento_familiar_menores, 1200)   # 6 x 240 = 1.440 -> 1.200
})

test_that("Cantabria: cotejo 2025 — ventana del nacimiento, límites de enfermedad y arrendamiento", {
  # nacimiento: solo los nacidos desde el 1-1-2024 -> en 2025, 0 o 1 año; uno de 2 años no
  h2a <- nuevo_hogar("v","ES-CB", list(persona("d1","declarante",34,
    trabajo=list(dinerarias=25000, cotizaciones_ss=1587)),
    persona("h1","descendiente",2)), tipo_unidad_familiar="monoparental")
  expect_null(liquidar(h2a)$deducciones_autonomicas$detalle$nacimiento_adopcion)
  # enfermedad en conjunta: límite de 700 € (10 % de 8.000 = 800 -> 700)
  hc <- nuevo_hogar("v","ES-CB", list(
    persona("d1","declarante",40, trabajo=list(dinerarias=20000, cotizaciones_ss=1270), gastos_enfermedad=8000),
    persona("d2","conyuge",40)), tipo_unidad_familiar="biparental")
  expect_equal(liquidar(hc, modo="conjunta")$deducciones_autonomicas$detalle$gastos_enfermedad, 700)
  # arrendamiento: sin límite de renta (sueldo de 40.000 €), pero el alquiler tiene que superar
  # el 10 % de la renta: 5.000 > 3.546 -> 300 €; 3.000 no lo supera -> nada
  alq <- function(pagos) nuevo_hogar("v","ES-CB", list(persona("d1","declarante",30,
    trabajo=list(dinerarias=40000, cotizaciones_ss=2540), alquiler_vivienda_pagos=pagos)))
  expect_equal(liquidar(alq(5000))$deducciones_autonomicas$detalle$arrendamiento_vivienda_habitual, 300)
  expect_null(liquidar(alq(3000))$deducciones_autonomicas$detalle$arrendamiento_vivienda_habitual)
})

# --- Pendientes cargados en modo rápido (2026-12-06): ver docs/03_casos_validacion.md ---
ded_rapido_cb <- function(campos, edad = 40, bruto = 60000, modo = "individual", municipio = NULL,
                       discapacidad = "no", hijo = NULL) {
  d <- persona("d1", "declarante", edad, discapacidad = discapacidad,
               trabajo = list(dinerarias = bruto, cotizaciones_ss = round(bruto * 0.0635, 2)))
  for (k in names(campos)) d[[k]] <- campos[[k]]
  m <- list(d)
  if (!is.null(hijo)) m <- c(m, list(hijo))
  h <- nuevo_hogar("rapido", "ES-CB", m, municipio_habitantes = municipio,
                   tipo_unidad_familiar = if (is.null(hijo)) "ninguna" else "monoparental")
  liquidar(h, modo = modo)$deducciones_autonomicas$detalle
}

test_that("Cantabria: obras de mejora, donativos, nuevas entidades y economía social (art. 2.3, 2.4, 2.6 y 2.12) [modo rápido]", {
  expect_equal(ded_rapido_cb(list(obras_mejora_vivienda_cb = 10000))$obras_mejora, 1000)
  expect_equal(ded_rapido_cb(list(donativos_fundaciones_cb = 1000))$donativos_fundaciones, 150)
  expect_equal(ded_rapido_cb(list(donativos_cantabria_coopera = 1000))$donativos_fondo_cantabria_coopera, 120)
  expect_equal(ded_rapido_cb(list(inversion_nueva_creacion = 10000))$inversion_entidades_nueva_creacion, 1000)
  expect_equal(ded_rapido_cb(list(inversion_economia_social = 10000))$economia_social, 2000)
})

# --- Cotejo de las provisionales (2026-12-07): ver docs/03_casos_validacion.md ---
test_that("Cantabria: la exención de edad del alquiler es solo con discapacidad >= 65 % (art. 2.1)", {
  alq <- function(disc) nuevo_hogar("cb_alq_disc", "ES-CB", list(persona("d1", "declarante", 50,
    discapacidad = disc, trabajo = list(dinerarias = 40000, cotizaciones_ss = 2540),
    alquiler_vivienda_pagos = 5000)))
  expect_null(liquidar(alq("33_64"))$deducciones_autonomicas$detalle$arrendamiento_vivienda_habitual)
  expect_equal(liquidar(alq("65_mas"))$deducciones_autonomicas$detalle$arrendamiento_vivienda_habitual, 300)
})

test_that("Cantabria: municipio en riesgo de despoblamiento, en conjunta un límite por contribuyente (art. 2.11.5)", {
  par <- function(e2) nuevo_hogar("cb_desp_conj", "ES-CB", list(
    persona("d1", "declarante", 30, trabajo = list(dinerarias = 40000, cotizaciones_ss = 2540)),
    persona("d2", "declarante", e2, trabajo = list(dinerarias = 40000, cotizaciones_ss = 2540))),
    tipo_unidad_familiar = "biparental", zona_despoblada = TRUE)
  ded <- function(h) liquidar(h, modo = "conjunta")$deducciones_autonomicas$detalle$residencia_municipio_despoblamiento
  expect_equal(ded(par(35)), 1000)   # los dos menores de 40: 2 × 500
  expect_equal(ded(par(45)), 500)    # solo uno cumple la edad
})

test_that("Cantabria: incremento por discapacidad >= 65 % en enfermedad (+100) y obras (+500), y arrastre de obras (arts. 2.3 y 2.7)", {
  expect_equal(ded_rapido_cb(list(gastos_enfermedad = 8000), bruto = 20000)$gastos_enfermedad, 500)
  expect_equal(ded_rapido_cb(list(gastos_enfermedad = 8000), bruto = 20000, discapacidad = "65_mas")$gastos_enfermedad, 600)
  # 15 % × (4.000 de 2025 + 4.000 pendientes de 2024) = 1.200 → 1.000; con discapacidad >= 65 %, 1.500
  ob <- list(obras_mejora_vivienda_cb = 4000, obras_mejora_pendientes_cb = 4000)
  expect_equal(ded_rapido_cb(ob)$obras_mejora, 1000)
  expect_equal(ded_rapido_cb(ob, discapacidad = "65_mas")$obras_mejora, 1200)
})

test_that("Cantabria: libros (100 %) e idiomas (15 %) con 200 € conjuntos (art. 2.13)", {
  det <- ded_rapido_cb(list(gastos_libros_texto = 150, gastos_idiomas_extraescolares_cb = 1000))
  expect_equal(det$gastos_educacion_libros, 150)
  expect_equal(det$gastos_educacion_idiomas, 50)     # 15 % × 1.000 = 150, pero quedan 50 del tope
})

test_that("Cantabria: economía social, inversión y donaciones con 3.000 € conjuntos (art. 2.12)", {
  det <- ded_rapido_cb(list(inversion_economia_social = 10000, donaciones_economia_social_actividad_cb = 4000,
                            donaciones_economia_social_fomento_cb = 1000))
  expect_equal(det$economia_social, 2000)                           # 20 % × 10.000
  expect_equal(det$economia_social_donaciones_actividad, 1000)      # 50 % × 4.000 = 2.000 → quedan 1.000
  expect_null(det$economia_social_donaciones_fomento)               # tope agotado
})

test_that("Cantabria: el 10 % de la base liquidable de los donativos se comparte con los estatales (art. 2.4)", {
  d <- persona("d1", "declarante", 40, trabajo = list(dinerarias = 60000, cotizaciones_ss = 3810))
  d$donativos <- 5000; d$donativos_fundaciones_cb <- 1000
  l <- liquidar(nuevo_hogar("cb_don", "ES-CB", list(d)))
  bl <- l$base_liquidable_general + l$base_liquidable_ahorro
  expect_equal(l$deducciones_autonomicas$detalle$donativos_fundaciones, round(0.15 * (0.10 * bl - 5000), 2))
  d$donativos <- 0
  expect_equal(liquidar(nuevo_hogar("cb_don0", "ES-CB", list(d)))$deducciones_autonomicas$detalle$donativos_fundaciones, 150)
})
