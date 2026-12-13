# Mejoras para El Diario Fiscal (propuesta, sin implementar)

Propuesta de mejora de `/noticias/` («El Diario Fiscal») escrita como dueño de una web
pequeña que vive del SEO y de la estacionalidad (campaña de la Renta, cierre de año), con
revisión de AdSense en marcha. Es un documento de pensamiento: no toca `web/` ni `tools/`.

Referencias de partida:

- Generador: `tools/generar_noticias.mjs` (portada, página de artículo, RSS; JSON-LD
  `NewsArticle` + `FAQPage`, fachada de YouTube, cinta TradingView, sello «Vuelve a Mapafiscal»).
- Estilo: `web/css/noticias.css` (papel cálido, serif, rótulos mono, portada tipo FT).
- Fuente de los artículos: `web/noticias/fuente/*.json` con el esquema en
  `web/noticias/fuente/LEEME.md` (regla absoluta: solo fuentes oficiales).
- Artículo publicado: `web/noticias/fuente/por-que-espana-tiene-19-irpf.json`; borrador:
  `web/noticias/fuente/premio-loteria-declarar.json` (`estado: borrador`).
- Especificación original: `docs/21_especificacion_noticias.md` (define tipos de noticia
  `norma/campana/motor/correccion` y el pipeline «casi se redacta sola» desde `params/`).
- Newsletter por email: ya está analizada en `docs/19_analisis_newsletter.md`; aquí solo se
  menciona como destino del contenido, no se re-analiza.
- Publicidad: estado legal y CMP en `docs/adsense.md`; `web/js/anuncios.js` ya existe con
  el interruptor `anuncios` de `web/config.js`.

Estado real de la sección a día de hoy: **un** artículo publicado y **un** borrador, ambos
con fecha 2026-12-09. La portada muestra un único titular y el recuadro de herramientas; la
navegación de secciones solo pinta las secciones con artículo (ahora, solo «Autonomías»).
Todas las ideas de abajo se leen con ese punto de partida: el problema nº 1 no es el código,
es el **caudal de artículos**.

---

## Top 3 (lo que haría primero)

1. **Idea 1 — Sitemap de noticias de Google (`news:`) + ping al publicar.** Es la única
   palanca que mete el Diario en el circuito de Google News/Discover, y el generador ya
   produce todo lo demás (JSON-LD `NewsArticle`, fechas, RSS). Esfuerzo S.
2. **Idea 3 — Dos formatos nuevos que se puedan sostener: «alerta normativa» y «ficha de
   herramienta».** Dan cadencia sin inventar noticias y explotan lo que el motor ya sabe.
   Esfuerzo S.
3. **Idea 4 — Artículos relacionados al pie de cada artículo.** El único enlace interno que
   tiene hoy un artículo es «← Portada del Diario»; con dos artículos ya se pierde al lector.
   Esfuerzo S (y va en el mismo PR con las ideas 5 y 6, que son dos líneas más).

El resto, ordenado por impacto/esfuerzo, más abajo.

---

## Ideas, ordenadas por impacto/esfuerzo

### 1. Sitemap de noticias (`news:sitemap`) y ping al publicar — impacto alto, esfuerzo S

- **(a) Qué es**: un `web/sitemaps/noticias_news.xml` con el espacio de nombres
  `http://www.sitemaps.org/schemas/sitemap/0.9` + `news:`, que liste los artículos
  publicados en las últimas ~48 h (Google solo lee de ahí), declarado en
  `web/sitemap_index.xml` y en `web/robots.txt`. Además, disparar el ping que ya usa el repo
  (`tools/indexnow.mjs`) cuando `generar_noticias` escriba un artículo nuevo.
- **(b) Por qué ayuda**: hoy `/noticias/` está en `web/sitemap.xml` como URL ordinaria con
  `changefreq monthly` — lo peor posible para una noticia. El sitemap de noticias + el
  JSON-LD `NewsArticle` que ya emite `plantillaArticulo()` es lo que Google News y Discover
  esperan. Sin esto, el Diario compite en SEO normal contra webs con redacción; con esto,
  entra en la vía rápida de actualidad, que es justamente donde la web gana (campaña,
  cierre de año, BOE).
