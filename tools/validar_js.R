# Genera casos.json: hogares en forma JS + su liquidación de referencia (motor R).
# Se compara contra el motor JS en tools/validar_js.html.
source("R/cargar.R"); irpfsim_cargar(".")

# Cada caso: función que devuelve list(js = <hogar en forma JS>, hogar = <irpfsim_hogar>)
casos <- list()
add <- function(id, territorio, uf, fnum, miembros_r, miembros_js, municipio = NULL, despoblada = FALSE,
                fn_reciente = FALSE, titulo_mono = "no", ejercicio = 2025, parto_multiple = FALSE, nivel = "riesgo", meses_fn = NULL) {
  h <- nuevo_hogar(id, territorio, miembros_r, ejercicio, tipo_unidad_familiar = uf, familia_numerosa = fnum,
                   municipio_habitantes = municipio, zona_despoblada = despoblada,
                   familia_numerosa_reciente = fn_reciente, titulo_monoparental = titulo_mono,
                   parto_multiple = parto_multiple, nivel_despoblacion = nivel)
  js <- list(territorio = territorio, ejercicio = ejercicio, tipoUnidadFamiliar = uf,
             familiaNumerosa = fnum, miembros = miembros_js)
  if (!is.null(municipio)) js$municipioHabitantes <- municipio
  if (despoblada) js$zonaDespoblada <- TRUE
  if (nivel != "riesgo") js$nivelDespoblacion <- nivel
  if (fn_reciente) js$familiaNumerosaReciente <- TRUE
  if (titulo_mono != "no") js$tituloMonoparental <- titulo_mono
  if (parto_multiple) js$partoMultiple <- TRUE
  if (!is.null(meses_fn)) { h$meses_familia_numerosa <- meses_fn; js$mesesFamiliaNumerosa <- meses_fn }
  casos[[id]] <<- list(js = js, liq = liquidar(h))
}

# 1. soltero trabajo, varios territorios
for (t in c("ES-MD","ES-CT","ES-AN","ES-EX","ES-VC","ES-PV-BI","ES-PV-SS","ES-NC")) {
  add(paste0("soltero30_", t), t, "ninguna", "no",
      list(persona("d1","declarante",35, trabajo=list(dinerarias=30000, cotizaciones_ss=1905), retenciones=3500)),
      list(list(id="d1", rol="declarante", edad=35, trabajo=list(dinerarias=30000, cotizacionesSs=1905), retenciones=3500)))
}
# 2. pareja 2 hijos, un perceptor, común y foral
for (t in c("ES-MD","ES-PV-BI","ES-NC")) {
  add(paste0("pareja2h_", t), t, "biparental", "no",
      list(persona("d1","declarante",40, trabajo=list(dinerarias=45000, cotizaciones_ss=2857),
                   capital_mobiliario=list(dividendos=2000, intereses=500), retenciones=8000),
           persona("d2","conyuge",38, trabajo=list(dinerarias=20000, cotizaciones_ss=1270), retenciones=2000),
           persona("h1","descendiente",8), persona("h2","descendiente",4)),
      list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=45000,cotizacionesSs=2857),
                capitalMobiliario=list(dividendos=2000, intereses=500), retenciones=8000),
           list(id="d2",rol="conyuge",edad=38, trabajo=list(dinerarias=20000,cotizacionesSs=1270), retenciones=2000),
           list(id="h1",rol="descendiente",edad=8), list(id="h2",rol="descendiente",edad=4)))
}
# 3. DT9a
add("dt9_ct", "ES-CT", "ninguna", "no",
    list(persona("d1","declarante",70, trabajo=list(dinerarias=18000),
      ganancias=list(list(valor_transmision=50000, valor_adquisicion=10000, fecha_adquisicion="1990-06-01",
                          fecha_transmision="2025-03-01", tipo_elemento="accion_cotizada", es_transmision=TRUE)),
      retenciones=1500)),
    list(list(id="d1",rol="declarante",edad=70, trabajo=list(dinerarias=18000),
      ganancias=list(list(valorTransmision=50000, valorAdquisicion=10000, fechaAdquisicion="1990-06-01",
                          fechaTransmision="2025-03-01", tipoElemento="accion_cotizada", esTransmision=TRUE)),
      retenciones=1500)))
# 4. previsión social
add("prevsoc_md", "ES-MD", "ninguna", "no",
    list(persona("d1","declarante",45, trabajo=list(dinerarias=60000, cotizaciones_ss=3810),
      prevision_social=list(aportacion_individual=1500, contribucion_empresarial=8500))),
    list(list(id="d1",rol="declarante",edad=45, trabajo=list(dinerarias=60000,cotizacionesSs=3810),
      previsionSocial=list(aportacionIndividual=1500, contribucionEmpresarial=8500))))
# 5. Madrid alquiler joven + Andalucía monoparental+nacimiento
add("md_alquiler", "ES-MD", "ninguna", "no",
    list(persona("d1","declarante",30, trabajo=list(dinerarias=27000, cotizaciones_ss=1714), alquiler_vivienda_pagos=9000)),
    list(list(id="d1",rol="declarante",edad=30, trabajo=list(dinerarias=27000,cotizacionesSs=1714), alquilerViviendaPagos=9000)))
# Madrid art. 8: el alquiler tiene que superar el 20 % de la base imponible (23.286 € -> 4.657,20 €)
add("md_alquiler_bajo", "ES-MD", "ninguna", "no",
    list(persona("d1","declarante",30, trabajo=list(dinerarias=27000, cotizaciones_ss=1714), alquiler_vivienda_pagos=4000)),
    list(list(id="d1",rol="declarante",edad=30, trabajo=list(dinerarias=27000,cotizacionesSs=1714), alquilerViviendaPagos=4000)))
add("md_alquiler_umbral", "ES-MD", "ninguna", "no",
    list(persona("d1","declarante",30, trabajo=list(dinerarias=27000, cotizaciones_ss=1714), alquiler_vivienda_pagos=4657.20)),
    list(list(id="d1",rol="declarante",edad=30, trabajo=list(dinerarias=27000,cotizacionesSs=1714), alquilerViviendaPagos=4657.20)))
# C. Valenciana ad): deporte (DL 1/2026): 30 % general, 100 % con 80 años, límite reducido entre 54.000 y 60.000
add("vc_deporte", "ES-VC", "ninguna", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=30000, cotizaciones_ss=1905), gastos_deporte=400)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=30000,cotizacionesSs=1905), gastosDeporte=400)))
add("vc_deporte_80", "ES-VC", "ninguna", "no",
    list(persona("d1","declarante",80, trabajo=list(dinerarias=30000, cotizaciones_ss=1905), gastos_deporte=100)),
    list(list(id="d1",rol="declarante",edad=80, trabajo=list(dinerarias=30000,cotizacionesSs=1905), gastosDeporte=100)))
add("vc_deporte_taper", "ES-VC", "ninguna", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=63000, cotizaciones_ss=4000.5), gastos_deporte=400)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=63000,cotizacionesSs=4000.5), gastosDeporte=400)))
# Edad de 65 y 75 años: criterio de la AEAT («igual o superior a 65/75»): 65 y 75 cumplidos cuentan
add("md_edad_65", "ES-MD", "ninguna", "no",
    list(persona("d1","declarante",65, trabajo=list(dinerarias=30000, cotizaciones_ss=1905))),
    list(list(id="d1",rol="declarante",edad=65, trabajo=list(dinerarias=30000,cotizacionesSs=1905))))
add("md_edad_75_asc_75", "ES-MD", "ninguna", "no",
    list(persona("d1","declarante",75, trabajo=list(dinerarias=30000, cotizaciones_ss=1905)),
         persona("a1","ascendiente",75, rentas_propias=0)),
    list(list(id="d1",rol="declarante",edad=75, trabajo=list(dinerarias=30000,cotizacionesSs=1905)),
         list(id="a1",rol="ascendiente",edad=75, rentasPropias=0)))
add("an_mono", "ES-AN", "monoparental", "no",
    list(persona("d1","declarante",32, trabajo=list(dinerarias=24000, cotizaciones_ss=1524)),
         persona("h1","descendiente",0, nacido_en_ejercicio=TRUE)),
    list(list(id="d1",rol="declarante",edad=32, trabajo=list(dinerarias=24000,cotizacionesSs=1524)),
         list(id="h1",rol="descendiente",edad=0, nacidoEnEjercicio=TRUE)))
# 5b. C. Valenciana 2+ hijos (deducción % cuota autonómica + material escolar)
add("vc_2hijos", "ES-VC", "monoparental", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=26000, cotizaciones_ss=1651)),
         persona("h1","descendiente",6), persona("h2","descendiente",9)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=26000,cotizacionesSs=1651)),
         list(id="h1",rol="descendiente",edad=6), list(id="h2",rol="descendiente",edad=9)))

# 5c. Cataluña — deducciones (rehabilitación + donativos I+D+i con tope de cuota + ángel inversor)
add("ct_deducciones", "ES-CT", "ninguna", "no",
    list(persona("d1","declarante",45, trabajo=list(dinerarias=50000, cotizaciones_ss=3175),
                 rehabilitacion_vivienda_pagos=6000, donativos_investigacion=800,
                 inversion_angel_inversor=10000)),
    list(list(id="d1",rol="declarante",edad=45, trabajo=list(dinerarias=50000,cotizacionesSs=3175),
              rehabilitacionViviendaPagos=6000, donativosInvestigacion=800,
              inversionAngelInversor=10000)))

# 5d. Galicia — nacimiento por orden (renta baja) + familias dos hijos + libros
# 3a1. Galicia (cotejo #16) — familia numerosa con 4 hijos, uno con discapacidad >= 65 %:
# (250 + 2 x 250) x 2 = 1.500 €, prorrateado entre los progenitores en individual
add("ga_fn_4_disc", "ES-GA", "biparental", "general",
    list(persona("d1","declarante",45, trabajo=list(dinerarias=60000, cotizaciones_ss=3810)),
         persona("d2","conyuge",43, trabajo=list(dinerarias=30000, cotizaciones_ss=1905)),
         persona("h1","descendiente",2, discapacidad="65_mas"), persona("h2","descendiente",5),
         persona("h3","descendiente",8), persona("h4","descendiente",11)),
    list(list(id="d1",rol="declarante",edad=45, trabajo=list(dinerarias=60000,cotizacionesSs=3810)),
         list(id="d2",rol="conyuge",edad=43, trabajo=list(dinerarias=30000,cotizacionesSs=1905)),
         list(id="h1",rol="descendiente",edad=2, discapacidad="65_mas"), list(id="h2",rol="descendiente",edad=5),
         list(id="h3",rol="descendiente",edad=8), list(id="h4",rol="descendiente",edad=11)))
# 3a2. Galicia (cotejo #16) — alquiler de un joven con discapacidad 33-64 %: base imponible
# 21.412 <= 22.000; 10 % de 4.000 = 400 -> 300, duplicado = 600 €
add("ga_alquiler_disc", "ES-GA", "ninguna", "no",
    list(persona("d1","declarante",30, discapacidad="33_64",
                 trabajo=list(dinerarias=25000, cotizaciones_ss=1588), alquiler_vivienda_pagos=4000)),
    list(list(id="d1",rol="declarante",edad=30, discapacidad="33_64",
              trabajo=list(dinerarias=25000,cotizacionesSs=1588), alquilerViviendaPagos=4000)))
# 3a3. Galicia (cotejo #16) — cuidado de dos hijos de <= 3 años con los dos progenitores
# trabajando (30 % de 3.000 = 900 -> 600) y libros de un hijo de 8 años (15 % de 600 = 90)
add("ga_cuidado_libros", "ES-GA", "biparental", "no",
    list({d <- persona("d1","declarante",36, trabajo=list(dinerarias=34000, cotizaciones_ss=2159));
          d$gastos_cuidado_hijos <- 3000; d},
         persona("d2","conyuge",35, trabajo=list(dinerarias=26000, cotizaciones_ss=1651)),
         persona("h1","descendiente",1), persona("h2","descendiente",3),
         {h <- persona("h3","descendiente",8); h$gastos_libros_texto <- 600; h}),
    list(list(id="d1",rol="declarante",edad=36, trabajo=list(dinerarias=34000,cotizacionesSs=2159),
              gastosCuidadoHijos=3000),
         list(id="d2",rol="conyuge",edad=35, trabajo=list(dinerarias=26000,cotizacionesSs=1651)),
         list(id="h1",rol="descendiente",edad=1), list(id="h2",rol="descendiente",edad=3),
         list(id="h3",rol="descendiente",edad=8, gastosLibrosTexto=600)))

add("ga_familia", "ES-GA", "monoparental", "no",
    list(persona("d1","declarante",34, trabajo=list(dinerarias=24000, cotizaciones_ss=1524)),
         persona("h1","descendiente",0, nacido_en_ejercicio=TRUE),
         persona("h2","descendiente",8, gastos_libros_texto=200)),
    list(list(id="d1",rol="declarante",edad=34, trabajo=list(dinerarias=24000,cotizacionesSs=1524)),
         list(id="h1",rol="descendiente",edad=0, nacidoEnEjercicio=TRUE),
         list(id="h2",rol="descendiente",edad=8, gastosLibrosTexto=200)))

# 5e. Castilla y León — discapacidad + cuidado hijos
# 3b0. Castilla y León (cotejo #16) — familia numerosa con 7 descendientes, uno con
# discapacidad >= 65 %: 2.500 + 2 x 1.000 (6.º y 7.º) + 600 = 5.100 €, prorrateado en individual
add("cyl_fn_7", "ES-CL", "biparental", "especial",
    c(list(persona("d1","declarante",46, trabajo=list(dinerarias=90000, cotizaciones_ss=5715)),
           persona("d2","conyuge",44, trabajo=list(dinerarias=60000, cotizaciones_ss=3810)),
           persona("h1","descendiente",4, discapacidad="65_mas")),
      lapply(2:7, function(i) persona(paste0("h", i), "descendiente", 2 * i + 1))),
    c(list(list(id="d1",rol="declarante",edad=46, trabajo=list(dinerarias=90000,cotizacionesSs=5715)),
           list(id="d2",rol="conyuge",edad=44, trabajo=list(dinerarias=60000,cotizacionesSs=3810)),
           list(id="h1",rol="descendiente",edad=4, discapacidad="65_mas")),
      lapply(2:7, function(i) list(id=paste0("h", i), rol="descendiente", edad=2 * i + 1))))

add("cyl_disc", "ES-CL", "ninguna", "no",
    list({p <- persona("d1","declarante",70, discapacidad="65_mas",
                       trabajo=list(dinerarias=20000, cotizaciones_ss=1270)); p}),
    list(list(id="d1",rol="declarante",edad=70, discapacidad="65_mas",
              trabajo=list(dinerarias=20000, cotizacionesSs=1270))))

# 5f. Canarias — familia monoparental + guardería + nacimiento prorrateado
add("cn_familia", "ES-CN", "biparental", "no",
    list(persona("d1","declarante",34, trabajo=list(dinerarias=25000, cotizaciones_ss=1587)),
         persona("d2","conyuge",33, trabajo=list(dinerarias=20000, cotizaciones_ss=1270)),
         {h <- persona("h1","descendiente",1); h$gastos_guarderia <- 4000; h},
         persona("h2","descendiente",0, nacido_en_ejercicio=TRUE)),
    list(list(id="d1",rol="declarante",edad=34, trabajo=list(dinerarias=25000,cotizacionesSs=1587)),
         list(id="d2",rol="conyuge",edad=33, trabajo=list(dinerarias=20000,cotizacionesSs=1270)),
         list(id="h1",rol="descendiente",edad=1, gastosGuarderia=4000),
         list(id="h2",rol="descendiente",edad=0, nacidoEnEjercicio=TRUE)))

# 5g. Región de Murcia — guardería + material escolar + conciliación (cuotas SS empleada hogar)
add("mc_familia", "ES-MC", "monoparental", "no",
    list({d <- persona("d1","declarante",38, trabajo=list(dinerarias=28000, cotizaciones_ss=1778));
          d$cuotas_ss_empleada_hogar <- 3000; d},
         {h <- persona("h1","descendiente",1); h$gastos_guarderia <- 6000; h},
         persona("h2","descendiente",8)),
    list(list(id="d1",rol="declarante",edad=38, trabajo=list(dinerarias=28000,cotizacionesSs=1778),
              cuotasSsEmpleadaHogar=3000),
         list(id="h1",rol="descendiente",edad=1, gastosGuarderia=6000),
         list(id="h2",rol="descendiente",edad=8)))

# 5h. Aragón — mayores de 70 + cuidado de personas dependientes (ascendiente >= 75)
add("ar_dependientes", "ES-AR", "ninguna", "no",
    list(persona("d1","declarante",72, trabajo=list(dinerarias=19000, cotizaciones_ss=0)),
         persona("a1","ascendiente",82)),
    list(list(id="d1",rol="declarante",edad=72, trabajo=list(dinerarias=19000, cotizacionesSs=0)),
         list(id="a1",rol="ascendiente",edad=82)))

# 5i. Extremadura — material escolar + cuidado de hijos + familiar con discapacidad
add("ex_familia", "ES-EX", "monoparental", "no",
    list({d <- persona("d1","declarante",40, trabajo=list(dinerarias=24000, cotizaciones_ss=1524));
          d$gastos_cuidado_hijos <- 5000; d},
         persona("h1","descendiente",8),
         persona("h2","descendiente",12, discapacidad="65_mas")),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=24000,cotizacionesSs=1524),
              gastosCuidadoHijos=5000),
         list(id="h1",rol="descendiente",edad=8),
         list(id="h2",rol="descendiente",edad=12, discapacidad="65_mas")))

# 5j. Illes Balears — nacimiento + libros de texto + conciliación < 6 años
add("ib_familia", "ES-IB", "monoparental", "no",
    list({d <- persona("d1","declarante",34, trabajo=list(dinerarias=30000, cotizaciones_ss=1905));
          d$gastos_conciliacion_menores <- 2000; d},
         {h <- persona("h1","descendiente",4); h$gastos_libros_texto <- 300; h},
         persona("h2","descendiente",0, nacido_en_ejercicio=TRUE)),
    list(list(id="d1",rol="declarante",edad=34, trabajo=list(dinerarias=30000,cotizacionesSs=1905),
              gastosConciliacionMenores=2000),
         list(id="h1",rol="descendiente",edad=4, gastosLibrosTexto=300),
         list(id="h2",rol="descendiente",edad=0, nacidoEnEjercicio=TRUE)))

# 5k. Asturias — cuidado de descendientes <= 25 + gastos 0-3 + monoparental
add("as_familia", "ES-AS", "monoparental", "no",
    list({d <- persona("d1","declarante",38, trabajo=list(dinerarias=24000, cotizaciones_ss=1524)); d},
         {h <- persona("h1","descendiente",1); h$gastos_guarderia <- 4000; h},
         persona("h2","descendiente",15)),
    list(list(id="d1",rol="declarante",edad=38, trabajo=list(dinerarias=24000,cotizacionesSs=1524)),
         list(id="h1",rol="descendiente",edad=1, gastosGuarderia=4000),
         list(id="h2",rol="descendiente",edad=15)))

# 5l. Cantabria — enfermedad + guardería + monoparental (límites sobre base − MPF)
add("cb_familia", "ES-CB", "monoparental", "no",
    list({d <- persona("d1","declarante",40, trabajo=list(dinerarias=26000, cotizaciones_ss=1651));
          d$gastos_enfermedad <- 8000; d},
         {h <- persona("h1","descendiente",1); h$gastos_guarderia <- 3000; h}),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=26000,cotizacionesSs=1651),
              gastosEnfermedad=8000),
         list(id="h1",rol="descendiente",edad=1, gastosGuarderia=3000)))

# 5m. La Rioja — internet + luz/gas jóvenes emancipados + deporte
add("ri_joven", "ES-RI", "ninguna", "no",
    list({d <- persona("d1","declarante",30, trabajo=list(dinerarias=18000, cotizaciones_ss=1143));
          d$gastos_internet <- 600; d$gastos_luz_gas <- 2000; d$gastos_deporte <- 1500; d}),
    list(list(id="d1",rol="declarante",edad=30, trabajo=list(dinerarias=18000, cotizacionesSs=1143),
              gastosInternet=600, gastosLuzGas=2000, gastosDeporte=1500)))

# 5m1. Castilla-La Mancha — contribuyente > 75 + cuidado de ascendiente > 75 + guardería
add("cm_mayores", "ES-CM", "ninguna", "no",
    list({d <- persona("d1","declarante",78, trabajo=list(dinerarias=17000, cotizaciones_ss=0)); d},
         persona("a1","ascendiente",90, rentas_propias=0)),
    list(list(id="d1",rol="declarante",edad=78, trabajo=list(dinerarias=17000, cotizacionesSs=0)),
         list(id="a1",rol="ascendiente",edad=90, rentasPropias=0)))

# 5m2. Comunitat Valenciana — monoparental + guardería < 3 + ascendiente > 75 + abono cultural
add("vc_familia2", "ES-VC", "monoparental", "no",
    list({d <- persona("d1","declarante",44, trabajo=list(dinerarias=27000, cotizaciones_ss=1714));
          d$gastos_abonos_culturales <- 400; d},
         {h <- persona("h1","descendiente",1); h$gastos_guarderia <- 3000; h},
         persona("a1","ascendiente",80, rentas_propias=0)),
    list(list(id="d1",rol="declarante",edad=44, trabajo=list(dinerarias=27000,cotizacionesSs=1714),
              gastosAbonosCulturales=400),
         list(id="h1",rol="descendiente",edad=1, gastosGuarderia=3000),
         list(id="a1",rol="ascendiente",edad=80, rentasPropias=0)))

# 5m0. Andalucía (cotejo #26) — alquiler con discapacidad, tope 1.500 € (no 1.200): base
# 24.222 € (<= 25.000, dentro del límite), 15 % de 12.000 = 1.800 -> topado a 1.500
add("an_alquiler_discapacidad", "ES-AN", "ninguna", "no",
    list({d <- persona("d1","declarante",30, discapacidad="33_64",
               trabajo=list(dinerarias=28000, cotizaciones_ss=1778)); d$alquiler_vivienda_pagos <- 12000; d}),
    list(list(id="d1",rol="declarante",edad=30, discapacidad="33_64",
              trabajo=list(dinerarias=28000,cotizacionesSs=1778), alquilerViviendaPagos=12000)))

# 5m1. Andalucía (cotejo #26) — parto múltiple en municipio despoblado: (400 + 200) x 3 hijos
# = 1.800 € (sustituye al general, no lo suma; el incremento de 200 € es por cada hijo)
add("an_nacimiento_multiple_despobl", "ES-AN", "monoparental", "no",
    list(persona("d1","declarante",34, trabajo=list(dinerarias=45000, cotizaciones_ss=2858)),
         persona("h1","descendiente",0, nacido_en_ejercicio=TRUE),
         persona("h2","descendiente",0, nacido_en_ejercicio=TRUE),
         persona("h3","descendiente",0, nacido_en_ejercicio=TRUE)),
    list(list(id="d1",rol="declarante",edad=34, trabajo=list(dinerarias=45000,cotizacionesSs=2858)),
         list(id="h1",rol="descendiente",edad=0, nacidoEnEjercicio=TRUE),
         list(id="h2",rol="descendiente",edad=0, nacidoEnEjercicio=TRUE),
         list(id="h3",rol="descendiente",edad=0, nacidoEnEjercicio=TRUE)),
    municipio = 2000, despoblada = TRUE, parto_multiple = TRUE)

# 5n0. Andalucía — monoparental + ascendiente > 75 + idiomas/informática + deporte
add("an_ascendiente", "ES-AN", "monoparental", "no",
    list({d <- persona("d1","declarante",45, trabajo=list(dinerarias=32000, cotizaciones_ss=2032));
          d$gastos_deporte <- 900; d},
         {h <- persona("h1","descendiente",10); h$gastos_idiomas_informatica <- 1500; h},
         persona("a1","ascendiente",80, rentas_propias=0)),
    list(list(id="d1",rol="declarante",edad=45, trabajo=list(dinerarias=32000,cotizacionesSs=2032),
              gastosDeporte=900),
         list(id="h1",rol="descendiente",edad=10, gastosIdiomasInformatica=1500),
         list(id="a1",rol="ascendiente",edad=80, rentasPropias=0)))

# 5n0a. Andalucía al 100 % (arts. 9, 10.1 víctimas, 11.5, 12, 17, 20, 21 y 22 Ley 5/2021)
# a) víctima de 45 años con alquiler + vivienda de menor de 35 no (45 años) + defensa jurídica,
#    donativos ecológicos e inversión en sociedades
add("an_victima_varias", "ES-AN", "ninguna", "no",
    list({d <- persona("d1","declarante",45, trabajo=list(dinerarias=22000, cotizaciones_ss=1397));
          d$alquiler_vivienda_pagos <- 6000; d$victima_violencia_terrorismo <- TRUE
          d$gastos_defensa_juridica_laboral <- 350; d$donativos_ecologicos_an <- 800
          d$inversion_nueva_creacion_an <- 30000; d$inversion_universidades_an <- 10000; d}),
    list(list(id="d1",rol="declarante",edad=45, trabajo=list(dinerarias=22000,cotizacionesSs=1397),
              alquilerViviendaPagos=6000, victimaViolenciaTerrorismo=TRUE, gastosDefensaJuridicaLaboral=350,
              donativosEcologicosAn=800, inversionNuevaCreacionAn=30000, inversionUniversidadesAn=10000)))
# b) vivienda: joven de 30 con 12.000 € (base 9.040) y protegida con 40 años
add("an_vivienda_joven", "ES-AN", "ninguna", "no",
    list({d <- persona("d1","declarante",30, trabajo=list(dinerarias=24000, cotizaciones_ss=1524));
          d$pagos_vivienda_habitual_an <- 12000; d}),
    list(list(id="d1",rol="declarante",edad=30, trabajo=list(dinerarias=24000,cotizacionesSs=1524),
              pagosViviendaHabitualAn=12000)))
