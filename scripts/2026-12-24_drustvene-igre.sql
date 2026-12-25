-- Društvene igre (vlasnik 24.12.2026): Mafija, Dvostruki agent, Karavan, Jamb, Ne ljuti se čoveče, Na slovo na slovo, šah…
-- Pušteno na produkciju 25.12.2026. Proba: scripts/2026-12-24_drustvene-igre.test.sql na lokalnoj bazi.
--
-- Domaćinov telefon vodi pravila i objavljuje `stanje` (vide svi) i `tajna` po mestu (vidi samo taj igrač).
-- Potezi igrača idu u `drustvo_potezi`, čita ih samo domaćin. `motor` je pun zapis igre samo za domaćina,
-- da partija preživi gašenje aplikacije. Gost bez naloga ima svoj tajni ključ (uuid sa telefona), u bazi je samo sažetak.

create table if not exists public.drustvo_sobe (
  id uuid primary key default gen_random_uuid(),
  kod text unique not null,
  igra text not null check (igra ~ '^[a-z_]{2,20}$'),
  domacin uuid not null references auth.users(id) on delete cascade,
  najvise int not null check (najvise between 2 and 30),
  status text not null default 'ceka' check (status in ('ceka', 'igra', 'kraj', 'otkazano')),
  stanje jsonb not null default '{}',
  motor jsonb,
  verzija int not null default 0,
  napravljeno timestamptz not null default now(),
  izmenjeno timestamptz not null default now()
);
create index if not exists drustvo_sobe_domacin_idx on public.drustvo_sobe (domacin, napravljeno);

create table if not exists public.drustvo_igraci (
  soba uuid not null references public.drustvo_sobe(id) on delete cascade,
  mesto int not null,
  user_id uuid references auth.users(id) on delete cascade,
  gost text,
  ime text not null check (char_length(ime) between 1 and 20),
  avatar text,
  tajna jsonb,
  vidjen timestamptz not null default now(),
  primary key (soba, mesto),
  check ((user_id is null) <> (gost is null))
);
create unique index if not exists drustvo_igraci_nalog_idx on public.drustvo_igraci (soba, user_id) where user_id is not null;
create unique index if not exists drustvo_igraci_gost_idx on public.drustvo_igraci (soba, gost) where gost is not null;
create index if not exists drustvo_igraci_user_idx on public.drustvo_igraci (user_id);

create table if not exists public.drustvo_potezi (
  id bigint generated always as identity primary key,
  soba uuid not null references public.drustvo_sobe(id) on delete cascade,
  mesto int not null,
  faza text not null check (char_length(faza) <= 40),
  sadrzaj jsonb not null,
  vreme timestamptz not null default now()
);
create index if not exists drustvo_potezi_soba_idx on public.drustvo_potezi (soba, id);

alter table public.drustvo_sobe enable row level security;
alter table public.drustvo_igraci enable row level security;
alter table public.drustvo_potezi enable row level security;
revoke all on public.drustvo_sobe, public.drustvo_igraci, public.drustvo_potezi from public, anon, authenticated;

-- Mesto onoga ko pita: nalog iz tokena, inače gost po ključu. Null = nije u sobi.
create or replace function public.drustvo_mesto(p_id uuid, p_gost uuid)
returns int language sql stable security definer set search_path = public as $$
  select mesto from drustvo_igraci
  where soba = p_id and (user_id = auth.uid() or (p_gost is not null and gost = encode(sha256(p_gost::text::bytea), 'hex')))
  order by user_id nulls last limit 1;
$$;

-- `p_verzija`: telefon šalje verziju koju ima; ako se ništa nije promenilo, dobija samo spisak igrača bez stanja.
create or replace function public.drustvo_stanje(p_id uuid, p_gost uuid default null, p_verzija int default -1)
returns json language plpgsql security definer set search_path = public as $$
declare ja int := drustvo_mesto(p_id, p_gost); s drustvo_sobe;
begin
  if ja is null then raise exception 'nisi u ovoj sobi'; end if;
  update drustvo_igraci set vidjen = now() where soba = p_id and mesto = ja and vidjen < now() - interval '5 seconds';
  select * into s from drustvo_sobe where id = p_id;
  return json_build_object('id', s.id, 'kod', s.kod, 'igra', s.igra, 'najvise', s.najvise, 'status', s.status, 'verzija', s.verzija,
    'mesto', ja, 'domacin', s.domacin is not distinct from auth.uid(),
    'stanje', case when s.verzija <> p_verzija then s.stanje end,
    'tajna', case when s.verzija <> p_verzija then (select tajna from drustvo_igraci where soba = p_id and mesto = ja) end,
    'igraci', (select json_agg(json_build_object('mesto', mesto, 'ime', ime, 'avatar', avatar,
        'domacin', user_id is not distinct from s.domacin, 'tu', vidjen > now() - interval '20 seconds') order by mesto)
      from drustvo_igraci where soba = p_id));