- **(c) Esfuerzo**: S.
- **(d) Qué tocar**: `tools/generar_noticias.mjs` (nueva plantilla `plantillaRssNews()` o
  función hermana, y escribir el fichero en `generar()`/`escribir()`, respetando el guard
  `startsWith("noticias/")` — o aceptar `sitemaps/` en el guard), `web/sitemap_index.xml`,
  `web/robots.txt`, y enganchar el ping en el flujo de publicación. Comprobación en CI con
  `--comprobar`, como el resto.

### 2. Cadencia mínima y calendario editorial — impacto alto, esfuerzo S (doc) + M (contenido)

- **(a) Qué es**: un pacto propio de frecuencia (p. ej. «mínimo 2 artículos/mes fuera de
  temporada, 1/semana en campaña») y un calendario de fechas fijas del año fiscal:
  - **31/12 y 1/1**: «Lo que cambia en tus impuestos mañana/en 2027» (los `params/` del año
    nuevo ya lo dicen).
  - **22/12**: el Gordo (el borrador `premio-loteria-declarar.json` es exactamente esto:
    publicarlo esa semana, no antes).
  - **Inicio de campaña de la Renta (abril) y fin (finales de junio)**: fechas AEAT.
  - **Aprobación de PGE y decesos autonómicos**: cada ley de acompañamiento con deducciones.
  - **BOE con novedades** (órdenes de tramos, mínimos): evento continuo, sin fecha fija.
- **(b) Por qué**: una sección de noticias con un artículo de hace semanas da la impresión
  de web muerta (mala para lectores, para AdSense y para Discover, que premia frescura).
  Un calendario convierte el Diario en rutina y alinea el pico de contenido con el pico de
  demanda estacional, que es como vive esta web.
- **(c) Esfuerzo**: S el calendario (una tabla en este doc o en `LEEME.md`); M sostenerlo.
- **(d) Qué tocar**: añadir el calendario a `web/noticias/fuente/LEEME.md` (vive donde el
  editor trabaja) y nada más: es disciplina editorial, no código.

### 3. Dos formatos nuevos: «alerta normativa» y «ficha de herramienta» — impacto alto, esfuerzo S

- **(a) Qué es**:
  - **Alerta normativa**: artículo corto (150–300 palabras, `lectura_min: 1`), una sola
    pregunta («Sube el mínimo personal en ___»), cifra del motor, fuente BOE al pie. Usa el
    esquema actual tal cual: cuerpo de 2–3 bloques `p` + `respuesta_corta` + FAQ de 2
    preguntas. Es el tipo `norma` de `docs/21_especificacion_noticias.md`, sin máquina nueva.
  - **Ficha de herramienta**: artículo que explica una calculadora propia («Cómo funciona la
    calculadora del premio de lotería», «Cómo comparar tu sueldo entre dos comunidades»),
    con el bloque `widget` incrustado en el cuerpo — el mecanismo ya existe
    (`tipo: "widget"` en `bloque()` de `generar_noticias.mjs`, usado por el borrador de
    lotería). Es el formato que mejor convierte lector → usuario del motor.
- **(b) Por qué**: el formato «explicador largo» (el publicado) es el más caro de producir.
  Con estos dos, cada cambio normativo y cada herramienta dan un artículo barato y
  recurrente, sin salir del tono de periódico serio y con fuente oficial. Además las
  fichas enlazan el Diario con las páginas de herramientas (hoy solo se cruzan por la CTA).
- **(c) Esfuerzo**: S (ningún cambio de plantilla: ambos caben en el esquema JSON actual).
- **(d) Qué tocar**: solo crear JSONs en `web/noticias/fuente/` y regenerar. Opcional: una
  línea en `LEEME.md` documentando los dos formatos.

### 4. Artículos relacionados al pie — impacto medio-alto, esfuerzo S

