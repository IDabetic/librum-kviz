import SwiftUI

/// Niz pitanja Karijere: runda (10) ili duel za firmu (30, tri teme). Pomoći su igračeve 4 izabrane
/// (KarijeraPomoc, svaka jednom po rundi) i asistenti firme (server, samo u njihovoj temi). Jedna pomoć po pitanju.
struct KarijeraPitanjaView: View {
    let pitanja: [Karijera.Pitanje]
    /// Firma čiji botovi pomažu (runda); u duelu ide izazov.
    var firmaId: String? = nil
    var izazovId: String? = nil
    /// Šef komentariše kad igrač radi kod drugog; nivo podešava vlasnik firme (Mirni režim ga stišava).
    var sef = false
    var sefNivo = Sef.Nivo()
    var pomoci: [String] = Karijera.mojePomoci
    var botovi: [Karijera.Bot] = []
    /// Zgrada firme: vidi se posle odgovora kad nema šefa.
    var pozadina = "Karijera_Korporacija_1"
    /// Mesto za vreme na nebu (id firme): isto nebo kao na kartici firme tog dana.
    var mesto = "korporacija"
    var naslov = ""
    /// Vlasnik u svojoj firmi bira muziku runde.
    var muzika: (() -> Void)? = nil
    var zatvori: () -> Void = {}
    let gotovo: ([[String: Any]]) -> Void

    /// Pitanje je na ekranu; false dok traje prizor posle odgovora.
    @State private var kartica = true
    @State private var i = 0
    @State private var prikazi: [Prikaz] = []
    @State private var odgovori: [[String: Any]] = []
    @State private var ishodi: [Bool] = []
    @State private var eliminisani: Set<Int> = []
    @State private var savet: String?
    @State private var iskoriscene: [String: Int] = [:]
    @State private var pomocNaPitanju: String?
    @State private var sefPoruka: (Sef.Povod, String)?
    @State private var cekaBota = false
    /// Pomoći „Produžen rok”, „Pauza za kafu”: dodatne sekunde i zaustavljen sat za tekuće pitanje.
    @State private var dodatnoVreme = 0
    @State private var satStoji = false
    /// Ometanja (§14): pitanja runde koja ih dobijaju, tekuće ometanje i tresenje kartice za haos.
    @State private var raspored: Set<Int> = []
    @State private var ometanje: Sef.Ometanje?
    @State private var tresi = false
    /// Pitanje (indeks u nizu) na kom dolazi jedino veliko ometanje runde (zadatak ili haos), ako ga ima.
    @State private var velikoNa: Int?
    /// Igrač je izabrao odgovor (kartica još otkriva tačan): ometanje tada više ne sme da iskoči.
    @State private var izabranoNa: Int?

    var body: some View {
        ZStack {
            if i < prikazi.count, kartica {
                igra.transition(.move(edge: .leading))
            } else if i < prikazi.count {
                PosleOdgovora(tacno: ishodi.last ?? false, odgovor: prikazi[i].opcije[prikazi[i].tacan], sprat: i % 10 + 1,
                              sef: sefPoruka.map { (Sef.slika($0.0, lik: sefNivo.lik, smeh: Sef.jeSmeh($0.1)), $0.1, Sef.lik(sefNivo.lik).zensko) },
                              zgrada: pozadina, mesto: mesto)
                    .id(i)
                    .contentShape(Rectangle())
                    .onTapGesture { sledece() }
                    .transition(.move(edge: .bottom))
            }
        }
        .animation(.spring(duration: 0.35), value: savet)
        .animation(.spring(duration: 0.45), value: kartica)
        .animation(.spring(duration: 0.35), value: sefPoruka?.1)
        .animation(.spring(duration: 0.3), value: ometanje)
        .onAppear { if prikazi.isEmpty { prikazi = pitanja.map(\.zaPrikaz); prviUtisak(); zakaziOmetanje() } }
    }

