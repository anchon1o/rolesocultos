-- Roles Ocultos · multidispositivo (proyecto Supabase "xogos", prefijo ro_)
-- Pegar entero en Supabase → SQL Editor → Run. Se puede ejecutar más de una vez.

create table if not exists ro_rooms(
  code text primary key,
  host_key uuid not null default gen_random_uuid(),
  game text,
  created_at timestamptz not null default now()
);
create table if not exists ro_seats(
  code text not null references ro_rooms(code) on delete cascade,
  seat int not null,
  name text not null,
  token uuid,
  claimed boolean not null default false,
  card jsonb,
  updated_at timestamptz not null default now(),
  primary key(code, seat)
);
-- Nadie puede leer ni escribir las tablas directamente: todo pasa por las funciones de abajo.
alter table ro_rooms enable row level security;
alter table ro_seats enable row level security;

create or replace function ro_create(p_game text)
returns table(code text, host_key uuid) language plpgsql security definer set search_path=public as $$
declare c text; abc text := 'ABCDEFGHJKLMNPQRSTUVWXYZ'; i int;
begin
  delete from ro_rooms where created_at < now() - interval '2 days';
  loop
    c := '';
    for i in 1..4 loop c := c || substr(abc, 1 + floor(random()*length(abc))::int, 1); end loop;
    exit when not exists(select 1 from ro_rooms r where r.code = c);
  end loop;
  insert into ro_rooms(code, game) values (c, p_game);
  return query select r.code, r.host_key from ro_rooms r where r.code = c;
end $$;

create or replace function ro_host_put(p_code text, p_key uuid, p_seats jsonb)
returns void language plpgsql security definer set search_path=public as $$
declare x jsonb; n int;
begin
  if not exists(select 1 from ro_rooms where code = p_code and host_key = p_key) then
    raise exception 'not host';
  end if;
  n := jsonb_array_length(p_seats);
  delete from ro_seats where code = p_code and seat >= n;
  for x in select * from jsonb_array_elements(p_seats) loop
    insert into ro_seats(code, seat, name, card, updated_at)
      values (p_code, (x->>'seat')::int, x->>'name', x->'card', now())
    on conflict (code, seat) do update set
      card = excluded.card,
      updated_at = now(),
      claimed = case when ro_seats.name = excluded.name then ro_seats.claimed else false end,
      token   = case when ro_seats.name = excluded.name then ro_seats.token else null end,
      name = excluded.name;
  end loop;
end $$;

create or replace function ro_room_seats(p_code text)
returns table(seat int, name text, claimed boolean) language sql security definer set search_path=public as $$
  select s.seat, s.name, s.claimed from ro_seats s where s.code = upper(p_code) order by s.seat;
$$;

create or replace function ro_claim(p_code text, p_seat int)
returns uuid language plpgsql security definer set search_path=public as $$
declare tk uuid := gen_random_uuid();
begin
  update ro_seats set claimed = true, token = tk
   where code = upper(p_code) and seat = p_seat and claimed = false;
  if found then return tk; end if;
  return null;
end $$;

create or replace function ro_card(p_code text, p_token uuid)
returns jsonb language sql security definer set search_path=public as $$
  select s.card from ro_seats s where s.code = upper(p_code) and s.token = p_token;
$$;

revoke all on ro_rooms, ro_seats from anon, authenticated;
grant execute on function ro_create(text), ro_host_put(text,uuid,jsonb), ro_room_seats(text), ro_claim(text,int), ro_card(text,uuid) to anon, authenticated;

-- ===== Versión 2: votos desde los móviles y vista de mesa =====
alter table ro_seats add column if not exists vote jsonb;
alter table ro_rooms add column if not exists pub text;

create or replace function ro_vote(p_code text, p_token uuid, p_poll text, p_v text)
returns void language sql security definer set search_path=public as $$
  update ro_seats set vote = jsonb_build_object('poll', p_poll, 'v', p_v)
   where code = upper(p_code) and token = p_token;
$$;

create or replace function ro_votes(p_code text, p_key uuid, p_poll text)
returns table(seat int, v text) language plpgsql security definer set search_path=public as $$
begin
  if not exists(select 1 from ro_rooms where code = p_code and host_key = p_key) then raise exception 'not host'; end if;
  return query select s.seat, s.vote->>'v' from ro_seats s where s.code = p_code and s.vote->>'poll' = p_poll;
end $$;

create or replace function ro_pub_put(p_code text, p_key uuid, p_html text)
returns void language plpgsql security definer set search_path=public as $$
begin
  update ro_rooms set pub = p_html where code = p_code and host_key = p_key;
end $$;

create or replace function ro_pub(p_code text)
returns text language sql security definer set search_path=public as $$
  select pub from ro_rooms where code = upper(p_code);
$$;

grant execute on function ro_vote(text,uuid,text,text), ro_votes(text,uuid,text), ro_pub_put(text,uuid,text), ro_pub(text) to anon, authenticated;

-- ===== Versión 3: liberar asientos =====
create or replace function ro_release(p_code text, p_token uuid)
returns void language sql security definer set search_path=public as $$
  update ro_seats set claimed = false, token = null, vote = null
   where code = upper(p_code) and token = p_token;
$$;
create or replace function ro_host_release(p_code text, p_key uuid, p_seat int)
returns void language plpgsql security definer set search_path=public as $$
begin
  if not exists(select 1 from ro_rooms where code = p_code and host_key = p_key) then raise exception 'not host'; end if;
  update ro_seats set claimed = false, token = null, vote = null where code = p_code and seat = p_seat;
end $$;
grant execute on function ro_release(text,uuid), ro_host_release(text,uuid,int) to anon, authenticated;
