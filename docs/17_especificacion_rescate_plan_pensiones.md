# Especificación: rescate de plan de pensiones por importe (nicho programático)

Documento de trabajo para la sesión que tenga R y pueda implementar las reglas del rescate
de planes de pensiones (y previsión social equivalente) en el motor de referencia (`R/`) y
su port (`web/js/irpfsim.js`) con paridad al céntimo. Aquí no se toca el motor ni
`params/`: solo se especifica. Sigue las «Reglas al añadir normativa» de `CLAUDE.md` y el
estilo de `docs/08_especificacion_nichos.md`.

Nicho: **«rescato X € de mi plan de pensiones, ¿cuánto me queda?»** — está en la lista de
ideas de `docs/12` («rescate de plan y venta de vivienda por importe»). La parte de
«venta de vivienda por importe» ya está especificada como regla en `docs/08` (§ 2); este
documento cubre el **rescate de planes**, que no está en el motor. Competidor: por
identificar en la sesión de lanzamiento (los portales del sector financiero suelen tener
calculadoras con estimaciones sin fuente por dato; análisis de SERP **pendiente**).

---

## 0. Estado de la verificación (léase primero)

Redactado sin poder abrir el BOE (misma limitación que `docs/08` § 0). **Ningún valor de
este documento está `confirmado`.** Los conceptos son los de la redacción conocida de la
norma; la sesión que implemente debe cotejar cada artículo en el texto consolidado y solo
entonces subir el `estado`.

Fuentes a citar (cotejar antes de `confirmado`):

- LIRPF: <https://www.boe.es/buscar/act.php?id=BOE-A-2006-20764>
  - **Art. 17.2.d)**: percepciones de sistemas de previsión social como rendimiento del
    trabajo (el rescate tributa como trabajo).
  - **Art. 21**: reducción del **40 %** del rendimiento para aportaciones con más de
    **dos años** de antigüedad realizadas **hasta el 31-12-2006** (sin límite temporal de
    rescate; verificar el literal vigente y la tramitación de la reducción).
  - **Art. 18.2** (y el criterio del Manual de la AEAT): tratamiento de los rendimientos
    con periodo de generación superior a dos años e imputación previa del art. 14.2.b)
    cuando el derecho se adquirió en ejercicios anteriores.
  - **DA 49.ª** (introducida por la Ley 20/2022, efectos desde 1-1-2025; **cotejar
    redacción vigente**): régimen especial de las rentas de rescate que se transformen en
    renta asegurada (aplicación de un promedio de las escalas, condiciones y límites).
- RIRPF: <https://www.boe.es/buscar/act.php?id=BOE-A-2007-6820> (regla de imputación
  temporal del art. 14.2.b).
- Manual Práctico de Renta de la AEAT (capítulo de rendimientos del trabajo, sistemas de
  previsión social): criterio administrativo sobre la reducción del 40 % y su reparto.

---

## 1. Qué gana Mapafiscal en este nicho

1. **Cálculo real de la reducción del 40 %**, que exige saber qué parte del rescate
   corresponde a aportaciones anteriores a 2007: las calculadoras del sector financiero
   suelen aplicar un tipo medio o ni siquiera la reducción; el motor puede modelar la
   parte «pre-2007» como entrada y aplicarla según norma.
2. **Distribución temporal**: rescate total vs rescate en renta (o en dos tercios / un
   tercio, opciones del plan): cada opción cambia la base anual y con ella el tipo medio
   del IRPF; las páginas por importe × forma de rescate son el volumen programático.
3. **Territorio**: escala y deducciones autonómicas aplicadas de verdad (el art. 21 y la
   DA 49.ª son estatales, pero la cuota no).
4. **Transparencia**: `/validacion/` con casos a mano citados del Manual de la AEAT.

---

## 2. Cálculo: reglas para el motor

### 2.1 Entradas nuevas (opcionales, en `pe.previsionSocial` o ampliando la existente)

| JS | R | Tipo | Significado |
|---|---|---|---|
| `rescateTotal` | `rescate_total` | número | importe bruto del rescate percibido en el ejercicio |
| `importePre2007` | `importe_pre_2007` | número | parte del rescate que corresponde a aportaciones realizadas hasta el 31-12-2006 con más de dos años de antigüedad |
| `formaRescate` | `forma_rescate` | `total` \| `renta` | en forma de renta entra como rendimiento del trabajo ordinario (ya soportado por `trabajo.dinerarias`); la entrada especial es el rescate total |
| `otrasRentasImputadas` | — | derivado | el art. 14.2.b RIRPF imputa al rescate lo que se reservó en ejercicios anteriores (depende de datos históricos: el motor lo admite como entrada `renta_imputada_previa` opcional; si falta, 0 con aviso) |

Sin estas entradas el resultado es idéntico al actual (compatibilidad total).

### 2.2 Algoritmo (rendimiento del trabajo por el art. 17.2.d LIRPF)

1. Rendimiento íntegro = `rescate_total` (gasto deducible: ninguna cotización salvo
   la que la entidad informe; por defecto 0).
2. Reducción del art. 21: `reduccion = 40 % × importe_pre_2007` (**cotejar**: plazo,
   requisitos de antigüedad y si el importe debe prorratearse entre ejercicios cuando la
   reducción no se aplicó en el ejercicio de la imputación; el Manual de la AEAT fija el
   criterio — verificar).
3. Rendimiento neto previo = íntegro − reducción (− imputación previa si la hay, según
   el mecanismo del art. 14.2.b RIRPF; verificar signo y orden).
