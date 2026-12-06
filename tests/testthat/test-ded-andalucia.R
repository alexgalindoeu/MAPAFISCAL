# Deducciones autonómicas de Andalucía (Ley 5/2021). Ver docs/03_casos_validacion.md.

test_that("Andalucía: familia monoparental 100 € + 100 € por ascendiente > 75", {
  h <- nuevo_hogar("v","ES-AN", list(
    persona("d1","declarante",44, trabajo=list(dinerarias=30000, cotizaciones_ss=1905)),
    persona("h1","descendiente",9),
    persona("a1","ascendiente",80, rentas_propias=0)),
    tipo_unidad_familiar="monoparental")
  d <- liquidar(h, modo="individual")$deducciones_autonomicas$detalle
  expect_equal(d$familia_monoparental, 100)
  expect_equal(d$familia_monoparental_ascendientes_75, 100)

  # sin ascendiente -> solo la base
  h2 <- nuevo_hogar("v","ES-AN", list(
    persona("d1","declarante",44, trabajo=list(dinerarias=30000, cotizaciones_ss=1905)),
    persona("h1","descendiente",9)), tipo_unidad_familiar="monoparental")
  d2 <- liquidar(h2, modo="individual")$deducciones_autonomicas$detalle
  expect_equal(d2$familia_monoparental, 100)
  expect_null(d2$familia_monoparental_ascendientes_75)
})

test_that("Andalucía: el incremento por ascendiente exige el mínimo por ascendientes de 75 años o más (art. 13.2)", {
  con_asc <- function(a) nuevo_hogar("v","ES-AN", list(
    persona("d1","declarante",44, trabajo=list(dinerarias=30000, cotizaciones_ss=1905)),
    persona("h1","descendiente",9), a), tipo_unidad_familiar="monoparental")
  inc <- function(a) liquidar(con_asc(a), modo="individual")$deducciones_autonomicas$detalle$familia_monoparental_ascendientes_75
  # 75 años cumplidos: criterio de la AEAT («igual o superior a 75») -> incremento
  expect_equal(inc(persona("a1","ascendiente",75)), 100)
  expect_null(inc(persona("a1","ascendiente",74)))
  # 70 años con discapacidad >= 65 %: genera mínimo por ascendientes, pero no el de > 75
  expect_null(inc(persona("a1","ascendiente",70, discapacidad="65_mas")))
  # 80 años con rentas > 8.000 €: no genera el mínimo por ascendientes
  expect_null(inc(persona("a1","ascendiente",80, rentas_propias=9000)))
  # dos ascendientes de 78 y 82 -> 2 x 100
  h2 <- nuevo_hogar("v","ES-AN", list(
    persona("d1","declarante",50, trabajo=list(dinerarias=30000, cotizaciones_ss=1905)),
    persona("h1","descendiente",15), persona("a1","ascendiente",78), persona("a2","ascendiente",82)),
    tipo_unidad_familiar="monoparental")
  expect_equal(liquidar(h2, modo="individual")$deducciones_autonomicas$detalle$familia_monoparental_ascendientes_75, 200)
})

test_that("Andalucía: gastos educativos de idiomas/informática 15 %, límite 150 €/descendiente", {
  h1 <- persona("h1","descendiente",10); h1$gastos_idiomas_informatica <- 1500
  h2 <- persona("h2","descendiente",13); h2$gastos_idiomas_informatica <- 400
  h <- nuevo_hogar("v","ES-AN", list(persona("d1","declarante",42,
    trabajo=list(dinerarias=35000, cotizaciones_ss=2223)), h1, h2),
    tipo_unidad_familiar="monoparental")
  # 15% de 1500 = 225 -> 150 ; 15% de 400 = 60 -> total 210
  expect_equal(liquidar(h)$deducciones_autonomicas$detalle$gastos_educativos_idiomas_informatica, 210)

  # base > 80.000 en individual -> no aplica
  h3 <- persona("h3","descendiente",10); h3$gastos_idiomas_informatica <- 1000
  hbig <- nuevo_hogar("v","ES-AN", list(persona("d1","declarante",42,
    trabajo=list(dinerarias=120000, cotizaciones_ss=7620)), h3),
    tipo_unidad_familiar="monoparental")
  expect_null(liquidar(hbig, modo="individual")$deducciones_autonomicas$detalle$gastos_educativos_idiomas_informatica)
})

