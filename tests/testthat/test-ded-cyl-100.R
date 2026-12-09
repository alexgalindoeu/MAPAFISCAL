# Castilla y León al 100 % (2026-12-09): arts. 4 (discapacidad del nacido, partos múltiples, gastos de
# adopción, Bono Nacimiento), 6 (residencias públicas), 7 (alquiler rural con ayudas, vivienda joven en
# el medio rural, rehabilitaciones), 9 (patrimonio, movilidad con la DA 58.ª) y la DT 5.ª del DL 1/2008.
# Cálculos a mano en docs/03_casos_validacion.md, sección «Castilla y León al 100 %».

dcl <- function(edad = 30, bruto = 20000, ...) {
  p <- persona("d1", "declarante", edad, trabajo = list(dinerarias = bruto, cotizaciones_ss = round(bruto * 0.0635)))
  a <- list(...); for (k in names(a)) p[[k]] <- a[[k]]
  p
}
hcl <- function(id, edad, nacido = FALSE, disc = "no", ...) {
  h <- persona(id, "descendiente", edad, discapacidad = disc, nacido_en_ejercicio = nacido)
  a <- list(...); for (k in names(a)) h[[k]] <- a[[k]]
  h
}
ded_cl <- function(miembros, uf = "monoparental", modo = "individual", ...) {
  liquidar(nuevo_hogar("cl100", "ES-CL", miembros, tipo_unidad_familiar = uf, ...), modo = modo)$deducciones_autonomicas$detalle
}

test_that("CyL art. 4.3: el nacido con discapacidad >= 33 % duplica; reconocida después, el incremento", {
  expect_equal(ded_cl(list(dcl(), hcl("h1", 0, TRUE)))$nacimiento_adopcion, 1010)
  expect_equal(ded_cl(list(dcl(), hcl("h1", 0, TRUE, disc = "33_64")))$nacimiento_adopcion, 2020)
  # segundo hijo (el primero ya tiene 6 años) con discapacidad: 1.475 x 2
  expect_equal(ded_cl(list(dcl(), hcl("h1", 6), hcl("h2", 0, TRUE, disc = "65_mas")))$nacimiento_adopcion, 1475 * 2)
  # hijo de 2 años cuya discapacidad se reconoce este año: una vez más el importe del primer hijo
  d <- ded_cl(list(dcl(), hcl("h1", 2, disc = "33_64", discapacidad_reconocida_posterior = TRUE)))
  expect_equal(d$nacimiento_adopcion, 1010)
  # a los cinco años ya no (antes de que cumpla cinco)
  expect_null(ded_cl(list(dcl(), hcl("h1", 5, disc = "33_64", discapacidad_reconocida_posterior = TRUE)))$nacimiento_adopcion)
  # medio rural (<= 5.000 hab.): 1.420 x 2
  h <- nuevo_hogar("cl100", "ES-CL", list(dcl(), hcl("h1", 0, TRUE, disc = "33_64")),
                   tipo_unidad_familiar = "monoparental", municipio_habitantes = 1800)
  expect_equal(liquidar(h)$deducciones_autonomicas$detalle$nacimiento_adopcion_medio_rural, 2840)
})

test_that("CyL art. 10.3.c: con el Bono Nacimiento concedido por un hijo no hay deducción por él", {
  expect_null(ded_cl(list(dcl(), hcl("h1", 0, TRUE, ayuda_nacimiento_cyl = TRUE)))$nacimiento_adopcion)
  # hermano mayor sin ayuda: sigue su deducción (segundo hijo en orden: el mayor es el primero)
  d <- ded_cl(list(dcl(), hcl("h1", 0, TRUE, ayuda_nacimiento_cyl = TRUE), hcl("h2", 0, TRUE)))
  expect_equal(d$nacimiento_adopcion, 1475)   # el orden cuenta a los dos hijos: 1.º 1.010, 2.º 1.475; solo el sin ayuda
  expect_null(d$partos_adopciones_multiples)  # con uno solo contado no hay parto múltiple
})

