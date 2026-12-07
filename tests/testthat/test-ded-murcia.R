# Deducciones autonómicas de la Región de Murcia (DL 1/2010). Ver docs/03_casos_validacion.md.

test_that("Murcia: nacimiento por orden con límite de renta y prorrateo entre progenitores", {
  h <- nuevo_hogar("v","ES-MC", list(
    persona("d1","declarante",34, trabajo=list(dinerarias=24000, cotizaciones_ss=1524)),
    persona("d2","conyuge",33, trabajo=list(dinerarias=22000, cotizaciones_ss=1397)),
    persona("h1","descendiente",0, nacido_en_ejercicio=TRUE)),
    tipo_unidad_familiar="biparental")
  # 1er hijo -> 100 € ; ambos progenitores declaran y conviven -> por mitad
  expect_equal(liquidar(h, modo="individual")$deducciones_autonomicas$detalle$nacimiento_adopcion, 50)

  # por encima de 30.000 € en individual -> no aplica
  h2 <- nuevo_hogar("v","ES-MC", list(
    persona("d1","declarante",40, trabajo=list(dinerarias=60000, cotizaciones_ss=3810)),
    persona("h1","descendiente",0, nacido_en_ejercicio=TRUE)))
  expect_null(liquidar(h2, modo="individual")$deducciones_autonomicas$detalle$nacimiento_adopcion)
})

test_that("Murcia: gastos de guardería (20 %, límite 1.000 €/hijo, Primer Ciclo Ed. Infantil)", {
  h1 <- persona("h1","descendiente",1); h1$gastos_guarderia <- 6000
  h2 <- persona("h2","descendiente",2); h2$gastos_guarderia <- 2000
  h3 <- persona("h3","descendiente",4); h3$gastos_guarderia <- 3000   # 4 años -> fuera del 1er ciclo
  h <- nuevo_hogar("v","ES-MC", list(persona("d1","declarante",35,
    trabajo=list(dinerarias=28000, cotizaciones_ss=1778)), h1, h2, h3),
    tipo_unidad_familiar="monoparental")
  # 20% de 6000 = 1200 -> 1000 ; 20% de 2000 = 400 ; h3 excluido -> 1400
  expect_equal(liquidar(h)$deducciones_autonomicas$detalle$gastos_guarderia, 1400)
})

test_that("Murcia: material escolar y libros de texto (120 €/hijo, 2º ciclo infantil-ESO)", {
  h <- nuevo_hogar("v","ES-MC", list(persona("d1","declarante",42,
    trabajo=list(dinerarias=19000, cotizaciones_ss=1207)),
    persona("h1","descendiente",5), persona("h2","descendiente",10),
    persona("h3","descendiente",17)),   # 17 años -> fuera del tramo
    tipo_unidad_familiar="monoparental")
  expect_equal(liquidar(h)$deducciones_autonomicas$detalle$material_escolar_libros, 240)

  # por encima de 20.000 € en individual -> no aplica
  h2 <- nuevo_hogar("v","ES-MC", list(persona("d1","declarante",42,
    trabajo=list(dinerarias=35000, cotizaciones_ss=2223)),
    persona("h1","descendiente",10)), tipo_unidad_familiar="monoparental")
  expect_null(liquidar(h2, modo="individual")$deducciones_autonomicas$detalle$material_escolar_libros)
})

test_that("Murcia: deducción de 150 € para contribuyentes con discapacidad (renta <= 40.000)", {
  mk <- function(grado, renta) {
    p <- persona("d1","declarante",50, discapacidad=grado,
                 trabajo=list(dinerarias=renta, cotizaciones_ss=round(renta*0.0635)))
    liquidar(nuevo_hogar("v","ES-MC", list(p)))$deducciones_autonomicas$detalle$contribuyente_discapacidad
  }
  expect_equal(mk("33_64", 25000), 150)
  expect_equal(mk("65_mas", 25000), 150)
  expect_null(mk("65_mas", 50000))   # base > 40.000
})