test_that("Andalucía: ayuda doméstica 20 % cuotas SS empleada hogar, límite 500 €", {
  d1 <- persona("d1","declarante",40, trabajo=list(dinerarias=40000, cotizaciones_ss=2540))
  d1$cuotas_ss_empleada_hogar <- 3200
  h <- nuevo_hogar("v","ES-AN", list(d1, persona("h1","descendiente",6)),
                   tipo_unidad_familiar="monoparental")
  # 20% de 3200 = 640 -> topado a 500
  expect_equal(liquidar(h)$deducciones_autonomicas$detalle$ayuda_domestica, 500)

  # sin descendientes -> no aplica
  d2 <- persona("d1","declarante",40, trabajo=list(dinerarias=40000, cotizaciones_ss=2540))
  d2$cuotas_ss_empleada_hogar <- 3200
  expect_null(liquidar(nuevo_hogar("v","ES-AN", list(d2)))$deducciones_autonomicas$detalle$ayuda_domestica)
})

test_that("Andalucía: ayuda doméstica, supuestos del art. 19.1 a) y b)", {
  ded <- function(h, modo = "conjunta") liquidar(h, modo = modo)$deducciones_autonomicas$detalle
  titular <- function(edad, ...) { d <- persona("d1","declarante",edad, ...); d$cuotas_ss_empleada_hogar <- 1800; d }
  # a) matrimonio con un hijo en el que solo trabaja uno -> no aplica
  h_a <- nuevo_hogar("v","ES-AN", list(
    titular(40, trabajo=list(dinerarias=40000, cotizaciones_ss=2540)),
    persona("d2","conyuge",38), persona("h1","descendiente",4)), tipo_unidad_familiar="biparental")
  expect_null(ded(h_a)[["ayuda_domestica"]])
  # a) los dos trabajan -> 20 % de 1.800 = 360
  h_a2 <- nuevo_hogar("v","ES-AN", list(
    titular(40, trabajo=list(dinerarias=40000, cotizaciones_ss=2540)),
    persona("d2","conyuge",38, trabajo=list(dinerarias=18000, cotizaciones_ss=1143)),
    persona("h1","descendiente",4)), tipo_unidad_familiar="biparental")
  expect_equal(ded(h_a2)[["ayuda_domestica"]], 360)
  # b) titular de 76 años, sin hijos ni rendimientos del trabajo -> 360
  h_b <- nuevo_hogar("v","ES-AN", list(titular(76, capital_mobiliario=list(intereses=20000))))
  d_b <- ded(h_b, "individual")
  expect_equal(d_b[["ayuda_domestica_mayores_75"]], 360)
  expect_null(d_b[["ayuda_domestica"]])
  # a) y b) a la vez -> una sola deducción (variantes del mismo grupo)
  h_ab <- nuevo_hogar("v","ES-AN", list(
    titular(76, trabajo=list(dinerarias=30000, cotizaciones_ss=1905)), persona("h1","descendiente",16)),
    tipo_unidad_familiar="monoparental")
  d_ab <- ded(h_ab, "individual")
  expect_equal(sum(unlist(d_ab[c("ayuda_domestica","ayuda_domestica_mayores_75")])), 360)
})

