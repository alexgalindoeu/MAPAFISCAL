# Copia de seguridad del trabajo del 27-11-2026 (sin revisar, sin publicar)

Lo hicieron tres agentes que se cortaron por el límite de uso. Base: main 48f41d3f.

- `*-commits.mbox`: los commits terminados. Se aplican con `git am docs/traspaso/2026-11-27/<n>-commits.mbox`
  sobre una rama nueva desde 48f41d3f.
  - Madrid y Andalucía (5): Madrid art. 12 (hipoteca de jóvenes) y art. 14 (dos o más descendientes
    e ingresos bajos); Andalucía art. 18 (asistencia a personas con discapacidad), art. 22 ter
    (gastos veterinarios) y art. 22 quater (celiaquía).
  - C. Valenciana (3): gastos de salud (art. 4.Uno.ac), nacimiento o adopción múltiples
    (art. 4.Uno.b) y nacimiento o adopción de hijos con discapacidad (art. 4.Uno.c).
  - Navarra (3): sin deducción por familia numerosa en la cuota; reglas propias de la
    conjunta (arts. 73 y 75 TR); donaciones (art. 62.4 TR y DFL 2/2023).
- `*-wip-sin-commit.patch`: cambios hechos a mano que estaban a medias, sin commit, en `params/`, `R/`,
  `web/js/irpfsim.js`, `tools/`, `tests/`, `test/` y `docs/`. Se aplican después de los commits con
  `git apply -3`. **No están terminados ni probados.** Lo regenerable (páginas, JSON y
  validador) no se incluye: hay que regenerarlo con las órdenes de `CLAUDE.md`.

Antes de publicar nada: revisar cada deducción contra su fuente oficial y pasar todas las
comprobaciones de `CLAUDE.md`.
