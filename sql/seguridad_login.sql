-- =====================================================
-- Seguridad con login (Supabase Auth)
-- Antes: cualquiera con el link (rol "anon") podía leer y modificar.
-- Ahora: solo usuarios que iniciaron sesión (rol "authenticated").
-- Se puede ejecutar más de una vez sin problema.
-- =====================================================

-- 1. Borrar los permisos de demo (abiertos a todos)
drop policy if exists "demo_config"         on public.inv_config;
drop policy if exists "demo_productos"      on public.inv_productos;
drop policy if exists "demo_movimientos"    on public.inv_movimientos;
drop policy if exists "demo_entregas"       on public.inv_entregas;
drop policy if exists "demo_leer_catalogo"  on public.catalogo_servicios;
drop policy if exists "demo_leer_formas"    on public.formas_pago;
drop policy if exists "demo_leer_ventas"    on public.ventas;
drop policy if exists "demo_agregar_ventas" on public.ventas;
drop policy if exists "demo_borrar_ventas"  on public.ventas;

-- 2. Sacarle los permisos al visitante anónimo
revoke all on public.inv_config, public.inv_productos, public.inv_movimientos, public.inv_entregas from anon;
revoke all on public.catalogo_servicios, public.formas_pago, public.ventas from anon;

-- 3. Nuevas políticas: solo usuarios logueados
drop policy if exists "login_config"          on public.inv_config;
drop policy if exists "login_productos"       on public.inv_productos;
drop policy if exists "login_movimientos"     on public.inv_movimientos;
drop policy if exists "login_entregas"        on public.inv_entregas;
drop policy if exists "login_leer_catalogo"   on public.catalogo_servicios;
drop policy if exists "login_leer_formas"     on public.formas_pago;
drop policy if exists "login_ventas"          on public.ventas;

create policy "login_config"        on public.inv_config         for all    to authenticated using (true) with check (true);
create policy "login_productos"     on public.inv_productos      for all    to authenticated using (true) with check (true);
create policy "login_movimientos"   on public.inv_movimientos    for all    to authenticated using (true) with check (true);
create policy "login_entregas"      on public.inv_entregas       for all    to authenticated using (true) with check (true);
create policy "login_leer_catalogo" on public.catalogo_servicios for select to authenticated using (true);
create policy "login_leer_formas"   on public.formas_pago        for select to authenticated using (true);
create policy "login_ventas"        on public.ventas             for all    to authenticated using (true) with check (true);

grant select, insert, update, delete on public.inv_config, public.inv_productos, public.inv_movimientos, public.inv_entregas to authenticated;
grant select on public.catalogo_servicios, public.formas_pago to authenticated;
grant select, insert, update, delete on public.ventas to authenticated;
grant usage, select on all sequences in schema public to authenticated;