test_that("Andalucía: familia numerosa solo con base <= 25.000 / 30.000 (art. 14.3)", {
  fn <- function(sueldo) nuevo_hogar("v","ES-AN", list(
    persona("d1","declarante",45, trabajo=list(dinerarias=sueldo, cotizaciones_ss=round(sueldo*0.0635))),
    persona("d2","conyuge",43),
    persona("h1","descendiente",5), persona("h2","descendiente",8), persona("h3","descendiente",11)),
    tipo_unidad_familiar="biparental", familia_numerosa="general")
  # 28.000 € de trabajo: base conjunta 20.822 <= 30.000 -> 200 €
  expect_equal(liquidar(fn(28000), modo="conjunta")$deducciones_autonomicas$detalle$familia_numerosa_general, 200)
  # 45.000 € de trabajo: base conjunta 36.742 > 30.000 -> no aplica
  expect_null(liquidar(fn(45000), modo="conjunta")$deducciones_autonomicas$detalle$familia_numerosa_general)
})

test_that("Andalucía: fomento del ejercicio físico 15 %, límite 100 €", {
  d1 <- persona("d1","declarante",35, trabajo=list(dinerarias=28000, cotizaciones_ss=1778))
  d1$gastos_deporte <- 900
  h <- nuevo_hogar("v","ES-AN", list(d1))
  # 15% de 900 = 135 -> topado a 100
  expect_equal(liquidar(h)$deducciones_autonomicas$detalle$ejercicio_fisico_deporte, 100)

  # sin límite de renta (art. 22 bis; el art. 60 solo regula la justificación): 15 % de 400 = 60
  d2 <- persona("d1","declarante",45, trabajo=list(dinerarias=150000, cotizaciones_ss=5500))
  d2$gastos_deporte <- 400
  expect_equal(liquidar(nuevo_hogar("v","ES-AN", list(d2)))$deducciones_autonomicas$detalle$ejercicio_fisico_deporte, 60)
})

test_that("Andalucía: nacimiento con 400 € en municipio despoblado (sustituye, no suma, el general)", {
  h <- nuevo_hogar("v","ES-AN", list(
    persona("d1","declarante",34, trabajo=list(dinerarias=28000, cotizaciones_ss=1778)),
    persona("h1","descendiente",0, nacido_en_ejercicio=TRUE)),
    tipo_unidad_familiar="monoparental", municipio_habitantes=2500, zona_despoblada=TRUE)
  d <- liquidar(h, modo="individual")$deducciones_autonomicas$detalle
  expect_equal(d$nacimiento_adopcion_despoblacion, 400)
  expect_null(d[["nacimiento_adopcion"]])

  # sin zona despoblada -> el general, 200 €
  h2 <- nuevo_hogar("v","ES-AN", list(
    persona("d1","declarante",34, trabajo=list(dinerarias=28000, cotizaciones_ss=1778)),
    persona("h1","descendiente",0, nacido_en_ejercicio=TRUE)), tipo_unidad_familiar="monoparental")
  d2 <- liquidar(h2, modo="individual")$deducciones_autonomicas$detalle
  expect_equal(d2$nacimiento_adopcion, 200)
  expect_null(d2[["nacimiento_adopcion_despoblacion"]])
})

test_that("Andalucía: parto múltiple, el incremento de 200 € es por cada hijo (art. 11.3)", {
  # gemelos, municipio normal: (200 + 200) x 2 = 800
  h <- nuevo_hogar("v","ES-AN", list(
    persona("d1","declarante",34, trabajo=list(dinerarias=30000, cotizaciones_ss=1905)),
    persona("h1","descendiente",0, nacido_en_ejercicio=TRUE),
    persona("h2","descendiente",0, nacido_en_ejercicio=TRUE)),
    tipo_unidad_familiar="monoparental", parto_multiple=TRUE)
  expect_equal(liquidar(h, modo="individual")$deducciones_autonomicas$detalle$nacimiento_adopcion, 800)

  # trillizos en municipio despoblado: (400 + 200) x 3 = 1.800
  h2 <- nuevo_hogar("v","ES-AN", list(
    persona("d1","declarante",34, trabajo=list(dinerarias=30000, cotizaciones_ss=1905)),
    persona("h1","descendiente",0, nacido_en_ejercicio=TRUE),
    persona("h2","descendiente",0, nacido_en_ejercicio=TRUE),
    persona("h3","descendiente",0, nacido_en_ejercicio=TRUE)),
    tipo_unidad_familiar="monoparental", parto_multiple=TRUE, municipio_habitantes=2000, zona_despoblada=TRUE)
  expect_equal(liquidar(h2, modo="individual")$deducciones_autonomicas$detalle$nacimiento_adopcion_despoblacion, 1800)
})

