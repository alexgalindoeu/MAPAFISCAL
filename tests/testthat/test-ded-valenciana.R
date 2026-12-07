# Deducciones autonómicas de la Comunitat Valenciana (Ley 13/1997). Ver docs/03_casos_validacion.md.

test_that("CV: familia monoparental (no numerosa) 330 €, base <= 30.000", {
  h <- nuevo_hogar("v","ES-VC", list(persona("d1","declarante",40,
    trabajo=list(dinerarias=28000, cotizaciones_ss=1778)),
    persona("h1","descendiente",7)), tipo_unidad_familiar="monoparental", titulo_monoparental="general")
  expect_equal(liquidar(h, modo="individual")$deducciones_autonomicas$detalle[["familia_monoparental"]], 330)

  h2 <- nuevo_hogar("v","ES-VC", list(persona("d1","declarante",40,
    trabajo=list(dinerarias=45000, cotizaciones_ss=2857)),
    persona("h1","descendiente",7)), tipo_unidad_familiar="monoparental", titulo_monoparental="general")
  expect_null(liquidar(h2, modo="individual")$deducciones_autonomicas$detalle[["familia_monoparental"]])
})

test_that("CV: la deducción de familia monoparental exige el título de la Generalitat (Decreto 19/2018)", {
  mk <- function(titulo, sueldo = 28000) nuevo_hogar("v","ES-VC", list(persona("d1","declarante",40,
    trabajo=list(dinerarias=sueldo, cotizaciones_ss=round(sueldo * 0.0635))),
    persona("h1","descendiente",7), persona("h2","descendiente",10)),
    tipo_unidad_familiar="monoparental", titulo_monoparental=titulo)
  det <- function(h) liquidar(h, modo="individual")$deducciones_autonomicas$detalle
  # sin título -> ninguna
  d0 <- det(mk("no"))
  expect_null(d0[["familia_monoparental"]]); expect_null(d0[["familia_monoparental_especial"]])
  # categoría especial -> 660 € (base 28.000 − 1.778 − 2.000 = 24.222 < 31.000), y no la general
  de <- det(mk("especial"))
  expect_equal(de[["familia_monoparental_especial"]], 660)
  expect_null(de[["familia_monoparental"]])
  # especial con base 33.000 (36.000 − 1.000 − 2.000) -> taper 31.000-35.000: 660 x 0,5 = 330
  de2 <- det(nuevo_hogar("v","ES-VC", list(persona("d1","declarante",40,
    trabajo=list(dinerarias=36000, cotizaciones_ss=1000)),
    persona("h1","descendiente",7)), tipo_unidad_familiar="monoparental", titulo_monoparental="especial"))
  expect_equal(de2[["familia_monoparental_especial"]], 330)
})

test_that("CV: custodia en guarderías 15 %, límite 297 €/hijo < 3", {
  h1 <- persona("h1","descendiente",1); h1$gastos_guarderia <- 3000
  h2 <- persona("h2","descendiente",4); h2$gastos_guarderia <- 2000   # 4 años -> fuera
  h <- nuevo_hogar("v","ES-VC", list(persona("d1","declarante",35,
    trabajo=list(dinerarias=26000, cotizaciones_ss=1651)), h1, h2),
    tipo_unidad_familiar="monoparental")
  # 15 % de 3.000 = 450 -> 297
  expect_equal(liquidar(h)$deducciones_autonomicas$detalle$custodia_guarderias, 297)
})

test_that("CV: contribuyente con discapacidad y >= 65 años -> 197 €", {
  mk <- function(edad) {
    p <- persona("d1","declarante", edad, discapacidad="33_64",
                 trabajo=list(dinerarias=20000, cotizaciones_ss=1270))
    liquidar(nuevo_hogar("v","ES-VC", list(p)))$deducciones_autonomicas$detalle$contribuyente_discapacidad_65
  }
  expect_equal(mk(67), 197)
  expect_null(mk(55))   # < 65
})

