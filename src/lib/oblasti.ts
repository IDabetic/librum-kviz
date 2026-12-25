/** Brojevi iz baze 25.12.2026 (samo aktivna pitanja), zaokruženi naniže da tvrdnja „preko” ostane tačna. */
export const BROJ_PITANJA = '160.000'

type Primer = [pitanje: string, odgovor: string]
export type Oblast = { id: string; ime: string; broj: string; opis: string; primeri: Primer[] }

/** Oblasti opšteg kviza (questions.tags), od najveće. Primeri su prava pitanja iz igre. */
export const OBLASTI: Oblast[] = [
  { id: 'opste-znanje', ime: 'Opšte znanje', broj: '41.000', opis: 'Od svega po malo, za zagrevanje.', primeri: [
    ['Koje godine je Jurij Gagarin postao prvi čovek u svemiru i podignut Berlinski zid?', '1961.'],
    ['Confoederatio Helvetica je latinski naziv koje današnje zemlje?', 'Švajcarske'],
    ['Gubitak čega je alopecija?', 'Kose']] },
  { id: 'film-i-tv', ime: 'Film i TV', broj: '19.000', opis: 'Filmovi, serije, glumci i reditelji.', primeri: [
    ['U kom filmu sa Brusom Vilisom dečak kaže „Vidim mrtve ljude”?', 'Šesto čulo'],
    ['U kom filmu Orsona Velsa poslednja reč glavnog junaka, „Rosebud”, označava njegove dečje sanke?', 'Građanin Kejn'],
    ['Koji glumac je igrao brodolomnika Čaka Nolanda u filmu „Brodolomnik” iz 2000. godine?', 'Tom Henks']] },
  { id: 'knjizevnost', ime: 'Književnost', broj: '13.000', opis: 'Pisci, dela i likovi.', primeri: [
    ['U kom romanu se ljubavna priča razvija između Elizabet Benet i gospodina Darsija?', 'Gordost i predrasuda'],
    ['Kako se zove Romkinja u romanu „Zvonar Bogorodičine crkve”?', 'Esmeralda'],
    ['Koja engleska spisateljica je autorka romana „Frankenštajn” iz 1818?', 'Meri Šeli']] },
  { id: 'muzika', ime: 'Muzika', broj: '13.000', opis: 'Pevači, bendovi, albumi i hitovi, domaći i strani.', primeri: [
    ['Srđan Gojković Gile se proslavio kao frontmen kog srpskog rok benda?', 'Električni orgazam'],
    ['Ko je komponovao muziku za prvi film „Istrebljivač”?', 'Vangelis'],
    ['Koji je ruski kompozitor 1909. napisao čuveni, izuzetno težak Treći klavirski koncert?', 'Sergej Rahmanjinov']] },
  { id: 'geografija', ime: 'Geografija', broj: '13.000', opis: 'Države, prestonice, reke i planine.', primeri: [
    ['Koja dva poluostrva razdvaja Jadransko more?', 'Apeninsko i Balkansko'],
    ['Koji grad, administrativno središte ruske eksklave, je nekada bio pruski grad Kenigsberg?', 'Kalinjingrad'],
    ['Kako se zovu gradske četvrti na koje je podeljen Pariz?', 'Arondismani']] },
  { id: 'istorija', ime: 'Istorija', broj: '10.000', opis: 'Vladari, bitke i velike godine.', primeri: [
    ['Koji vojvoda je komandovao u Kolubarskoj bici?', 'Živojin Mišić'],
    ['Kako se zvala nenasilna revolucija u Čehoslovačkoj 1989?', 'Plišana revolucija'],
    ['Dvestogodišnjica koje čuvene bitke je obeležena 18. juna 2015?', 'Bitke kod Vaterloa']] },
  { id: 'sport', ime: 'Sport', broj: '9.000', opis: 'Fudbal, košarka, olimpijske igre i rekordi.', primeri: [
    ['Kako se zove stadion na kome se održava Otvoreno prvenstvo Francuske u tenisu?', 'Rolan Garos'],
    ['U kojoj se zemlji smatra da je nastao šah?', 'U Indiji'],
    ['Koja vrsta rvanja se izvodi u tokijskoj dvorani Kokugikan?', 'Sumo']] },
  { id: 'jezik', ime: 'Jezik', broj: '7.500', opis: 'Reči, izrazi, poreklo i pravopis.', primeri: [
    ['Koja je srpska reč za hrvatsku reč „prosinac”?', 'Decembar'],
    ['Kantonski i mandarinski su oblici kog jezika?', 'Kineskog'],
    ['Šta je na ruskom „šapka”?', 'Kapa']] },
  { id: 'nauka', ime: 'Nauka', broj: '4.800', opis: 'Fizika, hemija, biologija i svemir.', primeri: [
    ['Koji element ima simbol Ag?', 'Srebro'],
    ['Kako se zove položaj planete kad je najbliža Suncu?', 'Perihel'],
    ['Koji je monah i naučnik postavio temelje genetike?', 'Mendel']] },
  { id: 'priroda', ime: 'Priroda', broj: '4.200', opis: 'Životinje, biljke i pojave.', primeri: [
    ['Koja se ptica smatra nacionalnim simbolom Novog Zelanda?', 'Kivi'],
    ['Tardigradi su životinje poznate i pod kojim imenom?', 'Vodeni medvedi'],
    ['Kojih životinja se plaše oni koji pate od musofobije?', 'Miševa i pacova']] },
  { id: 'religija-i-mitologija', ime: 'Religija i mitologija', broj: '2.500', opis: 'Bogovi, mitovi i sveti spisi.', primeri: [
    ['Kako se u grčkoj mitologiji, posebno u „Odiseji”, naziva div sa jednim okom nasred čela?', 'Kiklop'],
    ['Prema Bibliji, ko je otac Hama, Sima i Jafeta?', 'Noje'],
    ['Kako se, prema Bibliji, zvao ubica kog je Pilat pustio umesto Isusa?', 'Varava']] },
  { id: 'umetnost', ime: 'Umetnost', broj: '2.400', opis: 'Slikari, vajari i velika dela.', primeri: [
    ['Koji je francuski slikar ovekovečio kabare Mulen Ruž na plakatima i slikama?', 'Anri de Tuluz-Lotrek'],
    ['U kojoj zemlji je rođen slikar Pablo Pikaso?', 'U Španiji'],
    ['Kako se zove osoba koja osmišljava plesne pokrete u baletu ili mjuziklu?', 'Koreograf']] },
  { id: 'hrana-i-pice', ime: 'Hrana i piće', broj: '2.300', opis: 'Kuhinje sveta i domaća jela.', primeri: [
    ['Kako se zove makedonsko jelo od pasulja u glinenoj posudi?', 'Tavče gravče'],
    ['Kako se zove sitan kiseli krastavčić?', 'Kornišon'],
    ['Pod kojim je imenom poznatiji NaCl?', 'Kuhinjska so']] },
  { id: 'licnosti', ime: 'Ličnosti', broj: '1.800', opis: 'Poznati Srbi kroz vekove.', primeri: [
    ['U kojoj oblasti je poznata ličnost Nikola Pašić?', 'Politika'],
    ['U kojoj oblasti je poznata ličnost Bora Todorović?', 'Gluma'],
    ['Kojim sportom se bavio Viktor Troicki, rođen 1986. godine?', 'Tenis']] },
  { id: 'kultura-i-tradicija', ime: 'Kultura i tradicija', broj: '1.800', opis: 'Običaji, praznici i domaća scena.', primeri: [
    ['Ko izvodi pesmu „Par godina za nas”?', 'Ekatarina Velika'],
    ['U kom delu se pojavljuje lik Lotika?', 'Na Drini ćuprija'],
    ['Kom književnom razdoblju pripada Janko Veselinović?', 'Realizam']] },
  { id: 'tehnika', ime: 'Tehnika', broj: '1.100', opis: 'Računari, izumi i mašine.', primeri: [
    ['Koja računarska kompanija ima nadimak „Veliki plavi”?', 'IBM'],
    ['.is je internet oznaka koje zemlje?', 'Islanda'],
    ['U kom gradu je sedište automobilske kompanije Fiat?', 'U Torinu']] },
]

/** Struke u Karijeristi (karijera_pozicije); svaka ima svoja pitanja. */
export const STRUKE = 'marketing, novinarstvo, pravo, medicina, inženjerstvo, programiranje, bankarstvo, istorija, izdavaštvo, muzeji, muzička i filmska produkcija, turizam, diplomatija, kuvanje, nauka, veterina, psihologija, sportski menadžment i moda'