test_that("Andalucía: alquiler con discapacidad, límite 1.500 € en vez de 1.200 € (art. 10.2)", {
  h <- persona("d1","declarante",30, discapacidad="33_64",
               trabajo=list(dinerarias=24000, cotizaciones_ss=1524), alquiler_vivienda_pagos=12000)
  d <- liquidar(nuevo_hogar("v","ES-AN", list(h)), modo="individual")$deducciones_autonomicas$detalle
  # 15 % de 12.000 = 1.800 -> tope 1.500 (variante de discapacidad, no 1.200)
  expect_equal(d$arrendamiento_vivienda_habitual_discapacidad, 1500)
  expect_null(d[["arrendamiento_vivienda_habitual"]])

  # sin discapacidad, mismo alquiler -> tope general 1.200
  h2 <- persona("d1","declarante",30, trabajo=list(dinerarias=24000, cotizaciones_ss=1524),
                alquiler_vivienda_pagos=12000)
  d2 <- liquidar(nuevo_hogar("v","ES-AN", list(h2)), modo="individual")$deducciones_autonomicas$detalle
  expect_equal(d2[["arrendamiento_vivienda_habitual"]], 1200)
  expect_null(d2[["arrendamiento_vivienda_habitual_discapacidad"]])
})

test_that("Andalucía: los límites de renta usan la suma de bases IMPONIBLES (casillas 0435 + 0460)", {
  # 30 años, 30.000 € de trabajo: base imponible 26.095 > 25.000. Con 1.500 € al plan de
  # pensiones la base liquidable baja a 24.595, pero la deducción por alquiler (art. 10.1.a)
  # mira la base imponible -> no aplica.
  d <- persona("d1","declarante",30, trabajo=list(dinerarias=30000, cotizaciones_ss=1905),
               prevision_social=list(aportacion_individual=1500), alquiler_vivienda_pagos=6000)
  l <- liquidar(nuevo_hogar("v","ES-AN", list(d)), modo="individual")
  expect_lt(l$base_liquidable_general, 25000)
  expect_null(l$deducciones_autonomicas$detalle$arrendamiento_vivienda_habitual)
  # sin la aportación, la base imponible es la misma y tampoco aplica; con 24.000 € de
  # trabajo (base imponible 20.476) sí: 15 % de 6.000 = 900
  d2 <- persona("d1","declarante",30, trabajo=list(dinerarias=24000, cotizaciones_ss=1524),
                alquiler_vivienda_pagos=6000)
  expect_equal(liquidar(nuevo_hogar("v","ES-AN", list(d2)))$deducciones_autonomicas$detalle$arrendamiento_vivienda_habitual, 900)
})