add("an_vivienda_protegida", "ES-AN", "ninguna", "no",
    list({d <- persona("d1","declarante",40, trabajo=list(dinerarias=24000, cotizaciones_ss=1524));
          d$pagos_vivienda_habitual_an <- 6000; d$vivienda_protegida <- TRUE; d}),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=24000,cotizacionesSs=1524),
              pagosViviendaHabitualAn=6000, viviendaProtegida=TRUE)))
# c) nacimiento frente a familia numerosa especial (gana la FN) y adopción internacional (600 €,
#    sin la de nacimiento por ese hijo)
add("an_nacimiento_fn_especial", "ES-AN", "monoparental", "especial",
    list(persona("d1","declarante",36, trabajo=list(dinerarias=20000, cotizaciones_ss=1270)),
         persona("h1","descendiente",0, nacido_en_ejercicio=TRUE),
         persona("h2","descendiente",4), persona("h3","descendiente",7)),
    list(list(id="d1",rol="declarante",edad=36, trabajo=list(dinerarias=20000,cotizacionesSs=1270)),
         list(id="h1",rol="descendiente",edad=0, nacidoEnEjercicio=TRUE),
         list(id="h2",rol="descendiente",edad=4), list(id="h3",rol="descendiente",edad=7)))
add("an_adopcion_internacional", "ES-AN", "biparental", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=40000, cotizaciones_ss=2540)),
         persona("d2","conyuge",39, trabajo=list(dinerarias=30000, cotizaciones_ss=1905)),
         {h <- persona("h1","descendiente",0, nacido_en_ejercicio=TRUE); h$adopcion_internacional <- TRUE; h},
         persona("h2","descendiente",0, nacido_en_ejercicio=TRUE)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=40000,cotizacionesSs=2540)),
         list(id="d2",rol="conyuge",edad=39, trabajo=list(dinerarias=30000,cotizacionesSs=1905)),
         list(id="h1",rol="descendiente",edad=0, nacidoEnEjercicio=TRUE, adopcionInternacional=TRUE),
         list(id="h2",rol="descendiente",edad=0, nacidoEnEjercicio=TRUE)))
# d) cónyuge con discapacidad >= 65 % sin rentas (individual: 100 €; conjunta: art. 16, 150 €)
#    y cónyuge obligado a declarar (dos pagadores, 16.000 €)
add("an_conyuge_discapacidad", "ES-AN", "biparental", "no",
    list(persona("d1","declarante",50, trabajo=list(dinerarias=22000, cotizaciones_ss=1397)),
         persona("d2","conyuge",50, discapacidad="65_mas")),
    list(list(id="d1",rol="declarante",edad=50, trabajo=list(dinerarias=22000,cotizacionesSs=1397)),
         list(id="d2",rol="conyuge",edad=50, discapacidad="65_mas")))
add("an_conyuge_discapacidad_declara", "ES-AN", "biparental", "no",
    list(persona("d1","declarante",50, trabajo=list(dinerarias=22000, cotizaciones_ss=1397)),
         persona("d2","conyuge",50, discapacidad="65_mas",
                 trabajo=list(dinerarias=16000, cotizaciones_ss=1016, otros_pagadores=3000))),
    list(list(id="d1",rol="declarante",edad=50, trabajo=list(dinerarias=22000,cotizacionesSs=1397)),
         list(id="d2",rol="conyuge",edad=50, discapacidad="65_mas",
              trabajo=list(dinerarias=16000,cotizacionesSs=1016, otrosPagadores=3000))))

# 5n0b. Andalucía (cotejo #16) — el incremento por ascendiente solo cuenta al de > 75 con
# derecho al mínimo (no al de 70 con discapacidad ni al de 81 con 9.000 € de rentas) +
# ayuda doméstica, supuesto a) (hijo y rendimientos del trabajo)
add("an_asc_minimo", "ES-AN", "monoparental", "no",
    list({d <- persona("d1","declarante",46, trabajo=list(dinerarias=34000, cotizaciones_ss=2159));
          d$cuotas_ss_empleada_hogar <- 1800; d},
         persona("h1","descendiente",12),
         persona("a1","ascendiente",78),
         persona("a2","ascendiente",70, discapacidad="65_mas"),
         persona("a3","ascendiente",81, rentas_propias=9000)),
    list(list(id="d1",rol="declarante",edad=46, trabajo=list(dinerarias=34000,cotizacionesSs=2159),
              cuotasSsEmpleadaHogar=1800),
         list(id="h1",rol="descendiente",edad=12),
         list(id="a1",rol="ascendiente",edad=78, rentasPropias=0),
         list(id="a2",rol="ascendiente",edad=70, discapacidad="65_mas", rentasPropias=0),
         list(id="a3",rol="ascendiente",edad=81, rentasPropias=9000)))

# 5n0c. Andalucía (cotejo #16) — ayuda doméstica, supuesto b): titular de 77 años; el
# cónyuge no trabaja, así que el supuesto a) no se cumple
add("an_ayuda_75", "ES-AN", "biparental", "no",
    list({d <- persona("d1","declarante",77, capital_mobiliario=list(intereses=18000));
          d$cuotas_ss_empleada_hogar <- 2000; d},
         persona("d2","conyuge",72, capital_mobiliario=list(intereses=6000)),
         persona("h1","descendiente",20)),
    list(list(id="d1",rol="declarante",edad=77, capitalMobiliario=list(intereses=18000),
              cuotasSsEmpleadaHogar=2000),
         list(id="d2",rol="conyuge",edad=72, capitalMobiliario=list(intereses=6000)),
         list(id="h1",rol="descendiente",edad=20)))

# 5n0d. Andalucía (2026-11-27) — asistencia a personas con discapacidad (art. 18): pareja en
# la que solo trabaja uno (sale mejor la conjunta); hijo de 8 años con 65 % y ascendiente de
# 79 con 33-64 % sin ayuda de terceros: 2 x 100 = 200 € (apdo. 1); el hijo genera el mínimo
# por gastos de asistencia: 20 % de 1.500 = 300 € (apdo. 3; la ayuda doméstica no, el
# cónyuge no trabaja)
add("an_asistencia_discapacidad", "ES-AN", "biparental", "no",
    list({d <- persona("d1","declarante",47, trabajo=list(dinerarias=36000, cotizaciones_ss=2286));
          d$cuotas_ss_empleada_hogar <- 1500; d},
         persona("d2","conyuge",45),
         persona("h1","descendiente",8, discapacidad="65_mas"),
         persona("a1","ascendiente",79, discapacidad="33_64")),
    list(list(id="d1",rol="declarante",edad=47, trabajo=list(dinerarias=36000,cotizacionesSs=2286),
              cuotasSsEmpleadaHogar=1500),
         list(id="d2",rol="conyuge",edad=45),
         list(id="h1",rol="descendiente",edad=8, discapacidad="65_mas"),
         list(id="a1",rol="ascendiente",edad=79, discapacidad="33_64", rentasPropias=0)))

# 5n0e. Madrid (2026-11-27) — familias con dos o más descendientes e ingresos reducidos
# (art. 14): pareja con un sueldo de 22.000 € (base 18.603 <= 24.744), hijos de 6 y 9 años,
# 150 € de donativos (deducción estatal 120 €, 60 € en la parte autonómica); conjunta:
# 10 % · (361,17 − 60) = 30,12 €
add("md_dos_descendientes_ingresos", "ES-MD", "biparental", "no",
    list({d <- persona("d1","declarante",40, trabajo=list(dinerarias=22000, cotizaciones_ss=1397)); d$donativos <- 150; d},
         persona("d2","conyuge",38),
         persona("h1","descendiente",6), persona("h2","descendiente",9)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=22000,cotizacionesSs=1397), donativos=150),
         list(id="d2",rol="conyuge",edad=38),
         list(id="h1",rol="descendiente",edad=6), list(id="h2",rol="descendiente",edad=9)))

# 5n0f. Andalucía (2026-11-27) — familias con enfermedad celíaca (art. 22 quater): pareja con
# los dos sueldos (sale mejor la individual), cónyuge y un hijo celíacos, ascendiente celíaco de
# 82 años con 9.000 € de rentas (no da el mínimo): 2 x 100, 100 € en cada declaración
add("an_celiaquia", "ES-AN", "biparental", "no",
    list(persona("d1","declarante",41, trabajo=list(dinerarias=31000, cotizaciones_ss=1969)),
         persona("d2","conyuge",39, trabajo=list(dinerarias=26000, cotizaciones_ss=1651), enfermedad_celiaca=TRUE),
         persona("h1","descendiente",4, enfermedad_celiaca=TRUE), persona("h2","descendiente",8),
         persona("a1","ascendiente",82, rentas_propias=9000, enfermedad_celiaca=TRUE)),
    list(list(id="d1",rol="declarante",edad=41, trabajo=list(dinerarias=31000,cotizacionesSs=1969)),
         list(id="d2",rol="conyuge",edad=39, trabajo=list(dinerarias=26000,cotizacionesSs=1651), enfermedadCeliaca=TRUE),
         list(id="h1",rol="descendiente",edad=4, enfermedadCeliaca=TRUE), list(id="h2",rol="descendiente",edad=8),
         list(id="a1",rol="ascendiente",edad=82, rentasPropias=9000, enfermedadCeliaca=TRUE)))

# 5n0g. Andalucía (2026-11-27) — gastos veterinarios (art. 22 ter): pareja con los dos sueldos,
# 450 € de veterinario de uno (30 % = 135 -> 100) y 180 € del otro (54); y un soltero con
# 90.000 € (base 82.285 > 80.000): nada
add("an_veterinarios_pareja", "ES-AN", "biparental", "no",
    list(persona("d1","declarante",36, trabajo=list(dinerarias=29000, cotizaciones_ss=1842), gastos_veterinarios=450),
         persona("d2","conyuge",34, trabajo=list(dinerarias=24000, cotizaciones_ss=1524), gastos_veterinarios=180)),
    list(list(id="d1",rol="declarante",edad=36, trabajo=list(dinerarias=29000,cotizacionesSs=1842), gastosVeterinarios=450),
         list(id="d2",rol="conyuge",edad=34, trabajo=list(dinerarias=24000,cotizacionesSs=1524), gastosVeterinarios=180)))
# 5n0h. Madrid (2026-11-27) — intereses de la hipoteca de jóvenes (art. 12): pareja de 29 y
# 31 años con 2.400 € de intereses cada uno; solo cuenta la parte del menor de 30: 600 €
add("md_hipoteca_jovenes", "ES-MD", "biparental", "no",
    list(persona("d1","declarante",29, trabajo=list(dinerarias=40000, cotizaciones_ss=2540), intereses_hipoteca_vivienda_habitual=2400),
         persona("d2","conyuge",31, trabajo=list(dinerarias=30000, cotizaciones_ss=1905), intereses_hipoteca_vivienda_habitual=2400)),
    list(list(id="d1",rol="declarante",edad=29, trabajo=list(dinerarias=40000,cotizacionesSs=2540), interesesHipotecaViviendaHabitual=2400),
         list(id="d2",rol="conyuge",edad=31, trabajo=list(dinerarias=30000,cotizacionesSs=1905), interesesHipotecaViviendaHabitual=2400)))
# 5n0i. Madrid (2026-11-27) — empleada de hogar por convivir con un familiar con discapacidad
# (art. 11 bis.2.c): pensionista de 68 años con su hijo de 40 años con >= 65 % y sin rentas,
# 1.600 € de cuotas: 25 % = 400 € (tope 463,95)
add("md_empleada_familiar_discapacidad", "ES-MD", "monoparental", "no",
    list(persona("d1","declarante",68, trabajo=list(dinerarias=22000, pension_jubilacion=TRUE), cuotas_ss_empleada_hogar=1600),
         persona("h1","descendiente",40, discapacidad="65_mas")),
    list(list(id="d1",rol="declarante",edad=68, trabajo=list(dinerarias=22000, pensionJubilacion=TRUE), cuotasSsEmpleadaHogar=1600),
         list(id="h1",rol="descendiente",edad=40, discapacidad="65_mas")))
add("an_veterinarios_renta_alta", "ES-AN", "ninguna", "no",
    list(persona("d1","declarante",45, trabajo=list(dinerarias=90000, cotizaciones_ss=5715), gastos_veterinarios=600)),
    list(list(id="d1",rol="declarante",edad=45, trabajo=list(dinerarias=90000,cotizacionesSs=5715), gastosVeterinarios=600)))

# 5n0j. Madrid (2026-12-01) — catálogo completo. Unidad familiar en individual: la base del cónyuge
# deja sin deducción por nacimiento a quien por sí solo la tendría
add("md_uf_individual", "ES-MD", "biparental", "no",
    list(persona("d1","declarante",34, trabajo=list(dinerarias=33000, cotizaciones_ss=2096)),
         persona("d2","conyuge",34, trabajo=list(dinerarias=48000, cotizaciones_ss=3048)),
         persona("h1","descendiente",0, nacido_en_ejercicio=TRUE)),
    list(list(id="d1",rol="declarante",edad=34, trabajo=list(dinerarias=33000,cotizacionesSs=2096)),
         list(id="d2",rol="conyuge",edad=34, trabajo=list(dinerarias=48000,cotizacionesSs=3048)),
         list(id="h1",rol="descendiente",edad=0, nacidoEnEjercicio=TRUE)))
# arts. 4 (múltiple), 5, 6 y 7
add("md_acogimiento_adopcion", "ES-MD", "biparental", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=27000, cotizaciones_ss=1715), personas_acogidas_mayores=1),
         persona("d2","conyuge",41, trabajo=list(dinerarias=21000, cotizaciones_ss=1334)),
         persona("h1","descendiente",4, adopcion_internacional=TRUE, nacido_en_ejercicio=TRUE),
         persona("h2","descendiente",2, acogimiento_familiar=TRUE), persona("h3","descendiente",9, acogimiento_familiar=TRUE)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=27000,cotizacionesSs=1715), personasAcogidasMayores=1),
         list(id="d2",rol="conyuge",edad=41, trabajo=list(dinerarias=21000,cotizacionesSs=1334)),
         list(id="h1",rol="descendiente",edad=4, adopcionInternacional=TRUE, nacidoEnEjercicio=TRUE),
         list(id="h2",rol="descendiente",edad=2, acogimientoFamiliar=TRUE), list(id="h3",rol="descendiente",edad=9, acogimientoFamiliar=TRUE)))
# arts. 8 bis, 8 ter, 9, 10, 10 bis, 10 ter, 12 bis y 13
add("md_vivienda_donativos", "ES-MD", "ninguna", "no",
    list(persona("d1","declarante",33, trabajo=list(dinerarias=31000, cotizaciones_ss=1969), gastos_arrendador_vivienda=900,
                 viviendas_vacias_arrendadas=0.5, donativos_fundaciones_madrid=6000, exceso_intereses_hipoteca_euribor=700,
                 cambio_residencia_despoblacion=TRUE, precio_adquisicion_vivienda_despoblacion=80000, intereses_prestamo_estudios=210)),
    list(list(id="d1",rol="declarante",edad=33, trabajo=list(dinerarias=31000,cotizacionesSs=1969), gastosArrendadorVivienda=900,
              viviendasVaciasArrendadas=0.5, donativosFundacionesMadrid=6000, excesoInteresesHipotecaEuribor=700,
              cambioResidenciaDespoblacion=TRUE, precioAdquisicionViviendaDespoblacion=80000, interesesPrestamoEstudios=210)))
# arts. 15, 16, 17 y 17 bis (el último, después de los demás)
add("md_inversiones", "ES-MD", "ninguna", "no",
    list(persona("d1","declarante",34, trabajo=list(dinerarias=180000, cotizaciones_ss=3800), alta_censo_primera_vez=TRUE,
                 inversion_nueva_creacion_md=8000, inversion_laborales_cooperativas_md=3000, inversion_universidades_md=2000,
                 inversion_mab=5000, inversion_nuevo_residente_md=10000)),
    list(list(id="d1",rol="declarante",edad=34, trabajo=list(dinerarias=180000,cotizacionesSs=3800), altaCensoPrimeraVez=TRUE,
              inversionNuevaCreacionMd=8000, inversionLaboralesCooperativasMd=3000, inversionUniversidadesMd=2000,
              inversionMab=5000, inversionNuevoResidenteMd=10000)))
# art. 11 bis: ascendiente dependiente sin discapacidad; y parto múltiple con hermano de 2 años
add("md_dependencia_multiple", "ES-MD", "monoparental", "no",
    list(persona("d1","declarante",38, trabajo=list(dinerarias=26000, cotizaciones_ss=1651), cuotas_ss_empleada_hogar=1500),
         persona("h1","descendiente",0), persona("h2","descendiente",0), persona("h3","descendiente",2),
         persona("a1","ascendiente",80, dependencia=TRUE)),
    list(list(id="d1",rol="declarante",edad=38, trabajo=list(dinerarias=26000,cotizacionesSs=1651), cuotasSsEmpleadaHogar=1500),
         list(id="h1",rol="descendiente",edad=0), list(id="h2",rol="descendiente",edad=0), list(id="h3",rol="descendiente",edad=2),
         list(id="a1",rol="ascendiente",edad=80, dependencia=TRUE)))

# 5n. Madrid — familia numerosa especial (% cuota autonómica) + cuidado de ascendiente
add("md_fn_asc", "ES-MD", "biparental", "especial",
    list(persona("d1","declarante",44, trabajo=list(dinerarias=48000, cotizaciones_ss=3048)),
         persona("d2","conyuge",42, trabajo=list(dinerarias=20000, cotizaciones_ss=1270)),
         persona("h1","descendiente",6), persona("h2","descendiente",9),
         persona("h3","descendiente",12), persona("h4","descendiente",15),
         persona("h5","descendiente",17),
         persona("a1","ascendiente",83, rentas_propias=0)),
    list(list(id="d1",rol="declarante",edad=44, trabajo=list(dinerarias=48000,cotizacionesSs=3048)),
         list(id="d2",rol="conyuge",edad=42, trabajo=list(dinerarias=20000,cotizacionesSs=1270)),
         list(id="h1",rol="descendiente",edad=6), list(id="h2",rol="descendiente",edad=9),
         list(id="h3",rol="descendiente",edad=12), list(id="h4",rol="descendiente",edad=15),
         list(id="h5",rol="descendiente",edad=17),
         list(id="a1",rol="ascendiente",edad=83, rentasPropias=0)))

# 5n1. Madrid (cotejo #16) — el mismo hogar con el título de familia numerosa reconocido
# desde 2023 (art. 13 bis): 100 % de la cuota íntegra autonómica, con el límite por miembro
add("md_fn_reciente", "ES-MD", "biparental", "especial",
    list(persona("d1","declarante",44, trabajo=list(dinerarias=48000, cotizaciones_ss=3048)),
         persona("d2","conyuge",42, trabajo=list(dinerarias=20000, cotizaciones_ss=1270)),
         persona("h1","descendiente",6), persona("h2","descendiente",9),
         persona("h3","descendiente",12), persona("h4","descendiente",15),
         persona("h5","descendiente",17)),
    list(list(id="d1",rol="declarante",edad=44, trabajo=list(dinerarias=48000,cotizacionesSs=3048)),
         list(id="d2",rol="conyuge",edad=42, trabajo=list(dinerarias=20000,cotizacionesSs=1270)),
         list(id="h1",rol="descendiente",edad=6), list(id="h2",rol="descendiente",edad=9),
         list(id="h3",rol="descendiente",edad=12), list(id="h4",rol="descendiente",edad=15),
         list(id="h5",rol="descendiente",edad=17)),
    fn_reciente = TRUE)

# 5n2. Madrid (cotejo #16) — gastos educativos con límite único por hijo (art. 11) cerca del
# límite de renta del art. 18.2: pareja con 2 hijos = 4 miembros -> 123.720 €. En individual
# la base de d1 lo supera; en conjunta (reducción de 3.400 €) queda por debajo.
add("md_educativos_uf", "ES-MD", "biparental", "no",
    list(persona("d1","declarante",45, trabajo=list(dinerarias=135000, cotizaciones_ss=8573)),
         persona("d2","conyuge",43),
         {h <- persona("h1","descendiente",7); h$gastos_escolaridad <- 6000; h$gastos_idiomas <- 900;
          h$gastos_vestuario_escolar <- 300; h},
         {h <- persona("h2","descendiente",2); h$gastos_escolaridad <- 9000; h$gastos_idiomas <- 400; h}),
    list(list(id="d1",rol="declarante",edad=45, trabajo=list(dinerarias=135000,cotizacionesSs=8573)),
         list(id="d2",rol="conyuge",edad=43),
         list(id="h1",rol="descendiente",edad=7, gastosEscolaridad=6000, gastosIdiomas=900,
              gastosVestuarioEscolar=300),
         list(id="h2",rol="descendiente",edad=2, gastosEscolaridad=9000, gastosIdiomas=400)))

# 5n3. Madrid (cotejo #16) — empleada de hogar con hijo < 3, los dos progenitores trabajan
# y familia numerosa general: variante del 40 % / 618,60 € (art. 11 bis)
add("md_empleada_fn", "ES-MD", "biparental", "general",
    list({d <- persona("d1","declarante",38, trabajo=list(dinerarias=36000, cotizaciones_ss=2286));
          d$cuotas_ss_empleada_hogar <- 2000; d},
         persona("d2","conyuge",37, trabajo=list(dinerarias=24000, cotizaciones_ss=1524)),
         persona("h1","descendiente",1), persona("h2","descendiente",5), persona("h3","descendiente",8)),
    list(list(id="d1",rol="declarante",edad=38, trabajo=list(dinerarias=36000,cotizacionesSs=2286),
              cuotasSsEmpleadaHogar=2000),
         list(id="d2",rol="conyuge",edad=37, trabajo=list(dinerarias=24000,cotizacionesSs=1524)),
         list(id="h1",rol="descendiente",edad=1), list(id="h2",rol="descendiente",edad=5),
         list(id="h3",rol="descendiente",edad=8)))

# 5k. C. Valenciana — taper 27.000-30.000, variantes de alquiler (grupo), desempleo, nacimiento 2025
# 5k0. C. Valenciana (cotejo #16) — ascendientes (art. 4.Uno.h): cuenta el de 70 años con
# discapacidad >= 65 % y rentas <= 8.000; no el de 81 con 9.000 € de rentas
add("vc_asc_disc", "ES-VC", "ninguna", "no",
    list(persona("d1","declarante",52, trabajo=list(dinerarias=26000, cotizaciones_ss=1651)),
         persona("a1","ascendiente",70, discapacidad="65_mas", rentas_propias=4000),
         persona("a2","ascendiente",81, rentas_propias=9000)),
    list(list(id="d1",rol="declarante",edad=52, trabajo=list(dinerarias=26000,cotizacionesSs=1651)),
         list(id="a1",rol="ascendiente",edad=70, discapacidad="65_mas", rentasPropias=4000),
         list(id="a2",rol="ascendiente",edad=81, rentasPropias=9000)))

# 5k1. C. Valenciana (cotejo #16) — título de familia monoparental especial (660 €) y
# material escolar con 6 meses en desempleo (55 € por hijo de 6 a 16)
add("vc_mono_especial", "ES-VC", "monoparental", "no",
    list(persona("d1","declarante",41, trabajo=list(dinerarias=30400, cotizaciones_ss=1930),
                 desempleado=TRUE, meses_desempleo=6),
         persona("h1","descendiente",8), persona("h2","descendiente",13)),
    list(list(id="d1",rol="declarante",edad=41, trabajo=list(dinerarias=30400,cotizacionesSs=1930),
              desempleado=TRUE, mesesDesempleo=6),
         list(id="h1",rol="descendiente",edad=8), list(id="h2",rol="descendiente",edad=13)),
    titulo_mono = "especial")

# 5k2. C. Valenciana (cotejo #16) — despoblamiento: el hijo de 1 año tiene deducción por
# nacimiento y no cuenta para el incremento (132 € por el de 6 años)
add("vc_despobl_nacimiento", "ES-VC", "monoparental", "no",
    list(persona("d1","declarante",36, trabajo=list(dinerarias=36000, cotizaciones_ss=2286)),
         persona("h1","descendiente",6), persona("h2","descendiente",1)),
    list(list(id="d1",rol="declarante",edad=36, trabajo=list(dinerarias=36000,cotizacionesSs=2286)),
         list(id="h1",rol="descendiente",edad=6), list(id="h2",rol="descendiente",edad=1)),
    municipio = 800, despoblada = TRUE)
# 5j0. Bases imponibles y mínimo autonómico en las puertas de renta (cotejo #16, #22)
# Andalucía: el alquiler (art. 10) mira la base imponible (26.095 > 25.000) aunque el plan
# de pensiones deje la liquidable en 24.595
add("an_bases_plan", "ES-AN", "ninguna", "no",
    list(persona("d1","declarante",30, trabajo=list(dinerarias=30000, cotizaciones_ss=1905),
                 prevision_social=list(aportacion_individual=1500), alquiler_vivienda_pagos=6000)),
    list(list(id="d1",rol="declarante",edad=30, trabajo=list(dinerarias=30000,cotizacionesSs=1905),
              previsionSocial=list(aportacionIndividual=1500), alquilerViviendaPagos=6000)))
# Galicia: nacimiento con base imponible − mínimo AUTONÓMICO (21.588 <= 22.000 -> 360 €)
add("ga_minimo_aut", "ES-GA", "monoparental", "no",
    list(persona("d1","declarante",34, trabajo=list(dinerarias=37160, cotizaciones_ss=2360)),
         persona("h1","descendiente",0, nacido_en_ejercicio=TRUE)),
    list(list(id="d1",rol="declarante",edad=34, trabajo=list(dinerarias=37160,cotizacionesSs=2360)),
         list(id="h1",rol="descendiente",edad=0, nacidoEnEjercicio=TRUE)))