- **(a) Qué es**: un bloque «Más del Diario» con los 2–3 artículos más recientes (o de la
  misma `seccion`) bajo la CTA actual de `plantillaArticulo()`.
- **(b) Por qué**: ahora mismo un artículo termina en la CTA y «Más noticias del Diario →»
  (a la portada). Enlazado interno casi nulo: mal para SEO (crawling y PageRank interno) y
  para sesión. Con el archivo todavía pequeño, «últimos 3» es suficiente y honesto.
- **(c) Esfuerzo**: S.
- **(d) Qué tocar**: `tools/generar_noticias.mjs` (`plantillaArticulo` ya recibe artículos;
  pasar `leerArticulos()` y filtrar por `seccion`/fecha) y `web/css/noticias.css` (reusar
  `.df-lista`, quizá variante compacta de una columna).

### 5. Correcciones visibles — impacto medio, esfuerzo S

- **(a) Qué es**: campo opcional `correcciones: [{fecha, texto}]` en el JSON del artículo,
  renderizado como caja «Correcciones» tras la fuente (estilo periódico serio), y
  `dateModified` real en el JSON-LD `NewsArticle` (hoy es siempre `a.fecha`).
- **(b) Por qué**: una web fiscal que admite errores por escrito gana confianza (y es la
  única política defendible cuando todo se apoya en fuentes oficiales). `dateModified`
  correcto además ayuda a Google a refrescar el artículo en Discover. El tipo `correccion`
  ya estaba previsto en `docs/21_especificacion_noticias.md`.
- **(c) Esfuerzo**: S.
- **(d) Qué tocar**: `validarArticulo()`/`plantillaArticulo()`/`cabezaArticulo()` en
  `tools/generar_noticias.mjs`, `.df-correcciones` en `web/css/noticias.css`.

### 6. Imagen OG por defecto en artículos sin imagen — impacto medio, esfuerzo S

- **(a) Qué es**: hoy `cabezaArticulo()` solo emite `og:image` si el artículo lleva
  `imagen`. La portada sí tiene fallback (`/og.png`). Quitar el condicional y usar el
  fallback también en artículos (o generar una imagen genérica del Diario).
- **(b) Por qué**: un artículo sin `og:image` se ve desnudo en WhatsApp, LinkedIn y
  Discover, y el Diario se va a compartir sobre todo por ahí en campaña. Es la diferencia
  entre un enlace compartible y uno gris.
- **(c) Esfuerzo**: S (una línea).
- **(d) Qué tocar**: `cabezaArticulo()` en `tools/generar_noticias.mjs`.

### 7. Métricas: saber si el Diario funciona — impacto medio, esfuerzo S

- **(a) Qué es**: con lo ya montado (GoatCounter sin cookies en `web/js/analitica.js` +
  Microsoft Clarity), definir 4 preguntas y su medida:
  1. ¿Se lee? → páginas vistas y % retorno de `/noticias/*` en GoatCounter (ya se cuentan
     las vistas; basta segmentar por prefijo de ruta).
  2. ¿Se lee de verdad? → en Clarity, grabaciones/mapas de calor de la plantilla de
     artículo y profundidad de scroll (filtros por URL `/noticias/`).
  3. ¿Convierte a herramienta? → evento GoatCounter nuevo `noticia_cta_clic` en el enlace
     `.df-cta` (la lista `EVENTOS` de `analitica.js` es cerrada: hay que añadirlo ahí), y
     `data-medir` en los widgets incrustados si no lo tienen.
  4. ¿Vuelve? → ratio de lectores que llegan a un segundo artículo (GoatCounter por sesión
     no lo da directamente; aproximación con Clarity o leyendo rutas consecutivas).
- **(b) Por qué**: sin esto, cualquier decisión sobre el Diario (publicar más, podar
  secciones, meter AdSense) es intuición. Con las 4 respuestas se sabe si el formato
  funciona antes de invertir más horas.
- **(c) Esfuerzo**: S (un evento nuevo + disciplina de mirar Clarity semanalmente).
- **(d) Qué tocar**: `web/js/analitica.js` (EVENTOS + emitter en `generar_noticias.mjs` o
  directamente en la plantilla del artículo), test correspondiente en `test/`.

