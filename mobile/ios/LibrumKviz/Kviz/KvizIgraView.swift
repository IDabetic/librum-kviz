import SwiftUI

// MARK: 04 Detalji kviza

/// Detalji kviza iz kita: naslovna kartica, tri podatka, najbolji rezultat i start.
/// Stanja: zaključano (nivo), nije moglo da počne, pokreće se.
struct KvizDetaljiView: View {
    @Environment(Napredak.self) private var napredak
    @Environment(\.dismiss) private var zatvori
    let stavka: KvizStavka

    enum Start: Equatable { case miruje, pokrece, greska(String) }
    @State private var start: Start = .miruje
    @State private var pitanja: [Pitanje] = []
    @State private var igra = false

    private var zakljucano: Bool { napredak.nivo < stavka.nivo }

    var body: some View {
        GeometryReader { g in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ScenaTeme(id: stavka.id, ziva: !igra).frame(width: g.size.width, height: g.size.width * 1.5)
                        .frame(height: min(g.size.width * 1.1, 470) + g.safeAreaInsets.top, alignment: .bottom).clipped()
                    VStack(alignment: .leading, spacing: 20) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(stavka.naslov).font(.naslov(50)).tracking(-2.4).lineLimit(2).minimumScaleFactor(0.6)
                            Text(stavka.opis).font(.tekst(18, .medium)).fixedSize(horizontal: false, vertical: true)
                        }
                        rekord
                        if case .greska(let poruka) = start {
                            Label(poruka, systemImage: "exclamationmark.triangle.fill").font(.tekst(16, .bold)).foregroundStyle(Color.zuta).fixedSize(horizontal: false, vertical: true)
                        }
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Kako se igra").font(.naslov(24)).tracking(-0.7)
                            ForEach(stavka.pravila, id: \.self) { Text($0).font(.tekst(16)).fixedSize(horizontal: false, vertical: true) }
                        }
                    }
                    .padding(.horizontal, 18).padding(.top, 18).padding(.bottom, 24)
                }
            }
            .ignoresSafeArea(edges: .top)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Button { Task { await pokreni() } } label: {
                if start == .pokrece { HStack(spacing: 10) { ProgressView().tint(Color.tinta); Text("Pokrećem…") } } else {
                    Text(zakljucano ? "Otključava se na nivou \(stavka.nivo)" : start == .miruje ? "Igraj" : "Pokušaj ponovo")
                }
            }
            .buttonStyle(.zuto).disabled(zakljucano || start == .pokrece)
            .padding(.horizontal, 18).padding(.vertical, 10).background(Color(hex: ScenaTeme.tamna(stavka.id)).ignoresSafeArea())
        }
        .foregroundStyle(.white).environment(\.colorScheme, .dark)
        .background(Color(hex: ScenaTeme.tamna(stavka.id)).ignoresSafeArea())
        .overlay(alignment: .top) {
            HStack {
                KrugDugme(ikonica: "chevron.left", opis: "Nazad") { zatvori() }.background(.white, in: Circle())
                Spacer()
                ShareLink(item: URL(string: "https://kviz.librum.club")!, message: Text("Igraj „\(stavka.naslov)” u Librum igrama")) {
                    Image(systemName: "square.and.arrow.up").font(.system(size: 17, weight: .bold)).foregroundStyle(Color.tinta).frame(width: 44, height: 44).background(.white, in: Circle())
                }
                .accessibilityLabel("Podeli")
            }
            .environment(\.colorScheme, .light).padding(.horizontal, 12)
        }
        .statusBarHidden()
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .fullScreenCover(isPresented: $igra) { KvizIgraView(stavka: stavka, pitanja: pitanja) }
    }

    /// Deset hrbata za deset pitanja: pun je svaki iz tvog najboljeg rezultata.
    private var rekord: some View {
        let naj = napredak.s.najbolje[stavka.id]
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .bottom, spacing: 4) {
                ForEach(0..<10, id: \.self) { i in
                    let puna = i < (naj ?? 0)
                    UnevenRoundedRectangle(topLeadingRadius: 4, topTrailingRadius: 4).fill(puna ? Color.zuta : .white.opacity(0.16)).frame(height: [52, 44, 58, 48, 54, 42, 56, 46, 60, 50][i])
                        .overlay(alignment: .top) { VStack(spacing: 3) { Color.tinta.opacity(puna ? 0.5 : 0.25).frame(height: 1.5); Color.tinta.opacity(puna ? 0.5 : 0.25).frame(height: 1.5) }.padding(.top, 8) }
                }
            }
            .overlay(alignment: .bottom) { Color.black.opacity(0.35).frame(height: 5).offset(y: 5) }
            .accessibilityHidden(true)
            Text((naj.map { $0 == 10 ? "Savršeno, svih 10. " : "Tvoj rekord je \($0) od 10. " } ?? (zakljucano ? "Ti si na nivou \(napredak.nivo), fali još \(napredak.xpUNivou.treba - napredak.xpUNivou.imam) XP do sledećeg. " : "Ova tema te još čeka. ")) + "\(stavka.brojPitanja) pitanja, oko \(stavka.brojPitanja * stavka.sekundi / 60) minuta, \(stavka.tezina.lowercased()).")
                .font(.tekst(16, .semibold)).padding(.top, 6).fixedSize(horizontal: false, vertical: true)
        }
    }

    private func pokreni() async {
        guard case .tema(let fond, let zanr, let tesko) = stavka.vrsta else { return }
        start = .pokrece
        do {
            pitanja = try await PaketPitanja.deljeni.kviz(Fond(rawValue: fond) ?? .opste, zanr: zanr, tesko: tesko, broj: stavka.brojPitanja)
            // Sve slike kreću odmah; prva se čeka ovde (ekran „pokreće”), ostale stižu dok igraš.
            let slike = pitanja.compactMap { $0.slika.flatMap(URL.init(string:)) }
            SlikeUnapred.deljene.pripremi(slike)
            if let prva = slike.first { _ = await SlikeUnapred.deljene.slika(prva) }
            start = .miruje
            igra = true
        } catch {
            start = .greska(error.localizedDescription)
        }
    }
}

