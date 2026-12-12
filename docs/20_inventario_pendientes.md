# Inventario de pendientes (2026-12-10)

Inventario completo y priorizado de todo lo que quedó **incompleto** en el repositorio,
para que el dueño decida qué terminar primero. Prioridad del dueño: **terminar lo
incompleto antes que ideas nuevas**. Datos tomados de `main` (rama y API de GitHub) el
10-12-2026. Fuente principal de traspaso: `docs/12_sesion_2026-12-09.md`.

Resumen ejecutivo:

- **30 ramas huérfanas** (sin PR fusionada): 4 con PR abierta, 2 con trabajo sin fusionar
  y 24 que ya están contenidas en `main` (solo quedan como punta obsoleta).
- **10 issues abiertos**: 3 de trabajo incompleto real (#16, #26, #29), 1 ya resuelto que
  solo hay que cerrar (#54), 1 de coordinación permanente (#85) y 5 de ideas nuevas.
- **42 parámetros** con `estado: pendiente` o `provisional`: 33 provisionales en el tramo
  autonómico 2025, 3 escalas autonómicas 2026 a la espera de presupuestos, 12 en estatal
  y forales.
- Pendientes con fecha: IndexNow (recordatorio del 10-12-2026), alta en Bing Webmaster,
  ID de Microsoft Clarity y revisión de ca/gl antes de indexar.

---

## (a) Ramas huérfanas

`git ls-remote origin` da **42 ramas remotas** (incluida `main`). 11 tienen PR fusionada.
Huérfanas: **30**.

### A.1 — Con PR abierta (4): decisión del dueño pendiente

| Rama | PR | Qué trae | CI en la punta | Qué le falta |
|---|---|---|---|---|
| `claude/nichos-competencia` | #162 (abierta, 09-12) | Especificación de nichos frente a competidores (`docs/13`…`17`, solo docs) | Verde (4 jobs) | Revisión y decisión del dueño; son ideas nuevas |
| `claude/afiliados-quipu` | #163 (abierta, 09-12) | Afiliado Quipu encendido (`afiliados.json`) | **Falla** (Tests Node 20 y 22) | Arreglar tests antes de fusionar; decisión comercial del dueño |
| `claude/newsletter-viabilidad` | #169 (abierta, 09-12) | `docs/19_analisis_newsletter.md` | Verde | Decisión del dueño; idea nueva |
| `claude/geo-arquitectura` | #170 (abierta, 09-12) | `docs/18_especificacion_geo.md` | Verde | Decisión del dueño; idea nueva |

### A.2 — Sin PR y con commits que NO están en `main` (2)

| Rama | Último commit | Comparada con `main` | Qué le falta |
|---|---|---|---|
| `local/cyl-tres-deducciones` | 08-12-2026, «Aplica los límites de guardería, movilidad y emprendimiento de Castilla y León» | +1/−91 (diverged) | Probablemente **redundante**: CYL ya está al 100 % en `main` (PR #139 y #160). Verificar que ningún matiz se perdió y borrar |
| `copia/valencia-2026-11-27` | 30-11-2026, «WIP sin terminar ni probar: cambios a mano pendientes (valencia, 27-11)» | +4/−203 (diverged) | WIP **sin terminar ni probar** (dicho en su propio commit). El cotejo valenciano ya se fusionó (#144, #153). Rescatar lo aprovechable o borrar |

### A.3 — Sin PR y ya contenidas en `main` (24): solo basura de ramas

Todas con `ahead_by = 0` frente a `main`: sus commits ya están fusionados (la mayoría a
través de las PR equivalentes #64–#160). No falta trabajo; recomiendarse **borrado** para
limpiar `ls-remote`.

`local/2026-autonomico` · `local/anuncios-activar` · `local/base-producto` ·
`local/calculadora-completa` · `local/cierre-an-nc-cl-cb` · `local/conjunta-pagadores` ·
`local/contenidos` · `local/cuanto-devuelve` · `local/cuentas-pro` · `local/escenarios` ·
`local/foral` · `local/forales-bizkaia` · `local/informe` · `local/medicion` ·
`local/navarra-cyl-reglas` · `local/neto-seo` · `local/ong-donar` ·
`local/producto-integrado` · `local/producto-v4` · `local/pulido` · `local/qa-graves` ·
`local/qa-pequenos` · `local/rendimiento` · `local/rescate-plan`

Nota: las 7 ramas de agentes citadas en «Agentes que estaban trabajando» de
`docs/12_sesion_2026-12-09.md` (`claude/ct-ga-provisionales`, `claude/paginas-ca-gl-noindex`,
`claude/sueldo-situacion-noindex`, `claude/provisionales-cn-ex-mc`,
`claude/provisionales-ri-ar-cm`, `claude/provisionales-ib-cl-vc` y la de la cola de
fusión #148–#150) **ya están todas fusionadas** (PR #148–#158) y no figuran en remoto.

---

## (b) Issues abiertos y qué falta para cerrarlos

| # | Título (creado) | Qué falta para cerrarlo |
|---|---|---|
| #16 | Cotejar con boletines autonómicos las deducciones provisionales (25-09) | Era el cotejo de 64 provisionales; en `main` quedan 33 en `params/2025/autonomico.yaml`. Falta cotejar/modelar las 33 (ver §d). El comentario del 09-12 añade el incentivo: desbloquea 24 URL de `/cuanto-me-devuelve/` que hoy quedan fuera del sitemap por responder «0 €» |
| #26 | Andalucía: nacimiento 400 € en municipios despoblados (art. 11) y límite de alquiler con discapacidad 1.500 € (art. 10.2) (26-09) | Cotejar los dos puntos con la Ley 5/2021 (BOE-A-2021-17915) y el Manual Práctico; la lista anual de municipios despoblados exige su propio bloque con `norma`/`fuente`/`estado` por ejercicio (Orden anual BOJA); si no aparece la lista oficial, va `pendiente`, nunca aproximada |
| #54 | DA 50.ª.3: base anual 5.000 €, no 15.000 € (28-09) | **Ya está corregido en `main`** (commit `80a0d44e`, PR #160): `params/2025/estatal.yaml:366` con `base_maxima: 5000` y `base_acumulada_maxima: 15000`. Solo queda cerrar el issue (la entrada sigue `pendiente` porque el motor no calcula el arrastre a 4 ejercicios) |
| #29 | Inicio de sesión Google, Microsoft y contraseña (26-09) | Decisión del dueño + desarrollo en `web/js/app.js` y `#dlg-acceso`. Matiz del 09-12: Google primero (móvil, tráfico de medios), Microsoft después, contraseña al final; redirects a páginas profundas. Trabajo de producto (M), no desbloquea tráfico orgánico |
| #85 | Coordinación: sesión de GitHub al mando (20-11) | Permanente, no se cierra |
| #162 | Nichos frente a competidores (09-12) | PR #162 abierta (CI verde). Es idea nueva: decisión del dueño |
| #163 | Afiliados Quipu encendido (09-12) | PR #163 abierta con **CI en rojo** (Tests Node 20 y 22). Arreglar tests o cerrar |
| #164 | Widget embebible del mapa del IRPF (09-12) | Idea nueva, sin rama. Decisión del dueño |
| #165 | Sala de prensa / datos abiertos citables (09-12) | Idea nueva, sin rama. Decisión del dueño |
| #166 | Calculadora «premio de lotería» (art. 92 LIRPF) (09-12) | Idea nueva, sin rama. Decisión del dueño (temporada: Navidad, ventana corta) |
| #167 | Shorts de YouTube por comunidad (09-12) | Idea nueva, sin rama. Depende del motor ya en `main` |
| #168 | Nicho paro / ERTE bruto → neto (09-12) | Idea nueva, sin rama; exigiría nueva área de cálculo (prestaciones) |

Los comentarios del agente de ideas del 09-12 están ya recogidos arriba (#26, #29, #54 y
#85). Ningún issue de ideas (#162–#168) toca motor ni `web/` todavía.

---

## (c) Pendientes con fecha

| Fecha | Pendiente | Fuente (fichero y línea) |
|---|---|---|
| 11-12-2026 | **Activar el proxy de Cloudflare en `mapafiscal.es`** (el DNS ya está en Cloudflare, registros en «Solo DNS»): 1) SSL/TLS en «Completo», nunca «Flexible» (bucle con GitHub Pages); 2) nube naranja en los 4 registros A y en el CNAME `www`, sin tocar MX/TXT del correo; 3) «Bloquear bots de IA» y *robots.txt gestionado* desactivados. Sirve para ver en *AI Crawl Control* qué IA rastrea el sitio (GitHub Pages no da registros) y deja de mostrar el destino de GitHub Pages. Se deshace volviendo a nube gris | Decisión del dueño, 11-12-2026 («más adelante») |
| 11-12-2026 | **Auditoría de la YouTube Data API** («YouTube API Services Audit and Quota Extension Form»): hasta que se apruebe, los vídeos subidos por API quedan privados y hay que programarlos a mano en YouTube Studio. App OAuth del proyecto de Google Cloud ya en producción, cliente de escritorio creado | Sesión del 11-12-2026 |
| 10-12-2026 | **Montar IndexNow (Bing)**: «hay recordatorio programado en la sesión» | `docs/12_sesion_2026-12-09.md:28` |
| 09-12-2026 | **ID de proyecto de Microsoft Clarity** y enmascaramiento «Estricto» en su panel; Clarity sigue apagado hasta poner `clarity` en `web/config.js` | `docs/12_sesion_2026-12-09.md:33` y `:8` |
| 09-12-2026 | **Alta en Bing Webmaster Tools** (importar desde Search Console) | `docs/12_sesion_2026-12-09.md:34` |
| 09-12-2026 | **Revisión por hablantes de catalán y gallego antes de indexar** esas páginas (ya publicadas en noindex, PR #152) | `docs/12_sesion_2026-12-09.md:35` |
| 09-12-2026 | Páginas nuevas con `noindex` y fuera del sitemap **hasta nueva orden** del dueño (incluidas fichas de deducción nuevas) | `docs/12_sesion_2026-12-09.md:26` |
| 09-12-2026 | Confirmar rápido las provisionales **con fuente oficial ya citada**; solo quedan provisionales las que el motor no puede modelar | `docs/12_sesion_2026-12-09.md:27` |
| 09-12-2026 | quefalta.es: «se retomará más adelante» | `docs/12_sesion_2026-12-09.md:30` |
| — | GEO «Pendiente (no hecho)»: encabezados `<h2>` en pregunta en plantillas masivas; `Person`/autoría (anónima a propósito); marcas de fecha de `validacion/index.html` | `docs/geo.md:74-78` (ojo: la marca de fecha ya pudo resolverse con la PR #146) |
| — | Cotejos «Pendientes» por comunidad en el documento de casos de validación (GA, CN, MC, AS, IB, EX, CM, RI, MD…) | `docs/03_casos_validacion.md:127, 184, 279, 318, 350, 412, 449, 485, 521, 558, 680, 909` |
| 20-11-2026 | Sitemap y `noindex` de páginas finas: «propuesta y no está aplicado… lo decide el propietario» | `docs/seo_paginas_finas.md:3-4` |

---

## (d) Params pendientes por territorio (cifras exactas, `main` a 10-12-2026)

Total: **33 provisionales** (autonómico 2025) + **3 provisionales** (escalas 2026) +
**12 en estatal y forales** (8 provisional + 2 pendiente en 2025 estatal; 1 + 1 en 2026
estatal; 1 pendiente en cada foral PV) = **48 entradas no confirmadas**.

### Tramo autonómico 2025 (`params/2025/autonomico.yaml`) — 33 provisionales

| Territorio | Provisionales | Bloqueo dominante |
|---|---|---|
| ES-VC C. Valenciana | 6 (deporte ×5, inversión entidades nueva creación) | **Motor** (5): límite «por contribuyente» en conjunta; + 1 de motor (arrastre a 3 años) |
| ES-AR Aragón | 5 (3.er hijo ×2, dependientes, guardería, adopción internacional) | **Motor**: fiscalidad diferenciada (600/720 €, +20 %) no modelada |
| ES-IB Illes Balears | 4 (conciliación art. 6 bis ×4) | **Cotejo** («falta cotejar» los arts. 6 y 7.7 Ley 8/2018) — el reparto y los días ya están modelados |
| ES-EX Extremadura | 4 (alquiler, cuidado hijos <14, cuidado discapacidad, municipios <3.000) | **Motor** (límite por unidad de convivencia, reparto en conjunta) |
| ES-CM Castilla-La Mancha | 3 (mayor 75, ascendientes 75, donativos patrimonio cultural) | **Motor** (exclusión por residencia >30 días; bienes inventariados) |
| ES-MC Murcia | 3 (conciliación, donativos cultura, biosanitaria) | 1 cotejo (conciliación, sin comentario) + 2 motor (minora base estatal) |
| ES-RI La Rioja | 3 (deporte mayores/discapacidad, hijo 0-3 pequeños municipios, vehículos eléctricos) | **Motor** (aplicación parcial del gasto, prorrateo mensual, precio/categoría) |
| ES-CN Canarias | 2 (acogimiento, donativos cultura/deporte/I+D) | **Motor** (prorrateo por días; base máxima diferenciada) |
| ES-GA Galicia | 2 (nacimiento renta media, FN especial >2 hijos) | **Cotejo** (sin comentario de motor en el YAML) |
| ES-AS Asturias | 1 (FN equiparada) | Fuente: «hijos» sin definir en ninguna fuente oficial (comentario del 12-2026) |

**Los 5 territorios con más pendientes: C. Valenciana (6), Aragón (5), Illes Balears (4),
Extremadura (4) y un empate a 3 entre CM, MC y RI.**

Desglose del bloqueo en las 33: **7 son de «falta cotejo»** (baratas: IB 4, GA 2, MC 1) y
**26 requieren trabajo de motor** (caras: VC 6, AR 5, EX 4, CM 3, MC 2, RI 3, CN 2, AS 1).

### Escalas autonómicas 2026 (`params/2026/autonomico.yaml`) — 3 provisionales

Andalucía (línea 194), Galicia (200) y Canarias (206): escala vigente heredada de 2025,
provisional mientras tramitan sus proyectos de ley de presupuestos (efectos 1-1-2026).
Bloqueo: **externo** — esperar aprobación, cotejar los tramos definitivos y volver a
`confirmado`. Trabajo pequeño (S) cuando toque.

### Estatal y forales

- `params/2025/estatal.yaml` — 8 provisional: `trabajo_otros_gastos` (:121, «confirmar
  cuantía 2.000 €»), `capital_inmobiliario` (:174), `actividades_reduccion_art32_2` (:217),
  `reduccion_patrimonios_protegidos` (:311), `deduccion_alquiler_transitoria_estatal` (:335),
  `deduccion_obtencion_rendimientos_trabajo`, `deduccion_maternidad`,
  `deduccion_familia_numerosa_y_discapacidad_cargo`. Y 2 pendiente:
  `estimacion_objetiva` (:224, «Orden HFP de módulos 2025 — PENDIENTE DE LOCALIZAR») y
  `deduccion_obras_eficiencia_energetica` (motor no calcula; importes cotejados 11-11-2026).
- `params/2026/estatal.yaml` — 1 provisional (`deduccion_obtencion_rendimientos_trabajo`,
  DA 61.ª) y 1 pendiente (`estimacion_objetiva`, Orden HAC/1425/2025 ya citada: cotejo S).
- `params/2025/foral_pais_vasco.yaml` y `params/2026/foral_pais_vasco.yaml` — 1 pendiente
  cada uno: `estimacion_objetiva` foral (decretos anuales de las Diputaciones) y
  `coeficientes_actualizacion_inmuebles` 2026 (Gipuzkoa DF 27/2025 «sin cotejar en los
  tres territorios: no se hereda», `params/2026/foral_pais_vasco.yaml:40`).
- `params/2025/navarra.yaml` y `params/2026/navarra.yaml` — **0** pendientes/provisionales.

---

## (e) Orden recomendado de ejecución (3 olas)

Criterio del dueño: impacto en tráfico primero, esfuerzo pequeño antes que grande, y la
**indexación la decide siempre el dueño** (aquí solo se prepara).

### Ola 1 — Pequeño y desbloquea medición/visibilidad (esta semana, todo S)

1. **ID de Microsoft Clarity** en `web/config.js` + enmascaramiento «Estricto» (S,
   `docs/12:33`). Sin coste, activa la medición de todo el tráfico actual.
2. **IndexNow (Bing) + alta en Bing Webmaster Tools** (S, `docs/12:28,34`). El
   recordatorio del 10-12-2026 ya venció. Dejarlo montado y que el dueño pulse «enviar».
3. **Cotejo de las 7 provisionales «solo falta cotejo»** (S/M: IB 4, GA 2, MC 1). Cierra
   parte de #16 y puede desbloquear algunas de las 24 URL de `/cuanto-me-devuelve/` con
   «0 €» que hoy quedan fuera del sitemap (comentario del 09-12 en #16).
4. **Cierre administrativo** (S): cerrar #54 (ya corregido en `main`), borrar las 24 ramas
   de §A.3, decidir qué hacer con `local/cyl-tres-deducciones` y `copia/valencia` (§A.2).

### Ola 2 — Cotejos y confirmaciones (próximas 1-2 semanas, S/M)

5. **Issue #26 Andalucía** (S/M): cotejo con Ley 5/2021 + bloque de la lista anual BOJA
   (si no hay lista oficial, `pendiente` y fuera).
6. **Estatal y forales** (S/M): `estimacion_objetiva` 2025 (localizar la Orden de módulos
   en el BOE), coeficientes inmuebles 2026 de Gipuzkoa (`params/2026/foral_pais_vasco.yaml:40`),
   `trabajo_otros_gastos` 2.000 € y el resto de provisionales estatales con fuente citada.
7. **Revisión ca/gl por hablantes nativos** (M, necesita personas externas): prerrequisito
   que el dueño fijó **antes de indexar** las páginas en catalán y gallego (#152).
8. **PR abiertas de ideas** (S de decisión): #170 y #169 (CI verde, solo docs) —
   fusionarlas si se aprueban o cerrarlas; #163 tiene CI en rojo: arreglar (M) o cerrar.

### Ola 3 — Trabajo de motor y producto (M/L, solo cuando las anteriores avancen)

9. **Motor: las ~26 provisionales que el motor no modela** (L, #16): límite «por
   contribuyente» en conjunta (VC), fiscalidad diferenciada (AR), límites por unidad de
   convivencia (EX), prorrateos (CN/RI). Es el lote caro; cada regla exige paridad R↔JS,
   test y caso de validación (CLAUDE.md).
10. **#29 Login Google/Microsoft/contraseña** (M): producto, tras Google primero.
11. **Ideas nuevas** (#164–#168, nichos de #162, newsletter de #169, shorts de #167,
    lotería de #166): solo **después** de agotar las olas 1-2, que es la prioridad
    expresada del dueño. Excepción seasonal: la calculadora de lotería (#166) caduca en
    enero; si se aprueba, su ventana es corta.

Total de la contabilidad de ramas: **30 ramas huérfanas exactas** (4 con PR abierta,
2 con trabajo sin fusionar, 24 ya contenidas en `main`).
