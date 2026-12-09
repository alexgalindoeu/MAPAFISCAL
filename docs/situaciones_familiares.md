# Situaciones familiares de las páginas «sueldo neto × situación × territorio»

Familia de páginas `/sueldo-neto/<bruto>/<territorio>/<situacion>/`, **todas con
`<meta name="robots" content="noindex, follow">` y fuera de `sitemap.xml`** (y, por tanto,
de `llms.txt`). Las genera `tools/seo_sueldo_situacion.mjs` a partir de
`web/datos/seo_sueldo_situacion.json`, que escribe `tools/generar_datos_seo.R` con el motor
(`liquidar()` del motor R, sección «5 bis»). Ninguna cifra normativa está en el código: los
mínimos, la reducción por tributación conjunta y las deducciones salen de `params/` con su
norma y su estado.

## Cómo se eligieron las situaciones (INE)

- **Fuente**: INE, *Encuesta de Presupuestos Familiares* (EPF), tabla 73838
  «Distribución según tipo de hogar» (porcentaje de hogares y de personas por tipo de hogar,
  total nacional, año 2025; última modificación de la tabla: 25-06-2026).
  - INEbase: <https://www.ine.es/jaxiT3/Tabla.htm?t=73838>
  - API: <https://servicios.ine.es/wstempus/js/ES/DATOS_TABLA/73838?nult=1>
  - Consultada el **09-12-2026**.
- Se buscó antes la Encuesta Continua de Hogares (ECH): su operación no está en el catálogo
  de la API `servicios.ine.es/wstempus` (`OPERACIONES_DISPONIBLES`), así que se usó la EPF,
  que publica la misma tipología de hogares con el desglose «pareja con 1, 2, 3 o más hijos»,
  «un adulto con hijos» y «persona sola de 65 o más años».
- Las cifras del INE **solo sirven para elegir y ordenar** las situaciones. No se citan en
  las páginas.

| Tipo de hogar (INE, EPF 2025) | % de hogares | % de personas | Situación de la página |
|---|---:|---:|---|
| Pareja sin hijos | 21,63 | 17,33 | `pareja-un-sueldo` |
| Persona sola con menos de 65 años | 16,49 | 6,61 | (es el caso base de `/sueldo-neto/<bruto>/<territorio>/`) |
| Pareja con 1 hijo | 15,73 | 18,92 | `pareja-con-1-hijo` |
| Pareja con 2 hijos | 13,26 | 21,25 | `pareja-con-2-hijos` |
| Persona sola de 65 o más años | 11,80 | 4,73 | `mayor-65` |
| Un adulto con hijos | 9,55 | 9,51 | `monoparental` |
| Pareja con 3 o más hijos | 5,72 | 12,21 | (pendiente, ver abajo) |
| Otro tipo de hogar | 5,82 | 9,44 | (no se modela) |

Las cinco situaciones son los tipos de hogar con más peso que esta tanda calcula, más allá de la persona sola
menor de 65 años (que ya es la página base). Orden de las
páginas: el de la tabla (por frecuencia de hogares). «Otro tipo de hogar» es heterogéneo y no tiene un caso
típico.

## Supuestos de cada situación

Comunes: ejercicio 2026, contrato indefinido, un solo sueldo (el de la página) y ninguna otra
renta; el cónyuge, si lo hay, no tiene rentas. El neto es el que queda tras la declaración
(bruto − Seguridad Social − IRPF del año), no la retención de la nómina. Los hijos tienen 6, 9
y 12 años (el 1.º, el 2.º y el 3.º): menores de 25, sin rentas, sin discapacidad, a cargo del
declarante, y sin el incremento por menores de 3 años. El
motor elige la declaración individual o la conjunta, la que dé menos IRPF.

| Slug | Hogar INE | Declarante | Cónyuge | Hijos | Tributación |
|---|---|---|---|---|---|
| `pareja-un-sueldo` | Pareja sin hijos | 40 años | sin rentas, 40 | — | la mejor de individual y conjunta (biparental) |
| `pareja-con-1-hijo` | Pareja con 1 hijo | 40 años | sin rentas | 6 | ídem |
| `pareja-con-2-hijos` | Pareja con 2 hijos | 40 años | sin rentas | 6 y 9 | ídem |
| `monoparental` | Un adulto con hijos | 40 años | — | 6 | la mejor de individual y conjunta monoparental |
| `mayor-65` | Persona sola de 65 o más años | 66 años | — | — | individual |

La comparación de cada página es con la persona sola de 40 años sin hijos del mismo sueldo y
territorio (los mismos datos de `web/datos/seo_sueldo_neto.json`).

## Subconjunto de esta primera tanda

- Sueldos (14): 18.000, 20.000, 22.000, 24.000, 25.000, 28.000, 30.000, 32.000, 35.000,
  36.000, 40.000, 45.000, 50.000 y 60.000 €. Son importes ya presentes en
  `IMPORTES_TERRITORIO` (los que tienen página por territorio), con los más buscados de
  `tools/seo_demanda.json` entre ellos.
- 19 territorios fiscales × 5 situaciones: **1.330 páginas**.
- **Pareja con 3 o más hijos, aplazada**: con 3 hijos la calculadora web (`conjunta.js`) supone familia
  numerosa general y, en declaración individual con rentas bajas, el resultado de nivel superior de R
  (solo el declarante) y el de JS (suma de los dos cónyuges) reparten la deducción de forma distinta
  (Canarias, 18.000 €: R −600 €, JS −1.200 € de IRPF). No es un fallo de cálculo, sino de alcance;
  se incluirá cuando se unifique.
- Para ampliar: añadir importes a `IMPORTES_SITUACION` (deben estar en `IMPORTES_TERRITORIO`)
  o situaciones a `SITUACIONES` en `tools/generar_datos_seo.R`, y regenerar.

## Qué enlaza a qué

- La página de sueldo × territorio (`/sueldo-neto/<bruto>/<territorio>/`) enlaza sus cinco
  situaciones cuando el importe está en la tanda.
- Cada página de situación enlaza: la página base, las otras cuatro situaciones del mismo
  sueldo y territorio, la misma situación con los sueldos vecinos y en los otros 18
  territorios.