/// Slika pitanja: iz keša unapred preuzetih (SlikeUnapred) bez čekanja, inače čim stigne.
struct SlikaPitanja: View {
    let url: URL
    let najvisa: CGFloat
    let spremna: () -> Void
    @State private var slika: UIImage?
    @State private var neuspeh = false

    init(url: URL, najvisa: CGFloat, spremna: @escaping () -> Void) {
        self.url = url; self.najvisa = najvisa; self.spremna = spremna
        _slika = State(initialValue: MainActor.assumeIsolated { SlikeUnapred.deljene.gotova(url) })
    }

    var body: some View {
        Group {
            if let s = slika.map(Image.init(uiImage:)) {
                // Okvir prati oblik slike (cela slika, bez sečenja); kad uska uspravna slika
                // udari u najveću visinu, ivice puni zamućena kopija iste slike umesto belog.
                s.resizable().scaledToFit()
                    .frame(maxHeight: najvisa)
                    .frame(maxWidth: .infinity)
                    .background { s.resizable().scaledToFill().blur(radius: 22).overlay(Color.black.opacity(0.12)) }
                    .clipped()
            } else if neuspeh {
                Label("Slika nije stigla. Pogađaj po nazivu dela.", systemImage: "photo.badge.exclamationmark")
                    .font(.tekst(13, .bold)).foregroundStyle(Color.tinta).frame(maxWidth: .infinity, minHeight: 120)
            } else {
                Skelet(visina: 230, radijus: 14)
            }
        }
        .task(id: url) {
            neuspeh = false
            slika = SlikeUnapred.deljene.gotova(url)
            if slika == nil { slika = await SlikeUnapred.deljene.slika(url) }
            neuspeh = slika == nil
            spremna()
        }
    }
}

// MARK: 05–09 Igra

/// Ceo tok jedne partije: spremi se → pitanja → rezultati → pregled.
struct KvizIgraView: View {
    @Environment(\.dismiss) private var zatvori
    @Environment(Napredak.self) private var napredak
    @Environment(Sesija.self) private var sesija
    let stavka: KvizStavka
    let pitanja: [Pitanje]

    enum Faza { case spremiSe, pitanje, rezultati, pregled }
    @State private var faza: Faza = .spremiSe
    @State private var kviz = KlasicniKviz()
    @State private var prikazi: [Prikaz] = []
    @State private var pocetak = Date()
    @State private var ishod: Napredak.Ishod?
    @State private var prethodniNajbolji: Int?

    var body: some View {
        ZStack {
            switch faza {
            case .spremiSe:
                SpremiSeView(stavka: stavka, spremno: !prikazi.isEmpty) { pocetak = Date(); withAnimation { faza = .pitanje } }
            case .pitanje:
                KvizPitanjaView(stavka: stavka, prikazi: prikazi, kviz: $kviz, prekini: { zatvori() }) { zavrsi() }
                    .bezSvajpaNazad()
            case .rezultati:
                KvizRezultatiView(stavka: stavka, kviz: kviz, sekundi: Int(Date().timeIntervalSince(pocetak)), ishod: ishod, prethodniNajbolji: prethodniNajbolji,
                                  pregled: { withAnimation { faza = .pregled } }, ponovo: { ponovo() }, zatvori: { zatvori() })
            case .pregled:
                KvizPregledView(kviz: kviz) { withAnimation { faza = .rezultati } }
            }
        }
        .task { prikazi = pitanja.map(Prikaz.init) }
    }

    private func zavrsi() {
        prethodniNajbolji = napredak.s.najbolje[stavka.id]
        let kat = stavka.kategorija == "Knjige" ? "Knjige, \(stavka.naslov)" : stavka.kategorija
        let mereni = kviz.zapisi.filter { !$0.preskoceno }
        let rezultat = zavrsiPartiju(napredak, sesija, igra: stavka.id == "dnevni" ? "dnevni" : stavka.id.hasPrefix("slikari") ? "slikari" : "tema", kviz: stavka.id, poeni: kviz.poeni,
                                     tacnih: kviz.tacnih, netacnih: kviz.netacnih, kategorija: kat, brzih: kviz.brzih,
                                     prosekMs: prosek(mereni.reduce(0) { $0 + $1.ms }, mereni.count),
                                     odgovori: mereni.map { ($0.prikaz.id, $0.tacno) })
        ishod = rezultat
        withAnimation { faza = .rezultati }
    }

