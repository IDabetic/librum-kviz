/** Igre iz aplikacije, istim redom i istim nazivima kao na policama u aplikaciji (Korice.swift). Korice su u public/korice. */
export type IgraNaPolici = { id: string; ime: string; ljudi: string; opis: string }
export type PolicaIgara = { id: string; naslov: string; uvod: string; igre: IgraNaPolici[] }

export const POLICE: PolicaIgara[] = [
  {
    id: 'drustvo', naslov: 'Svako na svom telefonu', uvod: 'Jedan napravi sobu, ostali skeniraju kod. Radi za istim stolom i na daljinu.',
    igre: [
      { id: 'mafija', ime: 'Mafija', ljudi: '4 do 12', opis: 'Telefon deli uloge, vodi noć i broji glasove.' },
      { id: 'zurka', ime: 'Žurka', ljudi: '3 do 30', opis: 'Kviz na velikom ekranu, odgovori sa telefona.' },
      { id: 'agent', ime: 'Dvostruki agent', ljudi: '4 do 10', opis: 'Jedna reč traga vodi tim do svojih agenata.' },
      { id: 'neljutise', ime: 'Ne ljuti se, čoveče', ljudi: '2 do 4', opis: 'Stara igra sa moćima, karticama i pitanjima.' },
      { id: 'karavan', ime: 'Karavan', ljudi: '3 do 6', opis: 'Prijavi robu cariniku. Istinu, ili ne.' },
      { id: 'brodovi', ime: 'Potapanje brodova', ljudi: '2 do 4', opis: 'Radar, torpedo i mine na istom moru.' },
      { id: 'jamb', ime: 'Jamb', ljudi: 'Do 8', opis: 'Svako ima svoj listić, kockice su zajedničke.' },
      { id: 'zabranjene', ime: 'Zabranjene reči', ljudi: '4 i više', opis: 'Jedan telefon za sve: objasni pojam bez reči koje svi čekaju.' },
      { id: 'puzzle', ime: 'Puzzle zajedno', ljudi: '1 do 6', opis: 'Tačan odgovor donosi deo slavne slike.' },
    ],
  },
  {
    id: 'sprat', naslov: 'Ko će dalje', uvod: 'Solo za rekord ili u trci sa prijateljima.',
    igre: [
      { id: 'skejter', ime: 'Do krova!', ljudi: 'Solo ili u trci', opis: 'Skejtom sa police na policu, od biblioteke do svemira.' },
      { id: 'neboder', ime: 'Neboder', ljudi: 'Solo ili u trci', opis: 'Spusti sprat na sprat dok se zgrada njiše.' },
      { id: 'polica', ime: 'Složi policu', ljudi: 'Solo ili u trci', opis: 'Padaju oblici, puni red nestaje, moći pomažu.' },
      { id: 'spajanje', ime: 'Od slova do biblioteke', ljudi: 'Solo', opis: 'Dva slova su slog, dva sloga reč, i tako do biblioteke.' },
    ],
  },
  {
    id: 'reci', naslov: 'Ko ima više reči', uvod: 'Šest zagonetki svakog dana i igre reči za društvo.',
    igre: [
      { id: 'naslovo', ime: 'Na slovo, na slovo', ljudi: 'Društvo', opis: 'Država, grad, reka, i oko koje pazi na varanje.' },
      { id: 'laznoznacenje', ime: 'Lažno značenje', ljudi: 'Društvo', opis: 'Izmisli značenje retke reči i prevari ostale.' },
      { id: 'uljez', ime: 'Uljez', ljudi: 'Društvo', opis: 'Svi znaju reč, osim jednog.' },
      { id: 'kaladont', ime: 'Kaladont', ljudi: 'Društvo', opis: 'Nastavi voz na poslednja dva slova.' },
      { id: 'najduzarec', ime: 'Najduža reč', ljudi: 'Društvo', opis: 'Ista slova za sve, duža reč nosi više.' },
      { id: 'rec-pet_slova', ime: 'Pet slova', ljudi: 'Svaki dan', opis: 'Pogodi reč iz šest pokušaja.' },
      { id: 'rec-premetaljka', ime: 'Premetaljka', ljudi: 'Svaki dan', opis: 'Što više reči od sedam slova.' },
      { id: 'rec-lanac', ime: 'Lanac', ljudi: 'Svaki dan', opis: 'Menjaj po jedno slovo do cilja.' },
      { id: 'rec-sifra', ime: 'Šifra', ljudi: 'Svaki dan', opis: 'Svaki broj je jedno slovo.' },
      { id: 'rec-ukrstenica', ime: 'Mini ukrštenica', ljudi: 'Svaki dan', opis: 'Mala mreža za pauzu uz kafu.' },
      { id: 'rec-zmija', ime: 'Zmija', ljudi: 'Svaki dan', opis: 'Pronađi reči teme dana.' },
    ],
  },
  {
    id: 'mozgalice', naslov: 'Mozgalice', uvod: 'Četiri igre po sto nivoa, bez sata i bez žurbe.',
    igre: [
      { id: 'um-izvuci', ime: 'Izvuci knjigu', ljudi: '100 nivoa', opis: 'Pomeraj knjige i napravi mesta da crvena izađe.' },
      { id: 'um-lavirint', ime: 'Lavirint', ljudi: '100 nivoa', opis: 'Pokupi sve knjige i nađi vrata, čak i u mraku.' },
      { id: 'um-put', ime: 'Nacrtaj put', ljudi: '100 nivoa', opis: 'Povuci liniju niz koju knjige padaju u kutiju.' },
      { id: 'um-police', ime: 'Složi po boji', ljudi: '100 nivoa', opis: 'Premeštaj knjige dok svaka gomila ne bude jedne boje.' },
    ],
  },
  {
    id: 'kviz', naslov: 'Kvizovi', uvod: 'Više od 165.000 pitanja na srpskom.',
    igre: [
      { id: 'osvajanje', ime: 'Osvajač', ljudi: '2 do 12', opis: 'Mapa od 171 države. Svaka bitka je pitanje.' },
      { id: 'karijerista', ime: 'Karijerista', ljudi: 'Karijera', opis: 'Od probnog rada do sopstvenog nebodera.' },
      { id: 'pro', ime: 'PRO kviz', ljudi: 'Solo', opis: 'Deset života i kombo bonusi.' },
      { id: 'duel', ime: 'Duel', ljudi: 'Udvoje', opis: 'Ista pitanja, brži pobeđuje.' },
      { id: 'slikari', ime: 'Slikari', ljudi: 'Solo ili 2 do 8', opis: 'Ko je naslikao ovo delo?' },
      { id: 'brzi', ime: 'Brzi kviz', ljudi: 'Solo ili 2 do 8', opis: 'Tačno ili netačno, 60 sekundi.' },
      { id: 'vesanje', ime: 'Vešanje', ljudi: 'Solo ili 2 do 8', opis: 'Pogodi reč slovo po slovo.' },
      { id: 'book', ime: 'Book kviz', ljudi: 'Solo', opis: 'Pisci, dela i likovi.' },
    ],
  },
]
