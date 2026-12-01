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

# --- Catálogo completo (1-12-2026), cotejado con el Manual Práctico Renta 2025 ---------------
md_ded <- function(h, modo = "individual", ej = 2025) {
  h$ejercicio <- ej
  liquidar(h, modo = modo)$deducciones_autonomicas$detalle
}
md_sueldo <- function(x) list(dinerarias = x, cotizaciones_ss = round(x * 0.0635))

test_that("Madrid: todas las deducciones cargadas están confirmadas y no queda ninguna pendiente", {
  da <- cargar_parametros("ES-MD", 2025)$jurisdiccion$deducciones_autonomicas
  expect_length(da$lista, 31)
  expect_true(all(vapply(da$lista, function(d) identical(d$estado, "confirmado") && !is.null(d$fuente), logical(1))))
  expect_length(da$pendientes, 0)
})

test_that("Madrid: el límite de la unidad familiar suma a los dos cónyuges también en individual", {
  # base de cada uno < 30.930, pero la de la UF > 61.860: sin deducción por nacimiento
  uf <- function(s1, s2, tipo = "biparental") nuevo_hogar("v","ES-MD", list(
    persona("d1","declarante",34, trabajo = md_sueldo(s1)), persona("d2","conyuge",34, trabajo = md_sueldo(s2)),
    persona("h1","descendiente",0, nacido_en_ejercicio = TRUE)), tipo_unidad_familiar = tipo)
  expect_equal(md_ded(uf(33000, 33000))$nacimiento_adopcion, 360.85)     # 2 x 28.905: 57.810 <= 61.860
  expect_null(md_ded(uf(33000, 48000))$nacimiento_adopcion)              # la del cónyuge la supera
  # sin matrimonio, cada progenitor forma su propia unidad familiar: no se suma la del otro
  expect_equal(md_ded(uf(33000, 48000, "ninguna"))$nacimiento_adopcion, 360.85)
  # los ingresos de un hijo menor también cuentan
  h <- uf(33000, 33000); h$miembros[[3]]$rentas_propias <- 5000
  expect_null(md_ded(h)$nacimiento_adopcion)
})

test_that("Madrid: parto múltiple, 721,70 € más por cada hijo y solo el primer año (art. 4)", {
  h <- function(multiple) nuevo_hogar("v","ES-MD", list(persona("d1","declarante",34, trabajo = md_sueldo(25000)),
    persona("h1","descendiente",0), persona("h2","descendiente",0), persona("h3","descendiente",2)),
    tipo_unidad_familiar = "monoparental", parto_multiple = multiple)
  expect_equal(md_ded(h(FALSE))$nacimiento_adopcion, 2165.10)            # 3 x 721,70
  expect_equal(md_ded(h(TRUE))$nacimiento_adopcion, 3608.50)             # + 2 x 721,70 (los de este año)
})

test_that("Madrid: cuidado de ascendientes solo por quien da derecho al mínimo (art. 7 bis)", {
  h <- function(r) nuevo_hogar("v","ES-MD", list(persona("d1","declarante",50, trabajo = md_sueldo(30000)),
    persona("a1","ascendiente",82, rentas_propias = r)))
  expect_equal(md_ded(h(8000))$cuidado_ascendientes, 515.50)
  expect_null(md_ded(h(9000))$cuidado_ascendientes)
})

test_that("Madrid: acogimiento familiar según el orden y con límite de renta (art. 6)", {
  h <- function(n, s = 25000) nuevo_hogar("v","ES-MD", c(list(persona("d1","declarante",45, trabajo = md_sueldo(s))),
    lapply(seq_len(n), function(i) persona(paste0("h", i), "descendiente", 1, acogimiento_familiar = TRUE))),
    tipo_unidad_familiar = "monoparental")
  expect_equal(md_ded(h(1))$acogimiento_familiar_menores, 618.60)
  expect_equal(md_ded(h(4))$acogimiento_familiar_menores, 3247.65)       # 618,60 + 773,25 + 2 x 927,90
  expect_null(md_ded(h(1))$nacimiento_adopcion)                          # no es un hijo nacido ni adoptado
  expect_null(md_ded(h(1, 35000))$acogimiento_familiar_menores)          # base > 26.414,22
})

