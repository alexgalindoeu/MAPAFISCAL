# Deducciones autonómicas de la Comunidad de Madrid (DL 1/2010). Ver docs/03_casos_validacion.md.

test_that("Madrid: cuidado de ascendientes 515,50 € por ascendiente > 65 (con prorrateo)", {
  # un solo declarante -> importe íntegro
  h1 <- nuevo_hogar("v","ES-MD", list(
    persona("d1","declarante",50, trabajo=list(dinerarias=30000, cotizaciones_ss=1905)),
    persona("a1","ascendiente",82, rentas_propias=0)))
  expect_equal(liquidar(h1, modo="individual")$deducciones_autonomicas$detalle$cuidado_ascendientes, 515.50)

  # dos declarantes en individual -> por mitad
  h2 <- nuevo_hogar("v","ES-MD", list(
    persona("d1","declarante",50, trabajo=list(dinerarias=30000, cotizaciones_ss=1905)),
    persona("d2","conyuge",49, trabajo=list(dinerarias=28000, cotizaciones_ss=1778)),
    persona("a1","ascendiente",82, rentas_propias=0)), tipo_unidad_familiar="biparental")
  expect_equal(liquidar(h2, modo="individual")$deducciones_autonomicas$detalle$cuidado_ascendientes, 257.75)

  # sin ascendiente -> no aplica
  h3 <- nuevo_hogar("v","ES-MD", list(persona("d1","declarante",50,
    trabajo=list(dinerarias=30000, cotizaciones_ss=1905))))
  expect_null(liquidar(h3)$deducciones_autonomicas$detalle$cuidado_ascendientes)
})

test_that("Madrid: familia numerosa = % de la cuota íntegra autonómica (50 % general, 100 % especial)", {
  mk <- function(cat, nhijos, reciente = TRUE) {
    miembros <- c(list(persona("d1","declarante",42, trabajo=list(dinerarias=42000, cotizaciones_ss=2667))),
                  lapply(seq_len(nhijos), function(i) persona(paste0("h",i),"descendiente", 8)))
    nuevo_hogar("v","ES-MD", miembros, tipo_unidad_familiar="monoparental", familia_numerosa=cat,
                familia_numerosa_reciente=reciente)
  }
  # título con efectos antes de 2023 (o sin informar) -> no aplica (art. 13 bis.2)
  lv <- liquidar(mk("general", 3, reciente = FALSE), modo="individual")
  expect_null(lv$deducciones_autonomicas$detalle$familia_numerosa_general)
  lg <- liquidar(mk("general", 3), modo="individual")
  expect_equal(lg$deducciones_autonomicas$detalle$familia_numerosa_general,
               round(min(lg$cuota_integra_autonomica * 0.50, 6186), 2))
  expect_null(lg$deducciones_autonomicas$detalle$familia_numerosa_especial)

  le <- liquidar(mk("especial", 5), modo="individual")
  expect_equal(le$deducciones_autonomicas$detalle$familia_numerosa_especial,
               round(min(le$cuota_integra_autonomica * 1.00, 12372), 2))
  expect_null(le$deducciones_autonomicas$detalle$familia_numerosa_general)

  # sin familia numerosa -> ninguna
  ln <- liquidar(mk("no", 1), modo="individual")
  expect_null(ln$deducciones_autonomicas$detalle$familia_numerosa_general)
  expect_null(ln$deducciones_autonomicas$detalle$familia_numerosa_especial)
})

