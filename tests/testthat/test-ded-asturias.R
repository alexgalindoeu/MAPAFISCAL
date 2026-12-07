# Deducciones autonómicas del Principado de Asturias (DL 2/2014). Ver docs/03_casos_validacion.md.

test_that("Asturias: familias monoparentales 500 € (base <= 45.000)", {
  h <- nuevo_hogar("v","ES-AS", list(persona("d1","declarante",40,
    trabajo=list(dinerarias=30000, cotizaciones_ss=1905)),
    persona("h1","descendiente",8)), tipo_unidad_familiar="monoparental")
  expect_equal(liquidar(h, modo="individual")$deducciones_autonomicas$detalle$familias_monoparentales, 500)

  h2 <- nuevo_hogar("v","ES-AS", list(persona("d1","declarante",40,
    trabajo=list(dinerarias=60000, cotizaciones_ss=3810)),
    persona("h1","descendiente",8)), tipo_unidad_familiar="monoparental")
  expect_null(liquidar(h2, modo="individual")$deducciones_autonomicas$detalle$familias_monoparentales)
})

test_that("Asturias: partos múltiples 1.000 € por hijo, solo si parto múltiple", {
  h <- nuevo_hogar("v","ES-AS", list(persona("d1","declarante",34,
    trabajo=list(dinerarias=25000, cotizaciones_ss=1587)),
    persona("h1","descendiente",0, nacido_en_ejercicio=TRUE),
    persona("h2","descendiente",0, nacido_en_ejercicio=TRUE)),
    tipo_unidad_familiar="monoparental", parto_multiple=TRUE)
  expect_equal(liquidar(h, modo="individual")$deducciones_autonomicas$detalle$partos_multiples, 2000)

  h2 <- nuevo_hogar("v","ES-AS", list(persona("d1","declarante",34,
    trabajo=list(dinerarias=25000, cotizaciones_ss=1587)),
    persona("h1","descendiente",0, nacido_en_ejercicio=TRUE),
    persona("h2","descendiente",0, nacido_en_ejercicio=TRUE)),
    tipo_unidad_familiar="monoparental")
  expect_null(liquidar(h2, modo="individual")$deducciones_autonomicas$detalle$partos_multiples)
})

test_that("Asturias: 0 a 3 años (15 %, límite 500 €), incompatible con la de hasta 25 años (600 €)", {
  h1 <- persona("h1","descendiente",1); h1$gastos_guarderia <- 4000
  h <- nuevo_hogar("v","ES-AS", list(persona("d1","declarante",35,
    trabajo=list(dinerarias=22000, cotizaciones_ss=1397)), h1),
    tipo_unidad_familiar="monoparental")
  # 15 % de 4.000 = 600 -> topado a 500; pero el art. 14 duodecies da 600 por el mismo hijo y
  # son incompatibles (art. 14 duodecies.5): se queda la de 600
  det <- liquidar(h)$deducciones_autonomicas$detalle
  expect_null(det$gastos_descendientes_0_3)
  expect_equal(det$cuidado_descendientes_hasta_25, 600)
})

test_that("Asturias: familia equiparada a numerosa (uno o dos ascendientes con dos hijos, art. 11.1)", {
  dos <- function(sueldo, fn = "no") nuevo_hogar("v","ES-AS", list(persona("d1","declarante",40,
    trabajo=list(dinerarias=sueldo, cotizaciones_ss=round(sueldo*0.0635))),
    persona("h1","descendiente",8), persona("h2","descendiente",12)),
    tipo_unidad_familiar="monoparental", familia_numerosa=fn)
  expect_equal(liquidar(dos(30000))$deducciones_autonomicas$detalle$familia_numerosa_equiparada, 1000)
  expect_null(liquidar(dos(60000))$deducciones_autonomicas$detalle$familia_numerosa_equiparada)   # base > 35.000
  # con título de familia numerosa general: 1.000 € una sola vez (mismo grupo)
  d <- liquidar(dos(30000, "general"))$deducciones_autonomicas$detalle
  expect_equal(d$familia_numerosa_general, 1000)
  expect_null(d$familia_numerosa_equiparada)
})

test_that("Asturias: nacimiento del 2.º hijo en concejo en riesgo de despoblamiento, con límite de renta", {
  h <- function(sueldo) nuevo_hogar("v","ES-AS", list(persona("d1","declarante",34,
    trabajo=list(dinerarias=sueldo, cotizaciones_ss=round(sueldo*0.0635))),
    persona("h1","descendiente",4), persona("h2","descendiente",0, nacido_en_ejercicio=TRUE)),
    tipo_unidad_familiar="monoparental", zona_despoblada=TRUE)
  expect_equal(liquidar(h(30000))$deducciones_autonomicas$detalle$nacimiento_concejos_despoblamiento, 300)
  expect_null(liquidar(h(55000))$deducciones_autonomicas$detalle$nacimiento_concejos_despoblamiento)   # base > 45.000 (conjunta) y > 35.000
})