    private func ponovo() {
        kviz = KlasicniKviz()
        prikazi = pitanja.shuffled().map(Prikaz.init)
        ishod = nil
        withAnimation { faza = .spremiSe }
    }
}

// MARK: 05 Spremi se

struct SpremiSeView: View {
    let stavka: KvizStavka
    let spremno: Bool
    let kreni: () -> Void
    @Environment(\.dismiss) private var zatvori
    @State private var broj = 3

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                KrugDugme(ikonica: "xmark", opis: "Zatvori") { zatvori() }.environment(\.colorScheme, .dark)
                Spacer()
                Text(stavka.naslov).font(.tekst(17, .semibold))
                Spacer()
                Color.clear.frame(width: 44, height: 44)
            }
            Spacer()
            ScenaTeme(id: stavka.id, ziva: true).frame(width: 190, height: 285).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous)).shadow(color: .black.opacity(0.3), radius: 14, y: 8).rotationEffect(.degrees(-3))
            Spacer()
            if spremno {
                Text(broj > 0 ? "\(broj)" : "Kreni!").font(.system(size: broj > 0 ? 170 : 84, weight: .heavy)).tracking(-4)
                    .lineLimit(1).minimumScaleFactor(0.4).frame(height: 170, alignment: .leading)
                    .contentTransition(.numericText(countsDown: true))
            } else {
                ProgressView().tint(.white).scaleEffect(1.8).frame(maxWidth: .infinity).accessibilityLabel("Povezujem")
            }
            Text("Spremi se").font(.naslov(34)).tracking(-1)
            Text("\(stavka.brojPitanja) pitanja, \(stavka.sekundi) sekundi za svako. Brži odgovor vredi više.")
                .font(.tekst(18)).padding(.top, 6).padding(.bottom, 26)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // Isti pad boje kao na pitanju: uči te kako se čita vreme pre nego što krene.
        .statusBarHidden()
        .background { NivoVremena(boja: stavka.bojaIgre, proslo: Double(3 - broj) / 3 * 0.75).animation(.easeInOut(duration: 0.7), value: broj) }
        .sensoryFeedback(.impact(weight: .medium), trigger: broj)
        .task(id: spremno) {
            guard spremno else { return }
            Zvuk.pusti(.odbrojavanje, jacina: 0.45)
            for b in [2, 1, 0] { try? await Task.sleep(for: .milliseconds(800)); withAnimation { broj = b } }
            try? await Task.sleep(for: .milliseconds(500))
            kreni()
        }
    }
}

// MARK: 06–07 Pitanje i odgovor

struct KvizPitanjaView: View {
    @Environment(Napredak.self) private var napredak
    @Environment(Mreza.self) private var mreza
    let stavka: KvizStavka
    let prikazi: [Prikaz]
    @Binding var kviz: KlasicniKviz
    let prekini: () -> Void
    let gotovo: () -> Void

    @State private var redni = 0
    @State private var ostalo: Double = 15
    @State private var ukupnoVreme: Double = 15
    @State private var izabran: Int?
    @State private var otkriveno = false
    @State private var isteklo = false
    @State private var prekid = false
    @State private var sklonjeni: Set<Int> = []
    @State private var nagovestaj: String?
    @State private var poslednji: (ukupno: Int, brzina: Int, niz: Int) = (0, 0, 0)
    @State private var pocetakPitanja = Date()
    /// Sat ne teče dok slika ne stigne (Picture Round), da spora mreža ne krade vreme.
    @State private var slikaSpremna = false
    /// Visina ekrana: slika dobija četvrtinu, da kartica sa 4 odgovora i pomoć stanu bez pomeranja.
    @State private var visina: CGFloat = 800
    /// Jedna pomoć po partiji (vlasnikovo pravilo), iz dnevnog fonda za sve igre.
    @State private var pomocIskoriscena = false

    private static let najvecaVisinaSlike: CGFloat = 300
    private static let slikaPosleOdgovora: CGFloat = 90
    private let otkucaj = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()
    private var p: Prikaz { prikazi[redni] }
    private var zuri: Bool { ostalo <= 5 && !otkriveno }
    @State private var uvecana: URL?
    @Environment(\.accessibilityReduceMotion) private var manjeKretanja

