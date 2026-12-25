#if DEBUG
import SwiftUI

/// Pregled ekrana bez naloga i mreže (samo razvojna verzija): `-proba posao|vlasnik|firma|berza|grad|cv|lista|izbor|office|runda|duel|igre…`.
/// Karijera umesto servera dobija primer podatke odavde.
enum Proba {
    static let ime = UserDefaults.standard.string(forKey: "proba")

    private static let struka = #"{"id":"programer","naziv":"Programer","naziv_z":"Programerka","opis":"Kod, računari i tehnika","ikonica":"chevron.left.forwardslash.chevron.right","oblast":"tehnika","teme":["računari","internet","matematika"]}"#
    private static func firma(_ ime: String, nivo: Int, stil: Int, korporacija: Bool = false, detalj: Bool = false, moja: Bool = false) -> String {
        var s = #"{"id":"\#(ime)","ime":"\#(ime)","korporacija":\#(korporacija),"npc":false,"vlasnik":"\#(moja ? "ja" : "x")","vlasnik_ime":"\#(moja ? "Ti" : "Jelena")","pozicija":"programer","nivo":\#(nivo),"stil":\#(stil),"udeo":"posten","kljucne":["računari","istorija","film"],"rekord":870,"rekord_ime":"Miloš","rekord_igrac":"m","zaposlenih":3,"botova":2,"zastita_do":null,"struka_udeo":60,"stres":0.05,"slobodni":[6,7]"#
        if detalj {
            s += #","ja_vlasnik":\#(moja),"kasa":7340,"odrzavanje":120,"dividenda_danas":false,"cena_nadogradnje":10000,"treba_zaposlenih":3,"aktivnih":2,"poslednji_ulazak":null,"botovi":[{"id":"1","ime":"Milica","tema":"računari","nivo":75,"pomoci_ostalo":4},{"id":"2","ime":"Marko","tema":"istorija","nivo":60,"pomoci_ostalo":5}],"zaposleni":[{"id":"a","ime":"Ana Petrović","titula":1},{"id":"b","ime":"Stefan","titula":0}],"izazovi":[],"teme":[{"tema":"računari","pitanja":420},{"tema":"istorija","pitanja":800}]"#
        }
        return s + "}"
    }
    private static let izazov = #"{"id":"z","firma":\#(firma("Nova Kula", nivo: 4, stil: 2)),"vlasnik":"ja","vlasnik_ime":"Jelena","izazivac":"b","izazivac_ime":"Stefan","pokusaj":1,"revans":false,"tema_izazivac":"film","tema1":"istorija","tema3":"sport","botova":2,"stanje":"u_toku","rok":"2030-01-01T10:00:00+00:00","ja_odigrao":false}"#

    private static func stanje() -> String {
        let vlasnik = ime == "vlasnik"
        return #"{"pozicija":\#(ime == "izbor" ? "null" : #""programer""#),"pol":"m","talenti":["brz"],"pomoci":["pola","publika","savet","pretraga"],"mirni":false,"katalog_talenata":[{"id":"brz","naziv":"Brzoprst","opis":"Dve sekunde više na svakom pitanju","ikonica":"bolt.fill"},{"id":"duelista","naziv":"Duelista","opis":"Sve četiri pomoći u duelu","ikonica":"flag.2.crossed.fill"},{"id":"stedisa","naziv":"Štediša","opis":"Održavanje firme je 20% jeftinije","ikonica":"banknote"},{"id":"mentor","naziv":"Mentor","opis":"Asistenti pomažu na jednom pitanju više","ikonica":"graduationcap.fill"}],"kapital":\#(vlasnik ? 12480 : 178),"ugled":\#(vlasnik ? 3420 : 220),"titula":\#(vlasnik ? 2 : 0),"nivo_ugleda":1,"slotova":1,"placenih_danas":7,"placenih_max":10,"probni":{"runde":\#(vlasnik ? 10 : 3),"cilj":10,"tacnih":18,"ishod":\#(vlasnik ? "2" : "null"),"danas":2},"office_pravo":\#(ime == "kljuc" ? "2" : "null"),"odmor_do":null,"odmor_ostalo":3,"posao":\#(vlasnik ? firma("Nova Kula", nivo: 4, stil: 2) : "null"),"zaposlen_od":null,"firme":[\#(vlasnik ? firma("Librum Lab", nivo: 2, stil: 1, detalj: true, moja: true) : "")],"moji_izazovi":[\#(vlasnik ? izazov : "")],"korporacija":"k","prefiksi":[],"oblici":[],"pozicije":[\#(struka),{"id":"lekar","naziv":"Lekar","naziv_z":"Lekarka","opis":"Zdravlje, telo i lekovi","ikonica":"stethoscope","oblast":"zdravlje","teme":[]},{"id":"advokat","naziv":"Advokat","naziv_z":"Advokatica","opis":"Zakon, država i društvo","ikonica":"building.columns","oblast":"pravo","teme":[]},{"id":"novinar","naziv":"Novinar","naziv_z":"Novinarka","opis":"Vesti, svet i jezik","ikonica":"newspaper","oblast":"mediji","teme":[]}]}"#
    }

