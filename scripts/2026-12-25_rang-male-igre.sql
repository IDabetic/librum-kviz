-- Rang lista za Trening uma, Do krova!, Neboder, Složi policu i Od slova do biblioteke. Pušteno na produkciju 25.12.2026.
-- Funkcije rang_lista_igre i moje_mesto_igre ostaju iste: računaju najbolju partiju u periodu.
-- Ako u tabeli postoji igra van spiska, ADD CONSTRAINT pada i ništa se ne menja.
begin;
alter table public.rezultati_igara drop constraint if exists rezultati_igara_igra_check;
alter table public.rezultati_igara add constraint rezultati_igara_igra_check
  check (igra in ('osvajanje', 'pro', 'book', 'duel', 'slikari', 'brzi', 'vesanje', 'tema', 'dnevni', 'skejter', 'neboder', 'polica', 'spajanje'));
-- Spajanje i Složi policu mogu preko 100.000; kvizovi zadržavaju staru granicu.
alter table public.rezultati_igara drop constraint if exists rezultati_igara_poeni_check;
alter table public.rezultati_igara add constraint rezultati_igara_poeni_check
  check (poeni between 0 and case when igra in ('skejter', 'neboder', 'polica', 'spajanje') then 5000000 else 100000 end);
commit;