test_that("CV: ascendiente > 75 -> 197 € por ascendiente", {
  h <- nuevo_hogar("v","ES-VC", list(
    persona("d1","declarante",50, trabajo=list(dinerarias=27000, cotizaciones_ss=1714)),
    persona("a1","ascendiente",80, rentas_propias=0)))
  expect_equal(liquidar(h, modo="individual")$deducciones_autonomicas$detalle$ascendientes_75, 197)
})

test_that("CV: ascendientes > 75, o > 65 con discapacidad >= 65 %, con rentas <= 8.000 (art. 4.Uno.h)", {
  asc <- function(a) liquidar(nuevo_hogar("v","ES-VC", list(
    persona("d1","declarante",50, trabajo=list(dinerarias=27000, cotizaciones_ss=1714)), a)),
    modo="individual")$deducciones_autonomicas$detalle$ascendientes_75
  expect_equal(asc(persona("a1","ascendiente",70, discapacidad="65_mas")), 197)   # > 65 y >= 65 %
  expect_null(asc(persona("a1","ascendiente",70, discapacidad="33_64")))          # grado insuficiente
  expect_equal(asc(persona("a1","ascendiente",65, discapacidad="65_mas")), 197)  # 65 cumplidos (criterio AEAT)
  expect_null(asc(persona("a1","ascendiente",64, discapacidad="65_mas")))
  expect_equal(asc(persona("a1","ascendiente",75)), 197)                          # 75 cumplidos (criterio AEAT)
  expect_null(asc(persona("a1","ascendiente",74)))
  expect_null(asc(persona("a1","ascendiente",80, rentas_propias=9000)))           # rentas > 8.000
})

test_that("CV: abonos culturales 21 %, base máxima 165 €, rentas < 50.000", {
  d1 <- persona("d1","declarante",30, trabajo=list(dinerarias=30000, cotizaciones_ss=1905))
  d1$gastos_abonos_culturales <- 500
  h <- nuevo_hogar("v","ES-VC", list(d1))
  # base topada a 165 -> 21 % = 34,65
  expect_equal(liquidar(h)$deducciones_autonomicas$detalle$abonos_culturales, round(0.21 * 165, 2))

  d2 <- persona("d1","declarante",30, trabajo=list(dinerarias=70000, cotizaciones_ss=4445))
  d2$gastos_abonos_culturales <- 500
  expect_null(liquidar(nuevo_hogar("v","ES-VC", list(d2)))$deducciones_autonomicas$detalle$abonos_culturales)
})

# ---- Reducción lineal (taper) y variantes, Ley 13/1997 art. 4.Cuatro y Cinco (red. Ley 5/2025) ----

test_that("CV: taper lineal entre 27.000 y 30.000 (monoparental a base 28.500 -> 50 %)", {
  # rn trabajo = 32.000 − 1.500 − 2.000 = 28.500 (sin reducción art. 20) -> factor 1 − 1.500/3.000 = 0,5
  h <- nuevo_hogar("v","ES-VC", list(persona("d1","declarante",40,
    trabajo=list(dinerarias=32000, cotizaciones_ss=1500)),
    persona("h1","descendiente",7)), tipo_unidad_familiar="monoparental", titulo_monoparental="general")
  expect_equal(liquidar(h, modo="individual")$deducciones_autonomicas$detalle[["familia_monoparental"]], 165)
})

