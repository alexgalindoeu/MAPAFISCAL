# Casos de validación (cálculo verificado a mano)

Estos casos están codificados en `tests/testthat/test-liquidacion.R` y se ejecutan
en cada `Rscript tests/testthat.R`. Cada uno se desarrolla paso a paso aquí para
poder auditar el motor.

> Nota: se usan los parámetros del ejercicio **2025**. No dependen del trabajo de
> la asignatura de fiscalidad (herramienta independiente).

---

## Caso A — Soltero, 30.000 € de trabajo, residente en Madrid (régimen común)

**Datos:** rendimientos íntegros del trabajo 30.000 €; cotizaciones SS 1.905 €;
sin hijos; sin otras rentas; retenciones 3.500 €.

| Paso | Cálculo | Importe |
|---|---|---|
| Rendimiento íntegro trabajo | 30.000 | 30.000,00 |
| (−) Cotizaciones SS | −1.905 | |
| (−) Otros gastos art. 19.2.f | −2.000 | |
| **Rendimiento neto previo** | 30.000 − 3.905 | 26.095,00 |
| (−) Reducción art. 20 | íntegro − gastos a) a e) = 28.095 > 19.747,50 ⇒ 0 | 0,00 |
| **Rendimiento neto del trabajo = Base imponible general** | | 26.095,00 |
| Base liquidable general | (sin reducciones) | 26.095,00 |
| Mínimo del contribuyente | art. 57 (estatal) | 5.550,00 |
| Mínimo del contribuyente autonómico | art. 2 DL 1/2010 de Madrid (solo tramo autonómico) | 5.956,65 |
| Cuota íntegra **estatal** | escala art. 63 (26.095) − escala(5.550) = 2.997,00 − 527,25 | **2.469,75** |
| Cuota íntegra **autonómica** (Madrid) | escala CM (26.095) − escala(5.956,65) = 2.647,09 − 506,32 | **2.140,78** |
| Cuota íntegra total | | 4.610,53 |
| Deducciones | ninguna | 0,00 |
| **Cuota líquida total** | | **4.610,53** |
| (−) Retenciones | | −3.500,00 |
| **Cuota diferencial** (a ingresar) | | **1.110,53** |
| Tipo medio efectivo | 4.610,53 / 26.095 | 17,67 % |

Detalle escala autonómica Madrid sobre 26.095:
`13.362,22×8,5% + 5.642,41×10,7% + 7.090,37×12,8% = 1.135,79 + 603,74 + 907,57 = 2.647,09`.

---

## Caso B — Soltero, 30.000 € de trabajo, residente en Bizkaia (foral, NF 13/2013)

| Paso | Cálculo | Importe |
|---|---|---|
| Rendimiento íntegro trabajo | | 30.000,00 |
| (−) Cotizaciones SS | −1.905 (no aplica el "otros gastos" de 2.000 € estatal) | |
| **Rendimiento neto previo** | | 28.095,00 |
| (−) Bonificación del trabajo (art. 23 NF) | 28.095 > 23.000 ⇒ 3.000 | −3.000,00 |
| **Rendimiento neto = Base liquidable general** | | 25.095,00 |
| Cuota íntegra (tarifa foral art. 75) | 17.720×23% + 7.375×28% = 4.075,60 + 2.065,00 | **6.140,60** |
| (−) Minoración de cuota (art. 77 NF, Bizkaia 2025; art. 50 NF 10/2023) | | −1.583,00 |
| (−) Deducciones familiares | soltero sin hijos ⇒ 0 | 0,00 |
| **Cuota líquida total** | | **4.557,60** |
| Tipo medio efectivo | 4.557,60 / 25.095 | 18,16 % |

Comparación con el Caso A: **mismo perfil, mismo salario** ⇒ Madrid 4.610,53 € /
Bizkaia 4.557,60 € (−1,1 %). (Hasta el 11-11-2026 figuraba una minoración de 1.615 €, que es
la de 2026.) Con hijos y ahorro la diferencia se amplía por el
distinto tratamiento (deducción de cuota foral vs. mínimo en base).

---

## Caso C — Soltero, 30.000 € de trabajo, residente en Navarra (foral, DFL 4/2008)

| Paso | Cálculo | Importe |
|---|---|---|
| Rendimiento neto previo | 30.000 − 1.905 | 28.095,00 |
| Base liquidable general | (Navarra canaliza el beneficio del trabajo por la deducción en cuota) | 28.095,00 |
| Cuota íntegra (tarifa foral art. 59) | 4.458×13% + 5.572×22% + 11.145×25% + 6.920×28% | **6.529,23** |
| (−) Deducción por mínimo personal (art. 62.9.a) | 1.084 + 150 (rentas ≤ 30.000) | −1.234,00 |
| (−) Deducción por trabajo (art. 62.5) | RNT 28.095 ∈ (17.500, 35.000] ⇒ 700 | −700,00 |
| **Cuota líquida total** | | **4.595,23** |

Soltero sin hijos ⇒ el mínimo familiar (art. 62.9.b) no aplica. Importes del art. 62.9 según el
texto literal de la Ley Foral 22/2023 (BOE-A-2024-1694), vigente en 2025; hasta el 2026-09-26 el
motor usaba una fuente secundaria que daba 1.367,85 € de mínimo personal (ver la sección
«Navarra: mínimos del art. 62.9»).

---

## Caso D — Exención de dividendos del art. 9.24 NF (solo País Vasco)

Dividendos percibidos: 5.000 €.

| Territorio | Base imponible del ahorro | Motivo |
|---|---|---|
| Cataluña (común) | 5.000,00 | El Estado derogó la exención en 2015 (Ley 26/2014) |
| Bizkaia (foral) | 3.500,00 | 5.000 − 1.500 exentos (art. 9.24 NF 13/2013) |

---

## Caso E — Régimen transitorio DT 9ª (activo adquirido antes de 1994)

Acciones cotizadas: valor de adquisición 10.000 € (01-06-1990), valor de
transmisión 50.000 € (01-03-2025). Ganancia bruta 40.000 €.

- Parte de la ganancia generada hasta 20-01-2006 (prorrateo lineal por días):
  ≈ 44,9 % ⇒ ≈ 17.966 € "reducible".
- Años de permanencia a 31-12-1996 que exceden de 2: 7 − 2 = 5.
- Coeficiente acciones cotizadas: 25 %/año ⇒ 5 × 25 % = 125 % → topado al 100 %.
- Reducción = 100 % × 17.966 ≈ 17.966 € ⇒ **ganancia computable ≈ 22.034 €**
  (frente a 40.000 € sin DT 9ª).

El test comprueba que `base_imponible_ahorro(con DT 9ª) < base_imponible_ahorro(sin DT 9ª)`
y que el caso sin DT 9ª computa los 40.000 € íntegros.

---

## Deducciones autonómicas — Cataluña (DL 1/2024)

Codificadas en `tests/testthat/test-ded-cataluna.R`. 7 de las 13 deducciones del
libro sexto del Código Tributario de Catalunya. Cotejadas (11-2026) con el Manual Práctico
de Renta 2025 de la AEAT: confirmadas todas salvo el ángel inversor (provisional: no distingue el 50 %
de las sociedades participadas por universidades).

| Deducción (art.) | Regla | Comprobación |
|---|---|---|
| Nacimiento o adopción (612-1) | 150 €/progenitor (individual), 300 € (conjunta o familia monoparental), solo año del nacimiento, sin incremento por parto múltiple | monoparental → 300 €; gemelos en individual → 2 × 150 = 300 € por progenitor |
| Alquiler vivienda habitual (612-3) | 10 %, máx. 500 € (1.000 € en conjunta), ≤ 35 años o discapacidad ≥ 65 %; 1.000 € a familias numerosas o monoparentales sin otro requisito; *(base − mínimo) ≤ 30.000 / 45.000* | joven bajo umbral → 500 €; renta alta → 0; FN de 45 años con 12.000 € → 1.200 → 1.000 €; conjunta con 12.000 € → 1.000 € |
| Rehabilitación vivienda habitual (612-4) | 1,5 %, base máx. 9.040 € | 6.000 € → 90 €; 20.000 € → 135,60 € (tope) |
| Donativos fomento lengua catalana/occitana (612-6) | 15 %, tope 10 % de la cuota íntegra autonómica | — |
| Donativos a I+D+i (612-7) | 30 %, tope 10 % de la cuota íntegra autonómica | 400 € → 120 €; 50.000 € → 10 % de la cuota autonómica |
| Inversión de ángel inversor (612-9) | 40 %, límite 12.000 € | 10.000 € → 4.000 €; 40.000 € → 12.000 € |
| Inversión en cooperativas agrarias/vivienda (612-12) | 20 %, límite 3.000 € | 5.000 € → 1.000 € |

**Pendientes** (requieren campos de entrada que el motor no modela): viudedad
2023-2025 (612-2), alquiler de víctimas de violencia machista (612-11), deducción
por obligación de declarar por > 1 pagador (612-10), intereses de préstamos AGAUR
de máster/doctorado (612-5). El tramo autonómico general del 7,5 % por inversión en
vivienda (613-1) lo aplica ya la deducción estatal transitoria (DT 18ª LIRPF); el
9 % incrementado queda pendiente.

---

## Deducciones autonómicas — Galicia (DL 1/2011)

Codificadas en `tests/testthat/test-ded-cv-ga.R` y `test-ded-municipio.R`. 7 deducciones
(de ~24), en 15 entradas del YAML. Cotejadas el 2026-09-26 (issue #16) con el art. 5 del
DL 1/2011 en la redacción vigente en 2025 (consolidación del BOE, `BOE-A-2011-18161`: Leyes
10/2023, 5/2024 y 5/2025) y con las subpáginas del Manual Práctico Renta 2025.

«Base − mínimo» es la suma de bases imponibles menos el mínimo del gravamen **autonómico**
(casilla 0520): `base_gate: menos_minimo`, ver «Puertas de renta».

| Deducción (art.) | Regla |
|---|---|
| Nacimiento o adopción (5.Dos) | Año del nacimiento: *(base − mínimo) ≤ 22.000* → 360 / 1.200 / 2.400 € por orden; *> 22.000* → 300 €/hijo (360 € en parto múltiple); **+20 %** en municipios < 5.000 hab. Dos años siguientes (`anios_ventana_desde: 2`): ≤ 22.000 → 360 / 1.200 / 2.400 €; 22.000,01-31.000 → 300 €; **sin** el +20 %. Todo **×2** si el hijo tiene discapacidad ≥ 33 % (`duplica_hijo_discapacidad`). Prorrateo |
| Familias con dos hijos (5.Tres.1) | 250 € con exactamente 2 descendientes; **incompatible** con la de familia numerosa; ×2 si el contribuyente o un descendiente tiene discapacidad ≥ 65 % (`factor_discapacidad`) |
| Familia numerosa (5.Tres.2) | Hasta 2 hijos: **250 €** (**400 €** con título especial). Más de 2: **250 € + 250 € por hijo desde el tercero** (`hijos_desde_orden: 3`; exposición de motivos de la Ley 10/2023). ×2 con discapacidad ≥ 65 % del contribuyente o de un descendiente. 🟡 Especial con más de 2 hijos: se parte de 250 € (la ley no aclara si son 400 €) |
| Alquiler vivienda habitual (5.Siete) | ≤ 35 años; **base imponible ≤ 22.000 €** en individual y en conjunta (`suma_bases: imponibles`, sin restar el mínimo). 10 % / 300 €, o 20 % / 600 € con **2 o más hijos menores de edad** (`descendientes_edad_max_cuenta: 17`; variantes del `grupo: alquiler_ga`). **×2** si el arrendatario tiene discapacidad ≥ 33 % |
| Cuidado de hijos menores (5.Cinco) | 30 % de empleada de hogar o escuela 0-3, límite **400 €** o **600 €** con 2 o más hijos de ≤ 3 años (`grupo: cuidado_ga`). Exige hijo de ≤ 3 años a 31-12 y **los dos progenitores con actividad**; *(base − mínimo) ≤ 22.000 / 31.000* |
| Libros de texto y material escolar (5.Veinticinco) | Nueva desde 2025 (Ley 5/2025). **15 %**, límite **105 € por descendiente** (campo por hijo, ≤ 16 años). Renta per cápita de la UF ≤ **30.000 €** (`base_max_por_miembro_uf`, miembros = declarantes + hijos < 25). 🟡 Usa la renta del propio ejercicio (la ley, la del anterior); no cuenta doble a los miembros con discapacidad; no comprueba el tope de 300 € de gasto en material ni las becas; en 2025 solo cuentan las facturas de julio a diciembre |

### Comprobación numérica (cotejo 2026-09-26)

Tests en `test-ded-cv-ga.R` y `test-ded-municipio.R`:

| Caso | Cálculo | Resultado |
|---|---|---|
| FN general, 2 / 4 hijos | 250 / 250 + 2 · 250 | 250 € / 750 € |
| FN especial, 2 hijos | | 400 € |
| FN, 3 hijos, uno con discapacidad ≥ 65 % | (250 + 250) · 2 | 1.000 € |
| 2 hijos sin título de FN (con / sin discapacidad ≥ 65 %) | familias con dos hijos | 500 € / 250 € |
| Alquiler 4.000 €, sueldo 22.000 (base imponible 18.603) | 10 % → 400 → 300 | 300 € |
| El mismo, sueldo 27.000 (base imponible 23.286 > 22.000) | aunque base − mínimo < 22.000 | 0 € |
| El mismo, con hijos de 4 y 9 años | 20 % → 800 → 600 | 600 € |
| El mismo, con hijos de 4 y 19 años | solo un menor | 300 € |
| El mismo, arrendatario con discapacidad 33-64 % | 300 · 2 | 600 € |
| Cuidado de hijos, gasto 3.000 €, pareja que trabaja; hijo de 2 / hijos de 1 y 3 / de 1 y 6 | 900 → 400 / 600 / 400 | 400 / 600 / 400 € |
| El mismo con un hijo de 5 años, o con el cónyuge sin trabajo | | 0 € |
| Libros: hijos de 8 (400 €) y 13 años (900 €) | 60 + min(135, 105) | 165 € |
| El mismo con 100.000 € de sueldo (3 miembros: base imponible 91.650 > 90.000) | | 0 € |
| Recién nacido con discapacidad 33-64 %, renta baja | 360 · 2 | 720 € |
| Hijo de 1 año (2.º por orden) en municipio de 3.500 hab. | sin +20 % en los años siguientes | 1.200 € |
| Recién nacido (2.º por orden) en municipio de 3.500 hab. | 1.200 · 1,2 | 1.440 € |

Casos R↔JS: `ga_fn_4_disc` (4 hijos, uno con discapacidad ≥ 65 %: (250 + 500) · 2 = 1.500 €,
750 € por progenitor en individual; el cónyuge con menos renta aplica además 4.800 / 2 =
2.400 € por el hijo de 2 años, que es el 4.º por orden y tiene discapacidad),
`ga_alquiler_disc` (600 €) y `ga_cuidado_libros` (600 € de cuidado; 90 € de libros, 45 €
por progenitor; 2.400 / 2 = 1.200 € por progenitor por el hijo de 1 año, 3.º por orden).

**Pendientes** (inversión/donativos o condicionadas a municipio < 5.000 hab / aldeas
modelo, que el DSL no modela): acogimiento, discapacidad ≥ 65 % con ayuda de terceros,
nuevas tecnologías, inversión en acciones, donaciones I+D+i, climatización/ACS,
rehabilitación en centros históricos, eficiencia energética. Parto múltiple en renta media:
la ley da 360 € por hijo y el motor suma 360 € una sola vez (se corrige en #26).

**DSL:** se añadieron las puertas `base_min_individual/conjunta` (deducción solo por
encima de una renta) y `descendientes_min/max` (nº exacto de descendientes). *(2026-09-26)*
`anios_ventana_desde`, `duplica_hijo_discapacidad`, `descendientes_edad_max_cuenta`,
`factor_discapacidad` y `miembros_uf_hijos_edad_max`.

---

## Deducciones autonómicas — Castilla y León (DL 1/2013)

Codificadas en `tests/testthat/test-ded-cyl.R` y, desde 2026-12-09, en `tests/testthat/test-ded-cyl-100.R` (catálogo completo: ver «Castilla y León al 100 %» más abajo).

| Deducción (art.) | Regla |
|---|---|
| Nacimiento o adopción (4) | 1.010 / 1.475 / 2.351 € por orden (1.420 / 2.070 / 3.300 € en el medio rural, ×2 con discapacidad del nacido). Solo año del nacimiento |
| Familia numerosa (3) | **600 €** en general; **1.500 €** con 4 descendientes; **2.500 €** con 5, más **1.000 €** por cada descendiente desde el sexto (`hijos_desde_orden: 6`); **+600 €** si algún cónyuge o descendiente tiene discapacidad ≥ 65 % (`requiere_discapacidad_65_de`). Sin límite de renta; prorrateo |
| Alquiler vivienda habitual jóvenes (7.4) | 20 %, límite 459 €, ≤ 35 años, *(base − mínimo) ≤ 18.900 / 31.500* (art. 10.1) |
| Cuidado de hijos — empleada de hogar (5.1) | 30 %, límite 322 €; hijo < 4 años, progenitores que trabajan, *(base − mínimo) ≤ 18.900 / 31.500*; a elegir con la de escuela infantil (`grupo`) |
| Cuidado de hijos — escuela infantil de la Comunidad (5.1) | 100 %, límite 1.320 €; mismos requisitos. Al gasto y al límite se les resta el incremento estatal por guardería (art. 81.2 LIRPF), con el tope del gasto efectivo (campo `minora_incremento_guarderia_estatal`) |
| Cuotas SS de empleada de hogar (5.2) | 15 %, límite 300 €, con hijo < 4 años, *(base − mínimo) ≤ 18.900 / 31.500* |
| Discapacidad del contribuyente ≥ 65 años, grado 33-64 % (6) | 300 €, *(base − mínimo) ≤ 18.900 / 31.500* |
| Discapacidad del contribuyente ≥ 65 años, grado ≥ 65 % (6) | 656 € |
| Discapacidad del contribuyente < 65 años, grado ≥ 65 % (6) | 300 € |
| Fomento del emprendimiento (8) | 20 % de lo invertido, máximo 10.000 €; la inversión computable es 100.000 € por persona/año de plantilla creada + 50.000 € por contrato de autónomo dependiente + 50.000 € por alta de familiar colaborador (`base_maxima_por_unidad`); sin empleo creado, nada |
| Movilidad sostenible (9.g) | 15 %, máximo 4.000 € menos la deducción estatal de la DA 58.ª LIRPF (la del ejercicio y la ya aplicada en otro); el valor de adquisición, impuestos incluidos, no puede superar 40.000 € (`valor_max_base`) |

**DSL:** se añadieron las puertas `descendiente_edad_max` (exige un descendiente por
debajo de una edad) y `requiere_discapacidad_grado` (`"33_64"` / `"65_mas"`). *(2026-09-26)*
`hijos_desde_orden` en `fija_por_hijo` y la puerta `requiere_discapacidad_65_de`
(`"declarantes_o_descendientes"` o `"contribuyente_o_descendientes"`).

### Cálculo a mano: escuela infantil, emprendimiento y movilidad (2026-12-08)

Fuente: DL 1/2013, versión consolidada del BOE vigente en 2025 (arts. 5.1.b, 8 y 9.g).

- **Escuela infantil (art. 5.1.b).** Declarante de 34 años con 18.000 € de sueldo y un hijo de
  2 años; gasto en escuela infantil 3.000 €. Sin gasto de guardería en la ficha del hijo no hay
  incremento estatal: min(3.000; 1.320) = **1.320 €**. Con 800 € de guardería el incremento estatal
  (art. 81.2: min(800; 1.000 × 1 hijo < 3) = 800) reduce el límite a 1.320 − 800 = **520 €**. Con
  5.000 € de guardería el incremento se topa en 1.000 € y el límite queda en **320 €**. Con un
  gasto de solo 1.000 € y 800 € de guardería, el tope del gasto efectivo manda: 1.000 − 800 = **200 €**.
- **Emprendimiento (art. 8).** Inversión de 80.000 € con 0,3 personas/año de aumento de plantilla:
  inversión computable 0,3 × 100.000 = 30.000; 20 % de 30.000 = **6.000 €**. Con 1 persona/año: base
  80.000, 20 % = 16.000 → tope **10.000 €**. Con 0,5 familiares colaboradores y 20.000 € invertidos:
  computable 25.000 ≥ 20.000 → 20 % = **4.000 €**. Sin empleo creado, **ninguna** deducción.
- **Movilidad sostenible (art. 9.g).** Vehículo de 26.000 €: 15 % = **3.900 €**. De 40.000 €: 15 % =
  6.000 → tope **4.000 €**. De 45.000 € (o 40.001 €): supera el valor máximo, **0 €**. La resta de la
  deducción estatal de la DA 58.ª está en «Castilla y León al 100 %». Casos de `tools/validar_js.R`:
  `cl_escuela_inc_3000`, `cl_escuela_inc_1000`, `rap_cl*`.

### Cotejo con la fuente (2026-09-26, issue #16)

Familia numerosa, según la subpágina del Manual Práctico Renta 2025. El DL 1/2013 de
Castilla y León no está consolidado en el BOE. Tests en `test-ded-cyl.R`, familia
monoparental con 40.000 € de trabajo:

| Descendientes | Cálculo | Deducción |
|---|---|---|
| 3 | general | 600 € |
| 4 | | 1.500 € |
| 5 (especial) | | 2.500 € |
| 7 (especial) | 2.500 + 1.000 (6.º) + 1.000 (7.º) | 4.500 € |
| 3, uno con discapacidad ≥ 65 % | 600 + 600 | 1.200 € |
| 3, uno con discapacidad 33-64 % | sin incremento | 600 € |
| 4, pareja en individual | 1.500 / 2 | 750 € cada uno |

`cyl_fn_7` (validador): pareja con 90.000 + 60.000 € de trabajo, 7 descendientes, uno
con discapacidad ≥ 65 %; en individual, cada progenitor aplica (2.500 + 2.000 + 600) / 2 =
**2.550 €** (5.100 € en total; cuota líquida total 26.986,96 €).

---

## Deducciones autonómicas — Canarias (DL 1/2009)

Codificadas en `tests/testthat/test-ded-canarias.R`. 6 deducciones (de ~16), cotejadas
(11-2026) con el Manual Práctico de Renta 2025 de la AEAT y todas confirmadas. Límite de
renta común: bases imponibles general + ahorro (0435 + 0460) ≤ 46.455 € (individual) o
61.770 € (conjunta).

| Deducción (art.) | Regla | Comprobación |
|---|---|---|
| Nacimiento o adopción (10) | 265 € el 1.º y 2.º, 530 € el 3.º, 796 € el 4.º, 928 € el 5.º y siguientes (clave `"N+"` de `importes_por_orden`); prorrateo entre progenitores, con límite de renta | 4 hijos (10, 8, 5 y 0 años) → 796 €; 5 hijos → 928 €; 3 hijos → 530 € |
| Familia numerosa (13) | 597 € general, 796 € especial; 1.326 € / 1.459 € si un cónyuge o descendiente tiene discapacidad ≥ 65 % (variantes excluyentes, `grupo`); sin límite de renta | general 597; especial 796; con hijo al 65 %: 1.326 y 1.459 |
| Familia monoparental (11 ter) | 133 € con algún hijo menor de edad, con límite de renta | 60.000 € de trabajo → no aplica |
| Gastos de custodia en guardería (12) | 18 % por descendiente < 3 años, límite 530 €/descendiente, con límite de renta | 4.000 + 1.000 € → 530 + 180 = 710 €; 60.000 € de trabajo → no aplica |
| Gastos de estudios no superiores (7 bis) | 100 %, límite 133 € por el primer descendiente y 66 € por cada uno adicional (`limite_por_hijo_adicional`), repartido en individual con dos progenitores; con límite de renta | 1.000 € con 3 hijos → 133 + 2 × 66 = 265 € |

**Correcciones del cotejo:** 4.º y 5.º hijo; FN con discapacidad; +66 €/hijo en estudios;
límite de renta que faltaba en monoparental, guardería y estudios.

**Pendientes:** incremento del art. 10 por hijo con discapacidad ≥ 65 % (600 € / 1.100 €),
gastos de estudios de educación superior fuera de la isla (7 — necesita el dato "estudia
fuera de la isla"), discapacidad de contribuyentes ≥ 65 años, traslado de residencia a otra
isla, donativos, inversión en acciones.

---

## Deducciones autonómicas — Región de Murcia (DL 1/2010)

Codificadas en `tests/testthat/test-ded-murcia.R`. 7 deducciones (de ~27), cotejadas (11-2026)
con el Manual Práctico de Renta 2025 de la AEAT, parte 2, Región de Murcia: 6 confirmadas y la de
conciliación, provisional. Los límites de renta son sobre las bases imponibles (0435 + 0460).

| Deducción (art. 1.·) | Regla |
|---|---|
| Nacimiento o adopción (Nueve) | 100 / 200 / 300 € por orden del hijo nacido; *base ≤ 30.000 (ind.) / 50.000 (conj.)*; por mitad si ambos progenitores declaran y conviven |
| Gastos de guardería (Tres) | 20 % de los gastos de Primer Ciclo de Ed. Infantil (0–3 años), límite **1.000 €/hijo**; *base ≤ 30.000 / 50.000* |
| Material escolar y libros de texto (Ocho) | **120 € por descendiente** (2.º ciclo infantil, primaria y ESO; la edad 3–16 aproxima la etapa); *base ≤ 20.000 / 40.000*, o *≤ 33.000 / 53.000* en familia numerosa; prorrateo |
| Contribuyentes con discapacidad (Diez) | **150 €** por contribuyente con grado ≥ 33 %; *base ≤ 40.000* (ind. o conj.) |
| Conciliación — cuidado de descendientes (Once.A) | 20 % de las cuotas del Sistema Especial de Empleados de Hogar, límite **400 €**; al menos un hijo < 12 años, progenitores con trabajo o actividad, *base ≤ 34.000* (🟡 provisional: falta la modalidad B, ascendientes, y el límite es por cónyuge) |
| Familia monoparental (Dieciséis) | **303 €** con hijos menores de edad; *base + anualidades exentas ≤ 35.240 €* |
| Arrendamiento de vivienda habitual (Trece) | 10 % de lo pagado, máx. **300 €/contrato**; ≤ 40 años, familia numerosa o discapacidad ≥ 65 % (variantes excluyentes); *base imponible general − mínimo < 40.000* (`base_gate: general_menos_minimo`) y *base del ahorro ≤ 1.800* (`base_ahorro_max`) |

Comprobaciones del cotejo: familia numerosa de 50 años con 6.000 € de alquiler → 10 % = 600 →
**300 €**; la misma sin título → 0; con 40 años → 300; con 2.000 € de intereses (ahorro > 1.800) →
0; con 90.000 € de sueldo → 0. Material escolar con base ≈ 27.968 €: familia numerosa con tres
hijos de 5, 8 y 10 años → 3 × 120 = **360 €**; sin título (límite 20.000) → 0.

### Comprobación numérica (test `mc_familia`, validado R↔JS)

Monoparental en Murcia, declarante 38 años, trabajo 28.000 € (cot. SS 1.778),
`cuotas_ss_empleada_hogar` = 3.000; hijo de 1 año con 6.000 € de guardería; hijo de 8 años.

- Guardería: 20 % · 6.000 = 1.200 → **1.000** (tope por hijo).
- Conciliación: 20 % · 3.000 = 600 → **400** (tope); hay hijo < 12.
- Material escolar: el hijo de 8 años → **120** (el de 1 año queda fuera del tramo 3–16).
- Total deducciones autonómicas = 1.520. `cuota_líquida_total` = **1.090,80 €**
  (idéntica en el motor R y en `irpfsim.js`).

**Pendientes:** inversión en vivienda habitual para jóvenes ≤ 40, deducción para
mujeres trabajadoras, conciliación por cuidado de ascendientes (Once.B), acogimiento
no remunerado de mayores, adquisición de vivienda por familias numerosas, y la
batería de donativos e inversiones (patrimonio cultural, investigación biosanitaria,
ahorro de agua, energías renovables, entidades de nueva creación, etc.).

---

## Deducciones autonómicas — Aragón (DL 1/2005), régimen general

Codificadas en `tests/testthat/test-ded-aragon.R`. 5 deducciones (de ~19).
Fuente: TR de tributos cedidos de Aragón (DL 1/2005), art. 110, y AEAT *Manual
Práctico Renta 2025, Parte 2 — Deducciones autonómicas / Aragón*.

**Solo se modela el régimen general.** El *régimen de fiscalidad diferenciada*
(importes ~20 % más altos para residentes en asentamientos rurales con alto riesgo
de despoblación) depende del municipio y no se modela.

| Deducción (art.) | Regla |
|---|---|
| Nacimiento/adopción 3.er hijo o sucesivos (110-2) | 500 € por hijo nacido que sea el 3.º o posterior; **600 €** si *base − (mínimo contrib. + mínimo desc.) ≤ 21.000 (ind.) / 35.000 (conj.)*; prorrateo entre progenitores |
| Cuidado de personas dependientes (110-5) | **150 €**; dependiente = ascendiente ≥ 75 años o ascendiente/descendiente con discapacidad ≥ 65 %; *base − mínimo ≤ 21.000 / 35.000*; prorrateo (🟡 se resta el MPF total en vez de casillas 511+513) |
| Mayores de 70 años (110-14) | **75 €** por contribuyente ≥ 70 años con rendimientos del trabajo/actividades; *base ≤ 23.000 (ind.) / 35.000 (conj.)* (🟡 el requisito de origen de la renta no se comprueba) |
| Gastos de guardería < 3 años (110-17) | 15 % de la custodia, límite **250 €/hijo** (🟡 125 € el año en que cumple 3; tope de base del ahorro 4.000 € no comprobado); *base liquidable < 35.000 / 50.000*; prorrateo |

### Comprobación numérica (test `ar_dependientes`, validado R↔JS)

Soltero de 72 años en Aragón, trabajo (pensión) 19.000 €, con un ascendiente de 82
años a cargo (sin rentas). Deducciones autonómicas = 75 (mayores de 70) + 150
(cuidado de dependientes) = 225. `cuota_líquida_total` = **609,12 €**, idéntica en R
y en `irpfsim.js`.

**Pendientes:** libros de texto y material escolar (110-11) y clases de apoyo/refuerzo
(110-21) — límites en tabla de tramos de base, no modelados; adopción internacional
(110-4) — necesita el dato "adopción internacional"; nacimiento de hijo con
discapacidad (110-3) — necesita marcar la discapacidad del recién nacido; las
condicionadas a municipio (nacimiento 1.º/2.º en poblaciones < 10.000 hab., vivienda
en núcleos rurales, residencia en determinados municipios); donativos e inversiones.

### Cotejo con el Manual de la AEAT (11-2026)

Cotejadas las 8 entradas con el Manual Práctico de Renta 2025, parte 2, Aragón.

- **Confirmadas (4):** mayores de 70 años (110-14), residencia en asentamientos de Rango X
  (160-2.8) y las dos cuantías del nacimiento del 1.º o 2.º hijo en municipios de menos de
  10.000 habitantes (110-16).
- **Provisionales (4):** las dos cuantías del 3.er hijo (110-2), dependientes (110-5) y
  guardería (110-17). El régimen general está cotejado; siguen provisionales porque su cuantía
  de fiscalidad diferenciada (600 / 720 €, 300 € y 300 / 150 €) no se modela.

Correcciones:

- Arts. 110-2 y 110-5: el límite es *bases imponibles − mínimo del contribuyente − mínimo por
  descendientes* (0435 + 0460 − 0511 − 0513), no el mínimo total
  (`base_gate: menos_minimo_contribuyente_descendientes`). Test: monoparental con 44.000 € de
  trabajo, tres hijos (el 3.º nacido en el año) y un ascendiente de 80 años: restando el mínimo
  total quedaría por debajo de 21.000 € (600 €); restando solo contribuyente y descendientes
  queda por encima → **500 €**.
- Art. 110-14: exige rendimientos del trabajo o de actividades (`requiere_trabajo_o_actividad`)
  y es por contribuyente (`por_declarante_en_conjunta`): dos pensionistas de 74 y 72 años en
  conjunta → 2 × 75 = **150 €**; solo intereses → 0. Límite sobre bases imponibles.
- Art. 160-2.8: 600 € por contribuyente; base imponible del ahorro ≤ 4.000 €
  (`base_ahorro_max`): con 5.000 € de intereses → 0.
- Art. 110-17: bases liquidables *inferiores* a 35.000 / 50.000 € y base del ahorro ≤ 4.000 €.
- Art. 110-16: el límite de 23.000 / 35.000 € es sobre bases imponibles.

**DSL:** añadida la puerta `requiere_dependiente_a_cargo` (ascendiente ≥ 75 o
asc./desc. con discapacidad ≥ 65 %), en R y en el motor JS.

---

## Deducciones autonómicas — Extremadura (DL 1/2018)

Codificadas en `tests/testthat/test-ded-extremadura.R`. 5 deducciones (de ~19).
Fuente: TR de tributos cedidos de Extremadura (DL 1/2018), arts. 3–13, y AEAT
*Manual Práctico Renta 2025, Parte 2 — Deducciones autonómicas / Extremadura*.

Límites de renta **generales** del art. 12 bis: 19.000 € (individual) / 24.000 €
(conjunta). Los límites incrementados para residentes en municipios y entidades
locales menores < 3.000 hab. (28.000 / 45.000) **no se modelan**.

| Deducción (art.) | Regla |
|---|---|
| Arrendamiento de vivienda habitual (9) | 30 % de lo pagado, límite **1.000 €** (🟡 medio rural 30 %/1.500 y alternativas de familia numerosa / ascendiente separado con 2 hijos / discapacidad ≥ 65 % al requisito de < 36 años no modeladas) |
| Material escolar (10) | **15 € por hijo/descendiente** de 6 a 15 años (edad escolar obligatoria); prorrateo |
| Partos múltiples (3) | **300 € por cada hijo** nacido en el período en un parto múltiple; prorrateo |
| Cuidado de hijos ≤ 14 años (6) | 10 % de lo pagado por su cuidado (empleada de hogar, guardería, campamentos…), límite **400 €** (🟡 exige que ambos progenitores trabajen — no comprobado) |
| Cuidado de familiares con discapacidad (5) | **150 €** por ascendiente/descendiente con discapacidad ≥ 65 % (🟡 modelado una sola vez, no por cada familiar) |

**DSL:** añadidas las puertas `requiere_familiar_discapacidad_65` y
`requiere_parto_multiple` (esta última con el nuevo campo `parto_multiple` del
hogar), en R y en `irpfsim.js`. El tipo `fija_por_hijo_nacido` acepta ahora
`importe` (por hijo nacido) además de `importes_por_orden`.

**Pendientes:** trabajo dependiente (75 €; exige rendimientos del trabajo ≤ 12.000
y resto de rentas ≤ 300 — puerta no modelada), contribuyentes viudos (100/200 €;
necesita marcar el estado de viudedad), y la batería rural/inversión/donativos.

---

## Deducciones autonómicas — Illes Balears (DL 1/2014)

Codificadas en `tests/testthat/test-ded-baleares.R`. 5 deducciones (de ~24).
Fuente: TR de tributos cedidos de les Illes Balears (DL 1/2014), arts. 3 bis–6 ter,
y AEAT *Manual Práctico Renta 2025, Parte 2 — Deducciones autonómicas / Illes Balears*.

Límites de renta generales: **33.000 € (individual) / 52.800 € (conjunta)** — salvo
`nacimiento`, cuyo límite general es 52.800 / 84.480. Los límites incrementados para
familias numerosas/monoparentales no se modelan.

| Deducción (art.) | Regla |
|---|---|
| Arrendamiento de vivienda habitual (3 bis) | 15 % de lo pagado, límite **530 €** (< 36 años o > 65 sin actividad). 🟡 La variante del 20 %/650 € (< 30, discapacidad, familia numerosa/monoparental, autónomo) no se modela |
| Nacimiento (6 ter) | **800 / 1.000 / 1.200 €** por orden del hijo nacido (🟡 4.º y siguientes 1.400 € no distinguidos; regla del 50 % al superar el límite no modelada); prorrateo |
| Libros de texto (4) | **100 %**, límite **220 €/hijo** (🟡 límite incrementado a 350 € no modelado) |
| Aprendizaje extraescolar de idiomas (4 bis) | **15 %**, límite **110 €/hijo** |
| Conciliación — descendientes < 6 años (6 bis) | **40 %** de guardería/custodia/comedor/persona contratada, límite **660 €**; 50 % / 900 € en las variantes del apdo. 6 (`grupo`, la mayor); exige rendimientos del trabajo o de actividades; límite a mitades en individual si los dos tienen derecho (apdo. 4) y prorrateado por días (apdo. 5): ver «Illes Balears: conciliación, reparto del límite y días» |

### Comprobación numérica (test `ib_familia`, validado R↔JS)

Monoparental en Balears, declarante 34 años, trabajo 30.000 € (cot. SS 1.905),
`gastos_conciliacion_menores` 2.000 €; hijo de 4 años con 300 € de libros de texto;
hijo recién nacido (2.º hijo).

- Nacimiento (2.º hijo): **1.000 €**.
- Libros de texto: monoparental con dos hijos, tope de 350 € por hijo → **300 €**.
- Conciliación < 6: menor de 36 años, 50 % · 2.000 = 1.000 → **900** (tope). Es la mayor de su
  `grupo`: la general (40 %, 660 €) ya no se suma aparte (hasta el 12-2026 se sumaban las dos).
- Deducciones autonómicas = 2.200, por encima de la cuota íntegra autonómica (1.328,66 €), que
  queda a cero. `cuota_líquida_total` = **1.371,75 €**, idéntica en R y en `irpfsim.js`.

**Pendientes:** inversiones de mejora de la sostenibilidad, estudios de educación
superior fuera de la isla (necesita el dato), adopción (art. 6 quater), gastos de
mayores de 65 / discapacidad, deducciones del arrendador, mecenazgo y donativos.

---

## Deducciones autonómicas — Principado de Asturias (DL 2/2014)

Codificadas en `tests/testthat/test-ded-asturias.R`. 8 deducciones (de ~27).
Fuente: TR de tributos cedidos de Asturias (DL 2/2014), y AEAT *Manual Práctico
Renta 2025, Parte 2 — Deducciones autonómicas / Principado de Asturias*.

Las variantes incrementadas para concejos en riesgo de despoblamiento **no se
modelan** (dependen del concejo de residencia).

| Deducción (art.) | Regla |
|---|---|
| Familias numerosas (11) | **1.000 €** (general) / **2.000 €** (especial) |
| Familias monoparentales (12) | **500 €** con descendientes a cargo; *base + anualidades exentas ≤ 45.000 €* (🟡 no aplicable en custodia compartida) |
| Partos múltiples / 2+ adopciones misma fecha (10) | **1.000 € por cada hijo** nacido/adoptado; prorrateo |
| Gastos de descendientes en centros de 0 a 3 años (14 bis) | **15 %**, límite **500 €/descendiente** < 3 años; *base ≤ 26.000 / 37.000* (🟡 variante 30 %/1.000 € y minoración por ayudas del Principado no modeladas) |
| Cuidado de descendientes hasta 25 años (14 duodecies) | **600 € por descendiente** ≤ 25 con derecho al mínimo por descendientes; *base ≤ 35.000 / 45.000*; prorrateo |
| Emancipación de jóvenes hasta 35 años (14 terdecies) | **100 %** de los gastos de emancipación (mobiliario, transporte, alquiler/compra), límite **1.000 €**; < 36 años; *base ≤ 35.000 / 45.000* |
| Arrendamiento de vivienda habitual (7) | **30 %**, límite **1.500 €** para < 36 años (🟡 también familia numerosa/monoparental/víctima de violencia — solo por edad aquí); **10 %**, límite **500 €** a partir de 36 años; *base ≤ 35.000 / 45.000* |

### Comprobación numérica (test `as_familia`, validado R↔JS)

Monoparental en Asturias, declarante 38 años, trabajo 24.000 € (cot. SS 1.524);
hijo de 1 año con 4.000 € de guardería; hijo de 15 años.

- Monoparental: **500 €**.
- Gastos 0-3: 15 % · 4.000 = 600 → **500** (tope).
- Cuidado de descendientes ≤ 25: 2 hijos → **1.200 €**.
- Deducciones autonómicas = 2.200. `cuota_líquida_total` = **585,12 €**, idéntica en
  R y en `irpfsim.js`.

**Pendientes:** libros de texto y material escolar (14 ter, tabla de límites por
tramo de base), acogimiento de mayores/menores, vivienda protegida, adopción
internacional, y toda la batería de deducciones condicionadas a concejo en riesgo
de despoblamiento.

---

## Deducciones autonómicas — Cantabria (DL 62/2008)

Codificadas en `tests/testthat/test-ded-cantabria.R`. 6 deducciones (de ~21).
Fuente: TR de la Ley de Medidas Fiscales de Cantabria (DL 62/2008), art. 2, y AEAT
*Manual Práctico Renta 2025, Parte 2 — Deducciones autonómicas / Cantabria*.

Los límites de renta se aplican sobre **base liquidable − mínimo personal y
familiar** (`base_gate: menos_minimo`). Las deducciones condicionadas a municipio en
riesgo de despoblamiento **no se modelan**.

| Deducción (art. 2.·) | Regla |
|---|---|
| Nacimiento o adopción (10) | **1.400 €** por nacimiento/adopción (desde 1-1-2024), en el año y los 2 siguientes; prorrateo por mitad en individual |
| Familias monoparentales (9) | **200 €** con descendientes a cargo; *base − MPF < 31.485 €* |
| Gastos de guardería (8) | **15 %**, límite **300 €/hijo** < 3 años (🟡 límite de renta sin cotejar) |
| Gastos de enfermedad (7) | **10 %** de honorarios sanitarios no cubiertos, límite **500 € (ind.) / 700 € (conj.)**; *base − MPF < 22.946 / 31.485* (🟡 incremento de 100 € por discapacidad ≥ 65 % no modelado) |
| Gastos de educación — libros (13) | **100 %** de libros de texto de enseñanzas obligatorias, límite **200 €** (🟡 el 15 % de idiomas extraescolares y el límite conjunto por unidad familiar no se modelan); prorrateo |
| Arrendamiento de vivienda habitual (1) | **10 %**, límite **300 € (ind.) / 600 € (conj.)**; < 36 años, ≥ 65 o discapacidad ≥ 65 %; *base − MPF < 22.946 / 31.485* |

### Comprobación numérica (test `cb_familia`, validado R↔JS)

Monoparental en Cantabria, declarante 40 años, trabajo 26.000 € (cot. SS 1.651),
`gastos_enfermedad` 8.000 €; hijo de 1 año con 3.000 € de guardería.

- Enfermedad: 10 % · 8.000 = 800 → **500** (tope); base − MPF < 22.946.
- Guardería: 15 % · 3.000 = 450 → **300** (tope).
- Deducciones autonómicas = 800. `cuota_líquida_total` = **1.091,38 €**, idéntica en
  R y en `irpfsim.js`.

**Pendientes:** cuidado de familiares (100 € por descendiente < 3, ascendiente > 70
o familiar con discapacidad ≥ 65 % — por miembro y multicondición), obras de mejora,
donativos, acogimiento familiar, ayuda doméstica, y la batería de deducciones por
municipio en riesgo de despoblamiento.

---

## Deducciones autonómicas — La Rioja (Ley 10/2017)

Codificadas en `tests/testthat/test-ded-larioja.R`. 6 deducciones (de ~25).
Fuente: Ley 10/2017 de La Rioja, art. 32, y AEAT *Manual Práctico Renta 2025,
Parte 2 — Deducciones autonómicas / La Rioja*.

Muchas deducciones de La Rioja tienen una variante con porcentaje/límite
**incrementado para residentes en pequeños municipios** (lista oficial): esas
variantes **no se modelan**.

| Deducción (art. 32.·) | Regla |
|---|---|
| Nacimiento y adopción (1) | **600 / 750 / 900 €** por orden del hijo nacido (🟡 +60 €/hijo en partos/adopciones múltiples no modelado); prorrateo |
| Hijo de 0 a 3 años en escuelas infantiles (6) | **20 %** de los gastos de escolarización no subvencionados, límite **600 €/hijo** < 3 años |
| Arrendamiento de vivienda habitual < 36 años (12) | **10 %**, límite **300 €/contrato**; *base ≤ 18.030 / 30.050* (🟡 variante 20 %/400 € para pequeños municipios no modelada) |
| Acceso a Internet — jóvenes emancipados (9) | **30 %** de los gastos de Internet de la vivienda habitual; < 36 años; *base ≤ 18.030 / 30.050* (🟡 variante del 40 % y el límite máximo no cotejados) |
| Suministro de luz y gas — jóvenes emancipados (10) | **15 %** de los gastos de electricidad/gas; < 36 años; *base ≤ 18.030 / 30.050* (🟡 variante del 20 % y el límite máximo no cotejados) |
| Fomento del ejercicio físico (17) | **30 %** de gimnasios, clases, licencias federativas riojanas, límite **300 €** (🟡 el 100 % para mayores de 65 / discapacidad ≥ 33 % no modelado) |

### Comprobación numérica (test `ri_joven`, validado R↔JS)

Soltero de 30 años en La Rioja, trabajo 18.000 € (cot. SS 1.143); Internet 600 €,
luz/gas 2.000 €, gimnasio 1.500 €.

- Internet: 30 % · 600 = **180 €**.
- Luz/gas: 15 % · 2.000 = **300 €**.
- Deporte: 30 % · 1.500 = 450 → **300 €** (tope).
- Deducciones autonómicas = 780. `cuota_líquida_total` = **191,31 €**, idéntica en R
  y en `irpfsim.js`.

**Pendientes:** todas las deducciones de vivienda (adquisición/construcción/
rehabilitación, jóvenes < 36), acogimiento familiar, vehículos eléctricos,
bicicletas, obras de adecuación por discapacidad, donativos/mecenazgo, patrimonio
histórico, ELA, celiaquía, cuotas de organizaciones agrarias, y toda la batería
condicionada a residir en pequeños municipios.

---

## Edad de 65 y 75 años: criterio de la AEAT (2026-11-25)

La LIRPF (art. 57) habla de «edad superior a 65 años» y muchas leyes autonómicas, de
«mayores de 65/75 años»; el Manual Práctico Renta 2025 de la AEAT (parte 1, cap. 14,
«Mínimo del contribuyente») habla de «contribuyentes de edad igual o superior a 65 años o
a 75 años». Decisión del dueño: se sigue a la AEAT en todo el motor. Quien ha cumplido 65
(o 75) años a la fecha de devengo tiene el incremento.

- Mínimo del contribuyente (estatal y autonómico) y por ascendientes: `edad >= 65` y
  `edad >= 75` en `R/04_minimos.R` y `web/js/irpfsim.js` (antes, `> 65` y `> 75`).
- Deducciones autonómicas para «mayores de 65/75 años»: `edad_min` y
  `edad_ascendiente_min` 65 y 75 (antes, 66 y 76): Andalucía 13.2, Castilla-La Mancha 6.1 y
  6.2, C. Valenciana h) y ad).

Soltero en Madrid, 30.000 € de trabajo (tests en `test-edad-criterio-aeat.R`):

| Edad | Mínimo del contribuyente |
|---|---|
| 64 | 5.550 € |
| 65 (`md_edad_65`) | 5.550 + 1.150 = **6.700 €** (antes, 5.550) |
| 74 | 6.700 € |
| 75 | 5.550 + 1.150 + 1.400 = **8.100 €** (antes, 6.700) |

Con un ascendiente de 75 años sin rentas (`md_edad_75_asc_75`, declarante también de 75):
mínimo por ascendiente 1.150 + 1.400 = 2.550 € (antes, 1.150).

## Deducciones autonómicas — Comunidad de Madrid (DL 1/2010)

Codificadas en `tests/testthat/test-ded-madrid.R`. 9 deducciones (de ~23), contando
como una las variantes de la empleada de hogar.
Fuente: TR de tributos cedidos de la Comunidad de Madrid (DL 1/2010), arts. 4, 7 bis,
8, 11, 11 bis, 13 bis, y AEAT *Manual Práctico Renta 2025, Parte 2 — Deducciones
autonómicas / Comunidad de Madrid*.

| Deducción (art.) | Regla |
|---|---|
| Arrendamiento de vivienda habitual (8) | **30 %**, límite **1.237,20 €**; ≤ 40 años; *base ≤ 26.414,22 / 37.322,20*, UF ≤ 61.860; el alquiler tiene que **superar el 20 % de la base imponible** (general + ahorro) |
| Nacimiento o adopción (4) | **721,70 €/hijo** (desde 2023) en el ejercicio del nacimiento **+ 2 siguientes**; +721,70 €/hijo el 1.er año si parto múltiple; *base ≤ 30.930 / 37.322,20*, UF ≤ 61.860; prorrateo |
| Familia numerosa general (13 bis) | **50 % de la cuota íntegra autonómica**, tope **6.186 € / 12.372 €** (ind./conj.). **Solo si el título se obtiene con efectos desde el 1-1-2023**, en ese ejercicio y en los dos siguientes (`familia_numerosa_reciente`; si no se informa, no se aplica). UF ≤ 30.930 € × nº de miembros (art. 18.2) |
| Familia numerosa especial (13 bis) | **100 % de la cuota íntegra autonómica**, tope **12.372 € / 24.744 €**; mismos requisitos |
| Cuidado de ascendientes (7 bis) | **515,50 €** por ascendiente > 65 años o con discapacidad ≥ 33 % con derecho a mínimo por ascendientes; prorrateo |
| Empleada de hogar (11 bis) | **25 %** de las cuotas al Sistema Especial de Empleados de Hogar, límite **463,95 €**; **40 % / 618,60 €** para titulares de familia numerosa. Supuestos modelados (variantes del `grupo: empleada_hogar_md`): **a)** hijo < 3 años y los dos progenitores con actividad; **c)** convivir con un descendiente o ascendiente con mínimo o con el cónyuge, con discapacidad ≥ 33 %, y el empleador con actividad, pensión o desempleo; **d)** contribuyente con discapacidad ≥ 33 %. UF ≤ 30.930 € × miembros. **b)** lo mismo con un familiar > 65 años con grado de dependencia (también un hermano que convive) |
| Familias con dos o más descendientes e ingresos reducidos (14) | **10 %** de la cuota íntegra autonómica menos el resto de deducciones autonómicas y la parte autonómica de las estatales; 2 o más descendientes con mínimo; bases imponibles de progenitores (individual o conjunta) y descendientes ≤ **24.744 €** |
| Intereses de la hipoteca de jóvenes (12) | **25 %** de los intereses del préstamo hipotecario de la vivienda habitual, límite **1.031 €** (también en conjunta); menores de 30 años; solo la parte de quien cumple la edad; sin límite de base |
| Gastos educativos (11) | Por hijo: **15 %** de escolaridad e idiomas y **5 %** de vestuario escolar, con **un único límite por hijo**: 412,40 €; **927,90 €** si hay gasto de escolaridad; **1.031 €** en el primer ciclo de infantil (0-2 años, solo escolaridad). Prorrateo; UF ≤ 30.930 € × miembros. Tipo `porcentaje_campos_hijo` |

