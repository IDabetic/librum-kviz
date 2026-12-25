-- Samo za praznu lokalnu bazu: glumi Supabase (auth.uid, uloge, profili), pa proverava ko šta sme da vidi.
\set ON_ERROR_STOP on
do $$ begin create role anon; exception when duplicate_object then null; end $$;
do $$ begin create role authenticated; exception when duplicate_object then null; end $$;
create schema auth;
create table auth.users (id uuid primary key);
create function auth.uid() returns uuid language sql stable as $$ select nullif(current_setting('test.uid', true), '')::uuid $$;
grant usage on schema auth to anon, authenticated;
create table public.public_profiles (id uuid, nickname text, first_name text, avatar text);
insert into auth.users values ('00000000-0000-0000-0000-00000000000a'), ('00000000-0000-0000-0000-00000000000b');
insert into public.public_profiles values ('00000000-0000-0000-0000-00000000000a', 'Ana', null, 's1:0:5'), ('00000000-0000-0000-0000-00000000000b', 'Bojan', null, null);
\ir 2026-12-24_drustvene-igre.sql

create function pg_temp.puca(sql text, deo text) returns void language plpgsql as $$
begin
  execute sql;
  raise exception 'NIJE PUKLO: %', sql;
exception when others then
  if sqlerrm not like '%' || deo || '%' then raise exception 'očekivano „%”, dobijeno „%”', deo, sqlerrm; end if;
end $$;
grant execute on function pg_temp.puca(text, text) to anon, authenticated;

create temp table t (id uuid, kod text);
grant all on t to anon, authenticated;
set role authenticated;
set test.uid = '00000000-0000-0000-0000-00000000000a';
insert into t select (j->>'id')::uuid, j->>'kod' from (select drustvo_napravi('mafija', 3) j) x;

set test.uid = '00000000-0000-0000-0000-00000000000b';
select pg_temp.puca(format('select drustvo_stanje(%L)', id), 'nisi u ovoj sobi') from t;
do $$ begin assert (select drustvo_udji(lower(kod))->>'mesto' from t) = '1', 'mesto 1'; end $$;

set role anon; set test.uid = '';
select pg_temp.puca(format('select drustvo_udji(%L)', kod), 'upiši ime') from t;
do $$ declare g uuid := '11111111-1111-1111-1111-111111111111'; j json; begin
  j := (select drustvo_udji(kod, 'ana', g) from t);
  assert j->>'mesto' = '2' and j->'igraci'->2->>'ime' = 'ana 3', 'isto ime dobija broj: ' || (j->'igraci'->2)::text;
  assert (select drustvo_udji(kod, 'neko', g) from t)->>'mesto' = '2', 'ponovni ulazak je isto mesto';
end $$;
select pg_temp.puca(format('select drustvo_udji(%L, %L, %L)', kod, 'Višak', '22222222-2222-2222-2222-222222222222'), 'puna') from t;
select pg_temp.puca('select * from drustvo_igraci', 'permission denied');
select pg_temp.puca(format('select drustvo_potez(%L, %L, %L, %L)', id, 'noc1', '{}', '11111111-1111-1111-1111-111111111111'), 'nije u toku') from t;

set role authenticated; set test.uid = '00000000-0000-0000-0000-00000000000b';
select pg_temp.puca(format('select drustvo_objavi(%L, 0, %L)', id, '{}'), 'zastarelo') from t;
set test.uid = '00000000-0000-0000-0000-00000000000a';
do $$ begin assert (select drustvo_objavi(id, 0, '{"faza":"noc1"}', '{"0":{"u":"mafija"},"1":{"u":"doktor"},"2":{"u":"gradjanin"}}', '{"sve":1}') from t) = 1; end $$;
select pg_temp.puca(format('select drustvo_objavi(%L, 0, %L)', id, '{}'), 'zastarelo') from t;