test_that("Andalucía: asistencia a personas con discapacidad, 100 € por familiar con mínimo (art. 18.1)", {
  ded <- function(h, modo = "individual") liquidar(h, modo = modo)$deducciones_autonomicas$detalle
  mono <- function(...) nuevo_hogar("v","ES-AN", list(
    persona("d1","declarante",45, trabajo=list(dinerarias=30000, cotizaciones_ss=1905)), ...),
    tipo_unidad_familiar="monoparental")
  # hijo con discapacidad 33-64 % y ascendiente de 80 años con 65 % o más: 2 x 100 = 200
  expect_equal(ded(mono(persona("h1","descendiente",10, discapacidad="33_64"),
                        persona("a1","ascendiente",80, discapacidad="65_mas")))$asistencia_personas_discapacidad, 200)
  # sin discapacidad no cuenta; el ascendiente con 9.000 € de rentas no da el mínimo
  expect_null(ded(mono(persona("h1","descendiente",10)))[["asistencia_personas_discapacidad"]])
  expect_equal(ded(mono(persona("h1","descendiente",30, discapacidad="33_64"),
                        persona("a1","ascendiente",80, discapacidad="65_mas", rentas_propias=9000)))$asistencia_personas_discapacidad, 100)
  # dos progenitores en individual: prorrateo, 50 € cada uno
  h2 <- nuevo_hogar("v","ES-AN", list(
    persona("d1","declarante",45, trabajo=list(dinerarias=30000, cotizaciones_ss=1905)),
    persona("d2","conyuge",43, trabajo=list(dinerarias=20000, cotizaciones_ss=1270)),
    persona("h1","descendiente",12, discapacidad="65_mas")), tipo_unidad_familiar="biparental")
  expect_equal(ded(h2)$asistencia_personas_discapacidad, 50)
  # base imponible > 80.000 € en individual: no aplica
  hbig <- nuevo_hogar("v","ES-AN", list(
    persona("d1","declarante",45, trabajo=list(dinerarias=95000, cotizaciones_ss=4900)),
    persona("h1","descendiente",10, discapacidad="33_64")), tipo_unidad_familiar="monoparental")
  expect_null(ded(hbig)[["asistencia_personas_discapacidad"]])
})

test_that("Andalucía: asistencia a personas con discapacidad, 20 % de la empleada de hogar (art. 18.3)", {
  ded <- function(h) liquidar(h, modo = "conjunta")$deducciones_autonomicas$detalle
  # matrimonio, solo trabaja uno (no hay ayuda doméstica del art. 19.1.a), 1.800 € de cuotas
  pareja <- function(hijo) {
    d1 <- persona("d1","declarante",45, trabajo=list(dinerarias=30000, cotizaciones_ss=1905))
    d1$cuotas_ss_empleada_hogar <- 1800
    nuevo_hogar("v","ES-AN", list(d1, persona("d2","conyuge",43), hijo), tipo_unidad_familiar="biparental")
  }
  # hijo con discapacidad >= 65 % (genera el mínimo por gastos de asistencia): 20 % de 1.800 = 360
  d <- ded(pareja(persona("h1","descendiente",8, discapacidad="65_mas")))
  expect_equal(d$asistencia_personas_discapacidad_empleada_hogar, 360)
  expect_null(d[["ayuda_domestica"]])
  # 33-64 % con ayuda de terceros: también
  expect_equal(ded(pareja(persona("h1","descendiente",8, discapacidad="33_64", ayuda_terceros=TRUE)))$asistencia_personas_discapacidad_empleada_hogar, 360)
  # 33-64 % sin ayuda de terceros ni movilidad reducida: no
  expect_null(ded(pareja(persona("h1","descendiente",8, discapacidad="33_64")))[["asistencia_personas_discapacidad_empleada_hogar"]])
  # sin límite de renta: con 150.000 € sigue aplicando (y la del apdo. 1 no)
  d1 <- persona("d1","declarante",45, trabajo=list(dinerarias=150000, cotizaciones_ss=5500))
  d1$cuotas_ss_empleada_hogar <- 3000
  dd <- liquidar(nuevo_hogar("v","ES-AN", list(d1, persona("h1","descendiente",8, discapacidad="65_mas")),
                             tipo_unidad_familiar="monoparental"), modo="individual")$deducciones_autonomicas$detalle
  # 20 % de 3.000 = 600 -> 500; la ayuda doméstica (art. 19.1.a) da lo mismo: una sola vez (grupo)
  expect_equal(sum(unlist(dd[c("ayuda_domestica","asistencia_personas_discapacidad_empleada_hogar")])), 500)
  expect_null(dd[["asistencia_personas_discapacidad"]])
})

