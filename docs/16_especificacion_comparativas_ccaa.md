# Especificación: comparativas entre comunidades por sueldo (nicho programático)

Documento de trabajo para la sesión que implemente las páginas de comparación territorial
del sueldo neto. Aquí no se toca el motor ni `params/`: solo se especifica. Sigue las
«Reglas al añadir normativa» de `CLAUDE.md` y el estilo de `docs/08_especificacion_nichos.md`.

Nicho: **«¿Dónde estira más el mismo sueldo?»** — comparativa del neto del mismo bruto
entre comunidades autónomas. Está en la lista de ideas de SEO masivo de `docs/12`
(«comparativas entre comunidades por sueldo»). A diferencia de los nichos de `docs/13`
a `15`, aquí **no hay un único competidor asignado**: el análisis de competidor concreto
(quién posiciona hoy con qué contenido) queda **pendiente** y es la primera tarea de la
sesión de lanzamiento. Este documento fija la especificación técnica y de contenido, que
no depende de esa búsqueda.

---

## 0. Estado de la verificación (léase primero)

- No se añade **ningún parámetro nuevo**: todo sale de `params/<ejercicio>/*.yaml` y de la
  maquinaria GEO ya confirmada (#141, #148, #150). Por eso este nicho es el más barato de
  lanzar de los cinco.
- Lo único que se verifica al implementar: que el motor da resultados distintos y
  reproducibles por CCAA para el mismo bruto (ya lo hacen las páginas sueldo × territorio),
  y la lista de CCAA con deducciones que aplican al escenario estándar.
- Decisión del dueño que se respeta: **no hacer páginas por municipio**; el territorio aquí
  es la comunidad autónoma (y País Vasco desglosado en sus tres territorios, como en GEO).

---

## 1. Qué gana Mapafiscal en este nicho

1. **Comparativa calculada, no promediada**: casi todo el contenido que posiciona hoy en
   estas búsquedas compara «sueldo medio por CCAA» (datos del INE o de portales de
   empleo). Mapafiscal puede responder a la pregunta real del usuario —el **mismo bruto
   neto en cada comunidad**— con el motor completo (escala autonómica, DA 61.ª autonómica,
   deducciones autonómicas del escenario), cosa que ninguna tabla estática puede.
2. **Reutilización total**: los netos por CCAA ya se calculan para las páginas sueldo ×
   territorio; este nicho solo añade el **pivote** (el mismo sueldo, todas las CCAA) y las
   páginas de comparación par a par.
3. **Formato tabla + ranking**: la tabla comparativa es el formato que gana estas búsquedas
   (verificación pendiente de la SERP, § 5).

---

## 2. Cálculo: reglas

- Escenario estándar idéntico al de las páginas sueldo × territorio: soltero, sin hijos,
  sin bienes, contrato indefinido, 12 pagas (o 14, igual que #148; fijar en la sesión y
  declararlo en cada página).
- La comparación por CCAA toca **tres capas**: escala autonómica (art. 74/76 LIRPF),
  tramos de la DA 61.ª autonómica (donde existan: verificar), y deducciones autonómicas
  aplicables al escenario estándar (una persona sola sin hijos tiene pocas: listar las
  que aplican y las que no; las excluyentes se mencionan como «con hijos cambia», enlazando
  a la ficha de deducción).
- País Vasco: tres territorios forales con escalas distintas (`foral_pais_vasco.yaml`):
  se presentan como Álava, Bizkaia y Gipuzkoa, y se puede añadir un agregado «País Vasco»
  solo si los tres coinciden en el importe (si no, nota).
- El ranking se genera **solo con datos `confirmado`** del ejercicio: si una CCAA está
  pendiente de cotejo (como pasó en Canarias, Extremadura y Murcia según `docs/12`),
  aparece excluida de la tabla con nota («pendiente de verificación para <ejercicio>») en
  vez de con un número provisional.

---

## 3. Estructura de páginas SEO

Todas `noindex` y fuera del sitemap hasta nueva orden (`docs/12`). Generadas con el
pipeline estándar (`tools/generar_datos_seo.R` → `seo_comparativas_*.json` →
`generar_paginas_seo.mjs`).

| Nivel | URL | Contenido |
|---|---|---|
| Hub | `/comparar-ccaa/` | explicación del método (qué cambia y qué no entre CCAA), índice de sueldos |
| Por sueldo | `/comparar-ccaa/<sueldo>-euros/` | tabla ordenada del neto anual por CCAA del mismo bruto (los mismos importes que #148/#150), con la diferencia máxima en € y en % («en X te quedan N € más que en Y») |
| Par a par | `/comparar-ccaa/<sueldo>-euros/<ccaa>-vs/<ccaa2>/` | segunda fase, solo para las combinaciones con volumen (grandes vs grandes, y vs el mejor/peor): desglose de por qué difieren (escala, deducciones) |
| Mapa/ranking | `/comparar-ccaa/ranking/` | ranking por tipo efectivo del IRPF autonómico (página única, actualizable cada ejercicio) |

Reglas de volumen: el nivel por sueldo es el de mayor valor y coste casi nulo (los netos
ya existen); el par a par se limita a las combinaciones justificadas para no crear miles
de páginas sin diferencias (donde el neto coincide, la página se omite y se enlaza la
tabla).

## 4. Datos estructurados

- `WebPage` + `BreadcrumbList` (Inicio › Comparar CCAA › Sueldo).
- `Table` con los netos por CCAA (nombre, neto anual, diferencia respecto a la media).
- `Dataset` opcional en `/ranking/` con el ejercicio y la licencia.
- Sin `aggregateRating`; sin `speakable` sin criterio.

## 5. Plan de lanzamiento (ordenado)

1. **Análisis de SERP/competidor pendiente**: qué posiciona hoy en «sueldo neto por
   comunidades autónomas» y «IRPF por comunidades» y con qué contenido. Decide si el nivel
   par a par entra en la primera ola o se espera.
2. **Datos**: extender `tools/generar_datos_seo.R` para producir `seo_comparativas_*.json`
   (reutiliza los netos por CCAA ya calculados).
3. **Páginas**: hub + por sueldo + ranking (noindex). CCAA pendientes de cotejo excluidas
   con nota.
4. **Publicación** y petición de indexado cuando `/validacion/` cubra los casos del
   ejercicio en todas las CCAA incluidas en las tablas.

## 6. Riesgos

| Riesgo | Mitigación |
|---|---|
| CCAA con parámetros `pendiente` (como en #150) | Se excluyen de la tabla con nota; una tabla incompleta pero honesta vale más que una provisional |
| Páginas casi idénticas entre sueldos (thin content) | Texto generado con datos diferenciales (diferencia máxima, CCAA que gana) y tabla como protagonista; limitar la primera ola a los sueldos de más volumen |
| Par a par combinatorio descontrolado | Solo combinaciones justificadas (§ 3); las páginas de igualdad se omiten |
| Canibalizar `web/comparar-sueldo/` (sueldo vs asalariado) | Árbol propio `/comparar-ccaa/`, intención distinta (territorio, no situación), enlaces cruzados solo desde hubs |
| El ranking cambia al confirmar CCAA | El generador recalcula todo el bloque desde `params/`; `seo_fechas.json` refleja el cambio |