test_that("Murcia: conciliación — cuidado de descendientes (20 % cuotas SS empleada hogar, máx. 400)", {
  d1 <- persona("d1","declarante",38, trabajo=list(dinerarias=30000, cotizaciones_ss=1905))
  d1$cuotas_ss_empleada_hogar <- 3000
  h <- nuevo_hogar("v","ES-MC", list(d1, persona("h1","descendiente",8)),
                   tipo_unidad_familiar="monoparental")
  # 20 % de 3.000 = 600 -> topado a 400
  expect_equal(liquidar(h)$deducciones_autonomicas$detalle$conciliacion_cuidado_descendientes, 400)

  # sin hijo menor de 12 -> no aplica
  d2 <- persona("d1","declarante",38, trabajo=list(dinerarias=30000, cotizaciones_ss=1905))
  d2$cuotas_ss_empleada_hogar <- 3000
  h2 <- nuevo_hogar("v","ES-MC", list(d2, persona("h1","descendiente",13)),
                    tipo_unidad_familiar="monoparental")
  expect_null(liquidar(h2)$deducciones_autonomicas$detalle$conciliacion_cuidado_descendientes)
})

test_that("Murcia: familia monoparental 303 € (con descendientes, renta <= 35.240)", {
  h <- nuevo_hogar("v","ES-MC", list(persona("d1","declarante",40,
    trabajo=list(dinerarias=30000, cotizaciones_ss=1905)),
    persona("h1","descendiente",7)), tipo_unidad_familiar="monoparental")
  expect_equal(liquidar(h, modo="individual")$deducciones_autonomicas$detalle$familia_monoparental, 303)

  # por encima de 35.240 € -> no aplica
  h2 <- nuevo_hogar("v","ES-MC", list(persona("d1","declarante",40,
    trabajo=list(dinerarias=48000, cotizaciones_ss=3048)),
    persona("h1","descendiente",7)), tipo_unidad_familiar="monoparental")
  expect_null(liquidar(h2, modo="individual")$deducciones_autonomicas$detalle$familia_monoparental)
})

test_that("Murcia: alquiler (art. 1.Trece), familia numerosa sin requisito de edad y límites de renta", {
  mk <- function(sueldo, fn = "general", edad = 50, intereses = 0) nuevo_hogar("v","ES-MC", list(
    persona("d1","declarante",edad, trabajo=list(dinerarias=sueldo, cotizaciones_ss=round(sueldo * 0.0635)),
            capital_mobiliario=list(intereses=intereses), alquiler_vivienda_pagos=6000),
    persona("h1","descendiente",10), persona("h2","descendiente",8), persona("h3","descendiente",5)),
    tipo_unidad_familiar = "monoparental", familia_numerosa = fn)
  alq <- function(h) { d <- liquidar(h, modo="individual")$deducciones_autonomicas$detalle
                       sum(unlist(d[grep("^arrendamiento", names(d))])) }
  expect_equal(alq(mk(30000)), 300)                    # 10 % de 6.000 = 600 -> 300
  expect_equal(alq(mk(30000, fn = "no")), 0)           # 50 años, sin FN ni discapacidad
  expect_equal(alq(mk(30000, fn = "no", edad = 40)), 300)
  expect_equal(alq(mk(30000, intereses = 2000)), 0)    # base del ahorro 2.000 > 1.800
  expect_equal(alq(mk(90000)), 0)                      # base general − mínimo >= 40.000
})

test_that("Murcia: material escolar, límite de 33.000 € para familias numerosas", {
  mk <- function(fn) nuevo_hogar("v","ES-MC", list(
    persona("d1","declarante",45, trabajo=list(dinerarias=32000, cotizaciones_ss=2032)),
    persona("h1","descendiente",10), persona("h2","descendiente",8), persona("h3","descendiente",5)),
    tipo_unidad_familiar = "monoparental", familia_numerosa = fn)
  # base imponible ~27.968 (> 20.000, < 33.000)
  d <- liquidar(mk("general"), modo="individual")$deducciones_autonomicas$detalle
  expect_equal(d$material_escolar_libros_familia_numerosa, 360)   # 3 × 120
  d0 <- liquidar(mk("no"), modo="individual")$deducciones_autonomicas$detalle
  expect_null(d0[["material_escolar_libros"]])
})

test_that("Murcia: acogimiento no remunerado de mayores o con discapacidad 600 €, repartido en individual (art. 1.Doce)", {
  h <- nuevo_hogar("v","ES-MC", list(
    persona("d1","declarante",55, trabajo=list(dinerarias=40000, cotizaciones_ss=2540), personas_acogidas_mayores = 1),
    persona("d2","conyuge",54, trabajo=list(dinerarias=20000, cotizaciones_ss=1270))), tipo_unidad_familiar="biparental")
  expect_equal(liquidar(h, modo="individual")$deducciones_autonomicas$detalle$acogimiento_no_remunerado_mayores, 300)
  expect_equal(liquidar(h, modo="conjunta")$deducciones_autonomicas$detalle$acogimiento_no_remunerado_mayores, 600)
})

