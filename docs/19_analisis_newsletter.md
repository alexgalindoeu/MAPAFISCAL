# Análisis de viabilidad: newsletter de Mapafiscal

Estado: **propuesta, sin implementar** (a 10-12-2026). Hoy Mapafiscal no tiene ninguna base
de email: ni formulario, ni lista, ni envíos. Este documento responde a la pregunta del
dueño: ¿es viable y es necesario arrancar una newsletter que explique los impuestos que
vayan saliendo (o las deducciones existentes), con idea de poner anuncios «como los
periódicos» en el futuro?

Numeración: 16 y 17 están ocupados por la especificación de comparativas y de rescate de
plan de pensiones (PR #162); el 18 queda reservado al agente de GEO, por eso este
documento es el 19.

## 1. Viabilidad HOY

**Veredicto: sí es viable, porque casi todo el contenido ya existe en el repositorio y el
coste marginal es bajo. No es viable como negocio por sí mismo todavía — es un activo de
audiencia, no una fuente de ingresos.**

### Qué problema real resuelve

- **La web tiene tráfico estacional de picos.** Las búsquedas de IRPF, sueldo neto y
  deducciones explotan en la campaña de la Renta (abril-junio) y en el cierre de año
  (donativos, planes de pensiones, aviso del 31-12 que ya gestiona `web/config.js`).
  El resto del año caen. Una newsletter es el único mecanismo que convierte un visitante
  de pico en una visita recurrente: quien llegó en abril a calcular su sueldo neto vuelve
  en diciembre si le escribes. El SEO y YouTube traen visitas; la newsletter guarda
  memoria.
- **Activo propio frente a Google.** El proyecto ya depende del posicionamiento para
  casi todo su tráfico, y la sesión de diciembre demuestra la dependencia: páginas nuevas
  con `noindex`, IndexNow pendiente, AdSense rechazado por «contenido de poco valor».
  Una lista de email es el único canal que ningún buscador ni algoritmo puede quitar.
  El dueño lo intuye bien: es el activo que queda cuando Google cambia las reglas.
- **Captación de la audiencia de YouTube.** El pie ya enlaza
  `https://www.youtube.com/@mapafiscales`. YouTube retiene peor que el email: el enlace
  «recibe lo nuevo por correo» en la descripción y en las páginas de guías es la forma
  natural de puente.
- **Contenido casi gratuito, porque el motor ya lo genera.** Esto es lo decisivo frente
  a cualquier otra web: `web/datos/seo_fechas.json` guarda qué páginas cambiaron y
  cuándo; `params/<año>/*.yaml` lleva `norma`/`fuente`/`estado` de cada cambio;
  `params/calendario_renta.yaml` da las fechas de campaña. «Lo nuevo fiscal de tu
  comunidad este mes» es, literalmente, un diff del repositorio redactado. La sesión
  agente ya genera estos datos: montar un borrador de boletín es ~1 hora de trabajo,
  no una semana.

### Qué NO resuelve

- No monetiza ahora. Sin lista (0 suscriptores) no hay patrocinios ni afiliados en email.
- No sustituye al SEO: llega a quienes ya te encontraron una vez.
- Exige constancia: una newsletter que deja de salir quema la lista más rápido que no
  tenerla. Mejor mensual fiable que semanal abandonada.

### Mínimo viable propuesto

| Elemento | Propuesta | Justificación |
|---|---|---|
| Frecuencia | **1 envío al mes**, + 2 avisos de campaña (inicio de la Renta, cierre de año) | Sostenible por una sola persona; las newsletters que sobreviven publican «el mismo día a la misma hora», y mensual es el único ritmo que una sesión al mes garantiza |
| Formato | «Lo nuevo en tu comunidad este mes»: 3-5 puntos con dato del motor, norma y fuente oficial citada, enlace a la página de la deducción o a `/irpf/<territorio>/` | Reutiliza la regla del proyecto (solo fuentes oficiales, `estado` del parámetro); cada punto enlaza a una página programática existente |
| Fuentes | Solo BOE/boletines autonómicos/AEAT, igual que `params/` | Regla absoluta del dueño; la newsletter hereda la credibilidad del motor |
| Alta | Formulario en el pie de todas las páginas + CTA en guías y en la descripción de YouTube | Pie = todas las páginas de pico capturan |
| Contenido extra | Novedades de la web (territorios nuevos, calculadoras) y vídeo nuevo del canal | Cruce de audiencias web ↔ YouTube |

Coste real en tiempo: **~1-2 h/mes** (borrador de sesión agente + revisión del dueño +
envío). La primera semana: 2-3 h de legal y configuración (sección 3).

## 2. Monetización futura, sin humo

**AdSense no existe para email.** No hay «AdSense para newsletters» disponible para
publicadores; lo de Gmail no se compra como slot de display. La analogía «como los
periódicos» es correcta, pero los anuncios del boletín no salen de una red: hay que
conseguirlos a mano. Lo real, en orden de madurez:

1. **Afiliados** — lo primero que llega, porque **el sistema ya está construido**:
   `web/js/afiliados.js` y `web/datos/afiliados.json` definen categorías
   (`gestoria`, `cuenta_nomina`, `plan_pensiones`, `asesoria_autonomos`…) con reglas por
   mes (`mes_min`/`mes_max`: el bloque de cierre de año para planes de pensiones ya está
   pensado). En el email es un bloque estático «Recomendado del mes» al final del envío,
   con `rel="sponsored"` y el aviso legal de la entidad, apagado hasta `afiliados: true`.
   Antes de activarlo en email: leer las condiciones de cada programa (algunas limitan
   promoción por email).
2. **Patrocinio directo** — gestorías, asesorías online, fintech, bancos. Referencias de
   mercado encontradas en la investigación (¡**no son fuentes oficiales**: son webs del
   sector de newsletters, marcar como estimación y verificar antes de fijar precios):
   - Primeros patrocinadores a partir de ~1.000-2.000 suscriptores activos
     ([Ingresium](https://ingresium.com/como-ganar-dinero-con-newsletters-desde-espana/), sin verificar).
   - Nicho finanzas/tecnología en español: 100-300 € por mención en un envío con ~2.000
     suscriptores ([Ingresium](https://ingresium.com/como-ganar-dinero-con-newsletters-desde-espana/));
     rangos 100-600 € por slot estándar y CPM medio ~28 € en newsletters españolas
     ([channelad.io](https://channelad.io/blog/publicidad-newsletters-espana-guia), sin verificar).
   - Con 500 suscriptores el patrocinio no tiene sentido económico (~15 €/envío por CPM):
   **honestidad de este análisis**: hasta ~1.000 suscriptores no negociar con nadie, solo
   afiliados.
3. **Newsletter de pago** — no para Mapafiscal en años: la web compite con contenido
   gratuito y la AEAT publica la suya gratis.

Dato de competencia relevante: la propia **AEAT tiene newsletter y avisos informativos
gratuitos** ([suscripción](https://sede.agenciatributaria.gob.es/Sede/informacion-institucional/suscripcion-newsletter.html)).
Nadie va a suscribirse a Mapafiscal para enterarse «antes»: el valor del boletín es la
**traducción con cálculo propio** («esta deducción nueva te ahorra X € con tu perfil,
calcúlalo aquí»), no la noticia. Hay ejemplos privados que hacen fiscal explicada
([Tu Plan Fiscal](https://tuplanfiscal.com/newsletter-gratuita-fiscalidad/),
[TramitarBien](https://tramitarbien.es/newsletter/)) y de difusión ya mapeadas en
`docs/difusion/medios.md` §10, pero ninguno tiene el motor ni el despliegue
territorial de Mapafiscal: ese es el hueco.

## 3. Plan legal mínimo

El RGPD y la LSSI aplican igual que a cualquier web, y **la web ya tiene la estructura
legal** (`web/legal/privacidad.html`, RGPD y LOPDGDD; `web/legal/cookies.html`; textos
gestionados según `docs/legal/README.md`). Lo que hay que añadir:

| Requisito | Norma | Cómo se cumple |
|---|---|---|
| Consentimiento expreso y específico | art. 21.1 LSSI; arts. 4.11 y 6.1.a RGPD | Casilla propia de «boletín fiscal», **no premarcada**, separada del alta de cuenta. No vale meterla en «acepto la privacidad» |
| Doble opt-in | No obligatorio en España, pero **muy recomendado** (es la prueba de consentimiento que pide la AEPD en sus resoluciones) | Correo de confirmación con enlace; no se envía nada hasta confirmar. Guardar fecha, IP y texto del consentimiento |
| Baja en un clic, gratis y fácil | art. 21.1 LSSI (interpretación AEPD) | Enlace de baja visible en cada envío + cabecera `List-Unsubscribe` (la exigen también Gmail y Yahoo desde 2024 para remitentes con volumen) |
| Identificación del remitente y carácter del mensaje | art. 21.3 LSSI | Cada envío dice «Mapafiscal» y, si lleva patrocinio o afiliado, se marca «Publicidad» — igual que la etiqueta del bloque web |
| Información previa y sección en privacidad | art. 13 RGPD | Nueva sección en `web/legal/privacidad.html`: finalidad (boletín), base (consentimiento), responsable («Mapafiscal», sin datos personales de Alex — regla absoluta del repo), conservación (hasta baja), proveedor de email como encargado (art. 28) |
| Registro de actividades de tratamiento | art. 30 RGPD | Añadir «lista de correo» al registro que Alex tenga fuera del repo (o crearlo si no existe): finalidad, categorías, plazos |
| Derechos ARSOPL | arts. 15-22 RGPD | Ya cubiertos por la política; el proveedor de email gestiona la baja automática |
| Sin datos personales del titular | Regla del repo (incidente PR #46/#55) | Remitente «Mapafiscal» desde `@mapafiscal.es`, contacto `contacto@mapafiscal.es`. Configurar SPF/DKIM/DMARC del dominio para entregabilidad |

Multas por si acaso: infracciones leves de la LSSI hasta 30.000 € y graves de
30.001-150.000 € (art. 38.2 LSSI); el caso típico sancionado por la AEPD es enviar sin
consentimiento o sin baja funcional. Con doble opt-in + baja en un clic, el riesgo baja a
prácticamente cero.

**Guardia del consentimiento**: el proveedor (ver §4) guarda fecha y origen del alta;
exportación mensual o trimestral a un fichero fuera del proveedor (el plan B de
`web/config.js` demuestra que el dueño valora la portabilidad). Nunca comprar ni alquilar
listas — ahí es donde salen las multas, no en una lista propia con opt-in.

## 4. Plataforma

| Plataforma | Gratis | Coste al crecer | Encaje con Mapafiscal |
|---|---|---|---|
| **Brevo** | 300 envíos/día, hasta 100.000 contactos almacenados (nov 2026, su página de precios) | Planes de pago desde ~9-25 €/mes cuando se quiere más de 300 envíos/día | **Recomendada para empezar**: el límite diario no molesta con un envío mensual mientras la lista pase de ~300; sin marca en el plan Starter |
| MailerLite | 250 suscriptores, 2.500 emails/mes | Desde ~10 €/mes | Vale, pero el muro de 250 llega pronto en la campaña de la Renta |
| Buttondown | 100 suscriptores, emails ilimitados | $9/mes hasta 1.000 suscriptores + extras | Tiene **API de primera** (suscriptores, envíos por API): ideal si el boletín se genera desde el repo como las páginas SEO. Para cuando el borrador sea casi automático |
| Listmonk (autoalojado) | Software libre, solo cuesta el servidor | ~5 €/mes VPS + SMTP entregable | Máximo control y cero depender de terceros, pero añade operación (deliverability, actualizaciones) que hoy no aporta nada |
| Substack/beehiiv | Generosos | % de suscripciones de pago | Descartados como inicio: control de marca y de datos (RGPD, encargado), y el modelo de pago no aplica |

Recomendación: **empezar en Brevo gratis** (cero coste el primer año), exportar la lista
cada mes, y migrar a Listmonk o Buttondown cuando la lista supere ~500 suscriptores o
cuando se quiera generar el boletín por API desde el repo. El coste de dinero de esta
newsletter es, honestamente, **0 € al mes durante al menos un año**; el coste es de
tiempo, no de dinero.

## 5. Decisión recomendada

**SÍ AHORA, en formato mínimo mensual.** No «SÍ pero después»: no hay nada que esperar,
porque el coste de arrancar es 0 € y 2-3 h de una semana, y la ventana natural de
crecimiento es la **campaña de la Renta de 2027** (abril-junio) — un formulario montado
en enero acumula suscriptores gratis durante el pico; uno montado en julio lo pierde.

No «NO»: el argumento del dueño es correcto en lo esencial — es el único activo de
audiencia propio que no depende de Google, y el contenido es casi gratuito porque lo
genera el motor.

**Criterio medible para no ir a ciegas:**

| Hito | Fecha | Se mide con |
|---|---|---|
| Legal + formulario + primera entrega | enero de 2027 | Sección en `privacidad.html` publicada, formulario en el pie, envío #1 |
| Revisión de mitad de campaña | 30-06-2027 (fin de campaña de la Renta 2026) | Suscriptores ≥ **500** y open rate medio ≥ **35 %** → seguir mensual y valorar quincenal en campaña. Suscriptores < **200** → bajar a 2-3 avisos de campaña al año y no invertir más tiempo |
| Revisión de monetización | 1.000 suscriptores | Encender bloque de afiliado en el email (con `afiliados: true`), preparar página «patrocina el boletín» |
| Patrocinio directo | 2.000 suscriptores + open rate ≥ 35 % | Negociar slots con gestorías y fintech; precios de mercado de §2, verificados entonces |

Los umbrales (500/200, 35 %) son estimaciones de sentido común de esta sesión, no datos
de mercado verificados; los open rate de listas pequeñas con opt-in explícito suelen
estar entre el 35 % y el 50 % (estimación sin verificar). Lo que no es negociable: si el
dueño no puede dedicar 2 h al mes, mejor NO y que la web siga solo con SEO y YouTube —
una newsletter abandonada daña más de lo que suma.

---

*Fuentes: docs del repo (`CLAUDE.md`, `docs/12_sesion_2026-12-09.md`, `docs/afiliados.md`,
`docs/adsense.md`, `docs/legal/README.md`, `web/config.js`); investigación web de
diciembre de 2026 enlazada en el texto. Toda cifra de mercado es estimación del sector de
newsletters y está marcada como tal: ninguna es fuente oficial y ninguna debe usarse para
fijar precios sin verificarla en el momento de la negociación.*
