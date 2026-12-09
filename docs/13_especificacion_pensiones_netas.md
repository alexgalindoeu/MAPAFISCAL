# Especificación: pensiones netas (nicho frente a calculadora-jubilacion.com)

Documento de trabajo para la sesión que tenga R y pueda implementar las reglas y parámetros
de este nicho en el motor de referencia (`R/`) y en su port (`web/js/irpfsim.js`) con paridad
al céntimo. Aquí no se toca el motor ni `params/`: solo se especifica. Sigue las «Reglas al
añadir normativa» de `CLAUDE.md` (fuente primaria, `estado` honesto, test + caso a mano +
caso del validador, sin cifras en el código) y el estilo de `docs/08_especificacion_nichos.md`.

Nicho: **pensión de jubilación bruta → pensión neta**, con páginas programáticas por
importe y por territorio. Competidor directo: <https://calculadora-jubilacion.com>.

---

## 0. Estado de la verificación (léase primero)

Este documento fue redactado **sin poder abrir el BOE ni la sede de la AEAT** (misma
limitación de red que en `docs/08` § 0). Por tanto:

- **Ningún valor nuevo de este documento puede darse por `confirmado`.** Los que se
  indican abajo van con `estado: pendiente` y la sesión que implemente debe cotejarlos con
  el BOE consolidado y con la Orden de cotización y la Orden de retenciones del ejercicio
  antes de subirlos a `confirmado`.
- Las cifras que aparecen en el § 1 atribuidas al competidor son **afirmaciones publicadas
  en su web** (visitada en la sesión de redacción); no son cifras de Mapafiscal ni se han
  cotejado con fuente oficial. No se adopta ninguna sin verificación.
- Lo que sí está en el repo y quedó `confirmado` con fuente (se hereda y se reutiliza):
  los bloques de `cotizaciones_trabajador` de `params/2026/estatal.yaml` (Orden
  PJC/297/2026, BOE-A-2026-7296) y toda la maquinaria de mínimos, escalas y reducción del
  art. 20 del motor.

Fuentes que habrá que citar (cotejar el literal antes de `confirmado`):

- LIRPF: <https://www.boe.es/buscar/act.php?id=BOE-A-2006-20764> (arts. 17, 18.2, 20, 56–61,
  63, 74, 76, 79).
- RIRPF: <https://www.boe.es/buscar/act.php?id=BOE-A-2007-6820> (arts. 80–84, en particular
  el art. 81.1: límite excluyente de retención; el art. 81.2 a 2) contempla el incremento de
  600 € para pensiones).
- LGSS (RDLeg 8/2015): <https://www.boe.es/buscar/act.php?id=BOE-A-2015-11430> (art. 127 bis,
  MEI).
- Orden de cotización de 2026: Orden PJC/297/2026, de 30 de marzo
  (BOE-A-2026-7296) — ya citada en `params/2026/estatal.yaml`; verificar en ella los tipos
  del MEI aplicables a **pensionistas**.
- Orden anual del Ministro de Hacienda sobre el procedimiento de retención sobre
  rendimientos del trabajo (la de cada ejercicio; la de 2026: **pendiente de localizar y
  verificar**).

---

## 1. Análisis del competidor: calculadora-jubilacion.com

### 1.1 Qué se visitó

- Portada (`/`): calculadora de pensión **bruta** (fecha de nacimiento, años cotizados,
  salario mensual bruto, número de pagas, régimen), con «sistema dual 2026» (opciones A y B
  de base reguladora), escenarios, PDF gratuito, y una sección «Por qué esta calculadora y
  no otra» que compara con «otras calculadoras».
- `/calculadora-pension-neta`: calculadora de pensión **neta**: bruto por paga o anual,
  12/14 pagas, edad, residencia fiscal (régimen común / País Vasco o Navarra / Ceuta o
  Melilla / fuera de España), pagadores, situación familiar del modelo 145, discapacidad,
  descendientes.
- `/pension-neta-por-importe`: página de tabla bruto→neto por importe anual, con
  calculadora incrustada.
- Páginas de nicho por colectivo enlazadas en portada: Guardia Civil, Policía Local,
  Mossos d'Esquadra, militares, profesores, Clases Pasivas, etc.

### 1.2 Fortalezas (hay que respetarlas y superarlas)

