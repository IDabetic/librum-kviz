import type { Boja } from '@/components/Strana'
import type { PitanjeOdgovor } from '@/components/CestaPitanja'
import { BROJ_PITANJA, OBLASTI } from './oblasti'

/** Strana za ono što ljudi kucaju u pretragu. `police` su id-jevi iz POLICE, `igre` sužavaju izbor. */
export type StranaIgara = {
  slug: string; ime: string; boja: Boja; korice: string[]; naslov: string
  title: string; description: string; uvod: string; police: string[]; tekst: string[]; faq: PitanjeOdgovor[]
}

const BESPLATNO: PitanjeOdgovor = ['Da li se nešto plaća?', 'Ne. Aplikacija je besplatna i nijedna igra se ne plaća.']

export const STRANE_IGARA: StranaIgara[] = [
  {
    slug: 'kviz', ime: 'Kviz', boja: 'plava', korice: ['pro', 'osvajanje', 'duel'], naslov: 'Kviz na srpskom', police: ['kviz'],
    title: `Kviz na srpskom: preko ${BROJ_PITANJA} pitanja`,
    description: `Online kviz znanja na srpskom: odigraj 10 pitanja odmah, bez prijave. U besplatnoj aplikaciji preko ${BROJ_PITANJA} pitanja iz ${OBLASTI.length} oblasti.`,
    uvod: `Preko ${BROJ_PITANJA} pitanja iz ${OBLASTI.length} oblasti. Igraš solo, protiv prijatelja ili protiv cele Srbije na rang listi.`,
    tekst: [
      'Na ovoj strani igraš kratak online kviz od 10 pitanja, a ceo kviz je u besplatnoj aplikaciji Librum igre. Svako pitanje ima četiri ponuđena odgovora, a tačan odgovor vidiš odmah.',
      'Ako voliš kratko, Brzi kviz traje 60 sekundi. Za duže partije tu su PRO kviz sa deset života i Osvajač, u kom odgovorima osvajaš države na mapi sveta. Svakog dana u ponoć stiže i Dnevni izazov: istih deset pitanja za sve igrače.',
    ],
    faq: [
      ['Koliko pitanja ima kviz?', `Preko ${BROJ_PITANJA} pitanja na srpskom, iz ${OBLASTI.length} oblasti. Najviše ih je iz opšteg znanja, filma i serija, književnosti, muzike i geografije.`],
      ['Koje oblasti postoje?', `${OBLASTI.map(o => o.ime).join(', ')}. Karijerista ima i posebna pitanja za 20 struka.`],
      ['Mogu li da igram kviz online, bez aplikacije?', 'Možeš. Na vrhu ove strane je kviz od 10 pitanja, bez prijave. U aplikaciji za iPhone i Android su sva pitanja, dueli sa prijateljima i rang lista.'],
      ['Mogu li da igram kviz protiv prijatelja?', 'Možeš. U Duelu oboje dobijate ista pitanja, a u Osvajača ulazi do 12 igrača preko koda ili linka.'],
      ['Mogu li da pošaljem svoje pitanje?', 'Možeš, na strani Dodaj pitanja. Urednici provere predlog, a kad prođe, tvoje ime stoji među autorima.'],
      BESPLATNO,
    ],
  },
  {
    slug: 'igre', ime: 'Sve igre', boja: 'crvena', korice: ['mafija', 'skejter', 'jamb'], naslov: 'Igre na srpskom', police: ['drustvo', 'sprat', 'reci', 'mozgalice', 'kviz'],
    title: 'Igre na srpskom: preko 30 besplatnih igara',
    description: 'Preko 30 besplatnih igara na srpskom za telefon: društvene igre, kviz, igre reči i mozgalice. Mafija, jamb, kaladont, potapanje brodova, solo ili sa društvom.',
    uvod: 'Preko 30 igara u jednoj besplatnoj aplikaciji: za društvo, za dvoje i za pauzu.',
    tekst: ['Ovde je ceo spisak igara iz aplikacije Librum igre, podeljen po policama. Za svaku piše koliko igrača može da igra i u čemu je fora.'],
    faq: [
      ['Koje igre mogu da igram sam?', 'Do krova!, Neboder, Složi policu, Od slova do biblioteke, sve mozgalice, dnevne zagonetke i većinu kvizova.'],
      ['Koje igre su za dvoje?', 'Duel, Ne ljuti se čoveče, Potapanje brodova i Jamb. Do krova!, Neboder i Složi policu mogu i kao trka.'],
      ['Koje igre su za veće društvo?', 'Mafija prima od 4 do 12 igrača, Dvostruki agent od 4 do 10, a Žurka do 30.'],
      ['Da li su igre na srpskom?', 'Jesu, sve: pitanja, pravila i reči.'],
      BESPLATNO,
    ],
  },
  {
    slug: 'mozgalice', ime: 'Mozgalice', boja: 'ljubicasta', korice: ['um-lavirint', 'um-izvuci', 'um-put'], naslov: 'Mozgalice', police: ['mozgalice'],
    title: 'Mozgalice i logičke igre: 400 nivoa',
    description: 'Mozgalice na srpskom, besplatno: Izvuci knjigu, Lavirint, Nacrtaj put i Složi po boji. Četiri logičke igre po 100 nivoa, bez sata i bez žurbe.',
    uvod: 'Četiri logičke igre po sto nivoa. Nema sata, nema žurbe, a svaki nivo je teži od prethodnog.',
    tekst: [
      'U igri Izvuci knjigu pomeraš knjige po polici dok crvena ne izađe napolje. U Lavirintu skupljaš knjige i tražiš vrata, na nekim nivoima u mraku.',
      'U igri Nacrtaj put povlačiš liniju, a knjige niz nju padaju u kutiju. Složi po boji traži da svaka gomila na kraju bude jedne boje.',
    ],
    faq: [
      ['Šta su mozgalice?', 'Igre u kojima do rešenja dolaziš razmišljanjem, a ne brzinom ili srećom: lavirinti, slaganje, pomeranje i crtanje puta.'],
      ['Koliko nivoa ima?', 'Ukupno 400: četiri igre, svaka po 100 nivoa.'],
      ['Da li postoji vremensko ograničenje?', 'Ne. Nivo možeš da rešavaš koliko god hoćeš i da ga počneš ispočetka.'],
      ['Ima li i zagonetki sa rečima?', 'Ima ih šest svakog dana: Pet slova, Premetaljka, Lanac, Šifra, Mini ukrštenica i Zmija.'],
      BESPLATNO,
    ],
  },
  {
    slug: 'igre-reci', ime: 'Igre reči', boja: 'zuta', korice: ['naslovo', 'rec-pet_slova', 'kaladont'], naslov: 'Igre reči na srpskom', police: ['reci'],
    title: 'Igre reči: kaladont, na slovo, ukrštenica',
    description: 'Igre reči na srpskom, besplatno: kaladont, Na slovo na slovo, mini ukrštenica, premetaljka i pogađanje reči od pet slova. Nove zagonetke svakog dana.',
    uvod: 'Šest novih zagonetki svakog dana i pet igara reči za društvo.',
    tekst: [
      'Dnevne zagonetke su za pauzu uz kafu: pogodi reč od pet slova iz šest pokušaja, složi što više reči od sedam slova ili reši malu ukrštenicu.',
      'Sa društvom igraš kaladont, Na slovo na slovo i Lažno značenje, u kom izmišljaš značenje retke reči i pokušavaš da prevariš ostale.',
    ],
    faq: [
      ['Kako se igra kaladont?', 'Svaka nova reč počinje sa poslednja dva slova prethodne. Ko ne stigne na vreme gubi život, a ko izgovori „kaladont” izbacuje sledećeg igrača.'],
      ['Kako se igra Na slovo, na slovo?', 'Izvuče se slovo, pa svi upisuju državu, grad, reku i ostale pojmove na to slovo. Aplikacija vidi kad neko izađe iz igre, pa je teže prepisati odgovor.'],
      ['Da li su zagonetke svakog dana nove?', 'Jesu. Svakog dana stiže novih šest, iste za sve igrače.'],
      BESPLATNO,
    ],
  },
  {
    slug: 'drustvene-igre', ime: 'Društvene igre', boja: 'zelena', korice: ['zurka', 'mafija', 'neljutise'], naslov: 'Društvene igre na telefonu', police: ['drustvo'],
    title: 'Društvene igre na telefonu: Mafija, jamb, brodovi',
    description: 'Društvene igre na srpskom za telefon: Mafija, jamb, Ne ljuti se čoveče, potapanje brodova i Zabranjene reči. Uđite kodom, za istim stolom ili na daljinu.',
    uvod: 'Jedan napravi sobu, ostali uđu kodom i svako igra na svom telefonu.',
    tekst: [
      'Ne trebaju vam tabla, kockice ni papir. Telefon deli uloge, baca kockice i broji poene, pa niko ne mora da vodi igru.',
      'Isto radi i kad niste na istom mestu: pošalješ link, a prijatelji uđu iz svoje kuće. U većini igara prazna mesta popunjava računar.',
    ],
    faq: [
      ['Kako se igra Mafija na telefonu?', 'Telefon svakome tajno pokaže ulogu. Noću mafija bira žrtvu, a danju svi raspravljaju i glasaju ko ispada. Voditelj nije potreban. Igra od 4 do 12 igrača.'],
      ['Može li jamb preko telefona?', 'Može. Svako ima svoj listić na svom telefonu, a kockice su zajedničke. Igra do osam igrača.'],
      ['Mogu li da igram sa prijateljima na daljinu?', 'Možeš. Pošalješ kod ili link, a sve što se dešava za stolom vide svi u isto vreme.'],
      ['Šta ako imamo samo jedan telefon?', 'Tada igrate Zabranjene reči: telefon ide iz ruke u ruku.'],
      BESPLATNO,
    ],
  },
]
