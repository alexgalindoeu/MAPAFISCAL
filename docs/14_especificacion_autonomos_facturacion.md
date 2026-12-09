# Especificación: autónomos por facturación (nicho frente a sueldonetoautonomo.es)

Documento de trabajo para la sesión que tenga R y pueda implementar lo que aquí se
especifica en el motor de referencia (`R/`) y en su port (`web/js/irpfsim.js`) con paridad
al céntimo. Aquí no se toca el motor ni `params/`: solo se especifica. Sigue las «Reglas al
añadir normativa» de `CLAUDE.md` y el estilo de `docs/08_especificacion_nichos.md`.

Nicho: **cuota de autónomos por tramo de ingresos netos + IRPF → lo que queda cada mes**,
con páginas programáticas por tramo de facturación y por territorio. Competidor directo:
<https://sueldonetoautonomo.es>. Punto de partida en el repo: la sección existente
`web/autonomos/<ccaa>/index.html` (una página por comunidad).

---

## 0. Estado de la verificación (léase primero)

Redactado **sin poder abrir el BOE ni la web de la Seguridad Social** (misma limitación que
`docs/08` § 0). Consecuencias:

- Los tramos y cuotas del § 3.1 van **`estado: pendiente`** hasta cotejar el art. 308 LGSS
  y la Orden de cotización de 2026 (Orden PJC/297/2026, BOE-A-2026-7296, ya citada en el
  repo para el MEI: verificar en ella los tipos RETA de 2026).
- Las cifras atribuidas al competidor en el § 1 son **afirmaciones de su web** (visitada en
  la sesión de redacción). No se adopta ninguna sin fuente oficial.
- Lo que ya está `confirmado` en el repo y se reutiliza: `cotizaciones_trabajador` de
  `params/2026/estatal.yaml` (para la comparativa asalariado), escalas y mínimos del IRPF,
  reducción del art. 32 LIRPF (verificar que el motor la implementa; si no, es una regla
  nueva con su test).

Fuentes a citar:

- LGSS (RDLeg 8/2015): <https://www.boe.es/buscar/act.php?id=BOE-A-2015-11430> (art. 308,
  cotización de trabajadores por cuenta propia por rendimientos netos; DT 30.ª, tarifa plana
  y bonificaciones).
- Orden PJC/297/2026, de 30 de marzo (BOE-A-2026-7296): tipos de cotización del RETA de
  2026 y MEI.
- LIRPF: <https://www.boe.es/buscar/act.php?id=BOE-A-2006-20764> (arts. 27, 28, 29, 30, 32,
  101, 103; DA 61.ª).
- RIRPF: <https://www.boe.es/buscar/act.php?id=BOE-A-2007-6820> (arts. 11–13, pagos
  fraccionados y retenciones de actividades profesionales).
- Estimación objetiva (módulos): DT 32.ª LIRPF; el repo ya la tiene en
  `params/2026/estatal.yaml` (`estimacion_objetiva`, `pendiente`) — este nicho es de
  estimación directa; los módulos quedan fuera.

---

## 1. Análisis del competidor: sueldonetoautonomo.es

### 1.1 Qué se visitó

- Portada (`/`): calculadora con sliders (facturación mensual 500–10.000 €, gastos
  deducibles) que muestra: neto mensual, «de cada 100 € te quedan X», desglose cuota SS /
  IRPF / IVA, «para ganar X netos necesitas facturar Y», y una tabla comparativa
  autónomo vs asalariado (bruto equivalente, coste empresa).
- El dominio se comporta como **una sola página**: la URL `/cuota-autonomos` devuelve la
  misma calculadora, con el bloque «Cuota de autónomos 2026: tabla completa de 15 tramos»
  (rendimiento neto mensual → cuota mensual plana: 200 €, 220 €, 260 €, … 590 €, «congelados
  respecto a 2025»), la tarifa plana («80 €/mes los primeros 12 meses»), y secciones de
  retenciones en facturas (15 %/7 %/2 %/0 %) y tipos de IVA.
