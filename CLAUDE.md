# Mapafiscal: notas para Claude

- Proyecto en español: código, comentarios, commits, issues y PRs.
- Flujo: `git pull` de `main` antes de empezar; cada cambio en una rama nueva y con PR (nada directo a `main`).
- `web/js/irpfsim.js` es el port del motor R de referencia (`R/`) y debe dar los mismos resultados al céntimo. No cambies su lógica sin reflejar el mismo cambio en el motor R, o avisa de que la paridad queda pendiente.
- `web/datos/params.json` (ejercicio por defecto) y `params_<año>.json` (los demás) se generan desde `params/<año>/*.yaml` con `Rscript tools/exportar_params.R`; ver `params/ejercicios.yaml`. No se edita a mano: la CI lo regenera y falla si no coincide. Todo parámetro nuevo lleva `norma`, `fuente` y `estado` (`confirmado`, `provisional` o `pendiente`).
- `web/index.html` delimita el cuerpo con `<!--CUERPO-->`/`<!--/CUERPO-->`. `tools/empaquetar.mjs` sustituye las etiquetas `<link>` y `<script src>` por su contenido, así que no cambies esas líneas sin actualizar el empaquetador.
- Comprobaciones: `npm test` y `npm run validar` (paridad R ↔ JS). Para ver la web: `npm run servir`, o `npm run empaquetar` y abrir `dist/mapafiscal.html`.

## Motor R de referencia

```bash
# en Windows, Rscript es "/c/Program Files/R/R-4.3.3/bin/Rscript.exe"
Rscript tests/testthat.R                     # tests del motor (todo en verde)
Rscript tests/smoke.R                        # salida legible de unos cuantos hogares
Rscript tools/exportar_params.R              # YAML -> web/datos/params.json
Rscript tools/exportar_params.R --comprobar  # lo que hace la CI
Rscript tools/montar_validador.R             # params + casos + tools/validar_js.html
node tools/validar_js_node.js                # mismo validador sin navegador
Rscript tools/generar_mapa.R                 # data/geo -> web/datos/mapa_es.json
Rscript tools/sincronizar_supabase.R         # params.json -> supabase/seed/ (catálogo)
Rscript tools/generar_datos_seo.R            # motor -> web/datos/seo_*.json (territorios, comparativas, deducciones, guías)
node tools/generar_paginas_seo.mjs           # esos JSON -> web/irpf/* (y */deducciones/), web/comparar-sueldo/*, web/guias/*, sitemap.xml
node tools/generar_paginas_seo.mjs --comprobar  # lo que hace la CI: falla si alguna página está desfasada
node tools/generar_validacion.mjs            # web/validacion/ («Cómo comprobamos los cálculos»); «Publicar web» la regenera sola
node tools/generar_validacion.mjs --comprobar   # CI: casos R ↔ JS y ejemplos oficiales citados de docs/03
node tools/generar_noticias.mjs               # web/noticias/fuente/*.json -> El Diario Fiscal (/noticias/, RSS)
node tools/generar_noticias.mjs --comprobar   # lo que hace la CI
node tools/indexnow.mjs --desde <commit> --seco  # qué URLs avisaría a Bing (lo lanza solo «Publicar web»)
```

Los ejemplos oficiales de `web/validacion/` (lista `EJEMPLOS` de `tools/generar_validacion.mjs`)
citan frases de `docs/03_casos_validacion.md`: si cambias ese texto, actualiza las `anclas`.

Si cambias una regla en R: (1) haz el mismo cambio en `web/js/irpfsim.js`, (2) añade el
caso a `tools/validar_js.R`, (3) `Rscript tools/montar_validador.R` y abre
`tools/validar_js.html`: tiene que decir "VALIDADOR OK". (4) Si el cambio toca `params/`,
las escalas, los mínimos o las deducciones autonómicas (afecta a las páginas SEO), regenera
también `Rscript tools/generar_datos_seo.R` y `node tools/generar_paginas_seo.mjs`: la CI
falla (`--comprobar` de los dos generadores) si los JSON o las páginas de `web/irpf/`,
`web/comparar-sueldo/` y `web/guias/` no coinciden. Las páginas de deducciones solo publican lo
`confirmado` con fuente primaria y con todos sus supuestos confirmados; las fechas de campaña de
la guía del calendario están en `params/calendario_renta.yaml`.
`web/datos/seo_fechas.json` guarda el hash del contenido y la fecha de cambio de cada página SEO
(y de `web/index.html`): da el `lastmod` del sitemap y el «Contenido actualizado» del pie. Lo
reescribe `node tools/generar_paginas_seo.mjs`; si cambias `web/index.html`, regenéralo también.

## Estructura

- `R/00..14_*.R` — motor (cargar con `source("R/cargar.R"); irpfsim_cargar(".")`).
- `params/<ejercicio>/*.yaml` — normativa, fuente única de los parámetros.
- `tests/` — tests R (testthat). `test/` — tests Node de la web y del motor JS.
- `tools/` — generadores (`*.R`), validador R ↔ JS, empaquetador y servidor de la web (`*.mjs`).
- `docs/` — diseño (`00`), cobertura (`02`), casos de validación paso a paso (`03`),
  arquitectura web (`04`) y registros de sesión.
- `supabase/` — migraciones SQL, Edge Functions (Stripe) y semilla del catálogo. Proyecto
  `mapafiscal` (ref `pqiqrcvuztxrwrwizppj`). Todo acceso a datos pasa por RLS; ninguna
  clave secreta va al repo.
