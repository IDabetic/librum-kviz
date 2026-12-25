import SwiftUI

/// Ključevi iz tabele rezultati_igara i njihova imena. Listu imaju samo igre gde se isti rezultat poredi za sve (vlasnik 25.12):
/// Duel je jedan na jedan, Slikari, Brzi, Book i Vešanje su sporedni, a igre za društvo imaju svoju ligu.
enum IgraListe: String, CaseIterable, Identifiable {
    case osvajanje, karijera, dnevni, pro, skejter, neboder, polica, spajanje, book, duel, slikari, brzi, vesanje
    static let naListi: [IgraListe] = [.osvajanje, .karijera, .skejter, .dnevni, .polica, .pro, .neboder, .spajanje]
    var id: String { rawValue }
    var naziv: String {
        switch self {
        case .dnevni: "Dnevni izazov"
        case .osvajanje: "Osvajač"
        case .karijera: "Karijerista"
        case .pro: "PRO kviz"
        case .book: "Book kviz"
        case .duel: "Duel"
        case .slikari: "Slikari"
        case .brzi: "Brzi kviz"
        case .vesanje: "Vešanje"
        case .skejter, .neboder, .polica, .spajanje: IgraDrustva(rawValue: rawValue)!.naziv
        }
    }
    /// Šta broji: isti rezultat za sve.
    var meri: String {
        switch self {
        case .polica, .spajanje: "Klasičan mod, najbolja partija"
        case .dnevni: "Istih deset pitanja za sve, prvi pokušaj"
        default: "Najbolja partija"
        }
    }
}

/// Korica bilo koje igre sa rang liste.
struct KoricaListe: View {
    let igra: IgraListe
    let sirina: CGFloat
    var body: some View {
        if let d = IgraDrustva(rawValue: igra.rawValue) { KoricaIgre(igra: d, sirina: sirina) }
        else if let k = Knjiga.igra(igra.rawValue) { Korica(knjiga: k, sirina: sirina) }
        else {
            VStack(alignment: .leading, spacing: 0) {
                Text("Dnevni\nizazov").font(.system(size: sirina * 0.147, weight: .heavy))
                Spacer()
                Text(Date().formatted(.dateTime.day().locale(.srpski)).filter(\.isNumber)).font(.system(size: sirina * 0.62, weight: .heavy)).tracking(-sirina * 0.03)
            }
            .foregroundStyle(.white).padding(sirina * 0.1).frame(width: sirina, height: sirina * 1.5, alignment: .leading)
            .background(Color(hex: 0xD2441F), in: RoundedRectangle(cornerRadius: max(4, sirina * 0.09), style: .continuous))
        }
    }
}

/// Rang lista iz kita, po igri i periodu (dan, nedelja, mesec, godina). Godišnja se
/// sama resetuje 1. januara jer broji samo tekuću godinu (RPC rang_lista_igre).
/// Stanja: učitavanje, greška, prazno, nisi rangiran / prijavi se.
struct RangListaView: View {
    enum Period: String, CaseIterable, Hashable {
        case dan, nedelja, mesec, godina
        var naziv: String { switch self { case .dan: "Dan"; case .nedelja: "Nedelja"; case .mesec: "Mesec"; case .godina: "Godina" } }
    }

    struct Red: Codable, Identifiable {
        let mesto: Int
        let user_id: String
        let nadimak: String
        let avatar: String?
        let poeni: Int
        let partija: Int
        let prosek_ms: Int?
        var id: String { user_id }
    }
    struct MojeMesto: Codable { let mesto: Int; let poeni: Int; let partija: Int; let prosek_ms: Int?; let ukupno: Int }