    private var igra: some View {
        let p = pitanja[i]
        return VStack(spacing: 0) {
            HStack {
                KrugDugme(ikonica: "xmark", opis: "Prekini", radnja: zatvori)
                Spacer()
                Text(p.runda.map { "Runda \($0)" } ?? naslov).font(.tekst(17, .semibold)).lineLimit(1)
                Spacer()
                if let muzika { KrugDugme(ikonica: "music.note", opis: "Muzika", radnja: muzika) } else { Color.clear.frame(width: 44, height: 44) }
            }
            .padding(.horizontal, 8)
            ScrollView {
                PitanjeKartica(oznaka: (p.tema ?? "").prefix(1).uppercased() + (p.tema ?? "").dropFirst(),
                               prikaz: prikazi[i], sekundi: sekundi, eliminisani: eliminisani, stoji: satStoji, boja: .plava,
                               spratovi: Spratovi(ishodi: Array(ishodi.suffix(i % 10))),
                               izabrano: { izabranoNa = i; ometanje = nil; tresi = false }) { izabran, ms in
                    odgovori(izabran, ms)
                }
                .blur(radius: ometanje?.vrsta == .haos && ometanje?.trese == false ? 7 : 0)
                .offset(x: tresi ? 9 : 0)
                .padding(16)
            }
            .scrollBounceBehavior(.basedOnSize).scrollIndicators(.hidden)
            if let savet {
                Label(savet, systemImage: "lightbulb.fill").font(.tekst(16, .bold)).foregroundStyle(Color.tinta)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(14)
                    .background(Color.zuta, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .padding(.horizontal, 16)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            pomociTraka.padding(.horizontal, 16).padding(.vertical, 8)
        }
        .foregroundStyle(.white)
        .id(i)
        .overlay(alignment: ometanje?.vrsta == .zadatak ? .center : .bottom) { if let ometanje { OmetanjeView(ometanje: ometanje, lik: sefNivo.lik) { self.ometanje = nil } } }
        .ekranPitanja(bezTrake: true, osnova: .plava)
    }

    private var sekundi: Int { Pravila.sekundiPoPitanju + (talenti.contains("brz_um") ? 5 : 0) + dodatnoVreme }

    /// Najviše jedno ometanje po pitanju, nikad u poslednjih 5 s; sat se ne zaustavlja.
    private func zakaziOmetanje() {
        guard sef, sefNivo.ometanja > 0, i < pitanja.count else { return }
        if i % 10 == 0 {
            raspored = Sef.rasporedOmetanja(nivo: sefNivo.ometanja).reduce(into: []) { $0.insert(i + $1) }
            velikoNa = Sef.velikoPitanje(nivo: sefNivo.ometanja, raspored: raspored)
        }
        #if DEBUG
        // -ometanjeSvako: svako pitanje, vrste redom (upad, zadatak, haos) za proveru izgleda.
        let proba = CommandLine.arguments.contains("-ometanjeSvako")
        if proba { raspored.insert(i) }
        #else
        let proba = false
        #endif
        guard raspored.contains(i) else { return }
        let pitanjeSada = i, kraj = proba ? 2.5 : Double(sekundi) - 7
        Task {
            try? await Task.sleep(for: .seconds(Double.random(in: 2...max(2.5, kraj))))
            guard pitanjeSada == i, kartica, odgovori.count == i, izabranoNa != i else { return }
            let o = proba ? Sef.ometanja.filter { $0.vrsta == [.upad, .zadatak, .haos][pitanjeSada % 3] }.randomElement()! : Sef.ometanje(nivo: sefNivo.ometanja, veliko: velikoNa == pitanjeSada)
            ometanje = o
            Zvuk.pusti(.poruka)
            switch o.vrsta {
            case .upad:
                try? await Task.sleep(for: .seconds(1.5))
                if ometanje == o { ometanje = nil }
            case .haos:
                if o.trese { withAnimation(.linear(duration: 0.07).repeatCount(24, autoreverses: true)) { tresi = true } }
                try? await Task.sleep(for: .seconds(1.8))
                tresi = false
                if ometanje == o { ometanje = nil }
            case .zadatak: break // čeka dugme „Odmah, šefe”
            }
        }
    }

    private var pomociTraka: some View {
        HStack(spacing: 10) {
            ForEach(pomoci.compactMap(KarijeraPomoc.po)) { p in
                // Talenat „Dobar kolega”: prva izabrana pomoć može dvaput u rundi.
                let limit = p.id == pomoci.first && talenti.contains("kolega_plus") ? 2 : 1
                dugme(p.id, ikonica: p.ikonica, naziv: "\(p.naziv): \(p.opis)", moze: (iskoriscene[p.id] ?? 0) < limit) { pomoc(p) }
            }
            if !botovi.isEmpty {
                let bot = botZaPitanje
                Button { pomocBota() } label: {
                    Image(bot.map { $0.slika } ?? "Karijera_Asistent_1").resizable().scaledToFill().frame(width: 48, height: 48, alignment: .top)
                        .background(Color.zuta).clipShape(Circle())
                        .frame(maxWidth: .infinity).frame(height: 54)
                }
                .buttonStyle(BezPrigusenja())
                .disabled(pomocNaPitanju != nil || cekaBota || bot == nil)
                .opacity(pomocNaPitanju == nil && bot != nil ? 1 : 0.35)
                .accessibilityLabel(bot.map { "Pitaj asistenta \($0.ime), tema \($0.tema)" } ?? "Nijedan asistent ne zna ovu temu")
            }
        }
    }

    /// Bot čija je tema ista kao tema pitanja (server proverava i ostale oznake pitanja).
    private var botZaPitanje: Karijera.Bot? {
        guard i < pitanja.count else { return nil }
        return botovi.first { $0.tema == pitanja[i].tema && $0.pomoci_ostalo > 0 } ?? (izazovId == nil ? nil : botovi.first { $0.tema == pitanja[i].tema })
    }

    private func dugme(_ vrsta: String, ikonica: String, naziv: String, moze: Bool, radnja: @escaping () -> Void) -> some View {
        let aktivno = moze && pomocNaPitanju == nil
        return Button(action: radnja) {
            Image(systemName: ikonica).font(.system(size: 24, weight: .semibold)).foregroundStyle(.white)
                .frame(maxWidth: .infinity).frame(height: 54).contentShape(Rectangle())
        }
        .buttonStyle(BezPrigusenja())
        .disabled(!aktivno)
        .opacity(aktivno ? 1 : 0.35)
        .accessibilityLabel(naziv)
    }

    /// Talenti koje primenjuje aplikacija (ostale računa server).
    private var talenti: Set<String> { Karijera.mojiTalenti }

    /// Talenat „Prvi utisak”: prvo pitanje svake runde od 10 dobija besplatno pola-pola (ne računa se kao pomoć).
    private func prviUtisak() {
        guard talenti.contains("prvi_utisak"), i % 10 == 0, i < prikazi.count else { return }
        eliminisani = Set((0..<4).filter { $0 != prikazi[i].tacan }.shuffled().prefix(2))
        savet = "Prvi utisak: dva odgovora su sklonjena."
    }

    /// Izvodi efekte pomoći (Pomoci.swift). Talenti: Istraživač +10% tačnosti saveta, Intuicija bez čekanja.
    private func pomoc(_ pomoc: KarijeraPomoc) {
        guard i < prikazi.count, pomocNaPitanju == nil else { return }
        let p = prikazi[i], pitanjeSada = i
        iskoriscene[pomoc.id, default: 0] += 1
        pomocNaPitanju = pomoc.id
        let bonus = talenti.contains("istrazivac") ? 0.1 : 0
        func posle(_ s: Double, _ radnja: @escaping () -> Void) {
            let cekaj = talenti.contains("intuicija") ? 0 : s
            if cekaj == 0 { radnja(); return }
            Task { try? await Task.sleep(for: .seconds(cekaj)); if pitanjeSada == i { withAnimation { radnja() } } }
        }
        var poruke: [String] = []
        for e in pomoc.efekti {
            switch e {
            case .ukloni(let n, let k):
                let netacni = (0..<4).filter { $0 != p.tacan && !eliminisani.contains($0) }.shuffled().prefix(n)
                if k > 0 { poruke.append("Za \(Int(k)) s nestaje \(n == 1 ? "jedan netačan" : "\(n) netačna").") }
                posle(k) { eliminisani.formUnion(netacni) }
            case .vreme(let s): dodatnoVreme += s; poruke.append("+\(s) s")
            case .satStoji: satStoji = true; poruke.append("Sat stoji.")
            case .otkrij: eliminisani = Set((0..<4).filter { $0 != p.tacan }); poruke.append("Insajder: tačan je \(["A", "B", "C", "D"][p.tacan]).")
            case .savet(let v, let k):
                let pogodak = Double.random(in: 0..<1) < min(0.98, v + bonus) ? p.tacan : (0..<4).filter { $0 != p.tacan }.randomElement()!
                if k > 0 && !talenti.contains("intuicija") { poruke.append("\(pomoc.naziv): stiže za \(Int(k)) s…") }
                posle(k) { savet = "\(pomoc.naziv): \(["A", "B", "C", "D"][pogodak])." }
            case .anketa(let v):
                let glavni = Double.random(in: 0..<1) < min(0.98, v + bonus) ? p.tacan : (0..<4).filter { $0 != p.tacan }.randomElement()!
                var glasovi = (0..<4).map { $0 == glavni ? Int.random(in: 45...65) : Int.random(in: 3...20) }
                let zbir = glasovi.reduce(0, +); glasovi = glasovi.map { $0 * 100 / zbir }
                poruke.append((0..<4).map { "\(["A", "B", "C", "D"][$0]) \(glasovi[$0])%" }.joined(separator: ", "))
            case .prvoSlovo:
                // Prvo pravo slovo (preskače navodnike i zagrade); „Prvo slovo: H”, a u Brainstormingu „prvo slovo je H.”
                let slovo = p.opcije[p.tacan].first { $0.isLetter || $0.isNumber }.map { String($0).uppercased() } ?? "?"
                poruke.append(pomoc.naziv == "Prvo slovo" ? slovo : "prvo slovo je \(slovo).")
            }
        }
        if !poruke.isEmpty { savet = "\(pomoc.naziv): " + poruke.joined(separator: " ") }
    }

    private func pomocBota() {
        guard i < pitanja.count, pomocNaPitanju == nil else { return }
        let q = pitanja[i], p = prikazi[i], pitanjeSada = i
        cekaBota = true
        Task {
            defer { cekaBota = false }
            do {
                let o = try await Karijera.pomocBota(firma: firmaId, pitanje: q.id, izazov: izazovId)
                guard pitanjeSada == i else { return }
                let izPrikaza = q.options.indices.contains(o.izbor) ? p.opcije.firstIndex(of: q.options[o.izbor]) : nil
                pomocNaPitanju = "bot"
                savet = "\(o.bot) (\(o.tema)): \(izPrikaza.map { ["A", "B", "C", "D"][$0] } ?? "?"), sigurnost \(o.sigurnost)%."
            } catch {
                savet = error.localizedDescription
            }
        }
    }

    private func odgovori(_ izabran: Int?, _ ms: Int) {
        let q = pitanja[i], p = prikazi[i]
        var o: [String: Any] = ["id": q.id, "izbor": q.izvorni(izabran, prikaz: p), "ms": ms]
        if let pomocNaPitanju { o["pomoc"] = pomocNaPitanju }
        odgovori.append(o)
        ishodi.append(izabran == p.tacan)
        // Pitanje ode, vidi se šef ili zgrada, pa dolazi sledeće.
        kartica = false
        ometanje = nil
        tresi = false
        let povod: Sef.Povod = izabran == nil ? .isteklo : izabran == p.tacan ? .tacno : .netacno
        let jacina = sefNivo.jacina(povod)
        if sef, jacina > 0 {
            sefPoruka = (povod, Sef.recenica(povod, jacina: jacina, smeh: sefNivo.smeh, zensko: Karijera.mojPol == "z", sefZensko: Sef.lik(sefNivo.lik).zensko))
        }
        let pitanjeSada = i
        Task { try? await Task.sleep(for: .seconds(sefPoruka != nil ? 2.7 : 1.3)); if pitanjeSada == i { sledece() } }
    }

    private func sledece() {
        guard odgovori.count == i + 1 else { return }
        sefPoruka = nil
        savet = nil
        eliminisani = []
        pomocNaPitanju = nil
        dodatnoVreme = 0
        satStoji = false
        if i + 1 >= pitanja.count { gotovo(odgovori) } else { i += 1; kartica = true; prviUtisak(); zakaziOmetanje() }
    }
}

/// Jedna runda u firmi: 10 pitanja, pa obračun sa servera.
struct KarijeraRundaView: View {
    let firma: Karijera.Firma
    var botovi: [Karijera.Bot] = []
    var probni = false
    let zavrseno: () -> Void

    @Environment(\.dismiss) private var nazad
    enum Faza { case ucitava, greska(String), igra([Karijera.Pitanje]), salje, ishod(Karijera.IshodRunde) }
    @State private var faza: Faza = .ucitava
    /// Koliko je rundi probnog rada već odigrano (za napetiju muziku u poslednjoj).
    @State private var probniRunda = 0
    var pocetnaProbnaRunda = 0
    /// Odbrojavanje pre runde (vlasnik 05.11): 4 s sa zanimljivošću, pitanja se učitavaju u međuvremenu.
    @State private var priprema = 0
    @State private var zanimljivost: Zanimljivosti.Stavka?
    @State private var trac = 0
    /// Potvrda izlaska usred runde (vlasnik 05.11: napuštena runda = 0 tačnih).
    @State private var izlaz = false
    @State private var muzikaList = false
    @State private var izabranaMuzika = KarijeraMuzika.izabrana

    private var naslov: String { probni ? "Runda \(probniRunda + 1)" : firma.ime }

    var body: some View {
        Group {
            switch faza {
            case .ucitava:
                PripremaRunde(broj: max(priprema, 1), stavka: zanimljivost, trac: trac) { nazad() }
            case .salje:
                VStack(spacing: 12) {
                    ProgressView().controlSize(.large).tint(.white)
                    Text("Stiže obračun").font(.naslov(28)).foregroundStyle(.white)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity).background { Color.plava.ignoresSafeArea() }.statusBarHidden()
            case .greska(let poruka):
                VStack { HStack { KrugDugme(ikonica: "xmark", opis: "Zatvori") { nazad() }; Spacer() }; Spacer()
                    StanjeEkrana(maskota: .lumi, naslov: "Runda nije krenula", tekst: poruka, dugme: "Pokušaj ponovo") { Task { await ucitaj() } }
                    Spacer() }
                .padding(16)
            case .igra(let pitanja):
                KarijeraPitanjaView(pitanja: pitanja, firmaId: firma.id, sef: firma.vlasnik != Sesija.trenutna?.korisnikId,
                                    sefNivo: firma.sefNivo.mirno(Karijera.mirni), botovi: botovi, pozadina: firma.slika, mesto: firma.korporacija ? "korporacija" : firma.id,
                                    naslov: naslov, muzika: mojaFirma ? { muzikaList = true } : nil, zatvori: { izlaz = true }) { odg in
                    Task { await posalji(odg) }
                }
            case .ishod(let o):
                IshodRundeView(ishod: o, firma: firma) { zavrseno(); Task { await ucitaj() } } kuci: { zavrseno(); nazad() }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Papir())
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .task { probniRunda = pocetnaProbnaRunda; await ucitaj() }
        .overlay {
            if izlaz, case .igra(let pitanja) = faza {
                Dijalog(naslov: "Napustiti rundu?", tekst: "Ako izađeš sada, runda se računa kao 0 tačnih od 10, a plaćena runda se troši.",
                        potvrda: "Izađi", odustani: "Nastavi", opasno: true,
                        potvrdi: { izlaz = false; Task { await predaj(pitanja); zavrseno(); nazad() } }, zatvori: { izlaz = false })
            }
        }
        .overlay {
            if muzikaList {
                DonjiList(zatvori: { muzikaList = false }) {
                    VStack(alignment: .leading, spacing: 8) {
                        Naslov(tekst: "Muzika u firmi", velicina: 26)
                        VStack(spacing: 0) {
                            ForEach(KarijeraMuzika.izbor, id: \.kljuc) { m in
                                Button {
                                    KarijeraMuzika.izabrana = m.kljuc; izabranaMuzika = m.kljuc
                                    if let v = KarijeraMuzika.mojaFirmaIzbor(firma.id) { KarijeraMuzika.pusti(v) } else { KarijeraMuzika.stani() }
                                } label: {
                                    HStack(spacing: 12) {
                                        Image(systemName: izabranaMuzika == m.kljuc ? "checkmark.circle.fill" : "circle")
                                            .foregroundStyle(izabranaMuzika == m.kljuc ? Color.teal : Color.kremTamnija)
                                        Text(m.naziv).font(.tekst(16, .semibold)).foregroundStyle(Color.mastilo)
                                        Spacer()
                                    }
                                    .padding(.vertical, 12).contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityAddTraits(izabranaMuzika == m.kljuc ? .isSelected : [])
                            }
                        }
                    }
                }
            }
        }
        .onDisappear { KarijeraMuzika.stani() }
    }

    private var mojaFirma: Bool { !firma.korporacija && firma.vlasnik == Sesija.trenutna?.korisnikId }

    private func ucitaj() async {
        faza = .ucitava
        zanimljivost = Zanimljivosti.sve.randomElement(); trac = Int.random(in: 0..<120)
        async let stigla = Karijera.pitanjaRunde(firma.id)
        for s in stride(from: PripremaRunde.sekundi, to: 0, by: -1) {
            priprema = s
            try? await Task.sleep(for: .seconds(1))
        }
        do {
            let p = try await stigla
            guard p.count == 10 else { faza = .greska("Stiglo je \(p.count) od 10 pitanja. Pokušaj ponovo."); return }
            faza = .igra(p)
            if let m = muzikaRunde { KarijeraMuzika.pusti(m) } else { KarijeraMuzika.stani() }
        } catch { faza = .greska(error.localizedDescription) }
    }

    /// Korporacija: džez klavir (poslednja runda probnog rada napetija); svoja firma: lounge; tuđa: valcer.
    private var muzikaRunde: Zvuk.Vrsta? {
        if firma.korporacija { return probni && probniRunda == 9 ? .karijeraProbniKraj : .karijeraKorporacija }
        return mojaFirma ? KarijeraMuzika.mojaFirmaIzbor(firma.id) : .karijeraPosao
    }

    /// Napuštena runda: šalje se kao 10 netačnih odgovora (0 tačnih), da izlazak ne bude način da se izbegne loša runda.
    private func predaj(_ pitanja: [Karijera.Pitanje]) async {
        KarijeraMuzika.stani()
        let odg: [[String: Any]] = pitanja.map { ["id": $0.id, "izbor": -1, "ms": Pravila.sekundiPoPitanju * 1000] }
        _ = try? await Karijera.zavrsiRundu(firma.id, odgovori: odg)
    }

    private func posalji(_ odg: [[String: Any]]) async {
        faza = .salje
        KarijeraMuzika.stani()
        do {
            let o = try await Karijera.zavrsiRundu(firma.id, odgovori: odg)
            probniRunda = o.probni?.runde ?? probniRunda
            faza = .ishod(o)
            // Pohvala zvukom: položen probni > rekord > dobra runda; plata zvoni kasom.
            if let p = o.probni, let i = p.ishod, i >= 0 { Zvuk.pusti(.karijeraUnapredjenje) }
            else if o.rekord { Zvuk.pusti(.karijeraRekord) }
            else if o.tacnih >= 7 { Zvuk.pusti(.karijeraUspeh, jacina: 0.45) }
            if o.plata > 0 { Task { try? await Task.sleep(for: .seconds(1.2)); Zvuk.pusti(.karijeraKasa, jacina: 0.5) } }
        }
        catch { faza = .greska(error.localizedDescription) }
    }
}

struct IshodRundeView: View {
    let ishod: Karijera.IshodRunde
    let firma: Karijera.Firma
    /// Odmah nova runda u istoj firmi.
    let dalje: () -> Void
    /// Izlaz iz igre, nazad na Karijeru.
    let kuci: () -> Void

    /// Posle 10. runde probnog rada (ili kad je probni gotov) sledeće runde u probnom nema.
    private var imaSledecu: Bool {
        if let p = ishod.probni { return p.ishod == nil && (p.danas ?? 0) < Karijera.probniDnevno }
        return true
    }

    private var boja: Color { ishod.tacnih >= 5 ? Color(hex: 0x1B7A5A) : .bordo }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                KrugDugme(ikonica: "xmark", opis: "Nazad na posao", radnja: kuci)
                Spacer()
                Text("Kraj radnog dana").font(.tekst(17, .semibold))
                Spacer()
                // Podeli ili objavi u Igračima (vlasnik 05.11), isto kao ostale igre.
                PodeliRezultat(igra: "Karijerista", naslov: firma.ime, veliko: "\(ishod.tacnih)/10",
                               detalji: ["\(ishod.poeni) \(Jezik.poena(ishod.poeni))", "+\(ishod.ugled) ugleda"], ilustracija: firma.slika, boja: .nebo,
                               objava: (igra: "karijera", poeni: ishod.poeni))
            }
            .padding(.horizontal, 8)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(ishod.plata > 0 ? "Legla je plata." : "Danas za ugled.").font(.naslov(42)).tracking(-1.6)
                    listic
                    if let p = ishod.probni { probni(p) }
                    if !imaSledecu && ishod.probni?.ishod == nil {
                        Text("Za danas je to \(Karijera.probniDnevno) rundi probnog rada. Nastavi sutra.").font(.tekst(16, .semibold))
                    }
                }
                .padding(.horizontal, 18).padding(.bottom, 16)
            }
            .scrollIndicators(.hidden).scrollBounceBehavior(.basedOnSize)
            Button(imaSledecu ? "Sledeća runda" : "Nazad na posao") { imaSledecu ? dalje() : kuci() }
                .buttonStyle(BeloDugme()).padding(.horizontal, 18).padding(.vertical, 8)
        }
        .foregroundStyle(.white)
        .environment(\.colorScheme, .dark)
        .background { boja.ignoresSafeArea() }
        .statusBarHidden()
    }

    /// Platni listić umesto tabele sa poenima.
    private var listic: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Platni listić").font(.naslov(21))
                    Text("\(firma.ime), \(Date.now.formatted(.dateTime.day().month(.wide).locale(.srpski)))").font(.tekst(14)).foregroundStyle(Color(hex: 0x5F5F65))
                }
                Spacer()
                Image(firma.slika).resizable().scaledToFit().frame(height: 74).accessibilityHidden(true)
            }
            Perforacija()
            stavka("Tačnih odgovora", "\(ishod.tacnih) od 10")
            stavka("Poeni", "\(ishod.poeni)")
            if !firma.korporacija { stavka("U kasu firme", Karijera.novac(ishod.kasi)) }
            if ishod.prekovremeno == true { stavka("Slobodan dan, prekovremeno", "+10%") }
            stavka("Plaćene runde danas", "\(ishod.placenih_danas) od 10")
            if ishod.rekord { Label("Nov rekord firme", systemImage: "trophy.fill").font(.tekst(16, .bold)).foregroundStyle(Color(hex: 0xB4400F)) }
            Perforacija()
            HStack(alignment: .lastTextBaseline) {
                Text("Isplata").font(.naslov(21))
                Spacer()
                Text(Karijera.novac(ishod.plata)).font(.naslov(62)).tracking(-2.5).monospacedDigit().foregroundStyle(boja).lineLimit(1).minimumScaleFactor(0.5)
            }
            .accessibilityElement(children: .combine)
            if !ishod.placeno {
                Text(Karijera.rod("Odigrao|Odigrala") + " si 10 plaćenih rundi. Ova nosi samo ugled i ekspertizu.").font(.tekst(14)).foregroundStyle(Color(hex: 0x5F5F65))
            }
            Perforacija()
            stavka("Ugled", "+\(ishod.ugled)")
        }
        .foregroundStyle(Color.tinta)
        .padding(20).padding(.bottom, 10)
        .background { Listic().fill(.white) }
        .environment(\.colorScheme, .light)
    }

    private func stavka(_ naziv: String, _ vrednost: String) -> some View {
        HStack { Text(naziv).foregroundStyle(Color(hex: 0x5F5F65)); Spacer(); Text(vrednost).fontWeight(.bold).monospacedDigit() }
            .font(.tekst(16)).accessibilityElement(children: .combine)
    }

    @ViewBuilder private func probni(_ p: Karijera.Probni) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Prozori(ukupno: p.cilj, gotovo: p.runde, prazno: .white.opacity(0.2))
            HStack {
                Text("Probni rad, runda \(p.runde) od \(p.cilj)").font(.tekst(15, .bold))
                Spacer()
                Text("\(p.tacnih) tačnih od \(p.runde * 10)").font(.tekst(15))
            }
            if let ishod = p.ishod {
                Text(ishod == 2 ? Karijera.rod("Prošao|Prošla") + " si! Dobijaš svoj office i 2 asistenta." : ishod == 1 ? Karijera.rod("Prošao|Prošla") + " si! Dobijaš svoj office i jednog asistenta."
                     : ishod == 0 ? Karijera.rod("Prošao|Prošla") + " si! Dobijaš svoj office." : "Nije dovoljno. Ostaješ u Korporaciji, novi probni rad je za 3 radna dana.")
                    .font(.naslov(22)).tracking(-0.5)
            }
        }
    }
}