test_that("CyL art. 4.4: partos o adopciones múltiples (50 % con dos, 100 % con tres o más) y 901 €", {
  g2 <- list(dcl(), hcl("h1", 0, TRUE), hcl("h2", 0, TRUE))
  d <- ded_cl(g2)
  expect_equal(d$nacimiento_adopcion, 1010 + 1475)
  expect_equal(d$partos_adopciones_multiples, 0.5 * (1010 + 1475))   # 1.242,50
  d3 <- ded_cl(c(g2, list(hcl("h3", 0, TRUE))))
  expect_equal(d3$nacimiento_adopcion, 1010 + 1475 + 2351)
  expect_equal(d3$partos_adopciones_multiples, 1010 + 1475 + 2351)  # 100 %
  # nacimientos independientes en doce meses: uno de 2024 (flag) y otro de 2025 -> 50 % de la de 2025
  d12 <- ded_cl(list(dcl(), hcl("h1", 1, nacimiento_12_meses = TRUE), hcl("h2", 0, TRUE)))
  expect_equal(d12$nacimiento_adopcion, 1475)
  expect_equal(d12$partos_adopciones_multiples, 737.5)
  # sin el flag, el hijo de 2024 no cuenta
  expect_null(ded_cl(list(dcl(), hcl("h1", 1), hcl("h2", 0, TRUE)))$partos_adopciones_multiples)
  # 901 € los dos años siguientes: una vez por parto, a mitades entre los dos progenitores en individual
  par <- list(dcl(), persona("d2", "conyuge", 31, trabajo = list(dinerarias = 20000, cotizaciones_ss = 1270)),
              hcl("h1", 1, parto_multiple_anterior = TRUE), hcl("h2", 1, parto_multiple_anterior = TRUE))
  expect_equal(ded_cl(par, uf = "biparental")$partos_multiples_901, 450.5)
  expect_equal(ded_cl(par, uf = "biparental", modo = "conjunta")$partos_multiples_901, 901)
  expect_null(ded_cl(list(dcl(), hcl("h1", 1)))$partos_multiples_901)
})

test_that("CyL art. 4.5: gastos de adopción, 784 € (nacional) o 3.625 € (internacional), compatibles con el nacimiento", {
  d <- ded_cl(list(dcl(), hcl("h1", 5, TRUE, adopcion_inscrita = TRUE)))
  expect_equal(d$gastos_adopcion, 784)
  expect_equal(d$nacimiento_adopcion, 1010)
  d <- ded_cl(list(dcl(), hcl("h1", 3, TRUE, adopcion_internacional = TRUE)))
  expect_equal(d$gastos_adopcion_internacional, 3625)
  expect_null(d[["gastos_adopcion"]])
  # con el Bono Nacimiento, ninguna
  expect_null(ded_cl(list(dcl(), hcl("h1", 5, TRUE, adopcion_inscrita = TRUE, ayuda_nacimiento_cyl = TRUE)))$gastos_adopcion)
  # dos progenitores en individual: a partes iguales
  par <- list(dcl(), persona("d2", "conyuge", 31, trabajo = list(dinerarias = 20000, cotizaciones_ss = 1270)),
              hcl("h1", 5, TRUE, adopcion_inscrita = TRUE))
  expect_equal(ded_cl(par, uf = "biparental")$gastos_adopcion, 392)
})

test_that("CyL art. 6: no vale para quien es usuario de una residencia pública o concertada", {
  mk <- function(...) ded_cl(list(dcl(edad = 70, bruto = 18000, discapacidad = "65_mas", ...)), uf = "ninguna")
  expect_equal(mk()$contribuyente_discapacidad_65_grado_65, 656)
  expect_null(mk(usuario_residencia_publica = TRUE)$contribuyente_discapacidad_65_grado_65)
})

