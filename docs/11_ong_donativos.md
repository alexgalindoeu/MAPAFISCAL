# Sección «Donar y desgravar»: arquitectura

Estado: **diseño**. Todavía no se publica ninguna página. Este documento fija la estructura
para construirla por partes.

## Objetivo

Una sección donde cualquiera pueda:

1. elegir una ONG por causa (infancia, salud, alimentación, medio ambiente, animales,
   cooperación…);
2. ver cuánto le desgrava donar, con el motor de Mapafiscal y según su comunidad;
3. donar con un clic, en la web de la propia entidad.

Ingresos: la sección es ante todo un **servicio gratuito** (coherente con la web gratuita) y
un imán de búsquedas en diciembre y en la campaña de la renta. Ver «¿Se puede ganar dinero?»
más abajo: no hay programas de afiliación de ONG en España y el pago por donante captado
choca con los códigos del sector, así que el modelo es **patrocinio fijo y etiquetado**, nunca
una comisión sobre lo donado. **Toda colaboración se marca como tal en la página** y nunca
sale del donativo.

## Qué dice la norma (lo que la calculadora ya hace)

- Deducción estatal por donativos a entidades acogidas a la **Ley 49/2002** (art. 68.3 LIRPF y
  art. 19 Ley 49/2002, redacción del RDL 6/2023):
  - 80 % de los primeros 250 €;
  - 40 % del resto, o 45 % si en los dos años anteriores se donó a la misma entidad un importe
    igual o mayor;
  - límite del 10 % de la base liquidable.
- Parámetros en `params/<año>/estatal.yaml` (`deduccion_donativos`, estado `confirmado`).
- Deducciones autonómicas por donativos: ya están en `params/<año>/autonomico.yaml` (por
  ejemplo, las que llevan `con_donativos_estatales`).
- El donativo cuenta en la renta del año en que se hace (fecha límite: 31 de diciembre) y
  la entidad debe emitir el certificado (art. 24 Ley 49/2002), con el NIF del donante.

## Regla de fuentes: qué ONG pueden salir

Se aplica la regla absoluta del proyecto: **solo fuentes oficiales.** Cada entidad lleva:

| Campo | Fuente admitida |
|---|---|
| Forma jurídica y número de registro | Registro oficial: asociaciones de utilidad pública (Ministerio del Interior), registro de fundaciones estatal o autonómico, registro de ONGD de la AECID |
| Que puede acogerse a la Ley 49/2002 | Art. 2 Ley 49/2002: fundaciones, asociaciones declaradas de utilidad pública, ONGD con esa forma, etc. |
| Enlace para donar | Web de la propia entidad (solo como enlace, nunca como prueba) |

**Decidido (08-12-2026): opción 1.** Que una entidad *haya optado* por el régimen fiscal
especial de la Ley 49/2002 se comunica a la AEAT (censo) y no hay una lista pública oficial.
Se publica con «forma jurídica verificada en registro oficial» (el BOE vale: órdenes de
declaración de utilidad pública o de clasificación de fundaciones) y el aviso fijo «pide el
certificado de donativos: sin certificado no desgrava» (art. 24 Ley 49/2002). Si la entidad
dice en su web que está acogida a la Ley 49/2002, se guarda en `ley49_en_su_web` como dato de
la propia entidad, nunca como prueba. Exigir un documento de la AEAT (opción 2) dejaría la
sección vacía.

El validador solo publica entidades con `estado: verificada`, y para llegar a ese estado
hace falta un enlace a un registro oficial **y** un enlace directo para donar.

**Cómo se verifica:** los buscadores de Interior, del Registro de Fundaciones y de la AECID
son dinámicos y bloquean a los robots, así que la vía práctica es el BOE en texto
(`boe.es/diario_boe/txt.php?id=…`): la orden que declara la utilidad pública o clasifica la
fundación, con su número de registro. Lo que no salga ahí se verifica a mano en el buscador
oficial y se guarda la URL de la ficha.

## Datos

`data/ong/entidades.json`: lista de entidades (vacía de momento). Validación en `tools/ong.mjs`,
con tests en `test/ong.test.mjs`. Campos:

```json
{
  "id": "slug-unico",
  "nombre": "Nombre legal",
  "nombre_corto": "Nombre comercial",
  "causa": "infancia | salud | alimentacion | medio-ambiente | animales | cooperacion | discapacidad | mayores | otras",
  "forma": "fundacion | asociacion-utilidad-publica | ongd | otra-ley-49",
  "ambito": "estatal | ES-xx",
  "registro": { "nombre": "…", "numero": "…", "url": "https://<dominio oficial>/…" },
  "url_donar": "https://… (formulario de donación puntual)",
  "url_socio": "https://… (opcional)",
  "ley49_en_su_web": "https://… (opcional; dato de la entidad, no prueba)",
  "estado": "verificada | pendiente",
  "verificado_el": "AAAA-MM-DD",
  "colaboracion": { "tipo": "ninguna | captacion | destacado | patrocinio", "desde": "AAAA-MM-DD" }
}
```

- `registro.url` tiene que estar en un dominio oficial (`DOMINIOS_OFICIALES` en `tools/ong.mjs`).
- `colaboracion.tipo` distinto de `ninguna` obliga a pintar la etiqueta «Colaboración» o
  «Destacado» (art. 20 de la Ley 34/2002, comunicaciones comerciales identificables).
- Orden en la página: las colaboraciones nunca se mezclan sin etiqueta con el resto; el
  listado general va por orden alfabético.

## Páginas (cuando haya entidades verificadas)