test_that("Andalucía: familias con enfermedad celíaca, 100 € por persona del núcleo familiar (art. 22 quater)", {
  cel <- function(h, modo) liquidar(h, modo = modo)$deducciones_autonomicas$detalle[["familias_enfermedad_celiaca"]]
  # monoparental celíaco con un hijo celíaco y otro no, y un ascendiente celíaco de 70 años: 3 x 100
  h <- nuevo_hogar("v","ES-AN", list(
    persona("d1","declarante",45, trabajo=list(dinerarias=30000, cotizaciones_ss=1905), enfermedad_celiaca=TRUE),
    persona("h1","descendiente",10, enfermedad_celiaca=TRUE), persona("h2","descendiente",7),
    persona("a1","ascendiente",70, enfermedad_celiaca=TRUE)), tipo_unidad_familiar="monoparental")
  expect_equal(cel(h, "individual"), 300)
  # un hijo de 27 años sin discapacidad o un ascendiente con 9.000 € de rentas no dan el mínimo: no cuentan
  h2 <- nuevo_hogar("v","ES-AN", list(
    persona("d1","declarante",55, trabajo=list(dinerarias=30000, cotizaciones_ss=1905)),
    persona("h1","descendiente",27, enfermedad_celiaca=TRUE),
    persona("a1","ascendiente",80, rentas_propias=9000, enfermedad_celiaca=TRUE)), tipo_unidad_familiar="monoparental")
  expect_null(cel(h2, "individual"))
  # pareja: cónyuge celíaco y un hijo celíaco -> 200 en conjunta; en individual, 100 cada uno (a partes iguales)
  h3 <- nuevo_hogar("v","ES-AN", list(
    persona("d1","declarante",40, trabajo=list(dinerarias=30000, cotizaciones_ss=1905)),
    persona("d2","conyuge",38, trabajo=list(dinerarias=25000, cotizaciones_ss=1588), enfermedad_celiaca=TRUE),
    persona("h1","descendiente",5, enfermedad_celiaca=TRUE)), tipo_unidad_familiar="biparental")
  expect_equal(cel(h3, "conjunta"), 200)
  expect_equal(cel(h3, "individual"), 100)
  # sin límite de renta: con 150.000 € también
  h4 <- nuevo_hogar("v","ES-AN", list(
    persona("d1","declarante",45, trabajo=list(dinerarias=150000, cotizaciones_ss=5500), enfermedad_celiaca=TRUE)))
  expect_equal(cel(h4, "individual"), 100)
})

test_that("Andalucía: gastos veterinarios 30 %, límite 100 € por contribuyente (art. 22 ter)", {
  vet <- function(sueldo, gasto, modo = "individual") {
    d1 <- persona("d1","declarante",35, trabajo=list(dinerarias=sueldo, cotizaciones_ss=round(sueldo*0.0635)))
    d1$gastos_veterinarios <- gasto
    liquidar(nuevo_hogar("v","ES-AN", list(d1)), modo = modo)$deducciones_autonomicas$detalle[["gastos_veterinarios"]]
  }
  expect_equal(vet(30000, 250), 75)      # 30 % de 250
  expect_equal(vet(30000, 600), 100)     # 30 % de 600 = 180 -> tope 100
  # 90.000 € de trabajo: base imponible 90.000 − 5.715 − 2.000 = 82.285 > 80.000 -> no
  expect_null(vet(90000, 600))
  # pareja en individual: cada uno con su gasto y su límite
  d1 <- persona("d1","declarante",40, trabajo=list(dinerarias=30000, cotizaciones_ss=1905)); d1$gastos_veterinarios <- 500
  d2 <- persona("d2","conyuge",38, trabajo=list(dinerarias=20000, cotizaciones_ss=1270)); d2$gastos_veterinarios <- 200
  l <- liquidar(nuevo_hogar("v","ES-AN", list(d1, d2), tipo_unidad_familiar="biparental"), modo="individual")
  expect_equal(l$deducciones_autonomicas$detalle$gastos_veterinarios, 100)   # d1: 30 % de 500 = 150 -> 100
  # d2 aplica en la suya el 30 % de sus 200 € = 60: la cuota autonómica del hogar baja 160 en total
  d1$gastos_veterinarios <- 0; d2$gastos_veterinarios <- 0
  l0 <- liquidar(nuevo_hogar("v","ES-AN", list(d1, d2), tipo_unidad_familiar="biparental"), modo="individual")
  expect_equal(l0$cuota_liquida_autonomica - l$cuota_liquida_autonomica, 160)
})