test_that("CyL art. 7.4 y 7.5: alquiler de jóvenes, 20 %/459 € o 25 %/612 € en el medio rural, menos las ayudas", {
  mk <- function(...) ded_cl(list(dcl(alquiler_vivienda_pagos = 6000, ...)), uf = "ninguna")
  expect_equal(mk()$arrendamiento_vivienda_habitual_joven, 459)
  d <- mk(vivienda_municipio_rural_cyl = TRUE)
  expect_equal(d$arrendamiento_vivienda_habitual_joven_medio_rural, 612)
  expect_null(d[["arrendamiento_vivienda_habitual_joven"]])    # se aplica la mayor
  # ayudas de 5.800 €: solo 6.000 − 5.800 = 200 €
  expect_equal(mk(vivienda_municipio_rural_cyl = TRUE, ayudas_alquiler_vivienda = 5800)$arrendamiento_vivienda_habitual_joven, 200)
  # general con ayudas de 5.900 €: 100 €
  expect_equal(mk(ayudas_alquiler_vivienda = 5900)$arrendamiento_vivienda_habitual_joven, 100)
  # ayudas por encima del alquiler: nada
  expect_null(mk(ayudas_alquiler_vivienda = 6000)$arrendamiento_vivienda_habitual_joven)
})

test_that("CyL art. 7.1: vivienda de jóvenes en el medio rural, 15 % hasta 10.000 €, con todos sus requisitos", {
  flags <- list(primera_vivienda = TRUE, vivienda_nueva_construccion = TRUE, vivienda_municipio_rural_cyl = TRUE,
                vivienda_valor_menor_150000 = TRUE, vivienda_desde_2023 = TRUE, patrimonio_aumenta_inversion = TRUE)
  mk <- function(fl = flags, pagos = 12000, edad = 30, bruto = 20000)
    ded_cl(list(do.call(dcl, c(list(edad = edad, bruto = bruto, pagos_vivienda_joven_rural_cyl = pagos), fl))), uf = "ninguna")
  expect_equal(mk()$adquisicion_rehabilitacion_vivienda_joven_rural, 1500)            # 15 % de 10.000
  expect_equal(mk(pagos = 4000)$adquisicion_rehabilitacion_vivienda_joven_rural, 600)
  for (f in names(flags)) {                                                        # falta cualquiera de los requisitos
    fl <- flags; fl[[f]] <- FALSE
    expect_null(mk(fl)$adquisicion_rehabilitacion_vivienda_joven_rural, info = f)
  }
  expect_null(mk(edad = 36)$adquisicion_rehabilitacion_vivienda_joven_rural)         # menos de 36 años
  expect_null(mk(bruto = 30000)$adquisicion_rehabilitacion_vivienda_joven_rural)     # base − mínimo > 18.900 (art. 10.1)
})

test_that("CyL art. 7.2, 7.3 y DT 5.ª: rehabilitaciones y vivienda de nueva construcción, sin límite de base en 7.2 y 7.3", {
  # 80.000 € de sueldo: ni el art. 7.2 ni el 7.3 llevan el límite del art. 10.1
  d <- ded_cl(list(dcl(bruto = 80000, rehabilitacion_subvencionada_cyl = 25000)), uf = "ninguna")
  expect_equal(d$rehabilitacion_subvencionada, 3000)                       # 15 % de 20.000
  al <- list(rehabilitada_municipio_rural_cyl = TRUE, rehabilitada_valor_menor_150000 = TRUE, rehabilitada_alquiler_cumple_cyl = TRUE)
  d <- ded_cl(list(do.call(dcl, c(list(bruto = 80000, rehabilitacion_alquiler_rural_cyl = 30000), al))), uf = "ninguna")
  expect_equal(d$rehabilitacion_medio_rural_alquiler, 3000)
  al$rehabilitada_alquiler_cumple_cyl <- FALSE
  expect_null(ded_cl(list(do.call(dcl, c(list(bruto = 80000, rehabilitacion_alquiler_rural_cyl = 30000), al))), uf = "ninguna")$rehabilitacion_medio_rural_alquiler)
  # DT 5.ª: 7,5 % de 9.040 = 678
  d <- ded_cl(list(dcl(bruto = 80000, pagos_vivienda_nueva_construccion_cyl = 10000, primera_vivienda = TRUE,
                       vivienda_visado_2011_2012 = TRUE)), uf = "ninguna")
  expect_equal(d$vivienda_nueva_construccion, 678)
  expect_null(ded_cl(list(dcl(bruto = 80000, pagos_vivienda_nueva_construccion_cyl = 10000, primera_vivienda = TRUE)),
                     uf = "ninguna")$vivienda_nueva_construccion)
})