end;
$$;

create or replace function public.drustvo_napravi(p_igra text, p_najvise int)
returns json language plpgsql security definer set search_path = public as $$
declare
  ja uuid := auth.uid(); v_id uuid; v_kod text;
  znaci constant text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
begin
  if ja is null then raise exception 'prijava je obavezna'; end if;
  if (select count(*) from drustvo_sobe where domacin = ja and napravljeno > now() - interval '1 hour') >= 30 then
    raise exception 'previše soba za kratko vreme, sačekaj malo';
  end if;
  update drustvo_sobe set status = 'otkazano', izmenjeno = now(), verzija = verzija + 1 where domacin = ja and status = 'ceka';
  delete from drustvo_sobe where domacin = ja and napravljeno < now() - interval '7 days';
  loop
    v_kod := (select string_agg(substr(znaci, 1 + floor(random() * length(znaci))::int, 1), '') from generate_series(1, 6));
    exit when not exists (select 1 from drustvo_sobe where kod = v_kod);
  end loop;
  insert into drustvo_sobe (kod, igra, domacin, najvise) values (v_kod, p_igra, ja, p_najvise) returning id into v_id;
  insert into drustvo_igraci (soba, mesto, user_id, ime, avatar)
  select v_id, 0, ja, left(coalesce(nullif(trim(p.nickname), ''), nullif(trim(p.first_name), ''), 'Domaćin'), 20), p.avatar
  from (select 1) x left join public_profiles p on p.id = ja;
  return drustvo_stanje(v_id);
end;
$$;

-- Ulazak kodom, sa nalogom ili kao gost (ime + ključ). Ponovni ulazak vraća na isto mesto, i usred igre.
create or replace function public.drustvo_udji(p_kod text, p_ime text default null, p_gost uuid default null)
returns json language plpgsql security definer set search_path = public as $$
declare ja uuid := auth.uid(); s drustvo_sobe; v_ime text; v_avatar text; v_mesto int;
begin
  if ja is null and p_gost is null then raise exception 'upiši ime da uđeš'; end if;
  -- Red sobe se zaključava, pa dvoje ne mogu da dobiju isto mesto.
  select * into s from drustvo_sobe where kod = upper(trim(p_kod)) and status in ('ceka', 'igra')
    and izmenjeno > now() - interval '12 hours' for update;
  if s.id is null then raise exception 'soba ne postoji ili je završena'; end if;
  if drustvo_mesto(s.id, p_gost) is null then
    if s.status <> 'ceka' then raise exception 'igra je već počela'; end if;
    select g into v_mesto from generate_series(0, s.najvise - 1) g
      where not exists (select 1 from drustvo_igraci where soba = s.id and mesto = g) order by g limit 1;
    if v_mesto is null then raise exception 'soba je puna'; end if;
    if ja is not null then
      select coalesce(nullif(trim(nickname), ''), nullif(trim(first_name), '')), avatar into v_ime, v_avatar from public_profiles where id = ja;
    end if;
    v_ime := left(coalesce(nullif(trim(p_ime), ''), v_ime, 'Igrač'), 17);
    -- Dva ista imena u glasanju ne smeju da se pomešaju: drugi dobija broj.
    if exists (select 1 from drustvo_igraci where soba = s.id and lower(ime) = lower(v_ime)) then v_ime := v_ime || ' ' || (v_mesto + 1); end if;
    insert into drustvo_igraci (soba, mesto, user_id, gost, ime, avatar)
    values (s.id, v_mesto, ja, case when ja is null then encode(sha256(p_gost::text::bytea), 'hex') end, v_ime, v_avatar);
  end if;
  return drustvo_stanje(s.id, p_gost);
end;
$$;

