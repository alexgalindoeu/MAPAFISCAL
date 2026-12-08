// Sección «Donar y desgravar»: validación de entidades (docs/11_ong_donativos.md).
import { test } from "node:test";
import assert from "node:assert/strict";
import { validarEntidades, publicables, dominioOficial, cargarEntidades, etiquetaColaboracion, enlaceDonar, relEnlace } from "../tools/ong.mjs";

const base = (o = {}) => ({
  id: "ejemplo", nombre: "Fundación Ejemplo", causa: "infancia", forma: "fundacion", ambito: "estatal",
  estado: "verificada", verificado_el: "2026-12-08", url_donar: "https://ejemplo.org/donar",
  registro: { nombre: "Registro de Fundaciones", numero: "123", url: "https://www.mjusticia.gob.es/registro" },
  colaboracion: { tipo: "ninguna" }, ...o,
});

test("los datos del repositorio son válidos", () => {
  assert.deepEqual(validarEntidades(cargarEntidades()), []);
});

test("solo cuentan como oficiales los dominios de la Administración, y en https", () => {
  assert.ok(dominioOficial("https://sede.interior.gob.es/x"));
  assert.ok(dominioOficial("https://www.boe.es/x"));
  assert.ok(!dominioOficial("http://www.boe.es/x"));
  assert.ok(!dominioOficial("https://fundacion-ejemplo.org/registro"));
  assert.ok(!dominioOficial("https://boe.es.ejemplo.com/x"));
});

test("una entidad verificada necesita registro oficial, número y fecha", () => {
  assert.deepEqual(validarEntidades([base()]), []);
  const sinOficial = base({ registro: { nombre: "x", numero: "1", url: "https://ejemplo.org" } });
  assert.match(validarEntidades([sinOficial]).join(), /dominio oficial/);
  const soloEntidad = base({ registro: undefined, ley49_en_su_web: "https://ejemplo.org/desgrava" });
  assert.deepEqual(validarEntidades([soloEntidad]), []);
  assert.equal(publicables([soloEntidad])[0].prueba, "entidad");
  assert.equal(publicables([base()])[0].prueba, "oficial");
  assert.match(validarEntidades([base({ registro: undefined })]).join(), /ni declaración/);
  assert.match(validarEntidades([base({ verificado_el: undefined })]).join(), /fecha/);
});

test("las pendientes no se publican y las verificadas salen en orden alfabético", () => {
  const l = [base({ id: "b", nombre: "Zeta" }), base({ id: "a", nombre: "Alfa" }), base({ id: "c", nombre: "Beta", estado: "pendiente" })];
  assert.deepEqual(publicables(l).map(e => e.id), ["a", "b"]);
});

test("toda colaboración lleva fecha y etiqueta visible", () => {
  assert.match(validarEntidades([base({ colaboracion: { tipo: "captacion" } })]).join(), /fecha de inicio/);
  assert.equal(etiquetaColaboracion(base({ colaboracion: { tipo: "captacion", desde: "2026-12-01" } })), "Colaboración");
  assert.equal(etiquetaColaboracion(base({ colaboracion: { tipo: "destacado", desde: "2026-12-01" } })), "Destacado");
  assert.equal(etiquetaColaboracion(base()), null);
});

test("una verificada necesita enlace directo para donar, y todos los enlaces en https", () => {
  assert.match(validarEntidades([base({ url_donar: undefined })]).join(), /enlace directo/);
  assert.match(validarEntidades([base({ url_socio: "http://ejemplo.org/socio" })]).join(), /url_socio/);
});

test("los enlaces de salida llevan los UTM de Mapafiscal y el rel según haya colaboración", () => {
  const u = new URL(enlaceDonar(base({ url_donar: "https://ejemplo.org/donar?importe=50" })));
  assert.equal(u.searchParams.get("importe"), "50");
  assert.equal(u.searchParams.get("utm_source"), "mapafiscal");
  assert.equal(u.searchParams.get("utm_content"), "donar");
  assert.equal(enlaceDonar(base(), "socio"), null);
  assert.equal(relEnlace(base()), "nofollow noopener");
  assert.equal(relEnlace(base({ colaboracion: { tipo: "patrocinio", desde: "2026-12-01" } })), "sponsored noopener");
});

test("ids repetidos y valores fuera de catálogo se rechazan", () => {
  const e = validarEntidades([base(), base(), base({ id: "x", causa: "deportes", forma: "sl" })]).join();
  assert.match(e, /repetido/); assert.match(e, /causa/); assert.match(e, /forma/);
});