# Cataluña: alquiler (art. 612-3) con base imponible − mínimo = 31.000 > 30.000; la base
# liquidable con plan de pensiones (29.500) ya no cuenta
add("ct_alquiler_bi", "ES-CT", "ninguna", "no",
    list(persona("d1","declarante",30, trabajo=list(dinerarias=41164, cotizaciones_ss=2614),
                 prevision_social=list(aportacion_individual=1500), alquiler_vivienda_pagos=8000)),
    list(list(id="d1",rol="declarante",edad=30, trabajo=list(dinerarias=41164,cotizacionesSs=2614),
              previsionSocial=list(aportacionIndividual=1500), alquilerViviendaPagos=8000)))
# Cataluña (cotejo 11-2026): monoparental con FN, 45 años, alquiler 12.000 € (art. 612-3:
# 1.000 €) y un nacimiento (art. 612-1: 300 € monoparental); gemelos sin incremento
add("ct_mono_fn_alquiler", "ES-CT", "monoparental", "general",
    list(persona("d1","declarante",45, trabajo=list(dinerarias=30000, cotizaciones_ss=1905), alquiler_vivienda_pagos=12000),
         persona("h1","descendiente",10), persona("h2","descendiente",8),
         persona("h3","descendiente",0, nacido_en_ejercicio=TRUE)),
    list(list(id="d1",rol="declarante",edad=45, trabajo=list(dinerarias=30000,cotizacionesSs=1905), alquilerViviendaPagos=12000),
         list(id="h1",rol="descendiente",edad=10), list(id="h2",rol="descendiente",edad=8),
         list(id="h3",rol="descendiente",edad=0, nacidoEnEjercicio=TRUE)))
add("ct_gemelos_conj_alquiler", "ES-CT", "biparental", "no",
    list(persona("d1","declarante",30, trabajo=list(dinerarias=25000, cotizaciones_ss=1588), alquiler_vivienda_pagos=12000),
         persona("d2","conyuge",40),
         persona("h1","descendiente",0, nacido_en_ejercicio=TRUE), persona("h2","descendiente",0, nacido_en_ejercicio=TRUE)),
    list(list(id="d1",rol="declarante",edad=30, trabajo=list(dinerarias=25000,cotizacionesSs=1588), alquilerViviendaPagos=12000),
         list(id="d2",rol="conyuge",edad=40),
         list(id="h1",rol="descendiente",edad=0, nacidoEnEjercicio=TRUE), list(id="h2",rol="descendiente",edad=0, nacidoEnEjercicio=TRUE)),
    parto_multiple = TRUE)
# Canarias (cotejo 11-2026): 4.º hijo nacido (796 €), FN general con hijo de discapacidad
# >= 65 % (1.326 €), estudios no superiores con límite 133 + 3 × 66 €
add("cn_cuarto_hijo_fn_disc", "ES-CN", "monoparental", "general",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=30000, cotizaciones_ss=1905), gastos_estudios_no_superiores=1000),
         persona("h1","descendiente",10, discapacidad="65_mas"), persona("h2","descendiente",8),
         persona("h3","descendiente",5), persona("h4","descendiente",0, nacido_en_ejercicio=TRUE)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=30000,cotizacionesSs=1905), gastosEstudiosNoSuperiores=1000),
         list(id="h1",rol="descendiente",edad=10, discapacidad="65_mas"), list(id="h2",rol="descendiente",edad=8),
         list(id="h3",rol="descendiente",edad=5), list(id="h4",rol="descendiente",edad=0, nacidoEnEjercicio=TRUE)))
# Murcia (cotejo 11-2026): familia numerosa de 50 años, alquiler 6.000 € (art. 1.Trece: 300 €)
# y material escolar con el límite de 33.000 € (3 × 120); el segundo, con 2.000 € de
# intereses (base del ahorro > 1.800 €), pierde el alquiler
add("mc_fn_alquiler_material", "ES-MC", "monoparental", "general",
    list(persona("d1","declarante",50, trabajo=list(dinerarias=32000, cotizaciones_ss=2032), alquiler_vivienda_pagos=6000),
         persona("h1","descendiente",10), persona("h2","descendiente",8), persona("h3","descendiente",5)),
    list(list(id="d1",rol="declarante",edad=50, trabajo=list(dinerarias=32000,cotizacionesSs=2032), alquilerViviendaPagos=6000),
         list(id="h1",rol="descendiente",edad=10), list(id="h2",rol="descendiente",edad=8), list(id="h3",rol="descendiente",edad=5)))
add("mc_alquiler_ahorro", "ES-MC", "ninguna", "no",
    list(persona("d1","declarante",30, trabajo=list(dinerarias=30000, cotizaciones_ss=1905),
                 capital_mobiliario=list(intereses=2000), alquiler_vivienda_pagos=6000)),
    list(list(id="d1",rol="declarante",edad=30, trabajo=list(dinerarias=30000,cotizacionesSs=1905),
              capitalMobiliario=list(intereses=2000), alquilerViviendaPagos=6000)))
# Aragón (cotejo 11-2026): matrimonio de pensionistas en conjunta (2 × 75 €, art. 110-14)
# en un asentamiento de Rango X (2 × 600 €, art. 160-2.8)
add("ar_mayores70_conjunta_rangox", "ES-AR", "biparental", "no",
    list(persona("d1","declarante",74, trabajo=list(dinerarias=12000, cotizaciones_ss=0)),
         persona("d2","conyuge",72, trabajo=list(dinerarias=12000, cotizaciones_ss=0))),
    list(list(id="d1",rol="declarante",edad=74, trabajo=list(dinerarias=12000,cotizacionesSs=0)),
         list(id="d2",rol="conyuge",edad=72, trabajo=list(dinerarias=12000,cotizacionesSs=0))),
    despoblada = TRUE)
# Aragón: 3.er hijo con ascendiente a cargo; el límite del art. 110-2 no resta el mínimo por
# ascendientes -> 500 € (general) y no 600 €
add("ar_tercer_hijo_minimos", "ES-AR", "monoparental", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=44000, cotizaciones_ss=2794)),
         persona("h1","descendiente",8), persona("h2","descendiente",5),
         persona("h3","descendiente",0, nacido_en_ejercicio=TRUE), persona("a1","ascendiente",80)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=44000,cotizacionesSs=2794)),
         list(id="h1",rol="descendiente",edad=8), list(id="h2",rol="descendiente",edad=5),
         list(id="h3",rol="descendiente",edad=0, nacidoEnEjercicio=TRUE), list(id="a1",rol="ascendiente",edad=80)))
# Canarias: pareja en individual, 2 hijos, estudios del declarante: límite (133 + 66) / 2
add("cn_estudios_pareja", "ES-CN", "biparental", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=30000, cotizaciones_ss=1905), gastos_estudios_no_superiores=500),
         persona("d2","conyuge",38, trabajo=list(dinerarias=20000, cotizaciones_ss=1270)),
         persona("h1","descendiente",10), persona("h2","descendiente",8)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=30000,cotizacionesSs=1905), gastosEstudiosNoSuperiores=500),
         list(id="d2",rol="conyuge",edad=38, trabajo=list(dinerarias=20000,cotizacionesSs=1270)),
         list(id="h1",rol="descendiente",edad=10), list(id="h2",rol="descendiente",edad=8)))

add("vc_taper", "ES-VC", "monoparental", "no",
    list(persona("d1","declarante",30, trabajo=list(dinerarias=32000, cotizaciones_ss=1500),
                 alquiler_vivienda_pagos=5000, desempleado=TRUE),
         persona("h1","descendiente",2), persona("h2","descendiente",9)),
    list(list(id="d1",rol="declarante",edad=30, trabajo=list(dinerarias=32000,cotizacionesSs=1500),
              alquilerViviendaPagos=5000, desempleado=TRUE),
         list(id="h1",rol="descendiente",edad=2), list(id="h2",rol="descendiente",edad=9)))
add("vc_guarderia_2prog", "ES-VC", "biparental", "no",
    list(persona("d1","declarante",34, trabajo=list(dinerarias=24000, cotizaciones_ss=1524)),
         persona("d2","conyuge",33, trabajo=list(dinerarias=22000, cotizaciones_ss=1397)),
         {h <- persona("h1","descendiente",1); h$gastos_guarderia <- 3000; h}),
    list(list(id="d1",rol="declarante",edad=34, trabajo=list(dinerarias=24000,cotizacionesSs=1524)),
         list(id="d2",rol="conyuge",edad=33, trabajo=list(dinerarias=22000,cotizacionesSs=1397)),
         list(id="h1",rol="descendiente",edad=1, gastosGuarderia=3000)))

# C. Valenciana: provisionales cotejadas (2026-12-08)
# salud (ac): monoparental -> raras hasta 150 €; bucodental 30 % con límite 150 €
add("vc_salud_mono", "ES-VC", "monoparental", "no",
    list({p <- persona("d1","declarante",40, trabajo=list(dinerarias=25000, cotizaciones_ss=1587)); p$gastos_enfermedades_raras <- 500; p$gastos_bucodental <- 1000; p},
         persona("h1","descendiente",6)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=25000,cotizacionesSs=1587), gastosEnfermedadesRaras=500, gastosBucodental=1000),
         list(id="h1",rol="descendiente",edad=6)))
# salud (ac): pareja, límite por contribuyente en conjunta (2 x 150 €)
add("vc_salud_pareja", "ES-VC", "biparental", "no",
    list({p <- persona("d1","declarante",40, trabajo=list(dinerarias=30000, cotizaciones_ss=1905)); p$gastos_bucodental <- 1000; p$gastos_gafas_lentillas <- 400; p},
         persona("d2","conyuge",40, trabajo=list(dinerarias=10000, cotizaciones_ss=635))),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=30000,cotizacionesSs=1905), gastosBucodental=1000, gastosGafasLentillas=400),
         list(id="d2",rol="conyuge",edad=40, trabajo=list(dinerarias=10000,cotizacionesSs=635))))
# salud (ac): reducción lineal de los límites con base liquidable entre 54.000 y 60.000 €
add("vc_salud_taper", "ES-VC", "ninguna", "no",
    list({p <- persona("d1","declarante",40, trabajo=list(dinerarias=60000, cotizaciones_ss=0)); p$gastos_bucodental <- 1000; p}),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=60000,cotizacionesSs=0), gastosBucodental=1000)))
# dos o más descendientes (t): suma de las bases de los dos progenitores (> 30.000 €) -> no aplica
add("vc_dos_desc_2prog", "ES-VC", "biparental", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=20000, cotizaciones_ss=1270)),
         persona("d2","conyuge",40, trabajo=list(dinerarias=20000, cotizaciones_ss=1270)),
         persona("h1","descendiente",6), persona("h2","descendiente",9)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=20000,cotizacionesSs=1270)),
         list(id="d2",rol="conyuge",edad=40, trabajo=list(dinerarias=20000,cotizacionesSs=1270)),
         list(id="h1",rol="descendiente",edad=6), list(id="h2",rol="descendiente",edad=9)))
# vivienda (k) a los 35 años y (l) discapacidad intelectual o mental del 33 %
add("vc_vivienda_35", "ES-VC", "ninguna", "no",
    list({p <- persona("d1","declarante",35, trabajo=list(dinerarias=22000, cotizaciones_ss=1397)); p$pagos_adquisicion_vivienda_sin_intereses <- 10000; p$primera_vivienda <- TRUE; p}),
    list(list(id="d1",rol="declarante",edad=35, trabajo=list(dinerarias=22000,cotizacionesSs=1397), pagosAdquisicionViviendaSinIntereses=10000, primeraVivienda=TRUE)))
add("vc_vivienda_disc_mental", "ES-VC", "ninguna", "no",
    list({p <- persona("d1","declarante",50, discapacidad="33_64", trabajo=list(dinerarias=22000, cotizaciones_ss=1397)); p$pagos_adquisicion_vivienda_sin_intereses <- 10000; p$discapacidad_intelectual_mental <- TRUE; p}),
    list(list(id="d1",rol="declarante",edad=50, discapacidad="33_64", trabajo=list(dinerarias=22000,cotizacionesSs=1397), pagosAdquisicionViviendaSinIntereses=10000, discapacidadIntelectualMental=TRUE)))


# 5k9. País Vasco — vivienda (arts. 86 y 87): cuenta vivienda con base común de 8.500 € con
#      la compra, alquiler de menores de 36 y colectivos por familia numerosa (docs/03)
add("bi_cuenta_vivienda", "ES-PV-BI", "ninguna", "no",
    list(persona("d1","declarante",30, trabajo=list(dinerarias=32000, cotizaciones_ss=2080),
                 adquisicion_vivienda_pagos=4000, cuenta_vivienda_aportaciones=6000)),
    list(list(id="d1",rol="declarante",edad=30, trabajo=list(dinerarias=32000,cotizacionesSs=2080),
              adquisicionViviendaPagos=4000, cuentaViviendaAportaciones=6000)))
add("bi_alquiler_joven", "ES-PV-BI", "ninguna", "no",
    list(persona("d1","declarante",33, trabajo=list(dinerarias=30000, cotizaciones_ss=1950), alquiler_vivienda_pagos=9000)),
    list(list(id="d1",rol="declarante",edad=33, trabajo=list(dinerarias=30000,cotizacionesSs=1950), alquilerViviendaPagos=9000)))
add("ss_fnum_compra_cuenta", "ES-PV-SS", "biparental", "general",
    list(persona("d1","declarante",45, trabajo=list(dinerarias=48000, cotizaciones_ss=3120),
                 adquisicion_vivienda_pagos=10000, cuenta_vivienda_aportaciones=3000),
         persona("d2","conyuge",44), persona("h1","descendiente",10), persona("h2","descendiente",8),
         persona("h3","descendiente",3)),
    list(list(id="d1",rol="declarante",edad=45, trabajo=list(dinerarias=48000,cotizacionesSs=3120),
              adquisicionViviendaPagos=10000, cuentaViviendaAportaciones=3000),
         list(id="d2",rol="conyuge",edad=44), list(id="h1",rol="descendiente",edad=10),
         list(id="h2",rol="descendiente",edad=8), list(id="h3",rol="descendiente",edad=3)))
add("vi_cuenta_vivienda", "ES-PV-VI", "ninguna", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=36000, cotizaciones_ss=2340), cuenta_vivienda_aportaciones=5000)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=36000,cotizacionesSs=2340), cuentaViviendaAportaciones=5000)))

# 5k10. Previsión social foral: País Vasco (5.000 / 8.000 / 12.000 €; 10.000 € en 2026) y
#       Navarra (art. 55.1.7.º: 30 % o 50 % desde los 51 años; 1.500 € + 8.500 € de empresa)
add("bi_epsv_tope", "ES-PV-BI", "ninguna", "no",
    list(persona("d1","declarante",45, trabajo=list(dinerarias=60000, cotizaciones_ss=3900),
                 prevision_social=list(aportacion_individual=6000, contribucion_empresarial=9000))),
    list(list(id="d1",rol="declarante",edad=45, trabajo=list(dinerarias=60000,cotizacionesSs=3900),
              previsionSocial=list(aportacionIndividual=6000, contribucionEmpresarial=9000))))
add("bi_epsv_tope_2026", "ES-PV-BI", "ninguna", "no",
    list(persona("d1","declarante",45, trabajo=list(dinerarias=60000, cotizaciones_ss=3900),
                 prevision_social=list(aportacion_individual=6000, contribucion_empresarial=9000))),
    list(list(id="d1",rol="declarante",edad=45, trabajo=list(dinerarias=60000,cotizacionesSs=3900),
              previsionSocial=list(aportacionIndividual=6000, contribucionEmpresarial=9000))), ejercicio = 2026)
add("ss_epsv_pareja", "ES-PV-SS", "biparental", "no",
    list(persona("d1","declarante",50, trabajo=list(dinerarias=45000, cotizaciones_ss=2925), prevision_social=list(aportacion_individual=4000)),
         persona("d2","conyuge",48, trabajo=list(dinerarias=30000, cotizaciones_ss=1950), prevision_social=list(aportacion_individual=2000, contribucion_empresarial=1000))),
    list(list(id="d1",rol="declarante",edad=50, trabajo=list(dinerarias=45000,cotizacionesSs=2925), previsionSocial=list(aportacionIndividual=4000)),
         list(id="d2",rol="conyuge",edad=48, trabajo=list(dinerarias=30000,cotizacionesSs=1950), previsionSocial=list(aportacionIndividual=2000, contribucionEmpresarial=1000))))
add("nc_plan_55", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",55, trabajo=list(dinerarias=40000, cotizaciones_ss=2600),
                 prevision_social=list(aportacion_individual=3000, contribucion_empresarial=2000))),
    list(list(id="d1",rol="declarante",edad=55, trabajo=list(dinerarias=40000,cotizacionesSs=2600),
              previsionSocial=list(aportacionIndividual=3000, contribucionEmpresarial=2000))))
add("nc_plan_30pct", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=4000, cotizaciones_ss=260), prevision_social=list(aportacion_individual=1500)),
         persona("h1","descendiente",5)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=4000,cotizacionesSs=260), previsionSocial=list(aportacionIndividual=1500)),
         list(id="h1",rol="descendiente",edad=5)))
add("nc_plan_2026", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",58, trabajo=list(dinerarias=52000, cotizaciones_ss=3380), prevision_social=list(aportacion_individual=1500, contribucion_empresarial=6000))),
    list(list(id="d1",rol="declarante",edad=58, trabajo=list(dinerarias=52000,cotizacionesSs=3380), previsionSocial=list(aportacionIndividual=1500, contribucionEmpresarial=6000))), ejercicio = 2026)

# 5l. Parejas en individual: gastos y requisitos personales por ámbito, familiares repartidas
add("md_pareja_indiv", "ES-MD", "biparental", "general",
    list(persona("d1","declarante",30, trabajo=list(dinerarias=30000, cotizaciones_ss=1905), alquiler_vivienda_pagos=9000),
         persona("d2","conyuge",45, trabajo=list(dinerarias=28000, cotizaciones_ss=1778)),
         persona("h1","descendiente",1), persona("h2","descendiente",6), persona("h3","descendiente",9)),
    list(list(id="d1",rol="declarante",edad=30, trabajo=list(dinerarias=30000,cotizacionesSs=1905), alquilerViviendaPagos=9000),
         list(id="d2",rol="conyuge",edad=45, trabajo=list(dinerarias=28000,cotizacionesSs=1778)),
         list(id="h1",rol="descendiente",edad=1), list(id="h2",rol="descendiente",edad=6),
         list(id="h3",rol="descendiente",edad=9)))
add("pv_pareja_indiv", "ES-PV-SS", "biparental", "no",
    list(persona("d1","declarante",30, discapacidad="33_64", trabajo=list(dinerarias=30000, cotizaciones_ss=1905),
                 alquiler_vivienda_pagos=6000),
         persona("d2","conyuge",67, trabajo=list(dinerarias=28000, cotizaciones_ss=0)),
         persona("h1","descendiente",4)),
    list(list(id="d1",rol="declarante",edad=30, discapacidad="33_64", trabajo=list(dinerarias=30000,cotizacionesSs=1905),
              alquilerViviendaPagos=6000),
         list(id="d2",rol="conyuge",edad=67, trabajo=list(dinerarias=28000,cotizacionesSs=0)),
         list(id="h1",rol="descendiente",edad=4)))

# 5m. Navarra — emancipación, alquiler general, pensión de jubilación, pareja con edades distintas
add("nc_emancipacion", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",28, trabajo=list(dinerarias=20000, cotizaciones_ss=1270), alquiler_vivienda_pagos=7200)),
    list(list(id="d1",rol="declarante",edad=28, trabajo=list(dinerarias=20000,cotizacionesSs=1270), alquilerViviendaPagos=7200)))
add("nc_alquiler", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=25000, cotizaciones_ss=1587), alquiler_vivienda_pagos=6000)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=25000,cotizacionesSs=1587), alquilerViviendaPagos=6000)))
add("nc_pension", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",70, trabajo=list(dinerarias=13000, cotizaciones_ss=0, pension_jubilacion=TRUE),
                 capital_mobiliario=list(intereses=8000))),
    list(list(id="d1",rol="declarante",edad=70, trabajo=list(dinerarias=13000,cotizacionesSs=0, pensionJubilacion=TRUE),
              capitalMobiliario=list(intereses=8000))))
add("nc_pareja_edades", "ES-NC", "biparental", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=30000, cotizaciones_ss=1905)),
         persona("d2","conyuge",70, trabajo=list(dinerarias=30000, cotizaciones_ss=1905))),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=30000,cotizacionesSs=1905)),
         list(id="d2",rol="conyuge",edad=70, trabajo=list(dinerarias=30000,cotizacionesSs=1905))))

# 5n. Deducciones condicionadas al municipio de residencia
add("cl_rural", "ES-CL", "monoparental", "no",
    list(persona("d1","declarante",33, trabajo=list(dinerarias=24000, cotizaciones_ss=1524)),
         persona("h1","descendiente",0, nacido_en_ejercicio=TRUE)),
    list(list(id="d1",rol="declarante",edad=33, trabajo=list(dinerarias=24000,cotizacionesSs=1524)),
         list(id="h1",rol="descendiente",edad=0, nacidoEnEjercicio=TRUE)), municipio = 1800)
# CyL, cuidado de hijos (art. 5.1): se elige la mayor modalidad, hijo < 4, límite art. 10.1
add("cl_cuidado_hijos", "ES-CL", "monoparental", "no",
    list({p <- persona("d1","declarante",34, trabajo=list(dinerarias=18000, cotizaciones_ss=1143))
          p$gastos_empleada_hogar <- 2000; p$gastos_escuela_infantil_cyl <- 3000; p$alquiler_vivienda_pagos <- 4000; p},
         persona("h1","descendiente",2)),
    list(list(id="d1",rol="declarante",edad=34, trabajo=list(dinerarias=18000,cotizacionesSs=1143),
              gastosEmpleadaHogar=2000, gastosEscuelaInfantilCyl=3000, alquilerViviendaPagos=4000),
         list(id="h1",rol="descendiente",edad=2)))
# CyL, escuela infantil (art. 5.1.b): al límite de 1.320 € y al gasto se les resta el incremento estatal
# por guardería (art. 81.2). Guardería 800 € -> incremento 800: límite 520; con gasto 3.000 -> 520,
# con gasto 1.000 -> tope del gasto efectivo 1.000 - 800 = 200
for (g in c(3000, 1000)) {
  add(paste0("cl_escuela_inc_", g), "ES-CL", "monoparental", "no",
      list({p <- persona("d1","declarante",34, trabajo=list(dinerarias=18000, cotizaciones_ss=1143)); p$gastos_escuela_infantil_cyl <- g; p},
           {h <- persona("h1","descendiente",2); h$gastos_guarderia <- 800; h}),
      list(list(id="d1",rol="declarante",edad=34, trabajo=list(dinerarias=18000,cotizacionesSs=1143), gastosEscuelaInfantilCyl=g),
           list(id="h1",rol="descendiente",edad=2, gastosGuarderia=800)))
}
# CLM: familia numerosa especial con discapacidad (900), guardería el año en que cumple 3
# (250) y alquiler de joven con la base menos el mínimo por descendientes (art. 9.3.b)
add("cm_fn_alquiler", "ES-CM", "monoparental", "especial",
    list({p <- persona("d1","declarante",34, trabajo=list(dinerarias=16000, cotizaciones_ss=1016))
          p$alquiler_vivienda_pagos <- 5000; p},
         {h <- persona("h1","descendiente",3, discapacidad="65_mas"); h$gastos_guarderia <- 1000; h},
         persona("h2","descendiente",5), persona("h3","descendiente",7)),
    list(list(id="d1",rol="declarante",edad=34, trabajo=list(dinerarias=16000,cotizacionesSs=1016),
              alquilerViviendaPagos=5000),
         list(id="h1",rol="descendiente",edad=3, discapacidad="65_mas", gastosGuarderia=1000),
         list(id="h2",rol="descendiente",edad=5), list(id="h3",rol="descendiente",edad=7)))
# Extremadura, art. 12 bis: municipio < 3.000 hab. y familia numerosa -> sin límite de renta
add("ex_rural_fn", "ES-EX", "monoparental", "general",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=40000, cotizaciones_ss=2540)),
         persona("h1","descendiente",7), persona("h2","descendiente",9), persona("h3","descendiente",11)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=40000,cotizacionesSs=2540)),
         list(id="h1",rol="descendiente",edad=7), list(id="h2",rol="descendiente",edad=9),
         list(id="h3",rol="descendiente",edad=11)), municipio = 1500)
# Galicia, nacimiento con renta media y parto múltiple: 360 € por hijo (art. 5.Dos.1)
add("ga_gemelos_renta_media", "ES-GA", "monoparental", "no",
    list(persona("d1","declarante",38, trabajo=list(dinerarias=60000, cotizaciones_ss=3810)),
         persona("h1","descendiente",0, nacido_en_ejercicio=TRUE),
         persona("h2","descendiente",0, nacido_en_ejercicio=TRUE)),
    list(list(id="d1",rol="declarante",edad=38, trabajo=list(dinerarias=60000,cotizacionesSs=3810)),
         list(id="h1",rol="descendiente",edad=0, nacidoEnEjercicio=TRUE),
         list(id="h2",rol="descendiente",edad=0, nacidoEnEjercicio=TRUE)), parto_multiple = TRUE)