test_that("Madrid: adopción internacional, +50 % con los dos padres y compatible con la del art. 4", {
  hijo <- function() persona("h1","descendiente",5, adopcion_internacional = TRUE, nacido_en_ejercicio = TRUE)
  h1 <- nuevo_hogar("v","ES-MD", list(persona("d1","declarante",40, trabajo = md_sueldo(28000)), hijo()), tipo_unidad_familiar = "monoparental")
  d <- md_ded(h1)
  expect_equal(d$adopcion_internacional, 721.70); expect_equal(d$nacimiento_adopcion, 721.70)
  h2 <- nuevo_hogar("v","ES-MD", list(persona("d1","declarante",40, trabajo = md_sueldo(28000)),
    persona("d2","conyuge",40, trabajo = md_sueldo(20000)), hijo()), tipo_unidad_familiar = "biparental")
  expect_equal(md_ded(h2)$adopcion_internacional, 541.28)                # 1.082,55 / 2
  expect_equal(md_ded(h2, "conjunta")$adopcion_internacional, 1082.55)
})

test_that("Madrid: acogimiento de mayores, viviendas vacías y gastos del arrendador (arts. 7, 8 bis y 8 ter)", {
  h <- nuevo_hogar("v","ES-MD", list(persona("d1","declarante",50, trabajo = md_sueldo(25000), personas_acogidas_mayores = 1,
    viviendas_vacias_arrendadas = 1.5, gastos_arrendador_vivienda = 1200)))
  d <- md_ded(h)
  expect_equal(d$acogimiento_no_remunerado_mayores, 1546.50)
  expect_equal(d$arrendamiento_viviendas_vacias, 1500)
  expect_equal(d$gastos_arrendamiento_viviendas, 120)
  h$miembros[[1]]$gastos_arrendador_vivienda <- 5000
  expect_equal(md_ded(h)$gastos_arrendamiento_viviendas, 154.65)
  # la persona acogida por los dos cónyuges se reparte
  p <- nuevo_hogar("v","ES-MD", list(persona("d1","declarante",50, trabajo = md_sueldo(25000), personas_acogidas_mayores = 1),
    persona("d2","conyuge",50, trabajo = md_sueldo(20000))), tipo_unidad_familiar = "biparental")
  expect_equal(md_ded(p)$acogimiento_no_remunerado_mayores, 773.25)
})

test_that("Madrid: donativos con base máxima del 10 % de la base liquidable (arts. 9 y 18.3)", {
  h <- function(x) nuevo_hogar("v","ES-MD", list(persona("d1","declarante",40, trabajo = list(dinerarias = 32000, cotizaciones_ss = 2000), donativos_fundaciones_madrid = x)))
  expect_equal(md_ded(h(500))$donativos_fundaciones_clubes_deportivos, 75)
  # base liquidable 32.000 − 2.000 − 2.000 = 28.000: base máxima 2.800 -> 420
  expect_equal(md_ded(h(9000))$donativos_fundaciones_clubes_deportivos, 420)
})

test_that("Madrid: vivienda — tipos de interés, nacimiento y despoblación, con sus incompatibilidades", {
  h <- function(edad = 40, s = 28000, ...) nuevo_hogar("v","ES-MD", list(persona("d1","declarante", edad, trabajo = md_sueldo(s), ...)))
  expect_equal(md_ded(h(exceso_intereses_hipoteca_euribor = 800))$incremento_costes_financiacion_vivienda, 200)
  expect_equal(md_ded(h(exceso_intereses_hipoteca_euribor = 3000))$incremento_costes_financiacion_vivienda, 300)
  expect_null(md_ded(h(s = 45000, exceso_intereses_hipoteca_euribor = 800))$incremento_costes_financiacion_vivienda)   # UF > 30.930
  # arts. 10 y 12: solo la mayor
  d <- md_ded(h(28, exceso_intereses_hipoteca_euribor = 800, intereses_hipoteca_vivienda_habitual = 2000))
  expect_equal(sum(unlist(d[grep("intereses|costes", names(d))])), 500)
  # 1 % del precio con tope anual; arts. 13 y 10 ter, incompatibles
  expect_equal(md_ded(h(precio_adquisicion_vivienda_nacimiento = 120000))$adquisicion_vivienda_por_nacimiento, 1200)
  expect_equal(md_ded(h(precio_adquisicion_vivienda_nacimiento = 250000))$adquisicion_vivienda_por_nacimiento, 1546.50)
  # la edad solo se exige el año de la compra
  expect_equal(md_ded(h(40, precio_adquisicion_vivienda_despoblacion = 90000))$adquisicion_vivienda_municipios_despoblacion, 900)
  d2 <- md_ded(h(precio_adquisicion_vivienda_nacimiento = 120000, precio_adquisicion_vivienda_despoblacion = 120000))
  expect_length(d2[grep("adquisicion_vivienda", names(d2))], 1)
  expect_equal(md_ded(h(34, cambio_residencia_despoblacion = TRUE))$cambio_residencia_municipio_despoblacion, 1000)
})