    @Environment(Sesija.self) private var sesija
    @State private var igra: IgraListe = .osvajanje
    @State private var period: Period = .nedelja
    /// „svi” ili „pratim” (ja i igrači koje pratim).
    @State private var krug = "svi"
    @State private var stanje: Ucitano<[Red]> = Kes.ucitano("rang-osvajanje-nedelja-svi")
    @State private var moje: MojeMesto?
    /// Dnevni izazov ima smisla samo za taj dan.
    private var dnevna: Bool { igra == .dnevni }
    private var vazeci: Period { dnevna ? .dan : period }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Naslov(tekst: "Rang lista", velicina: 38).padding(.top, 6)
                izborIgre
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    VStack(alignment: .leading, spacing: 2) {
                        Naslov(tekst: igra.naziv, velicina: 26).lineLimit(1).minimumScaleFactor(0.7)
                        if igra != .karijera { Text(igra.meri).font(.tekst(14)).foregroundStyle(Color.sivaTekst).lineLimit(1).minimumScaleFactor(0.8) }
                    }
                    Spacer(minLength: 8)
                    if igra != .karijera {
                        if sesija.prijavljen {
                            KrugDugme(ikonica: krug == "svi" ? "person.2" : "person.2.fill", opis: krug == "svi" ? "Prikaži samo igrače koje pratim" : "Prikaži sve igrače") { krug = krug == "svi" ? "pratim" : "svi" }
                        }
                        if !dnevna {
                            Menu {
                                Picker("Period", selection: $period) { ForEach(Period.allCases, id: \.self) { Text($0.naziv).tag($0) } }
                            } label: {
                                HStack(spacing: 5) { Text(period.naziv); Image(systemName: "chevron.down").font(.system(size: 12, weight: .heavy)) }
                                    .font(.tekst(16, .bold)).foregroundStyle(Color.mastilo).padding(.horizontal, 12).frame(height: 44).background(Color.udubljeno, in: RoundedRectangle(cornerRadius: 12))
                            }
                            .accessibilityLabel("Period: \(period.naziv)")
                        }
                    }
                }
                if igra == .karijera { KarijeraRangView(ugradjeno: true) } else { sadrzaj }
            }
            .padding(16)
        }
        .background(Papir())
        .toolbar(.hidden, for: .navigationBar)
        .task(id: "\(igra.rawValue)-\(vazeci.rawValue)-\(krug)") { await osvezi() }
        .refreshable { await osvezi() }
    }

    /// Igre stoje na polici; izabrana je viša.
    private var izborIgre: some View {
        VStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .bottom, spacing: 9) {
                    ForEach(IgraListe.naListi) { i in
                        Button { withAnimation(.snappy(duration: 0.3)) { igra = i } } label: { KoricaListe(igra: i, sirina: i == igra ? 92 : 66) }
                            .buttonStyle(BezPrigusenja()).accessibilityLabel(i.naziv).accessibilityAddTraits(i == igra ? .isSelected : [])
                    }
                }
                .padding(.horizontal, 16).frame(height: 142, alignment: .bottom)
            }
            Daska()
        }
        .padding(.horizontal, -16).sensoryFeedback(.selection, trigger: igra)
    }

    @ViewBuilder private var sadrzaj: some View {
        switch stanje {
        case .ucitava:
            HStack(alignment: .bottom, spacing: 10) { Skelet(visina: 90); Skelet(visina: 130); Skelet(visina: 70) }
            ForEach(0..<5, id: \.self) { _ in Skelet(visina: 56) }
        case .greska(let poruka):
            StanjeEkrana(maskota: .lumi, naslov: "Lista se nije učitala", tekst: poruka, dugme: "Pokušaj ponovo") { Task { await osvezi() } }
        case .gotovo(let redovi) where redovi.isEmpty:
            StanjeEkrana(maskota: .bloop, naslov: "Prazno je", tekst: "Još nema partija u ovom periodu. Prvo mesto je slobodno.")
        case .gotovo(let redovi):
            Podijum(prvi: redovi.prefix(3).map { .init(id: $0.user_id, ime: $0.nadimak, avatar: $0.avatar, vrednost: $0.poeni.srpski) }) { ProfilIgracaView(id: $0) }
            if redovi.count > 3 {
            VStack(spacing: 0) {
                ForEach(Array(redovi.dropFirst(3).enumerated()), id: \.element.id) { i, r in
                    NavigationLink { ProfilIgracaView(id: r.user_id) } label: { red(r) }.buttonStyle(.plain)
                    if i < redovi.count - 4 { Divider().overlay(Color.kremTamnija) }
                }
            }
            .mirna()
            }
            mojeMestoKartica
        }
    }

    private func red(_ r: Red) -> some View {
        HStack(spacing: 12) {
            Text("\(r.mesto)").font(.tekst(15, .bold)).monospacedDigit().frame(width: 30)
            AvatarSlika(avatar: r.avatar, velicina: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(r.nadimak).font(.tekst(16, .semibold)).lineLimit(1)
                Text(detalj(partija: r.partija, ms: r.prosek_ms)).font(.tekst(12)).foregroundStyle(Color.sivaTekst)
            }
            Spacer()
            Text(r.poeni.formatted(.number.locale(.srpski))).font(.naslov(20)).monospacedDigit()
        }
        .foregroundStyle(Color.mastilo)
        .padding(.horizontal, 14).padding(.vertical, 10)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private func detalj(partija: Int, ms: Int?) -> String {
        let p = "\(partija) \(Jezik.oblik(partija, "partija", "partije", "partija"))"
        return ms.map { "\(p), prosek \(String(format: "%.1f", locale: .srpski, Double($0) / 1000)) s" } ?? p
    }

    @ViewBuilder private var mojeMestoKartica: some View {
        if let moje {
            HStack(spacing: 12) {
                Text("\(moje.mesto)").font(.naslov(22)).frame(width: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Tvoje mesto od \(moje.ukupno)").font(.tekst(15, .bold))
                    Text(detalj(partija: moje.partija, ms: moje.prosek_ms)).font(.tekst(12))
                }
                Spacer()
                Text(moje.poeni.formatted(.number.locale(.srpski))).font(.naslov(20)).monospacedDigit()
            }
            .foregroundStyle(Color.tinta).padding(14).pop(.zuta, radijus: 18)
        } else {
            HStack(spacing: 12) {
                Image(systemName: "person.crop.circle.badge.questionmark").font(.system(size: 22))
                VStack(alignment: .leading, spacing: 2) {
                    Text(sesija.prijavljen ? "Još nisi na ovoj listi" : "Prijavi se da uđeš na listu").font(.tekst(15, .bold))
                    Text(sesija.prijavljen ? "Odigraj partiju u ovom periodu i upiši se." : "Rezultati bez naloga ostaju samo na telefonu.").font(.tekst(13))
                }
                Spacer()
            }
            .foregroundStyle(Color.tinta).padding(14).pop(.zuta, radijus: 18)
        }
    }

    private func osvezi() async {
        guard igra != .karijera else { return }
        moje = nil
        #if DEBUG
        if Proba.ime == "rang" { stanje = .gotovo(Proba.dekoduj("rang_lista_igre")); return }
        #endif
        // Poslednja lista za ove filtere se crta odmah (bez skeleta), sveža stiže tiho.
        let kljuc = "rang-\(igra.rawValue)-\(vazeci.rawValue)-\(krug)"
        stanje = Kes.ucitano(kljuc)
        do {
            let redovi: [Red] = try await Supabase.deljeni.rpc("rang_lista_igre", ["p_igra": igra.rawValue, "p_period": vazeci.rawValue, "p_broj": 50, "p_krug": krug],
                                                            token: try? await sesija.vazeciToken())
            stanje = .gotovo(redovi)
            Kes.sacuvaj(redovi, kljuc)
        } catch {
            if case .gotovo = stanje { return }
            stanje = .greska(error.localizedDescription)
        }
        if let token = try? await sesija.vazeciToken() {
            let m: [MojeMesto]? = try? await Supabase.deljeni.rpc("moje_mesto_igre", ["p_igra": igra.rawValue, "p_period": vazeci.rawValue], token: token)
            if !Task.isCancelled { moje = m?.first }
        }
    }

    /// Vrh nedelje za početnu: prva tri iz Osvajanja.
    static func ucitajVrh() async throws -> [Red] {
        try await Supabase.deljeni.rpc("rang_lista_igre", ["p_igra": "osvajanje", "p_period": "nedelja", "p_broj": 3])
    }
}