# Castilla-La Mancha, nacimiento: 100 / 500 / 900 € según el parto sea de 1, 2 o 3+ hijos (art. 1)
add("cm_nacimiento_trillizos", "ES-CM", "monoparental", "no",
    list(persona("d1","declarante",36, trabajo=list(dinerarias=25000, cotizaciones_ss=1587)),
         persona("h1","descendiente",0, nacido_en_ejercicio=TRUE),
         persona("h2","descendiente",0, nacido_en_ejercicio=TRUE),
         persona("h3","descendiente",0, nacido_en_ejercicio=TRUE)),
    list(list(id="d1",rol="declarante",edad=36, trabajo=list(dinerarias=25000,cotizacionesSs=1587)),
         list(id="h1",rol="descendiente",edad=0, nacidoEnEjercicio=TRUE),
         list(id="h2",rol="descendiente",edad=0, nacidoEnEjercicio=TRUE),
         list(id="h3",rol="descendiente",edad=0, nacidoEnEjercicio=TRUE)), parto_multiple = TRUE)
add("cm_nacimiento_gemelos", "ES-CM", "monoparental", "no",
    list(persona("d1","declarante",36, trabajo=list(dinerarias=25000, cotizaciones_ss=1587)),
         persona("h1","descendiente",0, nacido_en_ejercicio=TRUE),
         persona("h2","descendiente",0, nacido_en_ejercicio=TRUE)),
    list(list(id="d1",rol="declarante",edad=36, trabajo=list(dinerarias=25000,cotizacionesSs=1587)),
         list(id="h1",rol="descendiente",edad=0, nacidoEnEjercicio=TRUE),
         list(id="h2",rol="descendiente",edad=0, nacidoEnEjercicio=TRUE)), parto_multiple = TRUE)
# La Rioja, cuotas de organizaciones agrarias en conjunta: 100 € por cada cónyuge que paga (art. 32.19)
add("ri_agrarias_conjunta", "ES-RI", "biparental", "no",
    list(do.call(persona, list("d1","declarante",45, trabajo=list(dinerarias=30000, cotizaciones_ss=1905), cuotas_organizacion_agraria=150)),
         do.call(persona, list("d2","conyuge",43, trabajo=list(dinerarias=20000, cotizaciones_ss=1270), cuotas_organizacion_agraria=60))),
    list(list(id="d1",rol="declarante",edad=45, trabajo=list(dinerarias=30000,cotizacionesSs=1905), cuotasOrganizacionAgraria=150),
         list(id="d2",rol="conyuge",edad=43, trabajo=list(dinerarias=20000,cotizacionesSs=1270), cuotasOrganizacionAgraria=60)))
# Galicia, gemelos con renta media y uno con discapacidad >= 33 %: 360 x 2 + 360 = 1.080 (art. 5.Dos.1 y 4)
add("ga_gemelos_discapacidad", "ES-GA", "monoparental", "no",
    list(persona("d1","declarante",38, trabajo=list(dinerarias=60000, cotizaciones_ss=3810)),
         persona("h1","descendiente",0, nacido_en_ejercicio=TRUE, discapacidad="33_64"),
         persona("h2","descendiente",0, nacido_en_ejercicio=TRUE)),
    list(list(id="d1",rol="declarante",edad=38, trabajo=list(dinerarias=60000,cotizacionesSs=3810)),
         list(id="h1",rol="descendiente",edad=0, nacidoEnEjercicio=TRUE, discapacidad="33_64"),
         list(id="h2",rol="descendiente",edad=0, nacidoEnEjercicio=TRUE)), parto_multiple = TRUE)
# Cataluña, ángel inversor 40 % y 50 % (universidades), y límite por contribuyente en conjunta
add("ct_angel_universidades", "ES-CT", "ninguna", "no",
    list(persona("d1","declarante",45, trabajo=list(dinerarias=80000, cotizaciones_ss=5080),
                 inversion_angel_inversor=10000, inversion_angel_inversor_universidades=40000)),
    list(list(id="d1",rol="declarante",edad=45, trabajo=list(dinerarias=80000,cotizacionesSs=5080),
              inversionAngelInversor=10000, inversionAngelInversorUniversidades=40000)))
add("cm_rural", "ES-CM", "ninguna", "no",
    list(persona("d1","declarante",50, trabajo=list(dinerarias=30000, cotizaciones_ss=1905))),
    list(list(id="d1",rol="declarante",edad=50, trabajo=list(dinerarias=30000,cotizacionesSs=1905))),
    municipio = 1200, despoblada = TRUE)
# Castilla-La Mancha, residencia rural según el tipo de zona (art. 12 bis): intensa 20 %, extrema 25 % (< 2.000 hab.)
for (nv in c("intensa", "extrema"))
  add(paste0("cm_rural_", nv), "ES-CM", "ninguna", "no",
      list(persona("d1","declarante",50, trabajo=list(dinerarias=30000, cotizaciones_ss=1905))),
      list(list(id="d1",rol="declarante",edad=50, trabajo=list(dinerarias=30000,cotizacionesSs=1905))),
      municipio = 1200, despoblada = TRUE, nivel = nv)
add("cm_rural_2000_extrema", "ES-CM", "ninguna", "no",
    list(persona("d1","declarante",50, trabajo=list(dinerarias=30000, cotizaciones_ss=1905))),
    list(list(id="d1",rol="declarante",edad=50, trabajo=list(dinerarias=30000,cotizacionesSs=1905))),
    municipio = 3500, despoblada = TRUE, nivel = "extrema")
add("vc_despoblamiento", "ES-VC", "biparental", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=26000, cotizaciones_ss=1651)),
         persona("d2","conyuge",38, trabajo=list(dinerarias=24000, cotizaciones_ss=1524)),
         persona("h1","descendiente",6), persona("h2","descendiente",9)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=26000,cotizacionesSs=1651)),
         list(id="d2",rol="conyuge",edad=38, trabajo=list(dinerarias=24000,cotizacionesSs=1524)),
         list(id="h1",rol="descendiente",edad=6), list(id="h2",rol="descendiente",edad=9)),
    municipio = 900, despoblada = TRUE)
add("ga_rural", "ES-GA", "monoparental", "no",
    list(persona("d1","declarante",34, trabajo=list(dinerarias=22000, cotizaciones_ss=1397)),
         persona("h1","descendiente",1), persona("h2","descendiente",5)),
    list(list(id="d1",rol="declarante",edad=34, trabajo=list(dinerarias=22000,cotizacionesSs=1397)),
         list(id="h1",rol="descendiente",edad=1), list(id="h2",rol="descendiente",edad=5)), municipio = 3500)
add("cb_rural", "ES-CB", "ninguna", "no",
    list(persona("d1","declarante",32, trabajo=list(dinerarias=28000, cotizaciones_ss=1778), alquiler_vivienda_pagos=6000)),
    list(list(id="d1",rol="declarante",edad=32, trabajo=list(dinerarias=28000,cotizacionesSs=1778), alquilerViviendaPagos=6000)),
    municipio = 2500, despoblada = TRUE)

# 6. rentista puro ahorro
add("rentista_ib", "ES-IB", "ninguna", "no",
    list(persona("d1","declarante",55, capital_mobiliario=list(intereses=50000))),
    list(list(id="d1",rol="declarante",edad=55, capitalMobiliario=list(intereses=50000))))
# 7. jubilado
add("jubilado_ga", "ES-GA", "ninguna", "no",
    list(persona("d1","declarante",70, trabajo=list(dinerarias=25000, cotizaciones_ss=0))),
    list(list(id="d1",rol="declarante",edad=70, trabajo=list(dinerarias=25000, cotizacionesSs=0))))

# 8. reducción del art. 20 y deducción por obtención de rendimientos del trabajo (DA 61.ª)
tr_bajo <- function(id, terr, bruto, ss, edad = 40, pension = FALSE, intereses = 0) add(id, terr, "ninguna", "no",
    list(persona("d1","declarante",edad, trabajo=list(dinerarias=bruto, cotizaciones_ss=ss, pension_jubilacion=pension),
                 capital_mobiliario = if (intereses > 0) list(intereses=intereses) else NULL)),
    list(list(id="d1",rol="declarante",edad=edad, trabajo=list(dinerarias=bruto, cotizacionesSs=ss, pensionJubilacion=pension),
              capitalMobiliario = if (intereses > 0) list(intereses=intereses) else NULL)))
tr_bajo("smi_cm", "ES-CM", 16576, 1074.12)
tr_bajo("da61_tramo_cm", "ES-CM", 17500, 1134)
tr_bajo("da61_pension_cm", "ES-CM", 17000, 0, edad = 70, pension = TRUE)
tr_bajo("da61_ahorro_cm", "ES-CM", 16576, 1074.12, intereses = 2000)
tr_bajo("da61_aeat_md", "ES-MD", 16500, 1200)
add("da61_pareja_vc", "ES-VC", "biparental", "no",     # conjunta elegida, con DA 61.ª
    list(persona("d1","declarante",36, trabajo=list(dinerarias=18200, cotizaciones_ss=1179.36)),
         persona("d2","conyuge",35), persona("h1","descendiente",4)),
    list(list(id="d1",rol="declarante",edad=36, trabajo=list(dinerarias=18200,cotizacionesSs=1179.36)),
         list(id="d2",rol="conyuge",edad=35), list(id="h1",rol="descendiente",edad=4)))

# 9. base del ahorro con el mínimo (art. 66, issue #3) y ejemplo práctico de la AEAT (Aragón)
add("ahorro_minimo_cm", "ES-CM", "ninguna", "no",
    list(persona("d1","declarante",40, capital_mobiliario=list(intereses=10000))),
    list(list(id="d1",rol="declarante",edad=40, capitalMobiliario=list(intereses=10000))))
local({
  h <- nuevo_hogar("aeat_ejemplo_ar", "ES-AR", list(persona("d1","declarante",40, capital_mobiliario=list(intereses=2800))))
  h$miembros[[1]]$ganancias_perdidas_no_transmision <- 23900
  casos[["aeat_ejemplo_ar"]] <<- list(
    js = list(territorio = "ES-AR", ejercicio = 2025, tipoUnidadFamiliar = "ninguna", familiaNumerosa = "no",
              miembros = list(list(id="d1", rol="declarante", edad=40, capitalMobiliario=list(intereses=2800),
                                   gananciasPerdidasNoTransmision=23900))),
    liq = liquidar(h))
})

# 10. mínimos autonómicos (issue #18)
add("minaut_ib_70", "ES-IB", "ninguna", "no",
    list(persona("d1","declarante",70, trabajo=list(dinerarias=24000, cotizaciones_ss=0))),
    list(list(id="d1",rol="declarante",edad=70, trabajo=list(dinerarias=24000,cotizacionesSs=0))))
add("minaut_ri_hijo_disc", "ES-RI", "monoparental", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=30000, cotizaciones_ss=1905)),
         persona("h1","descendiente",10, discapacidad="65_mas")),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=30000,cotizacionesSs=1905)),
         list(id="h1",rol="descendiente",edad=10, discapacidad="65_mas")))
add("minaut_md_ahorro", "ES-MD", "ninguna", "no",
    list(persona("d1","declarante",40, capital_mobiliario=list(intereses=10000))),
    list(list(id="d1",rol="declarante",edad=40, capitalMobiliario=list(intereses=10000))))
add("minaut_an_pareja", "ES-AN", "biparental", "no",
    list(persona("d1","declarante",68, trabajo=list(dinerarias=28000, cotizaciones_ss=0)),
         persona("d2","conyuge",77), persona("a1","ascendiente",90)),
    list(list(id="d1",rol="declarante",edad=68, trabajo=list(dinerarias=28000,cotizacionesSs=0)),
         list(id="d2",rol="conyuge",edad=77), list(id="a1",rol="ascendiente",edad=90)))

# 11. deducciones estatales: donativos (tope sobre la base, art. 69.1) y vivienda (DT 18.ª)
add("est_donativos_cm", "ES-CM", "ninguna", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=30000, cotizaciones_ss=1905), donativos=5000)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=30000,cotizacionesSs=1905), donativos=5000)))
add("est_donativos_rec_vc", "ES-VC", "ninguna", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=30000, cotizaciones_ss=1905), donativos=1000, donativos_recurrentes=TRUE)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=30000,cotizacionesSs=1905), donativos=1000, donativosRecurrentes=TRUE)))
add("est_vivienda_md_pareja", "ES-MD", "biparental", "no",
    list(persona("d1","declarante",45, trabajo=list(dinerarias=38000, cotizaciones_ss=2413), vivienda_transitoria_pagos=11000),
         persona("d2","conyuge",44, trabajo=list(dinerarias=21000, cotizaciones_ss=1334)), persona("h1","descendiente",12)),
    list(list(id="d1",rol="declarante",edad=45, trabajo=list(dinerarias=38000,cotizacionesSs=2413), viviendaTransitoriaPagos=11000),
         list(id="d2",rol="conyuge",edad=44, trabajo=list(dinerarias=21000,cotizacionesSs=1334)), list(id="h1",rol="descendiente",edad=12)))

# 12. obligación de declarar (art. 96)
add("obl_varios_pagadores", "ES-AN", "ninguna", "no",
    list(persona("d1","declarante",30, trabajo=list(dinerarias=20000, cotizaciones_ss=1270, otros_pagadores=2000))),
    list(list(id="d1",rol="declarante",edad=30, trabajo=list(dinerarias=20000,cotizacionesSs=1270, otrosPagadores=2000))))
add("obl_alquiler_pequeno", "ES-CL", "ninguna", "no",
    list(persona("d1","declarante",45, trabajo=list(dinerarias=15000, cotizaciones_ss=952.5), capital_inmobiliario=list(list(ingresos=300)))),
    list(list(id="d1",rol="declarante",edad=45, trabajo=list(dinerarias=15000,cotizacionesSs=952.5), capitalInmobiliario=list(list(ingresos=300)))))
add("obl_smi_devolver", "ES-EX", "ninguna", "no",
    list(persona("d1","declarante",25, trabajo=list(dinerarias=16576, cotizaciones_ss=1074.12), retenciones=400)),
    list(list(id="d1",rol="declarante",edad=25, trabajo=list(dinerarias=16576,cotizacionesSs=1074.12), retenciones=400)))

# 13. previsión social: límites por partícipe y 30 % del rendimiento del art. 19
add("ps_pareja_md", "ES-MD", "biparental", "no",
    list(persona("d1","declarante",50, trabajo=list(dinerarias=42000, cotizaciones_ss=2667), prevision_social=list(aportacion_individual=1500)),
         persona("d2","conyuge",48, trabajo=list(dinerarias=6000, cotizaciones_ss=381), prevision_social=list(aportacion_individual=1500))),
    list(list(id="d1",rol="declarante",edad=50, trabajo=list(dinerarias=42000,cotizacionesSs=2667), previsionSocial=list(aportacionIndividual=1500)),
         list(id="d2",rol="conyuge",edad=48, trabajo=list(dinerarias=6000,cotizacionesSs=381), previsionSocial=list(aportacionIndividual=1500))))
add("ps_empresa_cm", "ES-CM", "ninguna", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=18000, cotizaciones_ss=1143), prevision_social=list(aportacion_individual=1500, contribucion_empresarial=8000))),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=18000,cotizacionesSs=1143), previsionSocial=list(aportacionIndividual=1500, contribucionEmpresarial=8000))))

# 14. Navarra: mínimos del art. 62.9 (Ley Foral 22/2023)
add("nc_min_hijo_rentas_bajas", "ES-NC", "monoparental", "no",
    list(persona("d1","declarante",38, trabajo=list(dinerarias=18000, cotizaciones_ss=1143)), persona("h1","descendiente",2)),
    list(list(id="d1",rol="declarante",edad=38, trabajo=list(dinerarias=18000,cotizacionesSs=1143)), list(id="h1",rol="descendiente",edad=2)))
add("nc_min_80", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",80, trabajo=list(dinerarias=22000, cotizaciones_ss=0))),
    list(list(id="d1",rol="declarante",edad=80, trabajo=list(dinerarias=22000,cotizacionesSs=0))))
add("nc_min_pareja_hijos", "ES-NC", "biparental", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=27000, cotizaciones_ss=1714.5)), persona("d2","conyuge",39),
         persona("h1","descendiente",7), persona("h2","descendiente",31), persona("h3","descendiente",1)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=27000,cotizacionesSs=1714.5)), list(id="d2",rol="conyuge",edad=39),
         list(id="h1",rol="descendiente",edad=7), list(id="h2",rol="descendiente",edad=31), list(id="h3",rol="descendiente",edad=1)))

# 15. Navarra: ejemplo 4 del manual de Hacienda Foral y monoparental en conjunta (art. 75.4.ª)
add("nc_ejemplo4_manual", "ES-NC", "biparental", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=16000, cotizaciones_ss=0)),
         persona("d2","conyuge",38, trabajo=list(dinerarias=27000, cotizaciones_ss=0)),
         persona("h1","descendiente",7), persona("h2","descendiente",5), persona("h3","descendiente",2)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=16000,cotizacionesSs=0)),
         list(id="d2",rol="conyuge",edad=38, trabajo=list(dinerarias=27000,cotizacionesSs=0)),
         list(id="h1",rol="descendiente",edad=7), list(id="h2",rol="descendiente",edad=5), list(id="h3",rol="descendiente",edad=2)))
add("nc_familia_numerosa", "ES-NC", "biparental", "general",
    list(persona("d1","declarante",42, trabajo=list(dinerarias=40000, cotizaciones_ss=2540)), persona("d2","conyuge",40),
         persona("h1","descendiente",10), persona("h2","descendiente",6), persona("h3","descendiente",2)),
    list(list(id="d1",rol="declarante",edad=42, trabajo=list(dinerarias=40000,cotizacionesSs=2540)), list(id="d2",rol="conyuge",edad=40),
         list(id="h1",rol="descendiente",edad=10), list(id="h2",rol="descendiente",edad=6), list(id="h3",rol="descendiente",edad=2)))
# 15b. Navarra: tributación conjunta (arts. 73 y 75): tarifa por sujeto pasivo, mínimo personal
# del hijo hasta su cuota, compensación de bases negativas y alquiler de la unidad familiar
add("nc_conjunta_dos_sueldos", "ES-NC", "biparental", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=30000, cotizaciones_ss=1905)),
         persona("d2","conyuge",40, trabajo=list(dinerarias=30000, cotizaciones_ss=1905))),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=30000,cotizacionesSs=1905)),
         list(id="d2",rol="conyuge",edad=40, trabajo=list(dinerarias=30000,cotizacionesSs=1905))))
add("nc_conjunta_hijo_rentas", "ES-NC", "biparental", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=30000, cotizaciones_ss=1905)), persona("d2","conyuge",40),
         persona("h1","descendiente",16, rentas_propias=5000, trabajo=list(dinerarias=5000, cotizaciones_ss=0))),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=30000,cotizacionesSs=1905)), list(id="d2",rol="conyuge",edad=40),
         list(id="h1",rol="descendiente",edad=16, rentasPropias=5000, trabajo=list(dinerarias=5000,cotizacionesSs=0))))
add("nc_conjunta_base_negativa", "ES-NC", "biparental", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=30000, cotizaciones_ss=1905)),
         persona("d2","conyuge",40, actividades=list(metodo="directa_normal", rendimiento_neto_previo=-5000))),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=30000,cotizacionesSs=1905)),
         list(id="d2",rol="conyuge",edad=40, actividades=list(metodo="directa_normal", rendimientoNetoPrevio=-5000))))
add("nc_alquiler_conjunta_manual", "ES-NC", "biparental", "no",
    list(persona("d1","declarante",60, alquiler_vivienda_pagos=3000),
         persona("d2","conyuge",58, trabajo=list(dinerarias=41000, cotizaciones_ss=0), alquiler_vivienda_pagos=3000)),
    list(list(id="d1",rol="declarante",edad=60, alquilerViviendaPagos=3000),
         list(id="d2",rol="conyuge",edad=58, trabajo=list(dinerarias=41000,cotizacionesSs=0), alquilerViviendaPagos=3000)))
# 15c. Navarra: donaciones (art. 62.4 y DFL 2/2023): 25 %, límite del 25 % de la base liquidable
add("nc_donativos", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=30000, cotizaciones_ss=1905), donativos=600)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=30000,cotizacionesSs=1905), donativos=600)))
add("nc_donativos_limite", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",40, capital_mobiliario=list(intereses=18000), donativos=10000)),
    list(list(id="d1",rol="declarante",edad=40, capitalMobiliario=list(intereses=18000), donativos=10000)))
add("nc_donativos_conjunta", "ES-NC", "biparental", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=30000, cotizaciones_ss=1905)),
         persona("d2","conyuge",40, trabajo=list(dinerarias=4000, cotizaciones_ss=0), donativos=5000)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=30000,cotizacionesSs=1905)),
         list(id="d2",rol="conyuge",edad=40, trabajo=list(dinerarias=4000,cotizacionesSs=0), donativos=5000)))
# 15d. Navarra: vivienda habitual adquirida antes de 2013 (DT 15.ª): 15 / 18 / 30 %, base 7.000 / 15.000 €
add("nc_vivienda", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=30000, cotizaciones_ss=1905), vivienda_transitoria_pagos=9000)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=30000,cotizacionesSs=1905), viviendaTransitoriaPagos=9000)))
add("nc_vivienda_dos_hijos", "ES-NC", "biparental", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=30000, cotizaciones_ss=1905), vivienda_transitoria_pagos=9000),
         persona("d2","conyuge",40, trabajo=list(dinerarias=30000, cotizaciones_ss=1905)),
         persona("h1","descendiente",8), persona("h2","descendiente",4)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=30000,cotizacionesSs=1905), viviendaTransitoriaPagos=9000),
         list(id="d2",rol="conyuge",edad=40, trabajo=list(dinerarias=30000,cotizacionesSs=1905)),
         list(id="h1",rol="descendiente",edad=8), list(id="h2",rol="descendiente",edad=4)))
add("nc_vivienda_alfredo_manual", "ES-NC", "monoparental", "general",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=60000, cotizaciones_ss=3810), vivienda_transitoria_pagos=20000),
         persona("h1","descendiente",12), persona("h2","descendiente",9)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=60000,cotizacionesSs=3810), viviendaTransitoriaPagos=20000),
         list(id="h1",rol="descendiente",edad=12), list(id="h2",rol="descendiente",edad=9)))
add("nc_vivienda_monoparental", "ES-NC", "monoparental", "no", titulo_mono = "general",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=30000, cotizaciones_ss=1905), vivienda_transitoria_pagos=9000), persona("h1","descendiente",6)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=30000,cotizacionesSs=1905), viviendaTransitoriaPagos=9000), list(id="h1",rol="descendiente",edad=6)))
add("nc_monoparental_conjunta", "ES-NC", "monoparental", "no",
    list(persona("d1","declarante",42, trabajo=list(dinerarias=34000, cotizaciones_ss=2159)), persona("h1","descendiente",9), persona("h2","descendiente",12)),
    list(list(id="d1",rol="declarante",edad=42, trabajo=list(dinerarias=34000,cotizacionesSs=2159)), list(id="h1",rol="descendiente",edad=9), list(id="h2",rol="descendiente",edad=12)))

# 15e. Navarra: rentas (ficha de Navarra, E1 a E7). Sin imputación de rentas inmobiliarias;
# actividades sin reducción por inicio, 5 % sin tope y directa especial; alquiler de inmuebles con
# gastos hasta los ingresos y reducción del art. 25.2; DT 7.ª con corte a 31-12-2006.
add("nc_imputacion", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",50, trabajo=list(dinerarias=30000, cotizaciones_ss=1905),
                 imputacion_inmobiliaria=list(list(valor_catastral=100000), list(valor_catastral=60000, revisado_10_anios=TRUE)))),
    list(list(id="d1",rol="declarante",edad=50, trabajo=list(dinerarias=30000,cotizacionesSs=1905),
              imputacionInmobiliaria=list(list(valorCatastral=100000), list(valorCatastral=60000, revisado10Anios=TRUE)))))
add("nc_act_simplificada", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",45, actividades=list(metodo="directa_simplificada", rendimiento_neto_previo=60000, inicio_actividad=TRUE))),
    list(list(id="d1",rol="declarante",edad=45, actividades=list(metodo="directa_simplificada", rendimientoNetoPrevio=60000, inicioActividad=TRUE))))
add("nc_act_especial_agraria", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",45, actividades=list(metodo="directa_especial", tipo_especial="agraria", rendimiento_neto_previo=20000, subvenciones=2000))),
    list(list(id="d1",rol="declarante",edad=45, actividades=list(metodo="directa_especial", tipoEspecial="agraria", rendimientoNetoPrevio=20000, subvenciones=2000))))
add("nc_inmuebles_olite_manual", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",55, trabajo=list(dinerarias=25000, cotizaciones_ss=1587), capital_inmobiliario=list(
      list(ingresos=7200, gastos_deducibles=5841, arrendamiento_vivienda=TRUE, tipo_arrendamiento="general"),
      list(ingresos=9600, gastos_deducibles=648)))),
    list(list(id="d1",rol="declarante",edad=55, trabajo=list(dinerarias=25000,cotizacionesSs=1587), capitalInmobiliario=list(
      list(ingresos=7200, gastosDeducibles=5841, arrendamientoVivienda=TRUE, tipoArrendamiento="general"),
      list(ingresos=9600, gastosDeducibles=648)))))
add("nc_inmuebles_reduccion", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",55, trabajo=list(dinerarias=25000, cotizaciones_ss=1587), capital_inmobiliario=list(
      list(ingresos=7200, gastos_deducibles=5841, arrendamiento_vivienda=TRUE, tipo_arrendamiento="zona_tensionada"),
      list(ingresos=9000, gastos_deducibles=2000, arrendamiento_vivienda=TRUE, tipo_arrendamiento="bolsa_publica_zona_tensionada"),
      list(ingresos=3000, gastos_deducibles=2500, gastos_financieros=1500)))),
    list(list(id="d1",rol="declarante",edad=55, trabajo=list(dinerarias=25000,cotizacionesSs=1587), capitalInmobiliario=list(
      list(ingresos=7200, gastosDeducibles=5841, arrendamientoVivienda=TRUE, tipoArrendamiento="zona_tensionada"),
      list(ingresos=9000, gastosDeducibles=2000, arrendamientoVivienda=TRUE, tipoArrendamiento="bolsa_publica_zona_tensionada"),
      list(ingresos=3000, gastosDeducibles=2500, gastosFinancieros=1500)))))
