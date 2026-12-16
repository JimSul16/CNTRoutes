-- =====================================================================
-- CNT Routes · Esquema de base de datos (Supabase / Postgres)
-- Ejecutar completo en: Supabase > SQL Editor > New query > Run
-- No usa Supabase Auth: los 2 usuarios viven en la tabla `usuarios` y la
-- sesión se valida con la función `iniciar_sesion` (el PIN nunca se expone).
-- NOTA: políticas abiertas para el rol anon -> adecuado para un proyecto
-- académico/demo, NO para producción.
-- =====================================================================

create extension if not exists pgcrypto;

-- ---------- Usuarios (solo 2) ----------
create table if not exists public.usuarios (
  id      text primary key,
  nombre  text not null,
  rol     text not null check (rol in ('andinista', 'rescatista')),
  pin     text not null
);

insert into public.usuarios (id, nombre, rol, pin) values
  ('andinista',  'Andinista',  'andinista',  '1234'),
  ('rescatista', 'Rescatista', 'rescatista', '4321')
on conflict (id) do nothing;

-- ---------- Mensajes del chat (texto, sistema y alertas) ----------
create table if not exists public.mensajes (
  id          uuid primary key default gen_random_uuid(),
  usuario_id  text references public.usuarios(id),
  rol         text not null,
  contenido   text not null,
  tipo        text not null default 'texto' check (tipo in ('texto', 'sistema', 'alerta')),
  creado_en   timestamptz not null default now()
);

-- ---------- Posiciones enviadas por el andinista (cada 15 s) ----------
create table if not exists public.posiciones (
  id           uuid primary key default gen_random_uuid(),
  usuario_id   text not null references public.usuarios(id),
  latitud      double precision not null,
  longitud     double precision not null,
  precision_m  double precision,
  altitud      double precision,
  creado_en    timestamptz not null default now()
);
create index if not exists posiciones_usuario_fecha on public.posiciones (usuario_id, creado_en desc);

-- ---------- Eventos destacados ----------
-- tipos: ingreso, salida, permiso_concedido, permiso_denegado,
--        posible_caida, estoy_bien, caida_sin_respuesta
create table if not exists public.eventos (
  id          uuid primary key default gen_random_uuid(),
  tipo        text not null,
  usuario_id  text not null references public.usuarios(id),
  latitud     double precision,
  longitud    double precision,
  detalle     text,
  atendido    boolean not null default false,
  creado_en   timestamptz not null default now()
);

-- ---------- Mensajes del sistema (logs) ----------
create table if not exists public.logs (
  id          bigint generated always as identity primary key,
  nivel       text not null default 'info' check (nivel in ('info', 'aviso', 'error')),
  origen      text not null,
  mensaje     text not null,
  usuario_id  text,
  creado_en   timestamptz not null default now()
);

-- ---------- Refugios (coordenadas aproximadas) ----------
create table if not exists public.refugios (
  id         serial primary key,
  nombre     text not null unique,
  montana    text not null,
  latitud    double precision not null,
  longitud   double precision not null,
  altitud_m  int
);

insert into public.refugios (nombre, montana, latitud, longitud, altitud_m) values
  ('Refugio Whymper',            'Chimborazo', -1.4795, -78.8132, 5000),
  ('Refugio Carrel',             'Chimborazo', -1.4872, -78.8203, 4850),
  ('Refugio José Rivas',         'Cotopaxi',   -0.6640, -78.4390, 4864),
  ('Refugio Nuevos Horizontes',  'Iliniza',    -0.6680, -78.7150, 4740),
  ('Refugio Ruales-Oleas-Berge', 'Cayambe',     0.0130, -77.9970, 4600)
on conflict (nombre) do nothing;

-- ---------- Inicio de sesión sin Supabase Auth ----------
create or replace function public.iniciar_sesion(p_usuario text, p_pin text)
returns table (id text, nombre text, rol text)
language sql
security definer
set search_path = public
as $$
  select u.id, u.nombre, u.rol
  from public.usuarios u
  where u.id = p_usuario and u.pin = p_pin;
$$;

-- ---------- Permisos y RLS ----------
alter table public.usuarios   enable row level security;  -- sin políticas: solo vía RPC
alter table public.mensajes   enable row level security;
alter table public.posiciones enable row level security;
alter table public.eventos    enable row level security;
alter table public.logs       enable row level security;
alter table public.refugios   enable row level security;

grant usage on schema public to anon, authenticated;
revoke all on public.usuarios from anon, authenticated;
grant select, insert on public.mensajes, public.posiciones, public.eventos, public.logs to anon, authenticated;
grant update (atendido) on public.eventos to anon, authenticated;
grant select on public.refugios to anon, authenticated;
grant usage, select on all sequences in schema public to anon, authenticated;
grant execute on function public.iniciar_sesion(text, text) to anon, authenticated;

drop policy if exists "leer mensajes" on public.mensajes;
drop policy if exists "crear mensajes" on public.mensajes;
create policy "leer mensajes"  on public.mensajes for select to anon, authenticated using (true);
create policy "crear mensajes" on public.mensajes for insert to anon, authenticated with check (true);

drop policy if exists "leer posiciones" on public.posiciones;
drop policy if exists "crear posiciones" on public.posiciones;
create policy "leer posiciones"  on public.posiciones for select to anon, authenticated using (true);
create policy "crear posiciones" on public.posiciones for insert to anon, authenticated with check (true);

drop policy if exists "leer eventos" on public.eventos;
drop policy if exists "crear eventos" on public.eventos;
drop policy if exists "atender eventos" on public.eventos;
create policy "leer eventos"    on public.eventos for select to anon, authenticated using (true);
create policy "crear eventos"   on public.eventos for insert to anon, authenticated with check (true);
create policy "atender eventos" on public.eventos for update to anon, authenticated using (true) with check (true);

drop policy if exists "leer logs" on public.logs;
drop policy if exists "crear logs" on public.logs;
create policy "leer logs"  on public.logs for select to anon, authenticated using (true);
create policy "crear logs" on public.logs for insert to anon, authenticated with check (true);

drop policy if exists "leer refugios" on public.refugios;
create policy "leer refugios" on public.refugios for select to anon, authenticated using (true);

-- ---------- Realtime (chat, mapa, alertas y bitácora sin recargar) ----------
do $$
declare t text;
begin
  foreach t in array array['mensajes', 'posiciones', 'eventos', 'logs'] loop
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = t
    ) then
      execute format('alter publication supabase_realtime add table public.%I', t);
    end if;
  end loop;
end $$;