-- Svako vidi samo svoju ulogu, motor niko sem domaćina.
set test.uid = '00000000-0000-0000-0000-00000000000b';
do $$ declare j json := (select drustvo_stanje(id) from t); begin
  assert j->'tajna'->>'u' = 'doktor' and j::text not like '%mafija"}%' and j::text not like '%"sve"%', 'tuđa tajna je procurela: ' || j::text;
  assert (select drustvo_stanje(id, null, 1)->>'stanje' from t) is null, 'ista verzija ne šalje stanje ponovo';
  assert (select drustvo_motor(id) from t) is null, 'motor je samo za domaćina';
end $$;
select pg_temp.puca(format('select drustvo_potezi_od(%L)', id), 'samo domaćin') from t;
select drustvo_potez(id, 'noc1', '{"meta":2}') from t;
select pg_temp.puca(format('select drustvo_potez(%L, %L, %L)', id, 'x', jsonb_build_object('a', repeat('x', 5000))), 'predugačak') from t;
set role anon; set test.uid = '';
do $$ begin assert (select drustvo_stanje(id, '11111111-1111-1111-1111-111111111111')->'tajna'->>'u' from t) = 'gradjanin'; end $$;
select pg_temp.puca(format('select drustvo_objavi(%L, 1, %L)', id, '{}'), 'permission denied') from t;

set role authenticated; set test.uid = '00000000-0000-0000-0000-00000000000a';
do $$ begin
  assert (select json_array_length(drustvo_potezi_od(id)) from t) = 1, 'domaćin vidi potez';
  perform drustvo_izadji(id) from t;
  assert (select drustvo_stanje(id)->>'status' from t) = 'otkazano', 'domaćin gasi sobu';
end $$;
reset role;
\echo SVE PROLAZI

-- Liga: dve partije, jedna sa oba člana i jedna gde je samo Ana član.
reset role; set role authenticated; set test.uid = '00000000-0000-0000-0000-00000000000a';
create temp table lg (kod text); create temp table s2 (id uuid, kod text);
insert into lg select liga_napravi(' Petkom ')->0->>'kod';
insert into s2 select (j->>'id')::uuid, j->>'kod' from (select drustvo_napravi('jamb', 6) j) x;
select pg_temp.puca('select liga_napravi(''x'')', 'od 2 do 24');
select pg_temp.puca(format('select drustvo_zavrsi(%L, %L)', id, '{"0": 1}'), 'nije završena') from s2;
set test.uid = '00000000-0000-0000-0000-00000000000b';
do $$ begin perform drustvo_udji(kod) from s2; end $$;
select pg_temp.puca('select liga_udji(''NEMA99'')', 'ne postoji');
set test.uid = '00000000-0000-0000-0000-00000000000a';
do $$ declare v int; begin
  v := (select drustvo_objavi(id, 0, '{}', '{}', null, 'kraj') from s2);
  perform drustvo_zavrsi(id, '{"0": 120, "1": 340, "5": 999}') from s2; perform drustvo_zavrsi(id, '{"0": 900, "1": 1}') from s2;
  assert (liga_moje()->0->'tabela'->0->>'bodovi') = '0', 'jedan član ne nosi bodove';
end $$;
set test.uid = '00000000-0000-0000-0000-00000000000b';
select pg_temp.puca(format('select drustvo_zavrsi(%L, %L)', id, '{"1": 1}'), 'nije završena') from s2;
do $$ declare j json; begin
  j := (select liga_udji(lower(kod))->0 from lg);
  assert j->>'naziv' = 'Petkom' and json_array_length(j->'tabela') = 2, j::text;
  assert j->'tabela'->0->>'ime' = 'Bojan' and j->'tabela'->0->>'bodovi' = '10' and j->'tabela'->0->>'ja' = 'true' and j->'tabela'->1->>'bodovi' = '7', 'ponovljen poziv ne menja: ' || j::text;
  assert json_array_length(liga_izadji((j->>'id')::uuid)) = 0, 'izašao';
end $$;
reset role; set role anon;
select pg_temp.puca('select liga_moje()', 'permission denied');
reset role;