# ---- Catálogo completo (arts. 9, 10.1 víctimas, 11.5, 12, 17, 20, 21 y 22 Ley 5/2021) ----------
ded_an <- function(miembros, modo = "individual", ...) {
  liquidar(nuevo_hogar("v", "ES-AN", miembros, ...), modo = modo)$deducciones_autonomicas$detalle
}

test_that("Andalucía: alquiler de víctimas de violencia o terrorismo con cualquier edad (art. 10.1)", {
  d1 <- persona("d1","declarante",45, trabajo=list(dinerarias=22000, cotizaciones_ss=1397))
  d1$alquiler_vivienda_pagos <- 6000
  expect_null(ded_an(list(d1))$arrendamiento_vivienda_habitual)          # 45 años: no
  d1$victima_violencia_terrorismo <- TRUE
  det <- ded_an(list(d1))
  expect_equal(det$arrendamiento_vivienda_habitual_victimas, 900)          # 15 % de 6.000
})

test_that("Andalucía: nacimiento incompatible con familia numerosa; se queda la mayor (art. 11.5)", {
  hijos <- list(persona("h1","descendiente",0, nacido_en_ejercicio=TRUE),
                persona("h2","descendiente",4), persona("h3","descendiente",7))
  d1 <- persona("d1","declarante",36, trabajo=list(dinerarias=20000, cotizaciones_ss=1270))
  # FN general (200) frente a nacimiento (200): empate, se aplica la de nacimiento
  det <- ded_an(c(list(d1), hijos), tipo_unidad_familiar="monoparental", familia_numerosa="general")
  expect_equal(det$nacimiento_adopcion, 200)
  expect_null(det$familia_numerosa_general)
  # FN especial (200 + 200) frente a nacimiento (200): gana la de familia numerosa
  det <- ded_an(c(list(d1), hijos), tipo_unidad_familiar="monoparental", familia_numerosa="especial")
  expect_null(det$nacimiento_adopcion)
  expect_equal(det$familia_numerosa_general, 200)
  expect_equal(det$familia_numerosa_especial, 200)
})

test_that("Andalucía: adopción internacional 600 € por hijo, sin la de nacimiento por ese hijo (arts. 11.5 y 12)", {
  d1 <- persona("d1","declarante",40, trabajo=list(dinerarias=40000, cotizaciones_ss=2540))
  hi <- persona("h1","descendiente",0, nacido_en_ejercicio=TRUE); hi$adopcion_internacional <- TRUE
  hn <- persona("h2","descendiente",0, nacido_en_ejercicio=TRUE)
  det <- ded_an(list(d1, hi, hn), tipo_unidad_familiar="monoparental")
  expect_equal(det$adopcion_internacional, 600)   # por h1
  expect_equal(det$nacimiento_adopcion, 200)      # solo por h2
  # pareja en individual: a partes iguales
  d2 <- persona("d2","conyuge",39, trabajo=list(dinerarias=30000, cotizaciones_ss=1905))
  det <- ded_an(list(d1, d2, hi), tipo_unidad_familiar="biparental")
  expect_equal(det$adopcion_internacional, 300)
  expect_null(det$nacimiento_adopcion)
})