### 8. Archivo por sección y por fecha — impacto medio (a futuro), esfuerzo M

- **(a) Qué es**: páginas `/noticias/seccion/<seccion>/` y/o `/noticias/archivo/`, con
  titulares agrupados por mes. Sustituiría los enlaces actuales del nav de secciones, que
  hoy son anclas `#seccion-<x>` a la portada.
- **(b) Por qué**: da URLs indexables por sección («noticias IRPF autónomos») y ordena el
  histórico. **Pero**: con 2 artículos no aporta nada y multiplica páginas flacas. Umbral
  honesto: no hacerlo hasta tener ~15–20 artículos; mientras tanto, las anclas bastan.
- **(c) Esfuerzo**: M (nuevas plantillas, rutas, sitemap, guard de rutas).
- **(d) Qué tocar**: `generar_noticias.mjs` (plantilla nueva + `generar()`), CSS,
  sitemap del punto 1.

### 9. Pipeline de noticias desde `params/` — impacto medio-alto, esfuerzo M

- **(a) Qué es**: un script (p. ej. `tools/pizarra_noticias.mjs`) que compare `params/`
  entre años/revisiones (ya hay `norma`/`fuente`/`estado` en los YAML, como apunta
  `docs/21_especificacion_noticias.md`) y escupa una pizarra de borradores: «esto ha
  cambiado, fuente oficial, cifra del motor pendiente de verificar». Del diff al JSON
  borrador solo queda escribir el texto.
- **(b) Por qué**: es el cuello de botella real (idea 2): el motor ya sabe qué cambia;
  convertir eso en cola editorial barata es lo que hace sostenible la cadencia sin
  redactor. La regla «solo fuentes oficiales» se respeta porque el diff sale de los YAML
  que ya las citan.
- **(c) Esfuerzo**: M.
- **(d) Qué tocar**: script nuevo en `tools/` (lectura de `params/`, salida de JSON en
  `web/noticias/fuente/` con `estado: borrador`); nada en el generador.

### 10. Bloques AdSense (solo propuesta, si aprueban) — impacto medio, esfuerzo M

- **(a) Qué es**: ubicaciones concretas, todavía sin tocar nada. La web ya tiene
  `web/js/anuncios.js` con interruptor `anuncios` en `web/config.js` y toda la parte legal
  y de CMP resuelta (`docs/adsense.md`), así que «meter» un anuncio es añadir un contenedor
  condicionado a esa flag. Ubicaciones que no rompen el estilo de papel:
  - **En artículo, tras el 2.º–3.º bloque** (`in-article`, responsivo, fondo papel):
    dentro del flujo de lectura, nunca entre pregunta y respuesta de la FAQ ni dentro de
    `.df-widget` (calculadora) ni `.df-tabla`.
  - **En artículo, al final del cuerpo**, antes de FAQ/fuente: es zona de salida natural y
    no molesta.
  - **En portada, bajo el recuadro de Herramientas** (columna derecha de 290 px en
    escritorio, `.df-herr`): una unidad vertical; en móvil, oculto o tras «Más noticias».
  - Límite autoimpuesto: 2 unidades por artículo, nunca en el titular/pantalla inicial
    (mejor para Discover, que penaliza anuncios sobre el contenido, y para el look serio).
- **(b) Por qué**: es el ingreso pasivo obvio si aprueban; colocarlo con criterio desde el
  día uno evita el «salpimient» que degrada el periódico y el ranking.
- **(c) Esfuerzo**: M (contenedores en las dos plantillas + CSS + comprobar que la CMP de
  Google los bloquea hasta consentimiento, que `anuncios.js` ya gestiona).
- **(d) Qué tocar** (cuando toque): `generar_noticias.mjs` (contenedores `data-anuncios`),
  `web/js/anuncios.js` (inicializarlos), `noticias.css`, `docs/adsense.md`.