/// Duel za firmu: 30 pitanja u tri runde, pa predaja. Ishod stiže kad oba igrača odigraju (NPC odmah).
struct KarijeraDuelView: View {
    let izazov: Karijera.Izazov
    /// Botovi firme pomažu vlasniku (server proverava pokušaj i broj pomoći).
    var botovi: [Karijera.Bot] = []
    let zavrseno: () -> Void

    @Environment(Sesija.self) private var sesija
    @Environment(\.dismiss) private var nazad
    enum Faza { case ucitava, greska(String), igra([Karijera.Pitanje]), salje, ishod(Karijera.IshodDuela) }
    @State private var faza: Faza = .ucitava

    private var jaVlasnik: Bool { izazov.vlasnik == sesija.korisnikId }

    var body: some View {
        Group {
            switch faza {
            case .ucitava, .salje:
                VStack(spacing: 14) {
                    ProgressView().controlSize(.large).tint(.white)
                    Text("Duel za firmu").font(.naslov(34)).tracking(-1)
                    Text("\(izazov.vlasnik_ime) i \(izazov.izazivac_ime)").font(.tekst(17, .semibold)).multilineTextAlignment(.center)
                }
                .foregroundStyle(.white).padding(24)
                .frame(maxWidth: .infinity, maxHeight: .infinity).background { Color.plava.ignoresSafeArea() }.statusBarHidden()
            case .greska(let poruka):
                VStack { HStack { KrugDugme(ikonica: "xmark", opis: "Zatvori") { nazad() }; Spacer() }; Spacer()
                    StanjeEkrana(maskota: .lumi, naslov: "Duel nije krenuo", tekst: poruka, dugme: "Pokušaj ponovo") { Task { await ucitaj() } }
                    Spacer() }
                .padding(16)
            case .igra(let pitanja):
                KarijeraPitanjaView(pitanja: pitanja, izazovId: izazov.id, pomoci: Karijera.mojiTalenti.contains("duelista") ? Karijera.mojePomoci : Array(Karijera.mojePomoci.prefix(2)),
                                    botovi: jaVlasnik && izazov.botova > 0 ? botovi : [], pozadina: izazov.firma.slika, mesto: izazov.firma.id,
                                    naslov: "Duel za firmu", zatvori: { nazad() }) { odg in Task { await predaj(odg) } }
            case .ishod(let o):
                ishodView(o)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Papir())
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .task { await ucitaj() }
        .onDisappear { KarijeraMuzika.stani() }
    }

    @ViewBuilder private func ishodView(_ o: Karijera.IshodDuela) -> some View {
        let gotov = o.stanje == "gotov"
        let pobeda = gotov && o.pobednik == sesija.korisnikId
        let boja: Color = !gotov ? .plava : pobeda ? Color(hex: 0x1B7A5A) : .bordo
        VStack(alignment: .leading, spacing: 10) {
            KrugDugme(ikonica: "xmark", opis: "Zatvori") { zavrseno(); nazad() }.padding(.leading, -10)
            Text(!gotov ? "Čeka se rival." : pobeda ? (jaVlasnik ? Karijera.rod("Odbranio|Odbranila") + " si firmu!" : "Firma je tvoja!") : (jaVlasnik ? Karijera.rod("Izgubio|Izgubila") + " si firmu." : "Vlasnik je odbranio firmu."))
                .font(.naslov(42)).tracking(-1.6).fixedSize(horizontal: false, vertical: true)
            if let v = o.vlasnik_tacnih, let z = o.izazivac_tacnih, gotov {
                Text("Vlasnik \(v), izazivač \(z)").font(.tekst(18, .semibold))
                if let i = o.ishod { Text(i).font(.tekst(16)) }
            } else {
                Text("Imaš \(o.moji_tacni) od 30 tačnih. Ishod stiže kad i drugi igrač odigra, najkasnije za 24 sata.").font(.tekst(18, .semibold))
            }
            Spacer()
            Image(izazov.firma.slika).resizable().scaledToFit().frame(maxWidth: .infinity, maxHeight: 340).accessibilityHidden(true)
            Color.black.opacity(0.85).frame(height: 7).padding(.horizontal, -18).padding(.top, -10)
            Button("Dalje") { zavrseno(); nazad() }.buttonStyle(BeloDugme()).padding(.vertical, 8)
        }
        .padding(.horizontal, 18)
        .foregroundStyle(.white).environment(\.colorScheme, .dark)
        .background { boja.ignoresSafeArea() }
        .statusBarHidden()
    }

    private func ucitaj() async {
        faza = .ucitava
        do {
            let p = try await Karijera.pitanjaDuela(izazov.id)
            guard p.count == 30 else { faza = .greska("Duel nema svih 30 pitanja."); return }
            faza = .igra(p)
            KarijeraMuzika.pusti(jaVlasnik ? .karijeraOdbrana : .karijeraDuel)
        } catch { faza = .greska(error.localizedDescription) }
    }

    private func predaj(_ odg: [[String: Any]]) async {
        faza = .salje
        KarijeraMuzika.stani()
        do {
            let o = try await Karijera.predajDuel(izazov.id, odgovori: odg)
            faza = .ishod(o)
            if o.stanje == "gotov", o.pobednik == sesija.korisnikId { Zvuk.pusti(.karijeraRekord) }
        }
        catch { faza = .greska(error.localizedDescription) }
    }
}


/// Tračevi i istine iz kancelarije za pripremu runde (vlasnik 05.11), src/lib/igre/kancelarija.json, isto i na Androidu.
enum Zanimljivosti {
    struct Stavka: Decodable { let vrsta: String; let tekst: String }
    static let sve: [Stavka] = {
        guard let url = Bundle.main.url(forResource: "kancelarija", withExtension: "json"),
              let d = try? Data(contentsOf: url), let s = try? JSONDecoder().decode([Stavka].self, from: d) else { return [] }
        return s
    }()
}

/// Priprema pre runde: odbrojavanje i dvoje kolega sa tračem ili istinom iz kancelarije.
struct PripremaRunde: View {
    static let sekundi = 4
    let broj: Int
    let stavka: Zanimljivosti.Stavka?
    var trac = 0
    var zatvori: () -> Void = {}

    var body: some View {
        let kolege = KolegeTrac(broj: trac)
        VStack(alignment: .leading, spacing: 0) {
            KrugDugme(ikonica: "xmark", opis: "Zatvori", radnja: zatvori).padding(.leading, -10)
            Text("\(broj)").font(.system(size: 190, weight: .heavy)).tracking(-8).monospacedDigit()
                .frame(height: 170)
                .contentTransition(.numericText(countsDown: true)).animation(.snappy, value: broj)
                .accessibilityLabel("Runda počinje za \(broj)")
            Spacer(minLength: 12)
            if let stavka {
                Oblacic(rep: 0.3) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(stavka.vrsta == "trac" ? "Trač iz kancelarije" : "Istina, proveri").font(.tekst(14, .semibold)).foregroundStyle(Color(hex: 0x5F5F65))
                        Text(stavka.tekst).font(.naslov(21)).tracking(-0.4).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            kolege.frame(maxWidth: .infinity).frame(height: 270, alignment: .bottom)
        }
        .padding(.horizontal, 18)
        .foregroundStyle(Color.tinta).environment(\.colorScheme, .light)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .ignoresSafeArea(edges: .bottom)
        .background { kolege.boja.ignoresSafeArea() }
        .statusBarHidden()
    }
}
