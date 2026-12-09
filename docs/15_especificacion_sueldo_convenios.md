# Especificación: sueldo por profesión/convenio (nicho frente a sueldobrutoaneto.es/convenios)

Documento de trabajo para la sesión que implemente el ingesta de tablas de convenios y las
páginas programáticas de este nicho. Aquí no se toca el motor ni `params/`: solo se
especifica. Sigue las «Reglas al añadir normativa» de `CLAUDE.md` y el estilo de
`docs/08_especificacion_nichos.md`. Regla absoluta del dueño aplicada a este nicho con una
matiz importante: la fuente primaria de una tabla salarial **no es el BOE del IRPF sino el
boletín que publica el convenio** (BOE para convenios estatales, boletín autonómico o BOP
para los territoriales): vale exactamente lo mismo que un BOE, con el mismo estándar de
`estado`.

Nicho: **tabla salarial de convenio colectivo × neto por comunidad**. Competidor directo:
<https://sueldobrutoaneto.es/convenios>.

---

## 0. Estado de la verificación (léase primero)

- Redactado sin poder abrir el BOE ni los boletines: **ningún dato de convenio de este
  documento está `confirmado`**. Los importes que se atribuyen al competidor (§ 1) son
  afirmaciones de su web, visitada en la sesión de redacción.