test_that("CV: nacimiento, 600/750/900 por orden desde 2025 y 300 por los nacidos antes", {
  ded <- function(e1, e2, ej = 2025) {
    h <- nuevo_hogar("v","ES-VC", list(persona("d1","declarante",33,
      trabajo=list(dinerarias=20000, cotizaciones_ss=1270)),
      persona("h1","descendiente",e1), persona("h2","descendiente",e2)),
      tipo_unidad_familiar="monoparental", ejercicio = ej)
    d <- liquidar(h, modo="individual")$deducciones_autonomicas$detalle
    c(d[["nacimiento_adopcion"]] %||% 0, d[["nacimiento_adopcion_antes_2025"]] %||% 0)
  }
  expect_equal(ded(5, 2), c(0, 300))      # nacido en 2023: 300 €, no 750
  expect_equal(ded(5, 0), c(750, 0))      # nacido en 2025, 2.º hijo
  expect_equal(ded(1, 0), c(750, 300))    # nacido en 2024: 300; en 2025: 750
  expect_equal(ded(3, 2), c(0, 300))
  # 2026: los de 2025 y 2026 por orden; los de 2024, último año de 300 €
  expect_equal(ded(1, 0, 2026), c(1350, 0))
  expect_equal(ded(5, 2, 2026), c(0, 300))
})

test_that("CV: familia numerosa especial 660 € con taper 31.000-35.000 (base 33.000 -> 330)", {
  hijos <- lapply(1:5, function(i) persona(paste0("h", i), "descendiente", 3 + i))
  h <- nuevo_hogar("v","ES-VC", c(list(persona("d1","declarante",45,
    trabajo=list(dinerarias=36000, cotizaciones_ss=1000))), hijos),
    tipo_unidad_familiar="monoparental", familia_numerosa="especial")
  d <- liquidar(h, modo="individual")$deducciones_autonomicas$detalle
  expect_equal(d$familia_numerosa_especial, 330)
  expect_null(d[["familia_monoparental"]])     # no se acumula con la de familia numerosa

  # con título monoparental general además de familia numerosa especial: una sola deducción
  # (grupo fn_monoparental_vc), la mayor -> 330 (FN especial reducida) frente a 0 (general:
  # base 33.000 > 30.000)
  h2 <- nuevo_hogar("v","ES-VC", c(list(persona("d1","declarante",45,
    trabajo=list(dinerarias=36000, cotizaciones_ss=1000))), hijos),
    tipo_unidad_familiar="monoparental", familia_numerosa="especial", titulo_monoparental="general")
  d2 <- liquidar(h2, modo="individual")$deducciones_autonomicas$detalle
  expect_equal(sum(unlist(d2[intersect(names(d2), c("familia_numerosa_especial","familia_monoparental",
                                                     "familia_monoparental_especial"))])), 330)
})

test_that("CV: alquiler — variantes excluyentes, se aplica la mayor (joven 25 %/950)", {
  mk <- function(dinerarias, ss) {
    p <- persona("d1","declarante",30, trabajo=list(dinerarias=dinerarias, cotizaciones_ss=ss),
                 alquiler_vivienda_pagos=5000)
    liquidar(nuevo_hogar("v","ES-VC", list(p)))$deducciones_autonomicas$detalle
  }
  d <- mk(25000, 1587)                          # base 21.413 < 27.000
  expect_equal(d$arrendamiento_vivienda_habitual_joven, 950)
  expect_null(d[["arrendamiento_vivienda_habitual"]])   # [[ ]]: evita la coincidencia parcial de $
  d2 <- mk(32000, 1500)                         # base 28.500 -> el límite se reduce al 50 %: 475
  expect_equal(d2$arrendamiento_vivienda_habitual_joven, 475)
})