- `inst/plumber/plumb.R` — API REST. `inst/shiny/app.R` — dashboard de reformas.

## Reglas del motor de deducciones

- En tributación individual de una pareja cada declarante se liquida en su ámbito: sus
  gastos y requisitos personales solo cuentan en su declaración; las deducciones
  familiares se reparten por defecto (`prorratea_progenitores: false` para excepciones).
- Reducción lineal por base: `taper_individual` / `taper_conjunta`. Variantes
  excluyentes: `grupo` (se aplica la mayor). Municipio: `municipio_hab_max/min`,
  `requiere_zona_despoblada`, `incremento_municipio`.

## Reglas al añadir normativa

0. **SOLO FUENTES OFICIALES. Regla absoluta del dueño, sin excepciones.** Valen: BOE, BOB,
   BOG, BOTHA, BON, boletines autonómicos (BOCM, BOJA, DOGC, DOGV…), la AEAT (Manual
   Práctico de Renta, sede) y las webs oficiales de las Haciendas forales y de los gobiernos.
   NO valen, ni siquiera como «contraste»: despachos (Cuatrecasas, Garrigues…), editoriales
   jurídicas (Iberley, Wolters…), blogs, prensa, otras calculadoras ni webs privadas
   (guiafiscal.es…). Si un valor no se puede verificar con fuente oficial: `estado: pendiente`,
   nunca inventado ni sacado de una fuente no oficial.
1. Fuente primaria siempre (BOE / BOB / BOG / BOTHA / BON / boletín autonómico) o el
   Manual Práctico de Renta de la AEAT. Cítala en el YAML.
2. Si no puedes verificar un valor, `estado: pendiente` o `provisional` — no lo inventes.
3. Cada regla nueva → un test en `tests/testthat/` con el cálculo a mano en
   `docs/03_casos_validacion.md`, y un caso en `tools/validar_js.R`.
4. El motor no lleva cifras hardcodeadas: todo sale de `params/`.

## Commits

Terminar los mensajes de commit con la línea `Co-Authored-By:` de Claude.

## Indexación, noticias y publicación (decisiones del dueño, diciembre de 2026)

- **Páginas nuevas: con `noindex, follow` y fuera del sitemap** salvo orden expresa del dueño.
  Indexables hoy: lo que hay en `web/sitemap.xml` (sueldo neto: las rutas de
  `tools/seo_demanda.json`; ca/gl: solo las traducciones de páginas indexables en castellano).
  Situación familiar, sueldos de 51.000 € en adelante y el resto de sueldo × territorio siguen
  con `noindex`. Abrir por tandas y medir; nunca miles de golpe (AdSense rechazó el sitio por
  «contenido de poco valor»).
- **Noticias (El Diario Fiscal):** un JSON por noticia en `web/noticias/fuente/` (esquema en su
  `LEEME.md`). `"estado": "borrador"` no se publica. Campos SEO/GEO: `titulo_seo`, `descripcion`,
  `respuesta_corta` (solo en JSON-LD, no visible), `imagen`, `faq`, `fuente_url`, bloques `tabla`
  y `widget`. La entradilla plantea, no resuelve (nada de spoilers). Indexables y en el sitemap.
  El RSS existe pero no se enlaza a la vista de la gente. La cinta de TradingView se queda.
- **IndexNow:** «Publicar web» avisa a Bing de las URLs del sitemap nuevas o con `lastmod`
  cambiado (clave en `web/<clave>.txt`). Nunca se avisan páginas `noindex`.
- **Analítica:** GoatCounter (sin cookies), GA4 y Microsoft Clarity con consentimiento denegado
  por defecto; Clarity se enciende con `clarity` en `web/config.js` y enmascara la calculadora.
- **Afiliados:** encendidos solo con ofertas reales verificadas (hoy, Quipu); las de ejemplo
  siguen apagadas.
- **Vídeo (YouTube):** el kit de vídeo (Three.js + ElevenLabs + ffmpeg) no está en el repo. Cifras
  solo del motor y con nota de supuestos; fuentes del BOE en la descripción. Los Shorts de una
  serie se publican el mismo día, en orden y encadenados.
- **Fusiones:** con varias PRs que tocan ficheros generados, integrar `origin/main`, quedarse con
  los generados de main en los conflictos y regenerar todo una vez; los conflictos de código
  (motor, formulario, `tools/validar_js.R`) se resuelven a mano conservando lo de ambas.

## ¿Por qué Mapafiscal y no una IA? (criterio del dueño para todo lo nuevo)

Antes de construir algo, pregúntate qué da Mapafiscal que un asistente de IA no da. Prioriza:
- **Cálculo exacto, no estimación:** el motor da la cifra al céntimo con la normativa de cada uno
  de los 19 territorios; una IA aproxima y se equivoca con deducciones autonómicas y forales.
- **Tu caso, no el caso medio:** calculadoras con tus datos (hijos, municipio, pagadores…) y
  comparativas «y si…» (mudarte, aportar, cambiar de pagas) que una respuesta de chat no hace bien.
- **Fuente verificable:** cada cifra con su norma y enlace al BOE o boletín; «Cómo comprobamos
  los cálculos». Es lo que permite fiarse, y lo que hace que las IA nos citen (GEO).
- **Al día y con fecha:** cambios normativos y campaña de renta antes que los modelos.
- **Herramienta, no texto:** si una página solo explica lo que cualquier IA explica, no aporta;
  que lleve cálculo, tabla generada por el motor o comparativa propia.
Contenido puramente explicativo sin cálculo ni dato propio: no es prioridad.
