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

# --- Cotejo de las provisionales de Asturias (2026-12-09), ver docs/03_casos_validacion.md ---
test_that("Asturias: monoparental — solo cuentan hijos menores o mayores con discapacidad con rentas <= 8.000 € (art. 12.2)", {
  mono <- function(hijo, alquiler = 0) {
    d1 <- persona("d1","declarante",45, trabajo=list(dinerarias=30000, cotizaciones_ss=1905))
    d1$alquiler_vivienda_pagos <- alquiler
    nuevo_hogar("v","ES-AS", list(d1, hijo), tipo_unidad_familiar="monoparental")
  }
  det <- function(h) liquidar(h, modo="individual")$deducciones_autonomicas$detalle
  expect_equal(det(mono(persona("h1","descendiente",10)))$familias_monoparentales, 500)
  # hijo mayor de edad sin discapacidad: no da derecho (aunque conviva)
  expect_null(det(mono(persona("h1","descendiente",22)))$familias_monoparentales)
  # mayor de edad con discapacidad y rentas <= 8.000: sí
  expect_equal(det(mono(persona("h1","descendiente",22, discapacidad="33_64", rentas_propias=5000)))$familias_monoparentales, 500)
  # menor con rentas propias superiores a 8.000: no (art. 12.2.a)
  expect_null(det(mono(persona("h1","descendiente",10, rentas_propias=9000)))$familias_monoparentales)
  # el alquiler al 30 % de familia monoparental (art. 7.6) usa el mismo criterio
  expect_equal(det(mono(persona("h1","descendiente",10), 4000))$arrendamiento_vivienda_habitual_monoparental, 1200)
  expect_null(det(mono(persona("h1","descendiente",22), 4000))$arrendamiento_vivienda_habitual_monoparental)
})

test_that("Asturias: gastos de 0 a 3 años en concejos en riesgo de despoblamiento — 30 %, 1.000 € y base <= 35.000 / 45.000 (art. 14 bis.2 y 3)", {
  mk <- function(sueldo, despoblada) {
    h1 <- persona("h1","descendiente",1); h1$gastos_guarderia <- 4000
    nuevo_hogar("v","ES-AS", list(persona("d1","declarante",35,
      trabajo=list(dinerarias=sueldo, cotizaciones_ss=round(sueldo*0.0635))), h1),
      tipo_unidad_familiar="monoparental", zona_despoblada=despoblada)
  }
  det <- function(h) liquidar(h, modo="individual")$deducciones_autonomicas$detalle
  # 30 % de 4.000 = 1.200 -> 1.000; gana a los 600 € del art. 14 duodecies (incompatibles)
  d <- det(mk(22000, TRUE))
  expect_equal(d$gastos_descendientes_0_3_concejos_despoblamiento, 1000)
  expect_null(d[["gastos_descendientes_0_3"]]); expect_null(d$cuidado_descendientes_hasta_25)
  # fuera de esos concejos: la general (500) cede ante los 600 del art. 14 duodecies
  d2 <- det(mk(22000, FALSE))
  expect_null(d2$gastos_descendientes_0_3_concejos_despoblamiento); expect_equal(d2$cuidado_descendientes_hasta_25, 600)
  # base 31.714 (> 26.000 de la general, <= 35.000 de concejos): 1.000 en concejos
  expect_equal(det(mk(36000, TRUE))$gastos_descendientes_0_3_concejos_despoblamiento, 1000)
  # base 35.460 > 35.000: ninguna de las dos
  d4 <- det(mk(40000, TRUE))
  expect_null(d4$gastos_descendientes_0_3_concejos_despoblamiento); expect_null(d4$cuidado_descendientes_hasta_25)
})