add("nc_dt7_manual", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",70, trabajo=list(dinerarias=15000, cotizaciones_ss=0, pension_jubilacion=TRUE),
      ganancias=list(list(valor_transmision=300000, valor_adquisicion=40000, fecha_adquisicion="1992-05-30",
                          fecha_transmision="2025-09-30", tipo_elemento="inmueble", es_transmision=TRUE)))),
    list(list(id="d1",rol="declarante",edad=70, trabajo=list(dinerarias=15000,cotizacionesSs=0, pensionJubilacion=TRUE),
      ganancias=list(list(valorTransmision=300000, valorAdquisicion=40000, fechaAdquisicion="1992-05-30",
                          fechaTransmision="2025-09-30", tipoElemento="inmueble", esTransmision=TRUE)))))
add("nc_dt7_antiguo", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",70, trabajo=list(dinerarias=15000, cotizaciones_ss=0, pension_jubilacion=TRUE),
      ganancias=list(list(valor_transmision=150000, valor_adquisicion=50000, fecha_adquisicion="1985-06-10",
                          fecha_transmision="2025-06-30", tipo_elemento="inmueble", es_transmision=TRUE)))),
    list(list(id="d1",rol="declarante",edad=70, trabajo=list(dinerarias=15000,cotizacionesSs=0, pensionJubilacion=TRUE),
      ganancias=list(list(valorTransmision=150000, valorAdquisicion=50000, fechaAdquisicion="1985-06-10",
                          fechaTransmision="2025-06-30", tipoElemento="inmueble", esTransmision=TRUE)))))

# 15f. Navarra: emancipación, alquiler por sujeto pasivo y pensiones (ficha de Navarra, E8 a E12)
add("nc_emancipacion_abono", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",34, trabajo=list(dinerarias=18000, cotizaciones_ss=1143), alquiler_vivienda_pagos=7200, cobra_emancipa=TRUE)),
    list(list(id="d1",rol="declarante",edad=34, trabajo=list(dinerarias=18000,cotizacionesSs=1143), alquilerViviendaPagos=7200, cobraEmancipa=TRUE)))
add("nc_emancipacion_pareja", "ES-NC", "biparental", "no",
    list(persona("d1","declarante",26, trabajo=list(dinerarias=15000, cotizaciones_ss=0), alquiler_vivienda_pagos=3900, cobra_emancipa=TRUE),
         persona("d2","conyuge",27, trabajo=list(dinerarias=15000, cotizaciones_ss=0), alquiler_vivienda_pagos=3900)),
    list(list(id="d1",rol="declarante",edad=26, trabajo=list(dinerarias=15000,cotizacionesSs=0), alquilerViviendaPagos=3900, cobraEmancipa=TRUE),
         list(id="d2",rol="conyuge",edad=27, trabajo=list(dinerarias=15000,cotizacionesSs=0), alquilerViviendaPagos=3900)))
add("nc_alquiler_manual_233_2", "ES-NC", "biparental", "no",
    list(persona("d1","declarante",28, trabajo=list(dinerarias=22000, cotizaciones_ss=0), alquiler_vivienda_pagos=9000),
         persona("d2","conyuge",31, trabajo=list(dinerarias=36000, cotizaciones_ss=0), alquiler_vivienda_pagos=9000)),
    list(list(id="d1",rol="declarante",edad=28, trabajo=list(dinerarias=22000,cotizacionesSs=0), alquilerViviendaPagos=9000),
         list(id="d2",rol="conyuge",edad=31, trabajo=list(dinerarias=36000,cotizacionesSs=0), alquilerViviendaPagos=9000)))
add("nc_alquiler_manual_234_4", "ES-NC", "monoparental", "no",
    list(persona("d1","declarante",29, trabajo=list(dinerarias=45000, cotizaciones_ss=0), alquiler_vivienda_pagos=8400), persona("h1","descendiente",6)),
    list(list(id="d1",rol="declarante",edad=29, trabajo=list(dinerarias=45000,cotizacionesSs=0), alquilerViviendaPagos=8400), list(id="h1",rol="descendiente",edad=6)))
add("nc_pension_minima", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",70, trabajo=list(dinerarias=11000, cotizaciones_ss=0, pension_jubilacion=TRUE))),
    list(list(id="d1",rol="declarante",edad=70, trabajo=list(dinerarias=11000,cotizacionesSs=0, pensionJubilacion=TRUE))))
add("nc_pension_complemento", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",70, trabajo=list(dinerarias=11000, cotizaciones_ss=0, pension_jubilacion=TRUE), pension_complemento_minimos=TRUE,
                 capital_mobiliario=list(intereses=15000))),
    list(list(id="d1",rol="declarante",edad=70, trabajo=list(dinerarias=11000,cotizacionesSs=0, pensionJubilacion=TRUE), pensionComplementoMinimos=TRUE,
              capitalMobiliario=list(intereses=15000))))
add("nc_pension_unidad_familiar", "ES-NC", "biparental", "no",
    list(persona("d1","declarante",70, trabajo=list(dinerarias=13000, cotizaciones_ss=0, pension_jubilacion=TRUE)),
         persona("d2","conyuge",68, trabajo=list(dinerarias=14600, cotizaciones_ss=0))),
    list(list(id="d1",rol="declarante",edad=70, trabajo=list(dinerarias=13000,cotizacionesSs=0, pensionJubilacion=TRUE)),
         list(id="d2",rol="conyuge",edad=68, trabajo=list(dinerarias=14600,cotizacionesSs=0))))

# 15g. Navarra: unidad familiar, monoparental, custodia compartida, alimentos y adopción (E13 a E17)
add("nc_conjunta_hijo_mayor", "ES-NC", "biparental", "no",
    list(persona("d1","declarante",50, trabajo=list(dinerarias=30000, cotizaciones_ss=0)), persona("d2","conyuge",50),
         persona("h1","descendiente",22, trabajo=list(dinerarias=12000, cotizaciones_ss=0))),
    list(list(id="d1",rol="declarante",edad=50, trabajo=list(dinerarias=30000,cotizacionesSs=0)), list(id="d2",rol="conyuge",edad=50),
         list(id="h1",rol="descendiente",edad=22, trabajo=list(dinerarias=12000,cotizacionesSs=0))))
add("nc_monoparental_compartida", "ES-NC", "monoparental", "no",
    list(persona("d1","declarante",45, trabajo=list(dinerarias=28000, cotizaciones_ss=0), alquiler_vivienda_pagos=6000),
         persona("h1","descendiente",10, convivencia_meses=0)),
    list(list(id="d1",rol="declarante",edad=45, trabajo=list(dinerarias=28000,cotizacionesSs=0), alquilerViviendaPagos=6000),
         list(id="h1",rol="descendiente",edad=10, convivenciaMeses=0)))
add("nc_monoparental_hijo_mayor", "ES-NC", "monoparental", "no",
    list(persona("d1","declarante",45, trabajo=list(dinerarias=28000, cotizaciones_ss=0), alquiler_vivienda_pagos=6000),
         persona("h1","descendiente",20)),
    list(list(id="d1",rol="declarante",edad=45, trabajo=list(dinerarias=28000,cotizacionesSs=0), alquilerViviendaPagos=6000),
         list(id="h1",rol="descendiente",edad=20)))
add("nc_alimentos_manual_219", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",45, capital_mobiliario=list(base_general_otros=36000),
                 reducciones=list(anualidades_alimentos_hijos=7500), hijos_con_anualidad=2)),
    list(list(id="d1",rol="declarante",edad=45, capitalMobiliario=list(baseGeneralOtros=36000),
              reducciones=list(anualidadesAlimentosHijos=7500), hijosConAnualidad=2)))
add("nc_alimentos_limite", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",45, trabajo=list(dinerarias=32000, cotizaciones_ss=2000),
                 reducciones=list(anualidades_alimentos_hijos=9000), hijos_con_anualidad=2, hijos_con_anualidad_discapacidad=1)),
    list(list(id="d1",rol="declarante",edad=45, trabajo=list(dinerarias=32000,cotizacionesSs=2000),
              reducciones=list(anualidadesAlimentosHijos=9000), hijosConAnualidad=2, hijosConAnualidadDiscapacidad=1)))
add("nc_adopcion", "ES-NC", "biparental", "no",
    list(persona("d1","declarante",45, trabajo=list(dinerarias=60000, cotizaciones_ss=0)),
         persona("d2","conyuge",44, trabajo=list(dinerarias=20000, cotizaciones_ss=0)),
         persona("h1","descendiente",6, anio_adopcion=2025, adopcion_internacional=TRUE),
         persona("h2","descendiente",8, anio_adopcion=2023)),
    list(list(id="d1",rol="declarante",edad=45, trabajo=list(dinerarias=60000,cotizacionesSs=0)),
         list(id="d2",rol="conyuge",edad=44, trabajo=list(dinerarias=20000,cotizacionesSs=0)),
         list(id="h1",rol="descendiente",edad=6, anioAdopcion=2025, adopcionInternacional=TRUE),
         list(id="h2",rol="descendiente",edad=8, anioAdopcion=2023)))
add("nc_custodia_compartida", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",45, trabajo=list(dinerarias=40000, cotizaciones_ss=0)), persona("h1","descendiente",10, convivencia_meses=0)),
    list(list(id="d1",rol="declarante",edad=45, trabajo=list(dinerarias=40000,cotizacionesSs=0)), list(id="h1",rol="descendiente",edad=10, convivenciaMeses=0)))

# 15h. Navarra, tanda 2: cuidado de familiares (62.9.c), cuotas sindicales (62.6), partidos (62.8)
# y límite conjunto del 25 % (64.1)
add("nc_cuidado_monoparental", "ES-NC", "monoparental", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=30000, cotizaciones_ss=0), cuotas_empleada_hogar=3000), persona("h1","descendiente",5)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=30000,cotizacionesSs=0), cuotasEmpleadaHogar=3000), list(id="h1",rol="descendiente",edad=5)))
add("nc_cuidado_pareja_mayor", "ES-NC", "biparental", "no",
    list(persona("d1","declarante",70, trabajo=list(dinerarias=30000, cotizaciones_ss=0)),
         persona("d2","conyuge",50, trabajo=list(dinerarias=30000, cotizaciones_ss=0), cuotas_empleada_hogar=3000)),
    list(list(id="d1",rol="declarante",edad=70, trabajo=list(dinerarias=30000,cotizacionesSs=0)),
         list(id="d2",rol="conyuge",edad=50, trabajo=list(dinerarias=30000,cotizacionesSs=0), cuotasEmpleadaHogar=3000)))
add("nc_sindicato_partidos", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=30000, cotizaciones_ss=0), cuotas_sindicales=800, cuotas_partidos=200)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=30000,cotizacionesSs=0), cuotasSindicales=800, cuotasPartidos=200)))
add("nc_limite25_donativos", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=20000, cotizaciones_ss=0), donativos=6000, cuotas_sindicales=600)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=20000,cotizacionesSs=0), donativos=6000, cuotasSindicales=600)))
add("nc_sindicato_pareja_conjunta", "ES-NC", "biparental", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=9000, cotizaciones_ss=0), cuotas_sindicales=400),
         persona("d2","conyuge",40, trabajo=list(dinerarias=9000, cotizaciones_ss=0), cuotas_sindicales=400, cuotas_partidos=300)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=9000,cotizacionesSs=0), cuotasSindicales=400),
         list(id="d2",rol="conyuge",edad=40, trabajo=list(dinerarias=9000,cotizacionesSs=0), cuotasSindicales=400, cuotasPartidos=300)))

# 15i. Navarra, tanda 2: mecenazgo, renovables (62.12), vehículos (62.13) y recarga (62.14), con el
# límite conjunto del 25 % (64.1)
add("nc_mecenazgo", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=30000, cotizaciones_ss=0), mecenazgo_navarra=400)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=30000,cotizacionesSs=0), mecenazgoNavarra=400)))
add("nc_renovables_bateria", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=34000, cotizaciones_ss=0), inversion_renovables=8000, tipo_renovables=c("sin_emisiones","bateria"))),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=34000,cotizacionesSs=0), inversionRenovables=8000, tipoRenovables=list("sin_emisiones","bateria"))))
add("nc_vehiculo_rentas_bajas", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=24000, cotizaciones_ss=0), compra_vehiculo_electrico=40000)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=24000,cotizacionesSs=0), compraVehiculoElectrico=40000)))
add("nc_vehiculo_hibrido_moto", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=60000, cotizaciones_ss=0), compra_vehiculo_electrico=12000, vehiculo_hibrido=TRUE,
                 categoria_vehiculo="l3_l5", ayuda_vehiculo=1000)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=60000,cotizacionesSs=0), compraVehiculoElectrico=12000, vehiculoHibrido=TRUE,
              categoriaVehiculo="l3_l5", ayudaVehiculo=1000)))
add("nc_vehiculo_pareja", "ES-NC", "biparental", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=25000, cotizaciones_ss=0), compra_vehiculo_electrico=30000),
         persona("d2","conyuge",40, trabajo=list(dinerarias=30000, cotizaciones_ss=0))),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=25000,cotizacionesSs=0), compraVehiculoElectrico=30000),
         list(id="d2",rol="conyuge",edad=40, trabajo=list(dinerarias=30000,cotizacionesSs=0))))
add("nc_recarga", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=30000, cotizaciones_ss=0), instalacion_recarga=6000, potencia_recarga=11)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=30000,cotizacionesSs=0), instalacionRecarga=6000, potenciaRecarga=11)))
add("nc_limite25_mecenazgo_vehiculo", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=20000, cotizaciones_ss=0), mecenazgo_navarra=250, compra_vehiculo_electrico=30000)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=20000,cotizacionesSs=0), mecenazgoNavarra=250, compraVehiculoElectrico=30000)))

# 15j. Navarra, tanda 2: viudedad (68.A) y prestación por nacimiento (68 quater); O20 y O25
add("nc_viudedad_o25", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",55, trabajo=list(dinerarias=9275, cotizaciones_ss=0, pension_viudedad=TRUE), pension_complemento_minimos=TRUE)),
    list(list(id="d1",rol="declarante",edad=55, trabajo=list(dinerarias=9275,cotizacionesSs=0, pensionViudedad=TRUE), pensionComplementoMinimos=TRUE)))
add("nc_viudedad_limite", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",62, trabajo=list(dinerarias=13000, cotizaciones_ss=0, pension_viudedad=TRUE), capital_mobiliario=list(intereses=8000))),
    list(list(id="d1",rol="declarante",edad=62, trabajo=list(dinerarias=13000,cotizacionesSs=0, pensionViudedad=TRUE), capitalMobiliario=list(intereses=8000))))
add("nc_viudedad_sovi_pareja", "ES-NC", "biparental", "no",
    list(persona("d1","declarante",70, trabajo=list(dinerarias=7840, cotizaciones_ss=0, pension_viudedad=TRUE), pension_sovi=TRUE),
         persona("d2","conyuge",68, trabajo=list(dinerarias=15000, cotizaciones_ss=0))),
    list(list(id="d1",rol="declarante",edad=70, trabajo=list(dinerarias=7840,cotizacionesSs=0, pensionViudedad=TRUE), pensionSovi=TRUE),
         list(id="d2",rol="conyuge",edad=68, trabajo=list(dinerarias=15000,cotizacionesSs=0))))
add("nc_nacimiento_o20", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",32, trabajo=list(dinerarias=21360, cotizaciones_ss=0), prestacion_nacimiento=3360)),
    list(list(id="d1",rol="declarante",edad=32, trabajo=list(dinerarias=21360,cotizacionesSs=0), prestacionNacimiento=3360)))
add("nc_nacimiento_rentas_altas", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",35, trabajo=list(dinerarias=47000, cotizaciones_ss=0), prestacion_nacimiento=6000)),
    list(list(id="d1",rol="declarante",edad=35, trabajo=list(dinerarias=47000,cotizacionesSs=0), prestacionNacimiento=6000)))
add("nc_vivienda_intermedia", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",45, capital_mobiliario=list(intereses=23900), vivienda_intermedia_pagos=8000)),
    list(list(id="d1",rol="declarante",edad=45, capitalMobiliario=list(intereses=23900), viviendaIntermediaPagos=8000)))
add("nc_vivienda_intermedia_hijo_disc", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",45, capital_mobiliario=list(intereses=28000), vivienda_intermedia_pagos=8000),
         persona("h1","descendiente",8, discapacidad="33_64")),
    list(list(id="d1",rol="declarante",edad=45, capitalMobiliario=list(intereses=28000), viviendaIntermediaPagos=8000),
         list(id="h1",rol="descendiente",edad=8, discapacidad="33_64")))
add("nc_vivienda_base_compartida", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",45, capital_mobiliario=list(intereses=20000), vivienda_transitoria_pagos=5000, vivienda_intermedia_pagos=4000)),
    list(list(id="d1",rol="declarante",edad=45, capitalMobiliario=list(intereses=20000), viviendaTransitoriaPagos=5000, viviendaIntermediaPagos=4000)))
add("nc_eficiencia_edificio", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",45, trabajo=list(dinerarias=40000, cotizaciones_ss=0), eficiencia_energetica_pagos=8000)),
    list(list(id="d1",rol="declarante",edad=45, trabajo=list(dinerarias=40000,cotizacionesSs=0), eficienciaEnergeticaPagos=8000)))
# Navarra: cierre de provisionales (2026-12-06)
add("nc_vivienda_bases_previas", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",45, capital_mobiliario=list(intereses=20000), vivienda_transitoria_pagos=5000, vivienda_intermedia_pagos=4000, vivienda_bases_previas=117000)),
    list(list(id="d1",rol="declarante",edad=45, capitalMobiliario=list(intereses=20000), viviendaTransitoriaPagos=5000, viviendaIntermediaPagos=4000, viviendaBasesPrevias=117000)))
add("nc_vivienda_bases_previas_conj", "ES-NC", "biparental", "no",
    list(persona("d1","declarante",45, trabajo=list(dinerarias=30000, cotizaciones_ss=0), vivienda_transitoria_pagos=5000, vivienda_bases_previas=119000),
         persona("d2","conyuge",45, trabajo=list(dinerarias=30000, cotizaciones_ss=0), vivienda_bases_previas=119000)),
    list(list(id="d1",rol="declarante",edad=45, trabajo=list(dinerarias=30000,cotizacionesSs=0), viviendaTransitoriaPagos=5000, viviendaBasesPrevias=119000),
         list(id="d2",rol="conyuge",edad=45, trabajo=list(dinerarias=30000,cotizacionesSs=0), viviendaBasesPrevias=119000)))
add("nc_eficiencia_arrastre", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",45, trabajo=list(dinerarias=40000, cotizaciones_ss=0), eficiencia_energetica_pagos=3000,
                 eficiencia_energetica_pendiente=4000, ayuda_eficiencia_energetica=500, eficiencia_energetica_base_previa=11000)),
    list(list(id="d1",rol="declarante",edad=45, trabajo=list(dinerarias=40000,cotizacionesSs=0), eficienciaEnergeticaPagos=3000,
              eficienciaEnergeticaPendiente=4000, ayudaEficienciaEnergetica=500, eficienciaEnergeticaBasePrevia=11000)))
add("nc_emancipa_referencia", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",26, trabajo=list(dinerarias=25000, cotizaciones_ss=0), capital_mobiliario=list(intereses=5000),
                 alquiler_vivienda_pagos=7200, cobra_emancipa=TRUE, rentas_referencia_emancipa=20000)),
    list(list(id="d1",rol="declarante",edad=26, trabajo=list(dinerarias=25000,cotizacionesSs=0), capitalMobiliario=list(intereses=5000),
              alquilerViviendaPagos=7200, cobraEmancipa=TRUE, rentasReferenciaEmancipa=20000)))
add("nc_emancipa_dos_titulares", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",26, trabajo=list(dinerarias=15000, cotizaciones_ss=0), alquiler_vivienda_pagos=3900, cobra_emancipa=TRUE,
                 alquiler_mensual=650, titulares_alquiler=2)),
    list(list(id="d1",rol="declarante",edad=26, trabajo=list(dinerarias=15000,cotizacionesSs=0), alquilerViviendaPagos=3900, cobraEmancipa=TRUE,
              alquilerMensual=650, titularesAlquiler=2)))
add("nc_emancipa_dos_titulares_2026", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",26, trabajo=list(dinerarias=15000, cotizaciones_ss=0), alquiler_vivienda_pagos=3900, cobra_emancipa=TRUE,
                 alquiler_mensual=650, titulares_alquiler=2)),
    list(list(id="d1",rol="declarante",edad=26, trabajo=list(dinerarias=15000,cotizacionesSs=0), alquilerViviendaPagos=3900, cobraEmancipa=TRUE,
              alquilerMensual=650, titularesAlquiler=2)), ejercicio = 2026)
add("nc_jubilacion_dias_rg", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",70, trabajo=list(dinerarias=6000, cotizaciones_ss=0, pension_jubilacion=TRUE), pension_complemento_minimos=TRUE,
                 pension_dias=182, dias_renta_garantizada=30)),
    list(list(id="d1",rol="declarante",edad=70, trabajo=list(dinerarias=6000,cotizacionesSs=0, pensionJubilacion=TRUE), pensionComplementoMinimos=TRUE,
              pensionDias=182, diasRentaGarantizada=30)))
add("nc_jubilacion_sovi", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",70, trabajo=list(dinerarias=7840, cotizaciones_ss=0, pension_jubilacion=TRUE), pension_sovi=TRUE)),
    list(list(id="d1",rol="declarante",edad=70, trabajo=list(dinerarias=7840,cotizacionesSs=0, pensionJubilacion=TRUE), pensionSovi=TRUE)))
add("nc_jubilacion_patrimonio_uf", "ES-NC", "biparental", "no",
    list(persona("d1","declarante",70, trabajo=list(dinerarias=12241.60, cotizaciones_ss=0, pension_jubilacion=TRUE), pension_complemento_minimos=TRUE),
         persona("d2","conyuge",68, trabajo=list(dinerarias=8000, cotizaciones_ss=0), obligado_patrimonio=TRUE)),
    list(list(id="d1",rol="declarante",edad=70, trabajo=list(dinerarias=12241.60,cotizacionesSs=0, pensionJubilacion=TRUE), pensionComplementoMinimos=TRUE),
         list(id="d2",rol="conyuge",edad=68, trabajo=list(dinerarias=8000,cotizacionesSs=0), obligadoPatrimonio=TRUE)))
add("nc_jubilacion_conyuge_cargo", "ES-NC", "biparental", "no",
    list(persona("d1","declarante",70, trabajo=list(dinerarias=14000, cotizaciones_ss=0, pension_jubilacion=TRUE), pension_conyuge_a_cargo=TRUE),
         persona("d2","conyuge",68)),
    list(list(id="d1",rol="declarante",edad=70, trabajo=list(dinerarias=14000,cotizacionesSs=0, pensionJubilacion=TRUE), pensionConyugeACargo=TRUE),
         list(id="d2",rol="conyuge",edad=68)))
add("nc_viudedad_2026_limite", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",55, trabajo=list(dinerarias=9931.60, cotizaciones_ss=0, pension_viudedad=TRUE), pension_complemento_minimos=TRUE,
                 capital_mobiliario=list(intereses=10000))),
    list(list(id="d1",rol="declarante",edad=55, trabajo=list(dinerarias=9931.60,cotizacionesSs=0, pensionViudedad=TRUE), pensionComplementoMinimos=TRUE,
              capitalMobiliario=list(intereses=10000))), ejercicio = 2026)
add("nc_viudedad_cargas", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",55, trabajo=list(dinerarias=9275, cotizaciones_ss=0, pension_viudedad=TRUE), pension_complemento_minimos=TRUE,
                 pension_cargas_familiares=TRUE)),
    list(list(id="d1",rol="declarante",edad=55, trabajo=list(dinerarias=9275,cotizacionesSs=0, pensionViudedad=TRUE), pensionComplementoMinimos=TRUE,
              pensionCargasFamiliares=TRUE)))

# 16. Varios ejercicios: 2026 en el País Vasco (tarifa general deflactada, escala del ahorro nueva)
add("ej2026_pv_bi", "ES-PV-BI", "ninguna", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=30000, cotizaciones_ss=1905),
                 capital_mobiliario=list(intereses=12000), retenciones=4000)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=30000,cotizacionesSs=1905),
              capitalMobiliario=list(intereses=12000), retenciones=4000)), ejercicio = 2026)
add("ej2026_md", "ES-MD", "ninguna", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=30000, cotizaciones_ss=1905), retenciones=4000)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=30000,cotizacionesSs=1905), retenciones=4000)),
    ejercicio = 2026)

# 17. Ejercicio 2026, núcleo estatal: DA 61.ª del RDL 5/2026 (590,89 € hasta el SMI de 17.094 €)
add("ej2026_smi_cm", "ES-CM", "ninguna", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=17094, cotizaciones_ss=1111.11))),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=17094,cotizacionesSs=1111.11))), ejercicio = 2026)
add("ej2026_da61_tramo", "ES-MD", "ninguna", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=18500, cotizaciones_ss=1202.50), retenciones=900)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=18500,cotizacionesSs=1202.50), retenciones=900)), ejercicio = 2026)

# 18. Ejercicio 2026, forales: +2 % en el País Vasco (overrides de Bizkaia y Araba) y LF 17/2025 en Navarra
fam26_r <- list(persona("d1","declarante",45, trabajo=list(dinerarias=40000, cotizaciones_ss=2540)),
                persona("h1","descendiente",8), persona("h2","descendiente",4))
