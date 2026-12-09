# GEO: estructura para asistentes con IA

Objetivo: que ChatGPT, Claude, Perplexity y los resúmenes con IA de Google entiendan, extraigan y citen
las páginas de Mapafiscal. Todo se genera desde `tools/seo_comun.mjs` (maqueta común), `tools/seo_ia.mjs`
(`robots.txt`, `llms.txt`, `llms-full.txt`) y `tools/generar_paginas_seo.mjs`; nada se edita a mano en `web/`.
Lo vigila `test/geo.test.mjs`.

## Auditoría (antes de este cambio)

Muestreo de las 930 páginas HTML generadas (territorio `/irpf/*`, sueldo neto, guías, deducciones,
«cuánto me devuelve», glosario, ranking, donar, rescate, dos pagadores, vivienda, autónomos).

Estaba bien:

- Todo el JSON-LD era JSON válido; `Organization` con `@id` en todas las páginas; `author` y `publisher`
  siempre eran la organización y no había ninguna `Person`.
- `Dataset` con `citation` hacia el BOE en ranking, escalas y territorios; `ImageObject` con licencia CC BY 4.0;
  `FAQPage` en casi todas las plantillas; `max-image-preview:large`; migas; fecha visible tras el `<h1>`.
- La primera frase responde a la pregunta en todos los tipos: `respuesta-directa` («En resumen») en territorios,
  vivienda, autónomos, donar, ranking o guías, y `entradilla` con la cifra en sueldo neto, «cuánto me devuelve»,
  rescate, dos pagadores y glosario (las definiciones empiezan por «X es…»).

Faltaba o estaba mal:

1. Solo ~190 páginas (las que ya llevaban `Article` o `Dataset`) tenían nodo de página; sueldo neto (513),
   «cuánto me devuelve» (181), glosario, rescate, dos pagadores y conjunta solo tenían `Organization`,
   `BreadcrumbList` y `FAQPage`: ninguna `dateModified`, ni `isPartOf`, ni norma citada, ni territorio.
2. No había `WebSite` fuera de la portada.
3. Ninguna tabla (más de 2.700) tenía `<caption>` y casi ninguna `<th scope>`.
4. Seis definiciones del glosario empezaban por «Son…» o no nombraban el término en la primera frase
   (rendimientos del trabajo, gastos deducibles, capital mobiliario e inmobiliario, actividades económicas,
   planes de pensiones) y la de residencia fiscal no decía «es».
5. `llms.txt` no cubría deducciones por territorio con su recuento, «cuánto me devuelve» (solo un enlace),
   donar ni las calculadoras auxiliares; enlazaba `/index.html#…` (fuera del sitemap) y el glosario, que está
   `noindex` y fuera del sitemap por decisión del dueño (07-12-2026). No existía `llms-full.txt`.
6. Encabezados en forma de pregunta: solo en autónomos, dos pagadores, algunas guías y la portada. En
   territorios, sueldo neto o «cuánto me devuelve» el `<h2>` es un rótulo («Tramos…») y la pregunta vive en la FAQ
   (que sí lleva `FAQPage`). No se ha cambiado: reescribir cientos de rótulos movería el contenido de todas las
   páginas; queda como mejora posible por plantilla.
7. Hallazgo previo, no tocado: `web/validacion/index.html` (lo escribe `tools/generar_validacion.mjs`) se publica
   con las marcas `@@FECHA_CONTENIDO@@` sin sustituir (fecha visible y `dateModified`), porque
   `generar_paginas_seo.mjs` fecha esa página pero no la reescribe. Arreglarlo exige que la fecha no entre en su
   propio hash; queda como tarea aparte.
8. Fechas visibles: presentes en todas las páginas generadas (`Actualizado el …` tras el `<h1>` y en el pie),
   salvo la excepción anterior.

## Qué se ha cambiado

En la maqueta (`tools/seo_comun.mjs`), válido para todas las plantillas:

- `WebSite` común (`@id` `/#web`, sin `SearchAction`: no hay buscador propio) y `WebPage` por página
  (`@id` `<url>#pagina`, `isPartOf`, `author`/`publisher` = la organización, `dateModified` con la misma marca
  de fecha real que la fecha visible).
- `about`: el impuesto (IRPF, con la URL de la LIRPF en el BOE) y, si la ruta nombra un territorio, un
  `AdministrativeArea`.
- `citation` e `isBasedOn`: solo los enlaces que la propia página ya muestra y que van a sedes oficiales
  (BOE, AEAT, haciendas forales de Bizkaia, Gipuzkoa, Araba y Navarra). Nunca otras webs.
- `speakable` (`.respuesta-directa`, `.entradilla`) cuando la página tiene ese bloque.
- `tablasAccesibles`: cada `<table>` recibe un `<caption class="sr-only">` con el título de su sección y cada
  `<th>` su `scope`. Se aplica después de fechar las páginas, así que no mueve el «Contenido actualizado».

En `tools/seo_glosario.mjs`: las siete definiciones anteriores empiezan por «El/La … es/son …».

En `tools/seo_ia.mjs`:

- `llms.txt`: secciones nuevas de deducciones autonómicas (por territorio, con el número de deducciones
  publicadas), «¿Cuánto me devuelve Hacienda?» (una línea por situación con su respuesta directa), donar y
  desgravar, otras calculadoras y el proyecto; solo enlaza URL del sitemap (se quita el glosario, que es
  `noindex`).
- `llms-full.txt`: título, URL, fecha, respuesta directa y preguntas frecuentes de las páginas del sitemap,
  extraídos del propio HTML publicado; se excluyen las páginas masivas por cifra (sueldo × territorio, etc.)
  y no se añade ningún texto que la web no muestre.

## Pendiente (no hecho)

- Encabezados `<h2>` en forma de pregunta en las plantillas masivas.
- `Person`/autoría: se mantiene anónima a propósito.
- Sustituir las marcas de fecha de `validacion/index.html`.