- Lead magnet: PDF de pago («Entender exactamente a dónde va mi dinero — 14 €»).

### 1.2 Fortalezas

| Fortaleza | Detalle comprobado |
|---|---|
| UX de sliders con «ayuda inversa» | «Para ganar 2.500 € netos necesitas facturar 3.342 €»: es la consulta que más duele al autónomo nuevo y la resuelve bien. |
| El IVA como no-ingreso | Aísla visualmente el IVA («no es tuyo») y avisa del pago trimestral: buen enfoque pedagógico. |
| Comparativa asalariado | Traduce el neto del autónomo al bruto equivalente del asalariado (el motor de Mapafiscal puede hacerla exacta, no aproximada). |
| Tabla de tramos | Da el concepto correcto (cuota por rendimientos netos reales desde 2023). |

### 1.3 Debilidades concretas comprobadas

| Debilidad | Evidencia en su web |
|---|---|
| **Una sola página (dominio-catalogo sin páginas programáticas)** | La «página» `/cuota-autonomos` es la portada repetida. No hay páginas por tramo, ni por territorio, ni por situación. Volumen SEO: ~1 URL. |
| **Cuota plana por tramo, sin base de cotización** | Publica una única cuota mensual por tramo (p. ej. «2.330–2.760 € → 340 €») sin explicar que la cuota real depende de la **base elegida** dentro de la horquilla del tramo y del tipo del RETA (contingencias comunes + MEI + cese + mutua). Sin fuente citada por tramo, ni referencia al art. 308 LGSS. |
| **Sin desglose por comunidad autónoma** | Cero páginas territoriales; el IRPF se estima igual para toda España, sin escalas autonómicas ni **deducciones autonómicas** (el activo diferencial de Mapafiscal). |
| **IRPF tosco** | Un importe estimado («IRPF −375 €») sin explicar si es retención en facturas, pagos fraccionados del modelo 130 o liquidación anual; ni reducción del art. 32, ni DA 61.ª, ni mínimo personal/familiar. |
| **Fechas sin fuente** | «Datos fiscales verificados según normativa vigente» y «congelados respecto a 2025» sin citar ninguna norma ni BOE; tarifa plana «80 €/mes» sin citar DT 30.ª LGSS (el importe se actualiza anualmente: verificar). |
| **Sin casos de validación** | Ningún ejemplo contrastado con Renta Web, con el simulador de la SS ni con el Manual de la AEAT. |

### 1.4 La jugada de Mapafiscal

1. **Cuota real por base, no cuota plana**: parametrizar el art. 308 LGSS (tramos con base
   mínima y máxima de cotización) y calcular la cuota con los tipos del RETA de la Orden
   de cotización, mostrando horquilla (base mínima–máxima del tramo) en lugar de una
   cifra sola.
2. **Motor real de deducciones autonómicas**: el IRPF del autónomo se liquida con el motor
   (base general, rendimientos de actividades económicas del art. 28, art. 32, DA 61.ª,
   mínimos) y con las deducciones de la comunidad, que el competidor no tiene. Las
   páginas por territorio son la superación directa.
3. **Páginas programáticas por tramo × territorio** extendiendo `web/autonomos/`, con
   `norma`/`fuente`/`estado` por dato y `/validacion/` con casos citados.

---

## 2. Cálculo: reglas

### 2.1 Del volumen facturado al rendimiento neto

Para la página el usuario da dos números: **facturación mensual (sin IVA)** y **gastos
deducibles mensuales**. Cadena de cálculo:

1. Rendimiento neto previo = facturación − gastos deducibles.
2. **Gastos difíciles de justificar (art. 32 LIRPF)**: 5 % del rendimiento, máx. 2.000 €
   anuales (verificar literal vigente; el motor: regla nueva si no la tiene).