    /// Primer odgovor servera za poziv, ili nil kad proba nije uključena.
    static func odgovor(_ poziv: String) -> Data? {
        guard ime != nil else { return nil }
        let s: String? = switch poziv {
        case "karijera_stanje": stanje()
        case "karijera_firma": ime == "korporacija" ? firma("Korporacija", nivo: 5, stil: 1, korporacija: true, detalj: true) : firma(ime == "firma" ? "Nova Kula" : "Librum Lab", nivo: ime == "firma" ? 4 : 2, stil: ime == "firma" ? 2 : 1, detalj: true, moja: ime != "firma")
        case "karijera_berza": "[" + [firma("Korporacija", nivo: 5, stil: 1, korporacija: true), firma("Nova Kula", nivo: 4, stil: 2), firma("Pixel", nivo: 1, stil: 5), firma("Zeleni toranj", nivo: 5, stil: 7), firma("Studio 5", nivo: 3, stil: 4)].joined(separator: ",") + "]"
        case "karijera_grad_mapa": "[" + (0..<26).map { i in i == 1 ? #"{"id":"k","ime":"Korporacija","korporacija":true,"nivo":5,"stil":1,"vlasnik_ime":"Šef","parcela":1}"# : #"{"id":"f\#(i)","ime":"\#(["Pixel", "Orbit", "Atlas", "Most", "Kvant", "Sunce"][i % 6]) \#(i)","korporacija":false,"nivo":\#(1 + i * 7 % 5),"stil":\#(1 + i * 5 % 8),"vlasnik_ime":"Jelena","parcela":\#(i)}"# }.joined(separator: ",") + "]"
        case "karijera_cv": #"{"id":"ja","ime":"Ana Petrović","avatar":null,"pozicija":"Programerka","titula":2,"ugled":3420,"kapital":12480,"neto":48200,"posao":null,"firme":[\#(firma("Librum Lab", nivo: 2, stil: 1))],"ekspertiza":[{"tema":"računari","ocena":2140},{"tema":"istorija","ocena":860},{"tema":"film","ocena":310}],"odbrana":4,"preuzimanja":2,"tacnih":1284,"rundi":171,"dogadjaji":[{"vrsta":"a","tekst":"Kancelarija Librum Lab je otvorena","kad":"2026-12-01T10:00:00+00:00"},{"vrsta":"a","tekst":"Položen probni rad sa 92 tačna","kad":"2026-11-20T10:00:00+00:00"}]}"#
        case "profil_igraca": #"{"id":"x","nadimak":"Ana Petrović","avatar":null,"od":"2025-04-01","grad":"Novi Sad","bio":"Čitam sve što ima mapu na prvoj strani.","pratilaca":128,"prati":41,"partija":356,"pomoci":{},"poslao_pitanja":12,"u_igri_pitanja":9,"igre":[{"igra":"osvajanje","partija":38,"najbolje":2140,"tacnost":74},{"igra":"pro","partija":61,"najbolje":980,"tacnost":81},{"igra":"book","partija":44,"najbolje":760,"tacnost":92},{"igra":"slikari","partija":20,"najbolje":90,"tacnost":47},{"igra":"brzi","partija":80,"najbolje":410,"tacnost":68},{"igra":"vesanje","partija":33,"najbolje":120,"tacnost":77},{"igra":"duel","partija":19,"najbolje":800,"tacnost":58}],"osvajanje_nacin":{"sam":21,"savez":12,"zajedno":5}}"#
        case "osvajanje_soba": #"{"id":"s","velicina":4,"status":"ceka","nacin":"timovi","kod":"K7QP2","timovi":["A","B","A","B"],"mesta":[{"user_id":"a","mesto":0,"nadimak":"Ana","avatar":null,"vojska":"legija"},{"user_id":"b","mesto":1,"nadimak":"Stefan","avatar":"animal_12.png","vojska":null}]}"#
        case "zajednica_tok": "[" + [("Milan", "poziv_duel", "duel", "Ko sme na duel iz geografije?", "null"), ("Katarina", "rezultat", "osvajanje", "Cela Evropa za 6 krugova!", "2140"), ("Vuk", "rezultat", "book", "", "760")].enumerated().map { i, o in
            #"{"id":\#(i),"ko":"u\#(i)","nadimak":"\#(o.0)","avatar":"animal_1\#(i).png","vrsta":"\#(o.1)","igra":"\#(o.2)","tekst":"\#(o.3)","poeni":\#(o.4),"created_at":"2026-12-24T18:00:00Z","srca":\#(i * 4 + 2),"moje_srce":\#(i == 1),"komentara":\#(i + 1),"moja":false}"# }.joined(separator: ",") + "]"
        case "rang_lista_igre": "[" + ["Jelena", "Miloš", "Ana Petrović", "Stefan", "Ivana", "Nikola", "Katarina", "Vuk"].enumerated().map { #"{"mesto":\#($0.offset + 1),"user_id":"\#($0.offset)","nadimak":"\#($0.element)","avatar":"animal_0\#($0.offset + 1).png","poeni":\#(4820 - $0.offset * 370),"partija":\#(21 - $0.offset),"prosek_ms":\#(3100 + $0.offset * 240)}"# }.joined(separator: ",") + "]"
        case "karijera_rang": "[" + ["Jelena", "Miloš", "Ana Petrović", "Stefan", "Ivana"].enumerated().map { #"{"id":"\#($0.offset)","ime":"\#($0.element)","vrednost":\#(98000 - $0.offset * 13700),"pozicija":"Programer"}"# }.joined(separator: ",") + "]"
        case "karijera_teme_pozicije": #"[{"tema":"računari","pitanja":420},{"tema":"internet","pitanja":120},{"tema":"matematika","pitanja":90},{"tema":"fizika","pitanja":60}]"#
        case "karijera_runda_pitanja", "karijera_duel_pitanja": "[" + (0..<(poziv.contains("duel") ? 30 : 10)).map { #"{"id":"p\#($0)","question_text":"\#($0 % 2 == 0 ? "Koji jezik određuje izgled veb strane?" : "Koji je naučnik prvi objasnio kretanje planeta oko Sunca i u kom delu Evrope je radio?")","options":["CSS","SQL","Java","Python"],"correct_answer":0,"tema":"računari","runda":\#($0 / 10 + 1)}"# }.joined(separator: ",") + "]"
        case "karijera_zavrsi_rundu": #"{"tacnih":8,"poeni":170,"placeno":true,"plata":68,"kasi":0,"ugled":100,"rekord":false,"probni":{"runde":4,"cilj":10,"tacnih":26,"danas":3},"placenih_danas":8}"#
        default: nil
        }
        return s.map { Data($0.utf8) }
    }

    static func dekoduj<T: Decodable>(_ poziv: String) -> T { try! JSONDecoder().decode(T.self, from: odgovor(poziv)!) }

    @MainActor @ViewBuilder static var ekran: some View {
        NavigationStack {
            switch ime {
            case "firma", "korporacija", "mojafirma": FirmaView(firmaId: "f", stanje: dekoduj("karijera_stanje")) {}
            case "berza": BerzaView(stanje: dekoduj("karijera_stanje")) {}
            case "grad": GradView(stanje: dekoduj("karijera_stanje")) {}
            case "office": OtvoriOfficeView(stanje: dekoduj("karijera_stanje"), botova: 2) {}
            case "cv": KarijeraCVView(igrac: nil)
            case "lista": KarijeraRangView()
            case "pravila": KarijeraPravilaView()
            case "runda": KarijeraRundaView(firma: (dekoduj("karijera_berza") as [Karijera.Firma])[0], probni: true, pocetnaProbnaRunda: 3) {}
            case "duelfirma": KarijeraDuelView(izazov: try! JSONDecoder().decode(Karijera.Izazov.self, from: Data(izazov.utf8)), botovi: []) {}
            case "takmicenje": TakmicenjeView()
            case "neljutise": SobaEkran(vrsta: .neljutise, ulaz: nil, igraca: 4)
            case "brodovi": SobaEkran(vrsta: .brodovi, ulaz: nil, igraca: 2)
            case "brodovi4": SobaEkran(vrsta: .brodovi, ulaz: nil, igraca: 4)
            case "skejter": SkejterView()
            case "agent": SobaEkran(vrsta: .agent, ulaz: nil, igraca: 6)
            case "karavan": SobaEkran(vrsta: .karavan, ulaz: nil, igraca: 4)
            case "naslovo": SobaEkran(vrsta: .naslovo, ulaz: nil, igraca: 4)
            case "laznoznacenje": SobaEkran(vrsta: .laznoznacenje, ulaz: nil, igraca: 4)
            case "uljez": SobaEkran(vrsta: .uljez, ulaz: nil, igraca: 5)
            case "kaladont": SobaEkran(vrsta: .kaladont, ulaz: nil, igraca: 4)
            case "najduzarec": SobaEkran(vrsta: .najduzarec, ulaz: nil, igraca: 4)
            case "zabranjene": ZabranjeneReciView()
            case "puzzle": SobaEkran(vrsta: .puzzle, ulaz: nil, igraca: 3)
            case "zurka": SobaEkran(vrsta: .zurka, ulaz: nil, igraca: 7)
            case "liga": LigaView()
            case "igraonica": IgraonicaView()
            case "korice": ScrollView { LazyVGrid(columns: Array(repeating: GridItem(), count: 3), spacing: 10) { ForEach(IgraDrustva.allCases) { KoricaIgre(igra: $0, sirina: 126) } } }.background(.white)
            case "scene": LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 5), spacing: 4) { ForEach(KvizKatalog.sve.filter { if case .tema = $0.vrsta { true } else { false } }) { KoricaTeme(stavka: $0, sirina: 74) } }.background(.white)
            case let u? where u.hasPrefix("ulaz-"): DrustvoIgraView(vrsta: VrstaDrustva(rawValue: String(u.dropFirst(5))))
            case "pocetna": PocetnaView()
            case "recnik": MojRecnikView()
            case "mozgalice": MozgaliceView()
            case "izvoz": IzvozKorica()
            case let v? where v.hasPrefix("nivoi-"): MozgaliceNivoiView(m: Mozgalica(rawValue: String(v.dropFirst(6)))!)
            case let v? where v.hasPrefix("um-"): MozgalicaIgraView(m: Mozgalica(rawValue: String(v.dropFirst(3)))!, nivo: UserDefaults.standard.integer(forKey: "nivo"))
            case "spajanje": SpajanjeView()
            case "polica": PolicaView()
            case "polica-duel": SobaEkran(vrsta: .polica, ulaz: nil, igraca: 4)
            case "neboder": NeboderView()
            case "neboder-trka": SobaEkran(vrsta: .neboder, ulaz: nil, igraca: 4)
            case "skejter-trka": SobaEkran(vrsta: .skejter, ulaz: nil, igraca: 4)
            case "jamb": SobaEkran(vrsta: .jamb, ulaz: nil, igraca: 4)
            case "mafija": DrustvoIgraView(vrsta: .mafija)
            case "mafija-igra": SobaEkran(vrsta: .mafija, ulaz: nil, igraca: 8)
            case "profil": ProfilView()
            case "rang": RangListaView()
            case "igraci": IgraciView()
            case "istrazi": IstraziView()
            case "igrereci": IgreReciView()
            case "rec-kraj": ScrollView { KrajIgreReci(igra: .petSlova, resio: true, resenje: "KNJIGA", sekundi: 74, ishod: .gotovo(nil)).padding(16) }
            case let r? where r.hasPrefix("rec-"): IgreReciView()
            case let d? where d.hasPrefix("duel-"): DuelProba(ekran: d)
            case "pocetak": PocetakView {}
            case "zajednica": IgraciTabView()
            case "nova": NovaObjavaView {}
            case "cover": CoverIzborView(cover: .constant(6))
            case "bedzevi": BedzeviView()
            case "podesavanja": PodesavanjaView()
            case "statistika": StatistikaView()
            case "uredi": IzmenaProfilaView()
            case "poziv": PozivView(postavka: nil, kod: "K7QP2")
            case "kontinenti": CekaonicaView(postavka: OsvajanjePostavka(nacin: .svakoZaSebe, igraca: 4, krugova: 12, tezina: .normalno, igraci: OsvajanjePostavka.mesta(.svakoZaSebe, 4, ime: "Ana")))
            case "cekaonica": CekaonicaView(postavka: OsvajanjePostavka(nacin: .timovi, igraca: 6, krugova: 12, tezina: .normalno, igraci: OsvajanjePostavka.mesta(.timovi, 6, ime: "Ana")))
            case "mojprofil": ScrollView { VStack(spacing: 16) { GornjaTraka(); ProfilZaglavlje(profil: dekoduj("profil_igraca"), cover: 6, promeniCover: {}) { EmptyView() }; ProfilFokus(profil: dekoduj("profil_igraca")); ProfilOstalo(profil: dekoduj("profil_igraca")) }.padding(16) }.background(Papir())
            case "kartica": KarticaRezultata(format: .story, igra: "Osvajač", naslov: "Pobeda", veliko: "1.240", detalji: ["34 države", "18 tačnih"], ilustracija: "Korica_osvajanje", ime: "Ana", avatar: nil, boja: Color(hex: 0x16503C)).scaleEffect(0.37).frame(width: 400, height: 711)
            default: if let s = KvizKatalog.stavka(ime ?? "") { KvizOdrediste(stavka: s) } else { KarijeraView() }
            }
        }
    }
}

/// Korice svih igara kao PNG u Documents/korice, za sajt i prodavnice.
private struct IzvozKorica: View {
    @State private var gotovo = 0
    var body: some View {
        Text("\(gotovo)").task {
            let m = URL.documentsDirectory.appending(path: "korice"); try? FileManager.default.createDirectory(at: m, withIntermediateDirectories: true)
            @MainActor func pisi(_ ime: String, _ v: some View) { let r = ImageRenderer(content: v); r.scale = 3; r.isOpaque = false; try? r.uiImage?.pngData()?.write(to: m.appending(path: "\(ime).png")); gotovo += 1 }
            for i in IgraDrustva.allCases { pisi(i.rawValue, KoricaIgre(igra: i, sirina: 200)) }
            for k in Knjiga.igre { pisi(k.id == "karijera" ? "karijerista" : k.id, Korica(knjiga: k, sirina: 200)) }
            for u in Mozgalica.allCases { pisi("um-\(u.rawValue)", KoricaMozgalice(m: u).frame(width: 200, height: 300).overlay(alignment: .topLeading) { Text(u.naziv).font(.system(size: 27, weight: .heavy)).tracking(-0.6).foregroundStyle(Color.tinta).padding(16) }.clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))) }
            for r in IgraReci.allCases { pisi("rec-\(r.rawValue)", KoricaReci(igra: r, sirina: 200)) }
        }
    }
}
#endif
