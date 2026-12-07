-- =========================================================
-- RENTABILIDAD Y VENTAS - Base de datos para Supabase
-- Basada en el Excel "TRABAJO FINAL ENZO BORGES"
-- Pegá todo en Supabase > SQL Editor > New query > Run
-- =========================================================

-- 1. Catálogo de servicios (tu hoja "Lista de Precio")
create table if not exists public.catalogo_servicios (
  servicio          text primary key,
  area              text not null,
  tarifa_hora_venta numeric(12,2) not null,   -- Tarifa por hora PV
  costo_hora        numeric(12,2) not null,   -- Tarifa por hora CV
  descuento         numeric(5,4)  not null default 0
);

-- 2. Formas de pago y plazo en días
create table if not exists public.formas_pago (
  forma       text primary key,
  plazo_dias  integer not null default 0
);

-- 3. Ventas (tu hoja "Base de Servicios")
--    Las columnas "generated" se calculan solas, como las fórmulas de Excel.
create table if not exists public.ventas (
  id                bigint generated always as identity primary key,
  codigo            text,
  fecha_emision     date not null,
  cliente           text not null,
  servicio          text not null,
  area              text not null,
  responsable       text not null,
  horas             numeric(8,2) not null,
  valor_hora_venta  numeric(12,2) not null,
  descuento         numeric(5,4) not null default 0,
  costo_hora        numeric(12,2) not null,
  forma_pago        text not null,
  plazo_dias        integer not null default 0,
  fecha_vencimiento date,
  fecha_cobro       date,
  -- Venta Total = Valor hora × (1 − Descuento) × Horas
  venta_total  numeric(14,2) generated always as (round(valor_hora_venta * (1 - descuento) * horas, 2)) stored,
  -- Costo total = Costo hora × Horas
  costo_total  numeric(14,2) generated always as (round(costo_hora * horas, 2)) stored,
  -- Ganancia = Venta Total − Costo total
  ganancia     numeric(14,2) generated always as (round(valor_hora_venta * (1 - descuento) * horas - costo_hora * horas, 2)) stored,
  -- Margen % = Ganancia / Venta Total
  margen       numeric(8,6)  generated always as (
                 case when valor_hora_venta * (1 - descuento) = 0 then 0
                      else (valor_hora_venta * (1 - descuento) - costo_hora) / (valor_hora_venta * (1 - descuento)) end
               ) stored,
  creado_el    timestamptz not null default now()
);

-- 4. Seguridad (Row Level Security)
--    ATENCIÓN: igual que en la app de stock, estas reglas dejan usar la app a
--    cualquiera con el link. Sirve para practicar y para la demo; para un
--    cliente real hay que agregar inicio de sesión.
alter table public.catalogo_servicios enable row level security;
alter table public.formas_pago        enable row level security;
alter table public.ventas             enable row level security;

drop policy if exists "demo_leer_catalogo" on public.catalogo_servicios;
drop policy if exists "demo_leer_formas"   on public.formas_pago;
drop policy if exists "demo_leer_ventas"   on public.ventas;
drop policy if exists "demo_agregar_ventas" on public.ventas;
drop policy if exists "demo_borrar_ventas" on public.ventas;

create policy "demo_leer_catalogo"  on public.catalogo_servicios for select to anon using (true);
create policy "demo_leer_formas"    on public.formas_pago        for select to anon using (true);
create policy "demo_leer_ventas"    on public.ventas for select to anon using (true);
create policy "demo_agregar_ventas" on public.ventas for insert to anon with check (true);
create policy "demo_borrar_ventas"  on public.ventas for delete to anon using (true);

grant select on public.catalogo_servicios to anon;
grant select on public.formas_pago        to anon;
grant select, insert, delete on public.ventas to anon;

-- 5. Datos: catálogo y formas de pago
insert into public.catalogo_servicios (servicio, area, tarifa_hora_venta, costo_hora, descuento) values
  ('Liquidación de sueldos', 'Laboral', 750, 500, 0.05),
  ('Contabilidad mensual', 'Contabilidad', 850, 600, 0.07),
  ('Declaración de impuestos', 'Impuestos', 1100, 800, 0.03),
  ('Asesoría financiera', 'Consultoría', 1500, 900, 0.1),
  ('Apertura de empresa', 'Societario', 1250, 1000, 0.05),
  ('Auditoría contable', 'Auditoría', 1400, 1010, 0.08),
  ('Certificación de ingresos', 'Certificaciones', 950, 620, 0.1),
  ('Gestión ante organismos', 'Trámites', 650, 300, 0.11)
on conflict (servicio) do nothing;

insert into public.formas_pago (forma, plazo_dias) values
  ('Transferencia', 30),
  ('Efectivo', 0),
  ('Tarjeta', 15),
  ('Débito automático', 45)
on conflict (forma) do nothing;