test_that("Asturias: cuidado de descendientes de hasta 25 años (600 € por descendiente)", {
  h <- nuevo_hogar("v","ES-AS", list(persona("d1","declarante",50,
    trabajo=list(dinerarias=30000, cotizaciones_ss=1905)),
    persona("h1","descendiente",10), persona("h2","descendiente",20),
    persona("h3","descendiente",26)),   # 26 -> fuera
    tipo_unidad_familiar="monoparental")
  expect_equal(liquidar(h, modo="individual")$deducciones_autonomicas$detalle$cuidado_descendientes_hasta_25, 1200)
})

test_that("Asturias: emancipación de jóvenes de hasta 35 años (100 %, límite 1.000 €)", {
  d1 <- persona("d1","declarante",30, trabajo=list(dinerarias=28000, cotizaciones_ss=1778))
  d1$gastos_emancipacion <- 3000
  h <- nuevo_hogar("v","ES-AS", list(d1))
  expect_equal(liquidar(h)$deducciones_autonomicas$detalle$emancipacion_jovenes_35, 1000)

  # 40 años -> no aplica
  d2 <- persona("d1","declarante",40, trabajo=list(dinerarias=28000, cotizaciones_ss=1778))
  d2$gastos_emancipacion <- 3000
  expect_null(liquidar(nuevo_hogar("v","ES-AS", list(d2)))$deducciones_autonomicas$detalle$emancipacion_jovenes_35)
})

test_that("Asturias: arrendamiento — 30 %/1.500 hasta 35 años, 10 %/500 a partir de 36", {
  joven <- nuevo_hogar("v","ES-AS", list(persona("d1","declarante",30,
    trabajo=list(dinerarias=30000, cotizaciones_ss=1905), alquiler_vivienda_pagos=6000)))
  dj <- liquidar(joven)$deducciones_autonomicas$detalle
  expect_equal(dj$arrendamiento_vivienda_habitual_joven, 1500)      # 30 % de 6.000 = 1.800 -> 1.500
  expect_null(dj$arrendamiento_vivienda_habitual_general)

  mayor <- nuevo_hogar("v","ES-AS", list(persona("d1","declarante",45,
    trabajo=list(dinerarias=30000, cotizaciones_ss=1905), alquiler_vivienda_pagos=6000)))
  dm <- liquidar(mayor)$deducciones_autonomicas$detalle
  expect_equal(dm$arrendamiento_vivienda_habitual_general, 500)     # 10 % de 6.000 = 600 -> 500
  expect_null(dm$arrendamiento_vivienda_habitual_joven)
  # 36 años: el año en que se cumplen 36 todavía va al 30 % (Manual); familia numerosa, al 30 %
  d36 <- liquidar(nuevo_hogar("v","ES-AS", list(persona("d1","declarante",36,
    trabajo=list(dinerarias=30000, cotizaciones_ss=1905), alquiler_vivienda_pagos=6000))))$deducciones_autonomicas$detalle
  expect_equal(d36$arrendamiento_vivienda_habitual_joven, 1500)
  fn <- liquidar(nuevo_hogar("v","ES-AS", list(persona("d1","declarante",45,
    trabajo=list(dinerarias=30000, cotizaciones_ss=1905), alquiler_vivienda_pagos=4000),
    persona("h1","descendiente",5), persona("h2","descendiente",7), persona("h3","descendiente",9)),
    tipo_unidad_familiar="monoparental", familia_numerosa="general"))$deducciones_autonomicas$detalle
  expect_equal(fn$arrendamiento_vivienda_habitual_familia_numerosa %||% fn$arrendamiento_vivienda_habitual_monoparental, 1200)  # 30 % de 4.000
  expect_null(fn$arrendamiento_vivienda_habitual_general)
})

test_that("Asturias: adopción internacional 1.500 € y acogimiento de menores 500 € (arts. 9 y 13)", {
  h <- nuevo_hogar("v","ES-AS", list(
    persona("d1","declarante",41, trabajo=list(dinerarias=40000, cotizaciones_ss=2540)),
    persona("d2","conyuge",40, trabajo=list(dinerarias=30000, cotizaciones_ss=1905)),
    persona("h1","descendiente",3, adopcion_internacional=TRUE, nacido_en_ejercicio=TRUE),
    persona("h2","descendiente",9, acogimiento_familiar=TRUE)), tipo_unidad_familiar="biparental")
  d <- liquidar(h, modo="individual")$deducciones_autonomicas$detalle
  expect_equal(d$adopcion_internacional, 750)          # 1.500 / 2
  expect_equal(d$acogimiento_familiar_menores, 250)    # 500 / 2
  d2 <- liquidar(h, modo="conjunta")$deducciones_autonomicas$detalle
  expect_equal(d2$adopcion_internacional, 1500); expect_equal(d2$acogimiento_familiar_menores, 500)
})

