# Páginas en catalán y gallego (noindex)

Orden del dueño: versiones en **catalán** de las páginas de Cataluña, Illes Balears y Comunitat
Valenciana y en **gallego** de las de Galicia. Todas con `noindex, follow` y fuera del
sitemap y de `llms.txt` (las páginas nuevas, de momento, no se ofrecen a Google).

## Esquema de URLs

| Página | Castellano | Catalán | Gallego |
|---|---|---|---|
| Sueldo neto por territorio | `/sueldo-neto/30000/cataluna/` | `/ca/sou-net/30000/catalunya/` | `/gl/soldo-neto/30000/galicia/` |
| IRPF por territorio | `/irpf/cataluna/` | `/ca/irpf/catalunya/` | `/gl/irpf/galicia/` |

- Prefijo de idioma (`/ca/`, `/gl/`) + sección traducida + importe + territorio traducido.
- Slugs de territorio en catalán: `catalunya`, `illes-balears`, `comunitat-valenciana`; en
  gallego: `galicia`. La Comunitat Valenciana usa el mismo catalán (la Generalitat Valenciana
  emplea los mismos términos tributarios que la AEAT en catalán/valenciano).
- Páginas: 3 territorios × 24 importes + 3 de IRPF = 75 en catalán; 24 + 1 = 25 en gallego
  (100 en total). Los importes son `importes_territorio` de `web/datos/seo_sueldo_neto.json`.

## Enlaces entre versiones

- `<html lang="ca">` / `lang="gl"`; `og:locale` `ca_ES` / `gl_ES`; `inLanguage` del JSON-LD.
- `<link rel="alternate" hreflang>` recíproco `es` ↔ `ca`/`gl` (cada página lista la castellana, la
  traducida y a sí misma).
- Enlace visible discreto en la cabecera (`.idioma-alt`): «Català» / «Galego» en la página
  castellana y «Castellano» en la traducida. Va fuera de `<main>`: no cambia la fecha de «Actualizado»
  de las páginas castellanas.
- Las páginas castellanas del resto de territorios no cambian.

## Cómo está hecho

- `tools/seo_i18n.mjs`: solo datos y textos. Configuración de idiomas y rutas, nombres de los 19
  territorios (`nom`, `curt`, `art`, `de`, `en`, `enc`), cabecera y pie, fechas largas y el
  **diccionario `DICT`** por idioma con las plantillas de texto (funciones que reciben las cifras ya
  formateadas: el diccionario no calcula nada). Añadir un idioma = una entrada en `IDIOMAS`,
  `NOMBRES`, `CHROME` y `DICT`.
- `tools/seo_i18n_paginas.mjs`: maqueta de las páginas traducidas. Las cifras salen de los mismos
  datos y de los mismos cuadres que las castellanas (se llama desde `paginasSueldoNeto`
  con sus funciones `fila`, `ss`, `ranking`, `det`; y desde `generar_paginas_seo.mjs` para el IRPF).
- `layout()` de `tools/seo_comun.mjs` tiene un parámetro `idioma` (por defecto `"es"`): con
  `ca`/`gl` traduce navegación, pie, fechas y bloque de confianza; con `es` la salida es idéntica.
  La marca de fecha larga tiene una variante por idioma (`@@FECHA_CONTENIDO_LARGA_CA@@`…).
- Las páginas traducidas no entran en `urls` (sitemap) ni en `llms.txt`. `huerfanas()` vigila
  `web/ca/` y `web/gl/`.
- Pruebas: `test/paginas_ca_gl.test.mjs`.

## Alcance y lo que queda

Incluido en las versiones traducidas: titular, entradilla, cifras clave, lectura, bruto→neto con
el desglose de Seguridad Social, ranking frente a los 19 territorios, familia (hijos/pareja), efecto de
1.000 € más y tipo marginal, sueldos próximos, preguntas frecuentes; en IRPF: tabla de tramos, frente
a la media, mínimo personal, comparativa por sueldo, enlaces a sueldo neto y preguntas frecuentes.

Queda en castellano o sin traducir (enlazado con `lang="es"` cuando se enlaza):
gráfico bruto→neto, calculadora rápida, bloque de límites de renta de las deducciones autonómicas,
texto de territorios vecinos, fichas de deducciones, guías y herramienta (`/index.html`); el
botón de tema y el panel «Todo» (los pinta `web/js/ui.js`); las citas de normas y fuentes
(BOE, manual de la AEAT), que se mantienen en su idioma original.

## Terminología

Catalán (AEAT, Generalitat de Catalunya, Govern de les Illes Balears, Generalitat Valenciana):
IRPF, sou brut/net, base liquidable, tram, tipus marginal, tipus mitjà, retenció, quota líquida,
mínim del contribuent, Seguretat Social, cotització, atur, declaració de la renda.
Gallego (AEAT, Xunta de Galicia): IRPF, soldo bruto/neto, base liquidable, tramo, tipo marxinal,
tipo medio, retención, cota líquida, mínimo do contribuínte, Seguridade Social, cotización,
desemprego, declaración da renda.

Dudas de terminología (a revisar con una persona nativa antes de indexar): «sou» frente a «salari»
en catalán y «soldo» frente a «salario» en gallego (se ha seguido el slug pedido por el dueño);
«Àlaba» (nombre catalán de Álava); «Illes Balears» corto como «Balears» en títulos; «Principat
d'Astúries»; «Rexión de Murcia».