test_that("CV: material escolar solo con progenitor en desempleo (110 €/hijo)", {
  mk <- function(desempleado) {
    p <- persona("d1","declarante",40, trabajo=list(dinerarias=20000, cotizaciones_ss=1270),
                 desempleado=desempleado)
    liquidar(nuevo_hogar("v","ES-VC", list(p, persona("h1","descendiente",10)),
                         tipo_unidad_familiar="monoparental"))$deducciones_autonomicas$detalle$material_escolar
  }
  expect_null(mk(FALSE))
  expect_equal(mk(TRUE), 110)

  # prorrateo por el tiempo en desempleo (Ley 5/2025): 6 meses -> 55 €
  p6 <- persona("d1","declarante",40, trabajo=list(dinerarias=20000, cotizaciones_ss=1270),
                desempleado=TRUE, meses_desempleo=6)
  expect_equal(liquidar(nuevo_hogar("v","ES-VC", list(p6, persona("h1","descendiente",10)),
    tipo_unidad_familiar="monoparental"))$deducciones_autonomicas$detalle$material_escolar, 55)
  # pareja que convive: se suman los meses de los dos (8 + 7 = 15 -> tope 12) -> 110 en conjunta
  a <- persona("d1","declarante",40, trabajo=list(dinerarias=15000, cotizaciones_ss=952),
               desempleado=TRUE, meses_desempleo=8)
  b <- persona("d2","conyuge",39, trabajo=list(dinerarias=9000, cotizaciones_ss=571),
               desempleado=TRUE, meses_desempleo=7)
  expect_equal(liquidar(nuevo_hogar("v","ES-VC", list(a, b, persona("h1","descendiente",10)),
    tipo_unidad_familiar="biparental"), modo="conjunta")$deducciones_autonomicas$detalle$material_escolar, 110)
})

test_that("CV: el incremento por despoblamiento no cuenta a los hijos con deducción por nacimiento (art. 4.Uno.aa)", {
  mk <- function(sueldo) nuevo_hogar("v","ES-VC", list(
    persona("d1","declarante",36, trabajo=list(dinerarias=sueldo, cotizaciones_ss=round(sueldo * 0.0635))),
    persona("h1","descendiente",6), persona("h2","descendiente",1)),
    tipo_unidad_familiar="monoparental", municipio_habitantes=800, zona_despoblada=TRUE)
  # base 20.000 aprox.: el hijo de 1 año tiene deducción por nacimiento -> solo cuenta el de 6 -> 132
  d <- liquidar(mk(24000), modo="individual")$deducciones_autonomicas$detalle
  expect_true(d[["nacimiento_adopcion_antes_2025"]] > 0)   # nacido en 2024: 300 €
  expect_equal(d$residencia_despoblamiento_1_descendiente, 132)
  expect_null(d[["residencia_despoblamiento_2_descendientes"]])
  # base > 30.000: sin deducción por nacimiento -> cuentan los dos -> 198
  d2 <- liquidar(mk(40000), modo="individual")$deducciones_autonomicas$detalle
  expect_null(d2[["nacimiento_adopcion_antes_2025"]])
  expect_equal(d2$residencia_despoblamiento_2_descendientes, 198)
})

test_that("CV: guardería exige que trabajen los dos progenitores; se prorratea en individual", {
  mk <- function(trabaja_d2) {
    h1 <- persona("h1","descendiente",1); h1$gastos_guarderia <- 3000
    d2 <- if (trabaja_d2) persona("d2","conyuge",33, trabajo=list(dinerarias=22000, cotizaciones_ss=1397))
          else persona("d2","conyuge",33)
    h <- nuevo_hogar("v","ES-VC", list(persona("d1","declarante",34,
      trabajo=list(dinerarias=24000, cotizaciones_ss=1524)), d2, h1), tipo_unidad_familiar="biparental")
    liquidar(h, modo="individual")$deducciones_autonomicas$detalle$custodia_guarderias
  }
  expect_null(mk(FALSE))
  expect_equal(mk(TRUE), 148.5)                 # min(15 % × 3.000, 297) / 2
})