fam26_js <- list(list(id="d1",rol="declarante",edad=45, trabajo=list(dinerarias=40000,cotizacionesSs=2540)),
                 list(id="h1",rol="descendiente",edad=8), list(id="h2",rol="descendiente",edad=4))
add("ej2026_pv_ss_familia", "ES-PV-SS", "ninguna", "no", fam26_r, fam26_js, ejercicio = 2026)
add("ej2026_pv_vi_familia", "ES-PV-VI", "ninguna", "no", fam26_r, fam26_js, ejercicio = 2026)
add("ej2026_pv_bi_gran_dependencia", "ES-PV-BI", "ninguna", "no",
    list(persona("d1","declarante",50, trabajo=list(dinerarias=40000, cotizaciones_ss=2540), discapacidad="65_mas", ayuda_terceros=TRUE)),
    list(list(id="d1",rol="declarante",edad=50, trabajo=list(dinerarias=40000,cotizacionesSs=2540), discapacidad="65_mas", ayudaTerceros=TRUE)),
    ejercicio = 2026)
add("ej2026_pv_ss_ahorro", "ES-PV-SS", "ninguna", "no",
    list(persona("d1","declarante",40, capital_mobiliario=list(intereses=15400))),
    list(list(id="d1",rol="declarante",edad=40, capitalMobiliario=list(intereses=15400))), ejercicio = 2026)
for (b in list(c(15000, 953), c(24000, 1524), c(33000, 2096)))
  add(sprintf("ej2026_nc_%d", b[1]), "ES-NC", "ninguna", "no",
      list(persona("d1","declarante",40, trabajo=list(dinerarias=b[1], cotizaciones_ss=b[2]))),
      list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=b[1],cotizacionesSs=b[2]))), ejercicio = 2026)
add("ej2026_nc_pension", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",70, trabajo=list(dinerarias=14000, cotizaciones_ss=0, pension_jubilacion=TRUE))),
    list(list(id="d1",rol="declarante",edad=70, trabajo=list(dinerarias=14000,cotizacionesSs=0, pensionJubilacion=TRUE))),
    ejercicio = 2026)

# 19. Cotizaciones del trabajador y sueldo neto (R/15_sueldo_neto.R ↔ irpfsim.sueldoNeto)
casos_neto <- list(
  list(id = "neto26_md_30000", bruto = 30000, territorio = "ES-MD", ejercicio = 2026),
  list(id = "neto26_cm_temporal_hijo", bruto = 24000, territorio = "ES-CM", ejercicio = 2026, hijos = c(2), tipo_contrato = "temporal"),
  list(id = "neto26_ct_80000_solidaridad", bruto = 80000, territorio = "ES-CT", ejercicio = 2026, edad = 50, hijos = c(8, 12)),
  list(id = "neto25_an_100000", bruto = 100000, territorio = "ES-AN", ejercicio = 2025),
  list(id = "neto26_smi_ex", bruto = 17094, territorio = "ES-EX", ejercicio = 2026, edad = 23),
  list(id = "neto26_pv_bi_plan", bruto = 45000, territorio = "ES-PV-BI", ejercicio = 2026, aportacion_plan = 3000),
  list(id = "neto26_nc_hijo", bruto = 38000, territorio = "ES-NC", ejercicio = 2026, hijos = c(0)),
  list(id = "neto26_vc_plan_donativos", bruto = 52000, territorio = "ES-VC", ejercicio = 2026, aportacion_plan = 1500, donativos = 400)
)
# 19. Ejercicio 2026, régimen común: escalas de Extremadura (Ley 2/2026) y la C. Valenciana
#     (Ley 5/2026); Andalucía y Canarias, heredadas de 2025. Erratas forales de 2025 (Araba).
for (t in c("ES-EX", "ES-VC", "ES-AN", "ES-CN"))
  add(sprintf("ej2026_%s_soltero30", tolower(sub("ES-", "", t))), t, "ninguna", "no",
      list(persona("d1","declarante",35, trabajo=list(dinerarias=30000, cotizaciones_ss=1905), retenciones=3500)),
      list(list(id="d1",rol="declarante",edad=35, trabajo=list(dinerarias=30000,cotizacionesSs=1905), retenciones=3500)),
      ejercicio = 2026)
add("ej2026_vc_120000", "ES-VC", "ninguna", "no",
    list(persona("d1","declarante",35, trabajo=list(dinerarias=120000, cotizaciones_ss=4900))),
    list(list(id="d1",rol="declarante",edad=35, trabajo=list(dinerarias=120000,cotizacionesSs=4900))), ejercicio = 2026)
add("ej2026_ex_familia", "ES-EX", "biparental", "no",
    list(persona("d1","declarante",40, trabajo=list(dinerarias=45000, cotizaciones_ss=2857)),
         persona("d2","conyuge",38, trabajo=list(dinerarias=20000, cotizaciones_ss=1270)),
         persona("h1","descendiente",8), persona("h2","descendiente",4)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=45000,cotizacionesSs=2857)),
         list(id="d2",rol="conyuge",edad=38, trabajo=list(dinerarias=20000,cotizacionesSs=1270)),
         list(id="h1",rol="descendiente",edad=8), list(id="h2",rol="descendiente",edad=4)), ejercicio = 2026)
add("pv_vi_familia_2025", "ES-PV-VI", "ninguna", "no", fam26_r, fam26_js, ejercicio = 2025)
# 20. Rescate en capital de un plan de pensiones con la reducción del 40 % de la DT 12.ª
add("dt12_md_capital", "ES-MD", "ninguna", "no",
    list(persona("d1","declarante",66, trabajo=list(dinerarias=75000, cotizaciones_ss=0, prestacion_dt12=30000))),
    list(list(id="d1",rol="declarante",edad=66, trabajo=list(dinerarias=75000,cotizacionesSs=0, prestacionDt12=30000))), ejercicio = 2026)
add("dt12_cl_capital_2025", "ES-CL", "ninguna", "no",
    list(persona("d1","declarante",65, trabajo=list(dinerarias=40000, cotizaciones_ss=0, prestacion_dt12=40000))),
    list(list(id="d1",rol="declarante",edad=65, trabajo=list(dinerarias=40000,cotizacionesSs=0, prestacionDt12=40000))))

# 20. Calculadora completa (2026-11-12): todos los datos que pide el formulario — trabajo con
#     especie, otros gastos, movilidad e irregular; seguros; dos alquileres (uno con el tope de
#     intereses y reparación del art. 23.1.a LIRPF); dos imputaciones; autónomo que empieza;
#     ventas con DT 9.ª y pérdidas; premios; planes; pensión compensatoria y anualidades;
#     hijo con discapacidad en custodia compartida y ascendiente con discapacidad.
form_r <- list(
  persona("d1","declarante",52, discapacidad="33_64",
    trabajo=list(dinerarias=38000, especie=1200, cotizaciones_ss=2400, otros_gastos=300,
                 movilidad_geografica=TRUE, trabajador_activo_discapacidad=TRUE,
                 rendimiento_irregular=list(importe=6000, anios=3)),
    capital_mobiliario=list(intereses=400, dividendos=900, seguros=250),
    capital_inmobiliario=list(
      list(ingresos=9600, gastos_financieros=1500, gastos_deducibles=2100, arrendamiento_vivienda=TRUE, tipo_arrendamiento="general"),
      list(ingresos=3000, gastos_financieros=4200, gastos_deducibles=600, arrendamiento_vivienda=FALSE)),
    imputacion_inmobiliaria=list(list(valor_catastral=80000, revisado_10_anios=TRUE),
                                 list(valor_catastral=30000, revisado_10_anios=FALSE)),
    actividades=list(metodo="directa_simplificada", rendimiento_neto_previo=12000, inicio_actividad=TRUE),
    ganancias=list(
      list(valor_transmision=180000, valor_adquisicion=60000, fecha_adquisicion="1992-04-10",
           fecha_transmision="2025-09-15", tipo_elemento="inmueble", es_transmision=TRUE),
      list(valor_transmision=8000, valor_adquisicion=11000, fecha_adquisicion="2021-02-01",
           fecha_transmision="2025-05-20", tipo_elemento="fondo", es_transmision=TRUE)),
    ganancias_perdidas_no_transmision=1500,
    prevision_social=list(aportacion_individual=1500, contribucion_empresarial=1000),
    reducciones=list(pensiones_compensatorias=2400, anualidades_alimentos_hijos=3600),
    alquiler_vivienda_pagos=0, donativos=150, retenciones=9000),
  persona("d2","conyuge",49, trabajo=list(dinerarias=21000, cotizaciones_ss=1330),
          capital_mobiliario=list(intereses=120), prevision_social=list(aportacion_individual=800),
          retenciones=2300),
  persona("h1","descendiente",12, discapacidad="33_64", convivencia_meses=0),
  persona("h2","descendiente",2),
  persona("a1","ascendiente",81, discapacidad="65_mas", rentas_propias=6000))
form_js <- list(
  list(id="d1",rol="declarante",edad=52,discapacidad="33_64",
    trabajo=list(dinerarias=38000, especie=1200, cotizacionesSs=2400, otrosGastos=300,
                 movilidadGeografica=TRUE, trabajadorActivoDiscapacidad=TRUE,
                 rendimientoIrregular=list(importe=6000, anios=3)),
    capitalMobiliario=list(intereses=400, dividendos=900, seguros=250),
    capitalInmobiliario=list(
      list(ingresos=9600, gastosFinancieros=1500, gastosDeducibles=2100, arrendamientoVivienda=TRUE, tipoArrendamiento="general"),
      list(ingresos=3000, gastosFinancieros=4200, gastosDeducibles=600, arrendamientoVivienda=FALSE)),
    imputacionInmobiliaria=list(list(valorCatastral=80000, revisado10Anios=TRUE),
                                list(valorCatastral=30000, revisado10Anios=FALSE)),
    actividades=list(metodo="directa_simplificada", rendimientoNetoPrevio=12000, inicioActividad=TRUE),
    ganancias=list(
      list(valorTransmision=180000, valorAdquisicion=60000, fechaAdquisicion="1992-04-10",
           fechaTransmision="2025-09-15", tipoElemento="inmueble", esTransmision=TRUE),
      list(valorTransmision=8000, valorAdquisicion=11000, fechaAdquisicion="2021-02-01",
           fechaTransmision="2025-05-20", tipoElemento="fondo", esTransmision=TRUE)),
    gananciasPerdidasNoTransmision=1500,
    previsionSocial=list(aportacionIndividual=1500, contribucionEmpresarial=1000),
    reducciones=list(pensionesCompensatorias=2400, anualidadesAlimentosHijos=3600),
    alquilerViviendaPagos=0, donativos=150, retenciones=9000),
  list(id="d2",rol="conyuge",edad=49, trabajo=list(dinerarias=21000, cotizacionesSs=1330),
       capitalMobiliario=list(intereses=120), previsionSocial=list(aportacionIndividual=800), retenciones=2300),
  list(id="h1",rol="descendiente",edad=12,discapacidad="33_64",convivenciaMeses=0),
  list(id="h2",rol="descendiente",edad=2),
  list(id="a1",rol="ascendiente",edad=81,discapacidad="65_mas",rentasPropias=6000))
for (t in c("ES-MD", "ES-AN", "ES-CT", "ES-PV-BI", "ES-NC"))
  add(paste0("formulario_completo_", t), t, "biparental", "general", form_r, form_js)
# el mismo declarante sin pareja (monoparental): los alquileres y la imputación en su ámbito
add("formulario_completo_mono_MD", "ES-MD", "monoparental", "no", form_r[c(1, 3, 4)], form_js[c(1, 3, 4)])

# 21. Alquiler de vivienda con los porcentajes de params (común y País Vasco) y DT 9.ª sin
#     fecha de transmisión (31-12 del ejercicio del hogar), 2025 y 2026 (2026-11-23)
for (ta in c("general", "zona_tensionada_bajada", "joven_o_admon", "rehabilitacion",
             "zona_tensionada", "programas_publicos", "vivienda_habitual")) for (t in c("ES-MD", "ES-PV-BI")) {
  add(paste0("alquiler_", ta, "_", t), t, "ninguna", "no",
      list(persona("d1","declarante",45, trabajo=list(dinerarias=30000, cotizaciones_ss=1905),
        capital_inmobiliario=list(list(ingresos=12000, gastos_financieros=1500, gastos_deducibles=2500,
                                       arrendamiento_vivienda=TRUE, tipo_arrendamiento=ta)))),
      list(list(id="d1",rol="declarante",edad=45, trabajo=list(dinerarias=30000,cotizacionesSs=1905),
        capitalInmobiliario=list(list(ingresos=12000, gastosFinancieros=1500, gastosDeducibles=2500,
                                      arrendamientoVivienda=TRUE, tipoArrendamiento=ta)))))
}
for (ej in c(2025, 2026)) for (t in c("ES-MD", "ES-PV-SS", "ES-NC")) {
  add(paste0("dt9_sin_fecha_", ej, "_", t), t, "ninguna", "no",
      list(persona("d1","declarante",70, trabajo=list(dinerarias=18000),
        ganancias=list(list(valor_transmision=50000, valor_adquisicion=10000, fecha_adquisicion="1990-06-01",
                            tipo_elemento="accion_cotizada", es_transmision=TRUE)))),
      list(list(id="d1",rol="declarante",edad=70, trabajo=list(dinerarias=18000),
        ganancias=list(list(valorTransmision=50000, valorAdquisicion=10000, fechaAdquisicion="1990-06-01",
                            tipoElemento="accion_cotizada", esTransmision=TRUE)))),
      ejercicio = ej)
}

# 22. Deducciones de familia compartidas (2026-12-06): acogimiento de menores y de mayores,
#     adopción internacional y enfermedad celíaca (docs/03, «Deducciones de familia compartidas»)
fam_r <- function(extra_d1 = list(), hijos) c(list(
  do.call(persona, c(list("d1","declarante",45, trabajo=list(dinerarias=30000, cotizaciones_ss=1905)), extra_d1)),
  persona("d2","conyuge",44, trabajo=list(dinerarias=14000, cotizaciones_ss=889))), hijos)
fam_js <- function(extra_d1 = list(), hijos) c(list(
  c(list(id="d1",rol="declarante",edad=45, trabajo=list(dinerarias=30000,cotizacionesSs=1905)), extra_d1),
  list(id="d2",rol="conyuge",edad=44, trabajo=list(dinerarias=14000,cotizacionesSs=889))), hijos)
acog_r <- list(persona("h1","descendiente",6, acogimiento_familiar=TRUE), persona("h2","descendiente",12, acogimiento_familiar=TRUE))
acog_js <- list(list(id="h1",rol="descendiente",edad=6, acogimientoFamiliar=TRUE), list(id="h2",rol="descendiente",edad=12, acogimientoFamiliar=TRUE))
for (t in c("ES-CN", "ES-CB", "ES-EX", "ES-GA"))
  add(paste0("fam_acogimiento_", t), t, "biparental", "no", fam_r(hijos = acog_r), fam_js(hijos = acog_js))
add("fam_ar_adopcion_internacional", "ES-AR", "biparental", "no",
    fam_r(hijos = list(persona("h1","descendiente",2, adopcion_internacional=TRUE, nacido_en_ejercicio=TRUE))),
    fam_js(hijos = list(list(id="h1",rol="descendiente",edad=2, adopcionInternacional=TRUE, nacidoEnEjercicio=TRUE))))
add("fam_as_adopcion_acogimiento", "ES-AS", "biparental", "no",
    fam_r(list(personas_acogidas_mayores_65=1), c(acog_r, list(persona("h3","descendiente",3, adopcion_internacional=TRUE, nacido_en_ejercicio=TRUE)))),
    fam_js(list(personasAcogidasMayores65=1), c(acog_js, list(list(id="h3",rol="descendiente",edad=3, adopcionInternacional=TRUE, nacidoEnEjercicio=TRUE)))))
add("fam_cm_acogimientos", "ES-CM", "monoparental", "no",
    c(list(persona("d1","declarante",50, trabajo=list(dinerarias=27000, cotizaciones_ss=1715), personas_acogidas_mayores=1)), acog_r),
    c(list(list(id="d1",rol="declarante",edad=50, trabajo=list(dinerarias=27000,cotizacionesSs=1715), personasAcogidasMayores=1)), acog_js))
add("fam_mc_acogimiento_mayores", "ES-MC", "biparental", "no",
    fam_r(list(personas_acogidas_mayores=1), list()), fam_js(list(personasAcogidasMayores=1), list()))
add("fam_ri_acogimiento_celiaca", "ES-RI", "biparental", "no",
    fam_r(list(enfermedad_celiaca=TRUE), c(acog_r, list(persona("h3","descendiente",9, enfermedad_celiaca=TRUE)))),
    fam_js(list(enfermedadCeliaca=TRUE), c(acog_js, list(list(id="h3",rol="descendiente",edad=9, enfermedadCeliaca=TRUE)))))

# 23. Deducciones de vivienda compartidas (2026-12-06): CLM, Murcia, La Rioja, Extremadura, C. Valenciana,
#     Illes Balears y Asturias (base_gate menos_minimo_descendientes y varias circunstancias a la vez)
add("viv_cm_alquiler_mono", "ES-CM", "monoparental", "no",
    list({d <- persona("d1","declarante",40, trabajo=list(dinerarias=18000, cotizaciones_ss=1143)); d$alquiler_vivienda_pagos <- 5000; d}, persona("h1","descendiente",8)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=18000,cotizacionesSs=1143), alquilerViviendaPagos=5000), list(id="h1",rol="descendiente",edad=8)))
add("viv_cm_alquiler_joven_municipio", "ES-CM", "ninguna", "no",
    list({d <- persona("d1","declarante",30, trabajo=list(dinerarias=14000, cotizaciones_ss=889)); d$alquiler_vivienda_pagos <- 4000; d}),
    list(list(id="d1",rol="declarante",edad=30, trabajo=list(dinerarias=14000,cotizacionesSs=889), alquilerViviendaPagos=4000)), municipio = 2000)
add("viv_cm_intereses", "ES-CM", "ninguna", "no",
    list({d <- persona("d1","declarante",35, trabajo=list(dinerarias=30000, cotizaciones_ss=1905)); d$intereses_hipoteca_vivienda_habitual <- 800; d$primera_vivienda <- TRUE; d$hipoteca_interes_variable <- TRUE; d}),
    list(list(id="d1",rol="declarante",edad=35, trabajo=list(dinerarias=30000,cotizacionesSs=1905), interesesHipotecaViviendaHabitual=800, primeraVivienda=TRUE, hipotecaInteresVariable=TRUE)))
add("viv_mc_joven", "ES-MC", "ninguna", "no",
    list({d <- persona("d1","declarante",38, trabajo=list(dinerarias=30000, cotizaciones_ss=1905)); d$pagos_adquisicion_vivienda_habitual <- 8000; d$vivienda_nueva_construccion <- TRUE; d}),
    list(list(id="d1",rol="declarante",edad=38, trabajo=list(dinerarias=30000,cotizacionesSs=1905), pagosAdquisicionViviendaHabitual=8000, viviendaNuevaConstruccion=TRUE)))
add("viv_ri_joven", "ES-RI", "ninguna", "no",
    list({d <- persona("d1","declarante",30, trabajo=list(dinerarias=20000, cotizaciones_ss=1271)); d$pagos_adquisicion_vivienda_habitual <- 10000; d}),
    list(list(id="d1",rol="declarante",edad=30, trabajo=list(dinerarias=20000,cotizacionesSs=1271), pagosAdquisicionViviendaHabitual=10000)))
add("viv_ex_municipio", "ES-EX", "ninguna", "no",
    list({d <- persona("d1","declarante",30, trabajo=list(dinerarias=24000, cotizaciones_ss=1524)); d$pagos_adquisicion_vivienda_sin_intereses <- 6000; d$intereses_hipoteca_vivienda_habitual <- 1200; d$primera_vivienda <- TRUE; d}),
    list(list(id="d1",rol="declarante",edad=30, trabajo=list(dinerarias=24000,cotizacionesSs=1524), pagosAdquisicionViviendaSinIntereses=6000, interesesHipotecaViviendaHabitual=1200, primeraVivienda=TRUE)), municipio = 1500)
add("viv_ex_victima", "ES-EX", "ninguna", "no",
    list({d <- persona("d1","declarante",50, trabajo=list(dinerarias=15000, cotizaciones_ss=953)); d$pagos_adquisicion_vivienda_sin_intereses <- 12000; d$primera_vivienda <- TRUE; d$vivienda_protegida <- TRUE; d$victima_terrorismo <- TRUE; d}),
    list(list(id="d1",rol="declarante",edad=50, trabajo=list(dinerarias=15000,cotizacionesSs=953), pagosAdquisicionViviendaSinIntereses=12000, primeraVivienda=TRUE, viviendaProtegida=TRUE, victimaTerrorismo=TRUE)))
add("viv_vc_taper", "ES-VC", "ninguna", "no",
    list({d <- persona("d1","declarante",30, trabajo=list(dinerarias=32000, cotizaciones_ss=2033)); d$pagos_adquisicion_vivienda_sin_intereses <- 10000; d$primera_vivienda <- TRUE; d$alquiler_traslado_actividad_vc <- 3000; d}),
    list(list(id="d1",rol="declarante",edad=30, trabajo=list(dinerarias=32000,cotizacionesSs=2033), pagosAdquisicionViviendaSinIntereses=10000, primeraVivienda=TRUE, alquilerTrasladoActividadVc=3000)))
add("viv_ib_traslado", "ES-IB", "ninguna", "no",
    list({d <- persona("d1","declarante",35, trabajo=list(dinerarias=30000, cotizaciones_ss=1905)); d$alquiler_traslado_isla_ib <- 4000; d}),
    list(list(id="d1",rol="declarante",edad=35, trabajo=list(dinerarias=30000,cotizacionesSs=1905), alquilerTrasladoIslaIb=4000)))
add("viv_as_protegida", "ES-AS", "ninguna", "no",
    list({d <- persona("d1","declarante",40, trabajo=list(dinerarias=30000, cotizaciones_ss=1905)); d$pagos_adquisicion_vivienda_habitual <- 7000; d$vivienda_protegida <- TRUE; d$compra_vivienda_en_ejercicio <- TRUE; d}),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=30000,cotizacionesSs=1905), pagosAdquisicionViviendaHabitual=7000, viviendaProtegida=TRUE, compraViviendaEnEjercicio=TRUE)))
add("viv_mc_fn_especial", "ES-MC", "monoparental", "especial",
    list({d <- persona("d1","declarante",45, trabajo=list(dinerarias=40000, cotizaciones_ss=2540)); d$pagos_nueva_vivienda_familia_numerosa <- 7000; d},
         persona("h1","descendiente",8), persona("h2","descendiente",5)),
    list(list(id="d1",rol="declarante",edad=45, trabajo=list(dinerarias=40000,cotizacionesSs=2540), pagosNuevaViviendaFamiliaNumerosa=7000),
         list(id="h1",rol="descendiente",edad=8), list(id="h2",rol="descendiente",edad=5)))

# Cotejo con el BOE y el Manual 2025 (AS, CB, RI, IB, AR; docs/03, «Cotejo de deducciones de
# Asturias, Cantabria, La Rioja, Illes Balears y Aragón»)
# Asturias: familia equiparada a numerosa + alquiler al 30 % (monoparental) + 2.º hijo en concejo
# en riesgo de despoblamiento; la de 0-3 años cede ante la de hasta 25 (incompatibles)
add("as_equiparada_alquiler_concejo", "ES-AS", "monoparental", "no",
    list(persona("d1","declarante",38, trabajo=list(dinerarias=28000, cotizaciones_ss=1778), alquiler_vivienda_pagos=4800),
         {h <- persona("h1","descendiente",0, nacido_en_ejercicio=TRUE); h$gastos_guarderia <- 2000; h},
         persona("h2","descendiente",6)),
    list(list(id="d1",rol="declarante",edad=38, trabajo=list(dinerarias=28000,cotizacionesSs=1778), alquilerViviendaPagos=4800),
         list(id="h1",rol="descendiente",edad=0, nacidoEnEjercicio=TRUE, gastosGuarderia=2000),
         list(id="h2",rol="descendiente",edad=6)), despoblada = TRUE)
# Asturias, cotejo de las provisionales (2026-12-09): monoparental con descendientes del art. 12.2
# (menor con rentas > 8.000 € no cuenta; mayor con discapacidad y rentas <= 8.000 € sí), gastos de
# 0 a 3 años al 30 % en concejo en riesgo de despoblamiento, gastos vitales de dos cónyuges jóvenes
# en conjunta y celíaca (propio sin prorrateo, hijo a partes iguales)
add("as_mono_art12_alquiler", "ES-AS", "monoparental", "no",
    list(persona("d1","declarante",45, trabajo=list(dinerarias=30000, cotizaciones_ss=1905), alquiler_vivienda_pagos=4000),
         persona("h1","descendiente",10, rentas_propias=7000),
         persona("h2","descendiente",22, discapacidad="33_64", rentas_propias=5000)),
    list(list(id="d1",rol="declarante",edad=45, trabajo=list(dinerarias=30000,cotizacionesSs=1905), alquilerViviendaPagos=4000),
         list(id="h1",rol="descendiente",edad=10, rentasPropias=7000),
         list(id="h2",rol="descendiente",edad=22, discapacidad="33_64", rentasPropias=5000)))