-- 6. Datos: las 150 ventas de tu Excel
--    (solo se cargan si la tabla está vacía, para no duplicarlas)
insert into public.ventas (codigo, fecha_emision, cliente, servicio, area, responsable, horas, valor_hora_venta, descuento, costo_hora, forma_pago, plazo_dias, fecha_vencimiento, fecha_cobro)
select codigo, fecha_emision::date, cliente, servicio, area, responsable, horas::numeric, valor_hora_venta::numeric, descuento::numeric, costo_hora::numeric, forma_pago, plazo_dias::int, fecha_vencimiento::date, fecha_cobro::date from (values
  ('SV-0134', '2026-01-03', 'Distribuidora Uni', 'Declaración de impuestos', 'Impuestos', 'Diego Gómez', 10.0, 1100, 0.03, 800, 'Efectivo', 0, '2026-01-03', '2026-01-03'),
  ('SV-0090', '2026-01-07', 'Agropecuaria del Este', 'Asesoría financiera', 'Consultoría', 'Diego Gómez', 11.0, 1500, 0.1, 900, 'Débito automático', 45, '2026-02-21', '2026-04-07'),
  ('SV-0071', '2026-01-08', 'Agropecuaria del Este', 'Liquidación de sueldos', 'Laboral', 'Elena Ramos', 11.0, 750, 0.05, 500, 'Transferencia', 30, '2026-02-07', '2026-03-09'),
  ('SV-0128', '2026-01-13', 'Tecnología Sur', 'Certificación de ingresos', 'Certificaciones', 'Bruno Pérez', 11.5, 950, 0.1, 620, 'Efectivo', 0, '2026-01-13', '2026-01-13'),
  ('SV-0134', '2026-01-14', 'Clínica del Parque', 'Liquidación de sueldos', 'Laboral', 'Elena Ramos', 11.5, 750, 0.05, 500, 'Transferencia', 30, '2026-02-13', '2026-03-15'),
  ('SV-0132', '2026-01-17', 'Ferretería Central', 'Apertura de empresa', 'Societario', 'Carla Silva', 10.0, 1250, 0.05, 1000, 'Tarjeta', 15, '2026-02-01', '2026-02-16'),
  ('SV-0015', '2026-01-21', 'Constructora Horizonte', 'Asesoría financiera', 'Consultoría', 'Bruno Pérez', 9.0, 1500, 0.1, 900, 'Tarjeta', 15, '2026-02-05', '2026-02-20'),
  ('SV-0083', '2026-01-21', 'Hotel Frontera', 'Contabilidad mensual', 'Contabilidad', 'Carla Silva', 9.5, 850, 0.07, 600, 'Débito automático', 45, '2026-03-07', '2026-04-21'),
  ('SV-0081', '2026-01-22', 'Clínica del Parque', 'Apertura de empresa', 'Societario', 'Carla Silva', 12.0, 1250, 0.05, 1000, 'Tarjeta', 15, '2026-02-06', '2026-02-21'),
  ('SV-0095', '2026-01-22', 'Ferretería Central', 'Liquidación de sueldos', 'Laboral', 'Bruno Pérez', 12.0, 750, 0.05, 500, 'Transferencia', 30, '2026-02-21', '2026-03-23'),
  ('SV-0096', '2026-01-23', 'Tecnología Sur', 'Auditoría contable', 'Auditoría', 'Diego Gómez', 11.0, 1400, 0.08, 1010, 'Transferencia', 30, '2026-02-22', '2026-03-24'),
  ('SV-0119', '2026-01-23', 'Estudio Jurídico Silva', 'Gestión ante organismos', 'Trámites', 'Ana López', 11.5, 650, 0.11, 300, 'Débito automático', 45, '2026-03-09', '2026-04-23'),
  ('SV-0016', '2026-01-26', 'Importadora Brasil', 'Apertura de empresa', 'Societario', 'Elena Ramos', 10.0, 1250, 0.05, 1000, 'Tarjeta', 15, '2026-02-10', '2026-02-25'),
  ('SV-0111', '2026-01-27', 'Panadería La Familia', 'Auditoría contable', 'Auditoría', 'Diego Gómez', 11.0, 1400, 0.08, 1010, 'Débito automático', 45, '2026-03-13', '2026-04-27'),
  ('SV-0021', '2026-01-28', 'Constructora Horizonte', 'Declaración de impuestos', 'Impuestos', 'Ana López', 10.5, 1100, 0.03, 800, 'Tarjeta', 15, '2026-02-12', '2026-02-27'),
  ('SV-0143', '2026-01-28', 'Distribuidora Unión', 'Declaración de impuestos', 'Impuestos', 'Diego Gómez', 9.0, 1100, 0.03, 800, 'Transferencia', 30, '2026-02-27', '2026-03-29'),
  ('SV-0033', '2026-01-30', 'Ferretería Central', 'Liquidación de sueldos', 'Laboral', 'Elena Ramos', 10.5, 750, 0.05, 500, 'Débito automático', 45, '2026-03-16', '2026-04-30'),
  ('SV-0037', '2026-02-03', 'Importadora Brasil', 'Declaración de impuestos', 'Impuestos', 'Bruno Pérez', 9.5, 1100, 0.03, 800, 'Tarjeta', 15, '2026-02-18', '2026-03-05'),
  ('SV-0030', '2026-02-08', 'Importadora Brasil', 'Asesoría financiera', 'Consultoría', 'Elena Ramos', 11.0, 1500, 0.1, 900, 'Efectivo', 0, '2026-02-08', '2026-02-08'),
  ('SV-0046', '2026-02-10', 'Distribuidora Unión', 'Apertura de empresa', 'Societario', 'Carla Silva', 9.0, 1250, 0.05, 1000, 'Efectivo', 0, '2026-02-10', '2026-02-10'),
  ('SV-0080', '2026-02-10', 'Comercial Rivera', 'Gestión ante organismos', 'Trámites', 'Elena Ramos', 8.5, 650, 0.11, 300, 'Débito automático', 45, '2026-03-27', '2026-05-11'),
  ('SV-0042', '2026-02-12', 'Hotel Frontera', 'Asesoría financiera', 'Consultoría', 'Ana López', 8.0, 1500, 0.1, 900, 'Transferencia', 30, '2026-03-14', '2026-04-13'),
  ('SV-0048', '2026-02-12', 'Distribuidora Unión', 'Gestión ante organismos', 'Trámites', 'Ana López', 11.0, 650, 0.11, 300, 'Efectivo', 0, '2026-02-12', '2026-02-12'),
  ('SV-0106', '2026-02-14', 'Clínica del Parque', 'Declaración de impuestos', 'Impuestos', 'Bruno Pérez', 10.5, 1100, 0.03, 800, 'Efectivo', 0, '2026-02-14', '2026-02-14'),
  ('SV-0029', '2026-02-18', 'Estudio Jurídico Silva', 'Contabilidad mensual', 'Contabilidad', 'Diego Gómez', 9.5, 850, 0.07, 600, 'Tarjeta', 15, '2026-03-05', '2026-03-20'),
  ('SV-0109', '2026-02-18', 'Tecnología Sur', 'Auditoría contable', 'Auditoría', 'Bruno Pérez', 8.0, 1400, 0.08, 1010, 'Efectivo', 0, '2026-02-18', '2026-02-18'),
  ('SV-0136', '2026-02-20', 'Distribuidora Unión', 'Apertura de empresa', 'Societario', 'Elena Ramos', 10.5, 1250, 0.05, 1000, 'Tarjeta', 15, '2026-03-07', '2026-03-22'),
  ('SV-0149', '2026-02-21', 'Agropecuaria del Este', 'Declaración de impuestos', 'Impuestos', 'Elena Ramos', 9.5, 1100, 0.03, 800, 'Transferencia', 30, '2026-03-23', '2026-04-22'),
  ('SV-0079', '2026-02-24', 'Agropecuaria del Este', 'Gestión ante organismos', 'Trámites', 'Elena Ramos', 9.5, 650, 0.11, 300, 'Transferencia', 30, '2026-03-26', '2026-04-25'),
  ('SV-0145', '2026-02-25', 'Importadora Brasil', 'Gestión ante organismos', 'Trámites', 'Ana López', 9.5, 650, 0.11, 300, 'Efectivo', 0, '2026-02-25', '2026-02-25'),
  ('SV-0085', '2026-02-26', 'Comercial Rivera', 'Apertura de empresa', 'Societario', 'Carla Silva', 10.5, 1250, 0.05, 1000, 'Transferencia', 30, '2026-03-28', '2026-04-27'),
  ('SV-0110', '2026-02-27', 'Constructora Horizonte', 'Apertura de empresa', 'Societario', 'Carla Silva', 11.0, 1250, 0.05, 1000, 'Débito automático', 45, '2026-04-13', '2026-05-28'),
  ('SV-0018', '2026-03-01', 'Hotel Frontera', 'Apertura de empresa', 'Societario', 'Diego Gómez', 10.0, 1250, 0.05, 1000, 'Transferencia', 30, '2026-03-31', '2026-04-30'),
  ('SV-0013', '2026-03-02', 'Constructora Horizonte', 'Liquidación de sueldos', 'Laboral', 'Diego Gómez', 11.5, 750, 0.05, 500, 'Tarjeta', 15, '2026-03-17', '2026-04-01'),
  ('SV-0122', '2026-03-04', 'Agropecuaria del Este', 'Liquidación de sueldos', 'Laboral', 'Ana López', 10.0, 750, 0.05, 500, 'Débito automático', 45, '2026-04-18', '2026-06-02'),
  ('SV-0088', '2026-03-06', 'Panadería La Familia', 'Auditoría contable', 'Auditoría', 'Carla Silva', 9.0, 1400, 0.08, 1010, 'Transferencia', 30, '2026-04-05', '2026-05-05'),
  ('SV-0035', '2026-03-07', 'Panadería La Familia', 'Contabilidad mensual', 'Contabilidad', 'Bruno Pérez', 8.0, 850, 0.07, 600, 'Efectivo', 0, '2026-03-07', '2026-03-07'),
  ('SV-0084', '2026-03-07', 'Clínica del Parque', 'Declaración de impuestos', 'Impuestos', 'Elena Ramos', 11.5, 1100, 0.03, 800, 'Débito automático', 45, '2026-04-21', '2026-06-05'),
  ('SV-0058', '2026-03-08', 'Agropecuaria del Este', 'Auditoría contable', 'Auditoría', 'Elena Ramos', 10.5, 1400, 0.08, 1010, 'Transferencia', 30, '2026-04-07', '2026-05-07'),
  ('SV-0082', '2026-03-09', 'Distribuidora Unión', 'Apertura de empresa', 'Societario', 'Elena Ramos', 10.5, 1250, 0.05, 1000, 'Débito automático', 45, '2026-04-23', '2026-06-07'),
  ('SV-0077', '2026-03-09', 'Estudio Jurídico Silva', 'Asesoría financiera', 'Consultoría', 'Ana López', 10.0, 1500, 0.1, 900, 'Débito automático', 45, '2026-04-23', '2026-06-07'),
  ('SV-0092', '2026-03-09', 'Clínica del Parque', 'Declaración de impuestos', 'Impuestos', 'Bruno Pérez', 10.0, 1100, 0.03, 800, 'Transferencia', 30, '2026-04-08', '2026-05-08'),
  ('SV-0075', '2026-03-10', 'Agropecuaria del Este', 'Apertura de empresa', 'Societario', 'Diego Gómez', 12.0, 1250, 0.05, 1000, 'Transferencia', 30, '2026-04-09', '2026-05-09'),
  ('SV-0066', '2026-03-10', 'Distribuidora Unión', 'Declaración de impuestos', 'Impuestos', 'Ana López', 8.0, 1100, 0.03, 800, 'Débito automático', 45, '2026-04-24', '2026-06-08'),
  ('SV-0114', '2026-03-10', 'Panadería La Familia', 'Contabilidad mensual', 'Contabilidad', 'Bruno Pérez', 8.5, 850, 0.07, 600, 'Efectivo', 0, '2026-03-10', '2026-03-10'),
  ('SV-0064', '2026-03-11', 'Tecnología Sur', 'Contabilidad mensual', 'Contabilidad', 'Carla Silva', 10.0, 850, 0.07, 600, 'Tarjeta', 15, '2026-03-26', '2026-04-10'),
  ('SV-0140', '2026-03-11', 'Panadería La Familia', 'Auditoría contable', 'Auditoría', 'Ana López', 11.0, 1400, 0.08, 1010, 'Tarjeta', 15, '2026-03-26', '2026-04-10'),
  ('SV-0117', '2026-03-13', 'Distribuidora Unión', 'Contabilidad mensual', 'Contabilidad', 'Ana López', 8.5, 850, 0.07, 600, 'Tarjeta', 15, '2026-03-28', '2026-04-12'),
  ('SV-0005', '2026-03-14', 'Constructora Horizonte', 'Apertura de empresa', 'Societario', 'Carla Silva', 8.5, 1250, 0.05, 1000, 'Débito automático', 45, '2026-04-28', '2026-06-12'),
  ('SV-0023', '2026-03-15', 'Hotel Frontera', 'Declaración de impuestos', 'Impuestos', 'Elena Ramos', 8.0, 1100, 0.03, 800, 'Tarjeta', 15, '2026-03-30', '2026-04-14'),
  ('SV-0045', '2026-03-17', 'Estudio Jurídico Silva', 'Liquidación de sueldos', 'Laboral', 'Ana López', 11.0, 750, 0.05, 500, 'Efectivo', 0, '2026-03-17', '2026-03-17'),
  ('SV-0093', '2026-03-21', 'Importadora Brasil', 'Contabilidad mensual', 'Contabilidad', 'Carla Silva', 11.0, 850, 0.07, 600, 'Efectivo', 0, '2026-03-21', '2026-03-21'),
  ('SV-0102', '2026-03-21', 'Constructora Horizonte', 'Contabilidad mensual', 'Contabilidad', 'Ana López', 8.0, 850, 0.07, 600, 'Tarjeta', 15, '2026-04-05', '2026-04-20'),
  ('SV-0052', '2026-03-26', 'Importadora Brasil', 'Auditoría contable', 'Auditoría', 'Elena Ramos', 12.0, 1400, 0.08, 1010, 'Débito automático', 45, '2026-05-10', '2026-06-24'),
  ('SV-0055', '2026-03-26', 'Panadería La Familia', 'Contabilidad mensual', 'Contabilidad', 'Elena Ramos', 11.0, 850, 0.07, 600, 'Débito automático', 45, '2026-05-10', '2026-06-24'),
  ('SV-0020', '2026-03-27', 'Ferretería Central', 'Contabilidad mensual', 'Contabilidad', 'Carla Silva', 8.5, 850, 0.07, 600, 'Tarjeta', 15, '2026-04-11', '2026-04-26'),
  ('SV-0010', '2026-03-28', 'Tecnología Sur', 'Contabilidad mensual', 'Contabilidad', 'Ana López', 11.0, 850, 0.07, 600, 'Transferencia', 30, '2026-04-27', '2026-05-27'),
  ('SV-0008', '2026-03-29', 'Agropecuaria del Este', 'Asesoría financiera', 'Consultoría', 'Ana López', 12.0, 1500, 0.1, 900, 'Tarjeta', 15, '2026-04-13', '2026-04-28'),
  ('SV-0076', '2026-03-29', 'Comercial Rivera', 'Liquidación de sueldos', 'Laboral', 'Ana López', 8.5, 750, 0.05, 500, 'Tarjeta', 15, '2026-04-13', '2026-04-28'),
  ('SV-0126', '2026-04-01', 'Agropecuaria del Este', 'Certificación de ingresos', 'Certificaciones', 'Carla Silva', 11.5, 950, 0.1, 620, 'Tarjeta', 15, '2026-04-16', '2026-05-01'),
  ('SV-0022', '2026-04-02', 'Ferretería Central', 'Declaración de impuestos', 'Impuestos', 'Elena Ramos', 10.0, 1100, 0.03, 800, 'Transferencia', 30, '2026-05-02', '2026-06-01'),
  ('SV-0098', '2026-04-02', 'Constructora Horizonte', 'Apertura de empresa', 'Societario', 'Elena Ramos', 10.5, 1250, 0.05, 1000, 'Transferencia', 30, '2026-05-02', '2026-06-01'),
  ('SV-0068', '2026-04-03', 'Distribuidora Unión', 'Certificación de ingresos', 'Certificaciones', 'Diego Gómez', 9.0, 950, 0.1, 620, 'Tarjeta', 15, '2026-04-18', '2026-05-03'),
  ('SV-0103', '2026-04-04', 'Hotel Frontera', 'Apertura de empresa', 'Societario', 'Carla Silva', 9.0, 1250, 0.05, 1000, 'Efectivo', 0, '2026-04-04', '2026-04-04'),
  ('SV-0057', '2026-04-06', 'Hotel Frontera', 'Contabilidad mensual', 'Contabilidad', 'Elena Ramos', 8.0, 850, 0.07, 600, 'Efectivo', 0, '2026-04-06', '2026-04-06'),
  ('SV-0130', '2026-04-06', 'Ferretería Central', 'Declaración de impuestos', 'Impuestos', 'Ana López', 11.5, 1100, 0.03, 800, 'Transferencia', 30, '2026-05-06', '2026-06-05'),
  ('SV-0026', '2026-04-08', 'Clínica del Parque', 'Liquidación de sueldos', 'Laboral', 'Elena Ramos', 8.0, 750, 0.05, 500, 'Transferencia', 30, '2026-05-08', '2026-06-07'),
  ('SV-0089', '2026-04-08', 'Agropecuaria del Este', 'Gestión ante organismos', 'Trámites', 'Ana López', 9.0, 650, 0.11, 300, 'Tarjeta', 15, '2026-04-23', '2026-05-08'),
  ('SV-0034', '2026-04-10', 'Transportes del Norte', 'Declaración de impuestos', 'Impuestos', 'Carla Silva', 9.5, 1100, 0.03, 800, 'Tarjeta', 15, '2026-04-25', '2026-05-10'),
  ('SV-0038', '2026-04-12', 'Distribuidora Unión', 'Asesoría financiera', 'Consultoría', 'Ana López', 10.0, 1500, 0.1, 900, 'Tarjeta', 15, '2026-04-27', '2026-05-12'),
  ('SV-0054', '2026-04-13', 'Agropecuaria del Este', 'Declaración de impuestos', 'Impuestos', 'Carla Silva', 11.5, 1100, 0.03, 800, 'Tarjeta', 15, '2026-04-28', '2026-05-13'),
  ('SV-0044', '2026-04-19', 'Transportes del Norte', 'Contabilidad mensual', 'Contabilidad', 'Bruno Pérez', 10.5, 850, 0.07, 600, 'Tarjeta', 15, '2026-05-04', '2026-05-19'),
  ('SV-0087', '2026-04-24', 'Comercial Rivera', 'Asesoría financiera', 'Consultoría', 'Carla Silva', 8.0, 1500, 0.1, 900, 'Débito automático', 45, '2026-06-08', '2026-07-23'),
  ('SV-0133', '2026-04-25', 'Ferretería Central', 'Contabilidad mensual', 'Contabilidad', 'Diego Gómez', 8.0, 850, 0.07, 600, 'Tarjeta', 15, '2026-05-10', '2026-05-25'),
  ('SV-0011', '2026-04-26', 'Panadería La Familia', 'Certificación de ingresos', 'Certificaciones', 'Carla Silva', 10.0, 950, 0.1, 620, 'Tarjeta', 15, '2026-05-11', '2026-05-26'),
  ('SV-0097', '2026-04-26', 'Tecnología Sur', 'Apertura de empresa', 'Societario', 'Elena Ramos', 11.5, 1250, 0.05, 1000, 'Tarjeta', 15, '2026-05-11', '2026-05-26'),
  ('SV-0112', '2026-04-30', 'Panadería La Familia', 'Gestión ante organismos', 'Trámites', 'Elena Ramos', 12.0, 650, 0.11, 300, 'Transferencia', 30, '2026-05-30', '2026-06-29'),
  ('SV-0060', '2026-05-02', 'Panadería La Familia', 'Certificación de ingresos', 'Certificaciones', 'Carla Silva', 10.5, 950, 0.1, 620, 'Tarjeta', 15, '2026-05-17', '2026-06-01'),
  ('SV-0131', '2026-05-02', 'Panadería La Familia', 'Gestión ante organismos', 'Trámites', 'Diego Gómez', 8.0, 650, 0.11, 300, 'Transferencia', 30, '2026-06-01', '2026-07-01'),
  ('SV-0047', '2026-05-03', 'Panadería La Familia', 'Declaración de impuestos', 'Impuestos', 'Ana López', 9.0, 1100, 0.03, 800, 'Transferencia', 30, '2026-06-02', '2026-07-02'),
  ('SV-0099', '2026-05-05', 'Clínica del Parque', 'Liquidación de sueldos', 'Laboral', 'Diego Gómez', 10.5, 750, 0.05, 500, 'Transferencia', 30, '2026-06-04', '2026-07-04'),
  ('SV-0074', '2026-05-09', 'Estudio Jurídico Silva', 'Certificación de ingresos', 'Certificaciones', 'Diego Gómez', 9.5, 950, 0.1, 620, 'Débito automático', 45, '2026-06-23', '2026-08-07'),
  ('SV-0024', '2026-05-11', 'Clínica del Parque', 'Gestión ante organismos', 'Trámites', 'Bruno Pérez', 10.0, 650, 0.11, 300, 'Tarjeta', 15, '2026-05-26', '2026-06-10'),
  ('SV-0043', '2026-05-12', 'Clínica del Parque', 'Certificación de ingresos', 'Certificaciones', 'Carla Silva', 10.0, 950, 0.1, 620, 'Efectivo', 0, '2026-05-12', '2026-05-12'),
  ('SV-0094', '2026-05-12', 'Agropecuaria del Este', 'Liquidación de sueldos', 'Laboral', 'Bruno Pérez', 8.5, 750, 0.05, 500, 'Efectivo', 0, '2026-05-12', '2026-05-12'),
  ('SV-0142', '2026-05-14', 'Distribuidora Unión', 'Gestión ante organismos', 'Trámites', 'Bruno Pérez', 12.0, 650, 0.11, 300, 'Transferencia', 30, '2026-06-13', '2026-07-13'),
  ('SV-0031', '2026-05-15', 'Agropecuaria del Este', 'Liquidación de sueldos', 'Laboral', 'Bruno Pérez', 11.0, 750, 0.05, 500, 'Transferencia', 30, '2026-06-14', '2026-07-14'),
  ('SV-0086', '2026-05-15', 'Agropecuaria del Este', 'Declaración de impuestos', 'Impuestos', 'Carla Silva', 10.5, 1100, 0.03, 800, 'Transferencia', 30, '2026-06-14', '2026-07-14'),
  ('SV-0027', '2026-05-18', 'Hotel Frontera', 'Liquidación de sueldos', 'Laboral', 'Bruno Pérez', 8.5, 750, 0.05, 500, 'Débito automático', 45, '2026-07-02', '2026-08-16'),
  ('SV-0004', '2026-05-19', 'Panadería La Familia', 'Auditoría contable', 'Auditoría', 'Ana López', 10.0, 1400, 0.08, 1010, 'Tarjeta', 15, '2026-06-03', '2026-06-18'),
  ('SV-0019', '2026-05-22', 'Comercial Rivera', 'Apertura de empresa', 'Societario', 'Bruno Pérez', 11.0, 1250, 0.05, 1000, 'Efectivo', 0, '2026-05-22', '2026-05-22'),
  ('SV-0118', '2026-05-22', 'Transportes del Norte', 'Gestión ante organismos', 'Trámites', 'Elena Ramos', 9.0, 650, 0.11, 300, 'Transferencia', 30, '2026-06-21', '2026-07-21'),
  ('SV-0072', '2026-05-24', 'Clínica del Parque', 'Apertura de empresa', 'Societario', 'Bruno Pérez', 10.0, 1250, 0.05, 1000, 'Efectivo', 0, '2026-05-24', '2026-05-24'),
  ('SV-0091', '2026-05-24', 'Estudio Jurídico Silva', 'Liquidación de sueldos', 'Laboral', 'Carla Silva', 10.5, 750, 0.05, 500, 'Débito automático', 45, '2026-07-08', '2026-08-22'),
  ('SV-0101', '2026-05-24', 'Agropecuaria del Este', 'Declaración de impuestos', 'Impuestos', 'Elena Ramos', 12.0, 1100, 0.03, 800, 'Débito automático', 45, '2026-07-08', '2026-08-22'),
  ('SV-0028', '2026-05-28', 'Transportes del Norte', 'Asesoría financiera', 'Consultoría', 'Ana López', 9.0, 1500, 0.1, 900, 'Débito automático', 45, '2026-07-12', '2026-08-26'),
  ('SV-0061', '2026-05-28', 'Constructora Horizonte', 'Apertura de empresa', 'Societario', 'Ana López', 9.0, 1250, 0.05, 1000, 'Transferencia', 30, '2026-06-27', '2026-07-27'),
  ('SV-0141', '2026-05-28', 'Hotel Frontera', 'Certificación de ingresos', 'Certificaciones', 'Elena Ramos', 9.0, 950, 0.1, 620, 'Efectivo', 0, '2026-05-28', '2026-05-28'),
  ('SV-0150', '2026-05-29', 'Constructora Horizonte', 'Liquidación de sueldos', 'Laboral', 'Carla Silva', 12.0, 750, 0.05, 500, 'Débito automático', 45, '2026-07-13', '2026-08-27'),
  ('SV-0137', '2026-05-30', 'Importadora Brasil', 'Asesoría financiera', 'Consultoría', 'Diego Gómez', 12.0, 1500, 0.1, 900, 'Débito automático', 45, '2026-07-14', '2026-08-28'),
  ('SV-0067', '2026-05-31', 'Comercial Rivera', 'Liquidación de sueldos', 'Laboral', 'Diego Gómez', 10.0, 750, 0.05, 500, 'Transferencia', 30, '2026-06-30', '2026-07-30'),
  ('SV-0062', '2026-06-01', 'Distribuidora Unión', 'Contabilidad mensual', 'Contabilidad', 'Elena Ramos', 8.5, 850, 0.07, 600, 'Tarjeta', 15, '2026-06-16', '2026-07-01'),
  ('SV-0014', '2026-06-02', 'Constructora Horizonte', 'Gestión ante organismos', 'Trámites', 'Carla Silva', 12.0, 650, 0.11, 300, 'Tarjeta', 15, '2026-06-17', '2026-07-02'),
  ('SV-0124', '2026-06-02', 'Hotel Frontera', 'Certificación de ingresos', 'Certificaciones', 'Ana López', 11.5, 950, 0.1, 620, 'Débito automático', 45, '2026-07-17', '2026-08-31'),
  ('SV-0123', '2026-06-06', 'Estudio Jurídico Silva', 'Asesoría financiera', 'Consultoría', 'Elena Ramos', 11.5, 1500, 0.1, 900, 'Transferencia', 30, '2026-07-06', '2026-08-05'),
  ('SV-0135', '2026-06-07', 'Estudio Jurídico Silva', 'Certificación de ingresos', 'Certificaciones', 'Elena Ramos', 10.0, 950, 0.1, 620, 'Efectivo', 0, '2026-06-07', '2026-06-07'),
  ('SV-0025', '2026-06-10', 'Panadería La Familia', 'Declaración de impuestos', 'Impuestos', 'Elena Ramos', 9.0, 1100, 0.03, 800, 'Tarjeta', 15, '2026-06-25', '2026-07-10'),
  ('SV-0147', '2026-06-10', 'Distribuidora Unión', 'Certificación de ingresos', 'Certificaciones', 'Carla Silva', 9.0, 950, 0.1, 620, 'Débito automático', 45, '2026-07-25', '2026-09-08'),
  ('SV-0146', '2026-06-11', 'Importadora Brasil', 'Liquidación de sueldos', 'Laboral', 'Elena Ramos', 8.5, 750, 0.05, 500, 'Transferencia', 30, '2026-07-11', '2026-08-10'),
  ('SV-0007', '2026-06-14', 'Distribuidora Unión', 'Asesoría financiera', 'Consultoría', 'Bruno Pérez', 10.5, 1500, 0.1, 900, 'Transferencia', 30, '2026-07-14', '2026-08-13'),
  ('SV-0065', '2026-06-14', 'Constructora Horizonte', 'Apertura de empresa', 'Societario', 'Elena Ramos', 11.0, 1250, 0.05, 1000, 'Efectivo', 0, '2026-06-14', '2026-06-14'),
  ('SV-0036', '2026-06-15', 'Importadora Brasil', 'Auditoría contable', 'Auditoría', 'Elena Ramos', 9.5, 1400, 0.08, 1010, 'Tarjeta', 15, '2026-06-30', '2026-07-15'),
  ('SV-0113', '2026-06-15', 'Transportes del Norte', 'Gestión ante organismos', 'Trámites', 'Diego Gómez', 8.0, 650, 0.11, 300, 'Efectivo', 0, '2026-06-15', '2026-06-15'),
  ('SV-0116', '2026-06-16', 'Tecnología Sur', 'Contabilidad mensual', 'Contabilidad', 'Carla Silva', 10.5, 850, 0.07, 600, 'Tarjeta', 15, '2026-07-01', '2026-07-16'),
  ('SV-0056', '2026-06-17', 'Ferretería Central', 'Auditoría contable', 'Auditoría', 'Diego Gómez', 9.5, 1400, 0.08, 1010, 'Transferencia', 30, '2026-07-17', '2026-08-16'),
  ('SV-0050', '2026-06-18', 'Estudio Jurídico Silva', 'Liquidación de sueldos', 'Laboral', 'Bruno Pérez', 9.0, 750, 0.05, 500, 'Transferencia', 30, '2026-07-18', '2026-08-17'),
  ('SV-0121', '2026-06-18', 'Comercial Rivera', 'Liquidación de sueldos', 'Laboral', 'Ana López', 11.5, 750, 0.05, 500, 'Transferencia', 30, '2026-07-18', '2026-08-17'),
  ('SV-0006', '2026-06-21', 'Clínica del Parque', 'Declaración de impuestos', 'Impuestos', 'Elena Ramos', 10.0, 1100, 0.03, 800, 'Tarjeta', 15, '2026-07-06', '2026-07-21'),
  ('SV-0040', '2026-06-22', 'Estudio Jurídico Silva', 'Asesoría financiera', 'Consultoría', 'Carla Silva', 9.0, 1500, 0.1, 900, 'Transferencia', 30, '2026-07-22', '2026-08-21'),
  ('SV-0100', '2026-06-22', 'Distribuidora Unión', 'Apertura de empresa', 'Societario', 'Bruno Pérez', 12.0, 1250, 0.05, 1000, 'Tarjeta', 15, '2026-07-07', '2026-07-22'),
  ('SV-0107', '2026-06-22', 'Estudio Jurídico Silva', 'Gestión ante organismos', 'Trámites', 'Elena Ramos', 9.5, 650, 0.11, 300, 'Débito automático', 45, '2026-08-06', '2026-09-20'),
  ('SV-0041', '2026-06-23', 'Constructora Horizonte', 'Asesoría financiera', 'Consultoría', 'Diego Gómez', 9.0, 1500, 0.1, 900, 'Débito automático', 45, '2026-08-07', '2026-09-21'),
  ('SV-0003', '2026-06-24', 'Clínica del Parque', 'Apertura de empresa', 'Societario', 'Ana López', 10.0, 1250, 0.05, 1000, 'Transferencia', 30, '2026-07-24', '2026-08-23'),
  ('SV-0115', '2026-06-24', 'Clínica del Parque', 'Liquidación de sueldos', 'Laboral', 'Diego Gómez', 9.5, 750, 0.05, 500, 'Transferencia', 30, '2026-07-24', '2026-08-23'),
  ('SV-0129', '2026-06-24', 'Distribuidora Unión', 'Declaración de impuestos', 'Impuestos', 'Ana López', 8.5, 1100, 0.03, 800, 'Débito automático', 45, '2026-08-08', '2026-09-22'),
  ('SV-0069', '2026-06-27', 'Agropecuaria del Este', 'Gestión ante organismos', 'Trámites', 'Carla Silva', 9.5, 650, 0.11, 300, 'Efectivo', 0, '2026-06-27', '2026-06-27'),
  ('SV-0138', '2026-06-29', 'Agropecuaria del Este', 'Asesoría financiera', 'Consultoría', 'Diego Gómez', 10.0, 1500, 0.1, 900, 'Transferencia', 30, '2026-07-29', '2026-08-28'),
  ('SV-0070', '2026-06-30', 'Panadería La Familia', 'Auditoría contable', 'Auditoría', 'Elena Ramos', 9.5, 1400, 0.08, 1010, 'Efectivo', 0, '2026-06-30', '2026-06-30'),
  ('SV-0001', '2026-07-02', 'Tecnología Sur', 'Certificación de ingresos', 'Certificaciones', 'Bruno Pérez', 9.0, 950, 0.1, 620, 'Transferencia', 30, '2026-08-01', '2026-08-31'),
  ('SV-0139', '2026-07-03', 'Importadora Brasil', 'Contabilidad mensual', 'Contabilidad', 'Ana López', 11.0, 850, 0.07, 600, 'Débito automático', 45, '2026-08-17', '2026-10-01'),
  ('SV-0039', '2026-07-04', 'Tecnología Sur', 'Declaración de impuestos', 'Impuestos', 'Carla Silva', 8.0, 1100, 0.03, 800, 'Transferencia', 30, '2026-08-03', '2026-09-02'),
  ('SV-0059', '2026-07-04', 'Panadería La Familia', 'Gestión ante organismos', 'Trámites', 'Bruno Pérez', 10.0, 650, 0.11, 300, 'Efectivo', 0, '2026-07-04', '2026-07-04'),
  ('SV-0148', '2026-07-04', 'Tecnología Sur', 'Auditoría contable', 'Auditoría', 'Bruno Pérez', 10.0, 1400, 0.08, 1010, 'Tarjeta', 15, '2026-07-19', '2026-08-03'),
  ('SV-0002', '2026-07-05', 'Clínica del Parque', 'Liquidación de sueldos', 'Laboral', 'Diego Gómez', 9.5, 750, 0.05, 500, 'Efectivo', 0, '2026-07-05', '2026-07-05'),
  ('SV-0049', '2026-07-05', 'Panadería La Familia', 'Asesoría financiera', 'Consultoría', 'Ana López', 11.5, 1500, 0.1, 900, 'Transferencia', 30, '2026-08-04', '2026-09-03'),
  ('SV-0073', '2026-07-05', 'Constructora Horizonte', 'Apertura de empresa', 'Societario', 'Diego Gómez', 11.5, 1250, 0.05, 1000, 'Tarjeta', 15, '2026-07-20', '2026-08-04'),
  ('SV-0120', '2026-07-07', 'Clínica del Parque', 'Declaración de impuestos', 'Impuestos', 'Ana López', 9.5, 1100, 0.03, 800, 'Transferencia', 30, '2026-08-06', '2026-09-05'),
  ('SV-0108', '2026-07-08', 'Transportes del Norte', 'Gestión ante organismos', 'Trámites', 'Carla Silva', 10.0, 650, 0.11, 300, 'Débito automático', 45, '2026-08-22', '2026-10-06'),
  ('SV-0104', '2026-07-10', 'Distribuidora Unión', 'Apertura de empresa', 'Societario', 'Ana López', 9.5, 1250, 0.05, 1000, 'Débito automático', 45, '2026-08-24', '2026-10-08'),
  ('SV-0017', '2026-07-14', 'Importadora Brasil', 'Gestión ante organismos', 'Trámites', 'Bruno Pérez', 10.5, 650, 0.11, 300, 'Efectivo', 0, '2026-07-14', '2026-07-14'),
  ('SV-0051', '2026-07-14', 'Ferretería Central', 'Auditoría contable', 'Auditoría', 'Carla Silva', 10.5, 1400, 0.08, 1010, 'Efectivo', 0, '2026-07-14', '2026-07-14'),
  ('SV-0078', '2026-07-15', 'Clínica del Parque', 'Contabilidad mensual', 'Contabilidad', 'Carla Silva', 12.0, 850, 0.07, 600, 'Transferencia', 30, '2026-08-14', '2026-09-13'),
  ('SV-0105', '2026-07-17', 'Distribuidora Unión', 'Declaración de impuestos', 'Impuestos', 'Diego Gómez', 8.5, 1100, 0.03, 800, 'Débito automático', 45, '2026-08-31', '2026-10-15'),
  ('SV-0053', '2026-07-19', 'Comercial Rivera', 'Apertura de empresa', 'Societario', 'Diego Gómez', 9.5, 1250, 0.05, 1000, 'Transferencia', 30, '2026-08-18', '2026-09-17'),
  ('SV-0012', '2026-07-20', 'Transportes del Norte', 'Asesoría financiera', 'Consultoría', 'Elena Ramos', 9.5, 1500, 0.1, 900, 'Transferencia', 30, '2026-08-19', '2026-09-18'),
  ('SV-0032', '2026-07-20', 'Transportes del Norte', 'Apertura de empresa', 'Societario', 'Elena Ramos', 8.5, 1250, 0.05, 1000, 'Débito automático', 45, '2026-09-03', '2026-10-18'),
  ('SV-0125', '2026-07-22', 'Tecnología Sur', 'Gestión ante organismos', 'Trámites', 'Elena Ramos', 11.5, 650, 0.11, 300, 'Efectivo', 0, '2026-07-22', '2026-07-22'),
  ('SV-0144', '2026-07-23', 'Estudio Jurídico Silva', 'Auditoría contable', 'Auditoría', 'Elena Ramos', 10.0, 1400, 0.08, 1010, 'Efectivo', 0, '2026-07-23', '2026-07-23'),
  ('SV-0009', '2026-07-27', 'Constructora Horizonte', 'Certificación de ingresos', 'Certificaciones', 'Diego Gómez', 8.5, 950, 0.1, 620, 'Débito automático', 45, '2026-09-10', '2026-10-25'),
  ('SV-0127', '2026-07-28', 'Transportes del Norte', 'Contabilidad mensual', 'Contabilidad', 'Diego Gómez', 10.0, 850, 0.07, 600, 'Tarjeta', 15, '2026-08-12', '2026-08-27')
) as v(codigo, fecha_emision, cliente, servicio, area, responsable, horas, valor_hora_venta, descuento, costo_hora, forma_pago, plazo_dias, fecha_vencimiento, fecha_cobro)
where not exists (select 1 from public.ventas);