### Alquiler en Madrid: el 20 % de la base imponible (2026-11-24)

Art. 8 DL 1/2010 en la redacción de la Ley 5/2024 (BOE-A-2025-3303), para los periodos desde
2024: «Solo se tendrá derecho a la deducción cuando las cantidades abonadas por el
arrendamiento de la vivienda habitual superen el 20 por ciento de la base imponible,
entendiendo como tal la suma de la base imponible general y la del ahorro del
contribuyente». Parámetro `pagos_min_pct_base_imponible: 0.20` (R y JS).

Soltero de 30 años, 27.000 € de trabajo y 1.714 € de cotizaciones: rendimiento neto
27.000 − 1.714 − 2.000 = 23.286 € = base imponible general (sin ahorro). Umbral:
20 % · 23.286 = **4.657,20 €**.

| Alquiler pagado | ¿Supera 4.657,20? | Deducción |
|---|---|---|
| 4.000 € (`md_alquiler_bajo`) | no | **0 €** (antes, 30 % · 4.000 = 1.200 €) |
| 4.657,20 € (`md_alquiler_umbral`) | no (es igual) | **0 €** |
| 4.700 € | sí | 30 % · 4.700 = 1.410 → tope **1.237,20 €** |
| 9.000 € (`md_alquiler`) | sí | **1.237,20 €** |

### Cotejo con la fuente (2026-09-26, issue #16)

Texto del DL 1/2010 en la redacción vigente en 2025 (consolidación del BOE,
`BOCM-m-2010-90068`: Leyes 13/2023 y 5/2024) y subpáginas del Manual Práctico Renta 2025.
El límite del art. 18.2 (suma de bases imponibles de la unidad familiar ≤ 30.930 € × nº
de miembros) se aplica con `base_max_por_miembro_uf`; miembros = declarantes +
descendientes menores de 18, y la base es la misma aproximación que la de
`base_max_unidad_familiar`.

**Familia numerosa (art. 13 bis).** El hogar `md_fn_asc` (pareja con 48.000 + 20.000 € y
5 hijos, familia numerosa especial, un ascendiente de 83 años) ya no aplica la deducción
si el título es anterior a 2023: `cuota_líquida_total` = 4.203,12 + 3.603,30 − 257,75
(ascendiente, prorrateado) = **7.548,67 €**. El mismo hogar sin ascendiente y con título
reciente (`md_fn_reciente`): 100 % de la cuota íntegra autonómica (3.749,72 €, por debajo
del tope) → cuota líquida = cuota estatal = **4.472,53 €**. 7 miembros → límite de la UF
7 × 30.930 = 216.510 €.

**Empleada de hogar (art. 11 bis).** Cotizaciones de 1.200 € (tests):

| Hogar | Supuesto | Deducción |
|---|---|---|
| Pareja, hijo de 1 año, solo trabaja uno | a) no | 0 |
| Pareja, hijo de 1 año, trabajan los dos | a) | 25 % · 1.200 = **300 €** |
| Lo mismo con familia numerosa general | a), familia numerosa | 40 % · 1.200 = **480 €** (solo la variante mayor) |
| Contribuyente con discapacidad 33-64 %, sin hijos | d) | **300 €** |

`md_empleada_fn` (validador): 2.000 € de cotizaciones → 40 % = 800 → tope **618,60 €**.

**Gastos educativos (art. 11).** Familia monoparental con 40.000 € de trabajo:

| Hijo | Gastos | Cálculo | Deducción |
|---|---|---|---|
| 10 años | escolaridad 5.000, idiomas 1.000, vestuario 400 | 750 + 150 + 20 = 920 ≤ 927,90 | 920,00 |
| 12 años | idiomas 3.000, vestuario 200 | 450 + 10 = 460 → sin escolaridad, tope 412,40 | 412,40 |
| 1 año | escolaridad 8.000, idiomas 500 | primer ciclo: solo escolaridad, 1.200 → 1.031 | 1.031,00 |
| | | **Total** | **2.363,40 €** |

Con dos progenitores en individual, cada uno aplica la mitad (hijo de 10 años: 460 €). Con
70.000 € de trabajo y un hijo, la base (63.555 €) supera 2 × 30.930 = 61.860 € → 0 €.

`md_educativos_uf` (validador): pareja con un solo sueldo de 135.000 € y dos hijos (4
miembros → 123.720 €). El art. 18.2 mira la suma de bases **imponibles** de la UF
(124.427 €), que supera el límite en las dos modalidades → **0 €**. La base liquidable de
la conjunta (121.027 €, tras la reducción de 3.400 €) no cuenta: hasta la corrección de
bases imponibles (2026-09-26) el motor la usaba y daba 1.958,90 €. Con 132.000 € de sueldo
(base imponible 121.618 €) sí aplica (test): hijo de 7 años 900 + 135 + 15 = 1.050 →
927,90; hijo de 2 años 15 % · 9.000 = 1.350 → 1.031 (los idiomas no cuentan en el primer
ciclo) → **1.958,90 €**.

**Pendientes:** acogimiento no remunerado de mayores (1.546,50 €, requiere flag), intereses
de préstamos para estudios de grado/máster/doctorado, adquisición de
vivienda por nacimiento, adopción internacional, autoempleo de jóvenes, inversión en
entidades nuevas / MAB / nuevos contribuyentes del extranjero, donativos, y las de
municipio en riesgo de despoblación.

### DSL — puertas y tipos nuevos (R + JS, validados)
- `fija_por_ascendiente` — importe por ascendiente ≥ `edad_ascendiente_min` (65 por
  defecto) o con discapacidad reconocida.
- `familia_numerosa_categoria: general|especial` — coincidencia **exacta** de categoría
  (a diferencia de `requiere_familia_numerosa`, que en general incluye a la especial).
- `porcentaje_cuota_autonomica` acepta ahora `limite` / `limite_conjunta` (tope €) y
  `sobre_cuota_integra: true` (calcula sobre la cuota íntegra autonómica completa, no
  sobre la ya minorada por otras deducciones).
- *(2026-09-26)* `base_max_por_miembro_uf` — base de la UF ≤ importe × (declarantes +
  descendientes < 18). `requiere_familia_numerosa_reciente` — exige
  `familia_numerosa_reciente` en el hogar (JS: `familiaNumerosaReciente`).
- *(2026-09-26)* Tipo `porcentaje_campos_hijo` — `campos: {campo: porcentaje}` por hijo,
  `limite` por hijo, `limite_si_campo: {campo, limite}` (sube el límite si el hijo tiene
  ese gasto) y `primer_ciclo: {edad_hijo_max, limite, campos}` (hasta esa edad solo cuentan
  esos campos, con su límite). Es familiar: se prorratea entre progenitores en individual.
  La web pide sus campos por hijo (`camposDe()` en `app.js`).

### Familias con dos o más descendientes e ingresos reducidos (art. 14, 2026-11-27)

Art. 14 DL 1/2010 (redacción de la Ley 13/2023, BOE, versión consolidada vigente en 2025) y
Manual Práctico Renta 2025, Parte 2, Comunidad de Madrid: «deducción del 10 por 100 del importe
resultante de minorar la cuota íntegra autonómica en el resto de deducciones autonómicas
aplicables en la Comunidad de Madrid y la parte de deducciones estatales que se apliquen sobre
dicha cuota íntegra autonómica», con dos o más descendientes que generen el mínimo y una suma
de bases imponibles (general + ahorro) ≤ **24.744 €**: las de los contribuyentes con derecho al
mínimo por esos descendientes, «tanto si declaran individual como conjuntamente», y las de los
propios descendientes. Sin límite de importe y fuera del art. 18.

Claves nuevas (R y JS) del tipo `porcentaje_cuota_autonomica`: `sobre_cuota_liquida_autonomica`
(cuota íntegra autonómica − deducciones autonómicas ya calculadas, también las de la 2.ª pasada
que van antes en la lista, como la del art. 13 bis − parte autonómica de las estatales, que
ahora se pasa al cálculo), `descendientes_con_minimo_min` y `base_max_progenitores_descendientes`
(suma de las bases imponibles de cada declarante del hogar y de los descendientes con mínimo; la
del descendiente, la de sus rentas o, si no constan, `rentas_propias`).

Pareja con un sueldo de 22.000 € (cotizaciones 1.397 €) y dos hijos de 6 y 9 años: base imponible
22.000 − 1.397 − 2.000 = 18.603 € ≤ 24.744.

- **Conjunta:** base liquidable 18.603 − 3.400 = 15.203; mínimo autonómico 5.956,65 + 2.575,85 +
  2.897,83 = 11.430,33. Cuota: 13.362,22 · 8,5 % + 1.840,78 · 10,7 % = 1.332,75; menos
  11.430,33 · 8,5 % = 971,58 → cuota íntegra autonómica **361,17**; 10 % = **36,12 €**.
- **Individual (el que trabaja):** mínimo 5.956,65 + (2.575,85 + 2.897,83) / 2 = 8.693,49; cuota
  1.696,55 − 738,95 = 957,61; 10 % = **95,76 €**.
- El cónyuge con 18.000 € (rendimiento neto 16.857, reducción del art. 20 de 3.793,25, base
  11.063,75): suma 29.666,75 > 24.744 → **0 €**, también en la declaración individual del otro.
  Con 10.000 € la reducción del art. 20 deja su base en 63 € → sí se aplica.
- Un hijo con 7.000 € de rentas: 18.603 + 7.000 = 25.603 > 24.744 → **0 €**. Un hijo de 26
  años sin discapacidad no genera el mínimo → un solo descendiente → **0 €**.
- Con un recién nacido, en individual: 10 % de (cuota íntegra autonómica − 360,85 de nacimiento).

`md_dos_descendientes_ingresos` (validador): el mismo hogar con 150 € de donativos (deducción
estatal 120 €, 60 € en la parte autonómica): conjunta, 10 % · (361,17 − 60) = **30,12 €**.

### Intereses de la hipoteca de jóvenes menores de 30 años (art. 12, 2026-11-27)

Art. 12 DL 1/2010 (redacción de la Ley 13/2023) y Manual Práctico Renta 2025, Parte 2, Comunidad
de Madrid: «Los contribuyentes menores de treinta años podrán deducirse el 25 por ciento de los
intereses satisfechos durante el período impositivo por préstamos hipotecarios obtenidos para la
adquisición de su vivienda habitual, con el límite máximo de deducción de 1.031 euros anuales»
(también en conjunta, según el Manual). Si solo uno de los titulares cumple la edad, «será este
contribuyente el único que pueda aplicar la deducción […] por las cantidades que haya satisfecho
correspondientes a su cuota de titularidad». Sin límite de renta. Campo nuevo
`intereses_hipoteca_vivienda_habitual` por declarante; clave nueva `gasto_solo_de_quien_cumple`
(R y JS): solo suma el gasto de quien cumple los requisitos personales. Aproximación: edad a
31-12 (`edad_max: 30`), así que el año en que se cumplen 30 no se aplica, aunque la ley deja
deducir los intereses hasta el mes anterior.

| Caso | Cálculo | Deducción |
|---|---|---|
| 28 años, 2.000 € de intereses | 25 % · 2.000 | **500 €** |
| 28 años, 6.000 € | 1.500 → tope | **1.031 €** |
| 30 años a 31-12 | — | **0 €** |
| 29 años, 120.000 € de sueldo, 3.000 € | sin límite de renta | **750 €** |
| Pareja de 29 y 31 años, 2.400 € cada uno (`md_hipoteca_jovenes`), conjunta o individual | solo la parte del de 29: 25 % · 2.400 | **600 €** |

### Empleada de hogar por convivir con un familiar con discapacidad (art. 11 bis.2.c, 2026-11-27)

Art. 11 bis DL 1/2010 (redacción de la Ley 13/2023) y Manual Práctico Renta 2025, Parte 2: la
deducción de la empleada de hogar (25 %, límite 463,95 €; 40 % y 618,60 € con familia numerosa)
también procede cuando «el contribuyente conviva con un ascendiente, descendiente, colateral por
consanguinidad de segundo grado, o cónyuge que tenga reconocido un grado de discapacidad igual o
superior al 33 por ciento» (letra c). Solo cuentan los ascendientes y descendientes con mínimo y
el cónyuge que convive más de 183 días con rentas ≤ 8.000 € (apdo. 3), y el empleador tiene que
trabajar o cobrar una pensión o una prestación por desempleo (apdo. 4.c). Límite de la UF del
art. 18.2. Claves nuevas (R y JS): `requiere_familiar_discapacidad_conviviente` y
`requiere_actividad_o_prestacion`. Variantes nuevas del `grupo: empleada_hogar_md`. La letra b) y los hermanos se añaden el 1-12-2026 (ver abajo). Cuotas de 1.200 € (tests):

| Hogar | Deducción |
|---|---|
| Soltero con trabajo, madre de 80 años con 33-64 % a cargo | 25 % · 1.200 = **300 €** |
| La madre sin discapacidad, o con 9.000 € de rentas | **0 €** |
| El titular solo con intereses (sin trabajo, pensión ni desempleo) | **0 €** |
| Lo mismo, en desempleo | **300 €** |
| Individual, cónyuge con ≥ 65 % y sin rentas, familia numerosa general | 40 % · 1.200 = **480 €** |
| Cónyuge con 33-64 % y 20.000 € de sueldo | **0 €** |

`md_empleada_familiar_discapacidad` (validador): pensionista de 68 años (pensión de 22.000 €) que
vive con su hijo de 40 años con discapacidad ≥ 65 % sin rentas, 1.600 € de cuotas: 25 % = 400 €.

---

### Catálogo completo de Madrid (2026-12-01)

Las 23 letras del art. 3 DL 1/2010 vigentes en 2025, cotejadas con las 23 páginas del Manual
Práctico Renta 2025 (Parte 2, Comunidad de Madrid) y con el texto consolidado del BOE
(BOCM-m-2010-90068, p=20250627). 31 supuestos, todos `confirmado`; `pendientes` queda vacío.

**Correcciones de lo que ya se calculaba**
- **Límite de la unidad familiar** (arts. 4, 8 y 18.2; también Galicia, libros): en individual se suman
  las bases de los dos cónyuges y las de los hijos menores, «con independencia de que opten o no por
  el régimen de tributación conjunta». Sin matrimonio, el contribuyente y sus hijos menores. Antes se
  miraba solo la base del declarante. Pareja de 33.000 € y 48.000 € con un recién nacido: la base de la
  UF pasa de 61.860 € y no hay deducción por nacimiento (antes, 360,85 €).
- **Parto múltiple** (art. 4): + 721,70 € por cada hijo y solo el primer periodo. Gemelos nacidos en el
  año y un hermano de 2 años: 3 · 721,70 + 2 · 721,70 = 3.608,50 €.
- **Cuidado de ascendientes** (art. 7 bis): solo si el ascendiente da derecho al mínimo.
- **Alquiler** (art. 8): en conjunta solo cuenta el alquiler del firmante menor de 40 años.

| Deducción | Cálculo | Importe |
|---|---|---|
| Adopción internacional (5) | 721,70 · 1,5, entre los dos padres | 541,28 € cada uno |
| Acogimiento familiar (6), 4 menores | 618,60 + 773,25 + 2 · 927,90 | 3.247,65 € |
| Acogimiento de mayores (7), una persona | fija; a medias entre cónyuges en individual | 1.546,50 € |
| Gastos del arrendador (8 bis) | 10 % · 1.200; tope 154,65 | 120 € |
| Viviendas vacías (8 ter), 1,5 viviendas | 1.000 · 1,5 | 1.500 € |
| Donativos (9 y 18.3), base liquidable 28.000 y 9.000 donados | 15 % · mín(9.000; 2.800) | 420 € |
| Subida de tipos (10), exceso de 800 | 25 %; tope 300; incompatible con el art. 12 | 200 € |
| Traslado a municipio de < 2.500 hab. (10 bis) | fija, dos ejercicios | 1.000 € |
| Vivienda en esos municipios (10 ter), 90.000 | 10 % / 10 años; tope 1.546,50 | 900 € |
| Préstamo de estudios (12 bis), 640 de intereses | 100 % | 640 € |
| Vivienda por nacimiento (13), 120.000 | 10 % / 10 años; incompatible con el 10 ter | 1.200 € |
| Empresas nuevas (15), 30.000 | 40 %; tope 9.279 (laborales, cooperativas y universidades: 50 %, tope 12.372 cada una) | 9.279 € |
| Autoempleo (16), 34 años | fija; no se multiplica en conjunta | 1.031 € |
| MAB (17), 60.000 | 20 %; tope 10.310 | 10.310 € |
| Nuevos residentes (17 bis), 10.000 | 20 %, después de todas las demás | 2.000 € |
| **2026:** matrícula de jóvenes que trabajan (12 ter), 600 | 50 %; tope 400; menos de 30 años | 300 € |

**Aproximaciones que quedan:** la edad se mira a 31 de diciembre (art. 12: no se prorratea el año en
que se cumplen 30); empleada de hogar por hijo menor de 3 años: no se prorratea el año en que los
cumple; incompatibilidad de los arts. 10 y 12 por declaración y no por contribuyente en conjunta;
el resto no aplicado del art. 17 bis no se arrastra a otros años. Los requisitos documentales y de
mantenimiento los declara el usuario al indicar el dato.

Validador: `md_uf_individual`, `md_acogimiento_adopcion`, `md_vivienda_donativos`, `md_inversiones`
y `md_dependencia_multiple`.

---

## Deducciones autonómicas — Andalucía (Ley 5/2021)

Codificadas en `tests/testthat/test-ded-andalucia.R`. 13 deducciones (de ~17).
Fuente: Ley 5/2021 de Tributos Cedidos de Andalucía, arts. 10-22 bis, y AEAT
*Manual Práctico Renta 2025, Parte 2 — Deducciones autonómicas / Andalucía*.

| Deducción (art.) | Regla |
|---|---|
| Nacimiento o adopción (11) | **200 €/hijo** nacido o adoptado, o **400 €/hijo** si el municipio de residencia tiene problemas de despoblación (< 3.000 hab., lista anual; sustituye al general, `grupo: nacimiento_an`); parto múltiple: **+200 €/hijo** (no una sola vez) |
| Arrendamiento de vivienda habitual (10) | **15 %**, límite **1.200 €** (**1.500 €** si el contribuyente tiene discapacidad, `grupo: alquiler_an`); ≤ 35 años (también > 65, discapacidad, víctimas); *base ≤ 25.000 / 30.000* |
| Familia numerosa general (14) | **200 €**; *base ≤ 25.000 / 30.000* (art. 14.3) |
| Familia numerosa especial (14) | **+200 €** (400 € en total); *base ≤ 25.000 / 30.000* |
| Familia monoparental (13) | **100 €**; *base ≤ 80.000 / 100.000* |
| Familia monoparental — incremento por ascendiente > 75 (13.2) | **+100 €** por ascendiente que conviva y genere el mínimo por ascendientes **de edad superior a 75 años** (75 cumplidos, criterio de la AEAT; rentas ≤ 8.000 €; la discapacidad no cuenta) |
| Contribuyente con discapacidad ≥ 33 % (16) | **150 €**; *base ≤ 25.000 / 30.000* |
| Gastos educativos de idiomas / informática (15) | **15 %**, límite **150 €/descendiente**; *base ≤ 80.000 / 100.000* |
| Ayuda doméstica (19) | **20 %** de las cuotas al Sistema Especial de Empleados de Hogar, límite **500 €**, sin límite de base. Dos supuestos alternativos (variantes del `grupo: ayuda_domestica`): **a)** hijos con mínimo por descendientes y rendimientos del trabajo o de actividades (con cónyuge o pareja, **los dos**); **b)** titular o cónyuge de **75 años o más** |
| Asistencia a personas con discapacidad (18) | **100 €** por descendiente o ascendiente con el mínimo por discapacidad (*base ≤ 80.000 / 100.000*, prorrateo); **20 %** de la cuota de la empleada de hogar, límite **500 €**, si esa persona necesita ayuda de terceros (sin límite de base; `grupo: ayuda_domestica`) |
| Familias con enfermedad celíaca (22 quater) | **100 €** por persona del núcleo familiar (contribuyente, cónyuge, descendientes y ascendientes con mínimo) con celiaquía diagnosticada; a partes iguales entre los contribuyentes con derecho; sin límite de base. Efectos desde el 1-1-2025 |
| Gastos veterinarios (22 ter) | **30 %** de los gastos veterinarios obligatorios de animales de compañía adquiridos desde 2025 (o perros de asistencia), límite **100 €/contribuyente**; *base ≤ 80.000 / 100.000*. Efectos desde el 1-1-2025 |
| Fomento del ejercicio físico (22 bis) | **15 %** de cuotas de gimnasios/clubes, límite **100 €/contribuyente**, **sin límite de base** (el art. 60 solo regula la justificación). Añadido por la Ley 8/2025 con efectos desde el 1-1-2025 |