# --- Deducciones de vivienda compartidas (2026-12-06), ver docs/03_casos_validacion.md ---
pv <- function(id, rol, edad, b, cot, ...) { p <- persona(id, rol, edad, trabajo = list(dinerarias = b, cotizaciones_ss = cot))
  x <- list(...); for (k in names(x)) p[[k]] <- x[[k]]; p }

test_that("Murcia: vivienda nueva de menores de 41 (1.Uno) y de familias numerosas (1.Quince)", {
  h <- nuevo_hogar("v", "ES-MC", list(pv("d1", "declarante", 38, 30000, 1905, pagos_adquisicion_vivienda_habitual = 8000,
                                         vivienda_nueva_construccion = TRUE)))
  expect_equal(liquidar(h, modo = "individual")$deducciones_autonomicas$detalle$inversion_vivienda_habitual_jovenes, 300)
  h$miembros[[1]]$edad <- 41
  expect_null(liquidar(h, modo = "individual")$deducciones_autonomicas$detalle$inversion_vivienda_habitual_jovenes)
  h <- nuevo_hogar("v", "ES-MC", list(pv("d1", "declarante", 45, 40000, 2540, pagos_nueva_vivienda_familia_numerosa = 7000),
                                      persona("h1", "descendiente", 8), persona("h2", "descendiente", 5)),
                   tipo_unidad_familiar = "monoparental", familia_numerosa = "especial")
  d <- liquidar(h, modo = "individual")$deducciones_autonomicas$detalle
  expect_equal(d$adquisicion_vivienda_familias_numerosas_especial, 750)   # 15 % de 5.000
  expect_null(d[["adquisicion_vivienda_familias_numerosas"]])
})

# --- Pendientes cargados en modo rápido (2026-12-06): ver docs/03_casos_validacion.md ---
ded_rapido_mc <- function(campos, edad = 40, bruto = 60000, modo = "individual", municipio = NULL,
                       discapacidad = "no", hijo = NULL) {
  d <- persona("d1", "declarante", edad, discapacidad = discapacidad,
               trabajo = list(dinerarias = bruto, cotizaciones_ss = round(bruto * 0.0635, 2)))
  for (k in names(campos)) d[[k]] <- campos[[k]]
  m <- list(d)
  if (!is.null(hijo)) m <- c(m, list(hijo))
  h <- nuevo_hogar("rapido", "ES-MC", m, municipio_habitantes = municipio,
                   tipo_unidad_familiar = if (is.null(hijo)) "ninguna" else "monoparental")
  liquidar(h, modo = modo)$deducciones_autonomicas$detalle
}

test_that("Murcia: donativos, inversión, internet, gafas, deporte, enfermedades raras y veterinario (art. 1) [modo rápido]", {
  expect_equal(ded_rapido_mc(list(donativos_mecenazgo = 1000))$donativos_patrimonio_cultural, 500)
  expect_equal(ded_rapido_mc(list(donativos_investigacion_biosanitaria = 1000))$donativos_investigacion_biosanitaria, 500)
  expect_equal(ded_rapido_mc(list(inversion_nueva_creacion = 10000))$inversion_entidades_nueva_creacion, 2000)
  expect_equal(ded_rapido_mc(list(inversion_economia_social = 10000))$inversion_economia_social, 2000)
  expect_equal(ded_rapido_mc(list(gastos_alta_internet = 600), municipio = 10000)$gastos_acceso_internet, 180)
  expect_null(ded_rapido_mc(list(gastos_alta_internet = 600), municipio = 20000)$gastos_acceso_internet)
  expect_equal(ded_rapido_mc(list(gastos_gafas_hijos = 500))$cristales_graduados_lentes, 100)
  expect_equal(ded_rapido_mc(list(gastos_deporte = 400), bruto = 20000)$practica_deporte, 120)
  expect_equal(ded_rapido_mc(list(gastos_deporte = 400), edad = 66, bruto = 20000)$practica_deporte_mayores_65, 150)
  expect_null(ded_rapido_mc(list(gastos_deporte = 400), bruto = 40000)$practica_deporte)
  expect_equal(ded_rapido_mc(list(gastos_enfermedades_raras = 500))$enfermedades_raras, 300)
  expect_equal(ded_rapido_mc(list(gastos_veterinarios = 500), bruto = 20000)$gastos_veterinarios, 100)
  expect_equal(ded_rapido_mc(list(), bruto = 20000, hijo = {h <- persona("h1", "descendiente", 10); h$gastos_idiomas <- 1000; h})$gastos_ensenanza_idiomas, 150)
})