test_that("Asturias: gastos vitales de jóvenes — tramos por la edad a 31-12 (con dos tramos en el año vale el mayor) y límite por cónyuge en conjunta", {
  imp <- function(edad, gasto = 3000) {
    d <- ded_rapido_as(list(gastos_vitales_joven = gasto), edad = edad, bruto = 25000)
    c(d$gastos_vitales_hasta_25 %||% 0, d$gastos_vitales_26_30 %||% 0, d$gastos_vitales_31_35 %||% 0)
  }
  expect_equal(imp(25), c(2000, 0, 0))
  expect_equal(imp(26), c(2000, 0, 0))   # cumple 26 en el año: tuvo 25 y 26 -> el límite mayor
  expect_equal(imp(27), c(0, 1500, 0))
  expect_equal(imp(31), c(0, 1500, 0))   # cumple 31 en el año: tuvo 30 y 31 -> 1.500
  expect_equal(imp(32), c(0, 0, 1000))
  expect_equal(imp(35), c(0, 0, 1000))
  expect_equal(imp(36), c(0, 0, 1000))   # cumple 36 en el año: tuvo 35 hasta el cumpleaños (el gasto que se indica es el hecho a esa edad)
  expect_equal(imp(37), c(0, 0, 0))
  # conjunta, dos cónyuges de 24 y 25 años con 2.500 y 1.800 € de gastos: el límite de 2.000 vale para cada uno
  d1 <- persona("d1","declarante",24, trabajo=list(dinerarias=12000, cotizaciones_ss=762)); d1$gastos_vitales_joven <- 2500
  d2 <- persona("d2","conyuge",25, trabajo=list(dinerarias=12000, cotizaciones_ss=762)); d2$gastos_vitales_joven <- 1800
  h <- nuevo_hogar("v","ES-AS", list(d1, d2), tipo_unidad_familiar="biparental")
  expect_equal(liquidar(h, modo="conjunta")$deducciones_autonomicas$detalle$gastos_vitales_hasta_25, 3800)   # 2.000 + 1.800
  expect_equal(liquidar(h, modo="individual")$deducciones_autonomicas$detalle$gastos_vitales_hasta_25, 2000)
})

test_that("Asturias: enfermedad celíaca — uno mismo sin prorrateo, el cónyuge solo en conjunta, hijos a partes iguales (art. 14 novodecies)", {
  mk <- function(f1, f2, fh) {
    d1 <- persona("d1","declarante",40, trabajo=list(dinerarias=25000, cotizaciones_ss=1587)); d1$enfermedad_celiaca <- f1
    d2 <- persona("d2","declarante",40, trabajo=list(dinerarias=25000, cotizaciones_ss=1587)); d2$enfermedad_celiaca <- f2
    h <- persona("h1","descendiente",8); h$enfermedad_celiaca <- fh
    nuevo_hogar("v","ES-AS", list(d1, d2, h), tipo_unidad_familiar="biparental")
  }
  ind <- function(...) liquidar(mk(...), modo="individual")$deducciones_autonomicas$detalle$enfermedad_celiaca %||% 0
  conj <- function(...) liquidar(mk(...), modo="conjunta")$deducciones_autonomicas$detalle$enfermedad_celiaca %||% 0
  expect_equal(ind(TRUE, FALSE, FALSE), 100)    # el declarante celíaco: 100 enteros
  expect_equal(ind(FALSE, TRUE, FALSE), 0)      # el cónyuge no es del núcleo en individual
  expect_equal(ind(FALSE, FALSE, TRUE), 50)     # el hijo, a partes iguales
  expect_equal(ind(TRUE, TRUE, TRUE), 150)
  expect_equal(conj(FALSE, TRUE, FALSE), 100)   # en conjunta sí cuenta el cónyuge
  expect_equal(conj(FALSE, FALSE, TRUE), 100)
  expect_equal(conj(TRUE, TRUE, TRUE), 300)
  # límite de base: 35.000 en individual / 45.000 en conjunta (suma de bases imponibles)
  d1 <- persona("d1","declarante",40, trabajo=list(dinerarias=45000, cotizaciones_ss=2857)); d1$enfermedad_celiaca <- TRUE
  expect_null(liquidar(nuevo_hogar("v","ES-AS", list(d1)))$deducciones_autonomicas$detalle$enfermedad_celiaca)
})