| Fortaleza | Detalle comprobado |
|---|---|
| Fórmula de base reguladora al día | Sistema dual de 2026 (RDL 2/2023): mejores bases de la ventana ampliada, opción A y B. En su portada citan RD 241/2026 (pensión máxima) y RDL 3/2026 (base máxima de cotización 5.101,20 €/mes). |
| Retención de IRPF con detalle | En la página de neta distinguen régimen común/foral/Ceuta-Melilla, situación 1/2/3 del modelo 145, discapacidad ≥ 33 %, descendientes, y afirman usar el procedimiento de la AEAT (escala de retenciones + mínimos + reducción del art. 20). |
| Página de tabla por importe | `/pension-neta-por-importe` con resumen rápido (límite excluyente + 600 €, progresión de la retención, mínimos a 65/75 años) y tabla generada «con el mismo motor que la calculadora». |
| UX y confianza | Sin registro, cálculo en el navegador, PDF, aviso honesto de que «es una estimación» y que no publican margen de error «porque no lo hemos medido». |

### 1.3 Debilidades concretas comprobadas

| Debilidad | Evidencia en su web |
|---|---|
| **Sin desglose real por territorio** | El selector de residencia solo cambia la retención en la calculadora; no hay páginas de pensión neta por comunidad autónoma ni tablas territoriales. País Vasco y Navarra aparecen agrupados en una opción, sin escala foral propia visible. |
| **Sin casos de validación citados** | Ninguna página visitada muestra un cálculo contrastado contra un ejemplo del Manual Práctico de la AEAT, de Renta Web o de la Seguridad Social. Ellos mismos reconocen no haber «medido» el margen de error frente al simulador oficial. |
| **Fuente citada por bloque, no por dato** | Citan RD 241/2026, RDL 3/2026, RDL 2/2023 y Ley 35/2006 como bloque; no hay un `fuente` por parámetro (tipo de retención, límite excluyente, porcentaje por años cotizados…). |
| **Retención estimada, no liquidación** | El IRPF es la retención estimada; no hay cuota líquida, deducciones autonómicas ni comparación «en la paga» vs «en la Renta». |
| **Sin MEI de pensionistas visible** | Ni la portada ni la página de neta mencionan el MEI aplicable a pensionistas desde 2025 (verificar alcance y tipo exactos: § 3.4). |
| **Tablas solo nacionales y solo 14 pagas** | La página de tabla por importe usa 14 pagas (con calculadora para 12); no hay tablas por comunidad. |
| **Sin fecha de revisión por dato** | Un único «Actualizado el …» por página; no hay registro de qué parámetro cambió ni cuándo. |

### 1.4 La jugada de Mapafiscal

1. **Liquidación real, no estimación**: el motor ya calcula IRPF completo (escalas
   estatal y autonómica, mínimos, DA 61.ª, deducciones autonómicas). La pensión neta se
   presenta con la retención en la paga **y** con el resultado en la Renta, algo que el
   competidor no tiene.
2. **Páginas por importe × territorio**: lo que el competidor tiene solo como selector,
   Mapafiscal lo tiene como páginas programáticas con el mismo motor que `web/irpf/`
   (`tools/generar_paginas_seo.mjs`), con `lastmod` honesto (`web/datos/seo_fechas.json`).
3. **Transparencia**: página `/validacion/` con casos citados del Manual de la AEAT y
   paridad R ↔ JS publicada; cada dato con `norma`, `fuente` y `estado` en el YAML y su
   «Contenido actualizado» en el pie.

---

## 2. Cálculo de la pensión neta: reglas

### 2.1 La pensión es un rendimiento del trabajo (art. 17 LIRPF)

Las pensiones de la Seguridad Social y Clases Pasivas son rendimientos del trabajo por el
art. 17.2.a) LIRPF. La página toma como entrada la **pensión bruta anual** (o bruto por
paga × pagas) y el número de pagas (12 o 14; la extra de junio y la de diciembre no cambian
el cómputo anual, solo la presentación).

Diferencias con un sueldo:

- **Sin cotización a cargo del trabajador por desempleo ni formación profesional**: el
  pensionista no cotiza por esos conceptos. El rendimiento íntegro coincide con el bruto
  (salvo MEI, § 2.4).
- **Las pensiones no generan derecho al art. 19.2.f) LIRPF** (otros gastos 2.000 €)? Verificar:
  el art. 19.2.f) se aplica a rendimientos íntegros del trabajo en general y el Manual de la
  AEAT lo aplica también a pensiones cuando procede. **`estado: pendiente`**: cotejar el
  Manual Práctico (sección de rendimientos del trabajo, pensiones) antes de decidir si las
  páginas lo aplican.