/// Prva tri mesta su knjige na polici: viša knjiga, bolje mesto; igrač stoji na svojoj.
struct Podijum<Cilj: View>: View {
    struct Mesto { let id: String; let ime: String; let avatar: String?; let vrednost: String }
    let prvi: [Mesto]
    @ViewBuilder let cilj: (String) -> Cilj

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .bottom, spacing: 8) {
                ForEach([1, 0, 2].filter { $0 < prvi.count }, id: \.self) { i in
                    let boja = [Color.zuta, .plava, .bordo][i], m = prvi[i]
                    NavigationLink { cilj(m.id) } label: {
                        VStack(spacing: 6) {
                            AvatarSlika(avatar: m.avatar, velicina: i == 0 ? 92 : 72, maskota: [Maskota.zig, .mimi, .lumi][i])
                            VStack(alignment: .leading, spacing: 0) {
                                Text("\(i + 1)").font(.system(size: 54, weight: .heavy)).tracking(-2)
                                Spacer(minLength: 0)
                                Text(m.ime).font(.tekst(15, .bold)).lineLimit(1).minimumScaleFactor(0.7)
                                Text(m.vrednost).font(.naslov(20)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
                            }
                            .foregroundStyle(boja.slova).padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading).frame(height: [190, 156, 132][i])
                            .background(boja, in: UnevenRoundedRectangle(topLeadingRadius: 12, topTrailingRadius: 12, style: .continuous))
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(i + 1). mesto: \(m.ime), \(m.vrednost)")
                }
            }
            Daska().padding(.horizontal, -16)
        }
        .padding(.top, 8)
    }
}

