-- =========================================================
-- CONTROL DE INVENTARIO - Base de datos para Supabase
-- Basada en el Excel "PROYECTO FINAL TRINO" (hoja INVENTARIO)
-- Pegá todo en Supabase > SQL Editor > New query > Run
-- =========================================================

-- 1. Configuración: tipo de cambio y % de ganancia (tus celdas *41 y E4)
create table if not exists public.inv_config (
  id           integer primary key default 1 check (id = 1),
  tipo_cambio  numeric(10,2) not null default 41,
  margen       numeric(5,4)  not null default 0.22
);

-- 2. Productos (tu tabla INVENTARIO)
create table if not exists public.inv_productos (
  codigo      text primary key,          -- Wh8, Gi12... (como tu fórmula IZQUIERDA & FILA)
  producto    text not null,
  precio_usd  numeric(12,2) not null,
  fecha_alta  date not null default current_date,
  creado_el   timestamptz not null default now()
);

-- 3. Movimientos: entradas (compras) y salidas (ventas)
--    El stock disponible = suma de entradas - suma de salidas.
create table if not exists public.inv_movimientos (
  id        bigint generated always as identity primary key,
  tipo      text not null check (tipo in ('entrada', 'salida')),
  factura   text,
  fecha     date not null default current_date,
  codigo    text not null references public.inv_productos(codigo) on delete cascade,
  unidades  integer not null check (unidades > 0),
  creado_el timestamptz not null default now()
);

-- 4. Control de entrega (tu tabla "Producto en Viaje")
create table if not exists public.inv_entregas (
  id         bigint generated always as identity primary key,
  codigo     text not null references public.inv_productos(codigo) on delete cascade,
  fecha      date not null default current_date,
  unidades   integer not null check (unidades > 0),
  entregado  boolean not null default false,
  creado_el  timestamptz not null default now()
);

-- 5. Seguridad (Row Level Security)
--    ATENCIÓN: reglas abiertas para la demo (cualquiera con el link puede usar la app).
--    Para un cliente real hay que agregar inicio de sesión.
alter table public.inv_config      enable row level security;
alter table public.inv_productos   enable row level security;
alter table public.inv_movimientos enable row level security;
alter table public.inv_entregas    enable row level security;

drop policy if exists "demo_config"      on public.inv_config;
drop policy if exists "demo_productos"   on public.inv_productos;
drop policy if exists "demo_movimientos" on public.inv_movimientos;
drop policy if exists "demo_entregas"    on public.inv_entregas;

create policy "demo_config"      on public.inv_config      for all to anon using (true) with check (true);
create policy "demo_productos"   on public.inv_productos   for all to anon using (true) with check (true);
create policy "demo_movimientos" on public.inv_movimientos for all to anon using (true) with check (true);
create policy "demo_entregas"    on public.inv_entregas    for all to anon using (true) with check (true);

grant select, insert, update, delete on public.inv_config, public.inv_productos, public.inv_movimientos, public.inv_entregas to anon;
grant usage, select on all sequences in schema public to anon;

-- 6. Datos de tu Excel (solo se cargan la primera vez)
insert into public.inv_config (id, tipo_cambio, margen) values (1, 41, 0.22)
on conflict (id) do nothing;

insert into public.inv_productos (codigo, producto, precio_usd, fecha_alta) values
  ('Wh8', 'Whisky Johnnie Walker Blue Label (750 ml)', 28, '2026-04-01'),
  ('Wh9', 'Whisky Johnnie Walker Black Label (1 litro)', 36, '2026-04-02'),
  ('Wh10', 'Whisky Chivas Regal 12 Años (1 litro)', 32, '2026-04-03'),
  ('Wh11', 'Whisky Jack Daniel''s Old No. 7 (1 litro)', 28, '2026-04-04'),
  ('Gi12', 'Gin Hendrick''s (1 litro)', 39, '2026-04-05'),
  ('Gi13', 'Gin Tanqueray London Dry (1 litro)', 18, '2026-04-06'),
  ('Vo14', 'Vodka Absolut Blue (1 litro)', 15, '2026-04-07'),
  ('Li15', 'Licor Amarula Cream (1 litro)', 19, '2026-04-08'),
  ('Li16', 'Licor Baileys Original (1 litro)', 22, '2026-04-09'),
  ('Te17', 'Tequila José Cuervo Especial Gold (1 litro)', 21, '2026-04-10'),
  ('Ro18', 'Ron Havana Club Añejo 7 Años (1 litro)', 24, '2026-04-11'),
  ('Ch19', 'Champagne Moët & Chandon Brut Imperial (750 ml)', 58, '2026-04-12'),
  ('Wh20', 'Whisky Jameson Irish Whiskey (1 litro)', 26, '2026-04-13'),
  ('Wh21', 'Whisky Johnnie Walker Gold Label (750 ml)', 48, '2026-04-14'),
  ('Gi22', 'Gin Bombay Sapphire (1 litro)', 22, '2026-04-15'),
  ('Vo23', 'Vodka Grey Goose Original (750 ml)', 32, '2026-04-16'),
  ('Sm24', 'Smirnoff Red No. 21 (1 litro)', 12, '2026-04-17'),
  ('Ro25', 'Ron Bacardi Carta Blanca (1 litro)', 14, '2026-04-18'),
  ('Te26', 'Tequila Don Julio Blanco (750 ml)', 45, '2026-04-19'),
  ('Te27', 'Tequila Patrón Añejo (750 ml)', 55, '2026-04-20'),
  ('Fe28', 'Fernet Branca (1 litro)', 16, '2026-04-21'),
  ('Li29', 'Licor Jägermeister (700 ml)', 20, '2026-04-22')