3. **Cuota de la Seguridad Social**: gasto deducible del art. 28.2.a) LIRPF (la cuota del
   RETA es deducible; verificar que la tarifa plana también lo es). Se calcula con el § 2.2.
4. Rendimiento neto reducido = previo − cuota SS (− gastos difíciles).
5. IRPF: rendimiento de actividades económicas → base general del declarante (persona
   sola por defecto, con edad y situación familiar del escenario), DA 61.ª, mínimos,
   escala estatal + autonómica, **deducciones autonómicas aplicables**, y el
   pagos fraccionados del modelo 130 (20 % del rendimiento del trimestre) solo como
   columna informativa si el usuario marca «profesional».
6. Retención en facturas: 7 %/15 % para actividades profesionales (art. 103 RIRPF;
   verificar porcentajes del ejercicio) y 0 % para actividades empresariales: columna
   informativa, no entra en la liquidación.

### 2.2 Cuota del RETA por tramos (art. 308 LGSS)

El competidor publica una cuota plana por tramo; la regla real es: rendimiento neto anual
del tramo → horquilla de **base de cotización** elegible → cuota = base × tipo total
(contingencias comunes + MEI + cese actividad + formación…; la cobertura de accidentes la
paga la mutua con su tarifa: modelarla como el rango oficial o excluirla con aviso;
**verificar en la Orden**).

Parámetros (`params/<año>/cotizaciones_reta.yaml`):

```yaml
cotizaciones_reta:
  norma: "Art. 308 LGSS (RDLeg 8/2015); Orden PJC/297/2026, de 30 de marzo (tipos de 2026)"
  fuente: "Texto consolidado de la LGSS en el BOE (art. 308); BOE-A-2026-7296 (Orden PJC/297/2026)"
  estado: pendiente            # subir a confirmado al cotejar tramos y tipos de 2026
  tramos:                      # VERIFICAR cada fila en el art. 308 vigente: rendimiento neto anual → base mín/máx
    - { rendimiento_hasta: 670,      base_min: pendiente, base_max: pendiente }
    - { rendimiento_hasta: 900,      base_min: pendiente, base_max: pendiente }
    - { rendimiento_hasta: 1125.90,  base_min: pendiente, base_max: pendiente }
    - { rendimiento_hasta: 1300,     base_min: pendiente, base_max: pendiente }
    - { rendimiento_hasta: 1500,     base_min: pendiente, base_max: pendiente }
    - { rendimiento_hasta: 1700,     base_min: pendiente, base_max: pendiente }
    - { rendimiento_hasta: 1850,     base_min: pendiente, base_max: pendiente }
    - { rendimiento_hasta: 2030,     base_min: pendiente, base_max: pendiente }
    - { rendimiento_hasta: 2330,     base_min: pendiente, base_max: pendiente }
    - { rendimiento_hasta: 2760,     base_min: pendiente, base_max: pendiente }
    - { rendimiento_hasta: 3190,     base_min: pendiente, base_max: pendiente }
    - { rendimiento_hasta: 3620,     base_min: pendiente, base_max: pendiente }
    - { rendimiento_hasta: 4050,     base_min: pendiente, base_max: pendiente }
    - { rendimiento_hasta: 6000,     base_min: pendiente, base_max: pendiente }
    - { rendimiento_hasta: .inf,     base_min: pendiente, base_max: pendiente }
  tipos:
    contingencias_comunes: pendiente   # VERIFICAR en la Orden PJC/297/2026 (18,80 % en ejercicios anteriores)
    mei: pendiente                     # VERIFICAR (el de trabajadores en activo está confirmado en params/2026: coherenciar)
    cese_actividad: pendiente          # VERIFICAR (0,90 % ordinario; reducciones y voluntario)
  base_tope_maxima: pendiente          # VERIFICAR: base máxima del RETA = base máxima del Régimen General (5.101,20 €/mes en 2026, confirmado)
  prorrateo_alta_baja: pendiente       # VERIFICAR: días de alta/baja durante el año
```