### Comprobación numérica (test `an_ascendiente`, validado R↔JS)

Familia monoparental en Andalucía, trabajo 32.000 € (cot. SS 2.032); 1 hijo de 10
años con 1.500 € de clases de idiomas; 1 ascendiente de 80 años a cargo; 900 € de
gimnasio.

- Familia monoparental: **100 €**.
- Incremento por ascendiente > 75: **100 €**.
- Gastos de idiomas: 15 % · 1.500 = 225 → **150 €** (tope por descendiente).
- Deporte: 15 % · 900 = 135 → **100 €** (tope).
- Deducciones autonómicas = 450, idénticas en R y en `irpfsim.js`.

### Cotejo con la fuente (2026-09-26, issue #16)

Texto de la Ley 5/2021 en la redacción vigente en 2025 (consolidación del BOE,
`BOE-A-2021-17915`) y subpáginas del Manual Práctico Renta 2025.

**Incremento por ascendiente (art. 13.2).** Solo cuenta el ascendiente que genera el
mínimo por ascendientes *mayores de 75 años* de la normativa estatal: 1.400 € «por cada
ascendiente de edad superior a 75 años» (AEAT, *Mínimo por ascendientes*), con rentas
≤ 8.000 € y convivencia ≥ 6 meses. Familia monoparental con un hijo de 9 años y 30.000 €
de trabajo (tests en `test-ded-andalucia.R`):

| Ascendiente | ¿Genera el mínimo de > 75? | Incremento |
|---|---|---|
| 80 años, sin rentas | sí | **100 €** |
| 75 años | sí (75 cumplidos: criterio de la AEAT, ver «Edad de 65 y 75 años») | **100 €** |
| 74 años | no | 0 |
| 70 años, discapacidad ≥ 65 % | genera el mínimo por ascendientes, pero no el de > 75 | 0 |
| 80 años, 9.000 € de rentas | no (rentas > 8.000 €) | 0 |
| dos, de 78 y 82 años | sí, los dos | 2 · 100 = **200 €** |

**Ayuda doméstica (art. 19.1).** Cotizaciones de la empleada de hogar de 1.800 €;
20 % · 1.800 = **360 €** (< 500 €):

| Hogar | Supuesto | Deducción |
|---|---|---|
| Matrimonio, un hijo de 4 años, solo trabaja uno (conjunta) | a) no: tienen que trabajar los dos | 0 |
| Matrimonio, un hijo de 4 años, trabajan los dos (conjunta) | a) sí | **360 €** |
| Titular de 76 años sin hijos, solo intereses | b) sí | **360 €** |
| Titular de 76 años con trabajo y un hijo de 16 (monoparental) | a) y b): variantes excluyentes | **360 €** (una sola vez) |

**Ejercicio físico (art. 22 bis).** Sin límite de base: con 150.000 € de trabajo y 400 €
de gimnasio, 15 % · 400 = **60 €**.

**Familia numerosa (art. 14.3), corrección fuera de la lista del #16.** La ley exige
que la suma de bases no pase de 25.000 € (individual) o 30.000 € (conjunta); el YAML
no tenía esa puerta. Matrimonio en conjunta con tres hijos y un solo sueldo:

- 28.000 € de trabajo: 28.000 − 1.778 (SS) − 2.000 (otros gastos) − 3.400 (reducción
  por conjunta) = 20.822 € ≤ 30.000 → **200 €**.
- 45.000 € de trabajo: base 36.742 € > 30.000 → **0 €** (antes el motor daba 200 €).

**Pendientes:** cónyuge/pareja con discapacidad ≥ 65 % (requiere flag), inversión en vivienda protegida joven, adopción
internacional, inversión en sociedades, defensa jurídica laboral, donativos
ecológicos.

### Cotejo con la fuente (2026-09-28, issue #26)

Dos entradas que no estaban marcadas como `provisional` (por eso quedaron fuera de la
PR del #16), cotejadas con el art. 11 y el art. 10.2 de la Ley 5/2021 y con el Manual
Práctico Renta 2025, Parte 2, Andalucía.

**Nacimiento o adopción (art. 11).** «400 euros por cada hijo nacido, adoptado o por
cada menor en régimen de acogimiento... si el contribuyente reside en un municipio con
problemas de despoblación» (menos de 3.000 hab., resolución anual de la Dirección
General de Tributos). Es una cuantía alternativa a los 200 €, no una suma: se modela
con una segunda entrada, `nacimiento_adopcion_despoblacion` (importe 400,
`requiere_zona_despoblada: true`), en el mismo `grupo: nacimiento_an` que la general (se
aplica la mayor). El incremento por parto, adopción o acogimiento múltiple —«la cuantía
correspondiente de la deducción se incrementará en 200 euros por cada hijo»— es **por
cada hijo** del parto múltiple, no una sola vez por el hogar: clave nueva
`multiple_por_hijo: true` en el tipo `fija_por_hijo_nacido` (R y JS). Antes el motor
sumaba el incremento una sola vez y no tenía la variante de 400 €.

| Caso | Cálculo | Resultado |
|---|---|---|
| 1 recién nacido, municipio normal | 200 € | 200 € |
| 1 recién nacido, municipio despoblado | 400 € (sustituye, no suma, al general) | 400 € |
| Gemelos, municipio normal | (200 + 200) × 2 | **800 €** |
| Trillizos, municipio despoblado (`an_nacimiento_multiple_despobl`) | (400 + 200) × 3 | **1.800 €** |

🟡 Sigue sin modelarse la incompatibilidad «en todo caso» con la deducción «Para familia
numerosa» (art. 11): un hogar que en el mismo año tiene un recién nacido y ya es familia
numerosa podría acumular las dos deducciones en el motor, cuando la ley exige elegir una.

**Alquiler de vivienda habitual, discapacidad (art. 10.2).** «1.500 euros anuales, en el
caso de que el contribuyente tenga la consideración de persona con discapacidad» (en
vez de 1.200 €). Nueva entrada `arrendamiento_vivienda_habitual_discapacidad` (límite
1.500, `requiere_discapacidad_contribuyente: true`), en el `grupo: alquiler_an` con la
general. Test `an_alquiler_discapacidad`: 30 años, discapacidad 33-64 %, 28.000 € de
trabajo (base 24.222 € ≤ 25.000), 12.000 € de alquiler: 15 % · 12.000 = 1.800 → topado a
**1.500 €** (con el tope antiguo de 1.200 € la cuota líquida final habría sido distinta,
porque a esta base la deducción no absorbe toda la cuota autonómica).

### Asistencia a personas con discapacidad (art. 18, 2026-11-27)

Art. 18 Ley 5/2021 (BOE, versión consolidada vigente en 2025) y Manual Práctico Renta 2025,
Parte 2, Andalucía, «Por asistencia a personas con discapacidad».

- **Apdo. 1:** «100 euros por persona con discapacidad» a quien tenga derecho al mínimo por
  discapacidad de descendientes o ascendientes; suma de bases imponibles ≤ 80.000 € (individual)
  o 100.000 € (conjunta); prorrateo de la norma estatal (apdo. 2). Tipo nuevo
  `fija_por_familiar_discapacidad`: cuenta los descendientes y ascendientes con discapacidad que
  generan el mínimo por descendientes o por ascendientes (rentas ≤ 8.000 €; ascendiente con
  convivencia ≥ 6 meses). Es familiar: en individual con dos progenitores, la mitad.
- **Apdo. 3:** 20 % de la cuota fija de la empleada de hogar, límite **500 €** por contribuyente,
  si la persona con discapacidad necesita ayuda de terceros y genera el mínimo por gastos de
  asistencia. Clave nueva `requiere_familiar_gastos_asistencia` (familiar con el mínimo por
  discapacidad y ayuda de terceros, movilidad reducida o grado ≥ 65 %). Sin límite de renta (el
  Manual pone el de 80.000 / 100.000 € solo en el supuesto general). Incompatible con la ayuda
  doméstica por la misma empleada (art. 19.3): `grupo: ayuda_domestica`.

| Hogar (tests) | Cálculo | Deducción |
|---|---|---|
| Monoparental, 30.000 €; hijo con 33-64 % y ascendiente de 80 con ≥ 65 % | 2 × 100 | **200 €** |
| Igual, el ascendiente con 9.000 € de rentas (no da el mínimo) | 1 × 100 | **100 €** |
| Pareja en individual, hijo con ≥ 65 % | 100 / 2 | **50 €** cada uno |
| Monoparental, 95.000 € (base 88.100 € > 80.000) | — | **0 €** |
| Matrimonio en conjunta, solo trabaja uno, hijo con ≥ 65 %, 1.800 € de cuotas | 20 % · 1.800 (la ayuda doméstica no: no trabajan los dos) | **360 €** |
| Igual, hijo con 33-64 % sin ayuda de terceros | no genera el mínimo por gastos de asistencia | **0 €** |
| Monoparental, 150.000 €, hijo con ≥ 65 %, 3.000 € de cuotas | 20 % · 3.000 = 600 → 500; la ayuda doméstica da lo mismo y no se suma | **500 €** |

`an_asistencia_discapacidad` (validador): matrimonio en el que solo trabaja uno (36.000 €, sale
mejor la conjunta), hijo de 8 años con ≥ 65 % y ascendiente de 79 con 33-64 %, 1.500 € de cuotas:
apdo. 1, 2 × 100 = **200 €**; apdo. 3, 20 % · 1.500 = **300 €**.

### Familias con enfermedad celíaca (art. 22 quater, 2026-11-27)

Art. 22 quater Ley 5/2021 (añadido por la DF 9.ª.5 de la Ley 8/2025, con efectos desde el
1-1-2025 según su DF 18.ª.b; BOE-A-2026-945) y Manual Práctico Renta 2025, Parte 2, Andalucía:
«100 euros por cada persona integrante de su núcleo familiar que tenga enfermedad celíaca
diagnosticada»; núcleo familiar = el contribuyente, su cónyuge o pareja inscrita y quienes le dan
derecho al mínimo por descendientes o ascendientes; «Cuando dos o más contribuyentes tengan derecho
[…] por razón de una misma persona, su importe se distribuirá por partes iguales». Sin límite de
renta. Tipo nuevo `fija_por_persona_flag` (`flag: enfermedad_celiaca`, campo por persona, R y JS):
cuenta los declarantes con el flag y los descendientes y ascendientes con mínimo que lo tienen. Es
familiar: en individual con dos declarantes, cada uno la mitad (los dos tienen a cada persona en
su núcleo). La web pregunta la casilla a cada persona solo en Andalucía.

| Hogar (tests) | Cálculo | Deducción |
|---|---|---|
| Monoparental celíaco, hijo celíaco, otro hijo no, ascendiente celíaco de 70 años | 3 × 100 | **300 €** |
| Hijo celíaco de 27 años sin discapacidad y ascendiente con 9.000 € de rentas | no dan el mínimo | **0 €** |
| Pareja: cónyuge e hijo celíacos, conjunta | 2 × 100 | **200 €** |
| Lo mismo en individual | 200 / 2 | **100 €** cada uno |
| Soltero celíaco con 150.000 € | sin límite de renta | **100 €** |

`an_celiaquia` (validador): pareja con 31.000 y 26.000 € (sale mejor la individual), cónyuge e
hijo de 4 años celíacos, ascendiente celíaco de 82 años con 9.000 € de rentas: 2 × 100 / 2 =
**100 €** en cada declaración.

### Gastos veterinarios (art. 22 ter, 2026-11-27)

Art. 22 ter Ley 5/2021 (añadido por la DF 9.ª.4 de la Ley 8/2025, efectos desde el 1-1-2025) y
Manual Práctico Renta 2025, Parte 2, Andalucía: «30% de las cantidades satisfechas en el periodo
impositivo en concepto de gastos veterinarios derivados de la adquisición de animales de compañía
o de la tenencia de perros de asistencia»; «importe máximo de la deducción será de 100 euros
anuales por contribuyente»; suma de bases imponibles ≤ 80.000 € (individual) / 100.000 €
(conjunta). Solo cuentan vacunaciones, desparasitación y tratamientos obligatorios y la
esterilización preceptiva, pagados desde el 1-1-2025, el año siguiente a la adquisición (tres si
es adopción; toda la tenencia si es perro de asistencia), con factura, y solo por animales
adquiridos desde 2025 (salvo perros de asistencia). Campo nuevo `gastos_veterinarios` por
declarante (el gasto que ya cumple todo eso); tipo `porcentaje_campo`.

| Caso | Cálculo | Deducción |
|---|---|---|
| Soltero, 30.000 €, 250 € de veterinario | 30 % · 250 | **75 €** |
| Lo mismo con 600 € | 30 % · 600 = 180 → tope | **100 €** |
| 90.000 € de trabajo (`an_veterinarios_renta_alta`): base 90.000 − 5.715 − 2.000 = 82.285 > 80.000 | — | **0 €** |
| Pareja en individual, 500 € y 200 € | 100 (tope) + 30 % · 200 = 60 | **160 €** entre los dos |

`an_veterinarios_pareja` (validador): 450 € y 180 € → 100 + 54 €.

---

## Deducciones autonómicas — Comunitat Valenciana (Ley 13/1997)

Codificadas en `tests/testthat/test-ded-valenciana.R` y `test-ded-cv-ga.R`.
13 deducciones (de ~40), contando las variantes del alquiler. Fuente: Ley 13/1997
de la CV, art. 4.Uno, Cuatro y Cinco (redacción de la Ley 5/2025, DOGV 31-05-2025),
y AEAT *Manual Práctico Renta 2025, Parte 2 — Deducciones autonómicas / Comunitat Valenciana*.

> **Reducción lineal (taper) de base — modelada desde 2026-09-25.** El importe (o,
> en las deducciones porcentuales, el **límite máximo**) es íntegro si la base
> liquidable general + ahorro es **< 27.000 €** (44.000 € conjunta); entre 27.000 y
> 30.000 € (44.000–47.000) se multiplica por `1 − (base − 27.000) / 3.000`.
> Familia numerosa especial: tramo 31.000–35.000 (54.000–58.000), divisor 4.000.
> DSL: `taper_individual: [desde, hasta]`, `taper_conjunta: [desde, hasta]`.

| Deducción (art. 4.Uno.·) | Regla |
|---|---|
| Nacimiento o adopción (a) | **600 / 750 / 900 €** por orden del hijo (1º/2º/3º+), en el año del nacimiento y los **dos siguientes**; prorrateo entre progenitores; taper 27–30 k / 44–47 k. *(Hasta 2024: 300 € solo el año del nacimiento.)* |
| Familia numerosa general (d) | **330 €**; taper 27–30 k / 44–47 k; prorrateo |
| Familia numerosa especial (d) | **660 €**; taper **31–35 k / 54–58 k**; prorrateo |
| Familia monoparental (d) | **330 €** con el título de familia monoparental de la Generalitat de categoría general; **660 €** con el de categoría especial (límites 35.000 / 58.000, taper 31–35 k / 54–58 k). Exige el título (Decreto 19/2018; `titulo_monoparental`, que la web pregunta). Es la misma deducción que la de familia numerosa: las cuatro variantes forman el `grupo: fn_monoparental_vc` |
| Custodia en guarderías < 3 años (e) | **15 %**, límite **297 €/hijo** (el límite se reduce en la franja de taper); exige que **todos los progenitores convivientes trabajen** (`requiere_progenitores_trabajan`); prorrateo |
| Contribuyente con discapacidad ≥ 33 % y ≥ 65 años (g) | **197 €**; taper |
| Ascendientes > 75 (o > 65 con discapacidad ≥ 65 %) (h) | **197 €/ascendiente** de 75 años o más (criterio de la AEAT), o de 65 o más con discapacidad ≥ 65 %, con convivencia ≥ 6 meses y rentas ≤ 8.000 €; taper; prorrateo |
| Arrendamiento de vivienda habitual (n) | variantes **excluyentes** (`grupo: arrendamiento_vc`, se aplica la mayor): **20 %/800 €** general · **25 %/950 €** si ≤ 35 años **o** discapacidad ≥ 65 % · **30 %/1.100 €** si ambas; límites reducidos por el taper |
| Material escolar (v) | **110 €/hijo** de 6 a 16 años (primaria, ESO o educación especial) **solo si el contribuyente u otro progenitor conviviente está en desempleo** e inscrito como demandante (`requiere_desempleo`), **prorrateado por el tiempo en desempleo** (suma de los meses de los dos, con el límite del año: `prorratea_desempleo`, `meses_desempleo`); prorrateo; taper |
| Abonos culturales (x) | **21 %**, base máxima **165 €**; rentas < 50.000 € |
| Contribuyentes con dos o más descendientes (t) | **10 % de la cuota íntegra autonómica**; sobre la cuota íntegra autonómica menos las deducciones autonómicas y la parte autonómica de las estatales; suma de bases imponibles (progenitores con derecho al mínimo y descendientes con mínimo) ≤ **30.000 €** (`base_max_progenitores_descendientes`) |
| Residencia en municipio en riesgo de despoblamiento (aa) | **330 €**, más **132 / 198 / 264 €** según los descendientes con mínimo, sin contar los que dan derecho a la deducción por nacimiento (`descendientes_sin_deduccion: nacimiento_adopcion`); el incremento se prorratea entre progenitores |

> **Corrección 2026-09-25.** La versión anterior aplicaba el material escolar a
> cualquier familia (en realidad exige desempleo) y el nacimiento a 300 € solo el año
> del nacimiento (la Ley 5/2025 lo sube a 600/750/900 € y lo extiende a tres
> ejercicios). Ambas sobreestimaban/infraestimaban la cuota de forma material.

### Comprobación numérica — taper (test `CV: taper lineal`)

Monoparental, trabajo 32.000 €, cotizaciones 1.500 € → rendimiento neto
32.000 − 1.500 − 2.000 = **28.500 €** (sin reducción del art. 20). Factor
`1 − (28.500 − 27.000)/3.000 = 0,5` → familia monoparental (con título general) 330 × 0,5 = **165 €**.
Con 5.000 € de alquiler y 30 años: variante joven `min(25 % · 5.000, 950 × 0,5)` = **475 €**
(la general daría `min(1.000, 400)` = 400 → se aplica la joven).

### Comprobación numérica (caso `vc_familia2`, validado R↔JS)

Familia monoparental en la CV, trabajo 27.000 € (cot. SS 1.714); 1 hijo de 1 año con
3.000 € de guardería; 1 ascendiente de 80 años; 400 € en abonos culturales.
Base liquidable 21.136 € (< 27.000, sin taper).

- Nacimiento (1er hijo, dentro de la ventana de 3 ejercicios): **600 €**.
- Familia monoparental: **0 €**: el hogar no tiene el título de la Generalitat (hasta el
  cotejo de 2026-09-26 se daban 330 € a toda familia monoparental).
- Custodia en guardería: 15 % · 3.000 = 450 → **297 €** (tope).
- Ascendiente > 75: **197 €**.
- Abonos culturales: 21 % · min(400, 165) = **34,65 €**.
- Deducciones autonómicas = **1.128,65 €**, que absorben la cuota íntegra autonómica
  (780,72 € en conjunta); cuota líquida = cuota estatal = 968,40 €, idéntica en R y en
  `irpfsim.js`.

### Cotejo con la fuente (2026-09-26, issue #16)

Art. 4 de la Ley 13/1997 en la redacción vigente a 31-12-2025 (consolidación del BOE,
`BOE-A-1998-8202`: Ley 5/2025 y Decreto-ley 14/2025) y subpáginas del Manual Práctico
Renta 2025.

| Caso | Cálculo | Resultado |
|---|---|---|
| `vc_asc_disc`: ascendiente de 70 años con discapacidad ≥ 65 % y 4.000 € de rentas; otro de 81 con 9.000 € | solo cuenta el primero (el segundo supera 8.000 €) | 197 € (cuota líquida 502,35 + 223,95 − 197 = **529,30 €**) |
| Test: ascendiente de 74 años sin discapacidad / de 64 con 65 % / de 70 con 33-64 % | no llega a 75 / no llega a 65 / grado < 65 % | 0 € |
| Test: ascendiente de 75 años / de 65 con 65 % | 75 y 65 cumplidos (criterio de la AEAT) | 197 € |
| `vc_mono_especial`: monoparental con título especial, 30.400 € de trabajo, 2 hijos (8 y 13), 6 meses en desempleo; conjunta, base 24.320 € | 660 + 2 · 110 · 6/12 = 770; dos o más descendientes 10 % · (1.573,65 − 770) = 80,37 | **850,37 €** (cuota líquida 2.442,28 €) |
| Test: pareja en conjunta, 8 + 7 meses en desempleo, un hijo de 10 | min(12, 15)/12 = 1 | 110 € |
| `vc_despobl_nacimiento`: monoparental en zona de despoblamiento, 36.000 € de trabajo, hijos de 6 y 1 años; conjunta | nacimiento (2.º hijo) 750; 330; incremento solo por el hijo de 6 → 132; dos o más descendientes 78,72 | **1.290,72 €** (cuota líquida 2.923,08 €) |
| Test: el mismo hogar con base > 30.000 € en individual | sin deducción por nacimiento → cuentan los dos hijos | incremento **198 €** |

Casos R↔JS adicionales: `vc_taper` (taper + grupo de alquiler + desempleo + nacimiento
de 2º hijo) y `vc_guarderia_2prog` (guardería con dos progenitores que trabajan, prorrateo).

**Pendientes:** nacimiento/adopción múltiple y con discapacidad, acogimiento,
conciliación trabajo/vida familiar (reformada por la Ley 5/2025), contratación
indefinida de empleada de hogar, primera adquisición de vivienda (≤ 35 / discapacidad),
autoconsumo renovable, obras de mejora, donativos (ecológicos, patrimonio, lengua),
financiación de vivienda, gastos de salud, deporte, formación musical, y la de
municipio en riesgo de despoblamiento.

---

### C. Valenciana: cotejo de las provisionales (2026-12-08)

Fuentes: Ley 13/1997 consolidada (BOE-A-1998-8202, texto de 29-12-2025), Decreto-ley 1/2026
(DOGV-r-2026-90037) y Manual Práctico Renta 2025, Parte 2, Comunitat Valenciana.

- **Gastos de salud (4.Uno.ac).** Límites de renta 60.000 / 78.000 € (reducción lineal desde 54.000 /
  72.000 €, dividiendo por 6.000) según el DL 1/2026, con efectos desde 2025. «El límite de deducción se
  establecerá por contribuyente»: en conjunta se multiplica por el número de declarantes. Enfermedades
  raras: hasta 100 € (150 € si familia numerosa o monoparental). Ejemplos (`vc_salud_*`, `test-ded-cv-ga.R`):
  - Monoparental, 500 € en enfermedades raras y 1.000 € en bucodental: raras min(500; 150) = **150 €**;
    bucodental min(30 % × 1.000 = 300; 150) = **150 €**.
  - Pareja en conjunta, 1.000 € en bucodental y 400 € en lentes: bucodental min(300; 2 × 150) = **300 €**;
    lentes min(120; 2 × 100) = **120 €** (en individual, 150 € y 100 € para el declarante).
  - Un declarante con base liquidable 58.000 € y 1.000 € en bucodental: límite 150 × (1 − (58.000 − 54.000) / 6.000) = **50 €**.
- **Dos o más descendientes (4.Uno.t)** (verificada; queda `provisional` solo para no añadir una ficha SEO nueva al sitemap). 10 % de la cuota íntegra autonómica menos las demás deducciones
  autonómicas y la parte autonómica de las estatales, si la suma de las bases imponibles de los
  progenitores con derecho al mínimo y de los descendientes con mínimo es ≤ 30.000 €. Dos progenitores con
  20.000 € cada uno (bases de 16.730 € cada una: 20.000 − 1.270 − 2.000, suma 33.460 €): **no aplica** aunque cada base sea
  inferior a 30.000 € (`vc_dos_desc_2prog`).
- **Primera vivienda hasta 35 años (k) y vivienda de personas con discapacidad (l).** 5 % de lo pagado sin
  intereses, sin base propia: 5 % × 10.000 = **500 €**, con los límites de renta del apartado Cuatro (30.000 /
  47.000 €, reducción lineal desde 27.000 / 44.000 €). A los 36 años no aplica la (k). La (l) cubre el grado
  ≥ 65 % y, desde el Decreto-ley 14/2025, la discapacidad intelectual o mental permanente ≥ 33 %
  (circunstancia `discapacidad_intelectual_mental`; sin ella, un 33-64 % no da derecho). Casos `vc_vivienda_35`
  y `vc_vivienda_disc_mental`.
- **Sigue provisional: inversión en entidades nuevas (4.Uno.z).** El 30 % y el límite de 6.600 € coinciden
  con el BOE, pero faltan el incremento del 15 % hasta 15.000 € (pymes innovadoras, municipios en
  despoblamiento, empresas emergentes) y el arrastre a los tres años siguientes (z.3).

### C. Valenciana: deporte y actividades saludables (art. 4.Uno.ad), 2026-11-24)

Art. 4.Uno.ad) Ley 13/1997 en la redacción del art. 3 del DL 1/2026 (DOGV-r-2026-90037), con
efectos para los devengos desde el 1-1-2025: 30 % de los gastos (gimnasios, clubes,
federaciones, equipamiento del deporte federado, entrenadores, fisioterapeutas…), con un
límite de **150 €** por contribuyente; **50 %** si el declarante es mayor de 65 años o tiene
discapacidad ≥ 33 %, y **100 %** si es mayor de 75 o tiene discapacidad ≥ 65 % (el límite sigue
en 150 €). Requisito: base liquidable general + ahorro ≤ **60.000 €** (individual) o
**78.000 €** (conjunta); entre 54.000 y 60.000 € (72.000-78.000 en conjunta) el límite se
multiplica por 1 − (base − 54.000) / 6.000. Variantes en `grupo: deporte_vc` (se aplica la
mayor). `provisional`: en conjunta el motor aplica un solo límite.

Soltero, trabajo con cotizaciones del 6,35 % (base liquidable de 26.095 € con 30.000 €):

| Caso | Cálculo | Deducción |
|---|---|---|
| 40 años, 400 € (`vc_deporte`) | 30 % · 400 | **120 €** |
| 64 años, 400 € | 30 % | **120 €** |
| 65 años, 400 € | 65 cumplidos (criterio de la AEAT): 50 % · 400 = 200 → tope | **150 €** |
| 80 años, 100 € (`vc_deporte_80`) | 100 % · 100 | **100 €** |
| 40 años, discapacidad 33-64 %, 120 € | 50 % · 120 | **60 €** |
| 40 años, discapacidad ≥ 65 %, 120 € | 100 % · 120 | **120 €** |
| 63.000 € de trabajo, 400 € (`vc_deporte_taper`) | base 56.999,50: límite 150 · (1 − 2.999,50 / 6.000) = 75,01; 30 % · 400 = 120 | **75,01 €** |
| 70.000 € de trabajo | base 63.555 > 60.000 | **0 €** |

## Deducciones autonómicas — Castilla-La Mancha (Ley 8/2013)

Codificadas en `tests/testthat/test-ded-clm.R`. 9 deducciones (de ~30).
Fuente: Ley 8/2013 de Castilla-La Mancha, de Medidas Tributarias, arts. 1-13, y AEAT
*Manual Práctico Renta 2025, Parte 2 — Deducciones autonómicas / Castilla-La Mancha*.
Límite general de base: **27.000 € individual / 36.000 € conjunta** (art. 13).

| Deducción (art.) | Regla |
|---|---|
| Nacimiento o adopción (1) | **100 €** base por hijo nacido (🟡 100 / 500 / 900 € según sea parto de 1, 2 o 3+ — solo se modela el importe base) |
| Familia numerosa general (2) | **200 €** |
| Familia numerosa especial (2) | **+200 €** (400 € total) |
| Familia monoparental (2 bis) | **200 €** |
| Gastos de guardería < 3 años (3 bis) | **30 %**, límite **500 €/hijo** |
| Discapacidad del contribuyente ≥ 65 % (4) | **300 €** |
| Contribuyente > 75 años (6.1) | **150 €** (🟡 no se modela la exclusión por residir > 30 días en centro residencial) |
| Cuidado de ascendiente > 75 años (6.2) | **150 €/ascendiente** con mínimo por ascendientes |
| Arrendamiento de vivienda habitual < 36 años (9) | **15 %**, límite **500 €** |

### Comprobación numérica (test `cm_mayores`, validado R↔JS)

Contribuyente de 78 años en CLM, pensión 17.000 €, con un ascendiente de 90 años a cargo.

- Contribuyente > 75: **150 €**.
- Cuidado de ascendiente > 75: **150 €**.
- Deducciones autonómicas = 300, idénticas en R y en `irpfsim.js`.

**Pendientes:** libros de texto / idiomas (tabla de tramos de base), discapacidad de
ascendientes o descendientes, acogimientos, los cuatro arrendamientos por colectivo
(familia numerosa, monoparental, discapacidad, dación en pago), intereses de primera
vivienda ≤ 40, inversión/donativos, y toda la batería de zona rural (residencia,
adquisición, traslado) condicionada a municipio.

---

> **Nota de implementación:** al añadir `limite_pct_cuota_autonomica` se descubrió
> que el acceso `d$limite` (partial matching de `$` en R) resolvía silenciosamente a
> `d$limite_pct_cuota_autonomica`. Corregido usando `[[` con coincidencia exacta en
> todo el motor de deducciones + `options(warnPartialMatchDollar = TRUE)`.

---

## Puertas de renta: bases imponibles y mínimo autonómico (corrección 2026-09-26, #16 y #22)

Codificado en `test-ded-andalucia.R`, `test-ded-cv-ga.R` y `test-ded-cataluna.R`; casos
R↔JS `an_bases_plan`, `ga_minimo_aut` y `ct_alquiler_bi`.

**Error corregido.** Las puertas de renta de las deducciones autonómicas usaban siempre la
suma de las bases **liquidables** (general + ahorro), y `base_gate: menos_minimo` restaba
el mínimo personal y familiar **estatal**. Pero muchas leyes autonómicas miran la suma de
las bases **imponibles** (casillas 0435 + 0460), que es anterior a las reducciones por
planes de pensiones y por tributación conjunta. Y el Manual de Renta 2025 resta el mínimo
del gravamen **autonómico** (casilla 0520) en todas las deducciones de «base menos
mínimo»: Galicia, Castilla y León y Cataluña. Con planes de pensiones, en conjunta o con
mínimo autonómico propio, el motor aplicaba deducciones a quien no tenía derecho, o al
revés.

**Regla ahora (R y JS):**

| Clave | Base de la puerta y del taper |
|---|---|
| (por defecto) | base liquidable general + del ahorro |
| `suma_bases: imponibles` | base imponible general + del ahorro (0435 + 0460) |
| `base_gate: menos_minimo` | base imponible − mínimo del gravamen autonómico (0520) |

Marcadas con `suma_bases: imponibles`: todas las de Andalucía y Castilla-La Mancha con
límite de renta; todas las de Madrid con límite de renta, tanto las del art. 18.1
(alquiler, nacimiento) como las del límite de la UF por miembro del art. 18.2 (familia
numerosa, empleada de hogar, gastos educativos: `base_max_por_miembro_uf` usa también la
base imponible); y dos o más descendientes de la C. Valenciana. El resto de la C.
Valenciana usa bases liquidables (casillas 0500 + 0510), que es el valor por defecto.

**Comprobación numérica.**

- Andalucía (`an_bases_plan`): 30 años, 30.000 € de trabajo (cot. 1.905) → base imponible
  26.095 €; con 1.500 € al plan de pensiones, la liquidable queda en 24.595 €. El alquiler
  (art. 10) exige base imponible ≤ 25.000 → **no aplica** (antes: 15 % · 6.000 = 900 €).
  Con 24.000 € de trabajo (base imponible 20.476 €) sí: **900 €**.
- Galicia (`ga_minimo_aut`, test en individual): monoparental con un recién nacido, base
  imponible 32.800 €. Con el mínimo estatal (5.550 + 2.400 + 2.800 = 10.750) quedaría
  22.050 € (> 22.000 → 300 €). Con el autonómico gallego (5.789 + 2.503 + 2.920 = 11.212)
  queda 21.588 € (≤ 22.000) → **360 €** (primer hijo, tramo de renta baja).
- Cataluña (`ct_alquiler_bi`): 30 años, 41.164 € de trabajo (cot. 2.614) → base imponible
  36.550 €; − 5.550 = 31.000 > 30.000 → el alquiler del art. 612-3 **no aplica**, aunque
  con 1.500 € al plan de pensiones la base liquidable menos el mínimo quede en 29.500 €.

**Pendiente:** en tributación individual de una pareja, las puertas «de la unidad familiar»
(`base_max_unidad_familiar`, y la del art. 4.Uno.t de la C. Valenciana) solo ven la base
del declarante liquidado, no la suma de los dos.

---

## Tributación individual de una pareja: ámbito de cada declarante (corrección 2026-09-25)

Codificado en `tests/testthat/test-ambito-individual.R`; casos R↔JS `md_pareja_indiv` y
`pv_pareja_indiv`.

**Error corregido.** En tributación individual con dos declarantes, cada liquidación
sumaba los gastos de **todo** el hogar (p. ej. el alquiler pagado por uno lo deducían
los dos), evaluaba la edad y la discapacidad del **primer** declarante en ambas, y las
deducciones estatales por maternidad y familia numerosa se aplicaban **dos veces**. Lo
mismo en las deducciones forales vascas de alquiler, compra de vivienda, discapacidad y
edad. Sobreestimaba las deducciones de muchas parejas biperceptoras.

**Regla ahora (R y JS):**

| Elemento | Individual (2 declarantes) | Conjunta |
|---|---|---|
| Gastos propios (`porcentaje_campo`: alquiler, cuotas SS, abonos…) | solo los del declarante liquidado | los de la unidad familiar |
| Gastos anotados en hijos / ascendientes | repartidos a partes iguales | íntegros |
| Requisitos personales (edad, discapacidad) | los del declarante liquidado | basta con que los cumpla uno |
| Deducciones familiares autonómicas (hijos, nacimiento, FN, ascendientes…) | **mitad a cada progenitor por defecto**; `prorratea_progenitores: false` lo impide (Cataluña, art. 612-1: 150 € a cada uno) | íntegras |
| Maternidad (art. 81 LIRPF) | una sola vez (primer progenitor con actividad) | una vez |
| Familia numerosa y discapacidad a cargo (art. 81 bis) | mitad a cada uno (art. 81 bis.3) | íntegras |
| Foral PV: alquiler, compra, discapacidad propia, edad | solo del declarante liquidado | de ambos |

### Comprobación numérica

Pareja en Madrid; `d1` de 30 años paga 9.000 € de alquiler; `d2` de 45 años no paga.
- `d1`: 30 % · 9.000 = 2.700 → tope **1.237,20 €**. `d2`: **0 €** (antes también 1.237,20).
- Hijo de 1 año, ambos trabajan: maternidad **1.200 €** en total (antes 2.400).
- Familia numerosa general con 3 hijos: **600 € + 600 €** (antes 1.200 + 1.200).
- Castilla y León, primer hijo nacido: 1.010 € → **505 € a cada progenitor**.
- Cataluña, nacimiento: **150 € a cada progenitor** (sin reparto).
- Gipuzkoa: alquiler de 6.000 € pagado por `d1` → 20 % = **1.200 €** solo en `d1`.

---

## Navarra — alquiler, emancipación y pensiones de jubilación (2026-09-25)