# Asturias al 100 % (2026-12-09): art. 12 con custodia compartida (convivencia 0), hijo internado,
# convivencia con un mayor con rentas <= 8.000 € y anualidades por alimentos exentas (base + 18.000 <= 45.000)
add("as_mono_art12_extras", "ES-AS", "monoparental", "no",
    list({d <- persona("d1","declarante",45, trabajo=list(dinerarias=30000, cotizaciones_ss=1905), alquiler_vivienda_pagos=4000); d$anualidades_alimentos_exentas <- 18000; d},
         persona("h1","descendiente",12, convivencia_meses=0),
         {h <- persona("h2","descendiente",9, convivencia_meses=0); h$internado_centro <- TRUE; h},
         persona("h3","descendiente",22, rentas_propias=5000)),
    list(list(id="d1",rol="declarante",edad=45, trabajo=list(dinerarias=30000,cotizacionesSs=1905), alquilerViviendaPagos=4000, anualidadesAlimentosExentas=18000),
         list(id="h1",rol="descendiente",edad=12, convivenciaMeses=0),
         list(id="h2",rol="descendiente",edad=9, convivenciaMeses=0, internadoCentro=TRUE),
         list(id="h3",rol="descendiente",edad=22, rentasPropias=5000)))
add("as_mono_art12_alimentos_no", "ES-AS", "monoparental", "no",
    list({d <- persona("d1","declarante",45, trabajo=list(dinerarias=30000, cotizaciones_ss=1905), alquiler_vivienda_pagos=4000); d$anualidades_alimentos_exentas <- 20000; d$convive_otra_persona <- FALSE; d},
         persona("h1","descendiente",10)),
    list(list(id="d1",rol="declarante",edad=45, trabajo=list(dinerarias=30000,cotizacionesSs=1905), alquilerViviendaPagos=4000, anualidadesAlimentosExentas=20000, conviveOtraPersona=FALSE),
         list(id="h1",rol="descendiente",edad=10)))
# Asturias al 100 %: gastos de 0 a 3 años en concejo en riesgo: hijo que cumple 3 en septiembre (9/12),
# con 100 € de ayudas del Principado (1.000 x 9/12 - 100 = 650 > 600), y otro de 10 años (600 del art. 14 duodecies)
add("as_guarderia_meses_ayudas", "ES-AS", "monoparental", "no",
    list(persona("d1","declarante",35, trabajo=list(dinerarias=22000, cotizaciones_ss=1397)),
         {h <- persona("h1","descendiente",3); h$gastos_guarderia <- 4000; h$mes_nacimiento <- 9; h$ayudas_principado_guarderia <- 100; h},
         persona("h2","descendiente",10)),
    list(list(id="d1",rol="declarante",edad=35, trabajo=list(dinerarias=22000,cotizacionesSs=1397)),
         list(id="h1",rol="descendiente",edad=3, gastosGuarderia=4000, mesNacimiento=9, ayudasPrincipadoGuarderia=100),
         list(id="h2",rol="descendiente",edad=10)), despoblada = TRUE)
# Asturias al 100 %: gastos vitales en conjunta con cónyuges de tramos distintos (24 y 30 años: 2.000 + 1.500)
add("as_vitales_tramos_distintos", "ES-AS", "biparental", "no",
    list({d <- persona("d1","declarante",24, trabajo=list(dinerarias=12000, cotizaciones_ss=762)); d$gastos_vitales_joven <- 2500; d},
         {d <- persona("d2","conyuge",30, trabajo=list(dinerarias=12000, cotizaciones_ss=762)); d$gastos_vitales_joven <- 3000; d}),
    list(list(id="d1",rol="declarante",edad=24, trabajo=list(dinerarias=12000,cotizacionesSs=762), gastosVitalesJoven=2500),
         list(id="d2",rol="conyuge",edad=30, trabajo=list(dinerarias=12000,cotizacionesSs=762), gastosVitalesJoven=3000)))
add("as_vitales_edad_36", "ES-AS", "ninguna", "no",
    list({d <- persona("d1","declarante",36, trabajo=list(dinerarias=25000, cotizaciones_ss=1587)); d$gastos_vitales_joven <- 1500; d}),
    list(list(id="d1",rol="declarante",edad=36, trabajo=list(dinerarias=25000,cotizacionesSs=1587), gastosVitalesJoven=1500)))
add("as_guarderia_concejo_30", "ES-AS", "monoparental", "no",
    list(persona("d1","declarante",35, trabajo=list(dinerarias=36000, cotizaciones_ss=2286)),
         {h <- persona("h1","descendiente",1); h$gastos_guarderia <- 4000; h}),
    list(list(id="d1",rol="declarante",edad=35, trabajo=list(dinerarias=36000,cotizacionesSs=2286)),
         list(id="h1",rol="descendiente",edad=1, gastosGuarderia=4000)), despoblada = TRUE)
add("as_vitales_pareja_celiaca", "ES-AS", "biparental", "no",
    list({d <- persona("d1","declarante",24, trabajo=list(dinerarias=12000, cotizaciones_ss=762)); d$gastos_vitales_joven <- 2500; d$enfermedad_celiaca <- TRUE; d},
         {d <- persona("d2","conyuge",25, trabajo=list(dinerarias=12000, cotizaciones_ss=762)); d$gastos_vitales_joven <- 1800; d$enfermedad_celiaca <- TRUE; d},
         {h <- persona("h1","descendiente",2); h$enfermedad_celiaca <- TRUE; h}),
    list(list(id="d1",rol="declarante",edad=24, trabajo=list(dinerarias=12000,cotizacionesSs=762), gastosVitalesJoven=2500, enfermedadCeliaca=TRUE),
         list(id="d2",rol="conyuge",edad=25, trabajo=list(dinerarias=12000,cotizacionesSs=762), gastosVitalesJoven=1800, enfermedadCeliaca=TRUE),
         list(id="h1",rol="descendiente",edad=2, enfermedadCeliaca=TRUE)))
add("as_vitales_edad_26_31", "ES-AS", "ninguna", "no",
    list({d <- persona("d1","declarante",26, trabajo=list(dinerarias=25000, cotizaciones_ss=1587)); d$gastos_vitales_joven <- 3000; d}),
    list(list(id="d1",rol="declarante",edad=26, trabajo=list(dinerarias=25000,cotizacionesSs=1587), gastosVitalesJoven=3000)))
# Cantabria: monoparental con el límite sobre base LIQUIDABLE − mínimo (el plan de pensiones la
# deja por debajo de 31.485 €) y alquiler de joven sin límite de renta (supera el 10 % de la renta)
add("cb_liquidable_menos_minimo", "ES-CB", "monoparental", "no",
    list(persona("d1","declarante",30, trabajo=list(dinerarias=46000, cotizaciones_ss=2921),
                 prevision_social=list(aportacion_individual=4000), alquiler_vivienda_pagos=6000),
         persona("h1","descendiente",5)),
    list(list(id="d1",rol="declarante",edad=30, trabajo=list(dinerarias=46000,cotizacionesSs=2921),
              previsionSocial=list(aportacionIndividual=4000), alquilerViviendaPagos=6000),
         list(id="h1",rol="descendiente",edad=5)))
# Cantabria (2026-12-07): alquiler a los 50 años con discapacidad del 33-64 % (no exime de la edad:
# 0 €) y pareja en municipio en riesgo de despoblamiento (en conjunta, 500 € por cada menor de 40)
add("cb_alquiler_disc_33", "ES-CB", "ninguna", "no",
    list(persona("d1","declarante",50, discapacidad="33_64",
                 trabajo=list(dinerarias=40000, cotizaciones_ss=2540), alquiler_vivienda_pagos=5000)),
    list(list(id="d1",rol="declarante",edad=50, discapacidad="33_64",
              trabajo=list(dinerarias=40000,cotizacionesSs=2540), alquilerViviendaPagos=5000)))
add("cb_despoblamiento_pareja", "ES-CB", "biparental", "no",
    list(persona("d1","declarante",30, trabajo=list(dinerarias=40000, cotizaciones_ss=2540)),
         persona("d2","declarante",35, trabajo=list(dinerarias=40000, cotizaciones_ss=2540))),
    list(list(id="d1",rol="declarante",edad=30, trabajo=list(dinerarias=40000,cotizacionesSs=2540)),
         list(id="d2",rol="declarante",edad=35, trabajo=list(dinerarias=40000,cotizacionesSs=2540))),
    despoblada = TRUE)
# Cantabria: incrementos por discapacidad >= 65 % (enfermedad +100, obras +500), arrastre de obras,
# libros + idiomas con 200 € conjuntos, economía social con 3.000 € conjuntos y donativos con el
# 10 % de la base liquidable compartido con los estatales
add("cb_extras_completos", "ES-CB", "ninguna", "no",
    list(persona("d1","declarante",45, discapacidad="65_mas", donativos=500,
                 trabajo=list(dinerarias=22000, cotizaciones_ss=1397),
                 gastos_enfermedad=8000, obras_mejora_vivienda_cb=4000, obras_mejora_pendientes_cb=4000,
                 gastos_libros_texto=150, gastos_idiomas_extraescolares_cb=1000,
                 inversion_economia_social=10000, donaciones_economia_social_actividad_cb=4000,
                 donaciones_economia_social_fomento_cb=1000, donativos_fundaciones_cb=1000)),
    list(list(id="d1",rol="declarante",edad=45, discapacidad="65_mas", donativos=500,
              trabajo=list(dinerarias=22000,cotizacionesSs=1397),
              gastosEnfermedad=8000, obrasMejoraViviendaCb=4000, obrasMejoraPendientesCb=4000,
              gastosLibrosTexto=150, gastosIdiomasExtraescolaresCb=1000,
              inversionEconomiaSocial=10000, donacionesEconomiaSocialActividadCb=4000,
              donacionesEconomiaSocialFomentoCb=1000, donativosFundacionesCb=1000)))
# Estatal DA 50.ª LIRPF: obras de eficiencia energética (4.000 €) mayores que la cuota íntegra
# estatal (3.883,60 €): la cuota líquida estatal se queda en 0 y la autonómica no se toca
add("es_da50_obras_tope_cuota", "ES-MD", "ninguna", "no",
    list(persona("d1","declarante",38, trabajo=list(dinerarias=40000, cotizaciones_ss=2540),
                 obras_reduccion_demanda=6000, obras_consumo_energia=3000, obras_rehabilitacion_edificio=4000,
                 obras_rehabilitacion_pendiente=3000, obras_rehabilitacion_base_anterior=12000)),
    list(list(id="d1",rol="declarante",edad=38, trabajo=list(dinerarias=40000,cotizacionesSs=2540),
              obrasReduccionDemanda=6000, obrasConsumoEnergia=3000, obrasRehabilitacionEdificio=4000,
              obrasRehabilitacionPendiente=3000, obrasRehabilitacionBaseAnterior=12000)))
# Navarra (2026-12-07): previsión social completa (art. 55.1): aportación al plan de empresa por
# el cuadro, excesos anteriores, seguro de dependencia y 1.500 € al plan del cónyuge (5.000 €)
add("nc_prevision_completa", "ES-NC", "biparental", "no",
    list(persona("d1","declarante",45, trabajo=list(dinerarias=40000, cotizaciones_ss=2540),
                 prevision_social=list(aportacion_individual=3000, contribucion_empresarial=1000,
                   aportacion_trabajador_empleo=2000, excesos_anteriores=500,
                   seguro_dependencia_empresa=800, aportacion_conyuge=1500)),
         persona("d2","declarante",44, trabajo=list(dinerarias=5000, cotizaciones_ss=317.5))),
    list(list(id="d1",rol="declarante",edad=45, trabajo=list(dinerarias=40000,cotizacionesSs=2540),
              previsionSocial=list(aportacionIndividual=3000, contribucionEmpresarial=1000,
                aportacionTrabajadorEmpleo=2000, excesosAnteriores=500,
                seguroDependenciaEmpresa=800, aportacionConyuge=1500)),
         list(id="d2",rol="declarante",edad=44, trabajo=list(dinerarias=5000,cotizacionesSs=317.5))))
# La Rioja: joven monoparental en pequeño municipio — parto múltiple (+60 € por hijo), 0-3 en
# escuela infantil (base liquidable general <= 18.030 €), alquiler 20 %, internet 40 %, luz y gas 25 %
add("ri_monoparental_pequeno_municipio", "ES-RI", "monoparental", "no",
    list({d <- persona("d1","declarante",31, trabajo=list(dinerarias=17500, cotizaciones_ss=1111), alquiler_vivienda_pagos=4500);
          d$gastos_internet <- 400; d$gastos_luz_gas <- 900; d},
         {h <- persona("h1","descendiente",0, nacido_en_ejercicio=TRUE); h$gastos_guarderia <- 1500; h},
         persona("h2","descendiente",0, nacido_en_ejercicio=TRUE)),
    list(list(id="d1",rol="declarante",edad=31, trabajo=list(dinerarias=17500,cotizacionesSs=1111), alquilerViviendaPagos=4500,
              gastosInternet=400, gastosLuzGas=900),
         list(id="h1",rol="descendiente",edad=0, nacidoEnEjercicio=TRUE, gastosGuarderia=1500),
         list(id="h2",rol="descendiente",edad=0, nacidoEnEjercicio=TRUE)),
    despoblada = TRUE, parto_multiple = TRUE)
# Illes Balears: familia numerosa especial (límites de 42.900 / 68.640 €) con alquiler al 20 %,
# libros a 350 €/hijo, conciliación al 50 % y nacimiento del 4.º hijo (1.400 €); el otro
# progenitor supera 52.800 € pero no el límite de familia numerosa del nacimiento (63.360 €)
add("ib_fn_especial", "ES-IB", "biparental", "especial",
    list({d <- persona("d1","declarante",38, trabajo=list(dinerarias=38000, cotizaciones_ss=2413), alquiler_vivienda_pagos=7000);
          d$gastos_conciliacion_menores <- 2400; d},
         persona("d2","conyuge",39, trabajo=list(dinerarias=62000, cotizaciones_ss=3937)),
         {h <- persona("h1","descendiente",10); h$gastos_libros_texto <- 400; h},
         {h <- persona("h2","descendiente",8); h$gastos_libros_texto <- 300; h},
         persona("h3","descendiente",4),
         persona("h4","descendiente",0, nacido_en_ejercicio=TRUE)),
    list(list(id="d1",rol="declarante",edad=38, trabajo=list(dinerarias=38000,cotizacionesSs=2413), alquilerViviendaPagos=7000,
              gastosConciliacionMenores=2400),
         list(id="d2",rol="conyuge",edad=39, trabajo=list(dinerarias=62000,cotizacionesSs=3937)),
         list(id="h1",rol="descendiente",edad=10, gastosLibrosTexto=400),
         list(id="h2",rol="descendiente",edad=8, gastosLibrosTexto=300),
         list(id="h3",rol="descendiente",edad=4),
         list(id="h4",rol="descendiente",edad=0, nacidoEnEjercicio=TRUE)))
# Illes Balears, conciliación (art. 6 bis.4 y 5): los dos pagan y trabajan -> en individual, la
# mitad del límite cada uno (330 €); y límite prorrateado por los días con menores de 6 años
add("ib_conc_reparto", "ES-IB", "biparental", "no",
    list({d <- persona("d1","declarante",40, trabajo=list(dinerarias=24000, cotizaciones_ss=1524)); d$gastos_conciliacion_menores <- 1500; d},
         {d <- persona("d2","conyuge",40, trabajo=list(dinerarias=20000, cotizaciones_ss=1270)); d$gastos_conciliacion_menores <- 1000; d},
         persona("h1","descendiente",3)),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=24000,cotizacionesSs=1524), gastosConciliacionMenores=1500),
         list(id="d2",rol="conyuge",edad=40, trabajo=list(dinerarias=20000,cotizacionesSs=1270), gastosConciliacionMenores=1000),
         list(id="h1",rol="descendiente",edad=3)))
add("ib_conc_dias", "ES-IB", "monoparental", "no",
    list({d <- persona("d1","declarante",40, trabajo=list(dinerarias=24000, cotizaciones_ss=1524)); d$gastos_conciliacion_menores <- 2000; d},
         {h <- persona("h1","descendiente",6); h$dias_menor_seis <- 73; h},
         {h <- persona("h2","descendiente",0, nacido_en_ejercicio=TRUE); h$dias_menor_seis <- 146; h}),
    list(list(id="d1",rol="declarante",edad=40, trabajo=list(dinerarias=24000,cotizacionesSs=1524), gastosConciliacionMenores=2000),
         list(id="h1",rol="descendiente",edad=6, diasMenorSeis=73),
         list(id="h2",rol="descendiente",edad=0, nacidoEnEjercicio=TRUE, diasMenorSeis=146)))
# 23. Forales vascos: alquiler como arrendador (art. 32 de las NF, redacción de 2025: 30 / 70 /
#     70 / 20 % sobre los ingresos íntegros y rendimiento neto nunca negativo por inmueble) en
#     los tres territorios, y deducción por edad en Bizkaia y Araba (docs/03, «Forales vascos:
#     fuentes propias y arrendador (2026-12-06)»)
for (ej in c(2025, 2026)) for (t in c("ES-PV-BI", "ES-PV-SS", "ES-PV-VI")) {
  add(paste0("pv_arrendador_", ej, "_", t), t, "ninguna", "no",
      list(persona("d1","declarante",50, trabajo=list(dinerarias=28000, cotizaciones_ss=1778),
        capital_inmobiliario=list(
          list(ingresos=9600, gastos_financieros=1200, gastos_deducibles=900, arrendamiento_vivienda=TRUE),
          list(ingresos=3000, gastos_financieros=2500, arrendamiento_vivienda=TRUE, tipo_arrendamiento="zona_tensionada"),
          list(ingresos=4000, gastos_financieros=300, arrendamiento_vivienda=TRUE, tipo_arrendamiento="general"),
          list(ingresos=2000, gastos_deducibles=3000)))),
      list(list(id="d1",rol="declarante",edad=50, trabajo=list(dinerarias=28000, cotizacionesSs=1778),
        capitalInmobiliario=list(
          list(ingresos=9600, gastosFinancieros=1200, gastosDeducibles=900, arrendamientoVivienda=TRUE),
          list(ingresos=3000, gastosFinancieros=2500, arrendamientoVivienda=TRUE, tipoArrendamiento="zona_tensionada"),
          list(ingresos=4000, gastosFinancieros=300, arrendamientoVivienda=TRUE, tipoArrendamiento="general"),
          list(ingresos=2000, gastosDeducibles=3000)))),
      ejercicio = ej)
}
for (ej in c(2025, 2026)) for (t in c("ES-PV-BI", "ES-PV-VI")) for (e in c(70, 78)) {
  add(paste0("pv_edad", e, "_", ej, "_", t), t, "ninguna", "no",
      list(persona("d1","declarante",e, trabajo=list(dinerarias=24000))),
      list(list(id="d1",rol="declarante",edad=e, trabajo=list(dinerarias=24000))),
      ejercicio = ej)
}

# 5r. Pendientes cargados en modo rápido (2026-12-06): donativos, inversión en empresas,
#     vehículos, gastos de salud... un caso por comunidad (docs/03, sección del mismo nombre)
camel_rap <- function(s) gsub("_([a-z])", "\\U\\1", s, perl = TRUE)
rap <- function(id, terr, campos, edad = 40, bruto = 60000, disc = "no", municipio = NULL, hijo = NULL) {
  ss <- round(bruto * 0.0635, 2)
  d_r <- do.call(persona, c(list("d1", "declarante", edad, discapacidad = disc,
                                 trabajo = list(dinerarias = bruto, cotizaciones_ss = ss)), campos))
  d_js <- c(list(id = "d1", rol = "declarante", edad = edad, discapacidad = disc,
                 trabajo = list(dinerarias = bruto, cotizacionesSs = ss)),
            setNames(campos, camel_rap(names(campos))))
  m_r <- list(d_r); m_js <- list(d_js)
  if (!is.null(hijo)) {
    m_r <- c(m_r, list(do.call(persona, c(list("h1", "descendiente", hijo$edad), hijo$campos))))
    m_js <- c(m_js, list(c(list(id = "h1", rol = "descendiente", edad = hijo$edad),
                           setNames(hijo$campos, camel_rap(names(hijo$campos))))))
  }
  add(id, terr, if (is.null(hijo)) "ninguna" else "monoparental", "no", m_r, m_js, municipio = municipio)
}
rap("rap_ar", "ES-AR", list(donativos_ecologicos_investigacion_ar = 1000, inversion_mab = 5000, inversion_economia_social = 6000))
rap("rap_as", "ES-AS", list(gastos_certificacion_forestal = 2000, adquisicion_vehiculo_electrico = 8000, inversion_nueva_creacion = 4000))
rap("rap_as_joven", "ES-AS", list(gastos_vitales_joven = 1800, enfermedad_celiaca = TRUE), edad = 27, bruto = 25000)
rap("rap_ib", "ES-IB", list(donativos_investigacion = 1000, donativos_lengua_catalana = 500, donativos_tercer_sector = 300))
rap("rap_cn", "ES-CN", list(donativos_ecologicos = 1000, donativos_patrimonio_cultural = 500, donativos_cultura_deporte = 1000,
                            inversion_nueva_creacion = 5000), edad = 67, bruto = 30000, disc = "33_65")
rap("rap_cb", "ES-CB", list(obras_mejora_vivienda_cb = 3000, donativos_fundaciones_cb = 1000, donativos_cantabria_coopera = 500,
                            inversion_nueva_creacion = 4000, inversion_economia_social = 3000))
rap("rap_cm", "ES-CM", list(donativos_cooperacion_social_cm = 1000, donativos_investigacion = 500, donativos_patrimonio_cultural = 500,
                            inversion_nueva_creacion = 5000, inversion_economia_social = 4000))
rap("rap_cl", "ES-CL", list(inversion_nueva_creacion = 4000, empleo_incremento_plantilla = 1, donativos_fundaciones_cyl = 1000,
                            donativos_investigacion = 500, adquisicion_vehiculo_electrico = 10000), bruto = 20000)
# CyL art. 8.3: inversión computable = 100.000 € por persona/año de plantilla (0,3 -> 30.000 -> 6.000 €), sin empleo no hay deducción
rap("rap_cl_empleo_parcial", "ES-CL", list(inversion_nueva_creacion = 80000, empleo_incremento_plantilla = 0.3))
rap("rap_cl_sin_empleo", "ES-CL", list(inversion_nueva_creacion = 20000))
# CyL art. 9.g: valor de adquisición máximo de 40.000 € (45.000 -> sin deducción; 26.000 -> 3.900 €)
rap("rap_cl_vehiculo_excede", "ES-CL", list(adquisicion_vehiculo_electrico = 45000))
rap("rap_cl_vehiculo_26000", "ES-CL", list(adquisicion_vehiculo_electrico = 26000))
rap("rap_ct", "ES-CT", list(intereses_prestamo_master_agaur = 800, donativos_ecologicos = 1000))
rap("rap_ex", "ES-EX", list(inversion_nueva_creacion = 5000, donativos_cultura_deporte = 1000))
rap("rap_ga", "ES-GA", list(gastos_alta_internet = 400, inversion_nueva_creacion = 5000, donativos_investigacion = 1000))
rap("rap_mc", "ES-MC", list(donativos_mecenazgo = 300, donativos_investigacion_biosanitaria = 200, inversion_nueva_creacion = 2000,
                            inversion_economia_social = 1000, gastos_alta_internet = 600, gastos_gafas_hijos = 300,
                            gastos_deporte = 400, gastos_enfermedades_raras = 200, gastos_veterinarios = 300),
    edad = 66, bruto = 20000, municipio = 10000, hijo = list(edad = 10, campos = list(gastos_idiomas = 1000)))
rap("rap_ri", "ES-RI", list(adquisicion_vehiculo_electrico = 20000, donativos_mecenazgo = 1000, gastos_patrimonio_historico_propio = 2000,
                            gastos_ela = 1000, cuotas_organizacion_agraria = 150))
rap("rap_vc", "ES-VC", list(inversion_nueva_creacion = 5000, gastos_enfermedades_raras = 200, gastos_bucodental = 400,
                            gastos_salud_mental = 1000, gastos_gafas_lentillas = 200), bruto = 57000)

# 5s. Castilla y León al 100 % (2026-12-09, docs/03 «Castilla y León al 100 %»): discapacidad del nacido,
#     partos múltiples, gastos de adopción, Bono Nacimiento, alquiler rural con ayudas, vivienda y
#     rehabilitación, patrimonio, DT 5.ª, movilidad con la DA 58.ª y residencias públicas
clc <- function(id, miembros, uf = "monoparental", fnum = "no", ej = 2025) {
  # miembros: list(list(id, rol, edad, campos = list(...), disc, trabajo))
  mr <- lapply(miembros, function(m) {
    do.call(persona, c(list(m$id, m$rol, m$edad, discapacidad = m$disc %||% "no",
                            trabajo = m$trabajo, nacido_en_ejercicio = isTRUE(m$nacido)), m$campos))
  })
  mj <- lapply(miembros, function(m) {
    x <- list(id = m$id, rol = m$rol, edad = m$edad)
    if (!is.null(m$disc)) x$discapacidad <- m$disc
    if (isTRUE(m$nacido)) x$nacidoEnEjercicio <- TRUE
    if (!is.null(m$trabajo)) x$trabajo <- list(dinerarias = m$trabajo$dinerarias, cotizacionesSs = m$trabajo$cotizaciones_ss)
    c(x, setNames(m$campos, camel_rap(names(m$campos))))
  })
  add(id, "ES-CL", uf, fnum, mr, mj, ejercicio = ej)
}
tr_cl <- function(b) list(dinerarias = b, cotizaciones_ss = round(b * 0.0635, 2))
dcl <- function(campos = list(), edad = 30, bruto = 20000, id = "d1", rol = "declarante") list(id = id, rol = rol, edad = edad, trabajo = tr_cl(bruto), campos = campos)
hcl <- function(id, edad, campos = list(), disc = NULL, nacido = FALSE) list(id = id, rol = "descendiente", edad = edad, campos = campos, disc = disc, nacido = nacido)
clc("cl100_nac_disc", list(dcl(), hcl("h1", 0, disc = "33_64", nacido = TRUE)))
clc("cl100_nac_disc_posterior", list(dcl(), hcl("h1", 2, list(discapacidad_reconocida_posterior = TRUE), disc = "33_64")))
clc("cl100_gemelos", list(dcl(), hcl("h1", 0, nacido = TRUE), hcl("h2", 0, nacido = TRUE)))
clc("cl100_trillizos_pareja", list(dcl(), dcl(id = "d2", rol = "conyuge", edad = 31), hcl("h1", 0, nacido = TRUE), hcl("h2", 0, nacido = TRUE),
    hcl("h3", 0, nacido = TRUE)), uf = "biparental")