-- Igrač šalje potez. Domaćin odlučuje da li važi; ovde se proverava samo da je u sobi, veličina i tempo.
create or replace function public.drustvo_potez(p_id uuid, p_faza text, p_sadrzaj jsonb, p_gost uuid default null)
returns void language plpgsql security definer set search_path = public as $$
declare ja int := drustvo_mesto(p_id, p_gost);
begin
  if ja is null then raise exception 'nisi u ovoj sobi'; end if;
  if (select status from drustvo_sobe where id = p_id) <> 'igra' then raise exception 'igra nije u toku'; end if;
  if octet_length(p_sadrzaj::text) > 4000 then raise exception 'predugačak odgovor'; end if;
  if (select count(*) from drustvo_potezi where soba = p_id and mesto = ja and vreme > now() - interval '10 seconds') >= 30 then
    raise exception 'previše poteza, uspori malo';
  end if;
  insert into drustvo_potezi (soba, mesto, faza, sadrzaj) values (p_id, ja, p_faza, p_sadrzaj);
end;
$$;

create or replace function public.drustvo_potezi_od(p_id uuid, p_od bigint default 0)
returns json language plpgsql stable security definer set search_path = public as $$
begin
  if not exists (select 1 from drustvo_sobe where id = p_id and domacin = auth.uid()) then raise exception 'samo domaćin'; end if;
  return (select coalesce(json_agg(json_build_object('id', id, 'mesto', mesto, 'faza', faza, 'sadrzaj', sadrzaj) order by id), '[]'::json)
          from (select * from drustvo_potezi where soba = p_id and id > p_od order by id limit 200) x);
end;
$$;

-- Domaćin objavljuje novo stanje. `p_verzija` je ona od koje je krenuo: star ekran ne može da pregazi noviji.
-- `p_tajne`: {"0": …, "3": …}, svako mesto dobija samo svoje.
create or replace function public.drustvo_objavi(p_id uuid, p_verzija int, p_stanje jsonb, p_tajne jsonb default '{}', p_motor jsonb default null,
                                                  p_status text default 'igra')
returns int language plpgsql security definer set search_path = public as $$
declare v int;
begin
  if p_status not in ('igra', 'kraj') then raise exception 'nepoznat status'; end if;
  if octet_length(p_stanje::text) + octet_length(coalesce(p_motor, '{}')::text) + octet_length(p_tajne::text) > 200000 then
    raise exception 'stanje je preveliko';
  end if;
  update drustvo_sobe set stanje = p_stanje, motor = p_motor, status = p_status, verzija = verzija + 1, izmenjeno = now()
  where id = p_id and domacin = auth.uid() and verzija = p_verzija and status in ('ceka', 'igra', 'kraj') returning verzija into v;
  if v is null then raise exception 'stanje je zastarelo'; end if;
  update drustvo_igraci set tajna = p_tajne -> mesto::text where soba = p_id;
  return v;
end;
$$;

create or replace function public.drustvo_motor(p_id uuid)
returns jsonb language sql stable security definer set search_path = public as $$
  select motor from drustvo_sobe where id = p_id and domacin = auth.uid();
$$;

-- Izlazak: u čekaonici oslobađa mesto, domaćin gasi sobu. Usred igre mesto ostaje, domaćin ga preskače.
create or replace function public.drustvo_izadji(p_id uuid, p_gost uuid default null)
returns void language plpgsql security definer set search_path = public as $$
declare ja int := drustvo_mesto(p_id, p_gost);
begin
  if ja is null then return; end if;
  if exists (select 1 from drustvo_sobe where id = p_id and domacin = auth.uid()) then
    update drustvo_sobe set status = 'otkazano', verzija = verzija + 1, izmenjeno = now() where id = p_id and status in ('ceka', 'igra');
  elsif (select status from drustvo_sobe where id = p_id) = 'ceka' then
    delete from drustvo_igraci where soba = p_id and mesto = ja;
  else
    update drustvo_igraci set vidjen = 'epoch' where soba = p_id and mesto = ja;
  end if;
end;
$$;

create or replace function public.drustvo_izbaci(p_id uuid, p_mesto int)
returns void language sql security definer set search_path = public as $$
  delete from drustvo_igraci i using drustvo_sobe s
  where s.id = p_id and s.domacin = auth.uid() and s.status = 'ceka' and i.soba = s.id and i.mesto = p_mesto and p_mesto <> 0;