Nota sobre los tramos: el competidor pone el tercer tramo «900–1.166 €» y este documento
escribe 1.125,90 como *recordatorio de que hay que cotejar los importes exactos*; la sesión
que implemente transcribirá el art. 308 literal y **borrará este comentario**. Nada se
publica con un tramo `pendiente`.

### 2.3 Tarifa plana y bonificaciones (DT 30.ª LGSS)

```yaml
bonificaciones_autonomos:
  norma: "DT 30.ª LGSS (RDLeg 8/2015), en la redacción del RDL 13/2022"
  fuente: "Texto consolidado de la LGSS en el BOE (DT 30.ª); Orden PJC/297/2026 (importe de 2026)"
  estado: pendiente
  tarifa_plana_mensual: pendiente     # VERIFICAR: importe 2026 (se actualiza anualmente; el competidor dice 80 € sin fuente)
  tarifa_plana_meses: 12              # VERIFICAR
  prorroga_bajos_ingresos: pendiente  # VERIFICAR: 12 meses más si no supera el SMI anual (condición exacta)
  colectivos_24_36_meses: pendiente   # VERIFICAR: discapacidad ≥ 33 %, violencia de género, terrorismo (duración exacta por colectivo)
```

En las páginas, la tarifa plana entra como escenario alternativo («primer año»), no
sustituyendo la cuota ordinaria: así se ve la diferencia de neto real del primer año.

### 2.4 Dónde entra en el motor

- **Ninguna regla de liquidación cambia**: el rendimiento de actividades económicas ya es
  una entrada del motor (base general). Lo único nuevo son:
  1. `actividades_economicas` como entrada estructurada (opcional) en `pe`: lista de
     `{rendimiento_neto, cotizaciones_ss, retenciones}` para que la web pueda pedir
     facturación y gastos y derivar el resto (hoy se introducen ya como rendimientos
     netos; la derivación puede quedarse en la capa web si el motor no la necesita).
  2. El **art. 32 LIRPF** (gastos difíciles de justificar) como regla nueva del motor si no
     existe: `articulo_32_actividades: {porcentaje: pendiente, maximo_anual: pendiente}` en
     `estatal.yaml`, test + caso a mano + caso del validador.
  3. La cuota RETA no es del IRPF: se calcula en la capa web/generador a partir de
     `cotizaciones_reta.yaml` y entra al hogar como `cotizacionesSs` del rendimiento. El
     validador R ↔ JS debe cubrir el cálculo de cuota (misma función en los dos lados).

---

## 3. Estructura de páginas SEO

Todas las páginas nuevas: **`noindex` y fuera del sitemap hasta nueva orden** (decisión de
`docs/12`). Se genera con `node tools/generar_paginas_seo.mjs` (nuevo bloque
`seo_autonomos_*.json` de `tools/generar_datos_seo.R`).

| Nivel | URL | Contenido |
|---|---|---|
| Hub | `/autonomos/` | reescritura del hub actual: índice de tramos y territorios, método y fuentes |
| Por tramo | `/autonomos/<tramo>-euros-mes/` | facturación mensual del tramo (p. ej. `2000-euros-mes`): cuota SS (horquilla), IRPF, neto, IVA a apartar, «para ganar X netos facturas Y», comparativa asalariado (exacta con el motor, no aproximada). Tramos: 12–14 importes (500, 800, 1.000, 1.200, 1.500, 1.800, 2.000, 2.500, 3.000, 3.500, 4.000, 5.000, 6.000 €/mes), fijar en la sesión |
| Por tramo × territorio | `/autonomos/<tramo>-euros-mes/<ccaa>/` | la misma página con escala y deducciones autonómicas de esa CCAA (reutiliza la estructura GEO de `web/autonomos/<ccaa>/`) |
| Tarifa plana | `/autonomos/tarifa-plana/` | escenarios primer año/prórroga/colectivos, con el `estado` de cada importe visible |
| Cuotas | `/autonomos/cuotas-<año>/` | tabla del art. 308 (bases min/max por tramo + tipos), el equivalente honesto de la tabla del competidor |