test_that("Andalucía: vivienda habitual protegida o de menores de 35 años, 6 % con base 9.040 € (art. 9)", {
  viv <- function(edad, pagos, protegida = FALSE, sueldo = 24000) {
    d1 <- persona("d1","declarante",edad, trabajo=list(dinerarias=sueldo, cotizaciones_ss=round(sueldo*0.0635)))
    d1$pagos_vivienda_habitual_an <- pagos
    if (protegida) d1$vivienda_protegida <- TRUE
    ded_an(list(d1))
  }
  expect_equal(viv(30, 6000)$inversion_vivienda_jovenes, 360)          # 6 % de 6.000
  expect_equal(viv(30, 12000)$inversion_vivienda_jovenes, 542.4)       # base máxima 9.040
  expect_null(viv(40, 6000)$inversion_vivienda_jovenes)                # 40 años y no protegida
  expect_equal(viv(40, 6000, TRUE)$inversion_vivienda_protegida, 360)  # protegida, cualquier edad
  # 30.000 € de trabajo: base imponible 30.000 − 1.905 − 2.000 = 26.095 > 25.000 -> no
  expect_null(viv(30, 6000, sueldo = 30000)$inversion_vivienda_jovenes)
})

test_that("Andalucía: cónyuge con discapacidad >= 65 % que no declara, 100 € (art. 17)", {
  d1 <- persona("d1","declarante",50, trabajo=list(dinerarias=22000, cotizaciones_ss=1397))
  d2 <- persona("d2","conyuge",50, discapacidad="65_mas")
  # individual: el cónyuge sin rentas no está obligado a declarar -> 100 €
  det <- ded_an(list(d1, d2), modo = "individual", tipo_unidad_familiar="biparental")
  expect_equal(det$conyuge_pareja_discapacidad, 100)
  # conjunta: el cónyuge también es contribuyente y aplica la del art. 16 (150 €), que excluye
  # la del art. 17 (art. 17.3)
  det <- ded_an(list(d1, d2), modo = "conjunta", tipo_unidad_familiar="biparental")
  expect_equal(det$contribuyente_discapacidad, 150)
  expect_null(det$conyuge_pareja_discapacidad)
  # con 16.000 € de dos pagadores (el segundo, 3.000 € > 1.500 €) está obligado a declarar
  # (art. 96.3 LIRPF: límite de 15.876 €): no
  d2b <- persona("d2","conyuge",50, discapacidad="65_mas",
                 trabajo=list(dinerarias=16000, cotizaciones_ss=1016, otros_pagadores=3000))
  expect_null(ded_an(list(d1, d2b), tipo_unidad_familiar="biparental")$conyuge_pareja_discapacidad)
  # quien aplica la suya por discapacidad (150 €, art. 16) no aplica esta (art. 17.3)
  d1d <- persona("d1","declarante",50, discapacidad="33_64", trabajo=list(dinerarias=22000, cotizaciones_ss=1397))
  det <- ded_an(list(d1d, d2), modo = "individual", tipo_unidad_familiar="biparental")
  expect_equal(det$contribuyente_discapacidad, 150)
  expect_null(det$conyuge_pareja_discapacidad)
})

test_that("Andalucía: defensa jurídica laboral, donativos ecológicos e inversión en sociedades (arts. 20, 21 y 22)", {
  d1 <- persona("d1","declarante",40, trabajo=list(dinerarias=60000, cotizaciones_ss=3810))
  d1$gastos_defensa_juridica_laboral <- 350
  d1$donativos_ecologicos_an <- 800
  d1$inversion_nueva_creacion_an <- 30000
  d1$inversion_universidades_an <- 10000
  det <- ded_an(list(d1))
  expect_equal(det$defensa_juridica_laboral, 200)                 # 100 % de 350 -> tope 200
  expect_equal(det$donativos_ecologicos, 80)                      # 10 % de 800
  expect_equal(det$inversion_sociedades_nueva_creacion, 4000)     # 20 % de 30.000 = 6.000 -> 4.000
  expect_equal(det$inversion_sociedades_universidades, 5000)      # 50 % de 10.000
})