$$;

revoke all on function public.drustvo_mesto(uuid, uuid), public.drustvo_stanje(uuid, uuid, int), public.drustvo_napravi(text, int),
  public.drustvo_udji(text, text, uuid), public.drustvo_potez(uuid, text, jsonb, uuid), public.drustvo_potezi_od(uuid, bigint),
  public.drustvo_objavi(uuid, int, jsonb, jsonb, jsonb, text), public.drustvo_motor(uuid), public.drustvo_izadji(uuid, uuid),
  public.drustvo_izbaci(uuid, int) from public, anon, authenticated;
grant execute on function public.drustvo_napravi(text, int), public.drustvo_potezi_od(uuid, bigint),
  public.drustvo_objavi(uuid, int, jsonb, jsonb, jsonb, text), public.drustvo_motor(uuid), public.drustvo_izbaci(uuid, int) to authenticated;
grant execute on function public.drustvo_stanje(uuid, uuid, int), public.drustvo_udji(text, text, uuid),
  public.drustvo_potez(uuid, text, jsonb, uuid), public.drustvo_izadji(uuid, uuid) to anon, authenticated;
-- Liga društva: stalna ekipa sa tabelom po mesecu. Bodove nose partije u kojima su bar dva člana lige.
create table if not exists public.drustvo_lige (
  id uuid primary key default gen_random_uuid(),
  kod text unique not null,
  naziv text not null check (char_length(naziv) between 2 and 24),
  vlasnik uuid references auth.users(id) on delete set null,
  napravljeno timestamptz not null default now()
);
create index if not exists drustvo_lige_vlasnik_idx on public.drustvo_lige (vlasnik);
create table if not exists public.drustvo_liga_clanovi (
  liga uuid not null references public.drustvo_lige(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  primary key (liga, user_id)
);
create index if not exists drustvo_liga_clanovi_user_idx on public.drustvo_liga_clanovi (user_id);
-- Bez veze ka sobi: sobe se brišu posle sedam dana, a rezultati ostaju.
create table if not exists public.drustvo_rezultati (
  soba uuid not null,
  partija int not null,
  user_id uuid not null references auth.users(id) on delete cascade,
  igra text not null,
  bodovi int not null check (bodovi between 0 and 10),
  vreme timestamptz not null default now(),
  primary key (soba, partija, user_id)
);
create index if not exists drustvo_rezultati_user_idx on public.drustvo_rezultati (user_id, vreme);
alter table public.drustvo_lige enable row level security;
alter table public.drustvo_liga_clanovi enable row level security;
alter table public.drustvo_rezultati enable row level security;
revoke all on public.drustvo_lige, public.drustvo_liga_clanovi, public.drustvo_rezultati from public, anon, authenticated;

-- Kraj partije: `p_ucinak` je {"mesto": broj}, veći je bolji. Bodove 10, 7, 5, 3, 1 deli server, samo igračima sa nalogom.
-- Ista partija (verzija sobe) se broji jednom, i kad telefon ponovi poziv.
create or replace function public.drustvo_zavrsi(p_id uuid, p_ucinak jsonb)
returns void language plpgsql security definer set search_path = public as $$
declare s drustvo_sobe;
begin
  select * into s from drustvo_sobe where id = p_id and domacin = auth.uid() and status = 'kraj';
  if s.id is null then raise exception 'partija nije završena'; end if;
  if jsonb_typeof(p_ucinak) <> 'object' then raise exception 'pogrešan učinak'; end if;
  insert into drustvo_rezultati (soba, partija, user_id, igra, bodovi)
  select s.id, s.verzija, user_id, s.igra, case r when 1 then 10 when 2 then 7 when 3 then 5 when 4 then 3 else 1 end
  from (select i.user_id, rank() over (order by (p_ucinak ->> i.mesto::text)::numeric desc) r
        from drustvo_igraci i where i.soba = s.id and i.user_id is not null and p_ucinak ? i.mesto::text) x
  on conflict do nothing;
end;
$$;

create or replace function public.liga_moje()
returns json language sql stable security definer set search_path = public as $$
  with moje as (select l.* from drustvo_lige l join drustvo_liga_clanovi c on c.liga = l.id where c.user_id = auth.uid()),
  mesec as (select date_trunc('month', now() at time zone 'Europe/Belgrade') at time zone 'Europe/Belgrade' od),
  partije as (
    select c.liga, r.soba, r.partija from drustvo_liga_clanovi c join moje m on m.id = c.liga
    join drustvo_rezultati r on r.user_id = c.user_id and r.vreme >= (select od from mesec)
    group by 1, 2, 3 having count(*) >= 2),
  zbir as (
    select c.liga, c.user_id, coalesce(sum(r.bodovi), 0)::int bodovi, count(r.soba)::int partija, count(*) filter (where r.bodovi = 10)::int pobeda
    from drustvo_liga_clanovi c join moje m on m.id = c.liga
    left join (partije p join drustvo_rezultati r on r.soba = p.soba and r.partija = p.partija) on p.liga = c.liga and r.user_id = c.user_id
    group by 1, 2)
  select coalesce(json_agg(json_build_object('id', m.id, 'kod', m.kod, 'naziv', m.naziv, 'tabela', (
      select json_agg(json_build_object('ime', left(coalesce(nullif(trim(p.nickname), ''), nullif(trim(p.first_name), ''), 'Igrač'), 20), 'avatar', p.avatar,
        'ja', z.user_id = auth.uid(), 'bodovi', z.bodovi, 'partija', z.partija, 'pobeda', z.pobeda) order by z.bodovi desc, z.pobeda desc, z.user_id)
      from zbir z left join public_profiles p on p.id = z.user_id where z.liga = m.id)) order by m.napravljeno), '[]'::json)
  from moje m;
$$;

create or replace function public.liga_napravi(p_naziv text)
returns json language plpgsql security definer set search_path = public as $$
declare ja uuid := auth.uid(); v_id uuid; v_kod text; znaci constant text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
begin
  if ja is null then raise exception 'prijava je obavezna'; end if;
  if char_length(trim(coalesce(p_naziv, ''))) not between 2 and 24 then raise exception 'naziv ima od 2 do 24 slova'; end if;
  if (select count(*) from drustvo_liga_clanovi where user_id = ja) >= 10 then raise exception 'najviše deset liga'; end if;
  loop
    v_kod := (select string_agg(substr(znaci, 1 + floor(random() * length(znaci))::int, 1), '') from generate_series(1, 6));
    exit when not exists (select 1 from drustvo_lige where kod = v_kod);
  end loop;
  insert into drustvo_lige (kod, naziv, vlasnik) values (v_kod, trim(p_naziv), ja) returning id into v_id;
  insert into drustvo_liga_clanovi values (v_id, ja);
  return liga_moje();
end;
$$;

create or replace function public.liga_udji(p_kod text)
returns json language plpgsql security definer set search_path = public as $$
declare ja uuid := auth.uid(); v_id uuid;
begin
  if ja is null then raise exception 'prijava je obavezna'; end if;
  select id into v_id from drustvo_lige where kod = upper(trim(p_kod)) for update;
  if v_id is null then raise exception 'liga ne postoji'; end if;
  if not exists (select 1 from drustvo_liga_clanovi where liga = v_id and user_id = ja) then
    if (select count(*) from drustvo_liga_clanovi where liga = v_id) >= 50 then raise exception 'liga je puna'; end if;
    if (select count(*) from drustvo_liga_clanovi where user_id = ja) >= 10 then raise exception 'najviše deset liga'; end if;
    insert into drustvo_liga_clanovi values (v_id, ja);
  end if;
  return liga_moje();
end;
$$;

-- Poslednji član koji izađe gasi ligu.
create or replace function public.liga_izadji(p_id uuid)
returns json language plpgsql security definer set search_path = public as $$
begin
  delete from drustvo_liga_clanovi where liga = p_id and user_id = auth.uid();
  delete from drustvo_lige l where l.id = p_id and not exists (select 1 from drustvo_liga_clanovi where liga = p_id);
  return liga_moje();
end;
$$;
revoke all on function public.drustvo_zavrsi(uuid, jsonb), public.liga_moje(), public.liga_napravi(text), public.liga_udji(text), public.liga_izadji(uuid) from public, anon, authenticated;
grant execute on function public.drustvo_zavrsi(uuid, jsonb), public.liga_moje(), public.liga_napravi(text), public.liga_udji(text), public.liga_izadji(uuid) to authenticated;
notify pgrst, 'reload schema';