- **Reducción por obtención de rendimientos del trabajo (art. 20 LIRPF)**: sí aplica a
  pensiones (con el tope de pensiones máximas del art. 20.2, verificar literal). El motor
  ya lo calcula; comprobar que no excluye pensiones.
- **Mínimos por edad**: el mínimo del contribuyente sube a partir de los 65 (art. 58.1 y
  61 LIRPF). El motor ya lo aplica con la edad; las páginas fijarán la edad del
  escenario (65 años por defecto; tabla adicional a 75).

### 2.2 Retención de IRPF sobre pensiones (art. 81 RIRPF)

- Las pensiones están sujetas a retención por el art. 80.1.b) RIRPF, con el procedimiento
  del art. 81. El pagador aplica la escala anual de retenciones de la Orden de cada
  ejercicio, con los mínimos del modelo 145.
- **Límite excluyente con el incremento de 600 €** (art. 81.2.a)2.º RIRPF): por debajo de
  ese bruto anual con un solo pagador no se retiene. El importe exacto del ejercicio es el
  que fije la Orden de retenciones correspondiente: **`estado: pendiente`** (el competidor
  afirma «16.476 €» para 2026 en su página de tabla; **no se adopta sin verificar la
  Orden**).
- Decisión de la web: la cifra «neto en la paga» se calcula con el módulo de retención que
  ya emplea la calculadora de sueldo neto (`web/js/irpfsim.js`), ampliándolo con la marca
  de pensión (§ 2.3). La cifra «en la Renta» es la cuota líquida del motor. Las dos se
  muestran juntas: es una ventaja frente al competidor, que solo estima la retención.

### 2.3 Entradas nuevas del hogar (opcionales)

En `pe.trabajo` (R: `trabajo`), igual que las demás entradas opcionales del motor: si
faltan, el resultado es idéntico al actual.

| JS | R | Tipo | Significado |
|---|---|---|---|
| `esPension` | `es_pension` | lógico | el rendimiento dinerario es una pensión (jubilación, incapacidad, viudedad…) de un solo pagador |
| `pagasPensionAnuales` | `pagas_pension_anuales` | 12 o 14 | pagas al año (solo presentacional: parte el bruto anual en pagas) |
| `meiPensionista` | `mei_pensionista` | lógico | se aplica el MEI de pensionistas (defecto: true si `esPension` y el ejercicio lo prevé, salvo exención; ver § 2.4) |

Comprobaciones del motor con `es_pension`:

1. Cotizaciones del trabajador (`cotizaciones_ss`): en un hogar de pensión pura valen 0 y
   no se calculan (no hay desempleo ni FP ni contingencias comunes).
2. MEI de pensionistas: si `mei_pensionista`, se añade la cuota del § 2.4 como minoración
   del rendimiento (gasto no deducible sino cotización soportada: como las cotizaciones,
   gasto deducible del art. 19.2.c)). Nueva salida de desglose:
   `cotizaciones_pensionista_mei`.
3. Retención: se usa el procedimiento de pensión (límite excluyente + 600 €) si
   `esPension` y hay un solo pagador.
4. Todo lo demás (escalas, mínimos, art. 20, DA 61.ª) sin cambios.

### 2.4 MEI de pensionistas (desde 2025): especificación con `estado: pendiente`

Desde el 1-1-2025 el MEI alcanza a las pensiones contributivas de la Seguridad Social
(jubilación, incapacidad permanente, viudedad, orfandad y a favor de familiares). Bloque
nuevo en `params/<año>/estatal.yaml` (o `pensiones.yaml`):

```yaml
mei_pensionistas:
  norma: "Art. 127 bis LGSS (RDLeg 8/2015), en la redacción que lo extiende a pensionistas desde 1-1-2025"
  fuente: "Texto consolidado de la LGSS en el BOE (art. 127 bis); Orden PJC/297/2026 (BOE-A-2026-7296), tipos de 2026"
  estado: pendiente          # cotejar: tipos de 2026 sobre pensiones, reparto pensionista/entidad pagadora, exenciones
  tipo_total: 0.0090         # VERIFICAR: total de MEI de 2026 (el mismo que para trabajadores en activo: 0,90 % según params/2026)
  reparto_pensionista: pendiente   # VERIFICAR: qué parte asume el pensionista y cuál la entidad pagadora en 2026
  exenciones: pendiente      # VERIFICAR: pensiones no sujetas (no contributivas, mínimas…); precisar el literal
```