### 3.1 Datos estructurados

- `WebPage` + `BreadcrumbList` (Inicio › Autónomos › Tramo › CCAA).
- `FAQPage`: solo preguntas respondidas con fuente verificada (¿qué cuota pago por
  rendimiento X? → art. 308 + Orden; ¿cuándo toca el 130? → RIRPF art. 12/13).
- `Table`/`Dataset` en `/autonomos/cuotas-<año>/`.
- Prohibido `aggregateRating` inventado.

---

## 4. Plan de lanzamiento (ordenado)

1. **Verificación** (media sesión): art. 308 LGSS (tramos y bases min/max), Orden
   PJC/297/2026 (tipos RETA, MEI, cese, tope de base), DT 30.ª (tarifa plana y
   bonificaciones), art. 32 LIRPF, arts. 12–13 y 103 RIRPF (retenciones/pagos
   fraccionados). Cerrar `estado` de los dos YAML nuevos.
2. **Motor**: regla del art. 32 si falta (R + JS, test, caso a mano en `docs/03`, caso en
   `tools/validar_js.R`, «VALIDADOR OK», `npm test`); función de cuota RETA compartida
   R/JS con tests.
3. **Generador**: `seo_autonomos_*.json` + plantillas (noindex); regenerar `web/autonomos/`
   actual como nivel de territorio.
4. **Publicación** del bloque; el hub puede enlazar desde la portada sin indexar aún.
5. **Indexado**: petición al dueño cuando `/validacion/` muestre los casos del RETA y del
   art. 32.

## 5. Riesgos

| Riesgo | Mitigación |
|---|---|
| Tramos/tipos de 2026 cambian o no se publican a tiempo | Publicar con el último ejercicio `confirmado` (2025) y etiqueta de ejercicio visible; el generador usa `params/<ejercicio>/` |
| La cuota «plana» del competidor es más simple de entender | Mostrar horquilla (base mín–máx) con explicación de una línea; la honestidad es el ángulo comercial |
| La mutua (accidentes de trabajo) no tiene tipo único | Excluir de la cuota con aviso «+ cotización de accidentes según tarifa de tu mutua» en lugar de inventar un tipo |
| Canibalizar `web/autonomos/<ccaa>/` | Las fichas territoriales pasan a ser el nivel del mismo árbol; redirecciones internas coherentes desde el hub |
| Pluralidad de situaciones (profesional vs empresarial, módulos) | El nicho es estimación directa; módulos fuera (ya está la decisión del repo, `estimacion_objetiva` `pendiente`); retenciones solo como columna informativa |

---

## 6. Matriz de URLs y keywords (ampliación)

Intención del usuario: «voy a darme de alta / facturo X, ¿cuánto me queda?». La palabra
clave de volumen es «cuota de autónomos»; la de conversión es «cuánto me queda de facturar».

| URL | Keyword principal | Variantes |
|---|---|---|
| `/autonomos/` | «cuota de autónomos» | «cuánto paga un autónomo al mes» |
| `/autonomos/cuotas-2026/` | «cuotas autónomos 2026» | «tabla cuota autónomos por ingresos» (el contenido cuelga de `params/<ejercicio>/`; si el ejercicio no está `confirmado`, la página se genera para el último confirmado y lo dice en el H1) |
| `/autonomos/2000-euros-mes/` | «facturar 2000 € al mes, cuánto queda» | «cuánto paga de autónomos facturando 2000 €» |
| `/autonomos/2000-euros-mes/madrid/` | «cuota autónomos Madrid» | «IRPF autónomo Madrid» |
| `/autonomos/tarifa-plana/` | «tarifa plana autónomos» | «cuánto cuesta darse de alta como autónomo» |