4. **Regla de irregularidad**: el rendimiento neto reducido —menos la parte que
   corresponde a la reducción del art. 21— puede acogerse a la reducción del art. 18.2
   (periodo de generación > 2 años): comprobar cómo interactúan (la reducción del art. 21
   no impide el art. 18.2 para el resto; cotejar el Manual).
5. El resto del pipeline es el estándar del motor: base general, mínimos, DA 61.ª,
   escala estatal + autonómica, deducciones.
6. **DA 49.ª** (renta asegurada): si `formaRescate = renta` y el usuario opta al régimen
   especial, el cálculo usa el promedio de las escalas que fija la disposición; se
   especifica como **segunda fase** (regla nueva con sus propios parámetros y test) y no
   bloquea el lanzamiento del rescate total.

### 2.3 Parámetros (`params/<año>/estatal.yaml`, bloque nuevo)

```yaml
rescate_prevision_social:
  norma: "Arts. 14.2.b, 17.2.d, 18.2 y 21 LIRPF; art. 14.2.b RIRPF; DA 49.ª LIRPF (renta asegurada)"
  fuente: "Texto consolidado de la LIRPF y del RIRPF en el BOE (añadir identificador y fecha de actualización al cotejar)"
  estado: pendiente
  reduccion_art21_porcentaje: 0.40      # VERIFICAR en el art. 21
  reduccion_art21_aportaciones_hasta: "2006-12-31"   # VERIFICAR
  reduccion_art21_antiguedad_min_anios: 2            # VERIFICAR
  art18_reduccion_aplicable: true       # VERIFICAR la interacción (Manual AEAT)
  da49_renta_asegurada: pendiente       # VERIFICAR redacción vigente de la DA 49.ª antes de implementar (2.ª fase)
```

### 2.4 Casos a mano (para `docs/03` y el validador; importes a fijar tras el cotejo)

| Caso | Entradas | Qué se comprueba |
|---|---|---|
| R-a Rescate todo post-2007 | rescate 20.000, pre-2007 = 0 | rendimiento del trabajo íntegro, art. 18.2 aplicable |
| R-b Rescate mixto | rescate 20.000, pre-2007 = 8.000 | reducción 40 % × 8.000; resto con art. 18.2 |
| R-c Todo pre-2007 | pre-2007 = 20.000 | reducción 40 % del total |
| R-d Rescate + salario | salario 25.000 + rescate 20.000 | acumulación en base general; DA 61.ª a 0 (supera umbral) |
| R-e Rescate en renta | renta anual 5.000 | tributa como trabajo sin bloque especial |
| R-f Foral | R-b en Álava y en Navarra | escalas forales |
| R-g Art. 18.2 en dos ejercicios | rescate que debía imputarse parcialmente en 2025 | imputación previa como entrada |

## 3. Estructura de páginas SEO

Todas `noindex` y fuera del sitemap hasta nueva orden. Generadas con el pipeline estándar.

| Nivel | URL | Contenido |
|---|---|---|
| Hub | `/rescate-plan/` | método, formas de rescate y qué cambia (reducción del 40 %, DA 49.ª con `estado` declarado) |
| Por importe | `/rescate-plan/<importe>-euros/` | tabla del neto del rescate (total) para el escenario estándar (soltero, sin otro rendimiento) e incremental («además de un salario de X»): los mismos importes que #148/#150 |
| Por importe × territorio | `/rescate-plan/<importe>-euros/<ccaa>/` | la misma tabla con la escala y deducciones autonómicas |
| Por forma | `/rescate-plan/en-renta/` | rescate en renta anual: neto por renta anual (importes 500–3.000 €/mes) |
| DA 49.ª | `/rescate-plan/renta-asegurada/` | **solo cuando la DA 49.ª esté cotejada y la regla implementada**: si no, la página no se genera |

## 4. Datos estructurados

- `WebPage` + `BreadcrumbList`; `FAQPage` solo con respuestas verificadas (¿pago IRPF por
  rescatar?, ¿qué es la reducción del 40 %? — con su art. y su fuente).
- `Table`/`Dataset` en la página por importe. Sin `aggregateRating`.

## 5. Plan de lanzamiento (ordenado)

1. **Cotejo de fuentes** (arts. 17.2.d, 21, 18.2 LIRPF; art. 14.2.b RIRPF; Manual AEAT) y
   decisión sobre la DA 49.ª (fase 2 o fuera).
2. **Motor**: entradas opcionales + regla del art. 21 (R y JS, test, caso a mano en
   `docs/03`, caso en `tools/validar_js.R`, «VALIDADOR OK», `npm test`).
3. **Generador**: `seo_rescate_*.json` + plantillas (noindex), con interlinking desde
   `/pensiones-netas/` (misma intención de «renta que cobraré»).
4. **Publicación** y petición de indexado cuando los casos estén en `/validacion/`.

## 6. Riesgos

| Riesgo | Mitigación |
|---|---|
| La parte pre-2007 la conoce el usuario mejor que nadie | La página lo explica y la calculadora admite el reparto; sin el dato, se calcula sin reducción y se avisa («podrías reducir hasta un 40 % si…») |
| Interacción art. 21 + art. 18.2 + imputación previa compleja | Primera ola solo con rescate total y sin imputaciones previas; los casos avanzados van a la calculadora, no a páginas fijas |
| DA 49.ª con redacción reciente | Fuera del lanzamiento; página que la menciona solo cuando esté `confirmada` e implementada |
| Nicho dominado por webs financieras | La ventaja es el estándar de fuentes y la liquidación real; el análisis de SERP del § 5 decide los importes de la primera ola |