Codificado en `tests/testthat/test-navarra-deducciones.R`; casos R↔JS `nc_emancipacion`,
`nc_alquiler`, `nc_pension`, `nc_pareja_edades`. Fuente primaria: texto de las Leyes
Forales publicado en el BOE — LF 22/2023 (BOE-A-2024-1694), art. primero.Nueve (art. 62.2)
y .Quince (art. 68 quinquies); LF 20/2024 (BOE-A-2025-719), art. primero.Trece (art. 68).

| Deducción | Regla | Dónde |
|---|---|---|
| Alquiler de vivienda habitual (62.2) | **15 %**, máx. **1.500 €**; **20 %**, máx. **1.600 €** si < 30 años o unidad monoparental; rentas ≤ **30.000 €** y alquiler > **10 %** de las rentas | cuota |
| Arrendamiento para emancipación (68 quinquies.A) | 23–35 años: **50 %** del alquiler, máx. **280 €/mes**; rentas ≤ **22.000 €** (33.000 € en unidad familiar). Incompatible con la anterior: se aplica la más favorable | cuota diferencial (reembolsable) |
| Pensión de jubilación contributiva (68.B) | diferencia hasta **14.490 €**; si rentas + pensión + deducción superan **21.619,59 €** (28.980 € en unidad familiar), el exceso la reduce | cuota diferencial (reembolsable) |

Aproximaciones (🟡): "rentas" = base imponible del ámbito; en 68.B no se distingue la
pensión con complemento a mínimos (68.B.1); en 68 quinquies no se modelan los requisitos
de contrato, titularidad ni duración.

### Comprobación numérica

- 40 años, salario 25.000 €, SS 1.587 € → rentas 23.413 € (en Navarra la reducción del
  trabajo va en cuota); alquiler 6.000 € > 2.341 € → **15 % · 6.000 = 900 €**.
- 28 años, salario 20.000 €, SS 1.270 € → rentas 18.730 € ≤ 22.000; alquiler 7.200 € →
  emancipación 50 % = 3.600 → tope **3.360 €** (supera los 1.440 € del 62.2, que no se aplica).
- Pensión 12.000 € → **14.490 − 12.000 = 2.490 €**. Con 13.000 € de pensión y 8.000 € de
  intereses: 21.000 + 1.490 − 21.619,59 = 870,41 de exceso → **619,59 €**.
- Pareja en individual, 40 y 70 años: el mínimo personal de quien tiene 70 lleva el
  incremento de **264 €** (antes se usaba la edad del primer declarante en ambos).

---

## Deducciones condicionadas al municipio de residencia (2026-09-25)

Codificado en `tests/testthat/test-ded-municipio.R`; casos R↔JS `cl_rural`, `cm_rural`,
`vc_despoblamiento`, `ga_rural`, `cb_rural`. Fuente: AEAT *Manual Práctico Renta 2025,
Parte 2*, subpágina de cada deducción.

El hogar lleva dos datos nuevos: `municipio_habitantes` (población del municipio) y
`zona_despoblada` (el municipio figura en la lista oficial de la comunidad: asentamientos
"Rango X" en Aragón, concejos del Decreto 83/2025 en Asturias, Orden PRE/1/2025 en
Cantabria, zonas de la Ley 2/2021 en CLM, anexo de pequeños municipios en La Rioja,
beneficiarios del Fondo de Cooperación Municipal en la C. Valenciana). El motor no
lleva las listas de municipios: la persona indica si el suyo figura.

| CCAA | Deducción | Regla |
|---|---|---|
| Aragón | Residencia (160-2.8) | **600 €**; zona Rango X; base < 35.000 / 50.000 (🟡 base del ahorro ≤ 4.000 no modelada) |
| Aragón | Nacimiento en municipios < 10.000 (110-16) | 1.º/2.º hijo **100/150 €**, o **200/300 €** con base ≤ 23.000 / 35.000 (se aplica la mayor) |
| Asturias | Nacimiento en concejos en riesgo (14 quater) | **300 €** desde el 2.º hijo |
| Cantabria | Residencia (2.11.5) | **20 %** de la cuota íntegra autonómica, máx. **500 €**, menores de 40 |
| Cantabria | Guardería (2.11.2) | **30 %**, máx. **600 €/hijo** < 3 (excluyente con la general: la mayor) |
| Cantabria | Alquiler (2.11.1) | **20 %**, máx. **600 € / 1.200 €** conjunta (excluyente con la general) |
| Castilla-La Mancha | Residencia en zona rural (12 bis) | **15 %** (< 2.000 hab.) / **10 %** (2.000–5.000) de la cuota íntegra autonómica 🟡 porcentaje de "zona en riesgo"; intensa y extrema despoblación tienen 20–25 % |
| Castilla y León | Nacimiento en el medio rural (4.2) | ≤ 5.000 hab.: **1.420 / 2.070 / 3.300 €** (frente a 1.010 / 1.475 / 2.351) |
| Extremadura | Residencia en municipios < 3.000 (11 ter) | **15 %** de la cuota íntegra autonómica; base ≤ 28.000 / 45.000 |
| La Rioja | Hijo de 0 a 3 años en pequeños municipios (32.5) | **100 €/mes** por hijo (12 meses) |
| C. Valenciana | Residencia en municipio en riesgo (4.Uno.aa) | **330 €** + **132 / 198 / 264 €** por 1 / 2 / 3+ descendientes; sin límite de renta |
| Galicia | Nacimiento (5.Dos) | año del nacimiento y **dos siguientes** (≤ 22.000: 360/1.200/2.400 €; 22.000–31.000: 300 €), **+20 %** en municipios < 5.000 hab. |

### Comprobación numérica

- **Castilla y León**, primer hijo nacido, municipio de 1.800 hab.: **1.420 €** (sin municipio: 1.010 €).
- **C. Valenciana**, pareja con 2 hijos en municipio en riesgo: en individual cada uno
  **330 € + 99 €** (198 / 2); en conjunta **330 € + 198 €** (el ejemplo del Manual da 396 €
  para un contribuyente con un hijo compartido: 330 + 132 / 2).
- **Galicia**, monoparental, trabajo 22.000 € (SS 1.397), hijos de 1 y 5 años: base −
  mínimo ≈ 3.848 € ≤ 22.000; el hijo de 1 año es el 2.º → **1.200 €**; en municipio de
  3.500 hab. **1.440 €**.
- **Cantabria**, 32 años, alquiler 6.000 €, municipio en riesgo: general no aplica
  (base > 22.946 €); rural 20 % = 1.200 → tope **600 €**; residencia: 20 % de la cuota
  íntegra autonómica con tope de 500 €.

Pendientes: Madrid (traslado a municipio < 2.500 hab. y adquisición de vivienda: dependen
del año de traslado), vivienda rural de Aragón, CLM, CyL, Extremadura y La Rioja
(inversión), autónomos y transporte en concejos asturianos.

## Trabajo: reducción del art. 20 y deducción por obtención de rendimientos del trabajo (2026-09-25)

Issues #2 y #1. Test `tests/testthat/test-trabajo-art20-da61.R`, casos `smi_cm`,
`da61_tramo_cm`, `da61_pension_cm`, `da61_ahorro_cm`, `da61_aeat_md` y `da61_pareja_vc` del
validador (R ↔ JS), y `test/motor.test.mjs`.

**Art. 20 (corrección).** La cuantía de la reducción se fija con el rendimiento neto
**íntegro − gastos de las letras a) a e)** del art. 19.2, sin los 2.000 € de «otros
gastos» de la letra f) (Manual Práctico Renta 2025, *Fase 3ª: Determinación del rendimiento
neto reducido*). Los 2.000 € se restan igualmente del rendimiento y la reducción no puede
dejarlo negativo. Antes el motor restaba los 2.000 € antes de fijar la cuantía, con lo que
la reducción salía más alta y la cuota, más baja (123,48 € en vez de 339,56 € con el SMI).

**DA 61.ª LIRPF** (DF 3.ª de la Ley 5/2025, BOE-A-2025-15424, efectos 1-1-2025). Solo en
régimen común. Rendimientos íntegros del trabajo de una relación laboral o estatutaria
(no pensiones) < 18.276 € y otras rentas ≤ 6.500 €: **340 €** hasta 16.576 € y
**340 − 0,2 × (íntegros − 16.576)** entre 16.576 y 18.276 €. Límite: la parte de la cuota
íntegra estatal + autonómica que corresponde a esos rendimientos (🟡 proporción: rendimiento
del trabajo menos sus gastos, sobre el total de rendimientos netos y ganancias positivos).
Se resta de la cuota líquida total y da la **cuota resultante de la autoliquidación**, que es
la que usa el motor para elegir modalidad, comparar territorios y calcular el tipo medio.

### Comprobación numérica (Castilla-La Mancha, escala autonómica = estatal, soltero de 40 años)

| Íntegros | Cotizaciones | Íntegro − a) a e) | Reducción art. 20 | Base liquidable | Cuota íntegra | DA 61.ª | Cuota resultante |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 16.576 (SMI) | 1.074,12 | 15.501,88 | 7.302 − 1,75 × 649,88 = **6.164,71** | 7.337,17 | 2 × 1.787,17 × 9,5 % = **339,56** | mín(340; 339,56) = **339,56** | **0** |
| 17.500 | 1.134,00 | 16.366,00 | 7.302 − 1,75 × 1.514 = 4.652,50 | 9.713,50 | 2 × 4.163,50 × 9,5 % = 791,07 | 340 − 0,2 × 924 = **155,20** | **635,87** |
| 18.000 | 1.166,40 | 16.833,60 | 7.302 − 1,75 × 1.981,60 = 3.834,20 | 10.999,40 | **1.035,39** | 340 − 0,2 × 1.424 = 55,20 | 980,19 |
| 20.000 | 1.296,00 | 18.704,00 | 2.364,34 − 1,14 × 1.030,48 = 1.189,59 | 15.514,41 | 2 × (1.550,48 − 527,25) = **2.046,46** | 0 (≥ 18.276) | 2.046,46 |

- La base de 18.000 y 20.000 € coincide con la tabla del issue #2.
- **Pensión de jubilación** de 17.000 € a los 70 años: misma cuota líquida que un salario de
  17.000 € (903,83 €), pero sin DA 61.ª. Con salario la deducción sería 255,20 €.
- **SMI + 7.000 € de intereses**: otras rentas > 6.500 € ⇒ ni reducción del art. 20 ni DA 61.ª.
- **SMI + 2.000 € de intereses**: cuota íntegra 339,56 + 2 × 2.000 × 9,5 % = 719,56 €;
  límite 719,56 × 15.501,88 / 17.501,88 = 637,34 € > 340 ⇒ deducción **340 €**, cuota
  resultante **379,56 €**.

### Ejemplo 1 de la AEAT (Madrid, 16.500 € íntegros, 1.200 € de cotizaciones)

Base liquidable general 15.300 − 2.000 − [7.302 − 1,75 × (15.300 − 14.852)] = **6.782 €**
(igual que la AEAT). Parte estatal (6.782 − 5.550) × 9,5 % = **117,04 €**. La AEAT da una cuota
íntegra total de **187,19 €**, que cuadra con el mínimo autonómico de Madrid de 5.956,65 €:
(6.782 − 5.956,65) × 8,5 % = 70,15 €. El motor aún aplica el mínimo estatal a la parte
autonómica (104,72 €; los mínimos autonómicos de 10 CCAA están pendientes). En los dos casos
la deducción absorbe toda la cuota y la cuota resultante es 0.

## Base del ahorro: gravamen con el mínimo personal y familiar (art. 66.1, issue #3)

Test `tests/testthat/test-ahorro-art66.R`, casos `ahorro_minimo_cm` y `aeat_ejemplo_ar` del
validador (R ↔ JS). **Sin cambios en el motor**: el issue #3 planteaba gravar solo el exceso
de la base del ahorro sobre el mínimo (escala(BLA − mínimo)). El Manual Práctico Renta 2025
(*Gravamen de la base liquidable del ahorro → Gravamen estatal*, y el autonómico igual)
indica el método que ya aplica el motor: se aplica la escala a **toda** la base liquidable
del ahorro y se resta la misma escala aplicada a la parte de esa base que corresponde al
mínimo personal y familiar.

- **Castilla-La Mancha**, 40 años, 10.000 € de intereses y ninguna otra renta: el mínimo
  (5.550 €) pasa entero a la base del ahorro. Por tramo: escala(10.000) − escala(5.550) =
  (6.000 × 9,5 % + 4.000 × 10,5 %) − 527,25 = 990 − 527,25 = **462,75 €**; total **925,50 €**
  (con la lectura del issue serían 845,50 €).
- **Ejemplo práctico de la AEAT** (*Cálculo de las cuotas íntegras estatal y autonómica*):
  residente en Aragón con base liquidable general 23.900 €, del ahorro 2.800 € y mínimo
  5.550 €. Estatal 2.667,75 − 527,25 + 266 = **2.406,50 €**; autonómica (escala de Aragón)
  2.621,89 − 527,25 + 266 = **2.360,64 €**. El motor da las dos cifras al céntimo.

## Mínimos personales y familiares autonómicos (art. 46.1.a Ley 22/2009, issue #18)

Test `tests/testthat/test-minimos-autonomicos.R`; casos `minaut_*`, `soltero30_ES-MD` y
`da61_aeat_md` del validador (R ↔ JS, que ahora compara también el mínimo autonómico).

La cuota íntegra estatal se calcula con el mínimo estatal (arts. 57 a 61 LIRPF) y la
autonómica con el de la comunidad. Solo cambian los importes; los límites de rentas, las
edades, la convivencia y el prorrateo son los estatales. Si la base general no agota el
mínimo autonómico, el resto va a la base del ahorro, igual que con el estatal. Fuente:
Manual Práctico Renta 2025, *Cuadro comparativo de los importes de los mínimos personales y
familiares, estatal y autonómicos para 2025*, y la página de cada comunidad.

| CCAA (norma) | Contribuyente (+65 / +75) | Descendientes 1.º–4.º+ (< 3 años) | Ascendientes (+75) | Discapacidad 33 % / 65 % / asistencia |
|---|---|---|---|---|
| Estatal (arts. 57–60) | 5.550 (1.150 / 1.400) | 2.400 / 2.700 / 4.000 / 4.500 (2.800) | 1.150 (1.400) | 3.000 / 9.000 / 3.000 |
| Andalucía (art. 23 bis Ley 5/2021) | 5.790 (1.200 / 1.460) | 2.510 / 2.820 / 4.170 / 4.700 (2.920) | 1.200 (1.460) | 3.130 / 9.390 / 3.130 |
| Asturias (arts. 2 bis–2 quinquies DL 2/2014) | 6.105 (1.265 / 1.540) | 2.640 / 2.970 / 4.400 / 4.950 (3.080) | 1.265 (1.540) | 3.300 / 9.900 / 3.300 |
| Illes Balears (art. 2 DL 1/2014) | 5.550; **6.105 si > 65** (1.265 / 1.540) | 2.400 / 2.970 / 4.400 / 4.950 (2.800) | 1.265 (1.540) | 3.300 / 9.900 / 3.300 |
| Canarias (art. 18 quater DL 1/2009) | 5.606 (1.162 / 1.414) | 2.424 / 2.727 / 4.040 / 4.545 (2.828) | 1.162 (1.414) | 3.030 / 9.090 / 3.030 |
| Galicia (art. 4 bis DL 1/2011) | 5.789 (1.199 / 1.460) | 2.503 / 2.816 / 4.172 / 4.694 (2.920) | 1.199 (1.460) | 3.129 / 9.387 / 3.129 |
| Madrid (arts. 2–2 quater DL 1/2010) | 5.956,65 (1.234,26 / 1.502,58) | 2.575,85 / 2.897,83 / 4.400 / 4.950 (3.005,16) | 1.234,26 (1.502,58) | 3.219,81 / 9.659,44 / 3.219,81 |
| La Rioja (art. 31 bis Ley 10/2017) | estatal | estatal | estatal | solo descendientes: 3.300 / 9.900; asistencia 3.000 |
| C. Valenciana (art. 2 bis Ley 13/1997) | 6.105 (1.265 / 1.540) | 2.640 / 2.970 / 4.400 / 4.950 (3.080) | 1.265 (1.540) | 3.300 / 9.900 / 3.300 |
| Cataluña (art. 611-2 DL 1/2024), Castilla y León (art. 1 bis DL 1/2013) | estatal | estatal | estatal | estatal |

### Comprobación numérica

- **Ejemplo 1 de la AEAT** (Madrid, 16.500 € íntegros, 1.200 € de cotizaciones): base
  liquidable 6.782 €; estatal (6.782 − 5.550) × 9,5 % = **117,04 €**; autonómica
  (6.782 − 5.956,65) × 8,5 % = **70,15 €**; cuota íntegra total **187,19 €**, la misma que la
  AEAT.
- **Caso A** (Madrid, 30.000 €): autonómica 2.647,09 − 5.956,65 × 8,5 % = 2.647,09 − 506,32
  = **2.140,78 €** (antes 2.175,34 €); cuota líquida **4.610,53 €**.
- **C. Valenciana**, monoparental con hijos de 1 y 5 años: estatal 5.550 + 2.400 + 2.800 +
  2.700 = 13.450 €; autonómico 6.105 + 2.640 + 3.080 + 2.970 = **14.795 €**.
- **Illes Balears**, 70 años: estatal 6.700 €; autonómico 6.105 + 1.265 = **7.370 €**. Con
  40 años, 5.550 € en los dos.
- **La Rioja**, hijo de 10 años con discapacidad del 33 %: estatal 5.550 + 2.400 + 3.000 =
  10.950 €; autonómico 5.550 + 2.400 + **3.300** = 11.250 €.
- **Madrid, solo 10.000 € de intereses**: el mínimo va entero a la base del ahorro. Estatal
  990 − 527,25 = 462,75 €; autonómica 990 − 5.956,65 × 9,5 % = **424,12 €**.

🟡 Las puertas de renta de las deducciones autonómicas que restan el mínimo
(`base_gate: menos_minimo`) siguen usando el mínimo estatal; cada ley autonómica dice cuál
aplica y está sin cotejar.

## Deducciones estatales: donativos y vivienda anterior a 2013 (2026-09-26)

Test `tests/testthat/test-deducciones-estatales.R`; casos `est_*` del validador (R ↔ JS).
Hasta ahora el motor JS no tenía estas dos deducciones (el R sí) y el R limitaba mal los
donativos. Ahora están en los dos motores y la web las pide en el paso 4 (solo régimen común).

**Donativos** (art. 68.3 y 69.1 LIRPF; art. 19 Ley 49/2002): 80 % de los primeros 250 €,
40 % del resto (45 % si se ha donado a la misma entidad en 2023 y 2024 por importe igual o
creciente). La **base** de la deducción (los donativos, no la deducción) no puede superar el
10 % de la base liquidable (casillas 0500 + 0510). Mitad en cada cuota íntegra.

- Castilla-La Mancha, 30.000 € de salario (base liquidable 26.095 €) y 5.000 € donados: base
  mín(5.000; 2.609,50) = 2.609,50 → 250 × 80 % + 2.359,50 × 40 % = 200 + 943,80 = **1.143,80 €**
  (571,90 € en cada cuota). Cuota líquida 4.939,50 − 1.143,80 = **3.795,70 €**. Antes el motor R
  calculaba la deducción sobre los 5.000 € (2.100 €) y la topaba en 2.609,50 €.
- 150 € → 120 €; 1.000 € → 200 + 300 = 500 €; recurrentes → 200 + 750 × 45 % = **537,50 €**.

**Vivienda habitual, régimen transitorio** (DT 18.ª LIRPF; art. 68.1.1.º en su redacción a
31-12-2012): lo pagado en el ejercicio (amortización, intereses y gastos del préstamo) hasta
**9.040 €**, al 7,5 % en la cuota estatal y al 7,5 % en la autonómica.

- Madrid, 30.000 € y 12.000 € pagados: 9.040 × 15 % = **1.356 €** (678 € por cuota). Cuota
  líquida 4.610,53 − 1.356 = **3.254,53 €**. Con 4.000 € pagados, 600 €.

🟡 Pendiente: el 9 % del régimen especial de Cataluña y los donativos a otras entidades y
partidos políticos. En conjunta el límite de 9.040 € es uno por declaración (art. 84 LIRPF:
la conjunta no amplía límites salvo previsión expresa).

## Obligación de declarar (art. 96 LIRPF, 2026-09-26)

`R/14_obligacion.R` y `obligacionDeclarar()` en `web/js/irpfsim.js`; test
`tests/testthat/test-obligacion-declarar.R`; casos `obl_*` del validador, que ahora compara
también la obligación (`obl`). Fuente: Manual Práctico Renta 2025, *Delimitación de la
obligación de declarar en el IRPF*. Solo régimen común: en los forales el motor devuelve
`NA` / `null` (tienen regulación propia, no modelada).

Por declarante:
1. **Alta en el RETA** (autónomos): obligado en todo caso. El motor lo supone si hay
   rendimientos de actividad económica (`alta_reta` lo puede fijar).
2. **No obligado** si sus rentas proceden solo de: trabajo ≤ **22.000 €** (≤ **15.876 €** si el
   segundo y siguientes pagadores suman más de **1.500 €**); capital mobiliario y ganancias
   con retención ≤ **1.600 €**; rentas inmobiliarias imputadas ≤ **1.000 €**.
3. **No obligado** si en total (trabajo, capital, actividades y ganancias) no pasa de
   **1.000 €** y las pérdidas son inferiores a **500 €**.
4. En otro caso, obligado.

Además: para aplicar la deducción por vivienda anterior a 2013 o reducir por aportaciones a
planes de pensiones hay que presentarla; y si no es obligatoria pero sale a devolver, la
web avisa de que conviene presentarla.

| Caso | Resultado |
|---|---|
| Trabajo 22.000 € de un pagador | no obligado |
| Trabajo 22.001 € | obligado (trabajo) |
| Trabajo 20.000 €, 2.000 € de otros pagadores | obligado (límite 15.876 €) |
| Trabajo 20.000 €, 1.500 € de otros pagadores | no obligado |
| Trabajo 20.000 € + 1.000 € de intereses + 600 € de dividendos | no obligado (1.600 €) |
| Trabajo 20.000 € + 1.601 € de intereses | obligado (capital) |
| Actividad económica de 300 € | obligado (RETA) |
| Solo 800 € de alquiler | no obligado (≤ 1.000 €) |
| Solo 1.200 € de alquiler | obligado |
| Trabajo 15.000 € + 300 € de alquiler | obligado (no son solo rentas del trabajo) |
| SMI (16.576 €) con 400 € de retenciones | no obligado; conviene presentarla (a devolver 400 €) |

🟡 Simplificaciones, siempre del lado de «obligado»: las ganancias o pérdidas por ventas se
tratan como no sometidas a retención (acciones) y no se modelan las pensiones
compensatorias, los pagadores no obligados a retener ni los tipos fijos de retención.

## Planes de pensiones: límites por partícipe (arts. 51.6 y 52.1 LIRPF, 2026-09-26)

Test `tests/testthat/test-prevision-social.R`; casos `ps_pareja_md` y `ps_empresa_cm` del
validador. Fuente: Manual Práctico Renta 2025, *6.2 Límites y exceso de aportaciones*.

Por cada partícipe, aportaciones + contribuciones empresariales reducen hasta el menor de:
(a) el **30 %** de sus rendimientos netos del trabajo (art. 19: íntegro menos gastos, antes de
la reducción del art. 20) y de actividades, y (b) **1.500 €** más hasta **8.500 €** si hay
contribuciones empresariales. «Estos límites se aplicarán individualmente a cada partícipe
integrado en la unidad familiar». Antes el motor sumaba las aportaciones de toda la unidad
con un solo límite y aplicaba el 30 % sobre el rendimiento ya reducido y solo a la aportación
individual.

- Soltero, 30.000 €: aporta 1.500 → reduce **1.500**; aporta 3.000 → 1.500; con 2.000 € de
  contribución empresarial → **3.500**.
- 18.000 € de salario y 1.143 € de cotizaciones, aporta 1.500 y la empresa 8.000: la
  contribución empresarial es rendimiento íntegro del trabajo (ver abajo), así que el íntegro
  es 26.000 y el rendimiento del art. 19 = 26.000 − 1.143 − 2.000 = 22.857; límite
  mín(30 % × 22.857; 1.500 + 8.000) = **6.857,10 €** (con el íntegro sin imputar daba 4.457,10;
  antes de los límites por partícipe, 9.500).
- Autónomo en directa simplificada con 4.000 €: 3.800 € netos → 30 % = **1.140 €**.
- Pareja en conjunta (Madrid, 30.000 y 20.000 €, 1.500 € cada uno): **3.000 €** (antes, 1.500).
  Con 42.000 y 6.000 €: 1.500 + 30 % × (6.000 − 381 − 2.000) = 1.500 + 1.085,70 = **2.585,70 €**.

**Contribución empresarial imputada (art. 17.1.e LIRPF, #31, 2026-09-26).** Las contribuciones
del promotor a planes de pensiones, planes de empleo y demás sistemas de previsión social
imputadas al trabajador son rendimiento íntegro del trabajo (en el modelo 100 tienen casilla
propia dentro de los rendimientos del trabajo). El motor suma `contribucion_empresarial` al
íntegro (`integro_trabajo()` en R, `integroTrabajo()` en JS), así que `dinerarias` y `especie`
**no** deben incluirla. El íntegro con la contribución es el que cuenta para la reducción del
art. 20, la deducción de la DA 61.ª, el límite del 30 % y la obligación de declarar:

- Mismo caso de arriba frente a un salario de 26.000 € sin plan: los dos tienen un rendimiento
  del art. 19 de 22.857 € y ninguna reducción del art. 20 (24.857 € > 19.747,50); la base
  liquidable general con la contribución es 22.857 − 6.857,10 = **15.999,90 €**.
- Obligación de declarar: 15.000 € de salario y 8.000 € de contribución empresarial, un solo
  pagador: rendimientos íntegros del trabajo 23.000 € > 22.000 € → **obligado** (antes, no).

🟡 No modelados: los coeficientes de las aportaciones del trabajador al mismo plan de empleo,
el incremento de 4.250 € de autónomos, los 5.000 € de seguros colectivos de dependencia, los
excesos de ejercicios anteriores y las aportaciones al plan del cónyuge.

## Navarra: mínimos del art. 62.9 (2026-09-26)

Test `tests/testthat/test-navarra-minimos.R`; casos `nc_min_*` y los demás de Navarra del
validador. Fuente: texto literal del art. 62.9 a), b) y c) del TR del IRPF de Navarra en la
redacción de la Ley Foral 22/2023 (BOE-A-2024-1694, art. primero.Doce), vigente en 2025: la LF
20/2024 no lo modifica y la LF 17/2025 lo cambia desde 2026. Hasta ahora el motor usaba una
fuente secundaria (1.084 € + hasta 1.054 € que bajaban de 17.500 a 32.000 € de base, y los
incrementos por edad sumados).

- **Mínimo personal**: 1.084 € por sujeto pasivo; + 264 € desde los 65 años **o** 585 € desde
  los 75; + 766 € / 2.757 € por discapacidad; + **150 €** si sus rentas (incluidas las exentas;
  el motor usa su base imponible) no superan 30.000 €.
- **Descendientes** solteros menores de 30 años (o con discapacidad) que conviven y no superan
  el IPREM: 483 / 512 / 732 / 981 / 1.111 / 1.286 €, + 644 € si son menores de 3 años. Si las
  rentas del sujeto pasivo no superan 30.000 €, ese importe sube un **40 %** (hasta 20.000 €) o
  un 40 − 50 × (rentas − 20.000) / 20.000 % entre 20.000 y 30.000 €. La discapacidad del
  descendiente (674 € / 2.360 €) no lleva ese incremento.
- **Ascendientes**: 264 € (65 años) o 585 € (75), + discapacidad.

### Comprobación numérica

- **Caso C** (30.000 €, 1.905 € de cotizaciones, base 28.095 €): mínimo personal 1.084 + 150 =
  **1.234 €** (antes 1.367,85); cuota líquida 6.529,23 − 1.234 − 700 = **4.595,23 €**.
- 30.001 € sin cotizaciones: base 30.001 > 30.000 ⇒ 1.084 €.
- 70 años con 20.000 €: 1.084 + 150 + 264 = 1.498 €. 80 años: 1.084 + 150 + 585 = 1.819 €.
- Un hijo de 5 años con 16.857 € de rentas: 483 × 1,40 = **676,20 €**; con 25.000 €:
  40 − 50 × 5.000 / 20.000 = 27,5 % ⇒ 483 × 1,275 = 615,83 €; con 30.000 €: 15 % ⇒ 555,45 €;
  con 30.001 €: 483 €.
- Hijo de 30 años sin discapacidad: no da derecho; de 35 con discapacidad del 33 %: 483 + 674.

**Cotejo con el manual de Hacienda Foral** (*Manual teórico Renta y Patrimonio 2025*,
actualizado a 02-02-2026), 2026-09-26:

- **IPREM 2025: 8.400 €** («se mantiene el importe del IPREM en 8.400 euros por prórroga de
  los Presupuestos Generales del Estado para 2023»).
- **Ejemplo 4 del manual**: Paco (16.000 €) y Teresa (27.000 €), hijos de 2, 5 y 7 años,
  declaraciones individuales. Cada uno aplica la mitad, 241,50 + 256 + (732 + 644) / 2 =
  1.185,50 €, con su propio incremento: Paco × 1,40 = **1.659,70 €**; Teresa × 1,225 (22,5 % =
  40 − 50 × 7.000 / 20.000) = **1.452,24 €**. El motor da las dos cifras. En tributación conjunta
  (el manual no lo ejemplifica) suma la parte de cada sujeto pasivo con su propio incremento
  (🟡); antes usaba la base de toda la unidad.
- **Monoparental en conjunta** (art. 75.4.ª): el mínimo personal sube **668 €** (1.752 € con
  carácter general, más los 150 € si las rentas no superan 30.000 €).
- Tabla del mínimo personal del manual: 1.084 / 1.348 (65) / 1.669 (75) / 1.850 y 3.841
  (discapacidad) / 2.114, 2.435, 4.105, 4.426 (combinaciones): coincide con el motor.

## Navarra 2025: familia numerosa, tributación conjunta, donativos y vivienda (2026-11-27)

Fuentes oficiales: texto consolidado del DFL 4/2008 en el BOE (BON-n-2008-90013, con la
versión de cada artículo vigente en 2025), el texto consolidado del DFL 2/2023 de mecenazgo
(BOE-A-2023-16401) y el *Manual teórico de la campaña de 2025* de la Hacienda Foral de Navarra
(actualizado a 02-02-2026).

### Familia numerosa

Test `tests/testthat/test-navarra-deducciones.R`; caso `nc_familia_numerosa` del validador.

- El art. 62 del TR en vigor en 2025 no tiene deducción por familia numerosa: sus apartados
  son alquiler (2), actividades (3), donaciones (4), trabajo (5), cuotas sindicales (6),
  partidos políticos (8), mínimos (9) y las de los apartados 10 a 14. El sumario de deducciones
  de la cuota del manual (págs. 223 y 224) tampoco la recoge. La del art. 81 bis de la Ley
  35/2006 es del régimen común y no se aplica a los residentes en Navarra.
- Lo único que cambia con el título de familia numerosa es el porcentaje de la deducción
  transitoria por vivienda (30 %, más abajo).
- Comprobación: una pareja con un sueldo de 40.000 € y tres hijos de 10, 6 y 2 años paga lo
  mismo con y sin familia numerosa, en individual y en conjunta. El bloque
  `deduccion_familia_numerosa` pasa de `pendiente` a `no_aplica`.

### Tributación conjunta

Test `tests/testthat/test-navarra-conjunta.R`; casos `nc_conjunta_*` y
`nc_alquiler_conjunta_manual` del validador. Arts. 73 y 75 del TR (texto consolidado del BOE:
art. 73 vigente desde el 31-12-2022 y art. 75 desde el 30-12-2023, sin cambios en 2025) y manual
de la Hacienda Foral, págs. 40 a 44. Hasta ahora el motor sumaba las rentas de la unidad y les
aplicaba la tarifa, como en el régimen común; en Navarra no es así:

- Cada sujeto pasivo (los cónyuges o la pareja estable y los hijos de la unidad) calcula su base
  liquidable. Las generales negativas de unos se compensan con las positivas de los otros, por
  orden de cuantía, de mayor a menor (art. 73.2).
- La tarifa y el tipo del ahorro se aplican **por separado a cada uno** y la cuota íntegra de la
  unidad es la suma de las cuotas individuales (art. 73.3; manual: «Se calculará para cada uno de
  los miembros la cuota íntegra, siendo la cuota íntegra de la declaración conjunta la suma de
  las cuotas individuales»).
- Sobre esa suma se restan las deducciones que corresponderían a cada sujeto pasivo en
  individual; el mínimo personal de cada hijo no puede exceder de su cuota íntegra individual
  (art. 73.4: sin rentas, cero).
- Límites propios: alquiler, 60.000 € de rentas de la unidad (art. 75.1.ª) y el 10 % medido
  sobre las rentas de todos (manual, pág. 42); monoparental, +668 € (art. 75.4.ª, ya estaba).
- No hay reducción por tributación conjunta en la base.

Comprobación (escala del art. 59.1 sobre 28.095 €: 579,54 + 1.225,84 + 2.786,25 + 6.920 × 28 % =
6.529,23 €):

- **Dos sueldos de 30.000 €** (1.905 € de cotizaciones cada uno): cuota íntegra 2 × 6.529,23 =
  **13.058,46 €** (antes, la escala sobre 56.190 €: 16.386,83 €). Cuota líquida 13.058,46 −
  2 × 1.234 − 2 × 700 = **9.190,46 €**, la misma que en individual (2 × 4.595,23).
- **Un sueldo de 30.000 € y el cónyuge sin rentas**: 6.529,23 − 1.234 − 1.234 − 700 =
  **3.361,23 €** (el mínimo personal del cónyuge se resta de la cuota de la unidad).
- **Hijo de 16 años con 5.000 € de trabajo**: su cuota es 579,54 + 542 × 22 % = 698,78 €, y la
  de la unidad 6.529,23 + 698,78 = 7.228,01 €. Mínimos personales 1.234 + 1.234 + mín(1.234;
  698,78); deducción por trabajo 700 + 698,78 (la del hijo, con el tope de la escala sobre sus
  rendimientos); mínimo familiar 483 × (1,1976 + 1,40) / 2 = 627,32 € (incremento del 19,76 % =
  40 − 50 × 8.095 / 20.000 para el padre y del 40 % para la madre). Cuota líquida
  7.228,01 − 2.468 − 698,78 − 1.398,78 − 627,32 = **2.035,13 €**.
- **Base negativa del cónyuge** (actividad con −5.000 €): 28.095 − 5.000 = 23.095 €; cuota
  579,54 + 1.225,84 + 2.786,25 + 1.920 × 28 % = 5.129,23 €; líquida 5.129,23 − 2.468 − 700 =
  **1.961,23 €**.
- **Ejemplo del manual** (pág. 42): Antonio, con una pensión de invalidez absoluta exenta, y Laura,
  con 41.000 € de rendimientos netos del trabajo, pagan 500 € al mes de alquiler a medias. En
  conjunta cumplen el límite (41.000 ≤ 60.000) y el 10 % (6.000 > 4.100): **15 % de 6.000 =
  900 €**. En individual Laura supera los 30.000 € y no deduce.
- El bloque `minimo_familiar_deduccion` pasa a `confirmado`: el art. 73.4 confirma que en
  conjunta cada progenitor aplica su parte con su propio incremento.
- No modelado: la compensación entre miembros de los saldos negativos de incrementos de
  patrimonio y de capital mobiliario (arts. 53.b y 54.2, con el límite del 25 %) y las bases
  negativas de años anteriores (art. 74).

### Donativos