# --- Asturias al 100 % (2026-12-09), ver docs/03_casos_validacion.md ---
test_that("Asturias: gastos vitales — en conjunta, cónyuges de tramos distintos suman cada uno su límite (art. 14 sexdecies)", {
  d1 <- persona("d1","declarante",24, trabajo=list(dinerarias=12000, cotizaciones_ss=762)); d1$gastos_vitales_joven <- 2500
  d2 <- persona("d2","conyuge",30, trabajo=list(dinerarias=12000, cotizaciones_ss=762)); d2$gastos_vitales_joven <- 3000
  h <- nuevo_hogar("v","ES-AS", list(d1, d2), tipo_unidad_familiar="biparental")
  d <- liquidar(h, modo="conjunta")$deducciones_autonomicas$detalle
  expect_equal(d$gastos_vitales_hasta_25, 2000); expect_equal(d$gastos_vitales_26_30, 1500)   # 2.000 + 1.500
  di <- liquidar(h, modo="individual")$deducciones_autonomicas$detalle
  expect_equal(di$gastos_vitales_hasta_25, 2000)    # cada uno en lo suyo; el de 30 años en su declaración
})

test_that("Asturias: gastos de 0 a 3 años — meses del año en que cumple 3, ayudas del Principado e incompatibilidad hijo a hijo (art. 14 bis.4, 5 y 7)", {
  mk <- function(hijos, despoblada = TRUE, sueldo = 22000) nuevo_hogar("v","ES-AS", c(list(persona("d1","declarante",35,
    trabajo=list(dinerarias=sueldo, cotizaciones_ss=round(sueldo*0.0635)))), hijos),
    tipo_unidad_familiar="monoparental", zona_despoblada=despoblada)
  hijo <- function(id, edad, gasto = 0, mes = 0, ayuda = 0) { h <- persona(id,"descendiente",edad)
    h$gastos_guarderia <- gasto; h$mes_nacimiento <- mes; h$ayudas_principado_guarderia <- ayuda; h }
  det <- function(h) liquidar(h, modo="individual")$deducciones_autonomicas$detalle
  # hijo de 2 años, 4.000 €: 30 % = 1.200 -> 1.000; menos 300 de ayudas = 700 (> 600 del art. 14 duodecies)
  d <- det(mk(list(hijo("h1", 2, 4000, ayuda = 300))))
  expect_equal(d$gastos_descendientes_0_3_concejos_despoblamiento, 700); expect_null(d$cuidado_descendientes_hasta_25)
  # con 900 de ayudas: 100 < 600 -> la de hasta 25 años
  d <- det(mk(list(hijo("h1", 2, 4000, ayuda = 900))))
  expect_null(d$gastos_descendientes_0_3_concejos_despoblamiento); expect_equal(d$cuidado_descendientes_hasta_25, 600)
  # hijo que cumple 3 en septiembre (9 meses): 1.000 x 9/12 = 750 (> 600)
  expect_equal(det(mk(list(hijo("h1", 3, 4000, mes = 9))))$gastos_descendientes_0_3_concejos_despoblamiento, 750)
  # cumple 3 en marzo: 1.000 x 3/12 = 250 < 600 -> 600 del art. 14 duodecies
  d <- det(mk(list(hijo("h1", 3, 4000, mes = 3))))
  expect_null(d$gastos_descendientes_0_3_concejos_despoblamiento); expect_equal(d$cuidado_descendientes_hasta_25, 600)
  # sin informar el mes de nacimiento, con 3 años no hay deducción de guardería (como hasta ahora)
  expect_null(det(mk(list(hijo("h1", 3, 4000))))$gastos_descendientes_0_3_concejos_despoblamiento)
  # hijo a hijo: el de 2 años (1.000) y el de 10 (600 del art. 14 duodecies) -> 1.600, no 1.200 por totales
  d <- det(mk(list(hijo("h1", 2, 4000), hijo("h2", 10))))
  expect_equal(d$gastos_descendientes_0_3_concejos_despoblamiento, 1000); expect_equal(d$cuidado_descendientes_hasta_25, 600)
  # fuera de esos concejos: 15 % x 4.000 = 600 -> 500, que no supera los 600 del art. 14 duodecies
  d <- det(mk(list(hijo("h1", 2, 4000), hijo("h2", 10)), despoblada = FALSE))
  expect_null(d[["gastos_descendientes_0_3"]]); expect_equal(d$cuidado_descendientes_hasta_25, 1200)
})

