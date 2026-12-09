# Enlaces de afiliado

Sistema de enlaces de afiliado de Mapafiscal. Está **apagado**: `afiliados: false` en
`web/config.js` y todas las ofertas de `web/datos/afiliados.json` con `activo: false` y
`url` de `example.com`. Este documento explica cómo funciona y cómo darse de alta en
programas reales cuando toque.

## Cómo funciona

- `web/js/afiliados.js` lee `web/datos/afiliados.json`, elige las ofertas que encajan con la
  zona y el cálculo, y pinta un bloque «Publicidad · enlaces de afiliado» con enlaces
  `rel="sponsored noopener"`.
- La cabecera del propio fichero lista las reglas; en resumen:
  - un bloque por página, siempre debajo del contenido (dos ofertas como mucho en la
    calculadora y en vivienda, una en el resto), y una sola oferta por categoría;
  - nada para quien tiene plan de pago;
  - sin scripts ni píxeles de las redes de afiliación: solo enlaces normales;
  - los datos del cálculo no salen del navegador: ni en la URL ni en la analítica, que solo
    recibe `afiliado_visto/<id>/<zona>` y `afiliado_clic/<id>/<zona>`;
  - nunca en donativos ni ONG.
- Si no hay ofertas activas o ninguna encaja, no se pinta nada.

### Zonas

| Zona | Dónde sale |
|---|---|
| `calculadora` | Bajo el desglose de la calculadora (usa el perfil del último cálculo) |
| `sueldo-neto`, `comparar-sueldo` | Páginas `/sueldo-neto/` y `/comparar-sueldo/` |
| `planes-pensiones` | `/irpf/<territorio>/planes-pensiones/` |
| `rescate` | `/rescate-plan-pensiones/` |
| `vivienda` | `/vivienda/` |
| `autonomos` | `/autonomos/` y sus páginas por territorio |

Las zonas de páginas fijas se asignan en `tools/seo_comun.mjs` (`ZONAS_AFILIADOS`); la lista
cerrada de la analítica está en `web/js/analitica.js` (regex `AFILIADO`).

### Categorías

`gestoria`, `plan_pensiones`, `cuenta_nomina`, `broker_hipotecario`,
`facturacion_autonomos`, `asesoria_autonomos`, `cuenta_remunerada`, `seguro_vida`.

### Reglas de cada oferta (`reglas`, todas opcionales)

| Regla | Qué hace |
|---|---|
| `regimen` | `comun`, `foral_pais_vasco`, `foral_navarra` |
| `marginal_min` | Tipo marginal mínimo |
| `neto_mensual_min` / `_max` | Neto al mes en 12 pagas |
| `con_nomina` | Hay rendimientos del trabajo |
| `con_actividad` | Hay rendimientos de actividad económica (autónomos) |
| `con_capital` | Hay intereses o dividendos (capital mobiliario) |
| `ahorro_plan_min` | Ahorro mínimo en el IRPF aportando `aportacion_plan` € más (calculado con el motor) |
| `mes_min` / `mes_max` | Meses del año (1-12) en que sale; p. ej. 10-12 para el cierre del año |

En las páginas fijas, una regla que pide un dato que la página no tiene no filtra (salvo el
régimen del territorio y el mes, que sí se conocen). Los textos admiten `{ahorro}` y
`{aportacion}`; si falta la cifra se usa `texto_general`.

Ofertas de ejemplo (apagadas): plan de pensiones y su variante de cierre de año, gestoría,
cuenta nómina, bróker hipotecario, facturación y asesoría para autónomos, cuenta remunerada y
seguro de vida.

## Dar de alta una oferta real, paso a paso

1. Elegir el programa (tabla de abajo), leer **sus condiciones** (qué está permitido
   promocionar, si exige textos legales, si prohíbe ciertos usos) y solicitar el alta con la
   web `https://mapafiscal.es`. No se pega ningún enlace hasta que la entidad o la red
   apruebe la solicitud.
2. Copiar el enlace de afiliado que dé la red o la entidad. Debe ser `https` y sin usuario ni
   contraseña. No añadir nunca parámetros con datos del cálculo (importes, territorio, edad…).
   Si la red permite un identificador de subcampaña, que sea solo el id de la oferta.
3. En `web/datos/afiliados.json`, en una oferta de ejemplo (o copiándola con otro `id`
   en minúsculas, cifras y guiones, que no sea solo números):
   - `url`: el enlace real; `anunciante`, `titulo`, `texto`, `boton`;
   - `aviso`: el texto legal que exija la entidad (riesgos, comisiones, registro en el Banco de
     España o la DGSFP…);
   - `reglas` y `zonas` según el producto;
   - `activo: true`.
   Los textos deben ser neutros: sin prometer rentabilidades, ahorros ni resultados.
