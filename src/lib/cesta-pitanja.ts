import type { PitanjeOdgovor } from '@/components/CestaPitanja'
import { BROJ_PITANJA, OBLASTI } from './oblasti'

export type GrupaPitanja = { id: string; naslov: string; pitanja: PitanjeOdgovor[] }

/** Detaljna pitanja i odgovori za /cesta-pitanja. Pravila i brojevi su iz koda aplikacije: kad se tamo promene, menjaju se i ovde. */
export const GRUPE_PITANJA: GrupaPitanja[] = [
  {
    id: 'osnovno', naslov: 'O aplikaciji', pitanja: [
      ['Šta su Librum igre?', `Librum igre su besplatna aplikacija na srpskom jeziku sa preko 30 igara i kvizom od preko ${BROJ_PITANJA} pitanja. Ima društvene igre, kvizove, igre reči i mozgalice. Ranije se zvala Librum kviz.`],
      ['Da li su Librum igre besplatne?', 'Jesu. Aplikacija se ne plaća, nema reklama i nema kupovina u igri.'],
      ['Gde mogu da preuzmem Librum igre?', 'Na App Store-u za iPhone i na Google Play-u za Android. Linkovi za obe prodavnice su na dnu ove strane.'],
      ['Koji telefon mi treba?', 'iPhone sa sistemom iOS 17 ili novijim, ili Android telefon sa verzijom 8 ili novijom. Nove igre prvo stižu na iPhone.'],
      ['Mogu li da igram na računaru?', 'Na računaru možeš da odigraš kviz od 10 pitanja na strani Kviz, a u Žurku ulaziš iz pregledača preko koda. Ostale igre rade u aplikaciji.'],
      ['Da li igre rade bez interneta?', 'Deo radi. Mozgalice i Zabranjene reči ne traže vezu, a kvizovi tada koriste ranije sačuvana pitanja. Za sobe, duele i rang liste treba internet.'],
      ['Od koliko godina je aplikacija?', 'Od 13 godina. Igračima mlađim od 15 treba saglasnost roditelja ili staratelja.'],
      ['Ko pravi Librum igre?', 'Librum igre su deo zajednice Librum iz Srbije. Za sva pitanja piši na info@librum.club.'],
    ],
  },
  {
    id: 'kviz', naslov: 'Kviz', pitanja: [
      ['Gde mogu da igram online kviz na srpskom?', 'Na strani Kviz na ovom sajtu: 10 pitanja, odmah u pregledaču, bez prijave. U aplikaciji su sva pitanja, dueli i rang liste.'],
      ['Koliko pitanja ima Librum kviz?', `Preko ${BROJ_PITANJA} pitanja na srpskom, iz ${OBLASTI.length} oblasti. Najviše ih je iz opšteg znanja, preko ${OBLASTI[0].broj}.`],
      ['Iz kojih oblasti su pitanja?', `${OBLASTI.map(o => `${o.ime} (preko ${o.broj})`).join(', ')}.`],
      ['Koje vrste kviza postoje?', 'Osvajač, Karijerista, PRO kviz, Duel, Slikari, Brzi kviz, Vešanje, Book kviz i Dnevni izazov, a posebno i kvizovi po temama kao što su film, muzika, sport i istorija.'],
      ['Kako se igra PRO kviz?', 'Imaš deset života, četiri ponuđena odgovora i 20 sekundi po pitanju. Tačan odgovor donosi 10 poena, a netačan odnosi 5 poena i jedan život. Niz tačnih odgovora donosi bonus. Igraš dok imaš života.'],
      ['Kako se igra Brzi kviz?', 'Za 60 sekundi procenjuješ da li su tvrdnje tačne ili netačne. Tačan odgovor donosi 10 poena, netačan odnosi 5, a niz tačnih množi poene.'],
      ['Kako se igra Osvajač?', 'Osvajač je kviz na mapi sveta sa 171 državom. Biraš vojsku i početne države, pa napadaš susede. Prazna država se osvaja jednim tačnim odgovorom, a bitka protiv igrača ima pet pitanja. Igra od 2 do 12 igrača, a prazna mesta popunjava računar.'],
      ['Kako se igra Karijerista?', 'Biraš struku i počinješ kao junior. Runda ima deset pitanja, a tačni odgovori donose novac, ugled i stručnost. Posle probnog rada od deset rundi, sa najmanje 60 tačnih od 100, otvaraš svoju firmu.'],
      ['Kako se igra Duel?', 'Dvoje dobija ista pitanja u isto vreme. Brzi meč ima 5 pitanja, a privatna soba 10, 25 ili 50. Možeš i da pošalješ izazov, pa prijatelj ima 24 sata da odigra.'],
      ['Šta je Dnevni izazov?', 'Deset pitanja koja su tog dana ista za sve igrače. Nova stižu u ponoć, a na rang listu ide samo prvi pokušaj.'],
      ['Da li se pitanja ponavljaju?', 'Pitanje koje je bilo u tvojoj igri ne vraća se sedam dana. I posle toga najviše desetina partije može da bude već viđena, dok ne prođeš ceo fond.'],
      ['Da li su odgovori provereni?', 'Pitanja su iz javnih izvora i od naših urednika. Ako naiđeš na grešku, prijavi je zastavicom na kartici pitanja, a urednik je proveri i ispravi.'],
    ],
  },
  {
    id: 'drustvo', naslov: 'Igranje sa društvom', pitanja: [
      ['Koju igru da igramo kad smo na okupu?', 'Za četvoro i više tu su Mafija, Dvostruki agent i Zabranjene reči. Za veliko društvo je Žurka, kviz za do 30 igrača. Za dvoje do četvoro su Ne ljuti se, čoveče i Potapanje brodova.'],
      ['Kako da napravim sobu?', 'Izaberi igru, napravi sobu i pokaži kod. Ostali ga skeniraju ili upišu, a ti pokrećeš igru kad su svi tu.'],
      ['Može li da se igra na daljinu?', 'Može. Pošalješ kod ili link, pa svako igra na svom telefonu, bez obzira na to gde je.'],
      ['Šta ako nas nema dovoljno?', 'U većini igara prazna mesta popunjava računar, pa partija može da krene i kad vas je manje.'],
      ['Koja igra radi na jednom telefonu?', 'Zabranjene reči. Telefon ide iz ruke u ruku, a soba i internet nisu potrebni.'],
      ['Kako se igra Žurka?', 'Pitanja se vide na televizoru ili na jednom telefonu, a ostali odgovaraju sa svojih. Gosti skeniraju kod i igraju iz pregledača, bez aplikacije. Partija ima deset pitanja i prima od 3 do 30 igrača.'],
      ['Šta je liga?', 'Stalna ekipa koja skuplja bodove iz svih zajedničkih partija. Prvo mesto nosi 10 bodova, drugo 7, treće 5, a tabela kreće ispočetka svakog meseca.'],
    ],
  },
  {
    id: 'pravila', naslov: 'Pravila društvenih igara', pitanja: [
      ['Kako se igra Mafija?', 'Svako tajno dobija ulogu: mafija, doktor, inspektor ili građanin. Noću mafija bira žrtvu, doktor nekoga čuva, a inspektor proverava jednog igrača. Danju svi raspravljaju i glasaju ko ispada. Građani pobeđuju kad izbace svu mafiju, a mafija kad je ima koliko i ostalih igrača.'],
      ['Koliko mafijaša ima u igri Mafija?', 'Za 4 do 6 igrača jedan, za 7 do 9 igrača dva, a za 10 do 12 igrača tri.'],
      ['Da li za Mafiju treba voditelj?', 'Ne. Telefon deli uloge, vodi noć i dan i broji glasove, pa svi igraju.'],
      ['Kako se igra jamb?', 'Bacaš pet kockica, najviše tri puta u potezu, i između bacanja čuvaš one koje ti odgovaraju. Zatim upisuješ rezultat u jedno polje listića. Pobeđuje ko na kraju ima najviše poena.'],
      ['Kako se boduje jamb u Librum igrama?', 'Kenta nosi 66, 56 ili 46 poena, prema tome da li je iz prvog, drugog ili trećeg bacanja. Triling dobija dodatnih 20, ful 30, poker 40, a jamb 50 poena. Za najmanje 60 poena u gornjem delu kolone dobijaš još 30.'],
      ['Koje kolone ima jamb?', 'Četiri: na dole, slobodna, na gore i najava. Svaka ima 13 polja.'],
      ['Kako se igra Ne ljuti se, čoveče?', 'Bacaš kocku i vodiš četiri figure do cilja, a šestica izvodi figuru i daje novo bacanje. U ovoj verziji na stazi su polja sa moćima i dva portala, a u ruci imaš karte. Ko treba da bude izbačen dobija pitanje, i tačan odgovor spasava figuru.'],
      ['Kako se igra potapanje brodova?', 'Rasporediš deset brodova na tabli 10 sa 10, pa gađaš tuđe more. Pogodak daje novi hitac. Sa arsenalom imaš i radar, torpedo, raketu i avione, a svako oružje radi dok mu je brod na vodi. Igra od 2 do 4 igrača.'],
      ['Kako se igra Dvostruki agent?', 'Dva tima traže svoje agente među 25 reči. Kapiten zna ko je ko, a sme da kaže samo jednu reč i broj. Tim pogađa i pazi da ne otkrije dvostrukog agenta. Igra od 4 do 10 igrača.'],
      ['Kako se igra Karavan?', 'Trgovci pakuju robu i prijavljuju cariniku šta voze, istinito ili ne, a mogu da ponude i mito. Carinik pušta ili otvara. Uhvaćen trgovac plaća kaznu, a ako je govorio istinu, plaća carinik.'],
      ['Kako se igraju Zabranjene reči?', 'Jedan igrač objašnjava pojam, a njegov tim pogađa. Reči ispisane uz pojam ne smeju da se izgovore. Protivnik gleda preko ramena i pazi.'],
    ],
  },
  {
    id: 'reci', naslov: 'Igre reči', pitanja: [
      ['Koja su pravila za kaladont?', 'Nova reč počinje sa poslednja dva slova prethodne. Imaš 20 sekundi po potezu i tri života. Ko izgovori „kaladont” izbacuje sledećeg igrača.'],
      ['Kako se boduje Na slovo, na slovo?', 'Ako samo ti imaš odgovor u kategoriji, dobijaš 15 poena. Svoj odgovor koji niko nije ponovio nosi 10, a isti kao tuđi 5. Birate 5, 8 ili 12 pojmova po krugu.'],
      ['Kako sprečavate varanje u igri Na slovo, na slovo?', 'Ko tokom pisanja izađe iz aplikacije, odgovori mu se zaključavaju. Sumnjiv odgovor igrači mogu da ospore glasanjem.'],
      ['Šta je Uljez?', 'Svi dobiju istu reč osim jednog igrača, a niko ne zna da li je baš on taj. Posle dva kruga nagoveštaja glasate ko je uljez. Igra od 3 do 10 igrača.'],
      ['Šta je Lažno značenje?', 'Pojavi se retka reč, a svi izmisle šta bi mogla da znači. Onda među lažnim odgovorima tražite pravi. Igra od 3 do 8 igrača.'],
      ['Koje zagonetke stižu svakog dana?', 'Pet slova, Premetaljka, Lanac, Šifra, Mini ukrštenica i Zmija. Tog dana su iste za sve igrače.'],
      ['Kako se igra Pet slova?', 'Pogađaš reč od pet slova iz najviše šest pokušaja. Posle svakog pokušaja boje pokazuju koja su slova tačna, a koja su na pogrešnom mestu.'],
    ],
  },
  {
    id: 'mozgalice', naslov: 'Mozgalice i igre spretnosti', pitanja: [
      ['Koje mozgalice postoje?', 'Izvuci knjigu, Lavirint, Nacrtaj put i Složi po boji. Svaka ima 100 nivoa, ukupno 400.'],
      ['Kako se rešava Izvuci knjigu?', 'Knjige klize samo po svojoj dužini. Pomeraš ih dok crvena ne dobije slobodan put do izlaza.'],
      ['Kako se igra Složi po boji?', 'Uzimaš gornje knjige iste boje i premeštaš ih sa gomile na gomilu, dok svaka gomila ne bude jedne boje.'],
      ['Kako se igra Neboder?', 'Sprat se njiše na kranu, a dodir ga spušta na zgradu. Što preciznije spuštaš, zgrada je mirnija i viša.'],
      ['Kako se igra Do krova!?', 'Skejter sam skače sa police na policu, a ti ga prstom vodiš levo i desno. Veći zalet daje viši skok.'],
      ['Šta je Od slova do biblioteke?', 'Igra spajanja: dve iste pločice daju sledeću. Dva slova su slog, dva sloga reč, i tako sve do biblioteke.'],
    ],
  },
  {
    id: 'nalog', naslov: 'Nalog i podaci', pitanja: [
      ['Da li mi treba nalog?', 'Za solo igre ne treba. Nalog ti treba za sobe sa drugima, duele, rang liste i zajednicu. Bez naloga napredak ostaje samo na tom telefonu.'],
      ['Kako da napravim nalog?', 'U aplikaciji, preko e-pošte, Apple ili Google naloga.'],
      ['Kako radi rang lista?', 'Svaka igra sa rang listom ima dnevnu, nedeljnu, mesečnu i godišnju tabelu. Rezultat se upisuje samo kad igraš sa nalogom.'],
      ['Koje podatke čuvate?', 'E-poštu, nadimak, avatar i rezultate, a ime, grad i opis samo ako ih upišeš. Baza je u Evropskoj uniji. Podatke ne prodajemo i ne dajemo oglašivačima.'],
      ['Kako da obrišem nalog?', 'U aplikaciji otvori Profil, pa Obriši nalog. Na iPhone-u je dugme u Podešavanjima. Briše se odmah i ne može da se vrati. Možeš i da pišeš na info@librum.club sa adrese naloga, pa ga brišemo u roku od 7 dana.'],
      ['Mogu li da predložim svoje pitanje?', 'Možeš, iz aplikacije ili na strani Dodaj pitanja, uz nalog. Urednik pregleda predlog pre nego što uđe u igru.'],
    ],
  },
]
