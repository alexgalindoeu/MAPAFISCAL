const fs = require("fs");
function edit(f, fn) { let x = fs.readFileSync(f, "utf8"); const crlf = x.includes("\r\n"); x = x.replace(/\r\n/g, "\n"); x = fn(x); if (crlf) x = x.replace(/\n/g, "\r\n"); fs.writeFileSync(f, x); }
function R(x, a, b) { if (!x.includes(a)) throw new Error("no encontrado: " + a.slice(0, 90)); return x.replace(a, b); }
edit("R/07_forales.R", x => {
  x = R(x, `  regimen <- "foral_navarra"
  J <- P$jurisdiccion
  personas <- if (modo == "conjunta")
    c(declarantes(hogar), Filter(function(m) m$rol == "descendiente", hogar$miembros))
  else Filter(function(m) m$id == declarante_id, hogar$miembros)`,
`  regimen <- "foral_navarra"
  J <- P$jurisdiccion
  # en conjunta, sujetos pasivos: los cónyuges y los hijos de la unidad familiar (art. 71: menores
  # de edad o con curatela representativa); los hijos mayores declaran por su cuenta
  personas <- if (modo == "conjunta") c(declarantes(hogar), hijos_unidad_familiar_navarra(hogar, J))
  else Filter(function(m) m$id == declarante_id, hogar$miembros)`);
  x = R(x, `    list(id = p$id, blg = big - ps - pc, bla = r$base_imponible_ahorro, ps = ps, pc = pc)
  })`, `    list(id = p$id, blg = big - ps - pc, bla = r$base_imponible_ahorro, ps = ps, pc = pc,
         anualidad = anualidad_alimentos_navarra(p, J$anualidades_alimentos_hijos))
  })`);
  x = R(x, `  cuota_ind <- vapply(seq_along(personas), function(i)
    aplicar_escala(blg_i[i], J$escala_general_foral$tramos) + aplicar_escala(bla_i[i], J$escala_ahorro_foral$tramos),
    numeric(1))`, `  # Anualidades por alimentos a los hijos (art. 59.3): si son menores que la base liquidable
  # general, la escala se aplica por separado a las anualidades y al resto de la base.
  escala_general_nv <- function(b, a) {
    esc <- J$escala_general_foral$tramos
    if (a > 0 && a < b) aplicar_escala(a, esc) + aplicar_escala(b - a, esc) else aplicar_escala(b, esc)
  }
  cuota_ind <- vapply(seq_along(personas), function(i)
    escala_general_nv(blg_i[i], bases[[i]]$anualidad) + aplicar_escala(bla_i[i], J$escala_ahorro_foral$tramos),
    numeric(1))`);
  x = R(x, `    if (modo == "conjunta" && identical(hogar$tipo_unidad_familiar, "monoparental"))`,
           `    if (modo == "conjunta" && monoparental_navarra(hogar, J))`);
  x = R(x, `      if ((d$edad %||% 99) < 3) imp <- imp + (dd$incremento_menor_3_anios %||% 0)
      disc <- 0
      if (identical(d$discapacidad, "33_64")) disc <- dd$incremento_discapacidad_33_64 %||% 0
      if (identical(d$discapacidad, "65_mas")) disc <- dd$incremento_discapacidad_65_mas %||% 0
      ded_fam <- ded_fam + imp * prorr_nv * factor_inc + disc * prorr_nv`,
`      imp <- imp + incremento_menor_navarra(d, dd, P$meta$ejercicio)
      disc <- 0
      if (identical(d$discapacidad, "33_64")) disc <- dd$incremento_discapacidad_33_64 %||% 0
      if (identical(d$discapacidad, "65_mas")) disc <- dd$incremento_discapacidad_65_mas %||% 0
      # custodia compartida (el hijo convive menos de medio año con el sujeto pasivo): se prorratea
      # con el otro progenitor (art. 62.9; manual, pág. 228)
      fc <- if ((d$convivencia_meses %||% 12) < 6) mf$prorrateo_custodia_compartida %||% 0.5 else 1
      ded_fam <- ded_fam + (imp * prorr_nv * factor_inc + disc * prorr_nv) * fc`);
  x = R(x, `# Unidad monoparental de Navarra (arts. 62.2 y 75.4.ª): la declarada en el hogar.
monoparental_navarra <- function(hogar, J) identical(hogar$tipo_unidad_familiar, "monoparental")`,
`# Unidad monoparental de Navarra (arts. 62.2, 71.1.c y 75.4.ª): el padre o la madre sin pareja con
# hijos de la unidad familiar que conviven con él (sin custodia compartida).
monoparental_navarra <- function(hogar, J) {
  if (!identical(hogar$tipo_unidad_familiar, "monoparental") || length(declarantes(hogar)) > 1) return(FALSE)
  hijos <- hijos_unidad_familiar_navarra(hogar, J)
  length(hijos) > 0 && all(vapply(hijos, function(d) (d$convivencia_meses %||% 12) >= 6, logical(1)))
}

# Incremento del mínimo por descendientes menores (art. 62.9.b): 644 € los menores de 3 años; en
# la adopción, el año de la inscripción y los dos siguientes, sea cual sea la edad (1.170 € si es
# internacional).
incremento_menor_navarra <- function(d, dd, ejercicio) {
  if (!is.null(d$anio_adopcion)) {
    k <- as.integer(ejercicio) - as.integer(d$anio_adopcion)
    if (k < 0 || k >= (dd$adopcion_anios %||% 3)) return(0)
    return(if (isTRUE(d$adopcion_internacional)) dd$incremento_adopcion_internacional %||% 0 else dd$incremento_menor_3_anios %||% 0)
  }
  if ((d$edad %||% 99) < 3) dd$incremento_menor_3_anios %||% 0 else 0
}

# Anualidades por alimentos a los hijos de Navarra (art. 59.3): hasta 6.000 € por hijo (8.000 €
# con discapacidad del 33 % o más). Sin el número de hijos, se toma uno.
anualidad_alimentos_navarra <- function(p, cfg) {
  a <- p$reducciones$anualidades_alimentos_hijos %||% 0
  if (a <= 0 || is.null(cfg)) return(0)
  n <- p$hijos_con_anualidad %||% 1
  nd <- min(n, p$hijos_con_anualidad_discapacidad %||% 0)
  min(a, cfg$limite_por_hijo * (n - nd) + cfg$limite_hijo_discapacidad * nd)
}`);
  return x;
});
edit("web/js/irpfsim.js", x => {
  x = R(x, `    const personas = modo === "conjunta"
      ? hogar.miembros.filter(m => m.rol === "declarante" || m.rol === "conyuge").concat(hogar.miembros.filter(m => m.rol === "descendiente"))
      : hogar.miembros.filter(m => m.id === declaranteId);`,
`    // en conjunta, los cónyuges y los hijos de la unidad familiar (art. 71), como el motor R
    const personas = modo === "conjunta"
      ? hogar.miembros.filter(m => m.rol === "declarante" || m.rol === "conyuge").concat(hijosUnidadFamiliarNavarra(hogar, J))
      : hogar.miembros.filter(m => m.id === declaranteId);`);
  x = R(x, `      return { blg: big - ps - pc, bla: rp.baseImponibleAhorro, ps, pc };`,
           `      return { blg: big - ps - pc, bla: rp.baseImponibleAhorro, ps, pc, anualidad: anualidadAlimentosNavarra(p, J.anualidades_alimentos_hijos) };`);
  x = R(x, `    const cuotaInd = personas.map((p, i) => aplicarEscala(blgI[i], J.escala_general_foral) + aplicarEscala(blaI[i], J.escala_ahorro_foral));`,
`    // anualidades por alimentos a los hijos (art. 59.3): escala por separado si son menores que la base
    const escalaGeneralNv = (b, a) => a > 0 && a < b ? aplicarEscala(a, J.escala_general_foral) + aplicarEscala(b - a, J.escala_general_foral) : aplicarEscala(b, J.escala_general_foral);
    const cuotaInd = personas.map((p, i) => escalaGeneralNv(blgI[i], bases[i].anualidad) + aplicarEscala(blaI[i], J.escala_ahorro_foral));`);
  x = R(x, `      if (modo === "conjunta" && hogar.tipoUnidadFamiliar === "monoparental") m += num(mp.incremento_monoparental_conjunta);`,
           `      if (modo === "conjunta" && monoparentalNavarra(hogar, J)) m += num(mp.incremento_monoparental_conjunta);`);
  x = R(x, `        if (num(d.edad, 99) < 3) imp += num(mf.descendientes.incremento_menor_3_anios);
        let disc = 0;
        if (d.discapacidad === "33_64") disc = num(mf.descendientes.incremento_discapacidad_33_64);
        if (d.discapacidad === "65_mas") disc = num(mf.descendientes.incremento_discapacidad_65_mas);
        dedFam += imp * prorrNv * factorInc + disc * prorrNv;`,
`        imp += incrementoMenorNavarra(d, mf.descendientes, P.ejercicio);
        let disc = 0;
        if (d.discapacidad === "33_64") disc = num(mf.descendientes.incremento_discapacidad_33_64);
        if (d.discapacidad === "65_mas") disc = num(mf.descendientes.incremento_discapacidad_65_mas);
        // custodia compartida: se prorratea con el otro progenitor (art. 62.9)
        const fc = d.convivenciaMeses != null && num(d.convivenciaMeses) < 6 ? (mf.prorrateo_custodia_compartida != null ? mf.prorrateo_custodia_compartida : 0.5) : 1;
        dedFam += (imp * prorrNv * factorInc + disc * prorrNv) * fc;`);
  x = R(x, `  function monoparentalNavarra(hogar, J) { return hogar.tipoUnidadFamiliar === "monoparental"; }`,
`  // unidad monoparental (arts. 62.2, 71.1.c y 75.4.ª): sin pareja, con hijos de la unidad que
  // conviven con el sujeto pasivo (sin custodia compartida)
  function monoparentalNavarra(hogar, J) {
    if (hogar.tipoUnidadFamiliar !== "monoparental" || hogar.miembros.filter(m => m.rol === "declarante" || m.rol === "conyuge").length > 1) return false;
    const hijos = hijosUnidadFamiliarNavarra(hogar, J);
    return hijos.length > 0 && hijos.every(d => d.convivenciaMeses == null || num(d.convivenciaMeses) >= 6);
  }
  // incremento por menores (art. 62.9.b): 644 € con menos de 3 años; en la adopción, el año de la
  // inscripción y los dos siguientes (1.170 € si es internacional)
  function incrementoMenorNavarra(d, dd, ejercicio) {
    if (d.anioAdopcion != null) {
      const k = num(ejercicio) - num(d.anioAdopcion);
      if (k < 0 || k >= (dd.adopcion_anios != null ? dd.adopcion_anios : 3)) return 0;
      return d.adopcionInternacional ? num(dd.incremento_adopcion_internacional) : num(dd.incremento_menor_3_anios);
    }
    return num(d.edad, 99) < 3 ? num(dd.incremento_menor_3_anios) : 0;
  }
  // anualidades por alimentos a los hijos (art. 59.3): 6.000 € por hijo, 8.000 € con discapacidad
  function anualidadAlimentosNavarra(p, cfg) {
    const a = num(p.reducciones && p.reducciones.anualidadesAlimentosHijos);
    if (a <= 0 || !cfg) return 0;
    const n = p.hijosConAnualidad != null ? num(p.hijosConAnualidad) : 1;
    const nd = Math.min(n, num(p.hijosConAnualidadDiscapacidad));
    return Math.min(a, cfg.limite_por_hijo * (n - nd) + cfg.limite_hijo_discapacidad * nd);
  }`);
  return x;
});
console.log("ok");