test_that("CyL art. 9.a-b: patrimonio histórico y natural, dentro del 10 % de la base liquidable compartido con las donaciones", {
  l <- liquidar(nuevo_hogar("cl100", "ES-CL", list(dcl(inversion_patrimonio_cyl = 500))))
  expect_equal(l$deducciones_autonomicas$detalle$recuperacion_patrimonio_historico_natural, 75)
  l <- liquidar(nuevo_hogar("cl100", "ES-CL", list(dcl(inversion_patrimonio_cyl = 5000, donativos_fundaciones_cyl = 1000))))
  bl <- l$base_liquidable_general + l$base_liquidable_ahorro
  det <- l$deducciones_autonomicas$detalle
  expect_equal(det$recuperacion_patrimonio_historico_natural, round(0.15 * 0.10 * bl, 2))
  expect_null(det$donaciones_fundaciones_cyl)       # el tope del 10 % ya está agotado
})

test_that("CyL art. 9.g: la deducción estatal de la DA 58.ª minora los 4.000 € y el motor la calcula", {
  mk <- function(...) {
    l <- liquidar(nuevo_hogar("cl100", "ES-CL", list(dcl(...))))
    list(aut = l$deducciones_autonomicas$detalle$movilidad_sostenible, est = l$deducciones_estatales$detalle,
         tot_est = l$deducciones_estatales$total_estatal)
  }
  # sin la estatal: 15 % de 30.000 = 4.500 -> 4.000
  expect_equal(mk(adquisicion_vehiculo_electrico = 30000)$aut, 4000)
  # con la estatal (15 % de min(20.000; 30.000) = 3.000): 4.000 − 3.000 = 1.000
  r <- mk(adquisicion_vehiculo_electrico = 30000, vehiculo_da58 = TRUE)
  expect_equal(r$aut, 1000); expect_equal(r$est$vehiculo_electrico, 3000)
  # con 5.000 € de ayudas la base estatal sigue en 20.000 (25.000 > 20.000)
  expect_equal(mk(adquisicion_vehiculo_electrico = 30000, vehiculo_da58 = TRUE, ayudas_vehiculo_electrico = 5000)$est$vehiculo_electrico, 3000)
  # con 12.000 € de vehículo y 2.000 de ayudas: 15 % de 10.000 = 1.500; autonómica min(15 % de 12.000 = 1.800; 4.000 − 1.500)
  r <- mk(adquisicion_vehiculo_electrico = 12000, vehiculo_da58 = TRUE, ayudas_vehiculo_electrico = 2000)
  expect_equal(r$est$vehiculo_electrico, 1500); expect_equal(r$aut, 1800)
  # estatal ya aplicada en otro ejercicio (pago a cuenta): minora igual, pero no se calcula otra vez
  r <- mk(adquisicion_vehiculo_electrico = 30000, deduccion_da58_otro_ejercicio = 2000)
  expect_equal(r$aut, 2000); expect_null(r$est$vehiculo_electrico)
  # puntos de recarga: 15 % de min(5.000; 4.000) = 600, solo estatal
  r <- mk(recarga_vehiculo_electrico = 5000)
  expect_equal(r$est$recarga_vehiculo_electrico, 600); expect_equal(r$tot_est, 600)
  # la estatal se resta de la cuota íntegra estatal
  l0 <- liquidar(nuevo_hogar("cl100", "ES-CL", list(dcl())))
  l1 <- liquidar(nuevo_hogar("cl100", "ES-CL", list(dcl(adquisicion_vehiculo_electrico = 30000, vehiculo_da58 = TRUE))))
  expect_equal(l0$cuota_liquida_estatal - l1$cuota_liquida_estatal, min(3000, l0$cuota_liquida_estatal), tolerance = 0.01)
})
