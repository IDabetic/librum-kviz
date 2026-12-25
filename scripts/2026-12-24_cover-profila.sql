-- Cover profila (24.12.2026): broj 0-9, isti crteži kao u Librum eBook-u; null = stalan po nadimku.
-- Pušteno na produkciju 25.12.2026. Aditivno: stari klijenti kolonu ne čitaju i ne šalju.
alter table public.profiles add column if not exists cover smallint check (cover is null or cover between 0 and 9);

do $$
declare d text;
begin
  d := pg_get_functiondef('public.profil_igraca(uuid)'::regprocedure);
  if position('''cover''' in d) = 0 then
    d := replace(d, '''skoro'', coalesce(', '''cover'', (select cover from profiles where id = p.id), ''skoro'', coalesce(');
    execute d;
  end if;
end $$;