test_that("Madrid: cuidado de hijos < 3 — 25 % cuotas SS empleada hogar, límite 463,95 €", {
  d1 <- persona("d1","declarante",35, trabajo=list(dinerarias=32000, cotizaciones_ss=2032))
  d1$cuotas_ss_empleada_hogar <- 2500
  h <- nuevo_hogar("v","ES-MD", list(d1, persona("h1","descendiente",1)),
                   tipo_unidad_familiar="monoparental")
  # 25 % de 2.500 = 625 -> topado a 463,95
  expect_equal(liquidar(h)$deducciones_autonomicas$detalle$cuidado_hijos_menores_3_empleada_hogar, 463.95)

  # hijo de 5 años -> no aplica
  d2 <- persona("d1","declarante",35, trabajo=list(dinerarias=32000, cotizaciones_ss=2032))
  d2$cuotas_ss_empleada_hogar <- 2500
  h2 <- nuevo_hogar("v","ES-MD", list(d2, persona("h1","descendiente",5)),
                    tipo_unidad_familiar="monoparental")
  expect_null(liquidar(h2)$deducciones_autonomicas$detalle$cuidado_hijos_menores_3_empleada_hogar)
})

test_that("Madrid: empleada de hogar, supuestos a) y d) del art. 11 bis y variante de familia numerosa", {
  det <- function(h, modo = "conjunta") liquidar(h, modo = modo)$deducciones_autonomicas$detalle
  emp <- function(...) { d <- persona("d1","declarante",36, ...); d$cuotas_ss_empleada_hogar <- 1200; d }
  # a) el otro progenitor no trabaja -> no aplica
  h_a <- nuevo_hogar("v","ES-MD", list(emp(trabajo=list(dinerarias=40000, cotizaciones_ss=2540)),
    persona("d2","conyuge",34), persona("h1","descendiente",1)), tipo_unidad_familiar="biparental")
  expect_null(det(h_a)[["cuidado_hijos_menores_3_empleada_hogar"]])
  # a) trabajan los dos -> 25 % de 1.200 = 300
  h_a2 <- nuevo_hogar("v","ES-MD", list(emp(trabajo=list(dinerarias=40000, cotizaciones_ss=2540)),
    persona("d2","conyuge",34, trabajo=list(dinerarias=22000, cotizaciones_ss=1397)),
    persona("h1","descendiente",1)), tipo_unidad_familiar="biparental")
  expect_equal(det(h_a2)[["cuidado_hijos_menores_3_empleada_hogar"]], 300)
  # a) familia numerosa -> 40 % de 1.200 = 480 (solo la variante mayor)
  h_fn <- nuevo_hogar("v","ES-MD", list(emp(trabajo=list(dinerarias=40000, cotizaciones_ss=2540)),
    persona("d2","conyuge",34, trabajo=list(dinerarias=22000, cotizaciones_ss=1397)),
    persona("h1","descendiente",1), persona("h2","descendiente",4), persona("h3","descendiente",7)),
    tipo_unidad_familiar="biparental", familia_numerosa="general")
  d_fn <- det(h_fn)
  expect_equal(d_fn[["cuidado_hijos_menores_3_empleada_hogar_fn"]], 480)
  expect_null(d_fn[["cuidado_hijos_menores_3_empleada_hogar"]])
  # d) contribuyente con discapacidad, sin hijos ni actividad -> 300
  h_d <- nuevo_hogar("v","ES-MD", list(emp(discapacidad="33_64", capital_mobiliario=list(intereses=15000))))
  expect_equal(det(h_d, "individual")[["empleada_hogar_contribuyente_discapacidad"]], 300)
})