clc("cl100_partos_12m", list(dcl(), hcl("h1", 1, list(nacimiento_12_meses = TRUE)), hcl("h2", 0, nacido = TRUE)))
clc("cl100_partos_901_pareja", list(dcl(), dcl(id = "d2", rol = "conyuge", edad = 31), hcl("h1", 1, list(parto_multiple_anterior = TRUE)),
    hcl("h2", 1, list(parto_multiple_anterior = TRUE))), uf = "biparental")
clc("cl100_adopciones", list(dcl(), hcl("h1", 5, list(adopcion_inscrita = TRUE), nacido = TRUE),
    hcl("h2", 3, list(adopcion_internacional = TRUE), nacido = TRUE)))
clc("cl100_bono", list(dcl(), hcl("h1", 0, list(ayuda_nacimiento_cyl = TRUE), nacido = TRUE), hcl("h2", 5, list(adopcion_inscrita = TRUE, ayuda_nacimiento_cyl = TRUE), nacido = TRUE)))
clc("cl100_alquiler_rural", list(dcl(list(alquiler_vivienda_pagos = 6000, vivienda_municipio_rural_cyl = TRUE))), uf = "ninguna")
clc("cl100_alquiler_ayudas", list(dcl(list(alquiler_vivienda_pagos = 6000, vivienda_municipio_rural_cyl = TRUE, ayudas_alquiler_vivienda = 5800))), uf = "ninguna")
clc("cl100_vivienda_joven", list(dcl(list(pagos_vivienda_joven_rural_cyl = 12000, primera_vivienda = TRUE, vivienda_nueva_construccion = TRUE,
    vivienda_municipio_rural_cyl = TRUE, vivienda_valor_menor_150000 = TRUE, vivienda_desde_2023 = TRUE, patrimonio_aumenta_inversion = TRUE))), uf = "ninguna")
clc("cl100_rehabilitaciones", list(dcl(list(rehabilitacion_subvencionada_cyl = 25000, rehabilitacion_alquiler_rural_cyl = 30000,
    rehabilitada_municipio_rural_cyl = TRUE, rehabilitada_valor_menor_150000 = TRUE, rehabilitada_alquiler_cumple_cyl = TRUE,
    pagos_vivienda_nueva_construccion_cyl = 10000, primera_vivienda = TRUE, vivienda_visado_2011_2012 = TRUE), bruto = 80000)), uf = "ninguna")
clc("cl100_patrimonio", list(dcl(list(inversion_patrimonio_cyl = 5000, donativos_fundaciones_cyl = 1000))), uf = "ninguna")
clc("cl100_movilidad_sin_estatal", list(dcl(list(adquisicion_vehiculo_electrico = 30000))), uf = "ninguna")
clc("cl100_movilidad_da58", list(dcl(list(adquisicion_vehiculo_electrico = 30000, vehiculo_da58 = TRUE, ayudas_vehiculo_electrico = 5000,
    recarga_vehiculo_electrico = 5000))), uf = "ninguna")
clc("cl100_movilidad_otro_ejercicio", list(dcl(list(adquisicion_vehiculo_electrico = 30000, deduccion_da58_otro_ejercicio = 2000))), uf = "ninguna")
clc("cl100_disc_residencia", list(dcl(list(usuario_residencia_publica = TRUE), edad = 70, bruto = 18000), dcl(edad = 70, bruto = 18000, id = "d2", rol = "conyuge")),
    uf = "biparental")
clc("cl100_gemelos_2026", list(dcl(), hcl("h1", 0, nacido = TRUE), hcl("h2", 0, nacido = TRUE)), ej = 2026)

# 21. Deducciones de mayor alcance (2026-12-09): Murcia (mujeres trabajadoras), libros de texto de
#     Asturias, Aragón y Castilla-La Mancha, cuidado de familiares de Cantabria, discapacidad de Illes
#     Balears y de Castilla-La Mancha. Miembros: list(id, rol, edad, campos, disc, bruto, conv, rentas)
cgr <- function(id, terr, miembros, uf = "monoparental", fnum = "no") {
  mr <- lapply(miembros, function(m) {
    tr <- if (!is.null(m$bruto)) tr_cl(m$bruto)
    do.call(persona, c(list(m$id, m$rol, m$edad, discapacidad = m$disc %||% "no", trabajo = tr,
                            convivencia_meses = m$conv %||% 12, rentas_propias = m$rentas %||% 0,
                            nacido_en_ejercicio = isTRUE(m$nacido)), m$campos))
  })
  mj <- lapply(miembros, function(m) {
    x <- list(id = m$id, rol = m$rol, edad = m$edad)
    if (!is.null(m$disc)) x$discapacidad <- m$disc
    if (!is.null(m$conv)) x$convivenciaMeses <- m$conv
    if (!is.null(m$rentas)) x$rentasPropias <- m$rentas
    if (isTRUE(m$nacido)) x$nacidoEnEjercicio <- TRUE
    if (!is.null(m$bruto)) { t <- tr_cl(m$bruto); x$trabajo <- list(dinerarias = t$dinerarias, cotizacionesSs = t$cotizaciones_ss) }
    c(x, setNames(m$campos %||% list(), camel_rap(names(m$campos %||% list()))))
  })
  add(id, terr, uf, fnum, mr, mj)
}
gd <- function(id = "d1", edad = 38, bruto = 22000, campos = list(), disc = NULL, rol = "declarante")
  list(id = id, rol = rol, edad = edad, bruto = bruto, campos = campos, disc = disc)
gh <- function(id, edad, campos = list(), disc = NULL, conv = NULL, rentas = NULL, nacido = FALSE)
  list(id = id, rol = "descendiente", edad = edad, campos = campos, disc = disc, conv = conv, rentas = rentas, nacido = nacido)
ga <- function(id, edad, disc = NULL, conv = NULL, rentas = NULL)
  list(id = id, rol = "ascendiente", edad = edad, disc = disc, conv = conv, rentas = rentas)
mt <- list(mujer_trabajadora_alta = TRUE)
cgr("gr_mc_mujer_orden", "ES-MC", list(gd(campos = mt), gh("h1", 19), gh("h2", 10), ga("a1", 80)))
cgr("gr_mc_mujer_disc", "ES-MC", list(gd(campos = mt, bruto = 38000), gh("h3", 6, disc = "65_mas"), gh("h4", 25, disc = "65_mas")))
cgr("gr_mc_mujer_dias", "ES-MC", list(gd(campos = c(mt, dias_alta_ss = 146)), gh("h1", 10), ga("a1", 60, disc = "65_mas", conv = 4)))
cgr("gr_mc_mujer_pareja", "ES-MC", list(gd(campos = mt), gd("d2", 40, 16000, rol = "conyuge"), gh("h1", 3)), uf = "biparental")
cgr("gr_mc_mujer_renta", "ES-MC", list(gd(campos = mt, bruto = 30000), gh("h1", 3)))
lib_as <- list(gd(bruto = 22000), gd("d2", 40, 12000, rol = "conyuge"), gh("h1", 8, list(gastos_libros_texto = 300, ayudas_libros_texto = 10)), gh("h2", 4, list(gastos_libros_texto = 100)))
cgr("gr_as_libros", "ES-AS", lib_as, uf = "biparental")
cgr("gr_as_libros_fn", "ES-AS", lib_as, uf = "biparental", fnum = "general")
cgr("gr_ar_libros", "ES-AR", list(gd(bruto = 18000), gh("h1", 10, list(gastos_libros_texto = 200)), gh("h2", 12, list(gastos_libros_texto = 200), rentas = 9000)))
lib_cm <- list(gd(bruto = 18000), gh("h1", 9, list(gastos_libros_texto = 150, gastos_idiomas = 400, gastos_clases_refuerzo = 200, ayudas_libros_texto = 20)),
               gh("h2", 14, list(gastos_libros_texto = 30)))
cgr("gr_cm_libros", "ES-CM", lib_cm)
cgr("gr_cm_libros_fn", "ES-CM", lib_cm, fnum = "general")
cgr("gr_cb_cuidado", "ES-CB", list(gd(bruto = 80000), gh("h1", 0, nacido = TRUE), gh("h2", 2), gh("h3", 1, disc = "65_mas"),
  ga("a1", 75), ga("a2", 72, rentas = 7000), ga("a3", 50, disc = "65_mas", rentas = 9000)))
cgr("gr_cb_cuidado_pareja", "ES-CB", list(gd(bruto = 30000), gd("d2", 50, 9000, disc = "65_mas", rol = "conyuge"), ga("a1", 80)), uf = "biparental")
cgr("gr_ib_disc", "ES-IB", list(gd(bruto = 36500, disc = "33_64"), gh("h1", 10, list(discapacidad_psiquica = TRUE), disc = "33_64"), gh("h2", 20, disc = "65_mas")))
cgr("gr_ib_disc_pareja", "ES-IB", list(gd(bruto = 25000), gd("d2", 45, 12000, disc = "65_mas", rol = "conyuge")), uf = "biparental")
cgr("gr_cm_disc_familiares", "ES-CM", list(gd(bruto = 29500), ga("a1", 80, disc = "65_mas"), gh("h1", 30, disc = "65_mas", rentas = 5000)), uf = "ninguna")
cgr("gr_cm_disc_cuidado", "ES-CM", list(gd(bruto = 29500), ga("a1", 80, disc = "65_mas"), ga("a2", 78)), uf = "ninguna")
cgr("gr_vc_conciliacion", "ES-VC", list(gd(bruto = 28000, campos = mt), gh("h1", 4), gh("h2", 3, list(mes_nacimiento = 4)),
  gh("h3", 5, list(mes_nacimiento = 3)), gh("h4", 5)))
cgr("gr_vc_conciliacion_taper", "ES-VC", list(gd(bruto = 38000, campos = mt), gh("h1", 4)))

# Maternidad (art. 81) y familia numerosa o discapacidad a cargo (art. 81 bis): meses, alta posterior
# (+150 €), guardería prorrateada con su límite, el año en que cumple 3, límite de cotizaciones y cónyuge
add("mat81_nacido_mayo_guarderia", "ES-MD", "monoparental", "no",
    list(persona("d1","declarante",33, trabajo=list(dinerarias=24000, cotizaciones_ss=1524)),
         {h <- persona("h1","descendiente",0, nacido_en_ejercicio=TRUE); h$mes_nacimiento <- 5; h$gastos_guarderia <- 900; h$meses_guarderia <- 4; h}),
    list(list(id="d1",rol="declarante",edad=33, trabajo=list(dinerarias=24000,cotizacionesSs=1524)),
         list(id="h1",rol="descendiente",edad=0, nacidoEnEjercicio=TRUE, mesNacimiento=5, gastosGuarderia=900, mesesGuarderia=4)))
add("mat81_alta_posterior_cumple3_cl", "ES-CL", "biparental", "no",
    list({d <- persona("d1","declarante",31, trabajo=list(dinerarias=18000, cotizaciones_ss=1143)); d$mes_requisito_maternidad <- 2; d},
         persona("d2","conyuge",34, trabajo=list(dinerarias=26000, cotizaciones_ss=1651)),
         {h <- persona("h1","descendiente",3); h$mes_nacimiento <- 6; h$gastos_guarderia <- 2500; h},
         persona("h2","descendiente",1)),
    list(list(id="d1",rol="declarante",edad=31, trabajo=list(dinerarias=18000,cotizacionesSs=1143), mesRequisitoMaternidad=2),
         list(id="d2",rol="conyuge",edad=34, trabajo=list(dinerarias=26000,cotizacionesSs=1651)),
         list(id="h1",rol="descendiente",edad=3, mesNacimiento=6, gastosGuarderia=2500),
         list(id="h2",rol="descendiente",edad=1)))
add("fn81bis_meses_limite", "ES-AN", "biparental", "general",
    list({d <- persona("d1","declarante",45, trabajo=list(dinerarias=30000, cotizaciones_ss=1905)); d$cotizaciones_totales_81bis <- 400; d},
         persona("d2","conyuge",44, discapacidad="33_64"),
         persona("h1","descendiente",14), persona("h2","descendiente",12), persona("h3","descendiente",9),
         persona("h4","descendiente",6, discapacidad="33_64"),
         persona("a1","ascendiente",80, discapacidad="65_mas", rentas_propias=9500)),
    list(list(id="d1",rol="declarante",edad=45, trabajo=list(dinerarias=30000,cotizacionesSs=1905), cotizacionesTotales81bis=400),
         list(id="d2",rol="conyuge",edad=44, discapacidad="33_64"),
         list(id="h1",rol="descendiente",edad=14), list(id="h2",rol="descendiente",edad=12), list(id="h3",rol="descendiente",edad=9),
         list(id="h4",rol="descendiente",edad=6, discapacidad="33_64"),
         list(id="a1",rol="ascendiente",edad=80, discapacidad="65_mas", rentasPropias=9500)), meses_fn = 9)

# 21. Autónomos: cuota RETA como gasto y reducciones del art. 32.2 LIRPF (R/03_rentas.R ↔
#     rnActividades / reduccionArt32_2 / cuotaReta en web/js/irpfsim.js)
add("aut_reta_md_30000", "ES-MD", "ninguna", "no",
    list(persona("d1","declarante",40, actividades=list(metodo="directa_simplificada", rendimiento_antes_reta=30000))),
    list(list(id="d1",rol="declarante",edad=40, actividades=list(metodo="directa_simplificada", rendimientoAntesReta=30000))))
add("aut26_reta_an_20000", "ES-AN", "ninguna", "no",
    list(persona("d1","declarante",40, actividades=list(metodo="directa_normal", rendimiento_antes_reta=20000))),
    list(list(id="d1",rol="declarante",edad=40, actividades=list(metodo="directa_normal", rendimientoAntesReta=20000))), ejercicio = 2026)
add("aut_dep_md_15000", "ES-MD", "ninguna", "no",
    list(persona("d1","declarante",40, actividades=list(metodo="directa_simplificada", rendimiento_neto_previo=15000, art32_2_dependiente=TRUE))),
    list(list(id="d1",rol="declarante",edad=40, actividades=list(metodo="directa_simplificada", rendimientoNetoPrevio=15000, art32_2Dependiente=TRUE))))
add("aut_dep_disc_ct_30000", "ES-CT", "ninguna", "no",
    list(persona("d1","declarante",40, discapacidad="65_mas", actividades=list(metodo="directa_normal", rendimiento_neto_previo=30000, art32_2_dependiente=TRUE, otras_rentas=8000))),
    list(list(id="d1",rol="declarante",edad=40, discapacidad="65_mas", actividades=list(metodo="directa_normal", rendimientoNetoPrevio=30000, art32_2Dependiente=TRUE, otrasRentas=8000))))
add("aut_bajas_vc_9000", "ES-VC", "ninguna", "no",
    list(persona("d1","declarante",30, actividades=list(metodo="directa_normal", rendimiento_neto_previo=9000))),
    list(list(id="d1",rol="declarante",edad=30, actividades=list(metodo="directa_normal", rendimientoNetoPrevio=9000))))
add("aut_bajas_art20_md", "ES-MD", "ninguna", "no",
    list(persona("d1","declarante",30, trabajo=list(dinerarias=5000), actividades=list(metodo="directa_normal", rendimiento_neto_previo=6000))),
    list(list(id="d1",rol="declarante",edad=30, trabajo=list(dinerarias=5000), actividades=list(metodo="directa_normal", rendimientoNetoPrevio=6000))))
add("aut_bajas_bi_9000", "ES-PV-BI", "ninguna", "no",
    list(persona("d1","declarante",30, actividades=list(metodo="directa_normal", rendimiento_neto_previo=9000))),
    list(list(id="d1",rol="declarante",edad=30, actividades=list(metodo="directa_normal", rendimientoNetoPrevio=9000))))
add("aut_reta_nc_25000", "ES-NC", "ninguna", "no",
    list(persona("d1","declarante",40, actividades=list(metodo="directa_simplificada", rendimiento_antes_reta=25000))),
    list(list(id="d1",rol="declarante",edad=40, actividades=list(metodo="directa_simplificada", rendimientoAntesReta=25000))))

add("aut_ps_dependiente_md", "ES-MD", "ninguna", "no",   # base del 30 % antes del art. 32.2
    list(persona("d1","declarante",40, prevision_social=list(aportacion_individual=1500),
                 actividades=list(metodo="directa_normal", rendimiento_neto_previo=4000, art32_2_dependiente=TRUE),
                 capital_inmobiliario=list(list(ingresos=5000)))),
    list(list(id="d1",rol="declarante",edad=40, previsionSocial=list(aportacionIndividual=1500),
              actividades=list(metodo="directa_normal", rendimientoNetoPrevio=4000, art32_2Dependiente=TRUE),
              capitalInmobiliario=list(list(ingresos=5000)))))

out <- lapply(casos, function(c) list(
  js = c$js,
  ref = list(
    blg = c$liq$base_liquidable_general, bla = c$liq$base_liquidable_ahorro,
    minimo = c$liq$minimo_personal_familiar$total %||% 0,
    minimo_aut = c$liq$minimo_personal_familiar_autonomico$total %||% 0,
    ci_est = c$liq$cuota_integra_estatal, ci_aut = c$liq$cuota_integra_autonomica,
    cl = c$liq$cuota_liquida_total, cr = c$liq$cuota_resultante_autoliquidacion,
    cd = c$liq$cuota_diferencial,
    tme = c$liq$tipo_medio_efectivo, modo = c$liq$modo_tributacion_elegido,
    obl = c$liq$obligacion_declarar$obligado
  )
))
for (cn in casos_neto) {
  s <- sueldo_neto(cn$bruto, cn$territorio, cn$ejercicio, edad = cn$edad %||% 40, hijos = cn$hijos %||% integer(),
                   tipo_contrato = cn$tipo_contrato %||% "indefinido", aportacion_plan = cn$aportacion_plan %||% 0,
                   donativos = cn$donativos %||% 0)
  out[[cn$id]] <- list(
    neto = TRUE,
    js = list(bruto = cn$bruto, territorio = cn$territorio, ejercicio = cn$ejercicio, edad = cn$edad %||% 40,
              hijos = I(cn$hijos %||% integer()), tipoContrato = cn$tipo_contrato %||% "indefinido",
              aportacionPlan = cn$aportacion_plan %||% 0, donativos = cn$donativos %||% 0),
    ref = list(cot = s$cotizaciones, irpf = s$irpf, neto = s$neto, cr = s$liquidacion$cuota_resultante_autoliquidacion,
               modo = s$liquidacion$modo_tributacion_elegido))
}

# 19 bis. Pensión pública neta (pension_neta() de R/15_sueldo_neto.R ↔ irpfsim.pensionNeta):
#     sin cotizaciones, mínimo a 65/75 años, deducción navarra por pensión, exenta y 12 pagas
casos_pension <- list(
  list(id = "pension26_md_20000_68", bruto = 20000, territorio = "ES-MD", edad = 68, pagas = 14),
  list(id = "pension26_md_20000_76", bruto = 20000, territorio = "ES-MD", edad = 76, pagas = 14),
  list(id = "pension26_nc_14000", bruto = 14000, territorio = "ES-NC", edad = 68, pagas = 14),
  list(id = "pension26_pv_vi_30000_12", bruto = 30000, territorio = "ES-PV-VI", edad = 70, pagas = 12),
  list(id = "pension26_ct_45000", bruto = 45000, territorio = "ES-CT", edad = 66, pagas = 14),
  list(id = "pension26_an_exenta", bruto = 25000, territorio = "ES-AN", edad = 60, pagas = 14, exenta = TRUE)
)
for (cp in casos_pension) {
  s <- pension_neta(cp$bruto, cp$territorio, 2026, edad = cp$edad, pagas = cp$pagas, exenta = isTRUE(cp$exenta))
  out[[cp$id]] <- list(
    pension = TRUE,
    js = list(bruto = cp$bruto, territorio = cp$territorio, ejercicio = 2026, edad = cp$edad, pagas = cp$pagas,
              exenta = isTRUE(cp$exenta)),
    ref = list(irpf = s$irpf, neto = s$neto, neto_paga = s$neto_paga,
               cr = s$liquidacion$cuota_resultante_autoliquidacion))
}

# 20. Rescate del plan de pensiones (R/16_rescate_plan.R ↔ irpfsim.rescatePlan): reducción
#     del 40 % de la DT 12.ª en capital, plazos de la DT 12.ª.4, renta y mixto
casos_rescate <- list(
  list(id = "rescate26_md_pension", territorio = "ES-MD", antes = 30000, despues = 30000, otros = 15000, anio = 2026, anios = 5),
  list(id = "rescate26_ct_sueldo", territorio = "ES-CT", antes = 20000, despues = 80000, otros = 35000, tipo = "sueldo", edad = 60, anio = 2025, anios = 4),
  list(id = "rescate26_an_fuera_plazo", territorio = "ES-AN", antes = 40000, despues = 10000, otros = 12000, anio = 2020, anios = 3),
  list(id = "rescate26_vc_2012", territorio = "ES-VC", antes = 50000, despues = 0, otros = 0, anio = 2012, anios = 10),
  list(id = "rescate26_ex_sin_antes", territorio = "ES-EX", antes = 0, despues = 45000, otros = 18000, anio = 2026, anios = 3),
  list(id = "rescate25_ga_capital", territorio = "ES-GA", antes = 25000, despues = 15000, otros = 20000, anio = 2024, anios = 2, ejercicio = 2025),
  # forales: País Vasco (60 % hasta 300.000 €) y Navarra (40 % de lo aportado hasta 2017, DT 25.ª)
  list(id = "rescate26_bi_pension", territorio = "ES-PV-BI", antes = 30000, despues = 50000, otros = 15000, anio = 2026, anios = 5),
  list(id = "rescate25_ss_tope", territorio = "ES-PV-SS", antes = 0, despues = 350000, otros = 20000, anio = 2025, anios = 10, ejercicio = 2025),
  list(id = "rescate26_vi_sueldo", territorio = "ES-PV-VI", antes = 10000, despues = 30000, otros = 30000, tipo = "sueldo", edad = 62, anio = 2026, anios = 3),
  list(id = "rescate26_nc_plazo", territorio = "ES-NC", antes = 40000, despues = 20000, otros = 15000, anio = 2025, anios = 4),
  list(id = "rescate26_nc_fuera", territorio = "ES-NC", antes = 40000, despues = 20000, otros = 15000, anio = 2022, anios = 4)
)
for (cr in casos_rescate) {
  ej <- cr$ejercicio %||% 2026
  s <- rescate_plan(cr$territorio, ej, cr$antes, cr$despues, cr$otros, cr$tipo %||% "pension", cr$edad %||% 65, cr$anio, cr$anios)
  out[[cr$id]] <- list(
    rescate = TRUE,
    js = list(territorio = cr$territorio, ejercicio = ej, antes2007 = cr$antes, despues2007 = cr$despues, otrosIngresos = cr$otros,
              tipoOtros = cr$tipo %||% "pension", edad = cr$edad %||% 65, anioContingencia = cr$anio, anios = cr$anios),
    ref = list(en_plazo = s$en_plazo, sin = s$irpf_sin, capital = s$capital$extra, renta = s$renta$extra,
               mixto = s$mixto$extra, mejor = s$mejor))
}


# 22. Autónomos: cuota RETA, modelo 130 (art. 110 RIRPF) y retenciones de las facturas
#     (autonomo_pagos() de R/03_rentas.R ↔ irpfsim.autonomo)
casos_autonomo <- list(
  list(id = "aut130_40000", ingresos = 40000, gastos = 8000),
  list(id = "aut130_prof_40000", ingresos = 40000, gastos = 8000, profesional = TRUE),
  list(id = "aut130_prof_inicio_30000", ingresos = 30000, gastos = 2000, profesional = TRUE, inicio = TRUE),
  list(id = "aut130_minor_14000", ingresos = 14000, gastos = 3000),
  list(id = "aut130_minor_ant_20000", ingresos = 20000, gastos = 4000, rn_anterior = 10500),
  list(id = "aut130_26_60000", ingresos = 60000, gastos = 10000, ejercicio = 2026),
  list(id = "aut130_26_reducida", ingresos = 9000, gastos = 2000, ejercicio = 2026)
)
for (ca in casos_autonomo) {
  ej <- ca$ejercicio %||% 2025
  s <- autonomo_pagos(ca$ingresos, ca$gastos, cargar_parametros("ES-MD", ej), isTRUE(ca$profesional),
                      isTRUE(ca$inicio), ca$rn_anterior)
  js <- list(ingresos = ca$ingresos, gastos = ca$gastos, ejercicio = ej, profesional = isTRUE(ca$profesional),
             inicio = isTRUE(ca$inicio))
  if (!is.null(ca$rn_anterior)) js$rnAnterior <- ca$rn_anterior
  out[[ca$id]] <- list(autonomo = TRUE, js = js,
    ref = list(reta = s$reta$cuota_anual, tramo = s$reta$tramo, ret = s$retenciones,
               pagos = vapply(s$pagos130$trimestres, function(x) x$ingreso, numeric(1)), total = s$pagos130$total))
}

dir.create("tools", showWarnings = FALSE)
writeLines(jsonlite::toJSON(out, auto_unbox = TRUE, null = "null", digits = 6), "tools/casos.json")
cat("casos.json:", length(out), "casos\n")
