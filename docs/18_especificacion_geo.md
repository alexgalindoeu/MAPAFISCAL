# Especificación GEO: citación en asistentes de IA (arquitectura, citas junto al dato y medición)

Documento de trabajo, al estilo de `docs/08_especificacion_nichos.md`: aquí no se toca el motor,
ni `params/`, ni `web/`: solo se especifica. Concreta el siguiente paso del GEO que se empezó en
`docs/geo.md` y en la PR #141 (estructura GEO) y #147 (bienvenida a bots de IA en `robots.txt`).

Reglas del dueño que condicionan todo lo de abajo (de `CLAUDE.md` y `docs/12_sesion_2026-12-09.md`):

- **Solo fuentes oficiales** (BOE, boletines autonómicos y forales, AEAT, webs de Haciendas
  forales y gobiernos). Regla absoluta. Vale igual para las citas que muestra la web que para las
  que lleva el JSON-LD.
- **Nada de páginas por municipio.**
- **Páginas nuevas: `noindex` y fuera del sitemap hasta que el dueño diga.**
- **El motor no lleva cifras hardcodeadas**: todo sale de `params/`, y todo parámetro lleva
  `norma`, `fuente` y `estado`.
- Todo en español (código, comentarios, commits, PRs).

La numeración 16 y 17 ya está ocupada en la PR #162 (especificaciones de comparativas CCAA y
rescate de plan de pensiones): este documento ocupa el **18**.

---

## 1. Qué es GEO y qué dice el estado del arte (diciembre de 2026)

**GEO (Generative Engine Optimization)** es el ajuste del contenido para que los motores
generativos (ChatGPT, Perplexity, Copilot, Gemini y los resúmenes con IA de Google/Bing) lo
extraigan y lo **citen** en sus respuestas. A diferencia del SEO clásico, el objetivo no es la
posición en una lista de resultados, sino la probabilidad de que la página aparezca como fuente
de una respuesta. Dos datos útiles para calibrar expectativas:

- El estudio académico de referencia (Aggarwal et al., «GEO: Generative Engine Optimization»,
  KDD 2024) midió que **citar fuentes, añadir estadísticas y añadir citas textuales** sube la
  visibilidad de una página en respuestas de IA entre un 30 % y un 40 %, con cambios mínimos en
  el texto.
- El solape entre «posiciona en el top 10 de Google» y «lo cita la IA» es bajo y cayendo
  (estudios de Ahrefs en 2025–2026 lo sitúan por debajo del 40 % de las páginas citadas en
  AI Overviews, y en torno al 7 % para ChatGPT): **optimizar para Google ya no es optimizar
  para la IA** ni al revés. Hay que medir aparte.

Hallazgos concretos, contrastados con lo que Mapafiscal ya tiene:

| Hallazgo (2026) | Detalle | Implicación para Mapafiscal |
|---|---|---|
| La fuente primaria es la palanca principal | Perplexity «busca el origen del número» y cita al primario de cada estadística; ChatGPT se apoya en fuentes de referencia establecidas. Citas y estadísticas visibles suben la citación (KDD 2024) | Mapafiscal es el **origen** de sus cifras (motor propio cotejado con ejemplos oficiales): es su activo GEO. Pero la cita oficial debe estar **junto al dato visible**, no solo en el JSON-LD (§ 3) |
| Frescura honesta pesa, sobre todo en Perplexity | Página con fecha visible y de verdad actualizada gana a la indatada; fingirla (cambiar la fecha sin cambiar el contenido) es detectable y penaliza en confianza | Mapafiscal ya fecha cada página de verdad (`seo_fechas.json`, «Actualizado el…»): mantenerlo y no tocar el mecanismo |
| `llms.txt` se publica mucho pero se lee poco | Adopción ~10 % de dominios, pero en logs de servidores el 97 % de los `llms.txt` recibe cero peticiones de rastreadores de IA (Ahrefs, junio 2026); Google declara explícitamente que no usa estos ficheros (guía de mayo de 2026) | El `llms.txt`/`llms-full.txt` de Mapafiscal está bien y es barato de mantener: quedarse. Pero **no es la palanca**: la palanca es el HTML que sí rastrean GPTBot, ClaudeBot y PerplexityBot |
| El marcado FAQPage/HowTo ya no da resultados SERP en Google | Los resultados enriquecidos de FAQ se retiraron en 2026 y los de HowTo en 2023; Google dice que no hay schema especial para salir en AI Overviews, aunque el marcado «puede quedarse» porque ayuda a entender la página | Mantener `FAQPage` existente (no quitarlo, no molesta y otros parseadores sí lo leen); no invertir en `HowTo` salvo donde haya pasos reales, y como estructura, no como apuesta |
| Estructura extraíble: pregunta como encabezado, respuesta en la primera frase, tablas limpias | Los sistemas de extracción prefieren contenido que espeja la pregunta y da el número arriba; una tabla HTML limpia con `<caption>` y `<th scope>` es la forma más fácil de verificar y citar una cifra | Parcialmente hecho (PR #141). Falta el `<h2>`-pregunta en las plantillas masivas y, sobre todo, la cita junto al dato (§ 3) |
| La medición de citaciones es manual o cara | Método estándar: set fijo de preguntas, se relanzan con cadencia y se anota «citado / paráfrasis / ausente»; tasa de citación = respuestas con cita / total. Herramientas de pago (Profound, Scrunch, Peec AI, Otterly) automatizan; señales gratis: referentes `perplexity.ai`/`chatgpt.com` en analítica y logs de bots | No existe todavía en Mapafiscal: proponer set de preguntas + registro con cadencia mensual (§ 4). GitHub Pages no da logs de acceso, así que la vía de logs de bots queda descartada; usar la analítica existente y la auditoría manual |

Conclusión del contraste: **la ventaja competitiva de Mapafiscal en GEO no es el marcado ni los
ficheros `llms.txt` (ya están al nivel del estado del arte), sino que sus cifras son originales y
verificables.** Lo que falta para convertirla en citaciones es (a) que cada cifra visible lleve
su cita oficial al lado, (b) encabezados que espejen la pregunta en las plantillas masivas y
(c) un sistema de medición.

---

## 2. Auditoría de lo que ya hay

Muestreo de la web generada en `main` (2026-12-09): `web/irpf/andalucia/` y su ficha de
deducción, `web/sueldo-neto/30000/`, `web/validacion/`, `web/llms.txt`, `web/llms-full.txt`
(2.566 líneas), `web/robots.txt`, `web/sitemap.xml` (390 URLs) y `docs/geo.md`.

### 2.1 Con lo que ya se cumple (no tocar salvo mantenimiento)

| Pieza | Estado |
|---|---|
| `robots.txt` con bienvenida explícita a bots de IA (GPTBot, OAI-SearchBot, ChatGPT-User, Google-Extended, PerplexityBot/Perplexity-User, ClaudeBot/Claude-User/Claude-SearchBot, Applebot-Extended, Bingbot, DuckAssistBot, MistralAI-User) | ✅ De los pocos sitios donde un robots.txt puede decir algo GEO, y está dicho |
| `llms.txt` curado (con datos clave, cifras del ranking y licencias) + `llms-full.txt` con título/URL/fecha/respuesta directa/FAQ extraídas del HTML publicado | ✅ Al nivel del estado del arte; solo recompensar los enlaces que la propia página muestra y sedes oficiales |
| JSON-LD: `Organization` con `@id`, `WebSite`, `WebPage` con `isPartOf`/`dateModified`, `BreadcrumbList`, `FAQPage`, `Dataset` con `citation` al BOE, `ImageObject` CC BY 4.0, `speakable` sobre `.respuesta-directa`/`.entradilla` | ✅ (PR #141) |
| Tablas con `<caption class="sr-only">` y `<th scope>` en todas las plantillas | ✅ |
| Respuesta directa arriba (`respuesta-directa` / `entradilla` con la cifra en la primera frase) | ✅ |
| Fechas honestas: `Actualizado el…` visible + `dateModified` del mismo dato (`seo_fechas.json` → `lastmod`) | ✅ (la marca `@@FECHA_CONTENIDO@@` de `validacion/` se resolvió en #146) |
| Página `/validacion/` con ejemplos oficiales citados y registro de cambios del motor | ✅ Refuerzo de confianza: es la prueba de que las cifras son verificables |
| Deducciones: solo se publican las `confirmadas` con fuente primaria; fichas con «Norma: … Fuente: …» | ✅ |
| Datos abiertos (CSV/JSON, CC BY 4.0) y metodología pública | ✅ Diferencial: Perplexity cita al origen del número |
| Sitemap con `lastmod` real y `noindex` honesto en plantillas masivas (sueldo neto fuera del índice por la decisión de AdSense, `seo_demanda.json`) | ✅ Coherente con «páginas nuevas noindex hasta que el dueño diga» |

### 2.2 Huecos (lo que falta, ordenado por impacto GEO)

1. **La cifra visible no lleva su cita al lado en las plantillas masivas.** En `/irpf/andalucia/`
   el BOE solo aparece en el JSON-LD y en un enlace «¿Quién fija el IRPF?»; el «4.864 € con
   30.000 €» o la tabla de tramos se muestran **sin norma ni artículo junto al dato**. Solo las
   fichas de deducción llevan «Norma: … Fuente: …» visible. Es el hueco central: la IA que
   verifica el número no encuentra en la superficie visible la norma que lo respalda.
2. **Encabezados `<h2>` en forma de pregunta en las plantillas masivas** (territorios, sueldo
   neto, «cuánto me devuelve»): ya identificado como pendiente en `docs/geo.md`; la pregunta vive
   solo en la FAQ. Riesgo bajo pero recuperación lenta (§ 6).
3. **Medición de citaciones inexistente**: no hay set de preguntas, ni registro, ni señales de
   referente de IA monitorizadas.
4. Menor: `llms.txt` enlaza la calculadora como anclas `/#calculadora` (fragmentos de la portada);
   funcionará mejor un ancla estable o la propia URL corta. Mantener vigilado, no urgente.
5. Menor y deliberado: sin `Person`/autoría (decisión del dueño, mantener). Sin `HowTo`
   (correcto salvo en guías con pasos reales, donde se propone como estructura opcional, § 3.4).

---

## 3. Arquitectura propuesta

Principio rector: **todo lo nuevo se genera desde `tools/`, a partir de `params/` y de los datos
que ya produce el motor; nada se escribe a mano en `web/`; la CI lo vigila con `--comprobar`**,
igual que el resto de generadores. Y el principio GEO fiscal: *cada cifra visible lleva junto a
ella su cita oficial, y esa misma URL es la que va en el JSON-LD de la página*.

### 3.1 «Cita junto al dato»: la cinta de fuente (prioridad 1)

Extensión de `tools/seo_comun.mjs` (o módulo nuevo `tools/seo_citas.mjs` reutilizado por las
plantillas masivas):

- Cada plantilla masiva recibe, **inmediatamente después de cada tabla o cifra clave** (la tabla
  de tramos, la fila del «con 30.000 €», el bloque de la respuesta directa), una línea visible:

  ```html
  <p class="fuente-dato">Fuente: <a href="https://www.boe.es/buscar/act.php?id=BOE-A-2006-20764#a63" rel="nofollow">art. 63 de la Ley 35/2006 (LIRPF), BOE</a> · <a href="…">Ley 11/2020 de PGE para 2025</a></p>
  ```

- El destino del enlace sale **del propio `params/`**: los YAML ya llevan `norma` y `fuente` por
  parámetro. El generador de datos SEO (`generar_datos_seo.R`) añade a los `seo_*.json` un campo
  `citas` por página (norma, artículo si se conoce, URL oficial), y la plantilla lo imprime.
  **Ninguna URL de fuente se escribe en el `.mjs`**: si un parámetro no tiene `fuente` oficial
  en su YAML, la cinta no se imprime (y `estado: pendiente` nunca genera cinta).
- Solo dominios oficiales: `boe.es`, `agenciatributaria.es` (o `sede.agenciatributaria.gob.es`),
  webs de Haciendas forales (`bizkaia.eus`, `gipuzkoa.eus`, `araba.eus`, `hacienda.navarra.es`) y
  boletines autonómicos. `test/geo.test.mjs` añade una aserción: **ningún `href` de
  `.fuente-dato` sale de la lista blanca de dominios oficiales** (la misma lista que ya usa
  `seo_comun.mjs` para `citation`/`isBasedOn`).
- Restricción de volumen: una cinta por tabla o bloque de cifra, no por fila. Objetivo: que el
  texto visible crezca poco (una línea con 1–3 enlaces por página).
- Efecto colateral a gestionar: el HTML cambia, así que `seo_fechas.json` refresca `lastmod` y
  el sitemap cambia de golpe. Se regenera una vez, en un solo commit (§ 6, fase 1); no se
  re-fingirán fechas: la fecha nueva es honesta porque el contenido cambia de verdad.

### 3.2 JSON-LD: alinear con la cinta de fuente

- El `citation`/`isBasedOn` del `WebPage`/`Dataset` de cada página pasa a construirse de la misma
  lista `citas` del JSON de datos (misma URL que la cinta visible), para que lo marcado y lo
  visible nunca diverjan.
- Añadir al `Dataset` de escalas y ranking la propiedad `variableMeasured` (tramos, tipo medio,
  cuota) — es lo que los extractores usan para «saber qué es el número». Coste bajo, sin
  dependencias nuevas.
- Mantener `FAQPage` tal cual. Opcional y solo en guías con pasos reales (`donar-y-desgravar`,
  presentación de la renta): `HowTo` con los pasos que el HTML ya muestra. Sin esperanza
  depositada en él (rich results retirados): se hace por estructura extraíble, no por Google.
- `Person`/autoría: se mantiene anónima, decisión del dueño.

### 3.3 Encabezados-pregunta en plantillas masivas (prioridad 2)

- Por plantilla y de forma independiente: convertir el `<h2>` rótulo («Tramos del IRPF…») en la
  pregunta que la gente le hace a la IA («¿Cuáles son los tramos del IRPF en Andalucía?»), sin
  tocar el texto de respuesta ni añadir cifras nuevas. La respuesta ya existe: es el primer
  párrafo del bloque.
- Se hace **una plantilla por PR** (territorios primero, luego sueldo neto, luego «cuánto me
  devuelve»), midiendo citación antes y después (§ 4) para saber si compensa continuar.
- Compatibilidad con #148/#150: las páginas sueldo × territorio están `noindex` — el cambio se
  aplica igualmente al generador, pero solo se evaluará su efecto en las indexables.

### 3.4 Ficheros IA: mantenimiento, no inversión

- `llms.txt` y `llms-full.txt` se quedan como están (bien construidos) y se regeneran con el
  pipeline actual; la única mejora barata es revisar el enlace de la calculadora (ancla
  `/#calculadora` → URL estable) y añadir a `llms.txt` la sección de `/validacion/` con un párrafo
  «cómo se verifican los cálculos»: es la página que convierte a Mapafiscal en «fuente citable»
  frente a otra calculadora.
- No crear más ficheros de IA (ni `ai.txt` ni variantes): el estado del arte dice que el
  consumo real va por el HTML.

### 3.5 Resumen de ficheros tocados (cuando se implemente)

| Fichero | Cambio |
|---|---|
| `R/tools/generar_datos_seo.R` (o equivalente) | Añade campo `citas` (norma + URL oficial desde `params/`) a `seo_*.json` |
| `tools/seo_comun.mjs` | Cinta `.fuente-dato` tras tablas/cifras clave; `citation`/`isBasedOn` desde `citas`; `variableMeasured` en `Dataset` |
| `tools/seo_ia.mjs` | Sección `/validacion/` en `llms.txt`; revisión del ancla de la calculadora |
| `tools/seo_foral.mjs`, `seo_sueldo_neto.mjs`, `seo_devuelve.mjs` (por plantilla) | `<h2>`-pregunta |
| `test/geo.test.mjs` | Lista blanca de dominios en `.fuente-dato`; cinta presente en cada tabla de las plantillas masivas; JSON-LD `citation` ≡ cinta visible |
| `docs/mediciones_geo/` (nuevo) | Registro de mediciones (§ 4.3): plantilla + CSV mensual |

---

## 4. Plan de medición de citaciones

### 4.1 Set de preguntas de prueba (v1, 24 preguntas)

Se congelan antes de tocar nada (fase 0, § 6): son la línea base. Cubren los nichos con páginas
indexables; ninguna pregunta por municipio (regla del dueño) y ninguna que dependa de páginas
`noindex`.

**Territorios (6).** Una por tipo de intención:

1. «¿Cuánto IRPF se paga con 30.000 € brutos en Cataluña?»
2. «¿Dónde se paga menos IRPF en España con 50.000 € al año?»
3. «¿Cuáles son los tramos del IRPF en Andalucía en 2025?»
4. «¿Qué comunidad autónoma tiene el IRPF más bajo para salarios altos?»
5. «IRPF en Bizkaia frente a Madrid con 40.000 €»
6. «¿Cómo son los tramos del IRPF en Navarra?»

**Sueldo neto (4).**

7. «¿Cuánto es el neto de 20.000 € brutos al año en Madrid?»
8. «Sueldo neto de 2.000 € al mes en 12 pagas en Valencia»
9. «¿Cuánto se descuenta de IRPF y Seguridad Social de 30.000 € brutos?»
10. «Neto de 50.000 € brutos en 14 pagas en el País Vasco»

**Deducciones autonómicas (6).**

11. «¿Qué deducciones autonómicas hay en la renta de Asturias?»
12. «Deducción por nacimiento o adopción en Castilla y León 2025»
13. «¿Es deducible el alquiler de la vivienda habitual en Cataluña en la renta?»
14. «Ayuda doméstica: ¿se puede desgravar en Andalucía?»
15. «Deducciones por familia numerosa en Canarias»
16. «¿Qué deducciones por deporte o salud hay en la declaración de la renta?»

**Situaciones y calculadoras (8).**

17. «¿Estoy obligado a declarar la renta con dos pagadores y 24.000 €?»
18. «¿Me compensa la declaración conjunta si mi pareja no trabaja?»
19. «¿Cuánto tributa el rescate de un plan de pensiones de 60.000 €?»
20. «¿Cuánto desgravan los donativos a ONG en la renta?»
21. «¿Cuál es el mínimo personal y familiar del IRPF en 2025?»
22. «¿Cuánto desgrava un plan de pensiones en la renta de 2025?»
23. «¿Qué porcentaje del IRPF se paga por encima de 60.000 €? Tipo marginal»
24. «¿Qué deducción hay por hijos a cargo en la renta 2025?»

### 4.2 Protocolo de evaluación

- **Motores (los cuatro que importan al dueño):** ChatGPT (con búsqueda activada), Perplexity,
  Copilot y Gemini. Misma sesión limpia en cada evaluación (chat nuevo) para no arrastrar memoria.
- **Por cada pregunta se anota:** citado (`si`/`no`), forma (`textual` si reproduce la cifra,
  `paráfrasis` si menciona Mapafiscal sin cifra, `enlace` si solo lista la URL), concurrentes
  (qué otras webs cita la respuesta para esa pregunta) y nota libre.
- **Tasa de citación por motor** = respuestas con Mapafiscal citado / preguntas evaluadas. Se
  reporta por nicho (territorios, sueldo neto, deducciones, situaciones).
- **Cadencia:** mensual, día fijo (p. ej. el día 15), los 24 prompt en los 4 motores (~1 h de
  trabajo manual). Evaluación extraordinaria tras cada fase de las § 6 (una semana después de
  publicar la fase) para medir su efecto.
- **Señales pasivas gratis (revisar con la misma cadencia):** referentes `perplexity.ai`,
  `chatgpt.com`, `copilot.microsoft.com` y `gemini.google.com` en la analítica de la web
  (Microsoft Clarity no los da: usar la analítica que tenga el dueño o los datos de
  Bing Webmaster Tools ya previstos en el pendiente de `docs/12`), y aparición en
  `chatgpt.com`/Perplexity al buscar `site:mapafiscal.es`.
- **Herramientas de pago** (Profound, Scrunch, Peec AI, Otterly): explícitamente **fuera del
  alcance** hasta que la medición manual demuestre que el volumen de tráfico IA lo justifica.
- La auditoría manual es subjetiva en las respuestas sin fuentes listadas: se anota igual y la
  nota libre recoge la duda. La serie temporal importa más que el dato absoluto.

### 4.3 Registro

- `docs/mediciones_geo/plantilla.csv`: `fecha, motor, pregunta_id, citado, forma, concurrentes, nota`.
- `docs/mediciones_geo/2026-12.csv` (y un fichero por mes): el resultado de cada ronda.
- Informe trimestral de una página en `docs/mediciones_geo/` con las tres preguntas ganadoras y
  las tres perdedoras y qué se cambió entre rondas. Este registro no se genera: se escribe a
  mano (es la única pieza del plan que no es código).
- `preguntas.json` (id + texto + nicho) en `docs/mediciones_geo/`: el set congelado, para que dos
  sesiones distintas evalúen lo mismo.

---

## 5. Conformidad con las reglas del dueño (checklist)

| Regla | Cómo la respeta esta especificación |
|---|---|
| Solo fuentes oficiales | Las cintas de fuente y las `citation` salen del `fuente` de `params/` y pasan por lista blanca de dominios oficiales testeada en CI; nunca webs privadas ni prensa |
| Nada de municipios | Ninguna pregunta de prueba ni página nueva por municipio |
| Páginas nuevas noindex | Esta especificación no crea páginas nuevas; si alguna fase lo necesitara, noindex + fuera del sitemap hasta orden del dueño |
| Motor sin cifras hardcodeadas | Las citas no introducen cifras; las URLs de norma viven en `params/` como `fuente`, no en el código de las plantillas |
| Español en todo | Documento, cintas visibles («Fuente: …»), registro y commits en español |
| Paridad R ↔ JS | Ninguna fase toca la lógica del motor ni `params/` (solo añade metadatos de fuente ya existentes) |

---

## 6. Orden de trabajo y riesgos

| Fase | Qué | PR única | Riesgo principal | Mitigación |
|---|---|---|---|---|
| 0. Línea base | Congelar `preguntas.json` y hacer la primera ronda de medición **antes** de cambiar nada | — (solo docs) | Empezar a medir después del primer cambio: se pierde la comparación | Fase 0 es bloqueante para el resto |
| 1. Cita junto al dato | `citas` desde `params/` → cinta `.fuente-dato` + JSON-LD alineado + test de dominios (§ 3.1–3.2) | 1 | Regeneración masiva: cambia el HTML de casi todas las páginas → `lastmod`/sitemap de golpe; riesgo de «movimiento» percibido por buscadores; AdSense ya dio un aviso de «poco valor» | Un solo commit; la fecha nueva es honesta (el contenido cambia); el HTML visible añadido es una línea por tabla; nada se reescribe |
| 2. `<h2>`-pregunta | Por plantilla, empezando por territorios (§ 3.3) | 1 por plantilla | Mover el contenido de cientos de páginas puede bajar posiciones SEO a corto plazo | Una plantilla por vez, medición antes/después, decidir con datos si seguir |
| 3. Ficheros IA | Sección `/validacion/` en `llms.txt` + ancla estable (§ 3.4) | 1 | Bajo: los ficheros IA casi no se consumen | — |
| 4. Mediciones continuas | Ronda mensual + informe trimestral (§ 4) | — | Fatiga: la medición manual se abandona | Cadencia fija y CSV de 24 filas; si a los 3 meses no hay señal, revisar el set antes de ampliarlo |

Riesgos transversales:

- **Fase 1 toca casi toda la web generada**: cualquier error de la cinta se propaga a las 4.159
  páginas. El test de CI (`--comprobar` de los generadores + las aserciones nuevas de
  `geo.test.mjs`) es la red; sin los tests en verde, no se fusiona.
- **No se toca el mecanismo de fechas** (`seo_fechas.json`): los cambios de contenido legítimos
  refrescarán `lastmod`; no se manipula ninguna fecha.
- **Expectativa**: el GEO no tiene interruptor. Con fases 1–3 hechas, el efecto esperable es un
  aumento gradual de citación en Perplexity (motor más sensible a frescura + fuente primaria) en
  1–3 meses, y mucho más lento en ChatGPT. El plan de medición existe justamente para no
  decidir sobre impresiones.