Test `tests/testthat/test-navarra-deducciones.R`; casos `nc_donativos*` del validador. Art. 62.4
del TR (remite al DFL 2/2023), arts. 15 a 17 del DFL 2/2023 (BOE-A-2023-16401, consolidado a
31-12-2024: «el 25 por ciento de las donaciones»), art. 64.1 («no podrán exceder del 25 por 100
de la base liquidable del sujeto pasivo») y art. 75.2.ª (en conjunta, la suma de las bases
liquidables de todos los miembros). Manual, págs. 43 y 245 a 251.

- Donaciones a fundaciones, asociaciones de utilidad pública, ONG de desarrollo y demás entidades
  del título I del DFL 2/2023 o de un régimen equivalente de otra administración (la Ley 49/2002):
  **25 %**. El motor toma como base liquidable la general más la del ahorro.
- Soltero con 30.000 € y 600 € donados: 25 % × 600 = **150 €**; cuota líquida 4.595,23 − 150 =
  4.445,23 €.
- 18.000 € de intereses y 10.000 € donados: base máxima 25 % × 18.000 = 4.500; deducción
  25 % × 4.500 = **1.125 €**.
- Conjunta, 30.000 € (1.905 € de cotizaciones) y 4.000 €, con 5.000 € donados por el segundo:
  bases 28.095 + 4.000 = 32.095; base máxima 8.023,75 ≥ 5.000; deducción **1.250 €**. Cuota
  íntegra 6.529,23 + 520 = 7.049,23; líquida 7.049,23 − 2.468 − (700 + 520) − 1.250 =
  2.111,23 €. En individual, el segundo no tiene cuota de la que deducir.
- No modelado: el mecenazgo social, medioambiental, deportivo y cultural (80 % de los primeros
  250 € y 40 % del resto, con entidades y proyectos declarados por el Gobierno de Navarra) y las
  demás deducciones que comparten el límite del 25 % (cuotas sindicales, partidos políticos,
  renovables y vehículos eléctricos).

### Vivienda habitual adquirida antes de 2013 (régimen transitorio)

Test `tests/testthat/test-navarra-vivienda.R`; casos `nc_vivienda*` del validador. La deducción
por inversión en vivienda habitual se suprimió en 2018, pero la DT 15.ª del TR (redacción de la
LF 23/2015) la mantiene para las viviendas adquiridas o rehabilitadas antes del 1-1-2013 (y las
obras o pagos iniciados antes), con las condiciones vigentes a 31-12-2012 y sin límite de rentas.
Texto consolidado del BOE: DT 15.ª y art. 62.1 en su versión a 31-12-2012. Manual, págs. 43 y
235 a 245. El motor usa el mismo dato que en régimen común (`vivienda_transitoria_pagos`:
amortización, intereses y gastos del préstamo pagados en el año).

- **15 %** de lo pagado (art. 62.1.a); **18 %** si la unidad familiar tiene dos o más hijos (los
  menores de edad); **30 %** para la vivienda habitual de una familia numerosa a 31 de diciembre
  (art. 62.1.g) o de una familia monoparental acreditada de la LF 5/2019 (manual). El porcentaje
  es el mismo en individual que en conjunta.
- Base máxima: **7.000 €** al año en individual y **15.000 €** en conjunta (DT 15.ª.2).
- Soltero con 30.000 € y 9.000 € pagados: 15 % × 7.000 = **1.050 €**; cuota líquida
  4.595,23 − 1.050 = 3.545,23 €. Con 4.000 € pagados: 600 €.
- Pareja con dos hijos de 8 y 4 años: 18 % × 7.000 = **1.260 €** en la individual del que paga y
  18 % × 9.000 = 1.620 € en conjunta. Si el segundo hijo tiene 20 años, 15 %.
- Monoparental con título (un hijo): 30 % × 7.000 = 2.100 €.
- **Ejemplo de don Alfredo** (manual, pág. 43): viudo con dos hijos menores, préstamo de 2010
  con 12.500 € de amortización y 7.500 € de intereses en 2025. «En declaración separada de don
  Alfredo 30% de 7.000€ = 2.100€ [...] En declaración conjunta 30% (por familia numerosa) de
  15.000€ = 4.500€». El motor (con 60.000 € de sueldo para que haya cuota) da 2.100 € y
  **4.500 €**.
- Con poca cuota la deducción se queda en lo que queda de cuota (no es reembolsable).
- No modelado: el límite de 120.000 € (240.000 € en conjunta) de bases de toda la vida, la
  minoración por viviendas anteriores o por reinversión, la comprobación patrimonial (art. 65),
  los porcentajes incrementados de las rehabilitaciones de 2009 a 2011 (DA 28.ª) y los regímenes
  de las DT 17.ª y 24.ª (compras de 2013 a 2017, con límite de «suma de bases» de 24.000 a
  30.000 €, o de 48.000 a 60.000 € en conjunta).

## Navarra 2025: errores de la ficha del motor, tanda 1 (2026-12-02)

Corrección de los errores E1 a E17 de la ficha de Navarra (`mapafiscal-coordinacion/motor/navarra.md`,
§0). Fuentes: BOE, texto consolidado del DFL 4/2008 (BON-n-2008-90013) en sus versiones de 2025 y
2026, y Hacienda Foral de Navarra, Manual teórico de la campaña de 2025 (actualizado a 02-02-2026),
con sus ejemplos como contraste. Tests: `tests/testthat/test-navarra-*.R`; casos `nc_*` de
`tools/validar_js.R`.

### Rentas: imputación, actividades, alquileres y DT 7.ª (E1 a E7)

- **E1, imputación de rentas inmobiliarias.** No existe en Navarra (art. 53.a: las únicas
  imputaciones son las de los arts. 51, 52.4 y 52 bis). Caso `nc_imputacion`: 100.000 € de valor
  catastral sin revisar y 60.000 € revisado: **0 €** en la base (en régimen común serían
  2.000 + 660 = 2.660 €).
- **E2 a E4, actividades.** Sin reducción por inicio de actividad. Directa simplificada: el 5 %
  del rendimiento neto positivo sin tope (art. 36.A.3): 30.000 → **28.500**; 60.000 → **57.000**
  (en común, 58.000 por el tope de 2.000 €; caso `nc_act_simplificada`, con inicio de actividad que
  no reduce nada). Directa especial (art. 36.B), que sustituye a la objetiva desde 2021: 10 %, 35 %
  agrícola y 45 % transporte de mercancías: 20.000 → **18.000 / 13.000 / 11.000**. Los porcentajes
  no se aplican a las subvenciones (art. 36.D): caso `nc_act_especial_agraria`, 20.000 con 2.000 de
  subvención → 20.000 − 35 % × 18.000 = **13.700**. Si llega una actividad en módulos se calcula en
  directa normal, con aviso.
- **E5 y E6, alquiler de inmuebles (art. 25).** Los gastos de cada inmueble no pueden superar sus
  ingresos (3.000 de ingresos y 4.000 de gastos → **0**, no −1.000). El neto positivo de una vivienda
  se reduce un 50 % (zona tensionada), 70 % (Nasuvinsa) o 90 % (las dos cosas), con el contrato
  inscrito en el Registro.
  **Ejemplo de Olite** (manual, pág. 99): vivienda 7.200 − 5.841 = **1.359 €** y local
  9.600 − 648 = **8.952 €**, sin reducción (caso `nc_inmuebles_olite_manual`: 10.311 €).
  Caso `nc_inmuebles_reduccion`: 1.359 × 50 % = 679,50; (9.000 − 2.000) × 10 % = 700; local con
  3.000 de ingresos y 4.000 de gastos = 0; total **1.379,50 €**.
- **E7, DT 7.ª.** Corte de la generación a 31-12-2006, sin límite de 400.000 €; parte generada =
  días de la adquisición al 31-12-2006 (los dos incluidos) / días de la adquisición a la venta,
  redondeada a cuatro decimales; con más de 10 años (inmuebles), 5 (acciones cotizadas) u 8 (resto)
  a 31-12-1996, esa parte no tributa.
  **Ejemplo del manual** (pág. 172): comprado el 30-5-1992 por 40.000 y vendido el 30-9-2025 por
  300.000. Ganancia 260.000; días 5.329 / 12.176 = 0,4377; generada hasta 2006: 113.802; años a
  1996: 5, exceso 3, reducción 33,33 % = 37.930,21; **ganancia sujeta 222.069,79 €**.
  Inmueble comprado el 10-6-1985 (12 años a 1996): la parte hasta 2006 (7.875 / 14.630 = 0,5383)
  no tributa: 100.000 − 53.830 = 46.170 € (caso `nc_dt7_antiguo`; el del manual es `nc_dt7_manual`).

### Emancipación, alquiler y pensiones de jubilación (E8 a E12)

- **E8, edad de la emancipación.** De 23 a **34** años en 2025 (DA 67.ª.c; manual, pág. 291) y
  hasta 35 desde 2026 (DA 67.ª.d). 34 años, 600 €/mes: 12 × min(300; 280) = **3.360 €**
  (caso `nc_emancipacion_abono`); con 35 años en 2025, 0.
- **E9, requisitos de la emancipación (art. 68 quinquies.A).** Solo si se ha pedido el abono
  anticipado (casilla `cobra_emancipa`; sin ella, va por el art. 62.2: 26 años, 7.200 € de
  alquiler, 20 % = 1.440 €); alquiler de hasta 700 €/mes (con 750 €/mes, 0); rentas de al menos
  3.000 €; 280 € al mes **por vivienda**, repartidos entre los titulares del contrato; rentas de toda
  la unidad familiar hasta 33.000 €. Caso `nc_emancipacion_pareja`: dos titulares, 650 €/mes en
  total, rentas 15.000 + 15.000 = 30.000 ≤ 33.000: 12 × 280 / 2 = **1.680 €** para quien la cobra; el
  otro aplica el art. 62.2 (3.900 × 20 % = 780 €). Con 20.000 € el segundo, 35.000 > 33.000: 0.
- **E12, alquiler en conjunta (art. 62.2 y 75.1.ª).** El porcentaje y el tope son de cada sujeto
  pasivo; el límite de 60.000 € y el 10 % se miden con las rentas de la unidad.
  **Ejemplos del manual** (págs. 233 y 234):
  1. 29.000 y 36.000, 45 años, 7.000 de alquiler a medias: conjunta 0 (65.000 > 60.000);
     individual 15 % de 3.500 = **525** y 0 (36.000 > 30.000).
  2. 28 y 31 años, 22.000 y 36.000, 18.000 a medias (caso `nc_alquiler_manual_233_2`): conjunta
     min(20 % × 9.000; 1.600) + 15 % × 9.000 = 1.600 + 1.350 = **2.950**; individual **1.600** y 0.
  3. 22.000 y 29.500, ella paga los 11.000: **1.500** en las dos modalidades.
  4. Madre de 29 años con un hijo de 6, 45.000 €, 8.400 de alquiler (caso
     `nc_alquiler_manual_234_4`): conjunta 45.000 ≤ 60.000, 20 % de 8.400 = 1.680 → **1.600**;
     individual 0 (45.000 > 30.000).
- **E10 y E11, pensión de jubilación (art. 68.B).** Sin complemento a mínimos (B.2), la pensión
  tiene que superar la mínima (2025, RDL 1/2025 y manual, págs. 287 y 289: 12.241,60 € con 65 años
  sin cónyuge; 11.620 € con cónyuge no a cargo; 11.452 € y 10.824,80 € por debajo de 65). El límite
  de la unidad familiar (28.980 €) se mide con las rentas de todos sus miembros, también en
  individual.
  - 13.000 € a los 70, sin unidad familiar, con 8.000 € de intereses: 1.490 − (22.490 − 21.619,59) =
    **619,59 €** (caso `nc_pension`).
  - 11.000 € a los 70 sin complemento (por debajo de 12.241,60): **0** (caso `nc_pension_minima`).
    Con complemento a mínimos (B.1) y 15.000 € de intereses: 14.490 − 11.000 = **3.490 €**, sin
    límite de rentas en 2025 (caso `nc_pension_complemento`).
  - 13.000 € y el cónyuge 16.000 €: 29.000 + 1.490 − 28.980 = 1.510 > 1.490 → **0** (el motor daba
    1.490). Con 14.600 € el cónyuge: exceso 110 → **1.380 €** (caso `nc_pension_unidad_familiar`).

### Unidad familiar, monoparental, custodia compartida, alimentos y adopción (E13 a E17)

- **E13, sujetos pasivos en conjunta (art. 71).** Solo los cónyuges y los hijos menores de edad o
  con curatela representativa. Caso `nc_conjunta_hijo_mayor`: 30.000 € del padre y un hijo de 22
  años con 12.000 €: base de la conjunta **30.000 €** (antes, 42.000 €); con curatela, 42.000 €.
- **E14, unidad monoparental (arts. 62.2, 71.1.c y 75.4.ª).** Exige hijos de la unidad (menores)
  que convivan con el sujeto pasivo, sin custodia compartida. Madre de 45 años, 28.000 €, 6.000 € de
  alquiler, conjunta: con un hijo de 10, 20 % = **1.200 €** y +668 € de mínimo personal; con un hijo
  de 20 (caso `nc_monoparental_hijo_mayor`) o con custodia compartida (caso
  `nc_monoparental_compartida`), 15 % = **900 €** y mínimo personal 1.084 + 150 = 1.234 €.
- **E15, custodia compartida.** El mínimo por descendiente se prorratea con el otro progenitor
  (art. 62.9; manual, pág. 228): un hijo de 10 años con 40.000 € de sueldo: 483 → **241,50 €**
  (caso `nc_custodia_compartida`).
- **E16, anualidades por alimentos (art. 59.3).** Si son menores que la base liquidable general,
  la escala se aplica por separado a las anualidades (hasta 6.000 € por hijo, 8.000 € con
  discapacidad) y al resto. **Ejemplo del manual** (pág. 219): base liquidable 36.000 €, 7.500 € a
  dos hijos: escala(28.500) + escala(7.500) = 6.642,63 + 1.248,78 = **7.891,41 €** (caso
  `nc_alimentos_manual_219`; sin la regla, escala(36.000) = 8.771,28 €). Base 30.000 € y 8.000 € a un
  hijo, cuentan 6.000: 5.382,63 + 918,78 = **6.301,41 €** (antes, 7.062,63). Caso
  `nc_alimentos_limite`: 30.000 € de rendimiento y 9.000 € a dos hijos, uno con discapacidad (tope
  14.000): 4.547,88 + 1.578,78 = 6.126,66 €. Sin el número de hijos, el motor toma uno.
- **E17, adopción (art. 62.9.b).** El incremento de 644 € (1.170 € si es internacional) se aplica
  el año de la inscripción y los dos siguientes, sea cual sea la edad del hijo: internacional,
  hijo único, inscrito en 2025: 483 + 1.170 = **1.653 €**; nacional inscrito en 2023: 483 + 644 =
  **1.127 €**; inscrito en 2022: 483 € (con 60.000 € de sueldo, sin incremento por rentas). Caso
  `nc_adopcion`, con dos hijos adoptados.

## Varios ejercicios (2026-09-27)

Test `tests/testthat/test-ejercicios.R`; casos `ej2026_*` del validador.

- Cada ejercicio tiene su carpeta `params/<año>/`. Un fichero puede declarar
  `meta: hereda_de: "2025/<fichero>.yaml"` y recoger solo lo que cambia.
- `fusionar_params()`:
  - fusiona por clave las listas con nombre;
  - sustituye enteras las listas sin nombre (`tramos`, la `lista` de deducciones);
  - elimina las claves con valor `~`.
- Si falta el fichero de un ejercicio, el motor da error: nunca toma otro año en silencio.
- `params/ejercicios.yaml` fija el ejercicio por defecto, que se exporta a
  `web/datos/params.json`. Los demás van a `params_<año>.json`. `publicados` dice cuáles
  ofrece la web.
- Corrige un fallo anterior: la herencia del País Vasco 2026 usaba `modifyList()`, que no
  sustituye las listas sin nombre, así que se seguían aplicando los tramos de 2025. Con
  `fusionar_params()` se aplica la tarifa general de 2026 (primer tramo hasta 18.080 € en
  lugar de 17.720 €) y la escala del ahorro nueva (19 % hasta 7.500 €). Soltero en Bizkaia con
  30.000 € de salario: la cuota líquida de 2026 es menor que la de 2025.
- 2026 está `en_preparacion`. Hereda de 2025 todo lo que aún no se ha cotejado, por eso no
  está en `publicados`.

## Ejercicio 2026: núcleo estatal (2026-09-28)

Test `tests/testthat/test-2026-estatal.R`; casos `ej2026_smi_cm` y `ej2026_da61_tramo` del
validador. Fuente: texto consolidado de la Ley 35/2006 en el BOE (actualizado a 09-09-2026).

- Solo cambia la DA 61.ª (RDL 5/2026, art. 28, convalidado): 590,89 € si los rendimientos
  íntegros del trabajo no pasan de 17.094 € (SMI de 2026: 1.221 € × 14); entre 17.094 € y
  20.048,45 €, 590,89 − 0,2 × (íntegros − 17.094). La forma es la de 2025: el motor no cambia.
- Escalas, mínimos, arts. 19 y 20, previsión social, conjunta y obligación de declarar: sin
  redacción con efectos posteriores al 1-1-2025, se heredan de 2025.
- Deducciones con plazo (no las calcula el motor): eficiencia energética (DA 50.ª) hasta el
  31-12-2026 (rehabilitación de edificios, hasta el 31-12-2027); vehículos eléctricos y puntos
  de recarga (DA 58.ª) hasta el 31-12-2026; autoconsumo renovable nueva (DA 62.ª), 10 % o
  20 % con base de 5.000 €, pagos de 2026. Todo por el RDL 7/2026, convalidado.

### Comprobación numérica (Castilla-La Mancha, escala autonómica = estatal, soltero de 40 años)

SMI de 2026, 17.094 € íntegros y 1.111,11 € de cotizaciones (6,50 %):

| Paso | 2026 | 2025 |
|---|---:|---:|
| Íntegros − cotizaciones | 15.982,89 | 15.982,89 |
| Reducción art. 20: 7.302 − 1,75 × (15.982,89 − 14.852) | 5.322,94 | 5.322,94 |
| Base liquidable general: 15.982,89 − 2.000 − 5.322,94 | 8.659,95 | 8.659,95 |
| Cuota íntegra: 2 × 9,5 % × (8.659,95 − 5.550) | 590,89 | 590,89 |
| DA 61.ª | 590,89 | 340 − 0,2 × 518 = 236,40 |
| **Cuota resultante** | **0** | **354,49** |

Tramo decreciente, 18.500 € y 1.202,50 €: neto 17.297,50; art. 20: 7.302 − 1,75 × 2.445,50 =
3.022,38; base 12.275,13; cuota íntegra 2 × 9,5 % × 6.725,13 = 1.277,77; DA 61.ª: 590,89 −
0,2 × 1.406 = 309,69; cuota resultante 968,08. Con 20.000 € la deducción es de 9,69 € y con
20.048,45 €, cero. Con 6.600 € de intereses (otras rentas > 6.500 €), cero.

## Ejercicio 2026: territorios forales (2026-09-28)

Test `tests/testthat/test-2026-forales.R`; casos `ej2026_pv_*` y `ej2026_nc_*` del validador.

**País Vasco.** Gipuzkoa (NF 6/2025, BOG 31-12-2025) y Bizkaia (NF 7/2025, BOB 30-12-2025)
deflactan la tarifa general un 2 % y suben un 2 % la reducción por conjunta (4.896 €), la
minoración (1.615 €) y las deducciones por descendientes (682 / 844 / 1.421 / 1.680 / 2.195 €;
394 € por menor de 6 años), ascendientes (328 €), discapacidad (906 / 1.294 / 1.552 €) y edad
(393 / 714 €). Gran dependencia: 2.040 € en Gipuzkoa (sin cambio) y 1.935 € en Bizkaia
(override). Araba (NF 21/2025, BOTHA 29-12-2025) sube conjunta, tarifa, minoración y edad, pero
no descendientes, ascendientes ni discapacidad: siguen los de 2025 de la NF 19/2024 (ver
«Erratas forales de 2025» más abajo). Escala del ahorro de 2026 (NF 1/2025 de Gipuzkoa, art. 76.1): 19 % hasta 7.500 €,
20 % hasta 15.000 € (antes figuraba 15.500 €), 22 %, 24 %, 25,5 %, 26 %, 26,5 %, 27 % y 28 %
desde 300.000 €.

El motor JS aplica ahora todos los overrides del territorio sobre el bloque común (como
`cargar_parametros()` en R); antes solo el incremento por menor de 6 años.

| Caso (40.000 € de salario, 2.540 € de cotizaciones) | Cuota íntegra | Minoración | Deducción | Cuota líquida |
|---|---:|---:|---:|---:|
| Gipuzkoa, hijos de 8 y 4 años, 2025 | 8.762,80 | 1.583 | 668 + 827 + 386 = 1.881 | 5.298,80 |
| Gipuzkoa, hijos de 8 y 4 años, 2026 | 8.744,80 | 1.615 | 682 + 844 + 394 = 1.920 | 5.209,80 |
| Araba, hijos de 8 y 4 años, 2026 | 8.744,80 | 1.615 | 803,00 + 1.334,30 = 2.137,30 | 4.992,50 |
| Bizkaia, gran dependencia, 2026 | 8.744,80 | 1.615 | 1.935 | 5.194,80 |

Base liquidable general: 37.460 − 3.000 (bonificación del trabajo) = 34.460. Tarifa de 2026:
4.158,40 + 16.380 × 28 % = 8.744,80 (2025: 4.075,60 + 16.740 × 28 % = 8.762,80). Ahorro de
15.400 € en Gipuzkoa: 2.925 + 400 × 22 % = 3.013 (2025: 3.267).

**Navarra (LF 17/2025, BOE-A-2026-3910).**

- Mínimo personal (art. 62.9.a): el incremento por rentas pasa de 150 € fijos hasta 30.000 € a
  1.280 € hasta 17.500 €; 1.280 − 0,0904 × (rentas − 17.500) hasta 30.000 €; 150 − 0,075 ×
  (rentas − 30.000) hasta 32.000 €. Regla nueva en R y JS (`incremento_rentas`, por tramos).
- Deducción por trabajo (art. 62.5): 1.400 € hasta 12.500 € de RNT y 1.400 − 0,14 × (RNT −
  12.500) hasta 17.500 €. Pensión de jubilación (art. 68.B): hasta 15.400 € (30.800 € en
  unidad familiar). Escalas y mínimo familiar, sin cambios.

| Salario (cotizaciones) | RNT | Cuota íntegra | Mínimo personal | Trabajo | Cuota 2026 | Cuota 2025 |
|---|---:|---:|---:|---:|---:|---:|
| 15.000 (953) | 14.047 | 2.809,63 | 1.084 + 1.280 | 1.400 − 0,14 × 1.547 = 1.183,42 | 0 | 530,33 |
| 24.000 (1.524) | 22.476 | 4.955,91 | 1.084 + 830,17 | 700 | 2.341,74 | 3.021,91 |
| 33.000 (2.096) | 30.904 | 7.315,75 | 1.084 + 82,20 | 700 | 5.449,55 | 5.531,75 |

Pensionista de 70 años con 14.000 € de jubilación: cuota líquida 0 y deducción del art. 68.B de
15.400 − 14.000 = 1.400 € (cuota diferencial −1.400; en 2025, 249,88 − 490 = −240,12).

## Cotizaciones del trabajador y sueldo neto (2026-11-11)

Parámetros: bloque `cotizaciones_trabajador` de `params/<año>/estatal.yaml`. Fuentes: Orden
PJC/178/2025 (BOE-A-2025-3780) y Orden PJC/297/2026 (BOE-A-2026-7296), arts. 2-3 (bases),
4.a) (contingencias comunes), 16 (MEI), 17.1 (solidaridad) y 33.2 (desempleo y FP). Código:
`cotizaciones_trabajador()` y `sueldo_neto()` en `R/15_sueldo_neto.R`, `cotizacionesTrabajador`
y `sueldoNeto` en `irpfsim.js`. Tests: `tests/testthat/test-cotizaciones-trabajador.R`,
`test/herramientas.test.mjs`; validador: casos `neto*`.

Regla: base mensual = bruto / 12 (pagas extra prorrateadas), hasta la base máxima; cotización
anual = 12 × base × tipo del trabajador. Por debajo de la base mínima de jornada completa se
entiende jornada parcial (la base mínima se reduce en proporción) y se cotiza por la
retribución. La retribución mensual por encima de la base máxima paga la cotización adicional
de solidaridad (art. 19 bis LGSS) por tramos.

| Tipo del trabajador | 2025 | 2026 |
|---|---|---|
| Contingencias comunes | 4,70 % | 4,70 % |
| Desempleo indefinido / temporal | 1,55 % / 1,60 % | 1,55 % / 1,60 % |
| Formación profesional | 0,10 % | 0,10 % |
| MEI | 0,13 % | 0,15 % |
| **Total indefinido / temporal** | **6,48 % / 6,53 %** | **6,50 % / 6,55 %** |
| Base máxima mensual | 4.909,50 € | 5.101,20 € |
| Base mínima (grupos 4-7) | 1.381,20 € | 1.424,40 € |
| Solidaridad (tramo 1 / 2 / 3) | 0,15 / 0,17 / 0,19 % | 0,19 / 0,21 / 0,24 % |

### Comprobación numérica de las cotizaciones

- 2026, 30.000 €, indefinido: 12 × 2.500 × 6,50 % = **1.950,00 €** (2025: × 6,48 % = 1.944,00 €;
  temporal 2026: × 6,55 % = 1.965,00 €).
- 2026, 12.000 € (jornada parcial): 12.000 × 6,50 % = **780,00 €**.
- 2026, 80.000 €, temporal: retribución mensual 6.666,67 €; base 5.101,20 €.
  Ordinaria: 12 × 5.101,20 × 6,55 % = 4.009,54 €. Solidaridad: (5.611,32 − 5.101,20) × 0,19 %
  + (6.666,67 − 5.611,32) × 0,21 % = 0,9692 + 2,2162 = 3,1855 €/mes → 38,23 €/año.
  Total **4.047,77 €**.
- 2025, 100.000 €, indefinido: mensual 8.333,33 €. Ordinaria: 12 × 4.909,50 × 6,48 % =
  3.817,63 €. Solidaridad: 490,95 × 0,15 % + 1.963,80 × 0,17 % + 969,08 × 0,19 % = 0,7364 +
  3,3385 + 1,8413 = 5,9161 €/mes → 70,99 €. Total **3.888,62 €**.

### Sueldo neto anual (tras la declaración, no la retención de la nómina)

neto = bruto − cotizaciones − IRPF del año, con IRPF = cuota resultante de la autoliquidación −
deducciones de la cuota diferencial (maternidad, familia numerosa…), es decir, la cuota
diferencial con retenciones nulas. Un declarante; con hijos, unidad monoparental (el motor
elige individual o conjunta).

Madrid, 2026, 30.000 €, 35 años, sin hijos:
- rendimiento neto = 30.000 − 1.950 − 2.000 = 26.050 (sin reducción del art. 20: 28.050 > 19.747,50);
- estatal: escala(26.050) − escala(5.550) = 2.990,25 − 527,25 = 2.463,00;
- Madrid: 13.362,22 × 8,5 % + 5.642,41 × 10,7 % + 7.045,37 × 12,8 % − 5.956,65 × 8,5 % = 2.135,02;
- IRPF 4.598,02; **neto 23.451,98 €** (1.954,33 €/mes en 12 pagas; 1.675,14 € en 14).
- Castilla-La Mancha (escala autonómica = estatal): IRPF 2 × 2.463,00 = 4.926,00; neto 23.124,00 €.

### ¿Cuánto neto gano con mi subida? (Madrid, 2026, de 30.000 a 33.000 €)

- cotizaciones: +3.000 × 6,50 % = +195,00 €;
- base liquidable: 26.050 → 28.855 (+2.805), todo en el tramo del 15 % estatal y del 12,8 % de
  Madrid: IRPF +2.805 × 27,8 % = +779,79 €;
- neto ganado: 3.000 − 195 − 779,79 = **2.025,21 €**; tipo marginal efectivo de la subida =
  (195 + 779,79) / 3.000 = **32,49 %** (de cada 100 € te quedan 68 €).

### Plan de pensiones antes del 31-12 (Madrid, 2026, 40.000 €, 45 años)

- cotizaciones 2.600; rendimiento neto 40.000 − 2.600 − 2.000 = 35.400; límite = mín(30 % ×
  35.400 = 10.620; 1.500) = **1.500 €**;
- aportando 1.500: la base liquidable baja de 35.400 a 33.900. Estatal: 1.300 × 15 % + 200 ×
  18,5 % = 232; Madrid: 1.500 × 12,8 % = 192. **Ahorro 424 €** (28 céntimos por euro). Aportar
  más no ahorra más: la aportación óptima es el límite, 1.500 €.
- 12.000 € de sueldo y 3.000 € de la empresa: rendimiento 15.000 − 780 − 2.000 = 12.220; límite
  conjunto mín(3.666; 1.500 + 3.000) = 3.666, menos 3.000 de la empresa: **666 €** propios.
- País Vasco: aportaciones propias hasta 5.000 € (`limite_individual_no_empleo`). Navarra (art.
  55 de su TR del IRPF) no está en el motor: la herramienta no la incluye.

### Donativos (deducción estatal, Ley 49/2002, régimen común; Madrid, 2026, 40.000 €)

- 400 €: 250 × 80 % + 150 × 40 % = **260 €** de ahorro (te cuestan 140 €); si son recurrentes
  (misma entidad, 3 años), 250 × 80 % + 150 × 45 % = 267,50 €. La base no puede pasar del 10 %
  de la base liquidable (35.400 → 3.540 €).
## Ejercicio 2026: escalas y mínimos autonómicos (2026-11-11)

Test `tests/testthat/test-2026-autonomico.R`; casos `ej2026_ex_*`, `ej2026_vc_*`,
`ej2026_an_soltero30` y `ej2026_cn_soltero30` del validador. Fuentes: SGFAL, «Tributación
Autonómica. Medidas 2026» (act. 23-09-2026), caps. I, II y IV; DOE núm. 149 (4-8-2026) y
BOE-A-2026-17839 para Extremadura; DOGV núm. 10425 (10-8-2026) para la C. Valenciana.

- Solo cambian dos escalas. **Extremadura** (Ley 2/2026, DF 2.ª.Uno, efectos 1-1-2026): 7,75 %
  hasta 12.450 € y 9,75 % hasta 20.200 € (antes 8 % y 10 %). **C. Valenciana** (Ley 5/2026,
  art. 18, efectos 1-1-2026): once tramos de 8,8 % a 29,35 % con los límites de 2025.
- Las otras 13 escalas y los mínimos de las 10 CCAA que los regulan, comprobados sin cambios
  (detalle por CCAA en la cabecera de `params/2026/autonomico.yaml`).
- **Provisionales**: Andalucía, Galicia y Canarias tienen en tramitación un proyecto de ley
  que cambiaría su escala con efectos desde el 1-1-2026 (−0,25 puntos en los cuatro primeros
  tramos en AN y GA; deflactación de límites en CN). Se mantiene la escala vigente.

### Comprobación numérica (soltero de 35 años, 30.000 € y 1.905 € de cotizaciones)

Base liquidable general 26.095 € (28.095 − 2.000; sin reducción del art. 20). Cuota estatal
2.997,00 − 5.550 × 9,5 % = 2.469,75 en todas.

| CCAA | Escala sobre 26.095 | Mínimo × primer tipo | Cuota autonómica 2026 | 2025 |
|---|---|---|---:|---:|
| Extremadura | 964,875 + 755,625 + 640 + 1.895 × 17,5 % = 2.692,125 | 5.550 × 7,75 % = 430,125 | 2.262,00 | 2.298,63 |
| C. Valenciana | 1.056 + 1.170 + 4.095 × 14,6 % = 2.823,87 | 6.105 × 8,8 % = 537,24 | 2.286,63 | 2.344,80 |
| Andalucía, Canarias, Madrid | (sin cambios) | | 2.406,20 / 2.319,51 / 2.140,78 | igual |

C. Valenciana, 120.000 € (4.900 € de cotizaciones): base 113.100; 19.264 + 13.100 × 27,35 % =
22.846,85 − 537,24 = **22.309,61** (2025: 23.302,50 − 549,45 = 22.753,05).

## Erratas forales de 2025 (2026-11-11)

Cotejo con el boletín de `params/2025/foral_pais_vasco.yaml` y `params/2025/estatal.yaml`:

- **Bizkaia, minoración**: 1.583 € (art. 77 NF 13/2013 en la redacción del art. 50 NF 10/2023,
  BOB 30-12-2023; la NF 3/2024 de Presupuestos para 2025 no toca el IRPF). Figuraba 1.615 €,
  que es la de 2026.
- **Bizkaia, menor de 6 años**: 386 € (art. 51 NF 10/2023 y ficha KA-01038 de la Hacienda Foral,
  «2025–2024»). El override de 394 € era la cifra de 2026: se quita.
- **Gran dependencia**: 2.040 € solo en Gipuzkoa (Modelo 109 de 2025). Bizkaia, 1.897 € (art. 53
  NF 10/2023; ficha KA-01510). Araba, 2.191,03 € (NF 19/2024).
- **Araba** (NF 19/2024, art. 2.Tercero, BOTHA 30-12-2024; la NF 3/2025 no los cambia):
  descendientes 734,80 / 909,70 / 1.532,30 / 1.811,70 / 2.366,10 €, +424,60 € por menor de 6 años
  y, regla nueva en R y JS (`incremento_6_a_15_anios`), +68,20 € de 6 a 15 años; ascendientes
  423,72 €; discapacidad 1.025,64 / 1.464,54 / 1.756,75 / 2.191,03 €; minoración 1.583 €
  (confirmada; los 200 € por núcleos de hasta 500 habitantes no se modelan). La NF 21/2025 no
  los actualiza en 2026.
- **DA 50.ª.3 LIRPF**: base máxima anual de 5.000 € y base acumulada de 15.000 € (figuraba
  15.000 como anual). El motor no calcula esta deducción.

| Caso (40.000 € de salario, 2.540 € de cotizaciones; hijos de 8 y 4 años), 2025 | Cuota íntegra | Minoración | Descendientes | Cuota líquida |
|---|---:|---:|---:|---:|
| Bizkaia | 8.762,80 | 1.583 | 668 + 827 + 386 = 1.881 | 5.298,80 |
| Araba | 8.762,80 | 1.583 | (734,80 + 68,20) + (909,70 + 424,60) = 2.137,30 | 5.042,50 |

Gran dependencia, mismo salario sin hijos: Bizkaia 8.762,80 − 1.583 − 1.897 = 5.282,80; Araba
8.762,80 − 1.583 − 2.191,03 = 4.988,77.

## Alquileres: tope de intereses y reparación; varias imputaciones (2026-11-12)

Datos que pide la calculadora completa. Tests en `tests/testthat/test-capital-inmobiliario.R`;
casos `formulario_completo_*` en `tools/validar_js.R`.

**Tope del art. 23.1.a.1.º LIRPF** (régimen común; fuente: BOE-A-2006-20764, art. 23, y Manual
Práctico de Renta 2025 de la AEAT, capítulo 4). Los intereses y demás gastos de financiación y
los de reparación y conservación no pueden superar, para cada inmueble, los ingresos íntegros;
el exceso se deduce en los cuatro años siguientes (no modelado). El resto de gastos (IBI,
comunidad, seguros, amortización) sí pueden dar rendimiento negativo.