**Regla dura**: hasta que la sesión que implemente no coteje el art. 127 bis LGSS y la
Orden PJC/297/2026, el motor **no** aplica MEI a pensiones (las páginas lo muestran como
«pendiente de reflejar» o no lo mencionan). Nunca un 0,90 % «porque el competidor no lo
tiene y lo rellenamos nosotros». Si la verificación falla, el bloque queda `pendiente` y la
web lo declara.

### 2.5 Casos que el motor debe cubrir (para tests y validador)

| Caso | Entradas | Qué debe pasar |
|---|---|---|
| P-a Pensión básica 14 pagas | soltero, 68 años, pensión bruta 14.000 €/año, un pagador | retención según escala de pensión (comprobar límite excluyente), mínimo a 65+, art. 20 aplicado |
| P-b Pensión + Mínimo a 75 | idem, 76 años | mínimo del contribuyente incrementado (art. 61) |
| P-c Dos pensiones | jubilación + viudedad | dos pagadores: procedimiento de retención de varios pagadores (verificar en la Orden) |
| P-d Pensión exenta | incapacidad permanente absoluta o gran invalidez (art. 7.a) LIRPF) | rendimiento exento; el formulario debe pedirlo como exención, no como retención 0 |
| P-e Pensión + alquiler | jubilación con rendimientos de capital inmobiliario | liquidación completa con imputación/alquiler (motor ya lo hace) |
| P-f Foral | la misma P-a con residencia en Álava y en Navarra | escalas forales de `params/<año>/foral_*.yaml` y `navarra.yaml` |

Los importes esperados de cada caso se fijan en `docs/03_casos_validacion.md` **calculándolos
a mano con el Manual Práctico de la AEAT** (hay ejemplos de retención y de liquidación con
pensiones; citar página y ejercicio). Prohibido fijar un caso contra la salida del propio
motor (sería circular).

---

## 3. Parámetros nuevos (`params/<año>/pensiones.yaml`)

Un solo fichero nuevo por ejercicio (heredando de 2025→2026 como el resto):

```yaml
pensiones:
  norma: "Arts. 17.2.a), 20, 58.1 y 61 LIRPF; arts. 80.1.b), 81.1 y 81.2 RIRPF"
  fuente: "Texto consolidado de la LIRPF (BOE-A-2006-20764) y del RIRPF (BOE-A-2007-6820) en el BOE; Orden de retenciones del ejercicio (añadir al cotejar)"
  estado: pendiente
  retencion:
    limite_excluyente_anual: pendiente    # VERIFICAR en la Orden de retenciones del ejercicio (límite del art. 81.1 + incremento de 600 € del art. 81.2)
    incremento_pensiones: 600             # VERIFICAR el literal del art. 81.2 RIRPF
    pagadores_multiples: pendiente        # VERIFICAR: límites de retención con varios pagadores para pensiones
  mei:
    # ver § 2.4: bloque separado mei_pensionistas hasta cotejar
  pagas:
    meses_extra: [junio, diciembre]       # presentacional; el cómputo anual no cambia
```

La escala de retenciones (tramos de la Orden) **no se copia a mano aquí**: la sesión que
implemente la transcribirá de la Orden vigente al YAML con `estado: confirmado` y cita de
la Orden, o dejará el módulo de retención reutilizando lo que ya hace la web para sueldos.

---

## 4. Estructura de páginas SEO

Todas las páginas nuevas: **`noindex` y fuera del sitemap hasta nueva orden del dueño**
(decisión de `docs/12`). Se generan con `node tools/generar_paginas_seo.mjs` y sus datos
con un nuevo bloque en `tools/generar_datos_seo.R` (`seo_pensiones_*.json`).