test_that("Madrid: estudios, autoempleo e inversiones (arts. 12 bis, 15, 16, 17 y 17 bis)", {
  h <- function(edad = 30, s = 60000, ...) nuevo_hogar("v","ES-MD", list(persona("d1","declarante", edad, trabajo = md_sueldo(s), ...)))
  expect_equal(md_ded(h(intereses_prestamo_estudios = 640))$intereses_prestamos_estudios, 640)
  expect_equal(md_ded(h(34, alta_censo_primera_vez = TRUE))$autoempleo_jovenes, 1031)
  expect_null(md_ded(h(35, alta_censo_primera_vez = TRUE))$autoempleo_jovenes)
  d <- md_ded(h(50, inversion_nueva_creacion_md = 30000, inversion_laborales_cooperativas_md = 10000, inversion_universidades_md = 30000, inversion_mab = 60000))
  expect_equal(d$inversion_entidades_nueva_creacion, 9279)
  expect_equal(d$inversion_sociedades_laborales_cooperativas, 5000)
  expect_equal(d$inversion_entidades_universidades, 12372)
  expect_equal(d$inversion_mab, 10310)
  expect_equal(md_ded(h(50, inversion_nuevo_residente_md = 10000))$nuevos_contribuyentes_extranjero, 2000)
})

test_that("Madrid: empleada de hogar por dependencia (art. 11 bis.2, letras b y d) y por un hermano", {
  h <- function(..., asc = NULL) nuevo_hogar("v","ES-MD", c(list(persona("d1","declarante",50, trabajo = md_sueldo(30000), cuotas_ss_empleada_hogar = 1200, ...)), asc))
  dep <- function(edad) list(persona("a1","ascendiente", edad, dependencia = TRUE))
  expect_equal(md_ded(h(asc = dep(80)))$empleada_hogar_familiar_discapacidad, 300)
  expect_equal(md_ded(h(dependencia = TRUE))$empleada_hogar_contribuyente_discapacidad, 300)
  expect_equal(md_ded(h(convive_hermano_dependiente = TRUE))$empleada_hogar_familiar_discapacidad, 300)
  expect_length(md_ded(h())[grep("empleada", names(md_ded(h())))], 0)
})

test_that("Madrid 2026: añade la matrícula de jóvenes que trabajan (art. 12 ter) y mantiene el resto", {
  h <- function(edad, x = 600, ...) nuevo_hogar("v","ES-MD", list(persona("d1","declarante", edad, matricula_estudios_joven = x, ...)))
  expect_equal(md_ded(h(25, trabajo = md_sueldo(22000)), ej = 2026)$estudios_jovenes_empleados, 300)
  expect_equal(md_ded(h(25, 2000, trabajo = md_sueldo(22000)), ej = 2026)$estudios_jovenes_empleados, 400)
  expect_null(md_ded(h(30, trabajo = md_sueldo(22000)), ej = 2026)$estudios_jovenes_empleados)
  expect_null(md_ded(h(25, capital_mobiliario = list(intereses = 20000)), ej = 2026)$estudios_jovenes_empleados)
  expect_null(md_ded(h(25, trabajo = md_sueldo(22000)))$estudios_jovenes_empleados)      # no existe en 2025
  expect_length(cargar_parametros("ES-MD", 2026)$jurisdiccion$deducciones_autonomicas$lista, 32)
})