test_that("Madrid: gastos educativos con límite único por hijo (art. 11)", {
  hijo <- function(id, edad, esc = 0, idi = 0, ves = 0) {
    h <- persona(id, "descendiente", edad)
    h$gastos_escolaridad <- esc; h$gastos_idiomas <- idi; h$gastos_vestuario_escolar <- ves; h
  }
  h <- nuevo_hogar("v","ES-MD", list(
    persona("d1","declarante",40, trabajo=list(dinerarias=40000, cotizaciones_ss=2540)),
    hijo("h1", 10, esc = 5000, idi = 1000, ves = 400),   # 750 + 150 + 20 = 920 <= 927,90
    hijo("h2", 12, idi = 3000, ves = 200),               # 450 + 10 = 460 -> 412,40
    hijo("h3", 1, esc = 8000, idi = 500)),               # primer ciclo: solo escolaridad, 1.200 -> 1.031
    tipo_unidad_familiar="monoparental")
  expect_equal(liquidar(h, modo="individual")$deducciones_autonomicas$detalle$gastos_educativos, 2363.40)

  # dos progenitores en individual -> cada uno la mitad
  h2 <- nuevo_hogar("v","ES-MD", list(
    persona("d1","declarante",40, trabajo=list(dinerarias=40000, cotizaciones_ss=2540)),
    persona("d2","conyuge",40, trabajo=list(dinerarias=30000, cotizaciones_ss=1905)),
    hijo("h1", 10, esc = 5000, idi = 1000, ves = 400)), tipo_unidad_familiar="biparental")
  expect_equal(liquidar(h2, modo="individual")$deducciones_autonomicas$detalle$gastos_educativos, 460)

  # art. 18.2: base de la UF (2 miembros) > 2 x 30.930 = 61.860 -> no aplica
  h3 <- nuevo_hogar("v","ES-MD", list(
    persona("d1","declarante",45, trabajo=list(dinerarias=70000, cotizaciones_ss=4445)),
    hijo("h1", 10, esc = 5000)), tipo_unidad_familiar="monoparental")
  expect_null(liquidar(h3, modo="individual")$deducciones_autonomicas$detalle$gastos_educativos)
})

test_that("Madrid: el límite de la UF (art. 18.2) usa la base IMPONIBLE, también en conjunta", {
  # pareja con 2 hijos (4 miembros -> 123.720 €) y un solo sueldo de 135.000 €: base
  # imponible 124.427 €; en conjunta la liquidable baja a 121.027 € por la reducción de
  # 3.400 €, pero el límite mira la imponible -> no aplica en ninguna modalidad
  hijo <- function(id, edad, esc = 0, idi = 0) { h <- persona(id, "descendiente", edad)
    h$gastos_escolaridad <- esc; h$gastos_idiomas <- idi; h }
  h <- nuevo_hogar("v","ES-MD", list(
    persona("d1","declarante",45, trabajo=list(dinerarias=135000, cotizaciones_ss=8573)),
    persona("d2","conyuge",43), hijo("h1", 7, 6000, 900), hijo("h2", 2, 9000)),
    tipo_unidad_familiar="biparental")
  for (m in c("individual", "conjunta"))
    expect_null(liquidar(h, modo=m)$deducciones_autonomicas$detalle$gastos_educativos)
  # con 132.000 € (base imponible 121.618 <= 123.720) sí aplica: 927,90 + 1.031 = 1.958,90
  h2 <- nuevo_hogar("v","ES-MD", list(
    persona("d1","declarante",45, trabajo=list(dinerarias=132000, cotizaciones_ss=8382)),
    persona("d2","conyuge",43), hijo("h1", 7, 6000, 900), hijo("h2", 2, 9000)),
    tipo_unidad_familiar="biparental")
  expect_equal(liquidar(h2, modo="conjunta")$deducciones_autonomicas$detalle$gastos_educativos, 1958.90)
})

test_that("Madrid art. 8: el alquiler tiene que superar el 20 % de la base imponible", {
  # 27.000 € de trabajo y 1.714 € de cotizaciones: base imponible general 23.286 € ->
  # umbral 20 % = 4.657,20 €. Ver docs/03, «Alquiler en Madrid: el 20 % de la base imponible».
  ded <- function(alq) {
    h <- nuevo_hogar("v","ES-MD", list(persona("d1","declarante",30,
      trabajo=list(dinerarias=27000, cotizaciones_ss=1714), alquiler_vivienda_pagos=alq)))
    liquidar(h, modo="individual")$deducciones_autonomicas$detalle$arrendamiento_vivienda_habitual %||% 0
  }
  expect_equal(ded(4000), 0)          # no supera el 20 % (antes, 30 % · 4.000 = 1.200 €)
  expect_equal(ded(4657.20), 0)       # igual al 20 %: tiene que «superar»
  expect_equal(ded(4700), 1237.20)    # 30 % · 4.700 = 1.410 -> tope 1.237,20 €
  expect_equal(ded(9000), 1237.20)
})