| Nivel | URL | Contenido |
|---|---|---|
| Hub | `/pensiones-netas/` | índice de importes y territorios, explicación del método, enlaces a la calculadora |
| Por importe | `/pensiones-netas/<importe>-euros/` | tabla bruto→neto para 14 y 12 pagas, retención, «en la Renta», edad 65 y 75. Importes: mismo criterio que sueldos (los ya publicados en #148/#150: cada 50 €/100 € por debajo de 3.000 y cada 100/500 encima; fijar en la sesión) |
| Por importe × territorio | `/pensiones-netas/<importe>-euros/<ccaa>/` | la misma tabla con la escala y deducciones autonómicas de la CCAA (17 + 2 forales + Ceuta/Melilla), reutilizando la maquinaria GEO de #141 |
| Tabla por importe | `/pensiones-netas/tabla/` | tabla grande 600 €–3.500 €/paga en pasos de 50 €, con enlaces a cada importe (el equivalente de la página del competidor, pero por territorio enlazado) |
| Exentas | `/pensiones-netas/exentas/` | incapacidades permanente absoluta y gran invalidez (art. 7.a LIRPF), con `estado` y fuente |

Nombres de URL en minúsculas sin acentos, como el resto del sitio. El hub y la tabla
enlazan todas las páginas; ninguna página huérfana.

---

## 5. Datos estructurados

Por página (JSON-LD, como el resto del sitio):

- `WebPage` + `BreadcrumbList` (Inicio › Pensiones netas › Importe › CCAA).
- `FAQPage` con las preguntas de la página (¿cuánto me retienen?, ¿cambia con 12 o 14
  pagas?, ¿mi pensión está exenta?): solo preguntas cuya respuesta esté verificada con
  `fuente`.
- `Dataset` en la página `/tabla/` con nombre, descripción, licencia (CC0) y rango temporal
  del ejercicio: es la forma de dejar claro que la tabla la genera un motor reproducible.
- **No** usar `SoftwareApplication` con `aggregateRating` inventado.

---

## 6. Plan de lanzamiento (ordenado)

1. **Verificación de fuentes** (media sesión): art. 127 bis LGSS + Orden PJC/297/2026
   (MEI de pensionistas), Orden de retenciones del ejercicio (límite excluyente y escala),
   art. 81 RIRPF (600 €), arts. 20 y 61 LIRPF aplicados a pensiones. Cerrar `estado` de
   `params/<año>/pensiones.yaml` y `mei_pensionistas`.
2. **Motor**: entradas opcionales `es_pension` / `pagas_pension_anuales` /
   `mei_pensionista` (si el MEI quedó `confirmado`), test en `tests/testthat/`, caso en
   `tools/validar_js.R`, «VALIDADOR OK», `npm test`.
3. **Casos a mano** en `docs/03_casos_validacion.md` (P-a…P-f del § 2.5) con citas del
   Manual Práctico; regenerar `/validacion/`.
4. **Generador de páginas**: `seo_pensiones_*.json` + plantilla de `/pensiones-netas/`
   (noindex). Revisión de textos (nada de cifras sin fuente en la prosa).
5. **Publicación** del bloque (sigue noindex) y petición del dueño para pasar a indexado
   cuando los casos estén en verde y la página `/validacion/` los muestre.

## 7. Riesgos

| Riesgo | Mitigación |
|---|---|
| La Orden de retenciones de 2026 puede no estar publicada o ser difícil de cotejar | Publicar primero las páginas «en la Renta» (liquidación completa, que no depende de la Orden) y añadir la columna «en la paga» cuando la retención esté `confirmada` |
| MEI de pensionistas con reparto no verificado → cifra falsa | El bloque nace `pendiente` y no se aplica; avisar en la página; es exactamente lo contrario de lo que haría una calculadora sin estándar de fuentes |
| Canibalizar `web/irpf/` | URL propia `/pensiones-netas/`, título y H1 distintos, enlaces cruzados solo desde hub |
| El competidor añade CCAA | Mapafiscal ya tiene el motor territorial y `/validacion/`: mantener el estándar (fuente por dato) y la ventaja es estructural |
| Volumen de páginas | Empezar por importes redondos y CCAA grandes; ampliar igual que #148/#150 con `noindex` |

---

## 8. Matriz de URLs y keywords (ampliación)

Consulta típica del usuario (intención «conozco un importe, quiero saber el neto»): la
misma que la calculadora de sueldo, pero con «pensión» y «paga». Patrones de URL y
keywords objetivo por nivel:

| URL | Keyword principal | Variantes en el H1/intro |
|---|---|---|
| `/pensiones-netas/` | «pensión neta» / «calculadora pensión neta» | «de bruto a neto», «retención IRPF pensión» |
| `/pensiones-netas/1500-euros/` | «pensión de 1500 euros, ¿cuánto me retienen?» | «neta de 1.500 € en 14 pagas», «1.500 € brutos al año» |
| `/pensiones-netas/1500-euros/madrid/` | «pensión neta Madrid» | «cuánto se paga de IRPF en Madrid con una pensión de 1.500 €» |
| `/pensiones-netas/tabla/` | «tabla retención IRPF pensiones» | «cuánto se queda Hacienda de una pensión» |
| `/pensiones-netas/exentas/` | «¿las pensiones pagan IRPF?» | «pensión exenta de IRPF», «incapacidad permanente absoluta IRPF» |

Reglas de la matriz: un solo H1 por página sin duplicar literal entre niveles (el
territorio entra en H1 y title solo en el nivel × territorio); las variantes de edad
(65/75) y de pagas (12/14) van **dentro de la página** como tabla secundaria, no como URL
propia, para no partir el volumen. «Pensión máxima neta» no es URL propia en la primera
fase: es una sección del hub con la pensión máxima del ejercicio **solo cuando el importe
esté cotejado con su norma** (el competidor cita RD 241/2026; no se adopta sin verificar).

## 9. Plantilla de página (por importe × territorio)

Estructura de arriba a abajo, con la política de fuentes aplicada a cada bloque:

1. **H1 + frase de entrada**: «Pensión neta de X € en {territorio} (14 pagas)».
2. **Tabla principal**: bruto por paga × 14 → bruto anual → retención anual → neto por
   paga → neto al año, para el escenario estándar (65 años, soltero, un pagador). Pie de
   tabla: «Escenario estándar; usa la calculadora para tu caso».
3. **Tabla secundaria**: la misma pensión a 12 pagas y a los 75 años (mínimo incrementado).
4. **Desglose explicado** (la ventaja del motor): cotizaciones (0 salvo MEI de
   pensionistas si quedó `confirmado`), mínimo del contribuyente aplicado, reducción del
   art. 20, DA 61.ª, escala estatal y autonómica. Cada fila con su dato de `params/`.
5. **Comparativa de territorios**: mini-tabla «el mismo bruto en 5 comunidades grandes»
   con enlaces (interlinking, solo entre páginas ya generadas).
6. **FAQ** (4–6 preguntas, solo respuestas con fuente verificada) + JSON-LD `FAQPage`.
7. **Pie metodológico**: fecha «Contenido actualizado», enlace a `/validacion/` y a la
   norma de cada parámetro usado (los `pendiente` se declaran como tales en la página).

La calculadora embebida es la del sitio (no una nueva): pre-rellenada con el importe y el
territorio de la página, con los campos de pensión (§ 2.3).

## 10. Casos límite adicionales (para tests y validador)

| Caso | Qué se comprueba |
|---|---|
| P-g Atrasos de pagas | «atrasos» pagados en un pago: el motor no calcula el art. 14.2 RIRPF (prorrateo de atrasos fuera del ejercicio): la página lo declara fuera de alcance |
| P-h Cambio 12→14 pagas a igual bruto anual | el bruto anual no cambia; la retención por paga sí (pagas distintas): comprobar que el desglose lo muestra |
| P-i Pensión + trabajo a tiempo parcial | dos pagadores con salario y pensión: procedimiento de retención de varios pagadores (verificar en la Orden) |
| P-j Gananciales (pensión compartida) | la pensión del titular solo cuenta en su ámbito; la del cónyuge en el suyo (regla de ámbito de CLAUDE.md) |
| P-k Pensión mínima | retención 0 por debajo del límite excluyente: comprobar que la página no muestra «−0 €» confuso y lo explica |
| P-l Mínimo consumido por el alquiler | pensión + alquiler donde la cuota autonómica se ve alterada: el tipo efectivo del IRPF cambia por territorio (páginas × CCAA justificadas) |

## 11. Interlinking y sitemap interno

- Desde `web/irpf/<ccaa>/` y `web/comparar-sueldo/`: un enlace contextual «¿Y de la
  pensión?» solo desde páginas que ya estén indexadas, para no transferir señales de
  página noindex.
- El hub `/pensiones-netas/` es el único nodo enlazado desde la portada (navegación o pie)
  mientras el bloque esté noindex.
- `web/datos/seo_fechas.json` incorpora las páginas nuevas con el mismo mecanismo (hash +
  fecha) para el `lastmod` futuro.
