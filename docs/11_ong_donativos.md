# Sección «Donar y desgravar»: arquitectura

Estado: **diseño**. Todavía no se publica ninguna página. Este documento fija la estructura
para construirla por partes.

## Objetivo

Una sección donde cualquiera pueda:

1. elegir una ONG por causa (infancia, salud, alimentación, medio ambiente, animales,
   cooperación…);
2. ver cuánto le desgrava donar, con el motor de Mapafiscal y según su comunidad;
3. donar con un clic, en la web de la propia entidad.

Ingresos: colaboraciones con las ONG (pago por socio o donante captado, ficha destacada,
patrocinio de campaña). **Toda colaboración se marca como tal en la página.** Además, la
comisión la paga la ONG de su presupuesto de captación y **nunca sale del donativo**, para que
la deducción del donante siga cubriendo el 100 % de lo que dona.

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

**Punto abierto, lo decide Alex.** Que una entidad *haya optado* por el régimen fiscal
especial de la Ley 49/2002 se comunica a la AEAT (censo) y no hay una lista pública oficial.
Hay dos opciones:

1. publicar con el estado «forma jurídica verificada en registro oficial», más el aviso
   «pide el certificado: sin certificado no desgrava»;
2. exigir además un documento oficial de la entidad (resolución de utilidad pública o
   certificado de la AEAT que ella nos facilite).

Mientras no se decida, el validador solo publica entidades con `estado: verificada`, y para
llegar a ese estado hace falta un enlace a un registro oficial.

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
  "url_donar": "https://…",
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

## Calendario

- Noviembre: entidades verificadas y páginas publicadas (temporada de donativos).
- Diciembre: short de Navidad enlazando a `/donar-y-desgravar/` y el recordatorio del 31.
- Contactar con los departamentos de captación de las ONG grandes cuando la sección tenga
  tráfico.

## Por hacer

1. Decidir el punto abierto de fuentes (arriba).
2. Cargar las entidades más conocidas por causa, verificadas en registro oficial.
3. `tools/generar_paginas_ong.mjs`, las páginas y los tests de las páginas.
4. Enlace desde `/cuanto-me-devuelve/donativo/` y desde la calculadora principal.