on conflict (codigo) do nothing;

-- Entradas: lo comprado de cada producto (U. Compradas)
insert into public.inv_movimientos (tipo, factura, fecha, codigo, unidades)
select tipo, factura, fecha::date, codigo, unidades from (values
  ('entrada', 'USTW3646', '2026-04-01', 'Wh8', 150),
  ('entrada', 'USTW3645', '2026-04-02', 'Wh9', 130),
  ('entrada', 'USTW3648', '2026-04-03', 'Wh10', 95),
  ('entrada', 'USTW3643', '2026-04-04', 'Wh11', 190),
  ('entrada', 'USTW3647', '2026-04-05', 'Gi12', 150),
  ('entrada', 'USTW3649', '2026-04-06', 'Gi13', 110),
  ('entrada', 'USTW3650', '2026-04-07', 'Vo14', 200),
  ('entrada', 'USTW3644', '2026-04-08', 'Li15', 175),
  ('entrada', 'STOCK-INICIAL', '2026-04-09', 'Li16', 130),
  ('entrada', 'USTW3651', '2026-04-10', 'Te17', 130),
  ('entrada', 'USTW3661', '2026-04-11', 'Ro18', 100),
  ('entrada', 'STOCK-INICIAL', '2026-04-12', 'Ch19', 90),
  ('entrada', 'STOCK-INICIAL', '2026-04-13', 'Wh20', 120),
  ('entrada', 'USTW3652', '2026-04-14', 'Wh21', 190),
  ('entrada', 'STOCK-INICIAL', '2026-04-15', 'Gi22', 100),
  ('entrada', 'USTW3657', '2026-04-16', 'Vo23', 130),
  ('entrada', 'USTW3653', '2026-04-17', 'Sm24', 110),
  ('entrada', 'USTW3656', '2026-04-18', 'Ro25', 200),
  ('entrada', 'USTW3654', '2026-04-19', 'Te26', 140),
  ('entrada', 'STOCK-INICIAL', '2026-04-20', 'Te27', 90),
  ('entrada', 'USTW3658', '2026-04-21', 'Fe28', 160),
  ('entrada', 'USTW3664', '2026-04-22', 'Li29', 180)
) as v(tipo, factura, fecha, codigo, unidades)
where not exists (select 1 from public.inv_movimientos);

-- Salidas: lo vendido de cada producto (U. Vendidas)
insert into public.inv_movimientos (tipo, factura, fecha, codigo, unidades)
select tipo, factura, fecha::date, codigo, unidades from (values
  ('salida', 'UJK138', '2026-04-01', 'Wh8', 30),
  ('salida', 'UJK139', '2026-04-02', 'Wh9', 45),
  ('salida', 'UJK140', '2026-04-03', 'Wh10', 40),
  ('salida', 'UJK141', '2026-04-04', 'Wh11', 35),
  ('salida', 'UJK142', '2026-04-05', 'Gi12', 17),
  ('salida', 'UJK143', '2026-04-06', 'Gi13', 23),
  ('salida', 'UJK144', '2026-04-07', 'Vo14', 28),
  ('salida', 'UJK145', '2026-04-08', 'Li15', 45),
  ('salida', 'UJK146', '2026-04-09', 'Li16', 47),
  ('salida', 'UJK147', '2026-04-10', 'Te17', 30),
  ('salida', 'UJK148', '2026-04-11', 'Ro18', 25),
  ('salida', 'UJK149', '2026-04-12', 'Ch19', 55),
  ('salida', 'UJK150', '2026-04-13', 'Wh20', 30),
  ('salida', 'UJK151', '2026-04-14', 'Wh21', 20),
  ('salida', 'UJK152', '2026-04-15', 'Gi22', 18),
  ('salida', 'UJK153', '2026-04-16', 'Vo23', 29),
  ('salida', 'UJK154', '2026-04-17', 'Sm24', 25),
  ('salida', 'UJK155', '2026-04-18', 'Ro25', 85),
  ('salida', 'UJK156', '2026-04-19', 'Te26', 23),
  ('salida', 'UJK157', '2026-04-20', 'Te27', 28),
  ('salida', 'UJK158', '2026-04-21', 'Fe28', 43),
  ('salida', 'UJK159', '2026-04-22', 'Li29', 18)
) as v(tipo, factura, fecha, codigo, unidades)
where not exists (select 1 from public.inv_movimientos where tipo = 'salida');

-- Control de entrega
insert into public.inv_entregas (codigo, fecha, unidades, entregado)
select codigo, fecha::date, unidades, entregado from (values
  ('Wh8', '2026-04-01', 30, true),
  ('Wh11', '2026-04-04', 35, true),
  ('Li16', '2026-04-09', 47, false),
  ('Gi13', '2026-04-06', 23, false),
  ('Wh20', '2026-04-13', 30, false),
  ('Wh21', '2026-04-14', 20, false),
  ('Ro25', '2026-04-18', 85, false),
  ('Te26', '2026-04-19', 23, false),
  ('Gi12', '2026-04-05', 17, false),
  ('Ro18', '2026-04-11', 25, false),
  ('Li15', '2026-04-08', 45, false),
  ('Fe28', '2026-04-21', 43, false),
  ('Wh9', '2026-04-02', 45, false)
) as v(codigo, fecha, unidades, entregado)
where not exists (select 1 from public.inv_entregas);