test_that("Asturias: acogimiento no remunerado de mayores de 65 años, 500 € con límite de base (art. 3)", {
  h <- function(s) nuevo_hogar("v","ES-AS", list(persona("d1","declarante",55,
    trabajo=list(dinerarias=s, cotizaciones_ss=round(s * 0.0635)), personas_acogidas_mayores_65 = 1)))
  expect_equal(liquidar(h(25000))$deducciones_autonomicas$detalle$acogimiento_no_remunerado_mayores_65, 500)
  expect_null(liquidar(h(32000))$deducciones_autonomicas$detalle$acogimiento_no_remunerado_mayores_65)   # base > 26.000
  # el campo de Madrid, CLM y Murcia (mayores o con discapacidad) no cuenta en Asturias
  h2 <- nuevo_hogar("v","ES-AS", list(persona("d1","declarante",55,
    trabajo=list(dinerarias=25000, cotizaciones_ss=1588), personas_acogidas_mayores = 1)))
  expect_null(liquidar(h2)$deducciones_autonomicas$detalle$acogimiento_no_remunerado_mayores_65)
})

# --- Deducciones de vivienda compartidas (2026-12-06), ver docs/03_casos_validacion.md ---
pv <- function(id, rol, edad, b, cot, ...) { p <- persona(id, rol, edad, trabajo = list(dinerarias = b, cotizaciones_ss = cot))
  x <- list(...); for (k in names(x)) p[[k]] <- x[[k]]; p }

test_that("Asturias: vivienda habitual protegida (art. 6): 5.000 € el año de la compra, 1.000 € después", {
  mk <- function(compra) nuevo_hogar("v", "ES-AS", list(pv("d1", "declarante", 40, 30000, 1905,
    pagos_adquisicion_vivienda_habitual = 7000, vivienda_protegida = TRUE, compra_vivienda_en_ejercicio = compra)))
  d <- liquidar(mk(TRUE), modo = "individual")$deducciones_autonomicas$detalle
  expect_equal(d$inversion_vivienda_protegida, 5000)
  expect_null(d$inversion_vivienda_protegida_ejercicios_siguientes)
  expect_equal(liquidar(mk(FALSE), modo = "individual")$deducciones_autonomicas$detalle$inversion_vivienda_protegida_ejercicios_siguientes, 1000)
})

# --- Pendientes cargados en modo rápido (2026-12-06): ver docs/03_casos_validacion.md ---
ded_rapido_as <- function(campos, edad = 40, bruto = 60000, modo = "individual", municipio = NULL,
                       discapacidad = "no", hijo = NULL) {
  d <- persona("d1", "declarante", edad, discapacidad = discapacidad,
               trabajo = list(dinerarias = bruto, cotizaciones_ss = round(bruto * 0.0635, 2)))
  for (k in names(campos)) d[[k]] <- campos[[k]]
  m <- list(d)
  if (!is.null(hijo)) m <- c(m, list(hijo))
  h <- nuevo_hogar("rapido", "ES-AS", m, municipio_habitantes = municipio,
                   tipo_unidad_familiar = if (is.null(hijo)) "ninguna" else "monoparental")
  liquidar(h, modo = modo)$deducciones_autonomicas$detalle
}

test_that("Asturias: certificación forestal, vehículo eléctrico, nuevas entidades (arts. 14, 14 undecies y 14 octodecies) [modo rápido]", {
  expect_equal(ded_rapido_as(list(gastos_certificacion_forestal = 5000))$certificacion_forestal_sostenible, 1000)
  expect_equal(ded_rapido_as(list(adquisicion_vehiculo_electrico = 20000))$vehiculos_electricos, 3000)
  expect_equal(ded_rapido_as(list(adquisicion_vehiculo_electrico = 60000))$vehiculos_electricos, 7500)
  expect_equal(ded_rapido_as(list(inversion_nueva_creacion = 10000))$inversion_entidades_nueva_creacion, 3000)
})

test_that("Asturias: gastos vitales de jóvenes por tramos de edad y celíaca (arts. 14 sexdecies y 14 novodecies) [modo rápido]", {
  expect_equal(ded_rapido_as(list(gastos_vitales_joven = 3000), edad = 24, bruto = 25000)$gastos_vitales_hasta_25, 2000)
  expect_equal(ded_rapido_as(list(gastos_vitales_joven = 3000), edad = 28, bruto = 25000)$gastos_vitales_26_30, 1500)
  expect_equal(ded_rapido_as(list(gastos_vitales_joven = 500), edad = 33, bruto = 25000)$gastos_vitales_31_35, 500)
  expect_null(ded_rapido_as(list(gastos_vitales_joven = 3000), edad = 40, bruto = 25000)$gastos_vitales_31_35)
  expect_null(ded_rapido_as(list(gastos_vitales_joven = 3000), edad = 24, bruto = 40000)$gastos_vitales_hasta_25)
  expect_equal(ded_rapido_as(list(enfermedad_celiaca = TRUE), bruto = 30000)$enfermedad_celiaca, 100)
  expect_null(ded_rapido_as(list(enfermedad_celiaca = TRUE), bruto = 60000)$enfermedad_celiaca)
})