Reglas: los importes de tramo usan el **rendimiento neto mensual aproximado** que ya
publica la SS para orientar (no el bruto facturado): la página aclara en una línea la
diferencia entre facturar y rendimiento neto (es la confusión que el competidor alimenta).
12/14 «pagas» no aplican aquí: el autónomo cobra por facturas; no existe la tabla de pagas
y no se inventa.

## 7. Contenido de la página de tramo (plantilla)

1. **H1 + entrada**: «Facturar X €/mes como autónomo: cuota, IRPF y lo que te queda».
2. **Tarjeta de resultado**: neto mensual, cuota SS (horquilla base mín–máx del tramo),
   IRPF (liquidación anual prorrateada a 12 meses), IVA estimado a apartar.
3. **«Para ganar X € netos, facturas Y €»**: la ayuda inversa del competidor, pero
   calculada con la liquidación real (el punto de equilibrio se resuelve iterando el
   cálculo, no con un tipo fijo).
4. **Tabla por escenario**: ordinario / primer año (tarifa plana, si está `confirmada`) /
   profesional con retención en facturas.
5. **Desglose de la cuota**: contingencias comunes, MEI, cese de actividad, mutua (con
   aviso de tarifa variable); cada fila con `norma`/`fuente`.
6. **Desglose del IRPF**: rendimiento neto (facturación − gastos − cuota SS, − art. 32),
   DA 61.ª, mínimos, escala estatal + autonómica, **deducciones autonómicas aplicadas**
   (el diferencial del nicho).
7. **Comparativa asalariado**: el bruto equivalente exacto con el motor (no el ~
   aproximado del competidor), con enlace a `web/comparar-sueldo/`.
8. **FAQ con fuente** + `BreadcrumbList` + fecha «Contenido actualizado».

## 8. Modelo 130, retenciones y comportamiento de la web

- El **modelo 130** (20 % del rendimiento neto del trimestre, mínimo por tramo; verificar
  cuota mínima y fraccionamiento en la Orden de pagos fraccionados del ejercicio) es un
  **adelanto**: las páginas lo muestran como columna «pagos fraccionados estimados» y el
  neto «en la Renta» ya lo descuenta de la liquidación. Jamás se suma al IRPF estimado del
  competidor (doble conteo).
- La **retención en facturas** (7/15 % profesionales; verificar tipos del ejercicio en el
  art. 103 RIRPF y su Orden) solo aplica a quien factura a empresas/profesionales: campo
  opcional del escenario «profesional»; por defecto 0 % (actividad empresarial).
- El **IVA** nunca entra en el cálculo del IRPF ni de la cuota SS: se muestra como
  «dinero a apartar», igual que el competidor, pero con el tipo real del servicio
  (general/reducido/superreducido) elegible en la calculadora.

## 9. Casos límite adicionales (tests y validador)

| Caso | Qué se comprueba |
|---|---|
| A-g Alta a mitad de año | cuota prorrateada por días de alta (regla de la Orden; `prorrateo_alta_baja` del § 2.2) |
| A-h Tramo justo en el límite | rendimiento exactamente en la frontera del tramo: el art. 308 asigna un solo tramo; comprobar que el redondeo del rendimiento no cambia de tramo |
| A-i Base mínima manda | rendimiento bajo con base mínima del tramo: la cuota no baja del mínimo del tramo |
| A-j Cuota SS > facturación | neto negativo: la página lo declara (el competidor muestra un aviso similar) y sugiere tarifa plana si aplica |
| A-k Autónomo + salario | pagador y RETA: cotizaciones de los dos regímenes en el mismo hogar; tope de base única (verificar art. 277 LGSS) |
| A-l Deducción autonómica condicionada | CCAA con deducciones que exigen tener actividad económica o estar dado de alta: comprobar que el motor las aplica solo con `actividades_economicas` no vacío |
