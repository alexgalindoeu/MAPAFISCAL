# Especificación: sección «Noticias» (el diario de Mapafiscal)

Documento de arquitectura y diseño para la pestaña `/noticias/`: un apartado de actualidad
fiscal con aire de periódico económico de los 90 (portada a columnas, filetes, kicker en
mono), construido con los tokens de `web/css/mapafiscal.css` y sin UI-slop. Cada artículo
puede llevar embebido un vídeo largo de YouTube. En el futuro, esta misma estructura es la
base de una newsletter por correo (el contenido ya está escrito como artículos).

Estado: **especificación + maqueta** (`noticias_maqueta.html` en esta carpeta). Aquí no se
toca `web/` ni el generador: es el documento para la sesión que lo implemente.

## 1. Por qué

- La web vive de picos (campaña de la Renta, cierre de año); las noticias convierten cada
  cambio normativo en una URL propia, indexable, con vídeo y con cita a la fuente.
- Cada artículo es contenido ya escrito para una futura newsletter: el correo sería solo el
  envío del resumen mensual (ver `19_analisis_newsletter.md`).
- El motor ya sabe qué cambia: `params/<año>/*.yaml` con `norma`/`fuente`/`estado` es el
  diff editorial. La noticia casi se redacta sola.

## 2. Modelo editorial (tipos de noticia)

| Tipo | Ejemplo | Fuente de verdad |
|---|---|---|
| `norma` | «Sube el límite de la deducción X en Aragón para 2027» | El cambio en `params/` + BOE/boletín citado |
| `campana` | «Abrimos la campaña de la Renta: qué necesitas» | Calendario de la AEAT |
| `motor` | «Ya calculamos la conciliación de Baleares» | `docs/02_cobertura.md`, casos de `docs/03` |
| `correccion` | «Corregido el importe de…» | El propio commit, honesto (refuerza confianza) |

Reglas duras (de `CLAUDE.md`):

1. Todo artículo cita su **fuente primaria** junto al dato (la «cinta de fuente» de
   `18_especificacion_geo.md`): `FUENTE: Orden PJC/297/2026, art. 2 (BOE)`.
2. Un dato `estado: pendiente` o `provisional` se publica como tal, o no se publica.
3. Nada de municipios; español; sin promesas ni clicbait fiscal.

## 3. Arquitectura de contenido

- **Fuente de los artículos**: un fichero Markdown por noticia en `datos/noticias/`
  (`AAAAMMDD-slug.md`) con front-matter YAML: `titulo`, `antetitulo`, `fecha` (ISO),
  `tipo` (norma/campana/motor/correccion), `fuente` (texto + URL oficial), `video`
  (ID de YouTube o null), `tags`, `destacada` (sí/no), `estado` (borrador/publicada).
  Los ficheros son la única cosa editable a mano; todo lo demás se genera.
- **Generador**: `tools/generar_noticias.mjs` (Node, sin dependencias) lee
  `datos/noticias/` y produce:
  - `web/noticias/index.html` — la portada (la maqueta adjunta).
  - `web/noticias/<slug>/index.html` — el artículo (plantilla única, ancha de lectura).
  - `web/noticias/rss.xml` — feed RSS 2.0 (la base de la newsletter futura y de los
    avisos automáticos).
  - Entradas en `web/sitemap.xml` y en `llms-full.txt` (solo si el dueño indexa).
- **Datos estructurados**: `NewsArticle` con `datePublished`, `citation` (la fuente
  oficial) y `video` (VideoObject) cuando lo lleve — alineado con lo visible, como pide
  la especificación GEO.
- **Vídeo**: un vídeo largo de YouTube como máximo por artículo, con *facade*: portada
  estática con pictograma de play de línea (los propios de `ICONOS` de `ui.js`) y el
  iframe solo al pulsar (sin peticiones a terceros antes del clic — misma disciplina que
  el resto de la web). Etiqueta mono encima: `VÍDEO · 12:31`.