test_that("Madrid: familias con dos o más descendientes e ingresos reducidos, 10 % (art. 14)", {
  hogar <- function(sueldo2 = 0, h1 = persona("h1","descendiente",6), h2 = persona("h2","descendiente",9)) {
    d2 <- if (sueldo2 > 0) persona("d2","conyuge",38, trabajo=list(dinerarias=sueldo2, cotizaciones_ss=round(sueldo2*0.0635)))
          else persona("d2","conyuge",38)
    nuevo_hogar("v","ES-MD", list(persona("d1","declarante",40, trabajo=list(dinerarias=22000, cotizaciones_ss=1397)),
                                  d2, h1, h2), tipo_unidad_familiar="biparental")
  }
  ded <- function(h, modo) liquidar(h, modo = modo)$deducciones_autonomicas$detalle[["familias_dos_descendientes_ingresos_reducidos"]]
  # base imponible 22.000 − 1.397 − 2.000 = 18.603 <= 24.744
  # conjunta: base liquidable 15.203; cuota íntegra autonómica 1.332,75 − 971,58 = 361,17 -> 10 % = 36,12
  expect_equal(ded(hogar(), "conjunta"), 36.12)
  # individual (d1): mínimo 5.956,65 + (2.575,85 + 2.897,83) / 2 = 8.693,49; cuota 1.696,55 − 738,95 = 957,61 -> 95,76
  expect_equal(ded(hogar(), "individual"), 95.76)
  # el cónyuge con 18.000 € (rendimiento neto 16.857, reducción del art. 20 de 3.793,25, base
  # 11.063,75): suma 29.666,75 > 24.744 -> no, ni siquiera en la declaración individual de d1
  expect_null(ded(hogar(18000), "individual"))
  expect_null(ded(hogar(18000), "conjunta"))
  # con 10.000 € la reducción del art. 20 deja su base en 63 €: suma 18.666 <= 24.744 -> sí
  expect_false(is.null(ded(hogar(10000), "conjunta")))
  # la base del hijo cuenta: 7.000 € de rentas propias -> 25.603 > 24.744
  expect_null(ded(hogar(h2 = persona("h2","descendiente",19, rentas_propias=7000)), "conjunta"))
  # un hijo de 26 años sin discapacidad no genera el mínimo: solo queda un descendiente
  expect_null(ded(hogar(h2 = persona("h2","descendiente",26)), "conjunta"))
  # se calcula sobre la cuota minorada por el resto de deducciones autonómicas (nacimiento, art. 4)
  l <- liquidar(hogar(h2 = persona("h2","descendiente",0, nacido_en_ejercicio=TRUE)), modo = "individual")
  da <- l$deducciones_autonomicas$detalle
  expect_equal(da$nacimiento_adopcion, 360.85)   # 721,70 / 2 (prorrateo)
  expect_equal(da$familias_dos_descendientes_ingresos_reducidos,
               round(0.10 * (l$cuota_integra_autonomica - da$nacimiento_adopcion), 2), tolerance = 0.011)
})