    var body: some View {
        VStack(spacing: 14) {
            gornja
            ScrollViewReader { skrol in
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    kartica.animation(.spring(duration: 0.45, bounce: 0.2), value: redni)
                    if let nagovestaj, !otkriveno { Label(nagovestaj, systemImage: "lightbulb").font(.tekst(15, .semibold)).foregroundStyle(.white) }
                    if kviz.niz >= 2 && !otkriveno {
                        Label("\(kviz.niz) zaredom, čuvaj niz!", systemImage: "flame.fill").font(.tekst(15, .bold)).foregroundStyle(Color.zuta)
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 12)
            }
            .scrollBounceBehavior(.basedOnSize)
            // Posle odgovora tačan odgovor mora da se vidi (i kad je četvrti, ispod slike).
            .onChange(of: otkriveno) { _, da in
                guard da else { return }
                withAnimation(.easeInOut(duration: 0.3)) { skrol.scrollTo("odgovor-\(p.tacan)", anchor: .bottom) }
            }
            }
            // Pomoć je prikovana dole, da je duga slika ili dugo pitanje nikad ne gurnu van ekrana.
            // Posle odgovora na istom mestu stoji uska traka ishoda: kartica sa obojenim tačnim odgovorom ostaje cela vidljiva.
            if otkriveno { trakaIshoda.transition(.move(edge: .bottom).combined(with: .opacity)) } else { pomoci.padding(.horizontal, 16).padding(.bottom, 6) }
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { visina = $0 }
        .environment(\.colorScheme, .dark)
        .statusBarHidden()
        .background { NivoVremena(boja: stavka.bojaIgre, proslo: 1 - ostalo / ukupnoVreme).animation(.linear(duration: 0.1), value: ostalo) }
        .overlay {
            // Vreme teče i dok je dijalog otvoren: pauze nema ni u jednom kvizu (vlasnik 03.11, da se ne vara).
            if prekid {
                Dijalog(naslov: "Prekinuti kviz?", tekst: "Odgovori iz ovog kviza se ne čuvaju. Vreme za pitanje i dalje teče.",
                        potvrda: "Prekini", odustani: "Nastavi", opasno: true) { prekini() } zatvori: { prekid = false }
            }
        }
        .onReceive(otkucaj) { _ in
            guard !otkriveno, p.slika == nil || slikaSpremna else { return }
            ostalo = max(0, ostalo - 0.1)
            if ostalo == 0 { odgovori(nil) }
        }
        .sensoryFeedback(.warning, trigger: zuri) { _, novo in novo }
        .onChange(of: zuri) { _, z in if z { Zvuk.pusti(.tikanje, jacina: 0.25, ponavljaj: true) } else { Zvuk.stani(.tikanje) } }
        .onDisappear { Zvuk.stani(.tikanje) }
        .sensoryFeedback(trigger: otkriveno) { _, novo in novo ? (izabran == p.tacan ? .success : .error) : nil }
        .animation(.spring(duration: 0.35), value: otkriveno)
        .overlay { if let uvecana { UvecanaSlika(url: uvecana, preostalo: Int(ostalo.rounded(.up))) { self.uvecana = nil }.transition(.opacity) } }
        .animation(.easeOut(duration: 0.2), value: uvecana)
    }

    /// Uska traka: zatvaranje, napredak i poeni, da pitanje i slika dobiju što više mesta.
    private var gornja: some View {
        HStack(spacing: 14) {
            KrugDugme(ikonica: "xmark", opis: "Prekini kviz") { prekid = true }
            // Napredak je niz malih hrbata: rešeni su puni, a boja kaže da li su tačni.
            HStack(alignment: .bottom, spacing: 3) {
                ForEach(prikazi.indices, id: \.self) { i in
                    let zapis = i < kviz.zapisi.count ? kviz.zapisi[i] : nil
                    RoundedRectangle(cornerRadius: 1.5)
                        .fill(zapis.map { $0.tacno ? Color.white : Color.black.opacity(0.35) } ?? .white.opacity(i == redni ? 0.6 : 0.25))
                        .frame(maxWidth: 12).frame(height: i == redni ? 22 : [15, 18, 13, 17, 14][i % 5])
                }
            }
            .frame(height: 24, alignment: .bottom)
            .animation(.spring(duration: 0.3), value: kviz.zapisi.count)
            .accessibilityElement(children: .ignore).accessibilityLabel("Pitanje \(redni + 1) od \(prikazi.count)")
            Spacer()
            Label(kviz.poeni.formatted(.number.locale(.srpski)), systemImage: "star.fill").labelStyle(TesnaOznaka()).font(.tekst(18, .bold)).monospacedDigit()
                .foregroundStyle(.white).contentTransition(.numericText()).accessibilityLabel("\(kviz.poeni) \(Jezik.poena(kviz.poeni))")
        }
        .padding(.leading, 6).padding(.trailing, 18)
    }