4. La primera vez, `afiliados: true` en `web/config.js`. Los textos legales (aviso legal,
   privacidad, cookies, «Sobre») se adaptan solos con ese interruptor.
5. `npm test`, `node tools/generar_paginas_seo.mjs` (dos veces) y
   `node tools/generar_paginas_seo.mjs --comprobar`, `npm run empaquetar`. El HTML de
   `dist/` (modo demo) nunca lleva afiliados.
6. Abrir PR. Comprobar en el navegador que el bloque sale con la etiqueta, que el enlace no
   lleva datos y que con una cuenta con plan de pago no aparece.
7. Anotar en la tabla de abajo el estado del alta, y revisar las condiciones del programa de
   vez en cuando: pueden cambiar.

Nada de esto cambia con las comisiones: el cálculo y la información de la web no dependen de
ningún anunciante.

## Programas candidatos en España

Investigación por búsqueda web (diciembre de 2026). **«Verificado»** = la página oficial del
programa salió en los resultados con ese contenido; **«sin verificar»** = no se pudo abrir la
página oficial o solo hay referencias de terceros. En ningún caso hay alta hecha. Comisiones
y condiciones: confirmar siempre en la página oficial.

| Categoría | Programa | Red | Página oficial | Estado |
|---|---|---|---|---|
| Facturación autónomos | Quipu (programa de afiliados; 30 % de la suscripción, 12 meses en mensual) | Propia, panel propio | https://getquipu.com/es/referral y https://getquipu.com/es/terminos-afiliados | **Alta hecha** (diciembre de 2026): enlace `https://getquipu.com/?via=mapafiscal`, oferta `quipu-facturacion-autonomos` encendida |
| Facturación autónomos | Billin (TeamSystem Facturas Billin; comisión «hasta 72 €» por referido) | Propia, según su página | https://www.billin.net/?p=45089 | Sin verificar (la página no se pudo abrir) |
| Facturación autónomos | Holded (Solution Partners con comisiones recurrentes; referidos de usuarios) | Gestión propia/Kiflo | https://www.holded.com/es/solution-partners y https://help.holded.com/en/articles/13435604-refer-holded-and-earn-cash | Sin verificar (pensado para consultoras; comisión no visible) |
| Asesoría / gestoría | Sin candidato identificado | | | Buscar programas de asesorías online para autónomos y confirmar |
| Cuenta remunerada | Trade Republic («Invita a un amigo», no es afiliación) | Sin red | https://traderepublic.com/es-es | Sin verificar; es un programa de referidos de clientes, comprobar si permite uso comercial |
| Cuenta remunerada | MyInvestor | Sin determinar | https://myinvestor.es | Sin verificar si tiene programa de afiliados |
| Depósitos | Raisin | Sin determinar | https://www.raisin.es | Sin verificar |
| Plan de pensiones / PPA | Indexa Capital | Sin determinar | https://indexacapital.com | Sin verificar |
| Hipoteca | hipotecas.me (comisión por hipoteca formalizada) | Propia | https://www.hipotecas.me/afiliados | Sin verificar (la página no se pudo abrir) |
| Hipoteca | h2b Hipotecas (20 € por lead validado; 200 € por firma; cookie 30 días) | Sin determinar (la búsqueda devolvió dos perfiles de Awin, sin saber si son este anunciante) | https://ui.awin.com/merchant-profile/23556 y `/125672` | Sin verificar (Awin no se pudo abrir; no se sabe si son h2b) |
| Seguros / comparador | Rastreator (programa de afiliación) | Propia | Política: https://www.rastreator.com/wp-content/uploads/politica-de-privacidad-rastreator-programa-afiliados.pdf | Sin verificar; contacto indicado en el PDF, comisiones no vistas |
| Seguros de vida | Sin candidato identificado | | | Buscar aseguradoras o corredurías con programa y comprobar que sean mediadores inscritos en la DGSFP |

Notas:

- Las redes de afiliación habituales en España son Awin, Tradedoubler, Effiliation y
  Financeads; hay que comprobar en cada una qué anunciantes de estas categorías participan
  antes de darse de alta (sin verificar).
- Los productos financieros (planes de pensiones, seguros, hipotecas, depósitos) tienen
  condiciones publicitarias estrictas: pedir a la entidad el aviso legal obligatorio y
  ponerlo en `aviso`.
- Los programas de «invita a un amigo» de clientes suelen prohibir el uso comercial; no
  usarlos como afiliación sin permiso escrito.