/// Javni profil drugog igrača: avatar, od kada igra i statistika po igri.
struct ProfilIgracaView: View {
    let id: String
    init(id: String) {
        self.id = id
        // Već viđen profil se crta odmah iz keša (bez skeleta), sveži stiže tiho.
        _stanje = State(initialValue: Kes.ucitano("profil-\(id)"))
    }
    @Environment(Sesija.self) private var sesija
    @State private var duel = false
    @State private var blokada = false
    @Environment(\.dismiss) private var nazad
    /// Odgovor RPC profil_igraca (scripts/2026-11-03_profil-kao-ig.sql); ista struktura za moj i tuđi profil.
    struct Profil: Codable {
        struct Igra: Codable { let igra: String; let partija: Int; let najbolje: Int; let prosek_ms: Int?; let tacnost: Int?; let sa_pomoci: Int? }
        struct Pitanja: Codable { let odgovora: Int; let jedinstvenih: Int; let ponovljenih: Int; let tacnost: Int?; let prosek_ms: Int? }
        struct VebIgra: Codable {
            let partija: Int?; let rekord: Int?; let max_pitanja: Int?; let niz: Int?; let zanr: String?
            let pobeda: Int?; let bodovi: Int?; let tacnih: Int?; let tacnost: Int?; let poraza: Int?; let nereseno: Int?
        }
        struct Veb: Codable { let pro: VebIgra?; let book: VebIgra?; let vesanje: VebIgra?; let brzi: VebIgra?; let duel: VebIgra?; let kafana: VebIgra?; let teme: VebIgra? }
        struct Skoro: Codable { let igra: String; let poeni: Int?; let kad: String }
        var id: String?
        let nadimak: String
        let avatar: String?
        var cover: Int?
        let od: String?
        let igre: [Igra]
        let pomoci: [String: Int]?
        var ime: String?
        var grad: String?
        var bio: String?
        var pratilaca: Int?
        var prati: Int?
        var ja_pratim: Bool?
        var autor_pitanja: Int?
        var poslao_pitanja: Int?
        var u_igri_pitanja: Int?
        var pitanja: Pitanja?
        var partija: Int?
        var veb: Veb?
        var skoro: [Skoro]?
        /// Osvajanje: koliko partija sam, u savezu i zajedno (vlasnik 04.11).
        struct NacinOsvajanja: Codable { let sam: Int; let savez: Int; let zajedno: Int; var izdaje: Int? = nil; var verno: Int? = nil }
        var osvajanje_nacin: NacinOsvajanja?
    }
    @State private var stanje: Ucitano<Profil> = .ucitava
    @Environment(\.colorScheme) private var scheme
    private var naCoveru: Bool { if case .gotovo = stanje { true } else { false } }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                GornjaTraka().environment(\.colorScheme, naCoveru ? .dark : scheme)
                switch stanje {
                case .ucitava:
                    Skelet(visina: 120, radijus: 60).frame(width: 120)
                    Skelet(visina: 30).frame(width: 180)
                    ForEach(0..<3, id: \.self) { _ in Skelet(visina: 70) }
                case .greska(let poruka):
                    StanjeEkrana(maskota: .lumi, naslov: "Profil se nije učitao", tekst: poruka, dugme: "Pokušaj ponovo") { Task { await ucitaj() } }
                case .gotovo(let p):
                    ProfilZaglavlje(profil: p) {
                        if sesija.prijavljen && sesija.korisnikId != id {
                            HStack(spacing: 10) {
                                Button {
                                    Task {
                                        let prati = !(p.ja_pratim ?? false)
                                        if await Drustvo.prati(sesija, id: id, da: prati) { await ucitaj(tiho: true) }
                                    }
                                } label: { Label((p.ja_pratim ?? false) ? "Pratiš" : "Prati", systemImage: (p.ja_pratim ?? false) ? "checkmark" : "person.badge.plus") }
                                    .buttonStyle(DugmeStil(vrsta: (p.ja_pratim ?? false) ? .sekundarno : .primarno))
                                Button { duel = true } label: { Label("Izazovi", systemImage: "bolt") }.buttonStyle(.zuto)
                                NavigationLink { RazgovorView(sa: id, nadimak: p.nadimak, avatar: p.avatar) } label: { ikonica("paperplane") }
                                    .accessibilityLabel("Pošalji poruku")
                                Button { blokada = true } label: { ikonica("hand.raised") }.accessibilityLabel("Blokiraj")
                            }
                        }
                    }
                    ProfilStatistike(profil: p)
                }
            }
            .padding(16)
        }
        .background(Papir())
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .statusBarHidden(naCoveru)
        .task { await ucitaj() }
        .overlay {
            if blokada, case .gotovo(let p) = stanje {
                Dijalog(naslov: "Blokirati \(p.nadimak)?", tekst: "Više se nećete videti: ni objave, ni komentari, ni poruke. Praćenje se briše.",
                        potvrda: "Blokiraj", odustani: "Odustani", opasno: true) {
                    blokada = false
                    Task { if await Zajednica.radnja(sesija, "blokiraj", ["p_id": id, "p_da": true]) { nazad() } }
                } zatvori: { blokada = false }
            }
        }
        .navigationDestination(isPresented: $duel) {
            // Vlasnik 03.11: izazov ide kroz lobi (igra po izboru, rival prihvata ili odbija), ne kreće sam.
            if case .gotovo(let p) = stanje { TakmicenjeView(pozovi: (id, p.nadimak)) }
        }
    }

    private func ikonica(_ ime: String) -> some View {
        Image(systemName: ime).font(.system(size: 17, weight: .bold)).foregroundStyle(Color.mastilo)
            .frame(width: 54, height: 54).background(Color.kartica, in: RoundedRectangle(cornerRadius: 16))
    }

    /// `tiho`: posle praćenja se brojevi osveže bez skeleta.
    private func ucitaj(tiho: Bool = false) async {
        if !tiho, case .ucitava = stanje { stanje = Kes.ucitano("profil-\(id)") }
        do {
            let p: Profil = try await Supabase.deljeni.rpc("profil_igraca", ["p_id": id], token: try? await sesija.vazeciToken())
            stanje = .gotovo(p)
            Kes.sacuvaj(p, "profil-\(id)")
        } catch {
            if case .gotovo = stanje { return }
            stanje = .greska(error.localizedDescription)
        }
    }
}