    private var kartica: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                Oznaka(tekst: "Pitanje \(redni + 1), \((p.zanr ?? (stavka.kategorija == "Teme" ? stavka.naslov : stavka.kategorija)).lowercased())", boja: .white)
                    .padding(.top, 8)
                Spacer()
                PrijaviPitanjeDugme(prikaz: p)
                Text("\(Int(ostalo.rounded(.up)))").font(.naslov(48)).tracking(-2).monospacedDigit().lineLimit(1)
                    .foregroundStyle(zuri ? Color.zuta : .white)
                    .scaleEffect(zuri && !manjeKretanja ? 1 + 0.12 * ostalo.truncatingRemainder(dividingBy: 1) : 1)
                    .accessibilityLabel("\(Int(ostalo)) sekundi")
            }
            if let url = p.slika { slika(url) }
            // Vlasnik 03.11: pitanje i odgovori se pojavljuju zajedno sa slikom, ne sekund pre nje (sat ionako čeka sliku).
            Group {
            Text(p.tekst).font(.naslov(p.slika == nil ? (p.tekst.count > 90 ? 23 : 29) : 21)).tracking(-0.7).foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true).padding(.bottom, p.slika == nil ? 14 : 2)
            if !sklonjeni.isEmpty && !otkriveno {
                Label("Sklonjeno \(sklonjeni.count) netačna", systemImage: "circle.lefthalf.filled").font(.tekst(15, .bold)).foregroundStyle(.white)
            }
            ForEach(p.opcije.indices, id: \.self) { i in
                OdgovorDugme(slovo: ["A", "B", "C", "D"][i], tekst: p.opcije[i], stanje: stanje(i)) { odgovori(i) }
                    .disabled(otkriveno || sklonjeni.contains(i))
                    .opacity(sklonjeni.contains(i) && !otkriveno ? 0.25 : 1)
                    .padding(.trailing, -16)
                    .id("odgovor-\(i)")
            }
            }
            .opacity(p.slika == nil || slikaSpremna ? 1 : 0)
            .animation(.easeOut(duration: 0.2), value: slikaSpremna)
        }
        // Svako pitanje je nova karta: okrene se oko uspravne ose, a odgovori uleću redom (OdgovorDugme).
        .id(redni)
        .transition(.asymmetric(insertion: .modifier(active: Okret(ugao: manjeKretanja ? 0 : 75), identity: Okret(ugao: 0)), removal: .opacity))
    }

    private func slika(_ url: URL) -> some View {
        // Posle odgovora slika se smanji, da sva četiri odgovora i traka ishoda stanu bez skrolovanja.
        SlikaPitanja(url: url, najvisa: otkriveno ? Self.slikaPosleOdgovora : max(120, min(Self.najvecaVisinaSlike, visina * 0.26))) { slikaSpremna = true }
        .frame(maxWidth: .infinity, minHeight: otkriveno ? Self.slikaPosleOdgovora : 120)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(alignment: .bottomTrailing) {
            Image(systemName: "arrow.up.left.and.arrow.down.right").font(.system(size: 12, weight: .bold)).foregroundStyle(.white)
                .frame(width: 28, height: 28).background(Color.black.opacity(0.45), in: Circle()).padding(8).accessibilityHidden(true)
        }
        // Vlasnik 03.11: delo se uvećava prstima; vreme za pitanje i dalje teče (nema pauze).
        .onTapGesture { uvecana = url }
        .accessibilityLabel("Slika dela, dodirni za uvećanje")
        .accessibilityAddTraits(.isButton)
    }

    private var pomoci: some View {
        VStack(spacing: 8) {
            HStack(spacing: 10) {
                pomoc(.polaPola) {
                    let netacni = p.opcije.indices.filter { $0 != p.tacan && !sklonjeni.contains($0) }
                    sklonjeni.formUnion(netacni.shuffled().prefix(2))
                }
                pomoc(.nagovestaj) {
                    if let i = p.opcije.indices.filter({ $0 != p.tacan && !sklonjeni.contains($0) }).randomElement() {
                        sklonjeni.insert(i)
                        nagovestaj = "Sigurno nije „\(p.opcije[i])”. Ostalo je \(p.opcije.count - sklonjeni.count)."
                    }
                }
                pomoc(.vreme) { ostalo += 10; ukupnoVreme += 10 }
                pomoc(.preskok) { kviz.preskok(p); sledece() }
            }
            PomocNapomena(iskoriscenaUPartiji: pomocIskoriscena)
        }
        .padding(.horizontal, 6).padding(.top, 8)
    }

    private func pomoc(_ vrsta: Napredak.Pomoc, radnja: @escaping () -> Void) -> some View {
        PomocDugme(vrsta: vrsta.rawValue, ikonica: vrsta.ikonica, naziv: vrsta.naziv, iskoriscenaUPartiji: $pomocIskoriscena, radnja: radnja)
    }

    /// Ishod u jednom redu ispod kartice (ne preko nje): naslov, tačan odgovor i „Dalje”; tačan je obojen i u kartici.
    private var trakaIshoda: some View {
        let tacno = izabran == p.tacan
        let detalji = tacno
            ? ["+\(poslednji.ukupno) \(Jezik.poena(poslednji.ukupno))", kviz.niz >= 2 ? "\(kviz.niz) zaredom" : nil].compactMap { $0 }.joined(separator: ", ")
            : "Tačno: \(p.opcije[p.tacan])"
        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(tacno ? ["Bravo!", "Pogodak!", "Tako je!"][redni % 3] : isteklo ? "Isteklo vreme" : "Promašaj")
                    .font(.naslov(24)).tracking(-0.7).lineLimit(1)
                Text(detalji).font(.tekst(15, .semibold)).lineLimit(2).minimumScaleFactor(0.8)
                if let opis = p.opis { Text(opis).font(.tekst(13)).foregroundStyle(Color.sivaTekst).lineLimit(2) }
                if !mreza.povezan { Label("Nema veze, rezultat čuvamo", systemImage: "wifi.slash").font(.tekst(13, .semibold)) }
            }
            .foregroundStyle(Color.mastilo)
            .frame(maxWidth: .infinity, alignment: .leading)
            Button { sledece() } label: {
                Text(redni + 1 < prikazi.count ? "Dalje" : "Rezultat").font(.tekst(17, .bold)).foregroundStyle(Color.naMastilu)
                    .padding(.horizontal, 22).frame(height: 56).background(Color.mastilo, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
            }
            .accessibilityLabel(redni + 1 < prikazi.count ? "Sledeće pitanje" : "Vidi rezultat")
        }
        .padding(.horizontal, 18).padding(.vertical, 14)
        .background { UnevenRoundedRectangle(topLeadingRadius: 24, topTrailingRadius: 24, style: .continuous).fill(Color.white).ignoresSafeArea(edges: .bottom) }
        .environment(\.colorScheme, .light)
        .accessibilityElement(children: .contain)
    }

    private func stanje(_ i: Int) -> OdgovorDugme.Stanje {
        guard otkriveno else { return .obicno }
        if i == p.tacan { return .tacno }
        return i == izabran ? .netacno : .bledo
    }

    private func odgovori(_ i: Int?) {
        guard !otkriveno else { return }
        izabran = i
        isteklo = i == nil
        poslednji = kviz.odgovor(p, izabran: i, ostaloSekundi: ostalo, ms: Int(Date().timeIntervalSince(pocetakPitanja) * 1000))
        otkriveno = true
        Zvuk.stani(.tikanje)
        Zvuk.pusti(i == nil ? .isteklo : i == p.tacan ? .tacno : .netacno, jacina: 0.5)
    }

    private func sledece() {
        guard redni + 1 < prikazi.count else { gotovo(); return }
        redni += 1
        izabran = nil; otkriveno = false; isteklo = false; sklonjeni = []; nagovestaj = nil
        ostalo = Double(stavka.sekundi); ukupnoVreme = ostalo; pocetakPitanja = Date(); slikaSpremna = false
    }
}

