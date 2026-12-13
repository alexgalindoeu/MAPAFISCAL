-- Endurecimiento tras la auditoría del 12-12-2026.
-- PENDIENTE DE APLICAR: no se aplica sola (no hay despliegue automático de migraciones);
-- hace falta el OK de Alex para lanzarla en el proyecto mapafiscal.

-- 1. Límite de tamaño en las columnas JSONB que no lo tenían, para que nadie pueda llenar
--    la base con objetos enormes desde la API. `calculos.hogar` ya tenía 64 KB; el
--    resultado de una liquidación es más grande, así que se le dan 256 KB.
--    NOT VALID: no revisa las filas que ya existen, solo las nuevas y las modificadas.
do $$
begin
  if not exists (select 1 from pg_constraint where conname = 'clientes_hogar_tamano') then
    alter table public.clientes add constraint clientes_hogar_tamano
      check (pg_column_size(hogar) <= 65536) not valid;
  end if;
  if not exists (select 1 from pg_constraint where conname = 'clientes_resultado_tamano') then
    alter table public.clientes add constraint clientes_resultado_tamano
      check (resultado is null or pg_column_size(resultado) <= 262144) not valid;
  end if;
  if not exists (select 1 from pg_constraint where conname = 'calculos_resultado_tamano') then
    alter table public.calculos add constraint calculos_resultado_tamano
      check (resultado is null or pg_column_size(resultado) <= 262144) not valid;
  end if;
end $$;

-- 2. Lista de espera: la web ya no tiene formulario que la use (el plan Gestor está oculto),
--    así que se cierra el alta anónima. La tabla se conserva y borrar-cuenta la sigue limpiando
--    con la clave de servicio.
drop policy if exists "lista de espera: apuntarse" on public.lista_espera;