/// Statistika po igri (kao kartice na starom profilu sajta) i upotreba pomoći.
struct StatistikaPoIgrama: View {
    let profil: ProfilIgracaView.Profil

    var body: some View {
        let ukupno = profil.igre.reduce(0) { $0 + $1.partija }
        let brzine = profil.igre.compactMap(\.prosek_ms)
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                Plocica(ikonica: "gamecontroller", vrednost: "\(ukupno)", naziv: "Partija")
                Plocica(ikonica: "bolt", vrednost: brzine.isEmpty ? "–" : String(format: "%.1f s", locale: .srpski, Double(brzine.reduce(0, +)) / Double(brzine.count) / 1000),
                        naziv: "Prosek odgovora", boja: .narandzasta)
                Plocica(ikonica: "lifepreserver", vrednost: ukupno == 0 ? "–" : "\(profil.igre.reduce(0) { $0 + ($1.sa_pomoci ?? 0) } * 100 / ukupno)%",
                        naziv: "Sa pomoći", boja: .roze)
            }
            PomocUpotreba(poVrsti: profil.pomoci ?? [:])
            if let n = profil.osvajanje_nacin, n.sam + n.savez + n.zajedno > 0 { NacinOsvajanjaView(nacin: n) }
            if profil.igre.isEmpty {
                StanjeEkrana(maskota: .bloop, naslov: "Još nema partija", tekst: "Kad se odigra prva igra sa nalogom, rezultati će stajati ovde.")
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(profil.igre.enumerated()), id: \.offset) { i, g in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(IgraListe(rawValue: g.igra)?.naziv ?? (g.igra == "tema" ? "Teme" : g.igra)).font(.tekst(15, .bold))
                                Text(["\(g.partija) \(Jezik.oblik(g.partija, "partija", "partije", "partija"))", g.tacnost.map { "\($0)% tačno" },
                                      g.prosek_ms.map { String(format: "%.1f s po odgovoru", locale: .srpski, Double($0) / 1000) },
                                      (g.sa_pomoci ?? 0) > 0 ? "pomoć u \(g.sa_pomoci!)" : nil].compactMap { $0 }.joined(separator: ", "))
                                    .font(.tekst(12)).foregroundStyle(Color.sivaTekst)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 0) {
                                Text(g.najbolje.formatted(.number.locale(.srpski))).font(.naslov(20)).monospacedDigit()
                                Oznaka(tekst: "rekord")
                            }
                        }
                        .padding(14)
                        if i < profil.igre.count - 1 { Divider().overlay(Color.kremTamnija) }
                    }
                }
                .mirna()
            }
        }
    }
}