// MARK: 08 Rezultati

struct KvizRezultatiView: View {
    @Environment(Sesija.self) private var sesija
    @Environment(Napredak.self) private var napredak
    let stavka: KvizStavka
    let kviz: KlasicniKviz
    let sekundi: Int
    let ishod: Napredak.Ishod?
    let prethodniNajbolji: Int?
    let pregled: () -> Void
    let ponovo: () -> Void
    let zatvori: () -> Void

    enum Cuvanje: Equatable { case cuva, sacuvano, lokalno, greska(String) }
    @State private var cuvanje: Cuvanje = .cuva
    @State private var bedz: Bedz?

    private var ukupno: Int { kviz.zapisi.count }
    private var savrseno: Bool { ukupno > 0 && kviz.tacnih == ukupno }
    private var slabo: Bool { Double(kviz.tacnih) / Double(max(1, ukupno)) < 0.4 }

    var body: some View {
        VStack(spacing: 0) {
            RezultatGlava(igra: stavka.naslov, boja: boja, veliko: "\(kviz.tacnih)", uz: "od \(ukupno)", tacno: kviz.zapisi.map(\.tacno), zatvori: zatvori) {
                PodeliRezultat(igra: stavka.naslov, naslov: savrseno ? "Savršeno!" : "Moj rezultat", veliko: "\(kviz.tacnih)/\(ukupno)",
                               detalji: ["\(kviz.poeni) \(Jezik.poena(kviz.poeni))", "\(Int(Double(kviz.tacnih) / Double(max(1, ukupno)) * 100))% tačno"],
                               ilustracija: stavka.ilustracija, boja: Color(hex: stavka.boja),
                               objava: (stavka.id == "dnevni" ? "dnevni" : stavka.id.hasPrefix("slikari") ? "slikari" : "tema", kviz.poeni))
                    .environment(\.colorScheme, .dark)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 4) {
                        Naslov(tekst: KnjigeRezultata.recenica(tacnih: kviz.tacnih, od: ukupno), velicina: 26)
                        if let naj = prethodniNajbolji {
                            Text(naj >= kviz.tacnih ? "Tvoj rekord je \(naj) od 10." : "Novi lični rekord za ovaj kviz.").font(.tekst(16)).foregroundStyle(Color.sivaTekst)
                        }
                    }
                    BrojeviURedu(stavke: [("+\(kviz.poeni.formatted(.number.locale(.srpski)))", "poena"), ("+\(ishod?.xp ?? 0)", "XP"),
                                          (String(format: "%d:%02d", sekundi / 60, sekundi % 60), "vreme")])
                    zaPamcenje
                    statusCuvanja
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 18).padding(.vertical, 20)
            }
            HStack(spacing: 10) {
                Button("Igraj ponovo", action: ponovo).buttonStyle(.primarno)
                Button(action: pregled) { Image(systemName: "list.bullet").font(.system(size: 20, weight: .bold)) }
                    .buttonStyle(.sekundarno).frame(width: 64).accessibilityLabel("Pregled odgovora")
            }
            .padding(.horizontal, 18).padding(.bottom, 12)
        }
        .background(Papir())
        .overlay { if savrseno { Konfete().ignoresSafeArea() } }
        .overlay { if let bedz { BedzOtkljucanView(bedz: bedz) { withAnimation { self.bedz = nil } } } }
        .task {
            if let prvi = ishod?.noviBedzevi.first { try? await Task.sleep(for: .milliseconds(600)); withAnimation { bedz = prvi } }
        }
        .task { await sacuvaj() }
        .onAppear { Zvuk.pusti(savrseno ? .pobeda : .kraj, jacina: savrseno ? 0.55 : 0.45) }
    }

    private var boja: Color { savrseno || !slabo ? Color(hex: 0x1B7A5A) : .bordo }

    /// Pale knjige: broj pitanja, pitanje i tačan odgovor.
    @ViewBuilder private var zaPamcenje: some View {
        let greske = kviz.zapisi.enumerated().filter { !$0.element.tacno }
        if !greske.isEmpty {
            VStack(alignment: .leading, spacing: 14) {
                Text("Za pamćenje").font(.tekst(16, .bold)).foregroundStyle(Color.sivaTekst)
                ForEach(greske, id: \.offset) { i, z in
                    HStack(alignment: .top, spacing: 13) {
                        Text("\(i + 1)").font(.naslov(17)).foregroundStyle(.white).frame(width: 36, height: 46)
                            .background(Color.bordo, in: RoundedRectangle(cornerRadius: 5))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(z.prikaz.tekst).font(.tekst(16, .semibold)).foregroundStyle(Color.mastilo)
                            Text(z.prikaz.opcije[z.prikaz.tacan] + (z.izabran.map { ", ne \(z.prikaz.opcije[$0])" } ?? "")).font(.tekst(15)).foregroundStyle(Color.sivaTekst)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    @ViewBuilder private var statusCuvanja: some View {
        switch cuvanje {
        case .cuva:
            Label("Čuvam rezultat…", systemImage: "arrow.triangle.2.circlepath").font(.tekst(13, .semibold)).foregroundStyle(Color.sivaTekst)
        case .sacuvano:
            Label("Sačuvano na nalogu", systemImage: "checkmark.icloud").font(.tekst(13, .semibold)).foregroundStyle(Color.teal)
        case .lokalno:
            Label("Sačuvano na ovom telefonu. Prijavi se u Profilu da ide i na nalog.", systemImage: "iphone").font(.tekst(13, .semibold))
                .foregroundStyle(Color.sivaTekst)
        case .greska(let poruka):
            VStack(spacing: 8) {
                Label("Rezultat nije sačuvan na nalogu: \(poruka)", systemImage: "exclamationmark.icloud").font(.tekst(13, .semibold)).foregroundStyle(Color.crvena)
                    .multilineTextAlignment(.center)
                Button("Pokušaj ponovo") { Task { await sacuvaj() } }.font(.tekst(14, .bold)).foregroundStyle(Color.mastilo)
            }
        }
    }

    /// Upis u quiz_results (RLS: samo svoj red). Bez naloga ostaje na telefonu.
    private func sacuvaj() async {
        guard let quizId = stavka.quizId, let id = sesija.korisnikId, let token = try? await sesija.vazeciToken() else { cuvanje = .lokalno; return }
        cuvanje = .cuva
        do {
            try await Supabase.deljeni.upisi("quiz_results", [
                "user_id": id, "quiz_id": quizId, "score": kviz.tacnih, "total": ukupno, "time_taken": sekundi, "score_points": kviz.poeni,
            ], token: token)
            cuvanje = .sacuvano
        } catch {
            cuvanje = .greska(error.localizedDescription)
        }
    }
}

/// Konfete za savršen rezultat i otključan bedž.
struct Konfete: View {
    @State private var pada = false
    private let boje: [Color] = [.roze, .zuta, .nebo, .teal, .ljubicasta, .narandzasta]
    var body: some View {
        GeometryReader { g in
            ForEach(0..<26, id: \.self) { i in
                RoundedRectangle(cornerRadius: 2).fill(boje[i % boje.count]).frame(width: 7, height: 14)
                    .rotationEffect(.degrees(Double(i * 37)))
                    .position(x: CGFloat((i * 53) % Int(max(1, g.size.width))), y: pada ? g.size.height + 40 : -20 - CGFloat(i * 9))
                    .animation(.easeIn(duration: 1.8 + Double(i % 5) * 0.2).delay(Double(i % 7) * 0.08), value: pada)
            }
        }
        .clipped()
        .allowsHitTesting(false)
        .onAppear { pada = true }
        .accessibilityHidden(true)
    }
}

// MARK: 09 Pregled odgovora

struct KvizPregledView: View {
    let kviz: KlasicniKviz
    let nazad: () -> Void
    enum Filter: Hashable { case sve, tacno, netacno }
    @State private var filter: Filter = .sve
    @State private var otvoren: UUID?

    private var lista: [KlasicniKviz.Zapis] {
        switch filter {
        case .sve: kviz.zapisi
        case .tacno: kviz.zapisi.filter(\.tacno)
        case .netacno: kviz.zapisi.filter { !$0.tacno }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            KrugDugme(ikonica: "chevron.left", opis: "Nazad", radnja: nazad)
            Naslov(tekst: "Pregled", velicina: 36)
            Text("\(kviz.tacnih) od \(kviz.zapisi.count) tačno, tapni pitanje za detalje").font(.tekst(14)).foregroundStyle(Color.sivaTekst)
            PodvuceniIzbor(izbor: $filter, opcije: [(.sve, "Sve"), (.tacno, "Tačno"),
                                                    (.netacno, "Netačno")])
            ScrollView {
                VStack(spacing: 10) {
                    if lista.isEmpty {
                        StanjeEkrana(maskota: .bloop, naslov: filter == .netacno ? "Bez ijedne greške!" : "Nijedan tačan",
                                     tekst: filter == .netacno ? "Sve je tačno. Ovaj spisak je prazan s razlogom." : "Sledeći put će biti bolje.")
                    }
                    ForEach(lista) { z in red(z) }
                }
                .padding(.vertical, 6)
            }
        }
        .padding(.horizontal, 16)
        .background(Papir())
    }

    private func red(_ z: KlasicniKviz.Zapis) -> some View {
        let broj = (kviz.zapisi.firstIndex { $0.id == z.id } ?? 0) + 1
        let otvoreno = otvoren == z.id || !z.tacno
        return Button { withAnimation { otvoren = otvoren == z.id ? nil : z.id } } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Oznaka(tekst: "Pitanje \(broj)")
                    Spacer()
                    Label(z.tacno ? "Tačno" : z.preskoceno ? "Preskočeno" : "Netačno", systemImage: z.tacno ? "checkmark.circle" : "xmark.circle")
                        .font(.tekst(12, .bold)).foregroundStyle(z.tacno ? Color.teal : Color.crvena)
                }
                Text(z.prikaz.tekst).font(.tekst(16, .bold)).foregroundStyle(Color.mastilo).multilineTextAlignment(.leading)
                if let i = z.izabran {
                    (Text("Tvoj odgovor: ").foregroundStyle(Color.sivaTekst) + Text(z.prikaz.opcije[i]).foregroundStyle(z.tacno ? Color.teal : Color.crvena))
                        .font(.tekst(14, .semibold))
                } else {
                    Text(z.preskoceno ? "Preskočeno" : "Bez odgovora, vreme je isteklo").font(.tekst(14, .semibold)).foregroundStyle(Color.sivaTekst)
                }
                if otvoreno && !z.tacno {
                    Label("Tačan odgovor: \(z.prikaz.opcije[z.prikaz.tacan])", systemImage: "checkmark.circle").font(.tekst(14, .bold))
                        .foregroundStyle(Color.teal).padding(10).frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.tealSvetla, in: RoundedRectangle(cornerRadius: 12))
                }
                if otvoreno && z.tacno {
                    Text("Odgovoreno za \(String(format: "%.1f", locale: .srpski, Double(z.ms) / 1000)) s, +\(z.poeni) \(Jezik.poena(z.poeni))").font(.tekst(13)).foregroundStyle(Color.sivaTekst)
                }
            }
            .padding(14).frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.kartica, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(otvoreno ? Color.mastilo : .clear, lineWidth: 2))
        }
        .buttonStyle(.plain)
    }
}