| Caso | Ingresos | Intereses y reparación | Tope | Resto de gastos | Rendimiento neto |
|---|---:|---:|---:|---:|---:|
| Local | 6.000 | 9.000 | 6.000 | 1.000 | −1.000 |
| Vivienda (reducción 50 %) | 10.000 | 3.000 | 3.000 | 2.000 | 5.000 × 50 % = 2.500 |
| Dos inmuebles | 6.000 + 4.000 | 9.000 + 0 | 6.000 + 0 | 0 + 500 | 0 + 3.500 = 3.500 |

El tope es por inmueble: en el tercer caso el exceso de 3.000 € del primero no reduce el
rendimiento del segundo.

**Varias imputaciones (art. 85 LIRPF).** 100.000 € de valor catastral revisado (1,1 %) →
1.100 €; 50.000 € sin revisar (2 %) → 1.000 €. Total 2.100 €. En el caso
`formulario_completo_*`: 80.000 × 1,1 % + 30.000 × 2 % = 880 + 600 = 1.480 €.
## Rescate del plan de pensiones (2026-11-12)

Motor: `R/16_rescate_plan.R` (`dt12_en_plazo`, `rescate_plan`) ↔ `irpfsim.dt12EnPlazo`, `irpfsim.rescatePlan`;
la reducción va en `rn_trabajo_previo()` (campo `trabajo$prestacion_dt12`, solo régimen común).
Norma: LIRPF art. 17.2.a.3.º y DT 12.ª (BOE-A-2006-20764), plazos de la DT 12.ª.4 (Ley 26/2014).
Tests: `tests/testthat/test-rescate-plan.R`, `test/rescate.test.mjs`; validador: `dt12_*`, `rescate26_*`, `rescate25_*`.

**Caso 1. Madrid 2026, 66 años, cobra 75.000 € en capital, 30.000 de lo aportado hasta 2006.**

| Paso | Cuenta | Importe |
|---|---|---|
| Rendimiento íntegro computable | 75.000 − 40 % × 30.000 | 63.000,00 |
| Otros gastos (art. 19.2.f) | | −2.000,00 |
| Reducción del art. 20 | rendimiento > umbral | 0,00 |
| Base liquidable general | | 61.000,00 |
| Escala estatal sobre 61.000 | 1.182,75 + 930 + 2.250 + 4.588 + 225 | 9.175,75 |
| Menos mínimo (5.550 + 1.150 por más de 65) al 9,5 % | 6.700 × 9,5 % | −636,50 |
| Cuota íntegra estatal | | **8.539,25** |

**Caso 2. Plazos (DT 12.ª.4), cobro en 2026.** Jubilación en 2024: en plazo (2024 + 2 ≥ 2026). En 2023: fuera.
Jubilación entre 2011 y 2014: hasta el octavo año siguiente (2014 → 2022). Antes de 2011: hasta 2018.

**Caso 3. Formas de rescate (Madrid 2026, 65 años, 30.000 € hasta 2006 + 30.000 desde 2007, pensión de 15.000 €, jubilación en 2026, 5 años).**
Con 65 años cumplidos el mínimo del contribuyente es 5.550 + 1.150 = 6.700 € (criterio de la AEAT, ver «Edad de 65 y 75 años»; hasta el 25-11-2026 el motor no lo aplicaba con 65 justos y daba 16.547,61 / 18.474,42 / 21.530,60 €).
IRPF sin rescate: 0 (la reducción del art. 20 y el mínimo cubren la pensión).
- De una vez: 60.000 € con reducción de 12.000 → IRPF extra **16.333,44 €**.
- Mixto: 36.000 € el primer año (con la reducción) y 6.000 € los cuatro siguientes → **17.403,58 €**.
- Renta: 12.000 € al año durante 5 años, sin reducción → 5 × 4.091,96 = **20.459,80 €**. Cada año la pensión
  más la renta (27.000 €) supera el umbral de la reducción del art. 20 y la pierde: por eso repartir sale peor aquí.

País Vasco y Navarra: el rescate tiene reglas forales propias (integración del 60 % del primer cobro en capital,
con sus límites y su régimen transitorio). Quedan pendientes hasta comprobarlas en el BOB, el BOG, el BOTHA y el BON;
el motor no aplica la reducción en esos regímenes y la herramienta no los ofrece.

## País Vasco: vivienda, cuenta vivienda y colectivos (2026-11-14)

Norma: arts. 86 y 87 de la NF 13/2013 (Bizkaia), NF 3/2014 (Gipuzkoa) y NF 33/2013 (Araba),
en la redacción de la revisión fiscal de 2025 (NF 2/2025, 1/2025 y 3/2025). Fuente: fichas
KA-01027, KA-01508 y KA-01353 de la Hacienda Foral de Bizkaia (cuadros desde 01-01-2025).

- Alquiler: 20 % con 1.600 €; 35 % con 2.800 € si se tiene menos de 36 años a 31 de
  diciembre o se es familia numerosa, monoparental, discapacidad >= 65 % / dependencia o
  víctima de violencia.
- Compra: 18 % con 1.530 €; 23 % con 1.955 € para menores de 36 y colectivos.
- Cuenta vivienda (`cuenta_vivienda_aportaciones`): 18 % (23 % si menor de 36; el de los
  colectivos no se aplica), con una base anual de 8.500 € común con la compra.

| Caso | Cálculo | Deducción |
|---|---|---|
| `bi_cuenta_vivienda` (30 años, compra 4.000, cuenta 6.000) | 23 % × 4.000 = 920; base libre 8.500 − 4.000 = 4.500; 23 % × 4.500 = 1.035 | 1.955 € |
| `bi_alquiler_joven` (33 años, alquiler 9.000) | 35 % × 9.000 = 3.150 → límite | 2.800 € |
| `ss_fnum_compra_cuenta` (familia numerosa, compra 10.000, cuenta 3.000) | 23 % × 10.000 = 2.300 → 1.955 (agota la base de 8.500); cuenta: 0 | 1.955 € |
| `vi_cuenta_vivienda` (40 años, cuenta 5.000) | 18 % × 5.000 | 900 € |

No modelado: sin límite el año de la compra para menores de 36 (el motor no conoce el año de
compra), crédito fiscal de 36.000 € y, desde 2026, el tope de 68.000 € de base liquidable
para viviendas compradas o contratos de alquiler firmados desde ese año. Navarra no tiene
deducción por cuenta vivienda en vigor (solo régimen transitorio de compras anteriores).

## Forales: planes de pensiones, EPSV y rescate (2026-11-14)

### Reducción por aportaciones

- **País Vasco** (arts. 70 a 72 de las NF del IRPF): por persona, 5.000 € de aportaciones
  propias, 8.000 € de contribuciones empresariales y 12.000 € entre todas (10.000 € desde
  2026: art. 71 en la redacción de la NF 2/2025 de Bizkaia, NF 1/2025 de Gipuzkoa y NF 3/2025
  de Araba). Sin límite porcentual. `bi_epsv_tope`: 6.000 + 9.000 → mín(5.000 + 8.000;
  12.000) = 12.000 € (10.000 € en `bi_epsv_tope_2026`). `ss_epsv_pareja` (conjunta o
  individual): 4.000 € + (2.000 + 1.000) €.
- **Navarra** (art. 55.1.7.º TR IRPF; letra b´) de la LF 19/2021, BOE-A-2022-2067): por
  partícipe, el menor de 30 % de los rendimientos netos del trabajo y de actividades (50 % con
  más de 50 años) y 1.500 € más hasta 8.500 € de contribuciones empresariales. Antes el
  motor no aplicaba ninguna reducción. `nc_plan_55`: rendimiento 40.000 + 2.000 − 2.600 =
  39.400; 50 % = 19.700; límite 1.500 + 2.000 = 3.500 → base liquidable 35.900.
  `nc_plan_30pct`: 30 % × (4.000 − 260) = 1.122 → base 2.618. La letra a´) (30 % / 50 %)
  queda `provisional` (fuente secundaria).

### Rescate en capital

- **País Vasco** (arts. 18.a).3.ª y 19.2.a) de las NF; guía de la Hacienda Foral de Bizkaia):
  el primer cobro en capital se integra al 60 % hasta 300.000 € (reducción del 40 %). Desde
  2026, lo que procede de aportaciones anteriores puede seguir este régimen (el motor lo
  aplica). Ejemplo (Bizkaia, 2026, 80.000 € y 15.000 € de pensión): IRPF con 15.000 € = 0;
  con 15.000 + 60 % × 80.000 = 63.000 € → 16.237,80 € extra. En renta (5 × 16.000 €): 26.212 €.
  Mixto = hasta 300.000 € en capital y el resto en renta (`rescate25_ss_tope`: 300.000 € el
  primer año, reducción 120.000 €).
- **Navarra** (art. 17.2.b) en su redacción a 31-12-2017 y DT 25.ª, LF 16/2017,
  BOE-A-2018-801): 40 % de lo aportado hasta 2017, cobrado en capital el año de la
  contingencia o los dos siguientes (las contingencias anteriores a 2018, solo hasta 2020).
  `rescate26_nc_plazo` (contingencia 2025): reducción 16.000 €; `rescate26_nc_fuera`
  (contingencia 2022): sin reducción.

## Alquiler de vivienda: porcentajes de params; fecha de transmisión por defecto (2026-11-23)

Deudas de la auditoría (`auditoria/fase0-2026-11-18.md`, sección A). Tests en
`tests/testthat/test-alquiler-params-fecha-transmision.R` y `test/motor.test.mjs`; casos
`alquiler_*` y `dt9_sin_fecha_*` en `tools/validar_js.R`. Ningún resultado de 2025 cambia.

**Porcentajes del alquiler de vivienda.** El motor JS los lee ahora de params, como el R:
`estatal.capital_inmobiliario.reduccion_arrendamiento_vivienda` (régimen común, art. 23.2
LIRPF) y `capital_inmobiliario` del bloque común del País Vasco (bonificación sobre ingresos
íntegros). Ingresos 10.000 €, gastos financieros 1.000 € y otros gastos 1.000 €:

| Régimen | Tipo | Porcentaje | Rendimiento neto |
|---|---|---:|---:|
| Común | general (o desconocido) | 50 % | 8.000 × 50 % = 4.000 |
| Común | zona tensionada con bajada de renta | 90 % | 8.000 × 10 % = 800 |
| Común | primer alquiler joven o Administración | 70 % | 8.000 × 30 % = 2.400 |
| Común | rehabilitación reciente | 60 % | 8.000 × 40 % = 3.200 |
| País Vasco | vivienda habitual (por defecto) | 30 % | 10.000 × 70 % − 1.000 = 6.000 |
| País Vasco | zona tensionada / programas públicos | 70 % | 10.000 × 30 % − 1.000 = 2.000 |
| País Vasco | otro | 20 % | 10.000 × 80 % − 1.000 = 7.000 |

**Fecha de transmisión por defecto (DT 9.ª).** Si falta `fecha_transmision`, el prorrateo de
la ganancia anterior al 20-01-2006 toma el 31-12 del ejercicio de los parámetros (el del
hogar), en lugar del 31-12-2025 fijo. Acción cotizada comprada el 01-06-1990 por 10.000 € y
vendida por 50.000 € (ganancia 40.000 €): a 31-12-1996 son 7 años (6,58 redondeado al alza),
exceso 5 × 25 % = 100 %, así que se abate toda la parte anterior al 20-01-2006 (5.712 días
desde la compra).

| Ejercicio | Días hasta el 31-12 | Días desde el 20-01-2006 | Ganancia computable |
|---|---:|---:|---:|
| 2025 | 12.997 | 7.285 | 40.000 × 7.285 / 12.997 = 22.420,56 |
| 2026 | 13.362 | 7.650 | 40.000 × 7.650 / 13.362 = 22.900,76 |

En 2026 el resultado cambia: con la fecha fija salían 22.420,56 €.

## Navarra, tanda 2 (2026-12-03)

Deducciones de la cuota que faltaban en Navarra (2025; 2026 hereda). Fuente: BOE, texto
consolidado del DFL 4/2008 (TR IRPF Navarra), y Hacienda Foral de Navarra, Manual teórico de
la campaña de 2025. Tests en `tests/testthat/test-navarra-tanda2.R`; casos `nc_*` de la
sección 15h y siguientes de `tools/validar_js.R`. En todos, sueldo sin cotizaciones: la base
liquidable es el sueldo.

### Grupo 1: cuidado de familiares, sindicatos, partidos y límite del 25 %

- **Cuidado de familiares (art. 62.9.c; manual, págs. 231 y 232).** 75 % de las cuotas de
  empleador por la persona empleada del hogar. Madre sola con un hijo de 5 años que paga
  3.000 €: 0,75 × 3.000 = **2.250 €** (`nc_cuidado_monoparental`). En pareja con el hijo, la
  mitad cada uno: **1.125 €** y **1.125 €**; en conjunta, **2.250 €**. Pareja sin hijos en la que
  solo uno tiene 65 años o más (70 años): ese deduce el total, **2.250 €**, aunque pague el
  otro, y el otro 0 (`nc_cuidado_pareja_mayor`). Con un hijo de 16 años y nadie mayor: 0.
- **Cuotas sindicales (art. 62.6) y partidos (art. 62.8; manual, pág. 252).** 15 % con 600 € de
  base. Sindicato 300 → **45 €**; 800 → 0,15 × 600 = **90 €**. Partidos 200 → **30 €**; 1.000 →
  **90 €** (`nc_sindicato_partidos`: 90 + 30). Sin rendimientos del trabajo, sin deducción
  sindical.
- **Límite conjunto del 25 % (art. 64.1).** Base liquidable 20.000 €: cupo de bases 5.000 €.
  Donación de 6.000 € y 600 € de sindicato: primero la del mayor porcentaje, la donación:
  0,25 × 5.000 = **1.250 €**; el sindicato ya no cabe: 0 (`nc_limite25_donativos`). La norma no
  fija el orden entre deducciones: el motor toma el más favorable. `nc_sindicato_pareja_conjunta`
  comprueba la paridad R ↔ JS con dos sujetos pasivos y las dos modalidades.

### Grupo 2: mecenazgo, renovables, vehículos, recarga y límite del 25 %

Todas estas bases comparten el cupo del 25 % de la base liquidable (art. 64.1); se llenan
primero las de mayor porcentaje.

- **Mecenazgo (DFL 2/2023; manual, págs. 251 y 252).** 400 € → 0,80 × 250 + 0,40 × 150 =
  **260 €** (`nc_mecenazgo`); 100 € → **80 €**.
- **Renovables (art. 62.12; manual, pág. 255).** Fotovoltaica con batería de 8.000 €: 15 + 10
  (sin emisiones) + 10 (batería) = 35, con tope del 30 %. Base liquidable 34.000 € (cupo 8.500):
  0,30 × 8.000 = **2.400 €** (`nc_renovables_bateria`). Con base liquidable 20.000 € (cupo
  5.000): 0,30 × 5.000 = **1.500 €**. Sin incrementos: 0,15 × 8.000 = 1.200 €.
- **Vehículos (art. 62.13; manual, págs. 256 y 257).** Eléctrico de 40.000 € (base máxima
  35.000 €). Rentas de 40.000 €: 30 % y cupo de 10.000 €: **3.000 €**. Rentas de 24.000 €
  (≤ 30.000): 35 % y cupo de 6.000 €: **2.100 €** (`nc_vehiculo_rentas_bajas`). Ciclomotor de
  12.000 € (base máxima 5.000 €) con rentas de 29.000 €: 0,35 × 5.000 = **1.750 €**. Híbrido
  enchufable de 40.000 € con 5.000 € de ayuda y rentas altas: 0,05 × (35.000 − 5.000) =
  **1.500 €** (la ayuda se resta después del tope). En pareja, el límite de rentas es de 60.000 €
  para la unidad familiar (`nc_vehiculo_pareja`: 25.000 + 30.000 = 55.000 → 35 %). El ejemplo de
  la ficha usa rentas de 45.000 € con base liquidable de 40.000 € (rentas exentas); el motor no
  modela las exentas y el test usa un sueldo de 40.000 €, con el mismo resultado.
- **Recarga (art. 62.14; manual, pág. 257).** 1.500 € a 7,4 kW: 0,17 × 1.500 = **255 €**. 6.000 €
  a 11 kW: 0,17 × 5.000 = **850 €** (`nc_recarga`). 1.000 € a 3,7 kW: 0,15 × 1.000 = 150 €.
- **Límite del 25 % con mecenazgo y vehículo.** Base liquidable 20.000 € (cupo 5.000 €):
  mecenazgo de 250 € al 80 % = **200 €**; el vehículo eléctrico (rentas de 20.000 €, 35 %) entra
  con los 4.750 € que quedan: 0,35 × 4.750 = **1.662,50 €** (`nc_limite25_mecenazgo_vehiculo`).
  La ficha lo calcula al 30 % (rentas de más de 30.000 €): 200 + 0,30 × 4.750 = 1.625 €.

### Grupo 3: viudedad y prestación por nacimiento (cuota diferencial, reembolsables)

- **Viudedad (art. 68.A; manual, págs. 286 y 287).** Diferencia hasta 14.490 €.
  - **O25** (manual, pág. 287): viudedad con complemento a mínimos, menor de 60 años (mínima
    9.275 €): 14.490 − 9.275 = **5.215 €** (`nc_viudedad_o25`). Con 60 a 64 años (11.452 €):
    **3.038 €**.
  - Sin complemento, 62 años y 11.000 € (por debajo de la mínima, 11.452 €): **0**.
  - Sin complemento, 62 años, 13.000 € y 8.000 € de intereses: deducción 1.490 €; rentas
    21.000 + 1.490 = 22.490, exceso sobre 21.619,59 = 870,41 → **619,59 €** (`nc_viudedad_limite`).
  - SOVI de 7.840 € a los 70 años: 14.490 − 7.840 = **6.650 €**; sus rentas más la deducción
    (14.490) no pasan del límite. En pareja (`nc_viudedad_sovi_pareja`), el límite es de
    28.980 € para la unidad familiar: 7.840 + 15.000 + 6.650 = 29.490, exceso 510 → 6.140 €.
  - Estado `provisional`: no se modelan los días parciales, la renta garantizada o el IMV, el
    Impuesto sobre el Patrimonio ni la suma con otras pensiones.
- **Prestación por nacimiento y cuidado de menor (art. 68 quater; manual, pág. 286).**
  - **O20** (manual, pág. 53): sueldo de 18.000 € y 3.360 € de prestación (rentas 21.360 €):
    0,25 × 3.360 = **840 €** (`nc_nacimiento_o20`).
  - 6.000 € con rentas de 45.000 €: 25 − 10 × 15.000 / 30.000 = 20 % → **1.200 €**. Con
    47.000 € (`nc_nacimiento_rentas_altas`): 25 − 10 × 17.000 / 30.000 = 19,33 % → 1.159,80 €.
  - Estado `provisional`: el tope de la base (prestación máxima de la Seguridad Social por
    hijo) no está cuantificado en el manual y no se aplica.

### Grupo 4: vivienda comprada de 2013 a 2017 y eficiencia energética del edificio

- **Vivienda comprada de 2013 a 2017 (DT 17.ª y 24.ª; manual, págs. 236 y 237).** Mismos
  porcentajes que la DT 15.ª (15 / 18 / 30 %) y la misma base máxima (7.000 € en individual,
  15.000 € en conjunta), compartida con ella. Solo si la suma de bases imponibles general y del
  ahorro, menos las pensiones compensatorias, es **inferior** a 24.000 € (27.000 € con uno o dos
  descendientes, 30.000 € con tres o más, familia numerosa o monoparental; el doble en conjunta).
  - Intereses de 23.900 € y 8.000 € pagados: 15 % de 7.000 = **1.050 €** (`nc_vivienda_intermedia`).
    Con 24.000 € justos: **0**.
  - Un hijo de 8 años con discapacidad del 33 %: límite 27.000 + 1.500 = 28.500; con 28.000 € de
    intereses, **1.050 €** (`nc_vivienda_intermedia_hijo_disc`).
  - Base compartida: 5.000 € de la vivienda anterior a 2013 (15 % = 750 €) y 4.000 € de la de
    2013-2017, que solo tiene 2.000 € de base libre: **300 €** (`nc_vivienda_base_compartida`).
  - Estado `provisional`: no se modelan el límite de 120.000 / 240.000 € para el conjunto de
    periodos ni la exigencia de vivienda protegida en las compras de 2016 y 2017.
- **Eficiencia energética del edificio (DA 65.ª; manual, págs. 277 y 278).** 60 % de lo pagado,
  con 5.000 € de base al año; se aplica detrás de la cuota líquida y hasta ella.
  - Sueldo de 40.000 € y 8.000 € pagados: 0,60 × 5.000 = **3.000 €** (`nc_eficiencia_edificio`).
  - Estado `provisional`: no se modelan la base acumulada de 15.000 €, el arrastre del exceso a
    cuatro años ni la resta de subvenciones exentas.

## Andalucía al 100 % (2026-12-06)

Deducciones autonómicas de Andalucía que faltaban (2025; 2026 hereda: el texto consolidado de la
Ley 5/2021 no cambia del 31-12-2025 a hoy en los arts. 9 a 22 quater). Fuente: BOE, texto
consolidado de la Ley 5/2021 de Tributos Cedidos (`BOE-A-2021-17915`, versión `p=20251231`).
La sede de la AEAT no responde desde la red de la sesión: sin contraste con el Manual. Tests en
`tests/testthat/test-ded-andalucia.R`; casos `an_*` de la sección 5n0a de `tools/validar_js.R`.
Base imponible = sueldo − cotizaciones − 2.000 € de otros gastos (art. 19.2.f LIRPF).

- **Alquiler de víctimas de violencia doméstica o de terrorismo (art. 10.1).** Con cualquier
  edad. 45 años, 22.000 € de sueldo y 1.397 € de cotizaciones: base 18.603 € (≤ 25.000). 15 % de
  6.000 € de alquiler = **900 €** (límite 1.200 €) (`an_victima_varias`). Sin la condición de
  víctima, con 45 años: 0. «Mayores de 65 años» se lee como 65 cumplidos, igual que el mínimo
  por edad (art. 57 LIRPF).
- **Defensa jurídica laboral (art. 21).** El 100 % de lo pagado, hasta 200 €: 350 € → **200 €**.
- **Donativos ecológicos (art. 22).** 10 %, límite 150 €: 800 € → **80 €**.
- **Inversión en sociedades (art. 20).** 20 % con 4.000 € de límite: 30.000 € → 6.000 → **4.000 €**.
  Si la crean o participan universidades o centros de investigación, 50 % con 12.000 €: 10.000 €
  → **5.000 €**. Las cuatro en el mismo caso (`an_victima_varias`).
- **Vivienda habitual protegida o de menores de 35 años (art. 9).** 6 % de lo pagado en el año,
  con 9.040 € de base máxima; suma de bases imponibles ≤ 25.000 / 30.000 €.
  - 30 años, 24.000 € de sueldo, 12.000 € pagados: 0,06 × 9.040 = **542,40 €** (`an_vivienda_joven`).
  - 40 años, vivienda protegida, 6.000 €: 0,06 × 6.000 = **360 €** (`an_vivienda_protegida`).
  - 40 años sin vivienda protegida: 0. Con 30.000 € de sueldo (base 26.095 €): 0.
  - Estado `provisional`: la ley no limita la fecha de compra y la base máxima se aplica por
    declaración; falta contrastarlo con el Manual de la AEAT.
- **Nacimiento frente a familia numerosa (art. 11.5).** Son incompatibles: se aplica la opción
  de mayor importe. Madre sola con un recién nacido y dos hijos más, 20.000 € de sueldo:
  nacimiento 200 € frente a familia numerosa especial 200 + 200 = 400 € → **400 €** de familia
  numerosa, sin la de nacimiento (`an_nacimiento_fn_especial`). Con familia numerosa general,
  200 frente a 200: empate, se aplica la de nacimiento, **200 €**.
- **Adopción internacional (art. 12).** 600 € por hijo, a partes iguales entre los dos
  progenitores; ese hijo no da además la de nacimiento (art. 11.5). Pareja con un hijo adoptado
  en el extranjero y otro nacido en el año: en individual, **300 €** de adopción y **100 €** de
  nacimiento cada uno; en conjunta, **600 €** y **200 €** (`an_adopcion_internacional`).
- **Cónyuge o pareja con discapacidad ≥ 65 % que no declara (art. 17).** 100 €, base ≤ 25.000 /
  30.000 €. Sueldo de 22.000 € (base 18.603 €) y cónyuge sin rentas con discapacidad del 65 %:
  en individual, **100 €** (el cónyuge no está obligado a declarar, art. 96 LIRPF); en conjunta
  el cónyuge también es contribuyente y se aplica la del art. 16, **150 €**, que excluye esta
  (art. 17.3) (`an_conyuge_discapacidad`). Si el cónyuge cobra 16.000 € de dos pagadores (el
  segundo, 3.000 € > 1.500 €), está obligado a declarar (límite de 15.876 €): **0**
  (`an_conyuge_discapacidad_declara`).

## Navarra: cierre de provisionales (2026-12-06)

Fuentes: texto consolidado del DFL 4/2008 en el BOE (art. 68 en la versión de 31-12-2024 y la de
LF 17/2025; art. 68 quinquies en la versión de 29-12-2023; DA 65.ª; DT 17.ª en la versión de
2019; art. 62.1 y 75 a 31-12-2017), manual teórico de la campaña de 2025 de Hacienda Foral y las
cuantías mínimas de pensiones de 2025 (RDL 1/2025, BOE-A-2025-1560) y 2026 (RDL 3/2026,
BOE-A-2026-2548). Tests: `tests/testthat/test-navarra-cierre.R`; casos `nc_*` nuevos en
`tools/validar_js.R`.

**Vivienda, límite de 120.000 € de bases (art. 62.1.c).** Intereses 20.000; DT 15.ª 5.000;
intermedia 4.000; bases previas 117.000. Hueco 120.000 − 117.000 = 3.000 → DT 15.ª: 15 % ×
3.000 = **450**; la intermedia ya no cabe (0). Solo intermedia (intereses 23.900, previas
118.500): 15 % × 1.500 = **225**. Conjunta (30.000 + 30.000; previas 119.000 cada uno):
hueco 240.000 − 238.000 = 2.000 → **300**.

**Eficiencia energética (DA 65.ª.3).** Pagos 3.000 + pendiente de años anteriores 4.000 = 7.000
→ tope anual 5.000 → 60 % = **3.000**. Pagos 8.000 y subvención exenta 1.000: (5.000 − 1.000) ×
60 % = **2.400**. Pagos 8.000 y bases previas 13.000: quedan 2.000 → **1.200**. Conjunta, 6.000
cada uno: 5.000 + 5.000 → **6.000**.

**Emancipación (68 quinquies).** Rentas = parte general de la base imponible: sueldo 18.000 +
intereses 10.000 → 18.000 ≤ 22.000 → 12 × min(300, 280) = **3.360**. Con 25.000 este año pero
20.000 en el ejercicio de referencia: **3.360**; con 23.000 de referencia: 0. Dos titulares,
650 €/mes: 50 % = 325 > límite del C.7; en 2025 el límite que se divide es 250 → 125 × 12 =
**1.500**; en 2026, 280 → **1.680**. Con 400 €/mes: 200 / 2 × 12 = **1.200**.

**Jubilación (68.B).** Con complemento a mínimos la deducción es 14.490 − mínima de la clase
(12.241,60, 65 años o más sin cónyuge) = **2.248,40** (antes el motor restaba la pensión
declarada). 6.000 cobrados en 182 días: se eleva a 12.032,97 < mínima → base 12.241,60;
2.248,40 × 182 / 365 = **1.121,12**. Todo el año con 73 días de renta garantizada: 2.248,40 ×
292 / 365 = **1.798,72**. B.2 con Patrimonio: 0. SOVI de vejez 7.840: 14.490 − 7.840 = **6.650**.
2026: 15.400 − 13.106,80 = **2.293,20**; en 2026 con Patrimonio: 0 (norma general C.1).
Cónyuge a cargo: mínima 15.786,40 > 14.490 → 0.

**Viudedad (68.A).** Con cargas familiares: mínima 15.786,40 > 14.490 → 0. 2026, menor de 60 con
complemento: 15.400 − 9.931,60 = **5.468,40**; con 10.000 € de intereses: 19.931,60 + 5.468,40 −
21.619,59 = 3.780,41 de exceso → **1.687,99**. En 2025 el A.1 no tiene límite: **5.215** con los
mismos intereses.

## Deducciones de familia compartidas (2026-12-06)

Acogimiento de menores, acogimiento de mayores, adopción internacional y enfermedad celíaca en
varias comunidades, con las piezas que ya usaban Madrid y Andalucía (`fija_por_hijo` con
`solo_hijos_con`, `fija_por_unidad`, `fija_por_persona_flag`). Texto consolidado del BOE, vigente
en 2025 y sin cambios en 2026. En individual con dos progenitores, a partes iguales.
Tests: `tests/testthat/test-ded-<comunidad>.R`; casos R ↔ JS: `fam_*` en `tools/validar_js.R`.

- **Acogimiento de menores.** Importe por cada menor con `acogimiento_familiar`:
  Asturias 500 € (art. 13), Canarias 330 € (art. 11 bis; `provisional`, sin el prorrateo por días),
  Extremadura 250 € (art. 4), Galicia 300 € (art. 5.Cuatro) y La Rioja 300 € (art. 32.4). Pareja
  con dos menores acogidos en Canarias: en individual 2 × 330 / 2 = **330 €** cada uno; en
  conjunta **660 €**. Extremadura con uno: **125 €** / **250 €**.
- **Cantabria (art. 2.5).** 240 € por menor con un máximo de 1.200 €: dos menores, **480 €**;
  seis, 6 × 240 = 1.440 → **1.200 €**.
- **Castilla-La Mancha (arts. 7 y 8).** Menores: 500 € el primero y 600 € los siguientes; mayores
  de 65 o con discapacidad acogidos: 600 € por persona. Bases imponibles ≤ 12.500 / 25.000 €.
  Madre sola con dos menores acogidos y una persona mayor acogida, sueldo de 15.000 €, en
  individual: 500 + 600 = **1.100 €** y **600 €**. Con 20.000 € la base imponible es 15.570,05 €
  > 12.500 €: **0**.
- **Acogimiento de mayores.** Murcia (art. 1.Doce) 600 € por persona mayor de 65 o con
  discapacidad (`personas_acogidas_mayores`): pareja, en individual **300 €** cada uno; en
  conjunta **600 €**. Asturias (art. 3) 500 € solo por mayores de 65 sin parentesco hasta el
  tercer grado (campo propio `personas_acogidas_mayores_65`), bases imponibles ≤ 26.000 /
  37.000 €: sueldo de 25.000 € → **500 €**; 32.000 € → **0**.
- **Adopción internacional.** Aragón 600 € (art. 110-4; `provisional` por la fiscalidad
  diferenciada) y Asturias 1.500 € (art. 9), compatibles con la de nacimiento. Pareja asturiana
  con un hijo adoptado en el extranjero y un menor acogido: en individual **750 €** + **250 €**;
  en conjunta **1.500 €** + **500 €**.
- **Enfermedad celíaca en La Rioja (art. 32.20, desde el 1-1-2025).** 250 € por persona de la
  unidad familiar (el contribuyente, su cónyuge y quienes dan el mínimo por descendientes o
  ascendientes). Declarante y un hijo celíacos: en individual 2 × 250 / 2 = **250 €** cada uno;
  en conjunta **500 €**.

## Deducciones de vivienda compartidas (2026-12-06)

Compra o intereses de la vivienda de jóvenes y alquiler por colectivos, cargados del texto consolidado
del BOE en su versión de 2025 (fuente y artículo en cada entrada de `params/2025/autonomico.yaml`).
Un declarante soltero con rendimientos del trabajo; las bases son las que da el motor. Tests en
`tests/testthat/test-ded-{clm,murcia,larioja,extremadura,valenciana,baleares,asturias}.R`; casos
`viv_*` en `tools/validar_js.R`.

| Caso | Datos | Cálculo a mano | Deducción |
|---|---|---|---|
| CLM, art. 9 quáter | 40 años, 18.000 € brutos, 1 hijo, monoparental, alquiler 5.000 € | base imponible 11.063,75 − mínimo por descendientes 2.400 = 8.663,75 <= 12.500; 15 % × 5.000 = 750 → límite 500; la de familia monoparental (200 €) es incompatible (art. 13.3.b) y es menor | 500,00 |
| CLM, art. 9.2.a | 30 años, 14.000 €, municipio de 2.000 hab., alquiler 4.000 € | 20 % × 4.000 = 800 → límite 612 (frente a 500 € del 9.1: se aplica la mayor, art. 13.3.f) | 612,00 |
| CLM, art. 12.b | 35 años, 30.000 €, intereses 800 € (hipoteca variable, primera vivienda) | base imponible 26.095: entre 12.500 y 27.000 → 100 % de 800 con límite 100 | 100,00 |
| Murcia, art. 1.Uno | 38 años, 30.000 €, vivienda nueva, pagos 8.000 € | base 26.095 < 40.000; 5 % × min(8.000; 9.040) = 400 → límite 300 | 300,00 |
| Murcia, art. 1.Quince | familia numerosa especial, pagos 7.000 € | 15 % × min(7.000; 5.000) | 750,00 |
| La Rioja, art. 32.11 | 30 años, 20.000 €, pagos 10.000 € | base liquidable 15.567,91 <= 18.030; 15 % × min(10.000; 9.000) | 1.350,00 |
| Extremadura, art. 8.4 | 30 años, 24.000 €, municipio de 1.500 hab., primera vivienda, pagos sin intereses 6.000 € | base 20.476 <= 28.000 (art. 12 bis); 5 % × 6.000 | 300,00 |
| Extremadura, art. 11 quater | mismo hogar, intereses 1.200 € | 25 % × min(1.200; 1.000) | 250,00 |
| Extremadura, art. 8.5 | víctima del terrorismo de 50 años, 15.000 €, vivienda protegida, pagos 12.000 € | base 4.745 <= 19.000; 3 % × min(12.000; 9.040) | 271,20 |
| Extremadura 2026, arts. 8.4 y 12 bis.a | familia numerosa en municipio de 1.500 hab., 60.000 € | sin límite de renta: 10 % × 6.000; intereses 25 % × 1.000 | 600,00 y 250,00 |
| C. Valenciana, letras k y ñ | 30 años, 32.000 €, primera vivienda, pagos sin intereses 10.000 €, alquiler por traslado 3.000 € | base liquidable 27.967: factor 1 − 967 / 3.000 = 0,677667; k: 5 % × 10.000 × factor = 338,83; ñ: 10 % × 3.000 = 300 → límite 224 × factor = 151,80 | 338,83 y 151,80 |
| Illes Balears, art. 4 quinquies | 35 años, 30.000 €, alquiler por traslado a otra isla 4.000 € | base 26.095 <= 33.000; 15 % × 4.000 = 600 → límite 440 | 440,00 |
| Asturias, art. 6 | vivienda protegida, pagos 7.000 € | año de la compra: hasta 5.000; años siguientes: hasta 1.000 | 5.000,00 / 1.000,00 |

## Cotejo de deducciones de Asturias, Cantabria, La Rioja, Illes Balears y Aragón (2026-12-06)

Cada deducción de estas cinco comunidades cotejada con el texto consolidado del BOE a 31-12-2025
y con el Manual Práctico de Renta 2025 de la AEAT (parte 2). Tests:
`tests/testthat/test-ded-<comunidad>.R`; casos R ↔ JS: los que siguen al comentario «Cotejo con
el BOE y el Manual 2025» en `tools/validar_js.R`.

### Asturias (DL 2/2014)

Todos los límites de renta son sobre la base imponible (0435 + 0460): `suma_bases: imponibles`.

- **Gastos de 0 a 3 años (art. 14 bis) frente a cuidado de descendientes hasta 25 (art. 14
  duodecies).** Son incompatibles por descendiente. La de 0 a 3 da como mucho 500 € por hijo
  (base ≤ 26.000 / 37.000 €) y la de hasta 25 da 600 € por hijo (base ≤ 35.000 / 45.000 €):
  siempre gana la segunda. Madre sola, sueldo de 22.000 €, un hijo de 1 año con 4.000 € de
  guardería: 15 % × 4.000 = 600 → 500 €, frente a **600 €**: se aplica la de 600 €.