| Ruta | Contenido |
|---|---|
| `/donar-y-desgravar/` | Calculadora (importe, comunidad y sueldo → cuánto desgrava y cuánto pones de verdad), causas y preguntas frecuentes (certificado, 31 de diciembre, 45 % recurrente) |
| `/donar-y-desgravar/<causa>/` | Entidades de esa causa, con ficha, registro oficial y botón «Donar» |

- Las genera un nuevo `tools/generar_paginas_ong.mjs`, siguiendo el patrón de los demás
  generadores SEO: `--comprobar` en CI y `lastmod` desde `web/datos/seo_fechas.json`.
- Calculadora: reutiliza `web/js/irpfsim.js` (campo `donativos`, y `donativosRecurrentes`
  para el 45 %), sin cifras escritas a mano.
- Enlaces de salida a las ONG con `rel="sponsored"` si hay colaboración y `rel="nofollow"`
  en el resto.
- Entran en el sitemap solo cuando haya un mínimo de entidades verificadas por causa (para no
  publicar páginas finas; ver `docs/seo_paginas_finas.md`).

## Enlaces directos

- `url_donar` apunta al **formulario de donación puntual** (la página donde se pone el
  importe), no a la portada; `url_socio`, al de hacerse socio, si existe. Obligatorio
  `url_donar` para publicar.
- `enlaceDonar(e, "donar" | "socio")` en `tools/ong.mjs` añade
  `utm_source=mapafiscal&utm_medium=referral&utm_campaign=donar-y-desgravar&utm_content=<tipo>`
  sin tocar los parámetros que ya lleve la URL. Así cada ONG ve en su analítica cuántos
  donantes le mandamos: es el dato con el que se negocia un patrocinio.
- `relEnlace(e)`: `nofollow noopener` sin colaboración y `sponsored noopener` con ella.
- Medición propia: evento `ong_clic/<id>/<tipo>` en `web/js/analitica.js`, con lista cerrada
  como los de afiliados (sin importes ni datos personales).
- Los enlaces se revisan cada temporada: las ONG cambian sus rutas (Greenpeace movió la suya
  a `es.greenpeace.org`).

## Infografía

- En la guía `/guias/deduccion-donativos/` ya hay una infografía «Donas 250 €, te cuesta
  50 €»: una barra por importe (100, 250, 500 y 1.000 €) con lo que devuelve Hacienda y lo que
  pones tú, generada desde `params` (`infografiaDonativos` en `tools/seo_guias.mjs`). Es HTML y
  CSS, no imagen, para que el texto no encoja en el móvil y lo lean los buscadores.
- La misma pieza encabeza `/donar-y-desgravar/`, y la versión en imagen (1080 × 1350) sirve
  para redes y para el short de Navidad.

## ¿Se puede ganar dinero? (investigado el 08-12-2026)

- **Afiliación de ONG:** no se ha encontrado ningún programa de afiliación ni de pago por
  donante captado (CPA) de ONG españolas. Las plataformas de software (por ejemplo Donorbox)
  pagan por traer *clientes de su software*, no donantes.
- **Códigos del sector:** el código ético de la AFP (asociación internacional de
  fundraisers) prohíbe cobrar comisiones calculadas sobre lo recaudado. El código de la
  Asociación Española de Fundraising y el de la Coordinadora de ONGD están en PDF y **no se
  han podido leer todavía**: por verificar antes de proponer nada a una ONG.
- **Fiscalidad:** la deducción del donante no depende de lo que la ONG pague a terceros: la
  certifica la entidad (art. 24 Ley 49/2002). El riesgo estaría en que el donante recibiera
  algo a cambio (art. 17.2: contraprestación simbólica de hasta el 15 % y 25.000 €), y aquí no
  recibe nada.
- **Publicidad identificable:** cualquier colaboración se etiqueta (art. 20 Ley 34/2002) y el
  enlace va con `rel="sponsored"`.
- **Conclusión:** a corto plazo, ingresos casi nulos. Lo realista es (1) tráfico estacional
  que sube la web entera, también para AdSense cuando se apruebe; (2) a medio plazo, un
  patrocinio fijo y etiquetado («Destacado») con las ONG que más visitas reciban, enseñándoles
  sus cifras de los UTM. Nunca comisión por donativo.

## Calendario

- **Ya (diciembre):** el 31 de diciembre es la fecha límite para que el donativo cuente en la
  renta de 2026. La guía con la infografía sale con esta rama; `/donar-y-desgravar/` en cuanto
  haya al menos 2 entidades verificadas en 3 causas.
- Short de Navidad enlazando a la guía y el recordatorio del 31.
- Enero-marzo: medir clics por entidad; en abril (campaña de la renta), contactar con las ONG
  que más tráfico hayan recibido.

## Estado de las entidades (08-12-2026)

- **Verificadas con el BOE:** ANAA (Orden INT/1448/2016, reg. Madrid 27976) y Greenpeace
  España (Orden INT/1627/2014, Registro Nacional 54070).
- **Pendientes** (enlaces directos ya cargados, falta la prueba oficial y confirmar la forma
  jurídica): UNICEF España, Save the Children, Médicos Sin Fronteras, Contra el Cáncer, Bancos
  de Alimentos, Cáritas, WWF, Oxfam Intermón, Ayuda en Acción, Fundación Vicente Ferrer, Cruz
  Roja y Amigos de los Mayores. Faltan discapacidad y una segunda de animales.

## Por hacer

1. Prueba oficial de las pendientes (órdenes del BOE o ficha del buscador oficial).
2. Leer los códigos de la AEF y de la Coordinadora sobre comisiones.
3. `tools/generar_paginas_ong.mjs`, las páginas y sus tests; evento `ong_clic` en
   `analitica.js`.
4. Enlace desde `/cuanto-me-devuelve/donativo/` y desde la calculadora principal.