/// Okret karte pitanja (ugao 0 = mirna); ivica karte se ne vidi ni na pola okreta.
struct Okret: ViewModifier {
    let ugao: Double
    func body(content: Content) -> some View {
        content.rotation3DEffect(.degrees(ugao), axis: (x: 0, y: 1, z: 0), perspective: 0.6).opacity(ugao > 60 ? 0 : 1)
    }
}

/// Delo preko celog ekrana: štipanje uvećava (do 5×), prevlačenje pomera, dupli dodir vraća. Sat se vidi gore.
private struct UvecanaSlika: View {
    let url: URL
    let preostalo: Int
    let zatvori: () -> Void
    @State private var razmera: CGFloat = 1
    @State private var pomak: CGSize = .zero
    @GestureState private var stipanje: CGFloat = 1
    @GestureState private var vucenje: CGSize = .zero
    private static let najvise: CGFloat = 5

    var body: some View {
        ZStack(alignment: .top) {
            Color.black.ignoresSafeArea()
            if let s = SlikeUnapred.deljene.gotova(url) {
                Image(uiImage: s).resizable().scaledToFit()
                    .scaleEffect(razmera * stipanje)
                    .offset(x: pomak.width + vucenje.width, y: pomak.height + vucenje.height)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .gesture(SimultaneousGesture(
                        MagnifyGesture().updating($stipanje) { v, st, _ in st = v.magnification }
                            .onEnded { v in razmera = min(Self.najvise, max(1, razmera * v.magnification)); if razmera == 1 { pomak = .zero } },
                        DragGesture().updating($vucenje) { v, st, _ in if razmera > 1 { st = v.translation } }
                            .onEnded { v in if razmera > 1 { pomak.width += v.translation.width; pomak.height += v.translation.height } }))
                    .onTapGesture(count: 2) { withAnimation(.spring(duration: 0.3)) { razmera = razmera > 1 ? 1 : 2.5; pomak = .zero } }
                    .accessibilityLabel("Uvećana slika dela")
            }
            HStack {
                KrugDugme(ikonica: "xmark", opis: "Zatvori uvećanje", radnja: zatvori)
                Spacer()
                Label("0:\(String(format: "%02d", preostalo))", systemImage: "timer").font(.tekst(14, .bold)).monospacedDigit()
                    .foregroundStyle(.white).padding(.horizontal, 12).padding(.vertical, 7)
                    .background(preostalo <= 5 ? Color.crvena : Color.black.opacity(0.6), in: RoundedRectangle(cornerRadius: 10))
            }
            .padding(16)
        }
    }
}