- Lo que sí se reutiliza del repo y está `confirmado`: `cotizaciones_trabajador` de
  `params/2026/estatal.yaml` (bases, tipos, MEI, solidaridad), escalas y mínimos del IRPF,
  y la maquinaria de páginas sueldo × territorio (#148/#150) que este nicho aprovechará
  íntegramente.
- Fuentes por convenio (a citar en cada YAML): la **Resolución de la Dirección General de
  Trabajo** del Ministerio (o de la consejería autonómica) que registra y publica el
  convenio, con su identificador `BOE-A-AAAA-NNNNN` (o `BOCYA-*`, `DOGC-*`, `BOA-*`…) y la
  fecha de la última actualización del texto.

---

## 1. Análisis del competidor: sueldobrutoaneto.es/convenios

### 1.1 Qué se visitó

- Índice `/convenios`: tarjetas de 10 convenios «2026» (Hostelería, Metal, Comercio,
  Construcción, Limpieza de edificios y locales, Oficinas y despachos, Consultoría y TIC,
  Transporte de mercancías, Seguridad privada, Sanidad privada, Industria química), cada
  una con «Ámbito autonómico/provincial/estatal» y la horquilla mensual (p. ej. Metal
  «1477,68 € – 2527,07 € al mes, en 14 pagas»).
- Fichas `/convenios/hosteleria` y `/convenios/metal`: tabla de categorías (niveles/grupos)
  con «Tabla al mes», «Bruto anual» y «Neto por paga», calculados para **Comunidad de
  Madrid por defecto** y un selector «Elige tu comunidad» que, en su propia letra, «cambia
  el IRPF y el neto, no los importes de la tabla».
- Pie y FAQ: «Fuente de las reglas de cálculo: Convenios sectoriales publicados en el BOE y
  en los BOP. Los resultados son orientativos», dos bloques de publicidad (cuentas
  bancarias) en la ficha, captación por e-mail («alertas fiscales») y responsable
  «ColFin (KvK 42017773)» (Países Bajos).

### 1.2 Fortalezas

| Fortaleza | Detalle comprobado |
|---|---|
| Formato ficha por convenio | Categorías con tabla mensual, bruto anual y neto por paga: exactamente la consulta «¿cuánto neto deja mi categoría?» |
| Selector de comunidad para el neto | Al menos reaccionan al IRPF autonómico en la interfaz. |
| Cobertura multiconvenio en 2026 | 10 sectores de mayor búsqueda en una sola temporada. |
| FAQ útil | Mínimo indisponible, reclamación en un año, ámbito provincial del metal/hostelería. |

### 1.3 Debilidades concretas comprobadas

| Debilidad | Evidencia en su web |
|---|---|
| **Una sola tabla territorial por ficha** | La ficha muestra la tabla de Madrid y el selector «no cambia los importes de la tabla»: no hay tablas por provincia/CCAA del convenio (que son las que existen de verdad en hostelería, metal o comercio). |
| **Fuente genérica, no por dato** | «BOE y BOP» en el pie; ningún enlace por convenio a la Resolución que publica sus tablas, sin fecha de firma, ni registro, ni estado (¿prorrogado?, ¿ultractividad?). |
| **Sin `estado` ni vigencia** | Todo dice «2026» sin distinguir tabla de 2026, tabla 2025 prorrogada o convenio en ultractividad. |
| **Neto opaco** | «Neto por paga» sin desglose de cotizaciones ni de retención; no se sabe si es liquidación o estimación, ni con qué situación familiar. |
| **Solo 10 convenios, sin plan de mantenimiento visible** | Sin página de método ni calendario de actualización; convenios muy grandes (metal estatal, química, transporte) se tratan con una tabla «de Madrid». |
| **Publicidad y confusión de marca** | Anuncios de banca en mitad de la tabla y responsable extranjero: debilidad de confianza explotable con la página `/validacion/` y el pie «Contenido actualizado» de Mapafiscal. |

### 1.4 La jugada de Mapafiscal

1. **Tablas por territorio de verdad**: cada ficha de convenio enlaza las tablas de cada
   provincia/CCAA publicadas en el boletín correspondiente, cada una con su `fuente` y su
   `estado` (2026 / 2025 prorrogada / ultractividad).
2. **Neto con el motor, no estimado**: el neto de cada categoría se calcula con el mismo
   motor que `web/irpf/` y las páginas sueldo × territorio (#148/#150): cotizaciones del
   Régimen General `confirmadas` en `params/2026/estatal.yaml`, retención, liquidación
   autonómica y desglose.
3. **Estándar de fuentes como marca**: cada importe de tabla con enlace al boletín, fecha
   de publicación y «Contenido actualizado» por página; `/validacion/` como sello.
4. **El volumen se gana por territorio**: 1 convenio con 8 categorías × 19 territorios son
   ~150 combinaciones legítimas que el competidor no tiene.

---

## 2. Ingesta de tablas de convenios (solo fuentes oficiales)

### 2.1 Reglas de ingesta

1. **Fuente primaria por convenio**: la Resolución de registro y publicación en el BOE
   (convenios estatales), en el boletín autonómico (convenios de CCAA) o en el BOP
   (provinciales). No valen sindicatos, patronales, portales privados ni «sede electrónica»
   no oficial, salvo la página del convenio en la web oficial del ministerio/consejería
   citando el boletín.
2. **Una fila de tabla = un par (categoría, territorio) con su fuente**. Si el convenio
   estatal remite a tablas territoriales, cada tabla territorial lleva la fuente de su
   boletín; la del estado solo cubre lo que publica (jornada, estructura de categorías,
   salarios si los publica).
3. **`estado` por tabla** (no por convenio): `confirmado` (cotejada en el boletín),
   `provisional` (vista en boletín pendiente de cotejo completo) o `pendiente` (no se ha
   encontrado fuente). **Nunca se publica una tabla `pendiente`.**
4. **Vigencia explícita**: cada tabla lleva `vigente_desde`, `vigente_hasta` (o
   `ultractividad: true`), y `tipo: 2026 | 2025_prorrogada | ultractiva`. La página muestra
   siempre qué está usando.
5. **Ingesta manual verificada, no scraping ciego**: un script puede *proponer* YAML, pero
   un humano (o la sesión con el boletín abierto) coteja y firma el `confirmado`. Registro
   en el propio YAML (`revisado_el`, `revisado_por`).
6. **Las tablas de convenios no son «parámetros de impuestos»**: viven en
   `params/<año>/convenios/<slug>.yaml` pero no se exportan a `web/datos/params.json` (el
   motor no las consume; las consume el generador de páginas). Así no rompen
   `tools/exportar_params.R` ni la CI de params.

### 2.2 Esquema YAML (`params/<año>/convenios/<slug>.yaml`)

```yaml
convenio:
  slug: convenio-industria-quimica        # minúsculas, sin acentos
  nombre: "Convenio colectivo estatal de la industria química"
  ambito: estatal                          # estatal | autonomica | provincial
  boletines: ["BOE", "BOP"]                # dónde pueden publicarse sus tablas territoriales
  norma: "Convenio colectivo estatal de la industria química 2025-2026"
  fuente: "BOE-A-AAAA-NNNNN, Resolución de … de … de 2026, de la DGT (añadir URL e identificador exactos al cotejar)"
  estado: pendiente                        # del bloque general; el de cada tabla es el que manda
  pagas: 14                                # VERIFICAR: las dice el convenio (hostelería 14, seguridad privada 15…)
  jornada_anual: pendiente                 # VERIFICAR: la dice el convenio
  actualizado: "AAAA-MM-DD"

tablas:
  - territorio: ES-MD                      # código GEO del repo (data/geo)
    fuente: "BOCM de … (identificador), Resolución de …"   # la del boletín que publica ESA tabla
    estado: pendiente
    tipo: 2026                             # 2026 | 2025_prorrogada | ultractiva
    vigente_desde: "2026-01-01"
    vigente_hasta: "2026-12-31"
    grupos:
      - { grupo: "Grupo 1", categorias: ["Licenciado o graduado"], salario_base_mensual: pendiente }
      - { grupo: "Grupo 2", categorias: ["Técnico"], salario_base_mensual: pendiente }
      # … cada categoría con su importe EXACTO del boletín, sin redondeos ni estimaciones
```

El generador de páginas (`tools/generar_datos_seo.R` o un `tools/generar_convenios.R`
nuevo) lee estos YAML y produce `web/datos/seo_convenios_*.json`.

---

## 3. Neto de cada categoría: reglas de cálculo

1. El bruto anual de la categoría = salario base mensual × pagas (+ pluses solo si el
   usuario los añade en la calculadora; las páginas fijas usan **solo salario base** con
   nota explícita).
2. Cotizaciones del trabajador: las del Régimen General ya `confirmadas` en
   `params/<año>/estatal.yaml` (`cotizaciones_trabajador`): contingencias comunes,
   desempleo, FP, MEI, solidaridad (con base mínima/máxima: comprobar que el salario de
   convenio nunca baja de la base mínima del grupo 7; si baja, la base mínima manda y la
   página lo explica).
3. Retención y liquidación: el motor completo (escalas estatal y autonómica, mínimos del
   escenario estándar: soltero, sin hijos, sin pluses; documentado en cada página),
   reutilizando el mismo flujo que las páginas sueldo × territorio.
4. Presentación: «Tabla al mes», «Bruto anual», «Neto por paga (14 pagas)» y «Neto al año
   en la Renta», con desglose desplegable (SS / retención / cuota). Nunca un solo número
   sin desglose (es la debilidad n.º 4 del competidor).
5. Paridad R ↔ JS: los netos se generan en el pipeline del repo (motor R para datos, JS
   para la calculadora interactiva de la ficha); el validador añade una categoría de cada
   convenio publicado.

---

## 4. Estructura de páginas SEO

Todas las páginas nuevas: **`noindex` y fuera del sitemap hasta nueva orden** (decisión de
`docs/12`). Generadas con el pipeline SEO estándar (`seo_fechas.json` para `lastmod`).

| Nivel | URL | Contenido |
|---|---|---|
| Hub | `/convenios/` | índice de convenios publicados con su ámbito y estado; método y fuentes |
| Ficha por convenio | `/convenios/<slug>/` | estructura de categorías, pagas, jornada, estado de vigencia y **selector/índice de territorios** con enlaces a cada tabla |
| Ficha × territorio | `/convenios/<slug>/<territorio>/` | tabla de categorías del convenio en ese territorio: salario base, bruto anual, neto por paga, desglose; su fuente de boletín y su `estado` visibles |
| Categoría (2.ª fase) | `/convenios/<slug>/<territorio>/<categoria>/` | neto por escenario familiar y edad, enlazado a `web/irpf/`; solo para categorías de convenios de mucho volumen |
| Guía | `/guias/convenios/` | mínimo indisponible, ultractividad, reclamación de diferencias (con fuentes: ET arts. 41–43 y LJS; verificar) |

Nada de páginas por municipio (decisión del dueño en `docs/12`): el territorio es CCAA o
provincia **del convenio**, no del usuario.

### 4.1 Datos estructurados

- `WebPage` + `BreadcrumbList` (Inicio › Convenios › Convenio › Territorio).
- `ItemList` en `/convenios/` (lista de convenios) y en cada ficha (lista de territorios).
- `FAQPage` con las preguntas genéricas verificadas (mínimo indisponible, reclamación).
- `Dataset` opcional en la ficha del convenio para las tablas (nombre, fuente, licencia).
- Prohibido `aggregateRating` inventado; los datos de nómina no llevan `offer`/precio.

---

## 5. Plan de lanzamiento y mantenimiento anual

### 5.1 Subconjunto viable para el primer lanzamiento

Criterio: tabla única estatal publicada en un solo boletín (BOE), sin variantes
provinciales, sector de mucho volumen y fecha de convenio reciente. La sesión de ingesta
abrirá el BOE y seleccionará 5–8 convenios que cumplan esto; candidatos a comprobar
primero (por ser los que el propio competidor trata como estatales y por volumen de
búsquedas): **industria química, seguridad privada, consultoría y TIC, transporte de
mercancías, sanidad privada, oficinas y despachos (ámbitos estatales donde existan)**.
Si un convenio tiene tablas provinciales (hostelería, metal, comercio, limpieza,
construcción), se entra en la 2.ª ola empezando por las provincias de mayor población y
siempre con la fuente de su boletín. Nada se publica sin `estado: confirmado` de la tabla.

### 5.2 Calendario anual de mantenimiento

| Mes | Tarea |
|---|---|
| Enero | Cierre de ejercicio: cotejar que cada tabla publicada sigue vigente; marcar `ultractividad` donde toque; regenerar páginas y `seo_fechas.json` |
| Marzo–junio | Vigilancia mensual (búsqueda por convenio en el BOE/boletines: «convenio colectivo <sector> 2026»); las subidas de tablas fuera de plazo se ingieren igual con su fuente |
| Julio–octubre | **Temporada alta**: la mayoría de convenios 2026 (firmados en 2026) se publican en estos meses; colas de ingesta priorizadas por volumen de búsquedas del sector |
| Noviembre | Auditoría: revisar que ninguna página muestra una tabla caducada como vigente; informe de convenios en negociación |
| Continuo | `/convenios/` muestra el estado de cada convenio (vigente / 2025 prorrogado / ultractivo) para que el usuario nunca lea una cifra sin su vigencia |

Cada ingesta termina con: YAML con `confirmado` + fuente, regeneración de páginas, y
«Contenido actualizado» al día (el pipeline ya lo hace con `seo_fechas.json`).

---

## 6. Riesgos

| Riesgo | Mitigación |
|---|---|
| Las tablas de convenios no están en un único boletín (estatal vs provincial) | Regla § 2.1.2: fuente por tabla territorial; primera ola solo con convenios de tabla única |
| El BOE publica el convenio pero no la tabla completa (remisiones) | Buscar la tabla en el boletín que la fija; si no aparece con fuente oficial, tabla `pendiente` y no se publica |
| Mantenimiento anual grande (decenas de convenios × territorios) | Primera ola de 5–8 convenios; calendario § 5.2; el `estado` y la vigencia visibles convierten el mantenimiento en parte del producto |
| Canibalizar `web/irpf/` y sueldos × territorio | URLs propias, escenario estándar documentado, enlaces cruzados solo desde hub y guía |
| El neto «de página fija» depende de la situación familiar | Escenario estándar declarado en la página (soltero, sin hijos) + calculadora en la ficha para otros casos |
| Un convenio cambia tablas dentro del año | La vigilancia mensual lo capta; `tipo` y `vigente_desde/hasta` permiten versionar sin perder historia |

---

## 7. Proceso de ingesta paso a paso (ampliación)

Para cada convenio, la sesión de ingesta sigue este guion (cada paso deja rastro en el
YAML):

1. **Identificar el convenio vigente**: buscar el último convenio colectivo del sector
   publicado en el BOE (o boletín autonómico) y comprobar su ámbito real, no el que la
   prensa o los portales privados le atribuyen. Anotar identificador `BOE-A-*` (o del
   boletín) y fecha de publicación de la Resolución.
2. **Cotejar la estructura**: categorías/grupos, pagas (12, 14, 15 o 16 — la de seguridad
   privada que el competidor ya trata), jornada anual, y si la tabla es única o remite a
   las territoriales.
3. **Transcribir importes exactos** (con céntimos, sin redondear) por categoría y
   territorio, con la fuente del boletín que fija cada tabla territorial.
4. **Cerrar `estado`**: `confirmado` solo si el paso 3 se hizo contra el boletín; nunca
   contra un portal privado, sindicato o patronal.
5. **Versionar**: si existía una tabla anterior (`tipo: 2025_prorrogada`), no se borra: se
   conserva como histórico en el YAML (lista `tablas` con varias entradas) y la página
   muestra la vigente.
6. **Regenerar** páginas + `seo_fechas.json` + validador (una categoría por convenio).

## 8. Pluses, pagas y casos especiales de las tablas

| Caso | Criterio |
|---|---|
| **Pluses convencionales** (nocturnidad, toxicidad, distancia, desplazamiento) | Fuera de las páginas fijas: solo salario base, con nota visible. La calculadora de la ficha los admite como entradas manuales |
| **Complementos de vencimiento periódico superior** (paga extra pactada) | Solo si el convenio los fija en la tabla; si el «14 pagas» sale de prorratear, la página lo dice («tabla de 14 pagas: la extra prorrateada») |
| **Convenio en ultractividad** | La página muestra la última tabla con fecha y la etiqueta «en ultractividad desde …»; nunca «2026» sin que exista tabla 2026 |
| **Salario bajo la base mínima** | La cotización se calcula sobre la base mínima del grupo: la página lo explica en el desglose (no se altera el bruto) |
| **Salario sobre la base máxima** | Igual por el lado de la base máxima: el exceso cotiza al tipo cero |
| **Convenio de CCAA remitido al estatal** | Estructura estatal + importes autonómicos: dos fuentes (estatal para estructura, autonómico para importes) en el mismo YAML |
| **Categorías con denominaciones ambiguas** | Se respeta el literal del convenio; no se traduce ni se agrupa (la comparación con el competidor gana por exactitud) |

## 9. Ejemplo de ficha (esqueleto, para fijar el estándar)

```text
/convenios/convenio-industria-quimica/
  H1: Convenio colectivo estatal de la industria química: tablas y sueldo neto
  Estado del convenio: vigente | en ultractividad (etiqueta + fecha)
  Pagas: N (según convenio) · Jornada anual: X h
  Fuente: BOE-A-AAAA-NNNNN (Resolución de la DGT, fecha) — enlace
  Índice de territorios: [España (estatal)] (+ CCAA si tiene tablas propias)
  Tabla de categorías (estándar: soltero, sin hijos, año <ejercicio>):
    Categoría | Tabla al mes | Bruto anual | Neto por paga | Desglose
  Calculadora embebida (pluses, hijos, otra CCAA)
  FAQ (mínimo indisponible, reclamación, ultractividad) + JSON-LD
  Pie: «Contenido actualizado el …» + enlace a /validacion/
```

El neto de cada fila sale del mismo pipeline que las páginas sueldo × territorio; el
desglose es desplegable (SS / retención / cuota) y cita el bloque de `params/` usado.