test_that("C. Valenciana ad): deporte y actividades saludables (30/50/100 %, 150 €, DL 1/2026)", {
  # Ver docs/03, «C. Valenciana: deporte y actividades saludables (art. 4.Uno.ad)».
  ded <- function(edad, sal, gasto, disc = "no") {
    h <- nuevo_hogar("v","ES-VC", list(persona("d1","declarante",edad, discapacidad=disc,
      trabajo=list(dinerarias=sal, cotizaciones_ss=round(sal*0.0635,2)), gastos_deporte=gasto)))
    d <- liquidar(h, modo="individual")$deducciones_autonomicas$detalle
    sum(unlist(d[grep("^deporte_actividades_saludables", names(d))]))
  }
  expect_equal(ded(40, 30000, 400), 120)               # 30 % · 400
  expect_equal(ded(64, 30000, 400), 120)               # con 64 años, 30 %
  expect_equal(ded(65, 30000, 400), 150)               # 65 cumplidos (criterio AEAT): 50 % · 400 = 200 -> 150
  expect_equal(ded(80, 30000, 100), 100)               # 100 % · 100
  expect_equal(ded(40, 30000, 120, "33_64"), 60)       # 50 % · 120
  expect_equal(ded(40, 30000, 120, "65_mas"), 120)     # 100 % · 120
  expect_equal(ded(40, 63000, 400), 75.01)             # base 56.999,50: 150 · (1 − 2.999,50/6.000)
  expect_equal(ded(40, 70000, 400), 0)                 # base 63.555 > 60.000
})

# --- Deducciones de vivienda compartidas (2026-12-06), ver docs/03_casos_validacion.md ---
pv <- function(id, rol, edad, b, cot, ...) { p <- persona(id, rol, edad, trabajo = list(dinerarias = b, cotizaciones_ss = cot))
  x <- list(...); for (k in names(x)) p[[k]] <- x[[k]]; p }

test_that("C. Valenciana: primera vivienda de menores de 36 (k) y alquiler por trabajo en otro municipio (ñ)", {
  mk <- function(b, cot) nuevo_hogar("v", "ES-VC", list(pv("d1", "declarante", 30, b, cot,
    pagos_adquisicion_vivienda_sin_intereses = 10000, primera_vivienda = TRUE, alquiler_traslado_actividad_vc = 3000)))
  d <- liquidar(mk(28000, 1779), modo = "individual")$deducciones_autonomicas$detalle
  expect_equal(d$primera_adquisicion_vivienda_35, 500)
  expect_equal(d$arrendamiento_actividad_distinto_municipio, 224)
  d <- liquidar(mk(32000, 2033), modo = "individual")$deducciones_autonomicas$detalle   # base 27.967: reducción lineal
  expect_equal(d$primera_adquisicion_vivienda_35, 338.83)
  expect_equal(d$arrendamiento_actividad_distinto_municipio, 151.80)
})

# --- Pendientes cargados en modo rápido (2026-12-06): ver docs/03_casos_validacion.md ---
ded_rapido_vc <- function(campos, edad = 40, bruto = 60000, modo = "individual", municipio = NULL,
                       discapacidad = "no", hijo = NULL) {
  d <- persona("d1", "declarante", edad, discapacidad = discapacidad,
               trabajo = list(dinerarias = bruto, cotizaciones_ss = round(bruto * 0.0635, 2)))
  for (k in names(campos)) d[[k]] <- campos[[k]]
  m <- list(d)
  if (!is.null(hijo)) m <- c(m, list(hijo))
  h <- nuevo_hogar("rapido", "ES-VC", m, municipio_habitantes = municipio,
                   tipo_unidad_familiar = if (is.null(hijo)) "ninguna" else "monoparental")
  liquidar(h, modo = modo)$deducciones_autonomicas$detalle
}

test_that("C. Valenciana: nuevas entidades y gastos de salud (art. 4.Uno.z y ac) [modo rápido]", {
  expect_equal(ded_rapido_vc(list(inversion_nueva_creacion = 10000))$inversion_entidades_nueva_creacion, 3000)
  expect_equal(ded_rapido_vc(list(gastos_enfermedades_raras = 200), bruto = 30000)$gastos_salud_enfermedades_raras, 100)
  expect_equal(ded_rapido_vc(list(gastos_bucodental = 400), bruto = 30000)$gastos_salud_bucodental, 120)
  expect_equal(ded_rapido_vc(list(gastos_salud_mental = 1000), bruto = 30000)$gastos_salud_mental, 150)
  expect_equal(ded_rapido_vc(list(gastos_gafas_lentillas = 200), bruto = 30000)$gastos_salud_lentes, 60)
})
