# Fuente de los artículos de El Diario Fiscal

Cada artículo es un fichero JSON aquí. El generador `tools/generar_noticias.mjs`
los convierte en portada, páginas y feed RSS de `web/noticias/`. Sin ficheros
de artículo, la portada muestra la nota de redacción y el RSS sale vacío (así
está ahora, por orden del dueño del 09-12-2026).

`mercados.json` no es un artículo: configura la cinta de cotizaciones (widget
oficial de TradingView, con su atribución, solo empresas españolas `BME:`,
visible solo en escritorio). Sin él, la portada no lleva cinta.

## Esquema

```json
{
  "id": "cvalenciana-tramos-irpf-2026",
  "seccion": "normas",
  "territorio": "Comunitat Valenciana",
  "titulo": "…",
  "entradilla": "…",
  "fecha": "2026-12-09",
  "lectura_min": 4,
  "video": { "youtube": "ID-DE-YOUTUBE", "duracion": "12:31" },
  "fuente": "Ley de Presupuestos de la Generalitat 2026, art. 3 (DOGV)",
  "cuerpo": [
    { "tipo": "p", "texto": "…" },
    { "tipo": "h2", "texto": "…" },
    { "tipo": "cita", "texto": "…" }
  ]
}
```

- `id`: slug en minúsculas (es la URL `/noticias/<id>/`); obligatorio.
- `seccion`: una de `normas`, `autonomias`, `autonomos`, `campana`, `motor`; obligatoria.
- `fecha`: `AAAA-MM-DD`; obligatoria. Ordena la portada (la más nueva arriba).
- `video`, `territorio`, `lectura_min`, `entradilla`, `fuente` y `cuerpo`: opcionales.
- `texto` se escapa al generar: nada de HTML dentro.

## Regla absoluta del repo

SOLO FUENTES OFICIALES (BOE, boletines autonómicos y forales, AEAT), como en
`params/`: cada artículo cita su `fuente` y las cifras salen del motor, nunca
de una web privada. Si un dato no se puede verificar con fuente oficial, no se
publica.