- **Navegación**: enlace «Noticias» en la cabecera y en el pie; en la portada de la web,
  un bloque «Últimas noticias» (2–3 titulares con filete) solo si hay artículos de los
  últimos 45 días.
- **Indexación**: página nueva → `noindex` y fuera del sitemap hasta que el dueño diga lo
  contrario (regla de `docs/12`). Propuesta: las noticias sí deberían indexarse (su valor
  es la búsqueda), pero se decide por tandas igual que el resto.
- **Afiliados**: fuera de `/noticias/` en v1. Un diario nuevo no empieza con anuncios; si
  más adelante se quieren huecos tipo periódico, se hará con bloque propio etiquetado
  (`PUBLICIDAD`) y decisión del dueño.

## 4. Diseño visual («periódico económico de los 90»)

Principio: **la estructura es el diseño**. Filetes, columnas y tipografía; cero sombras,
cero degradados, cero tarjetas flotantes. Todo con los tokens de `mapafiscal.css`
(clases nuevas con prefijo `nt-`, nevera de colores prohibida: neutros + cobalto +
amarillo de acento pequeño).

| Elemento | Tratamiento |
|---|---|
| Cabecera de la sección | Filete doble superior (2 px `--marca` + 1 px `--linea`), «NOTICIAS» en `--display` (Archivo 800, `font-stretch: 120%`), fecha en `--mono` mayúsculas a la derecha |
| Kicker (antetítulo) | `.diagonal-m` + `--mono` 11 px mayúsculas `--tinta-3`, tipo `NORMA · COMUNITAT VALENCIANA` |
| Titular | Archivo 600–800, `text-wrap: balance`, color `--tinta`; el de portada, el mayor tamaño de la página |
| Entradilla | Public Sans 17 px `--tinta-2`, máx. 65 caracteres/línea |
| Filetes | 1 px `--linea` entre artículos; **filete doble** (`3px double var(--linea-2)`) solo para separar secciones de la portada |
| Columnas | Portada en grid: principal (2/3) + columna «Al día» (1/3); artículos en fila de 3; móvil = una columna |
| «Al día» | Titulares breves con fecha mono y filete inferior; el más reciente lleva la diagonal amarilla |
| Vídeo | Marco de línea 1 px `--linea-2`, radio 0 (esquinas rectas: es prensa, no tarjeta), pictograma de play trazo `--marca` |
| Cinta de fuente | Bajo el titular del artículo: `FUENTE: … (BOE)` en `--mono` 12 px con la diagonal delante |
| Fecha y firma | `--mono` 11 px: `09-12-2026 · MAPAFISCAL · LECTURA 3 MIN` |
| Tema oscuro | Todos los tokens tienen su versión: la maqueta usa los valores del tema claro como referencia |

Qué NO se hace: carruseles, sombras, bordes redondeados grandes (máx. `--radio-sm` si
acaso), iconos genéricos, fondos de color para «destacar» (el amarillo es un marcador,
no un lienzo — regla de `diseno_identidad.md`).

## 5. Plan de implementación (sesión con R no necesaria)

1. `tools/generar_noticias.mjs` + `datos/noticias/` con 4 artículos de estreno (dos reales
   de cambios ya publicados en el repo, una de campaña de donativos de diciembre, una de
   motor) — el generador con `--comprobar` para la CI.
2. Plantilla de portada y de artículo con las clases `nt-*` (añadidas al final de
   `mapafiscal.css`, con su bloque de tema oscuro y de impresión).
3. RSS + JSON-LD + enlaces de navegación; test del generador en `test/` (estructura del
   front-matter, fechas, slugs, que el feed cita la fuente).
4. Todo `noindex` hasta orden del dueño; PR única, como las de páginas SEO.

## 6. Puntos abiertos para el dueño

- Frecuencia mínima: ¿quincenal con refuerzo en campaña? (un diario sin noticias muere;
  mejor pocas y buenas).
- ¿Firma? («Equipo Mapafiscal» vs nombre) — afecta a E-E-A-T en noticias.
- ¿Cuándo indexar `/noticias/`?
- ¿Hueco de afiliados/AdSense en v2 como en los periódicos?