- **Familia equiparada a numerosa (art. 11.1, párrafo 2.º).** Uno o dos ascendientes con dos
  hijos, base ≤ 35.000 / 45.000 €: **1.000 €**, en el mismo grupo que la familia numerosa general
  (con título y dos hijos, 1.000 € una sola vez).
- **Arrendamiento (art. 7).** 10 % con 500 €; 30 % con 1.500 € para jóvenes de hasta 35 años
  (también el año en que se cumplen 36), familias numerosas o monoparentales y residentes en
  concejos en riesgo de despoblamiento; se aplica la mayor. 36 años y 6.000 € de alquiler: 30 % =
  1.800 → **1.500 €**. Familia numerosa de 45 años con 4.000 €: **1.200 €**.
- **Nacimiento del 2.º hijo y siguientes en concejo en riesgo de despoblamiento (art. 14
  quater).** 300 € por hijo con base ≤ 35.000 / 45.000 € (antes, sin límite de renta). Madre sola
  con sueldo de 30.000 €: **300 €**; con 55.000 €: **0**.
- **Caso R ↔ JS `as_equiparada_alquiler_concejo`.** Madre sola de 38 años en concejo en riesgo de
  despoblamiento, sueldo de 28.000 € (base 24.222 €), 4.800 € de alquiler, un hijo nacido en el
  año (2.000 € de guardería) y otro de 6 años: equiparada **1.000 €**, monoparental **500 €**,
  hasta 25 años 2 × 600 = **1.200 €** (la de 0 a 3, 300 €, o 600 € con la variante de concejos, cede), alquiler 30 % × 4.800 =
  **1.440 €** y nacimiento del segundo hijo **300 €**: 4.440 €.

### Cantabria (DL 62/2008)

Redacción del art. 2 vigente en 2025 (la Ley 5/2026 cambió después los apartados 1.a, 7 y 10).
Los límites de renta son sobre la **base liquidable** (0500 + 0510) menos el mínimo personal y
familiar (0520): nueva puerta `base_gate: liquidable_menos_minimo` (R y JS); antes se usaba la
base imponible menos el mínimo, que no tiene en cuenta las reducciones (planes de pensiones,
tributación conjunta).

- **Nacimiento o adopción (art. 2.10).** 1.400 € por hijo nacido desde el 1-1-2024, el año y los
  dos siguientes: en 2025 solo los nacidos en 2024 y 2025 (ventana de 2 años; en 2026, de 3). Un
  hijo de 2 años en 2025 (nacido en 2023): **0**.
- **Enfermedad (art. 2.7).** Límite de 500 € en individual y **700 €** en conjunta (faltaba el de
  conjunta): 10 % de 8.000 = 800 → **700 €**.
- **Arrendamiento (art. 2.1).** 10 % con 300 € (600 € en conjunta), menores de 36, de 65 o más o
  con discapacidad ≥ 65 %, si el alquiler supera el 10 % de la renta; **sin límite de renta** (el
  de 22.946 / 31.485 € no está en la norma). Sueldo de 40.000 € (base 35.460 €): con 5.000 € de
  alquiler, **300 €**; con 3.000 € (no llega a 3.546 €), **0**.
- **Caso R ↔ JS `cb_liquidable_menos_minimo`.** Monoparental de 30 años, sueldo de 46.000 €,
  4.000 € al plan de pensiones, un hijo de 5 años, 6.000 € de alquiler; en conjunta la base
  liquidable es 37.429 € y el mínimo autonómico 7.950 €: 29.479 € < 31.485 € → monoparental
  **200 €** (con la base imponible no entraba); alquiler 10 % × 6.000 = **600 €** (límite de
  conjunta).
- **Alquiler con discapacidad (art. 2.1.a, cotejo del 2026-12-07).** Solo una discapacidad
  igual o superior al 65 % exime del requisito de edad (clave `exime_edad_discapacidad_grado`).
  Caso R ↔ JS `cb_alquiler_disc_33`: 50 años, discapacidad del 33 al 64 %, sueldo de 40.000 € y
  5.000 € de alquiler: no tiene menos de 36 ni 65 o más, y su grado no le exime → **0**. Con
  un 65 % o más: 10 % × 5.000 = 500 → **300 €**.
- **Municipio en riesgo de despoblamiento en conjunta (art. 2.11.5).** «La cuantía de la
  deducción será aplicable por cada uno de los contribuyentes que cumpla los requisitos»: el
  límite de 500 € va por cada contribuyente menor de 40 años (clave `por_declarante_en_conjunta`
  en las de % de cuota). Caso R ↔ JS `cb_despoblamiento_pareja`: pareja de 30 y 35 años, 40.000 €
  cada uno, en conjunta: 20 % de la cuota íntegra autonómica pasa de 1.000 € → **1.000 €**
  (2 × 500). Si uno tiene 45 años: **500 €**.
- **Extras de Cantabria (2026-12-07).** Claves nuevas del motor (R y JS):
  `incremento_limite_discapacidad_65` (el límite sube por cada contribuyente con discapacidad
  ≥ 65 %), `campos_adicionales` (otros campos que suman a la base), `limite_compartido: {clave,
  importe}` (tope común de varias deducciones, por unidad familiar) y `base_max_compartida: {clave,
  pct_base_liquidable, con_donativos_estatales}` (tope común de bases, con la de los donativos del
  art. 68.3 LIRPF).
  - Enfermedad (art. 2.7): 10 % × 8.000 = 800 → **500 €**; con discapacidad ≥ 65 %, **600 €**.
  - Obras de mejora (art. 2.3): 15 % × (4.000 de 2025 + 4.000 pendientes de 2024) = 1.200 →
    **1.000 €**; con discapacidad ≥ 65 % el límite es 1.500 → **1.200 €**.
  - Libros e idiomas (art. 2.13): libros 100 % × 150 = **150 €**; idiomas 15 % × 1.000 = 150, pero
    el tope conjunto es de 200 € → **50 €**.
  - Economía social (art. 2.12): inversión 20 % × 10.000 = **2.000 €**; donaciones para la
    actividad 50 % × 4.000 = 2.000 → quedan **1.000 €** hasta 3.000; las de fomento, **0**.
  - Donativos (art. 2.4): la base autonómica más la de los donativos estatales no pasa del 10 % de
    la base liquidable. Con 5.000 € de donativos estatales y base liquidable BL, la de 1.000 € a
    fundaciones de Cantabria queda en 0,10 × BL − 5.000 y deduce el 15 % de eso.
  - Caso R ↔ JS `cb_extras_completos`: todo lo anterior en una misma declaración (45 años,
    discapacidad ≥ 65 %, sueldo de 22.000 € y 500 € de donativos estatales).

### La Rioja (Ley 10/2017)

- **Límite de renta (arts. 32.6, 9, 10 y 12).** Base liquidable **general** (0500) ≤ 18.030 /
  30.050 € y base liquidable del ahorro ≤ 1.800 €: nueva puerta `base_gate: liquidable_general`
  (R y JS; la liquidable total menos la del ahorro). La de 0 a 3 años en escuelas infantiles
  (32.6) no llevaba límite de renta: madre sola con sueldo de 18.000 € y 2.000 € de escuela,
  20 % = **400 €**; con 26.000 €, **0**.
- **Variantes de pequeños municipios y monoparentales.** Alquiler de menores de 36: 10 % con
  300 €, o 20 % con 400 € en pequeño municipio. Internet: 30 %, o 40 % para jóvenes monoparentales
  o en pequeño municipio. Luz y gas: 15 %, 20 % en pequeño municipio, 25 % para jóvenes
  monoparentales. Se aplica la mayor (`grupo`).
- **Parto múltiple (art. 32.1).** 60 € más por cada hijo: gemelos, primer y segundo hijo, 600 +
  750 + 2 × 60 = **1.470 €** (el motor ya admite `importe_multiple` con `importes_por_orden`).
- **Caso R ↔ JS `ri_monoparental_pequeno_municipio`.** Madre sola de 31 años en pequeño municipio,
  sueldo de 17.500 € (base liquidable general 9.776,75 €), gemelos nacidos en el año (1.500 € de
  escuela infantil), 4.500 € de alquiler, 400 € de internet y 900 € de luz y gas: nacimiento
  **1.470 €**, escuela 20 % × 1.500 = **300 €**, alquiler 20 % × 4.500 = 900 → **400 €**,
  internet 40 % × 400 = **160 €**, luz y gas 25 % × 900 = **225 €** y 0-3 en pequeño municipio
  2 × 1.200 = **2.400 €**.

### Illes Balears (DL 1/2014)

Importes del Manual de 2025 (la Ley 4/2026 sube, por ejemplo, los de nacimiento para 2026: no
aplicados). Límites sobre la base imponible total (0435 + 0460). Cada deducción con importes
incrementados va como variantes de un `grupo` (se aplica la mayor):

- **Arrendamiento (art. 3 bis).** 15 % con 530 € (menores de 36); 20 % con 650 € (menores de 30,
  discapacidad ≥ 33 %, familia numerosa, monoparental con 2+ hijos). Límites 33.000 / 52.800 €;
  39.600 / 63.360 € (familia numerosa general o monoparental con 2+ hijos); 42.900 / 68.640 €
  (especial). Ya no se aplica a mayores de 65 que trabajan (la norma exige que no ejerzan
  actividad; el dato no está en el formulario). Menor de 30 con 6.000 € de alquiler: 20 % =
  1.200 → **650 €**.
- **Nacimiento (art. 6 ter).** 800 / 1.000 / 1.200 / **1.400 €** (4.º y siguientes, antes 1.200 €);
  límites 52.800 / 84.480 € (63.360 / 101.376 € familia numerosa o monoparental con 2+ hijos) y,
  por encima, **el 50 %**: sueldo de 70.000 € con un hijo nacido, 800 / 2 = **400 €** (antes 0).
- **Libros de texto (art. 4).** 220 € por hijo, o 350 € con las mismas circunstancias que el
  alquiler: monoparental con dos hijos y 300 + 150 € de libros → **450 €** (antes 370 €).
- **Conciliación (art. 6 bis).** 40 % con 660 €, o 50 % con 900 € (menores de 36, discapacidad,
  familia numerosa, monoparental con 2+ hijos); exige rendimientos del trabajo o de actividades.
  Reparto del límite y prorrateo por días: ver la sección siguiente.
- **Caso R ↔ JS `ib_fn_especial`.** Pareja con título de familia numerosa especial y cuatro hijos
  (uno nacido en el año), sueldos de 38.000 y 62.000 €, en individual: alquiler 20 % × 7.000 →
  **650 €**, libros (400 → 350) + 300 = 650 / 2 = **325 €**, conciliación 50 % × 2.400 → **900 €**
  y nacimiento del 4.º hijo 1.400 / 2 = **700 €** por progenitor.

## Illes Balears: conciliación, reparto del límite y días (2026-12-09)

Art. 6 bis del DL 1/2014 (BOE-A-2014-6925, redacción vigente desde el 11-07-2025) y Manual
Práctico Renta 2025 de la AEAT. Tests en `tests/testthat/test-ded-baleares.R`; casos R ↔ JS
`ib_conc_reparto` e `ib_conc_dias`.

- **Apdo. 4:** «Cuando dos contribuyentes tengan derecho a la aplicación de esta deducción y opten
  por la declaración individual, se tiene que prorratear entre ellos por partes iguales». El Manual:
  «el límite máximo de la deducción se tiene que prorratear entre ellos por partes iguales».
  Motor (`limite_prorratea_con_derecho`): cada uno deduce sobre su gasto, con la mitad del límite,
  si el otro declarante también tiene derecho (ha pagado gasto, trabaja o tiene actividad y su base
  imponible no pasa del límite individual). El formulario pone el gasto en el primer declarante:
  el otro no tiene gasto propio y el resultado no cambia.
- **Apdo. 5:** si todos los menores dejan de tener menos de seis años en el año, o han nacido, se
  han adoptado o acogido en él, el límite «se tiene que prorratear por la suma del número de días»
  con menores de seis años. Motor (`prorrateo_dias_descendientes`): días de cada hijo en
  `dias_menor_seis`; sin el dato, el menor de seis a 31-12 cuenta el año entero y el que cumple
  seis no cuenta; la suma no pasa del año.
- **`grupo`:** la general (40 %) es variante del mismo `grupo` que las del 50 %; antes se sumaba
  aparte (y el alquiler por traslado del art. 4 quinquies estaba por error en ese `grupo`).

**Reparto (`ib_conc_reparto`).** Pareja, hijo de 3 años; d1 (40 años, 24.000 €) paga 1.500 € y d2
(40 años, 20.000 €) 1.000 €; los dos trabajan y sus bases imponibles no pasan de 33.000 €. En
individual, límite 660 / 2 = 330 €: d1, 40 % × 1.500 = 600 → **330 €**; d2, 40 % × 1.000 = 400 →
**330 €**. Si d2 no paga nada, no tiene derecho y d1 conserva el límite entero: **600 €**. En
conjunta, un solo límite: 40 % × 1.500 = **600 €**.

**Días (`ib_conc_dias` y tests).** Declarante de 40 años, 24.000 €, 2.000 € de gastos:

- recién nacido con 146 días: 660 × 146 / 365 = **264 €**;
- hijo que cumple 6 años tras 73 días: 660 × 73 / 365 = **132 €**;
- los dos (monoparental con dos hijos, 50 % con 900 €): 900 × (146 + 73) / 365 = **540 €**;
- con un hijo de 4 años todo el año no hay prorrateo: **900 €** (monoparental con dos hijos).

## Castilla y León: cotejo con el Manual 2025 (2026-12-06)

Cotejadas con el DL 1/2013 (texto consolidado en boe.es, BOCL-h-2013-90254) y con los
apartados del Manual Práctico Renta 2025. Dos correcciones:

- **Alquiler de jóvenes (art. 7.4):** le faltaba el límite común del art. 10.1 (base
  imponible total menos el mínimo personal y familiar ≤ 18.900 € en individual, 31.500 € en
  conjunta).
- **Cuidado de hijos menores (art. 5.1):** el contribuyente «podrá optar» por una de las dos
  modalidades (ahora `grupo: cuidado_hijos_cyl`, se aplica la mayor) y faltaban los requisitos
  de hijo con mínimo menor de 4 años, progenitores con actividad y el límite del art. 10.1.

Tests en `test-ded-cyl.R`:

| Caso | Cálculo | Deducción |
|---|---|---|
| Monoparental, 18.000 € de trabajo, hijo de 2 años, 2.000 € a la empleada de hogar (individual) | (14.857 − 10.750) ≤ 18.900; 30 % de 2.000 = 600 → límite | 322 € |
| Igual, con 2.000 € de empleada y 3.000 € de escuela infantil | se elige la mayor: 100 % de 3.000 → límite | 1.320 € (empleada: 0) |
| Igual con 35.000 € de trabajo | 30.777 − 10.750 = 20.027 > 18.900 | 0 € |
| Igual con hijo de 4 años | no hay hijo menor de 4 años | 0 € |
| Soltero de 30 años, 20.000 € de trabajo, 6.000 € de alquiler | 20 % de 6.000 = 1.200 → límite | 459 € |
| Igual con 30.000 € | 26.095 − 5.550 = 20.545 > 18.900 | 0 € |

`cl_cuidado_hijos` (validador): el segundo caso con 34 años y 4.000 € de alquiler: escuela infantil 1.320 € y alquiler de jóvenes 20 % de 4.000 = 800 → 459 €.


## Castilla y León al 100 % (2026-12-09)

Fuentes: DL 1/2013, texto consolidado del BOE (BOCL-h-2013-90254, arts. 3 a 10), disposición
derogatoria única.3 (vigencia de la DT 5.ª del DL 1/2008), Manual Práctico Renta 2025 (subpáginas de
Castilla y León) y, para la DA 58.ª LIRPF, el RDL 3/2025 (BOE-A-2025-6596). Tests en
`tests/testthat/test-ded-cyl-100.R`; validador: casos `cl100_*`. Todas las deducciones de la lista están
`confirmado` y `pendientes: []`. Cálculos a mano (declarante de 30 años con 20.000 € de sueldo y
cotizaciones de 1.270 €, base imponible − mínimo muy por debajo de 18.900 €):

| Deducción | Cálculo | Resultado |
|---|---|---|
| Nacimiento con discapacidad (art. 4.3) | primer hijo nacido este año con grado 33-64 %: 1.010 × 2 | **2.020 €** |
| Nacimiento, discapacidad reconocida después (art. 4.3) | hijo de 2 años (primero) con discapacidad reconocida este año: una vez más 1.010 | **1.010 €** (a los 5 años, nada) |
| Medio rural con discapacidad | 1.420 × 2 en un municipio de 1.800 habitantes | **2.840 €** |
| Partos múltiples, dos hijos (art. 4.4.a) | nacimiento 1.010 + 1.475 = 2.485; 50 % | **1.242,50 €** |
| Partos múltiples, tres hijos (4.4.b) | 1.010 + 1.475 + 2.351 = 4.836; 100 % | **4.836 €** |
| Nacimientos en doce meses | hijo de 2024 (`nacimiento_12_meses`, 1.º) y otro de 2025 (2.º): 1.475; 50 % | **737,50 €** |
| 901 € (art. 4.4.c) | hijos de un parto múltiple de 2023 o 2024; dos progenitores en individual | **450,50 €** cada uno (901 € en conjunta) |
| Gastos de adopción (art. 4.5) | adopción nacional inscrita: 784 €; internacional: 3.625 €; dos progenitores en individual 784 / 2 | **784 €** / **3.625 €** / **392 €** |
| Bono Nacimiento (art. 10.3.c) | con la ayuda concedida por ese hijo no hay deducción por él (ni cuenta en el parto múltiple) | **0 €** |
| Discapacidad del contribuyente (art. 6) | 70 años, grado 65 %: 656 €; si es usuario de una residencia pública o concertada | **656 €** / **0 €** |
| Alquiler en el medio rural (arts. 7.4 y 7.5) | 6.000 € de alquiler: 20 % = 1.200 → 459 €; con vivienda rural 25 % = 1.500 → 612 € (se aplica la mayor) | **459 €** / **612 €** |
| Alquiler con ayudas (art. 7.5) | 6.000 − 5.800 de ayudas = 200 (límite); sin vivienda rural 6.000 − 5.900 = 100 | **200 €** / **100 €** |
| Vivienda de jóvenes en el medio rural (art. 7.1) | 12.000 € pagados, base máxima 10.000: 15 % | **1.500 €** (con 4.000 €: 600 €); falta un requisito, la edad (36) o la base − mínimo > 18.900: 0 |
| Rehabilitación subvencionada (art. 7.2) | 25.000 € pagados, base máxima 20.000: 15 % (sin límite de base, art. 10.1) | **3.000 €** (con 80.000 € de sueldo) |
| Rehabilitación para alquilar (art. 7.3) | 30.000 €, base máxima 20.000: 15 % | **3.000 €** (con las condiciones del alquiler) |
| Vivienda de nueva construcción (DT 5.ª DL 1/2008) | 10.000 € pagados, base máxima 9.040: 7,5 % | **678 €** (primera vivienda, visado 2011-2012) |
| Patrimonio histórico y natural (art. 9.a-b) | 500 € invertidos: 15 %; con 5.000 € y 1.000 € de donativos, el tope común del 10 % de la base liquidable (15.570,05 → 1.557,00) lo agota la inversión | **75 €**; 15 % de 1.557,00 = **233,55 €** y 0 € de donativos |
| Movilidad sostenible con la DA 58.ª (art. 9.g) | vehículo de 30.000 €, 15 % = 4.500 → 4.000. Con la estatal: 15 % de min(20.000; 30.000) = 3.000 → 4.000 − 3.000 | **4.000 €** / **1.000 €** |
| Movilidad, estatal de otro ejercicio | 4.000 − 2.000 aplicados en el pago a cuenta | **2.000 €** |
| Movilidad con 12.000 € y 2.000 € de ayudas | estatal 15 % de 10.000 = 1.500; autonómica min(1.800; 4.000 − 1.500) | **1.500 €** + **1.800 €** |
| Recarga de vehículos eléctricos (DA 58.ª.3) | 15 % de min(5.000; 4.000) | **600 €** estatales |

La deducción estatal de la DA 58.ª (apartado 5) se resta de la cuota íntegra estatal: en el caso de 30.000 €
con `vehiculo_da58` la cuota líquida estatal baja min(3.000; su cuota). La matriculación es del
ejercicio (apartado 1.a); lo pagado a cuenta (1.b) y aplicado antes se indica en `deduccion_da58_otro_ejercicio`.
Los requisitos que solo conoce el contribuyente (primera vivienda, municipio de la lista oficial, valor menor de
150.000 €, patrimonio, condiciones del alquiler de la vivienda rehabilitada, vehículo conforme a la DA 58.ª.2)
son casillas del formulario (`requiere_flag_contribuyente`); los hijos con ayuda concedida, de parto múltiple
anterior o con discapacidad reconocida después, casillas de su ficha. Claves nuevas del motor
(`R/06_deducciones.R` e `irpfsim.js`): `excluye_flag_contribuyente`, `requiere_hijo_con`,
`excluye_hijos_con` (también en `fija_por_hijo`, admite lista), `incremento_discapacidad_posterior`,
`limite_neto_ayudas`, `minora_deduccion_estatal_da58` y el tipo `porcentaje_de_deduccion`.


## Castilla-La Mancha: cotejo con el Manual 2025 (2026-12-06)

Cotejadas con la Ley 8/2013 consolidada a 31-12-2025 (BOE-A-2014-1368) y con los apartados
del Manual Práctico Renta 2025. Correcciones (tests en `test-ded-clm.R`):

- **Familia numerosa (art. 2.2):** 300 € (general) y 900 € (especial) si algún cónyuge o
  descendiente con mínimo tiene discapacidad ≥ 65 %: incrementos de 100 y 500 €
  (`familia_numerosa_discapacidad`, `familia_numerosa_especial_discapacidad`).
- **Guardería (art. 3 bis.3):** el año en que el hijo cumple 3 años, 30 % con límite de 250 €
  (`gastos_guarderia_3_anios`, puerta nueva `edad_hijo_min` en `porcentaje_campo_hijo`).
- **Alquiler de menores de 36 (art. 9.3.b):** el límite es la base imponible general y del
  ahorro menos el mínimo por descendientes ≤ 12.500 € (25.000 € en conjunta), no el de
  27.000 / 36.000 € del art. 13.2 (puerta nueva `base_gate: menos_minimo_descendientes`).
- **Cuidado de ascendientes mayores de 75 (art. 6.2):** el ascendiente cuenta solo por la
  edad (`ascendiente_discapacidad: false`), no por discapacidad.

| Caso | Cálculo | Deducción |
|---|---|---|
| Monoparental, 20.000 €, 3 hijos, familia numerosa general / especial | 200 / 400 | 200 € / 400 € |
| Igual con un hijo con discapacidad ≥ 65 % | 200 + 100 / 400 + 500 | 300 € / 900 € |
| Hijo de 3 años con 2.000 € de guardería | 30 % = 600 → límite del año en que cumple 3 | 250 € |
| Soltero de 30 años, 14.000 €, 6.000 € de alquiler | base ≤ 12.500; 15 % = 900 → límite | 500 € |
| Igual con 20.000 € | 20.000 − 1.270 − 2.000 = 16.730 > 12.500 | 0 € |

`cm_fn_alquiler` (validador): monoparental de 34 años, 16.000 € de trabajo, 5.000 € de
alquiler, familia numerosa especial con un hijo de 3 años con discapacidad ≥ 65 % y 1.000 €
de guardería: familia numerosa 900 €, monoparental 200 €, guardería 30 % de 1.000 = 300 →
250 €, alquiler (5.913 − 9.100 < 12.500) 15 % de 5.000 = 750 → 500 €.

## Extremadura: cotejo con el Manual 2025 (2026-12-06)

Cotejadas con el Manual Práctico Renta 2025 (importes de 2025; el DL 1/2018 consolidado,
BOE-A-2018-8159, ya muestra la redacción de la Ley 2/2026, con efectos desde 2026).
Correcciones (tests en `test-ded-extremadura.R`):

- Los límites de renta son sobre la **suma de bases imponibles** general y del ahorro
  (casillas 0435 + 0460), no sobre las liquidables (`suma_bases: imponibles`).
- **Art. 12 bis:** en municipios de menos de 3.000 habitantes el límite sube a 28.000 /
  45.000 € y no hay ninguno para la familia numerosa (puerta nueva `base_max_municipio`).
- **Alquiler (art. 9) y cuidado de hijos (art. 6):** su límite es 28.000 / 45.000 € (no
  19.000 / 24.000); el cuidado de hijos exige que ambos progenitores trabajen.

| Caso | Cálculo | Deducción |
|---|---|---|
| Monoparental, 23.000 €, 3 hijos de 7, 9 y 11 años, material escolar | 23.000 − 1.461 − 2.000 = 19.539 > 19.000 | 0 € |
| Igual en un municipio de 1.500 habitantes | 19.539 ≤ 28.000; 3 × 15 | 45 € |
| 40.000 € en el municipio pequeño, sin / con familia numerosa | > 28.000 / sin límite | 0 € / 45 € |
| Soltero de 30 años, 25.000 €, 3.000 € de alquiler | ≤ 28.000; 30 % de 3.000 | 900 € |

`ex_rural_fn` (validador): el caso de 40.000 € con familia numerosa en un municipio de
1.500 habitantes (material escolar 45 €).

## Galicia: nacimiento con renta media en parto múltiple (2026-12-06)

Art. 5.Dos.1 DL 1/2011 y Manual Práctico Renta 2025 («Por nacimiento o adopción de hijos»):
con base imponible menos mínimo de 22.000,01 € o más, 300 € por hijo y **360 € por hijo en
caso de parto múltiple**. El motor sumaba 360 € una sola vez; ahora 300 + 60 por cada hijo
(`multiple_por_hijo`). Test en `test-ded-cv-ga.R` y caso `ga_gemelos_renta_media`:
monoparental con 60.000 € de trabajo y gemelos nacidos en el año, 60.000 − 3.810 − 2.000 −
16.250 = 37.940 > 22.000 → 2 × 360 = **720 €** (sin el 20 % de municipio pequeño).
## Galicia: parto múltiple con hijo con discapacidad (2026-12-09)

Art. 5.Dos.1.a) DL 1/2011: «300 euros ... En caso de parto múltiple, esta deducción ascenderá a
360 euros por cada hijo»; art. 5.Dos.4: «Las cuantías fijadas por esta deducción se duplicarán
en el caso de que el nacido o adoptado tenga reconocido un grado de discapacidad igual o superior
al 33 %». El motor duplicaba los 300 € pero no los 60 € del parto múltiple. Ahora: gemelos con
renta media, uno con discapacidad: 360 + 360 × 2 = **1.080 €** (caso `ga_gemelos_discapacidad`,
test en `test-ded-cv-ga.R`).

## Cataluña: ángel inversor, art. 612-9 DL 1/2024 (2026-12-09)

«Deducción del 40 % de las cantidades invertidas ... El importe máximo de esta deducción es de
12.000 euros. En caso de declaración conjunta estos límites se aplican a cada una de las personas
contribuyentes» (ap. 1) y «del 50 %, con un límite de 12.000 euros, en el caso de sociedades
creadas o participadas por universidades o centros de investigación» (ap. 4; Manual 2025).
- 10.000 € invertidos → 40 % = **4.000 €**; 40.000 € → 16.000 → tope **12.000 €**.
- Universidades: 10.000 € → 50 % = **5.000 €**; 40.000 € → 20.000 → tope **12.000 €**.
- Conjunta, cada cónyuge con 40.000 €: 2 × 12.000 = **24.000 €** (`limite_por_contribuyente`).
Caso `ct_angel_universidades` (4.000 + 12.000) y tests en `test-ded-cataluna.R`.

## Forales vascos: fuentes propias y arrendador (2026-12-06)

Tests en `tests/testthat/test-foral-arrendador.R`; casos `pv_arrendador_*` y `pv_edad*` en
`tools/validar_js.R`.

**Alquiler como arrendador (art. 32 de las NF del IRPF, redacción de 2025).** Cotejado con el
boletín: NF 1/2025 de Gipuzkoa, art. 3.Uno (BOG 15-05-2025), y NF 3/2025 de Araba, art. 1.Dos
(BOTHA n.º 44, 16-04-2025); el art. 32 no cambia en 2026 (la NF 21/2025 de Araba solo retoca la
redacción del párrafo de gastos). Bonificación sobre los **ingresos íntegros** de cada inmueble:
30 % en el arrendamiento de vivienda del art. 2 LAU; 70 % en zona tensionada con la renta
limitada a los índices de referencia (o limitada voluntariamente) y en Bizigune, ASAP y
programas públicos; 20 % en las demás viviendas. Solo se deducen los gastos de financiación, y
**la suma de bonificación y gastos no puede dar un rendimiento neto negativo por inmueble**
(tampoco en los demás inmuebles, con sus gastos necesarios). Antes el motor dejaba el neto
negativo y, si los ingresos no cubrían todos los gastos, ni siquiera aplicaba la bonificación.
Araba sube el 30 % al 35 % en las zonas de despoblación de la DA 34.ª (no modelado). Bizkaia:
su Hacienda respalda en su web el 30 % y los dos 70 %; el texto del BOB (NF 2/2025) no se ha
podido cotejar en esta sesión, así que su bloque queda `provisional`.

Arrendador de 50 años, 28.000 € de sueldo y 1.778 € de cotizaciones, con cuatro inmuebles:

| Inmueble | Cálculo | Rendimiento neto |
|---|---|---:|
| Vivienda LAU: 9.600 € de ingresos, 1.200 € de intereses, 900 € de otros gastos | 9.600 × 70 % − 1.200 (los 900 € no se deducen) | 5.520,00 |
| Vivienda en zona tensionada: 3.000 € y 2.500 € de intereses | 3.000 × 30 % − 2.500 = −1.600 → 0 | 0,00 |
| Otra vivienda (temporada): 4.000 € y 300 € de intereses | 4.000 × 80 % − 300 | 2.900,00 |
| Local: 2.000 € y 3.000 € de gastos | 2.000 − 3.000 = −1.000 → 0 | 0,00 |
| **Total** | | **8.420,00** |

Trabajo: 28.000 − 1.778 = 26.222 > 23.000 → bonificación de 3.000 €; RNT 23.222. Base
liquidable general 23.222 + 8.420 = 31.642 (igual en los tres territorios):

| Ejercicio | Cuota íntegra | Minoración | Cuota líquida |
|---|---|---:|---:|
| 2025 | 17.720 × 23 % + 13.922 × 28 % = 7.973,76 | 1.583 | 6.390,76 |
| 2026 | 18.080 × 23 % + 13.562 × 28 % = 7.955,76 | 1.615 | 6.340,76 |

**Deducción por edad en Bizkaia y Araba.** Pensionista con 24.000 € de rendimientos del
trabajo: bonificación de 3.000 € (diferencia > 23.000), base imponible 21.000 €, en el tramo
decreciente de 20.000 a 30.000 €:

| Ejercicio | Edad | Deducción | Cuota líquida |
|---|---|---|---:|
| 2025 | 70 | 385 − 0,0385 × 1.000 = 346,50 | 4.994 − 1.583 − 346,50 = 3.064,50 |
| 2025 | 78 | 700 − 0,07 × 1.000 = 630,00 | 4.994 − 1.583 − 630 = 2.781,00 |
| 2026 | 70 | 393 − 0,0393 × 1.000 = 353,70 | 4.976 − 1.615 − 353,70 = 3.007,30 |
| 2026 | 78 | 714 − 0,0714 × 1.000 = 642,60 | 4.976 − 1.615 − 642,60 = 2.718,40 |

(Cuota íntegra 2025: 17.720 × 23 % + 3.280 × 28 % = 4.994; 2026: 18.080 × 23 % + 2.920 × 28 % =
4.976.)

## Pendientes cargados en modo rápido (2026-12-06)

Deducciones que seguían en `pendientes:` y que encajan en los tipos del motor sin claves nuevas
(`porcentaje_campo`, `porcentaje_campo_hijo`, `fija`, `fija_por_persona_flag`). Cada campo es lo
pagado que ya cumple los requisitos del artículo (entidad, domicilio, mantenimiento…). Casos con
un declarante de 40 años y 60.000 € de sueldo salvo que se diga otra cosa (tests en
`tests/testthat/test-ded-<comunidad>.R`, caso `rap_*` en `tools/validar_js.R`).

- **Aragón.** Art. 110-6: 20 % de 1.000 € = **200 €** (tope 10 % de la cuota íntegra autonómica).
  Art. 110-8 (MAB): 20 % de 10.000 = **2.000 €** (tope 10.000). Art. 110-19 (economía social):
  20 % de 30.000 = 6.000 → **4.000 €**.
- **Asturias.** Art. 14: 30 % de 5.000 = 1.500 → **1.000 €**. Art. 14 undecies: 15 % de 20.000 =
  **3.000 €**; con 60.000 € la base se queda en 50.000 → **7.500 €**. Art. 14 octodecies: 30 % de
  10.000 = **3.000 €**. Art. 14 sexdecies (25.000 € de sueldo): 24 años y 3.000 € → **2.000 €**;
  28 años → **1.500 €**; 33 años y 500 € → **500 €**; 40 años o 40.000 € de sueldo → nada.
  Art. 14 novodecies: declarante celíaco con 30.000 € → **100 €**; con 60.000 € (base > 35.000) → nada.
- **Illes Balears.** Art. 5: 25 % de 1.000 = **250 €** (tope 15 % de la cuota). Art. 5 quater:
  15 % de 1.000 = **150 €**. Art. 5 quinquies: 25 % de la base máxima de 165 € = **41,25 €**.
- **Canarias.** Art. 3: 10 % de 1.000 = **100 €** (tope 150). Art. 4: 20 % de 1.000 = 200 →
  **150 €**. Art. 4 bis: 15 % de 1.000 = **150 €** (tope 5 % de la cuota). Art. 9: 20 % de 30.000 =
  6.000 → **4.000 €**. Art. 11 (30.000 € de sueldo): discapacidad del 33 % → **400 €**; 70 años →
  **160 €**; 70 años con 60.000 € (rentas > 46.455) → nada.
- **Cantabria.** Art. 2.3: 15 % de 10.000 = 1.500 → **1.000 €** (individual). Art. 2.4: 15 % de
  1.000 = **150 €** (fundaciones) y 12 % de 1.000 = **120 €** (Fondo Cantabria Coopera). Art. 2.6:
  15 % de 10.000 = 1.500 → **1.000 €**. Art. 2.12: 20 % de 10.000 = **2.000 €** (tope 3.000).
- **Castilla-La Mancha.** Arts. 10, 11 y 11 bis: 15 % de 1.000 = **150 €** cada una. Art. 12 sexies:
  20 % de 30.000 → **4.000 €**. Art. 12 septies: 20 % de 10.000 = **2.000 €**.
- **Castilla y León.** Art. 8: 20 % de 30.000 = **6.000 €** (tope 10.000; con 1 persona/año de plantilla creada). Art. 9.c-e (20.000 € de
  sueldo, base − mínimo < 18.900): 15 % de 1.000 = **150 €**; con 60.000 € → nada. Art. 9.f (sin
  límite de renta): **150 €**. Art. 9.g: 15 % de 40.000 = 6.000 → **4.000 €**.
- **Cataluña.** Art. 612-5: intereses de 800 € → **800 €**. Art. 612-8: 15 % de 1.000 = **150 €**
  (tope 5 % de la cuota).