/// Koju pomoć igrač koristi i koliko često (ključ vrste → broj).
struct PomocUpotreba: View {
    let poVrsti: [String: Int]
    static let nazivi = ["polaPola": "50/50", "nagovestaj": "Nagoveštaj", "vreme": "Dodatno vreme", "preskok": "Preskok", "slovo": "Otkriveno slovo"]

    var body: some View {
        let ukupno = poVrsti.values.reduce(0, +)
        if ukupno > 0 {
            VStack(alignment: .leading, spacing: 8) {
                Text("Pomoći").font(.tekst(15, .bold))
                ForEach(poVrsti.sorted { $0.value > $1.value }, id: \.key) { k, v in
                    HStack(spacing: 10) {
                        Text(Self.nazivi[k] ?? k).font(.tekst(14, .semibold)).frame(width: 120, alignment: .leading)
                        GeometryReader { g in
                            RoundedRectangle(cornerRadius: 4).fill(Color.udubljeno)
                                .overlay(alignment: .leading) { RoundedRectangle(cornerRadius: 4).fill(Color.roze).frame(width: g.size.width * Double(v) / Double(ukupno)) }
                        }
                        .frame(height: 8)
                        Text("\(v)×").font(.tekst(13, .bold)).monospacedDigit().frame(width: 40, alignment: .trailing)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(14).frame(maxWidth: .infinity, alignment: .leading).mirna()
        }
    }
}


/// Kako igrač igra Osvajanje: najčešći način istaknut, ispod udeo sva tri (sam, savez, zajedno).
struct NacinOsvajanjaView: View {
    let nacin: ProfilIgracaView.Profil.NacinOsvajanja

    var body: some View {
        let ukupno = max(1, nacin.sam + nacin.savez + nacin.zajedno)
        let redovi: [(String, String, Int)] = [("person.fill", "Sam", nacin.sam), ("person.2.wave.2.fill", "U savezu", nacin.savez), ("person.2.fill", "Zajedno u timu", nacin.zajedno)]
        let najcesci = redovi.max { $0.2 < $1.2 }!
        VStack(alignment: .leading, spacing: 10) {
            Oznaka(tekst: "Kako igra Osvajača")
            HStack(spacing: 10) {
                Image(systemName: najcesci.0).font(.system(size: 18, weight: .bold)).frame(width: 40, height: 40)
                    .background(Color.zuta, in: RoundedRectangle(cornerRadius: 12)).foregroundStyle(Color.tinta)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Najčešće: \(najcesci.1.lowercased())").font(.tekst(16, .bold))
                    Text("\(ukupno) \(ukupno == 1 ? "partija" : "partija") Osvajača").font(.tekst(12)).foregroundStyle(Color.sivaTekst)
                }
            }
            if (nacin.izdaje ?? 0) > 0 || (nacin.verno ?? 0) > 0 {
                HStack(spacing: 8) {
                    Image(systemName: (nacin.izdaje ?? 0) > (nacin.verno ?? 0) ? "hand.raised.slash.fill" : "link")
                        .font(.system(size: 14, weight: .bold)).foregroundStyle((nacin.izdaje ?? 0) > (nacin.verno ?? 0) ? Color.crvena : Color.teal)
                    Text((nacin.izdaje ?? 0) > (nacin.verno ?? 0) ? "Nož u leđa, izdaje: \(nacin.izdaje ?? 0)" : "Veran saveznik: \(nacin.verno ?? 0) saveza do kraja, izdaja \(nacin.izdaje ?? 0)")
                        .font(.tekst(13, .bold))
                }
            }
            ForEach(redovi, id: \.1) { r in
                HStack(spacing: 10) {
                    Text(r.1).font(.tekst(13, .semibold)).frame(width: 110, alignment: .leading)
                    GeometryReader { g in
                        RoundedRectangle(cornerRadius: 4).fill(Color.udubljeno)
                            .overlay(alignment: .leading) { RoundedRectangle(cornerRadius: 4).fill(Color.teal).frame(width: g.size.width * Double(r.2) / Double(ukupno)) }
                    }
                    .frame(height: 10)
                    Text("\(r.2)").font(.tekst(13, .bold)).monospacedDigit().frame(width: 30, alignment: .trailing)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .foregroundStyle(Color.mastilo)
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).mirna()
    }
}