### 11. Página «Quién escribe el Diario» — impacto bajo-medio, esfuerzo S

- **(a) Qué es**: una página corta en `/noticias/` (o en `/legal/`) con quién mantiene
  Mapafiscal, de dónde salen las cifras y cómo se corrige. La firma actual es
  «Mapafiscal» (organización) en el JSON-LD `author` — para Google News no es obligatorio
  un nombre propio, pero una página de autoría/ contacto suma confianza de lector y ayuda
  en la revisión AdSense (criterios de transparencia).
- **(b) Por qué**: barato, refuerza el posicionamiento «periódico serio con fuente oficial»
  que ya tiene el pie de página («Estimaciones informativas con fuente oficial; no es
  asesoramiento fiscal»).
- **(c) Esfuerzo**: S.
- **(d) Qué tocar**: página estática nueva + enlace desde `PIE` en `generar_noticias.mjs`.

---

## Distribución: qué merece y qué no

- **RSS** — ya existe (`web/noticias/rss.xml`, solo visible vía `<link rel="alternate">`,
  por orden del dueño). Mantenerlo así: los lectores de feeds llegan igual.
- **Google News / Discover** — sí, vía la idea 1 (sitemap `news:` + JSON-LD ya existente).
  Es el canal principal para una web que no quiere vivir de redes.
- **IndexNow** — ya hay herramienta (`tools/indexnow.mjs`); engancharla al publicar
  artículo (parte de la idea 1). Bing usa poco las noticias, pero es gratis.
- **Redes sociales** — no crear cuentas ni automatizar. Como mucho, compartir a mano cada
  artículo en el hilo/comunidad donde ya se mueve la web, y usar la lista de medios de
  `docs/difusion/medios.md` + plantillas de `docs/difusion/plantillas.md` para intentar
  mención en prensa cuando salga una comparativa potente (esa vía ya está trabajada; una
  noticia no justifica mailing a 79 medios).
- **Newsletter por email** — ya analizada en `docs/19_analisis_newsletter.md`. No
  duplicarla aquí; solo señalar que las alertas y el resumen semanal (ideas 3 y 8 del
  original) son exactamente el contenido que esa newsletter necesita, así que cada
  artículo se escribe una vez y sirve para dos canales.

## Lo que NO merece la pena (honestidad)

- **Búsqueda interna en el Diario**: con 2–20 artículos, buscar es decoración. Cuando haya
  50+, un índice JSON estático + filtrado cliente sería suficiente; hasta entonces, no.
- **Comentarios**: moderación infinita, riesgo legal, cero SEO. No.
- **Traducir noticias a catalán/gallego** (la web tiene paginas ca/gl en otras secciones):
  el canal de noticias vive de la inmediatez; duplicar cada pieza la mata. No, salvo que
  alguna noticia autonómica específica lo justifique puntualmente.
- **Podcast, vídeo propio, entrevistas, opinión**: el vídeo ya entra como YouTube
  incrustado cuando existe; producir contenido audiovisual propio no escala para una web
  de este tamaño y no es el tráfico que convierte (el lector del Diario quiere la cifra,
  no el show).
- **Automatizar publicación de redes o «clipping» de prensa**: mantener cuentas vivas
  cuesta más de lo que devuelve con este volumen.

## Orden de ejecución sugerido

1. **PR única «S»**: ideas 1 (sitemap news + ping), 4 (relacionados), 5 (correcciones),
   6 (OG fallback) — todo en `tools/generar_noticias.mjs` + CSS, un solo test de
   `--comprobar`.
2. **Contenido inmediato**: publicar el borrador `premio-loteria-declarar.json` la semana
   del 22/12 y escribir 2–3 alertas normativas (idea 3) de los cambios de 1 de enero que
   ya estén en `params/`.
3. **Cuando haya ~15 artículos**: ideas 8 (archivo) y 9 (pipeline desde `params/`).
4. **Si AdSense aprueba**: idea 10, empezando por una sola unidad por artículo y midiendo
   en Clarity si el scroll o la CTA se resienten antes de añadir la segunda.