- **Extremadura.** Art. 11: 20 % de 30.000 → **4.000 €**. Art. 11 quinquies: 20 % de 1.000 =
  **200 €**; de 5.000 → 1.000 → **500 €**.
- **Galicia.** Art. 5.Ocho: 30 % de 400 = 120 → **100 €**. Art. 5.Nueve: 30 % de 10.000 =
  **3.000 €**. Art. 5.Doce: 25 % de 1.000 = **250 €**.
- **Región de Murcia (art. 1).** Dos.1 y Dos.2: 50 % de 1.000 = **500 €** cada una. Seis y
  Veinticuatro: 20 % de 10.000 = **2.000 €**. Diecisiete (20.000 € de sueldo, hijo de 10 años):
  15 % de 1.000 = **150 €**. Dieciocho (municipio de 10.000 habitantes): 30 % de 600 = **180 €**;
  en uno de 20.000 → nada. Veintiuno: 30 % de 500 = 150 → **100 €**. Veintidós (20.000 €):
  30 % de 400 = **120 €**; con 66 años 100 % → **150 €**; con 40.000 € → nada. Veintitrés: 500 →
  **300 €**. Veinticinco (20.000 €): 30 % de 500 = 150 → **100 €**.
- **La Rioja (art. 32).** 7: 15 % de 20.000 = 3.000 → **300 €**. 14: 15 % de 1.000 = **150 €**.
  15: 15 % de 5.000 = 750 → **500 €**. 18: 50 % de 1.000 = **500 €**. 19: 150 → **100 €**.
- **Comunitat Valenciana.** Art. 4.Uno.z: 30 % de 10.000 = **3.000 €**. Art. 4.Uno.ac (30.000 € de
  sueldo): enfermedad rara 200 → **100 €**; bucodental 30 % de 400 = **120 €**; salud mental
  30 % de 1.000 = 300 → **150 €**; gafas 30 % de 200 = **60 €**.

## Navarra: reducción por previsión social completa, art. 55.1 TR IRPF (2026-12-07)

Fuente: art. 55.1 del Texto Refundido de la Ley Foral del IRPF (DFLeg 4/2008, BON) y Manual
de la Hacienda Foral de Navarra 2025. Límite general: el menor de 1.500 € o el porcentaje de
los rendimientos netos del trabajo y de actividades, más el incremento por contribuciones
empresariales y aportaciones del trabajador al mismo instrumento.

- Cuadro de la aportación del trabajador: hasta 500 € de contribución empresarial, 2,5 veces;
  de 500,01 a 1.500 €, 1.250 + 0,25 × (contribución − 500); más de 1.500 €, 1 vez. Con
  rendimientos íntegros del trabajo de más de 60.000 €, siempre 1 vez.
  - Contribución 1.000 €, aportación del trabajador 2.000 €: cuadro = 1.250 + 125 = 1.375;
    incremento = 1.000 + 1.375 = 2.375; límite = 1.500 + 2.375 = 3.875.
  - Con más de 60.000 € íntegros: cuadro = 1.000; límite = 1.500 + 2.000 = 3.500.
- Autónomos: incremento de hasta 4.250 € por aportaciones a planes de empleo de autónomos
  (aportación de 4.250 → límite 1.500 + 4.250 = 5.750).
- Excesos de ejercicios anteriores: se suman a la aportación del ejercicio dentro del límite.
- Seguros colectivos de dependencia pagados por la empresa: límite propio de 5.000 €
  (800 € → reducción adicional de 800; con 1.000 € de aportaciones y 5.000 € de seguro, 6.000).
- Aportaciones al cónyuge con rendimientos del trabajo y de actividades inferiores a 8.500 €:
  hasta 1.000 € (cónyuge de 5.000 € → reduce 1.000; cónyuge de 20.000 € → 0).

Caso `nc_prevision_completa` (validador R ↔ JS): declarante de 45 años y 40.000 €, aportación
individual 3.000, contribución empresarial 1.000, aportación al plan de empresa 2.000, excesos
500, seguro de dependencia 800 y aportación de 1.500 al cónyuge (44 años, 5.000 €). Tests en
`tests/testthat/test-navarra-prevision.R`.

## Castilla-La Mancha: nacimiento por número de hijos del parto; La Rioja: cuotas agrarias en conjunta (2026-12-09)

**CLM, art. 1 Ley 8/2013** («100 euros en el caso de partos o adopciones de un hijo; 500 euros … de dos hijos; 900 euros … de tres o más hijos»). Madre sola, base 25.000 € (< 27.000 €):
un hijo nacido en el ejercicio = 100 €; gemelos = 500 € (no 2 × 100 + extra); trillizos = 900 €.

**La Rioja, art. 32.19 Ley 10/2017** («límite de 100 euros anuales; en tributación conjunta, 100 euros por cada uno de los contribuyentes»). Pareja con cuotas de 150 € (d1) y 60 € (d2):
conjunta = mín(150; 100) + mín(60; 100) = 100 + 60 = 160 €; individual: 100 € en la declaración de d1 (y 60 € en la de d2).

**CLM, art. 12 bis Ley 8/2013** (residencia en zonas rurales; sobre la cuota íntegra autonómica CI): municipio < 2.000 hab.: riesgo 15 %, intensa 20 %, extrema 25 %;
2.000 a 4.999 hab.: riesgo 10 %, intensa 15 %, extrema 20 %. Soltero con 30.000 € de salario: deducción = porcentaje × CI (p. ej. 1.200 hab., zona intensa: 0,20 × CI).
El tipo de zona se elige en el formulario (`nivelDespoblacion`; por defecto «riesgo»).
## Cotejo de las provisionales de Asturias (2026-12-09)

Las deducciones de Asturias que seguían en `provisional` en `params/2025/autonomico.yaml`,
cotejadas con el texto consolidado del BOE a 31-12-2025 (DL 2/2014, BOE-A-2015-945; arts. 6,
7, 11, 12, 14 bis, 14 sexdecies y 14 novodecies, estos tres últimos con la Ley 5/2025 en vigor
desde su publicación en el BOPA, el 31-12-2025) y con el Manual Práctico de Renta 2025 de la AEAT
(parte 2, Principado de Asturias). Tests: `tests/testthat/test-ded-asturias.R`; casos R ↔ JS
`as_mono_art12_alquiler`, `as_guarderia_concejo_30`, `as_vitales_pareja_celiaca` y
`as_vitales_edad_26_31` de `tools/validar_js.R`. Motor, en R y en JS: `descendientes_menores_o_disc_rentas_max`,
`limite_por_declarante_en_conjunta` y `propio_sin_prorrateo` (documentados en `R/06_deducciones.R`).

### Confirmadas

- **Vivienda protegida, ejercicios siguientes (art. 6.1).** El Manual aclara lo que la ley
  dejaba abierto: los intereses y cualquier gasto de la adquisición cuentan como gasto del periodo.
  Con ello `inversion_vivienda_protegida_ejercicios_siguientes` queda `confirmado` como la del año
  de la compra: pagos de 7.000 € → 5.000 € el año de la compra y **1.000 €** los siguientes.
- **Enfermedad celíaca (art. 14 novodecies).** 100 € por cada miembro de la unidad familiar
  diagnosticado: el contribuyente, su cónyuge **solo en conjunta** y los descendientes y
  ascendientes que dan derecho al mínimo; base imponible (0435 + 0460) ≤ 35.000 € individual /
  45.000 € conjunta. Antes el motor repartía por mitades también el propio flag y contaba al
  cónyuge en individual. Pareja de 40 años con 25.000 € cada uno e hijo de 8:
  declarante celíaco, individual **100 €**; solo el cónyuge celíaco, individual **0**
  (conjunta **100 €**); solo el hijo, individual **50 €** (a partes iguales) y conjunta **100 €**;
  los tres, individual **150 €** (100 + 50) y conjunta **300 €**.

### Corregidas y siguen `provisional`

- **Monoparental (art. 12) y alquiler de monoparentales (art. 7.3 y 7.6).** Solo dan derecho
  los hijos menores de edad, o mayores con discapacidad, con rentas anuales ≤ 8.000 € (art.
  12.2.a y b): antes contaba cualquier descendiente del hogar. Madre sola de 45 años, 30.000 €
  (cot. SS 1.905; base imponible 30.000 − 1.905 − 2.000 = 26.095 ≤ 45.000), 4.000 € de alquiler,
  una hija de 10 años con 9.000 € de rentas (no cuenta) y un hijo de 22 con discapacidad 33-64 y
  5.000 € (sí): **500 €** y alquiler 30 % × 4.000 = 1.200 → **1.200 €**. Con un único hijo de 22
  sin discapacidad, **0**. Siguen provisionales porque la custodia compartida (art. 12.6), las
  anualidades por alimentos exentas (art. 12.5) y los descendientes internados en centros
  (art. 12.2.c) no se modelan.
- **Gastos de 0 a 3 años (art. 14 bis).** Se añade la variante de los concejos en riesgo de
  despoblamiento (art. 14 bis.2 y 3, Ley 5/2025): 30 % con 1.000 € por hijo y base ≤ 35.000 /
  45.000 €. Madre sola de 35 años, 36.000 € (cot. SS 2.286; base 36.000 − 2.286 − 2.000 =
  31.714), hijo de 1 año con 4.000 € de guardería, en concejo en riesgo: la general no aplica
  (31.714 > 26.000); 30 % × 4.000 = 1.200 → **1.000 €**, frente a los 600 € del art. 14
  duodecies (incompatibles, se queda la mayor). Fuera de esos concejos, 600 € del art. 14
  duodecies. Con 40.000 € (base 35.460) no aplica ninguna. Siguen sin modelarse la minoración por
  las ayudas del Principado (14 bis.5) ni el prorrateo por meses del año en que el menor cumple 3
  (14 bis.4).
- **Gastos vitales de jóvenes (art. 14 sexdecies).** El Manual confirma que «base imponible» es
  la suma 0435 + 0460 (≤ 28.000 €) y que con dos tramos de edad en el año vale el de mayor
  importe, por lo que con la edad a 31-12: ≤ 26 años 2.000 €; 27 a 31 años 1.500 €; 32 a 35 años
  1.000 €. Antes `edad_max: 25 / 30 / 35` dejaba sin deducción a los de 25, 30 y 35 años. En
  conjunta el límite vale para cada cónyuge sobre su propio gasto: cónyuges de 24 y 25 años con
  2.500 y 1.800 € de gastos (base imponible conjunta 3.872 tras la reducción por rendimientos del trabajo): 2.000 + 1.800 = **3.800 €**. Con 3.000 € de
  gasto: 25 años → 2.000; 26 → 2.000; 27 → 1.500; 31 → 1.500; 32 → 1.000; 35 → 1.000; 36 → 0.
  Siguen provisionales porque la edad es la de la fecha del gasto (la calculadora solo conoce la
  de 31-12, así que a los de 36 años no se les aplica) y en conjunta con cónyuges de tramos
  distintos solo se aplica el de mayor importe.

### Sin cambios (siguen `provisional`)

- **Familia equiparada a numerosa (art. 11.1, párrafo 2.º).** «Hijos» no está definido en el
  art. 11 ni en el Manual; se aproxima por los descendientes del hogar.

## Asturias: cierre de provisionales (2026-12-09, segunda tanda)

Motor, en R y en JS: `excluye_flag_contribuyente`, `limite_base_mas_campo`, `hijo_sin_convivencia_flag`,
`prorrata_meses_edad_hijo`, `campo_ayudas` e `incompatible_por_hijo_con` (documentados en
`R/06_deducciones.R`). Tests: `tests/testthat/test-ded-asturias.R`; casos R ↔ JS
`as_mono_art12_extras`, `as_mono_art12_alimentos_no`, `as_guarderia_meses_ayudas`,
`as_vitales_tramos_distintos` y `as_vitales_edad_36` de `tools/validar_js.R`.

### Pasan a `confirmado`

- **Gastos vitales de jóvenes (art. 14 sexdecies).** El gasto que se indica es el hecho con 35 años
  o menos; el límite es el del tramo de mayor cuantía en el que se esté durante el año (Manual).
  Con la edad a 31-12: <= 26 años, 2.000 €; 27 a 31, 1.500 €; 32 a 36, 1.000 € (con 36 solo cuenta
  el gasto anterior al cumpleaños). Se quita el `grupo`: cada cónyuge cae en un solo tramo y en
  conjunta los límites se suman. Cónyuges de 24 y 30 años con 2.500 y 3.000 € de gasto, conjunta:
  2.000 + 1.500 = **3.500 €**. Declarante de 36 años con 1.500 €: **1.000 €**; con 37, 0.
- **Gastos de 0 a 3 años (art. 14 bis.4, 5 y 7), general y concejos.** El hijo que cumple 3 en el
  año cuenta por los meses hasta su cumpleaños, el de nacimiento incluido (dato: `mes_nacimiento`);
  deducción y límite se reducen en esa proporción; las ayudas del Principado (`ayudas_principado_guarderia`)
  minoran por hijo tras el límite; y la incompatibilidad con el art. 14 duodecies se resuelve hijo a
  hijo. Madre sola de 35 años, 22.000 €, en concejo en riesgo: hijo de 3 años (cumple en septiembre)
  con 4.000 € de gasto y 100 € de ayudas: 30 % × 4.000 = 1.200 → 1.000 × 9/12 = 750 − 100 =
  **650 €** (> 600); hijo de 10 años: **600 €** del art. 14 duodecies (antes, al comparar por totales (650 frente a 1.200 del
  art. 14 duodecies), se perdía la de 0-3). Con 3 años y mes de marzo: 250 < 600 → 600 €.
- **Monoparental y alquiler de monoparentales (arts. 12 y 7.6).** Custodia compartida
  (`convivencia_meses` < 6, la casilla ya existente): no aplica (12.6). Descendiente internado sin
  convivir (`internado_centro`): cuenta (12.2.c). Convivir con un descendiente que no da derecho y tiene
  rentas > 8.000 € hace perder la deducción (12.4, Manual). Convivir con otra persona ajena
  (`convive_otra_persona`) la impide (12.1). Base imponible + anualidades por alimentos exentas
  (`anualidades_alimentos_exentas`) <= 45.000 € (12.5): con base 26.095, 18.000 € de alimentos
  (44.095) dan **500 €** y 20.000 € (46.095) **0**. El caso `as_mono_art12_alquiler` cambia la renta de
  la hija de 9.000 a 7.000 €, porque con 9.000 € y convivencia ahora se pierde el derecho.

### Siguen `provisional`

- **Familia equiparada a numerosa (art. 11.1, párrafo 2.º).** Búsqueda (12-2026) en el art. 11 y su
  versión consolidada, el Manual de Renta 2025 y el del modelo 100 de 2024 de la AEAT, la web del
  Principado y la doctrina de la DGT: ninguna define «hijos». El art. 11.2 remite a la Ley 40/2003
  (art. 3.1: solteros menores de 21 años, de 25 si estudian, o con discapacidad) solo para «la
  consideración de familia numerosa». Se mantiene la lectura de todo descendiente del hogar.

## Maternidad y familia numerosa (arts. 81 y 81 bis) (2026-12-09)

Fuentes: Ley 35/2006, arts. 81 y 81 bis (texto consolidado, BOE-A-2006-20764; el art. 81 en la
redacción de la Ley 31/2022, vigente desde 2023), RD 439/2007, arts. 60 y 60 bis (BOE-A-2007-6820) y
AEAT, Manual Práctico Renta 2025, cap. 18. Tests en `tests/testthat/test-maternidad-81.R`; casos
`mat81_*` y `fn81bis_meses_limite` en `tools/validar_js.R`.

Reglas (literal en `params/2025/estatal.yaml`):

- Maternidad: «hasta en 1.200 euros anuales por cada hijo menor de tres años», «de forma proporcional
  al número de meses» (100 €/mes). Los hijos se miran «el último día de cada mes» y cuenta el mes en que
  se cumplen los requisitos: nacido en mayo → mayo a diciembre; el año en que cumple 3, los meses
  anteriores al de su cumpleaños. Sin límite de cotizaciones desde 2023. Si la madre se da de alta
  después del nacimiento, desde el mes en que cumple 30 días cotizados y «se incrementará en 150 euros»
  ese mes.
- Guardería: «hasta en 1.000 euros adicionales», prorrateados por los meses con gasto por mes completo,
  con el límite del «gasto efectivo no subvencionado [...] en relación con ese hijo»; el año en que
  cumple 3, hasta el mes anterior al segundo ciclo (agosto).
- Art. 81 bis: derecho con alta, desempleo o pensión; reparto por partes iguales entre quienes lo
  tienen; meses; límite de las cotizaciones totales (sin los incrementos de familia numerosa), que el
  motor aplica solo si se informan; los familiares con discapacidad deben dar derecho al mínimo
  (rentas ≤ 8.000 €); cónyuge con discapacidad y rentas ≤ 8.000 €. Incremento de 600 € por hijo que
  excede del mínimo de la categoría (3 general, 5 especial; Ley 40/2003, art. 2.1: «tres o más hijos»; art. 4.1.a: «Especial: las de cinco o más hijos [...]», redacción vigente en 2025): con 4 hijos en
  general, 600 € (antes el motor no lo daba hasta el 5.º).

Cálculos a mano:

| Caso | Cálculo | Resultado |
|---|---|---|
| Nacido en mayo | 8 meses × 100 | 800,00 |
| Cumple 3 en abril | enero-marzo: 3 × 100 | 300,00 |
| Hijo de 1 año, 30 días cotizados en septiembre | 4 × 100 + 150 | 550,00 |
| 2 años, 10 meses de guardería, gasto 1.500 | 1.200 + 1.000 × 10/12 | 2.033,33 |
| 2 años, gasto 600 con 200 de ayuda | 1.200 + mín(1.000; 400) | 1.600,00 |
| Cumple 3 en marzo, gasto 3.000 | 2 × 100 + 1.000 × 8/12 | 866,67 |
| FN general, 4 hijos | 1.200 + 600 | 1.800,00 |
| FN general, 4 hijos, título 6 meses | 1.800 × 6/12 | 900,00 |
| FN general, 4 hijos, cotizaciones totales 500 | mín(1.200; 500) + 600 | 1.100,00 |

`mat81_nacido_mayo_guarderia` (Madrid): nacido en mayo, 4 meses de guardería con 900 € de gasto:
800 + 1.000 × 4/12 = 1.133,33; cuota diferencial 866,62 − 1.133,33 = **−266,71**.

`fn81bis_meses_limite` (Andalucía, conjunta): solo d1 trabaja (cotizaciones totales 400), cónyuge con
discapacidad sin rentas, 4 hijos (uno con discapacidad), abuelo con discapacidad y 9.500 € de rentas
(sin mínimo), título de familia numerosa 9 meses. Familia numerosa: mín(1.200 × 9/12; 400) + 600 × 9/12
= 400 + 450 = 850; hijo con discapacidad: mín(1.200; 400) = 400; cónyuge: mín(1.200; 400) = 400.
Total 1.650; cuota diferencial **−1.650,00**.

## Deducciones de mayor alcance (2026-12-09)

Tests en `tests/testthat/test-ded-grandes.R`; casos `gr_*` en `tools/validar_js.R`. Literal de cada
norma en el `fuente` de `params/2025/autonomico.yaml`.

### Región de Murcia: mujeres trabajadoras (art. 1.Catorce DL 1/2010)

Regla: la mujer de alta en la Seguridad Social o mutualidad deduce «300 euros si se trata del primer
hijo», «350 euros si se trata del segundo hijo», «400 euros si se trata del tercer hijo o sucesivos»
(hijos menores de 18 años) y «400 euros por persona dependiente a su cargo» (ascendiente mayor de 75
años, o ascendiente o descendiente con discapacidad ≥ 65 %, con más de 183 días de convivencia). Suma de
bases imponibles ≤ 20.000 / 40.000 €. El orden de los hijos es el de nacimiento entre todos («computándose
todos ellos con independencia de que generen derecho a la deducción o no», Manual AEAT). La cuantía por
hijo se prorratea por los días trabajados (apartado 4: «por hijo a cargo»; el Manual extiende el prorrateo
a la persona dependiente, por eso esa parte queda `provisional` y sin prorrateo). Una misma persona solo
cuenta una vez (el hijo menor con discapacidad cuenta como hijo).

| Caso | Cálculo | Resultado |
|---|---|---|
| Hijos de 19, 10 y 6 años (este con 65 %), abuelo de 80 | 350 (2.º) + 400 (3.º); dependiente: 400 | 750 + 400 |
| Hijo de 10 años, 146 días de alta | 300 × 146 / 365 | 120,00 |
| Ascendiente con 65 % que convive 4 meses | no convive más de 183 días | 0 |
| Pareja en individual, hijos de 3 y 1 año | 300 + 350, solo en la declaración de la mujer | 650,00 |

### Libros de texto y material escolar: Asturias, Aragón y Castilla-La Mancha

Reglas: Asturias (art. 14 ter DL 2/2014) y Aragón (art. 110-11 DL 1/2005) deducen el 100 % de los libros
de texto y el material escolar de primaria y ESO (el motor usa la edad a 31-12: de 6 a 16 años), con un
límite por hijo según el tramo de la suma de bases imponibles (0435 + 0460); en familia numerosa, 75 € por
hijo en individual y 150 € en conjunta; las becas y ayudas del hijo minoran lo que queda tras el límite.
Aragón solo cuenta los descendientes con mínimo (queda `provisional`: falta el régimen de fiscalidad
diferenciada). Castilla-La Mancha (art. 3 Ley 8/2013) suma el 100 % de los libros y el 15 % de los idiomas
extraescolares y el refuerzo, y aplica a la suma el límite por hijo multiplicado por los hijos con gasto;
el tramo se mira sobre la base imponible menos el mínimo por descendientes (`provisional`: faltan el alta
en internet y los estudios fuera del municipio).

| Caso | Cálculo | Resultado |
|---|---|---|
| Asturias, individual, base 18.603 €, hijo de 8 años con 300 € y 10 € de ayudas; hijo de 4 años | mín(300; 25) − 10 | 15,00 |
| El mismo en conjunta (tramo hasta 20.000 €) | mín(300; 75) − 10 | 65,00 |
| El mismo con familia numerosa, individual | mín(300; 75) − 10 | 65,00 |
| Aragón, individual, base 3.809 €, hijos de 10 y 12 años con 200 € (el de 12, rentas de 9.000 €) | mín(200; 50); el de 12 no da derecho al mínimo | 50,00 |
| Castilla-La Mancha, individual, base 5.913 − 5.100 = 813 €; hijo de 9 (150 de libros, 400 de idiomas, 20 de becas) y de 14 (30 de libros) | mín(150 + 60 + 30; 100 × 2) − 20 | 180,00 |

### Cantabria: cuidado de familiares (art. 2.2 DL 62/2008)

Regla: «100 euros por cada descendiente menor de tres años, por cada ascendiente mayor de setenta, y por
cada ascendiente, descendiente, cónyuge o hermano con [...] discapacidad [...] igual o superior al 65 por
ciento»; convivencia de más de 183 días (no para los menores de 3 años) y rentas brutas ≤ 6.000 € (1,5 ×
IPREM = 12.600 € con discapacidad). Incompatible con la deducción por nacimiento para los mismos hijos,
salvo con discapacidad ≥ 65 % (el menor de 3 años con discapacidad suma 100 + 100). `provisional`: falta
el hermano y la norma no regula el reparto (el motor, por partes iguales; el cónyuge, entero para su
pareja).

| Caso | Cálculo | Resultado |
|---|---|---|
| Hijos de 0 (con nacimiento), 2 y 1 año (este con 65 %), abuelos de 75 y 72 (este con 7.000 € de rentas) | 0 + 100 + (100 + 100) + 100 + 0 | 400,00 |
| Igual, más un ascendiente de 50 años con 65 % y 9.000 € de rentas (≤ 12.600) | 400 + 100 | 500,00 |
| Pareja en individual: abuelo de 80 años, cónyuge con 65 % y 9.000 € | d1: 100 / 2 + 100 | 150,00 |
| La misma pareja en conjunta | 100 + 100 | 200,00 |

### Discapacidad: Illes Balears (art. 6 DL 1/2014) y Castilla-La Mancha (art. 5 Ley 8/2013)

Illes Balears: «Por cada contribuyente y, en su caso, por cada miembro de la unidad familiar» con
discapacidad: 88 € (física o sensorial del 33 al 64 %), 165 € (física o sensorial ≥ 65 %) y 165 €
(psíquica ≥ 33 %); suma de bases imponibles ≤ 33.000 / 52.800 €; en individual cada cónyuge la aplica
entera, también por la discapacidad del otro (Manual AEAT). Castilla-La Mancha: 300 € por ascendiente o
descendiente con discapacidad ≥ 65 % que genera el mínimo por discapacidad; bases ≤ 27.000 / 36.000 €; el
mayor de 75 años con esa discapacidad da esta y no la de cuidado de ascendientes (art. 6.2).

| Caso | Cálculo | Resultado |
|---|---|---|
| IB: contribuyente 33-64 %, hijo de 10 años psíquica, hijo de 20 años 65 % | 88 + 165 + 0 | 253,00 |
| IB: pareja en individual, cónyuge con 65 % | 165 en la declaración del otro | 165,00 |
| CLM: abuelo de 80 con 65 %, abuelo de 78, hijo de 30 con 65 % y 5.000 € | art. 5: 300 + 300; art. 6.2: 150 | 600 + 150 |

### Comunitat Valenciana: conciliación (art. 4.Uno.f Ley 13/1997)

Regla: «460 euros por cada hijo [...] mayor de tres años y menor de cinco años», con mínimo por
descendientes, para la madre de alta en la Seguridad Social o mutualidad, «de forma proporcional al número
de meses» (situación del hijo «el último día de cada mes»); bases liquidables ≤ 30.000 / 47.000 € con la
reducción lineal desde 27.000 / 44.000 €. `provisional`: se supone el alta todo el año y no se aplica el
límite de las cotizaciones totales.

| Caso | Cálculo | Resultado |
|---|---|---|
| Hijo de 4 años | 460 × 12/12 | 460,00 |
| Hijo que cumple 3 en abril | 460 × 9/12 (abril a diciembre) | 345,00 |
| Hijo que cumple 5 en marzo | 460 × 2/12 (enero y febrero) | 76,67 |
| Hijo de 5 años sin mes de nacimiento | no se puede prorratear | 0 |
| Total de los cuatro | | 881,67 |

### Estatal: obras de eficiencia energética (DA 50.ª LIRPF) y tope de la cuota íntegra estatal

Regla: 20 % (base 5.000 €), 40 % (base 7.500 €) y 60 % (base anual 5.000 €, acumulada 15.000 €). Apartado 6:
«El importe de estas deducciones se restará de la cuota íntegra estatal»: va entera al tramo estatal (no
se reparte al 50 % con el autonómico) y la cuota líquida estatal no puede ser negativa, así que lo que
exceda se pierde.

Madrid, 40.000 € de sueldo (2.540 € de cotizaciones), individual, sin hijos. Base liquidable general
35.460 €; cuota íntegra estatal 3.883,60 €.

| Paso | Cálculo | Resultado |
|---|---|---|
| Reducción de demanda | 20 % × mín(6.000; 5.000) | 1.000,00 |
| Consumo de energía primaria | 40 % × 3.000 | 1.200,00 |
| Rehabilitación del edificio | 60 % × mín(5.000; 15.000 − 12.000; 4.000 + 3.000) | 1.800,00 |
| Deducción DA 50.ª | | 4.000,00 |
| Cuota líquida estatal | máx(0; 3.883,60 − 4.000) | 0 |
| Bajada de la cuota | 3.883,60 (se pierden 116,40) | 3.883,60 |

## Pensión pública neta (2026-12-09)

`pension_neta()` (R/15_sueldo_neto.R) ↔ `irpfsim.pensionNeta`. La pensión es rendimiento del
trabajo (art. 17.2.a).1.ª LIRPF) y el perceptor no cotiza: rendimiento íntegro = bruto, sin gastos
de las letras a) a e) del art. 19.2. Neto = bruto − IRPF «en la Renta» (cuota resultante menos
deducciones de la cuota diferencial). La retención de la paga (arts. 80 y ss. RIRPF) y el MEI de
pensionistas quedan `pendiente` y no se aplican. Test: `tests/testthat/test-pension-neta.R`;
validador: casos `pension26_*` de `tools/validar_js.R`.

**P-a** (`pension26_md_20000_68`): soltero, 68 años, Madrid, ejercicio 2026, pensión de 20.000 €/año.

- Rendimiento íntegro 20.000; otros gastos del art. 19.2.f): 2.000 → rendimiento neto 18.000.
- Reducción del art. 20: rendimiento previo (íntegro − gastos a) a e)) 20.000 > 19.748 → 0.
- Base liquidable general 18.000.
- Mínimo estatal: 5.550 + 1.150 (más de 65 años) = 6.700. Autonómico de Madrid: 5.956,65 + 1.234,26 = 7.190,91.
- Cuota estatal: 12.450 × 9,5 % + 5.550 × 12 % = 1.182,75 + 666,00 = 1.848,75; menos 6.700 × 9,5 % = 636,50
  → **1.212,25**.
- Cuota autonómica (escala de Madrid): 13.362,22 × 8,5 % + 4.637,78 × 10,7 % = 1.135,79 + 496,24 = 1.632,03;
  menos 7.190,91 × 8,5 % = 611,23 → **1.020,80**.
- IRPF **2.233,05**; neto anual **17.766,95**; en 14 pagas **1.269,07**; en 12 pagas **1.480,58**.

**P-b** (`pension26_md_20000_76`): la misma pensión a los 76 años. Mínimo estatal 6.700 + 1.400 = 8.100
(cuota 769,50 → estatal 1.079,25); autonómico 7.190,91 + 1.502,58 = 8.693,49 (cuota 738,95 → autonómica
893,08). IRPF **1.972,33**.

**Exenta** (`pension26_an_exenta`): incapacidad permanente absoluta o gran invalidez (art. 7.f) LIRPF):
no hay rendimiento sujeto; IRPF 0 y neto = bruto (25.000).

## Autónomos: cuota RETA, art. 32.2 LIRPF, modelo 130 y retenciones (2026-12-10)

Funciones `cuota_reta()`, `reduccion_art32_2()`, `pagos_fraccionados_130()`,
`retencion_factura_profesional()` y `autonomo_pagos()` (R/03_rentas.R) ↔ `cuotaReta`,
`reduccionArt32_2`, `pagosFraccionados130`, `retencionFacturaProfesional` y `autonomo`
(web/js/irpfsim.js). Parámetros: `reta_cotizacion`, `actividades_reduccion_art32_2`,
`pagos_fraccionados_130` y `retenciones_actividades_profesionales` en `params/<año>/estatal.yaml`.
Test: `tests/testthat/test-autonomos.R`; validador: casos `aut_*` y `aut130_*` de `tools/validar_js.R`.

Fuentes: Orden PJC/178/2025 (BOE-A-2025-3780) y Orden PJC/297/2026 (BOE-A-2026-7296), art. 15
(tablas y tipos del RETA); RDL 13/2022 (BOE-A-2022-12482) y art. 308.1.c) LGSS (BOE-A-2015-11724):
rendimiento computable = rendimiento neto + cuotas, menos el 7 % de gastos genéricos; Ley 35/2006,
arts. 32.2 y 101.5 (BOE-A-2006-20764); Real Decreto 439/2007, arts. 95, 109 y 110 (BOE-A-2007-6820).

**Cuota RETA** (base mínima del tramo). Tipo 2025: 28,30 + 1,30 + 0,90 (cese) + 0,10 (FP) + 0,80
(MEI) = 31,40 %; 2026: MEI 0,90 % → 31,50 %.

- 30.000 € antes de la cuota: 30.000 × 0,93 / 12 = 2.325 €/mes → tabla general, tramo 6
  (> 2.030 y ≤ 2.330), base 1.274,51. 2025: 1.274,51 × 31,40 % = 400,196 → **400,20 €/mes**,
  **4.802,40 €/año**. 2026: × 31,50 % = **401,47 €/mes**.
- 8.000 €: 620 €/mes → tabla reducida, tramo 1, base 653,59 × 31,40 % = 205,23 → **2.462,76 €/año**.
- 100.000 €: 7.750 €/mes → tramo 12, base 1.928,10 × 31,40 % = 605,42 → **7.265,04 €/año**.

**Art. 32.2.1.º (económicamente dependientes)**: 2.000 € más, si el rendimiento es inferior a
19.747,5 € y las demás rentas no pasan de 6.500 €, 6.498 € (rendimiento ≤ 14.047,5) o
6.498 − 1,14 × (rendimiento − 14.047,5); más 3.500 € (discapacidad) o 7.750 € (≥ 65 %, ayuda de
terceros o movilidad reducida). Sin gastos de difícil justificación (2.º.a).

- 15.000 €: 6.498 − 1,14 × 952,5 = 5.412,15; total 7.412,15 → rendimiento **7.587,85**.
- 15.000 € con 7.000 € de otras rentas: solo 2.000 → **13.000**.
- 30.000 € con discapacidad del 33 al 64 %: 2.000 + 3.500 → **24.500**.

**Art. 32.2.3.º (rentas inferiores a 12.000 €, incluida la actividad)**: 1.620 € si no pasan de
8.000; 1.620 − 0,405 × (rentas − 8.000) hasta 12.000; con la del art. 20, como máximo 3.700 €.

- 9.000 €: 1.620 − 405 = 1.215 → **7.785**.
- 6.000 € de actividad y 5.000 € de sueldo (rendimiento neto del trabajo 3.000; reducción del art. 20
  3.000): rentas 9.000 → 1.215, pero 3.700 − 3.000 = 700 → **5.300**.
- En los territorios forales no se aplica (tienen su propia norma).

**Modelo 130** (art. 110 RIRPF; ingresos y gastos repartidos por igual entre trimestres): por
trimestre, 20 % del rendimiento acumulado − retenciones acumuladas − pagos de los trimestres
anteriores; después, la minoración del art. 110.3.c (100 / 75 / 50 / 25 € con rendimiento del año
anterior ≤ 9.000 / 10.000 / 11.000 / 12.000 €), con el exceso a los trimestres siguientes.

- 40.000 de ingresos y 8.000 de gastos: cuota RETA sobre 32.000 (2.480 €/mes, tramo 7, base
  1.356,21 × 31,40 % = 425,85) = 5.110,20; rendimiento 26.889,80; trimestre: 20 % × 6.722,45 =
  **1.344,49** (total 5.377,96).
- El mismo, profesional con retención del 15 %: 6.000 € de retenciones; 1.344,49 − 1.500 < 0 en cada
  trimestre → **0**.
- 14.000 y 3.000: cuota sobre 11.000 (11.000 × 0,93 / 12 = 852,50 €/mes → reducida, tramo 2, base
  718,95 × 31,40 % = 225,75) = 2.709; rendimiento 8.291; trimestre 20 % × 2.072,75 = 414,55 − 100 = **314,55**.

**Retenciones** (art. 101.5.a LIRPF; art. 95.1 RIRPF): 15 % (1.000 € → 150); 7 % el año de inicio y
los dos siguientes (1.000 € → 70).

**Límite del 30 % de previsión social (art. 52.1.a LIRPF) y art. 32.2.** La ley y el Manual
Práctico de Renta 2025 de la AEAT («Reducciones por aportaciones y contribuciones a sistemas de
previsión social») solo dicen: «30 por 100 de la suma de los rendimientos netos del trabajo y de
actividades económicas obtenidos en el ejercicio», sin precisar si es antes o después de las
reducciones de los arts. 20 y 32.2. Sin verificación oficial, el motor mantiene el criterio previo:
trabajo antes del art. 20 (art. 19) y actividades **antes** del art. 32.2. Caso
`aut_ps_dependiente_md`: 4.000 € de actividad, dependiente, 5.000 € de alquiler, 1.500 € aportados → límite
30 % × 4.000 = **1.200** (no 0, aunque el art. 32.2.1.º deja el rendimiento en 0).