test_that("Madrid: intereses de la hipoteca de jóvenes menores de 30 años, 25 %, límite 1.031 € (art. 12)", {
  joven <- function(edad, intereses, sueldo = 40000) persona("d1","declarante",edad,
    trabajo=list(dinerarias=sueldo, cotizaciones_ss=round(sueldo*0.0635)), intereses_hipoteca_vivienda_habitual=intereses)
  ded <- function(h, modo = "individual") liquidar(h, modo = modo)$deducciones_autonomicas$detalle[["intereses_prestamo_vivienda_jovenes"]]
  expect_equal(ded(nuevo_hogar("v","ES-MD", list(joven(28, 2000)))), 500)    # 25 % de 2.000
  expect_equal(ded(nuevo_hogar("v","ES-MD", list(joven(28, 6000)))), 1031)   # 1.500 -> tope
  expect_null(ded(nuevo_hogar("v","ES-MD", list(joven(30, 2000)))))          # 30 años a 31-12: no
  # sin límite de renta
  expect_equal(ded(nuevo_hogar("v","ES-MD", list(joven(29, 3000, 120000)))), 750)
  # pareja en conjunta, uno de 29 y otro de 31, 2.400 € de intereses cada uno: solo cuenta la
  # parte del menor de 30 -> 25 % de 2.400 = 600 (no 1.031 por los 4.800 €)
  d2 <- persona("d2","conyuge",31, trabajo=list(dinerarias=30000, cotizaciones_ss=1905), intereses_hipoteca_vivienda_habitual=2400)
  h <- nuevo_hogar("v","ES-MD", list(joven(29, 2400), d2), tipo_unidad_familiar="biparental")
  expect_equal(ded(h, "conjunta"), 600)
  expect_equal(ded(h, "individual"), 600)   # la del joven (d1); el de 31 no tiene
})

test_that("Madrid: empleada de hogar por convivir con un familiar con discapacidad (art. 11 bis.2.c)", {
  ded <- function(h, modo = "individual") {
    d <- liquidar(h, modo = modo)$deducciones_autonomicas$detalle
    d[grep("empleada_hogar|cuidado_hijos", names(d))]
  }
  titular <- function(...) { d <- persona("d1","declarante",50, ...); d$cuotas_ss_empleada_hogar <- 1200; d }
  trabajo <- list(dinerarias=30000, cotizaciones_ss=1905)
  # soltero con trabajo y su madre de 80 años con discapacidad 33-64 % a cargo: 25 % de 1.200 = 300
  h <- nuevo_hogar("v","ES-MD", list(titular(trabajo=trabajo), persona("a1","ascendiente",80, discapacidad="33_64")))
  expect_equal(ded(h), list(empleada_hogar_familiar_discapacidad = 300))
  # el ascendiente sin discapacidad no basta (el supuesto b, dependencia, no está modelado)
  expect_length(ded(nuevo_hogar("v","ES-MD", list(titular(trabajo=trabajo), persona("a1","ascendiente",80)))), 0)
  # el ascendiente con 9.000 € de rentas no da el mínimo: no cuenta
  expect_length(ded(nuevo_hogar("v","ES-MD", list(titular(trabajo=trabajo),
    persona("a1","ascendiente",80, discapacidad="33_64", rentas_propias=9000)))), 0)
  # el empleador sin actividad, pensión ni desempleo (solo intereses): no
  expect_length(ded(nuevo_hogar("v","ES-MD", list(titular(capital_mobiliario=list(intereses=20000)),
    persona("a1","ascendiente",80, discapacidad="33_64")))), 0)
  # con prestación por desempleo, sí
  expect_equal(ded(nuevo_hogar("v","ES-MD", list(titular(capital_mobiliario=list(intereses=20000), desempleado=TRUE),
    persona("a1","ascendiente",80, discapacidad="33_64"))))[[1]], 300)
  # cónyuge con discapacidad y sin rentas, en la declaración individual del otro: c); con
  # familia numerosa, 40 % de 1.200 = 480
  hc <- nuevo_hogar("v","ES-MD", list(titular(trabajo=trabajo), persona("d2","conyuge",48, discapacidad="65_mas"),
    persona("h1","descendiente",15), persona("h2","descendiente",17), persona("h3","descendiente",19)),
    tipo_unidad_familiar="biparental", familia_numerosa="general")
  expect_equal(ded(hc, "individual"), list(empleada_hogar_familiar_discapacidad_fn = 480))
  # cónyuge con discapacidad pero 20.000 € de sueldo (rentas > 8.000): no
  hc2 <- nuevo_hogar("v","ES-MD", list(titular(trabajo=trabajo),
    persona("d2","conyuge",48, discapacidad="33_64", trabajo=list(dinerarias=20000, cotizaciones_ss=1270))),
    tipo_unidad_familiar="biparental")
  expect_length(ded(hc2, "individual"), 0)
})