test_that("Asturias: monoparental — custodia compartida, internados, convivencia con otros descendientes, otra persona y anualidades exentas (art. 12)", {
  mono <- function(hijos, sueldo = 30000, ...) { d1 <- persona("d1","declarante",45,
      trabajo=list(dinerarias=sueldo, cotizaciones_ss=round(sueldo*0.0635)), ...)
    nuevo_hogar("v","ES-AS", c(list(d1), hijos), tipo_unidad_familiar="monoparental") }
  det <- function(h) liquidar(h, modo="individual")$deducciones_autonomicas$detalle
  mono_ <- function(h) det(h)$familias_monoparentales
  expect_equal(mono_(mono(list(persona("h1","descendiente",10)))), 500)
  # custodia compartida (no convive al menos 6 meses con el contribuyente): no aplica (12.6)
  expect_null(mono_(mono(list(persona("h1","descendiente",10, convivencia_meses=0)))))
  # internado en un centro especializado sin convivir y a cargo: sí (12.2.c)
  expect_equal(mono_(mono(list(persona("h1","descendiente",10, convivencia_meses=0, internado_centro=TRUE)))), 500)
  # convivir con un hijo mayor sin derecho: se conserva si sus rentas son <= 8.000 € y se pierde si no (12.4)
  expect_equal(mono_(mono(list(persona("h1","descendiente",10), persona("h2","descendiente",22, rentas_propias=5000)))), 500)
  expect_null(mono_(mono(list(persona("h1","descendiente",10), persona("h2","descendiente",22, rentas_propias=9000)))))
  # pero un hijo internado con rentas > 8.000 € no convive: no rompe nada
  expect_equal(mono_(mono(list(persona("h1","descendiente",10), persona("h2","descendiente",22, rentas_propias=9000, convivencia_meses=0, internado_centro=TRUE)))), 500)
  # convivir con otra persona ajena a los descendientes (12.1)
  expect_null(mono_(mono(list(persona("h1","descendiente",10)), convive_otra_persona=TRUE)))
  # base imponible 26.095 + anualidades por alimentos exentas: 18.000 -> 44.095 (sí); 20.000 -> 46.095 (no) (12.5)
  expect_equal(mono_(mono(list(persona("h1","descendiente",10)), anualidades_alimentos_exentas=18000)), 500)
  expect_null(mono_(mono(list(persona("h1","descendiente",10)), anualidades_alimentos_exentas=20000)))
  # el alquiler al 30 % (art. 7.6) exige los mismos requisitos del art. 12
  al <- function(h) det(h)$arrendamiento_vivienda_habitual_monoparental
  expect_equal(al(mono(list(persona("h1","descendiente",10)), alquiler_vivienda_pagos=4000)), 1200)
  expect_null(al(mono(list(persona("h1","descendiente",10, convivencia_meses=0)), alquiler_vivienda_pagos=4000)))
  expect_null(al(mono(list(persona("h1","descendiente",10)), alquiler_vivienda_pagos=4000, anualidades_alimentos_exentas=20000)))
})
