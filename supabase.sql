-- =====================================================================
--  Bruh Button · Top global (Supabase)
--  Pega TODO este archivo en Supabase → SQL Editor → New query → Run.
--  Es seguro ejecutarlo más de una vez, y también sirve para ACTUALIZAR
--  si ya habías ejecutado una versión anterior.
-- =====================================================================

create table if not exists public.ranking (
  id          bigint generated always as identity primary key,
  name        text        not null check (char_length(name) between 1 and 12),
  score       integer     not null check (score >= 0),
  token_hash  text        not null unique,   -- hash de la "llave" privada del jugador (nunca se publica)
  updated_at  timestamptz not null default now()
);

-- Skin que usa cada jugador (se muestra en el Top)
alter table public.ranking add column if not exists skin text not null default 'sonisi';
do $$
begin
  if not exists (select 1 from pg_constraint where conname = 'ranking_skin_check') then
    alter table public.ranking add constraint ranking_skin_check check (skin ~ '^[a-z0-9_]{1,30}$');
  end if;
end $$;

create unique index if not exists ranking_name_key  on public.ranking (lower(name));
create index        if not exists ranking_score_idx on public.ranking (score desc, updated_at asc);

-- Nadie toca la tabla directamente: todo pasa por las 3 funciones de abajo.
alter table public.ranking enable row level security;
revoke all on public.ranking from anon, authenticated;

-- ---------------------------------------------------------------------
--  get_top: devuelve el Top (nombre, puntaje y skin)
-- ---------------------------------------------------------------------
drop function if exists public.get_top(integer);
create function public.get_top(p_limit integer default 10)
returns table (name text, score integer, skin text)
language sql
stable
security definer
set search_path = public
as $$
  select r.name, r.score, r.skin
  from public.ranking r
  order by r.score desc, r.updated_at asc
  limit least(greatest(coalesce(p_limit, 10), 1), 50);
$$;

-- ---------------------------------------------------------------------
--  submit_score: registra (1ª vez) o actualiza (siguientes) el puntaje.
--  Solo sube: guarda el MEJOR puntaje de cada jugador. La skin sí se
--  actualiza siempre.
--  estado: registrado | actualizado | sin_cambio | nombre_ocupado |
--          nombre_invalido | puntaje_invalido | token_invalido
-- ---------------------------------------------------------------------
drop function if exists public.submit_score(text, integer, text);
drop function if exists public.submit_score(text, integer, text, text);
create function public.submit_score(
  p_name  text,
  p_score integer,
  p_token text,
  p_skin  text default 'sonisi'
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_name   text := btrim(regexp_replace(coalesce(p_name, ''), '\s+', ' ', 'g'));
  v_skin   text := case when coalesce(p_skin, '') ~ '^[a-z0-9_]{1,30}$' then p_skin else 'sonisi' end;
  v_hash   text;
  r        public.ranking%rowtype;
  v_estado text;
  v_cambio boolean := false;
  v_puesto integer;
begin
  if char_length(v_name) < 1 or char_length(v_name) > 12 then
    return jsonb_build_object('estado', 'nombre_invalido');
  end if;
  if p_score is null or p_score < 1 or p_score > 100000000 then
    return jsonb_build_object('estado', 'puntaje_invalido');
  end if;
  if p_token is null or char_length(p_token) < 16 or char_length(p_token) > 128 then
    return jsonb_build_object('estado', 'token_invalido');
  end if;

  v_hash := encode(sha256(convert_to(p_token, 'UTF8')), 'hex');

  select * into r from public.ranking where token_hash = v_hash;

  if found then
    if p_score > r.score then
      -- supera su récord: sube puntaje y skin
      update public.ranking set score = p_score, skin = v_skin, updated_at = now()
       where id = r.id returning * into r;
      v_estado := 'actualizado';
    else
      -- no supera su récord: solo se actualiza la skin (sin mover su lugar en el Top)
      if r.skin <> v_skin then
        update public.ranking set skin = v_skin where id = r.id returning * into r;
        v_cambio := true;
      end if;
      v_estado := 'sin_cambio';
    end if;
  else
    begin
      insert into public.ranking (name, score, skin, token_hash)
      values (v_name, p_score, v_skin, v_hash)
      returning * into r;
      v_estado := 'registrado';
    exception when unique_violation then
      return jsonb_build_object('estado', 'nombre_ocupado');
    end;

    -- la tabla no crece sin límite: se conservan los 200 mejores
    delete from public.ranking
     where id in (select id from public.ranking
                   order by score desc, updated_at asc offset 200);
  end if;

  select count(*) + 1 into v_puesto
    from public.ranking x
   where x.score > r.score or (x.score = r.score and x.updated_at < r.updated_at);

  return jsonb_build_object('estado', v_estado, 'puesto', v_puesto, 'puntaje', r.score,
                            'skin', r.skin, 'skin_cambiada', v_cambio);
end;
$$;

-- ---------------------------------------------------------------------
--  delete_score: borra el registro del jugador (botón "Resetear")
-- ---------------------------------------------------------------------
create or replace function public.delete_score(p_token text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_hash text;
  v_n    integer;
begin
  if p_token is null or char_length(p_token) < 16 or char_length(p_token) > 128 then
    return jsonb_build_object('estado', 'token_invalido');
  end if;
  v_hash := encode(sha256(convert_to(p_token, 'UTF8')), 'hex');
  delete from public.ranking where token_hash = v_hash;
  get diagnostics v_n = row_count;
  return jsonb_build_object('estado', case when v_n > 0 then 'borrado' else 'no_existe' end);
end;
$$;

-- Permisos: el navegador (rol anon) solo puede llamar a estas 3 funciones.
revoke all on function public.get_top(integer)                          from public;
revoke all on function public.submit_score(text, integer, text, text)   from public;
revoke all on function public.delete_score(text)                        from public;
grant execute on function public.get_top(integer)                        to anon, authenticated;
grant execute on function public.submit_score(text, integer, text, text) to anon, authenticated;
grant execute on function public.delete_score(text)                      to anon, authenticated;
