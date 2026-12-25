import SwiftUI

/// Činjenice o državama (Wikidata, alati/cinjenice-drzava.mjs) za uvod u bitku.
enum Cinjenice {
    static let sve: [String: [String]] = {
        guard let url = Bundle.main.url(forResource: "cinjenice", withExtension: "json"),
              let d = try? Data(contentsOf: url), let s = try? JSONDecoder().decode([String: [String]].self, from: d) else { return [:] }
        return s
    }()
}

/// Bitka za državu: uvod (koju državu napadaš ili braniš, ko je drži, odbrana i činjenice,
/// odbrojavanje), pa pitanja (5 za državu koju drži igrač, 1 za neutralnu), pa rezultat.
struct BitkaView: View {
    let model: OsvajanjeModel
    let bitka: OsvajanjeModel.Bitka
    @State private var odbrojavanje = 4
    /// Pomoći vojske na tekućem pitanju: sklonjeni netačni odgovori i dodatne sekunde.
    @State private var sklonjeni: Set<Int> = []
    @State private var dodatno = 0
    /// Nagoveštaj (prvo slovo) i Savet mudraca (označen odgovor) na tekućem pitanju.
    @State private var slovo: String?
    @State private var oznacen: Int?
    @State private var zastava = false
    @Environment(Sesija.self) private var sesija
    @Environment(Napredak.self) private var napredak
    @Environment(\.accessibilityReduceMotion) private var manjeKretanja

    private var drzava: Oblast { Mapa.oblast(bitka.kuda) }

    private var rivalIgrac: Igrac? {
        let tim = bitka.napadam ? model.stanje.oblasti[bitka.kuda]?.vlasnik : model.stanje.trenutni.tim
        return tim.flatMap { t in model.stanje.igraci.first { $0.tim == t } }
    }
    /// Boja rivala se pamti pri ulasku: posle osvajanja država već ima novog vlasnika.
    @State private var bojaRivala: Color?
    private var boja: Color { bojaRivala ?? .bojaBitke(rivalIgrac?.boja) }
    private var pobedio: Bool? { bitka.ishod.map { bitka.napadam ? $0.osvojeno : !$0.osvojeno } }

    var body: some View {
        ZStack {
            Group {
                switch bitka.korak {
                case .uvod: uvod
                case .pitanja: ScrollView { pitanja.padding(16) }.scrollBounceBehavior(.basedOnSize)
                case .rezultat: rezultat
                }
            }
            .transition(manjeKretanja ? .opacity : .move(edge: .trailing).combined(with: .opacity))
        }
        .animation(.spring(duration: 0.4), value: bitka.korak)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .foregroundStyle(.white)
        .ekranPitanja(bezTrake: true, osnova: bitka.korak == .rezultat && pobedio == true ? Color(hex: 0x1B7A5A) : boja)
        .environment(\.colorScheme, .dark)
        .onAppear { bojaRivala = .bojaBitke(rivalIgrac?.boja) }
        .transition(.opacity)
    }

    // MARK: Uvod

    private var uvod: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text(bitka.napadam ? "Napadaš" : "\(bitka.rivalIme) napada").font(.tekst(17, .semibold))
                    Spacer()
                    Text(odbrojavanje > 0 ? "kreće za \(odbrojavanje)" : "kreni!").font(.tekst(17, .semibold)).monospacedDigit()
                        .contentTransition(.numericText(countsDown: true))
                }
                .padding(.top, 14)
                Text(drzava.ime).font(.naslov(56)).tracking(-2.4).lineLimit(2).minimumScaleFactor(0.55).padding(.top, -8)
                ForEach((Cinjenice.sve[bitka.kuda] ?? []).prefix(biraTemu ? 2 : 3), id: \.self) { c in
                    Text(c).font(.tekst(17)).fixedSize(horizontal: false, vertical: true)
                }
                Silueta(oblast: bitka.kuda).fill(.black.opacity(0.2)).frame(maxWidth: .infinity).frame(height: biraTemu ? 150 : 220).accessibilityHidden(true)
                if biraTemu { izborTeme } else { uvodSaCinjenicama }
                OdnosSnaga(moj: model.mojaVojska, moje: model.stanje.oblasti[bitka.napadam ? bitka.odakle : bitka.kuda]?.vojske ?? 0,
                           rival: rivalIgrac?.vojska, rivalIme: rivalIgrac == nil ? nil : bitka.rivalIme,
                           njihove: model.stanje.oblasti[bitka.napadam ? bitka.kuda : bitka.odakle]?.vojske ?? 0,
                           prednost: rivalIgrac == nil ? 0 : model.stanje.pomakBitke(odakle: bitka.odakle, kuda: bitka.kuda) * (bitka.napadam ? 1 : -1))
            }
            .padding(.horizontal, 20).padding(.bottom, 20)
        }
        .scrollBounceBehavior(.basedOnSize)
        // Vlasnik 04.11: prvo tema, pa zanimljivosti o državi 7 s (bilo 10 s zajedno sa izborom teme, previše).
        .task(id: biraTemu) {
            if biraTemu {
                for b in stride(from: Self.rokTeme, through: 0, by: -1) {
                    withAnimation { odbrojavanje = b }
                    try? await Task.sleep(for: .seconds(1))
                    if Task.isCancelled { return }
                }
                withAnimation { model.bezTeme() }
                return
            }
            Zvuk.pusti(.odbrojavanje, jacina: 0.4)
            let od = (Cinjenice.sve[bitka.kuda] ?? []).isEmpty ? Self.sekundiBezCinjenica : Self.sekundiCinjenica
            for b in stride(from: od, through: 0, by: -1) {
                withAnimation { odbrojavanje = b }
                try? await Task.sleep(for: .seconds(1))
                if Task.isCancelled { return }
            }
            try? await Task.sleep(for: .milliseconds(300))
            withAnimation { model.pocniPitanja() }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: odbrojavanje)
    }

    /// Napadač bira temu: znanje postaje strategija (tema ostaje do kraja bitke).
    private var biraTemu: Bool { bitka.napadam && !bitka.teme.isEmpty && bitka.tema == nil }
    // Vlasnik 04.11 uveče: 5 s za temu i 5 s za zanimljivosti.
    private static let rokTeme = 5
    private static let sekundiCinjenica = 5
    private static let sekundiBezCinjenica = 3

    private var izborTeme: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("O čemu će biti pitanja?").font(.naslov(21)).tracking(-0.5)
            ForEach(Array(bitka.teme.enumerated()), id: \.element) { i, t in
                Button { withAnimation { model.izaberiTemu(t) } } label: {
                    Text(t).font(.tekst(19, .bold)).foregroundStyle(Color.tinta).lineLimit(2).minimumScaleFactor(0.8)
                        .padding(.horizontal, 20).frame(maxWidth: .infinity, minHeight: 58, alignment: .leading)
                        .background(.white, in: UnevenRoundedRectangle(topLeadingRadius: 14, bottomLeadingRadius: 14, style: .continuous))
                }
                .buttonStyle(BezPrigusenja())
                // Teme izlaze preko desne ivice kao obeleživači, isto kao odgovori.
                .padding(.leading, [0, 14, 6, 18][i % 4]).padding(.trailing, -20)
            }
            Text("Ako ne izabereš, pitanja su mešana.").font(.tekst(15))
            karteBitke
        }
    }

    private var uvodSaCinjenicama: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let t = bitka.tema { podatak("text.book.closed.fill", "Tema: \(t)") }
            podatak("timer", bitka.uslov.pitanja > 1
                    ? "\(bitka.uslov.pitanja) pitanja po \(bitka.uslov.sekundi) s. Više tačnih osvaja, a kad je isto, brži."
                    : "Jedno pitanje od \(bitka.uslov.sekundi) s. Tačno osvaja praznu državu.")
            if let o = model.stanje.odbranaMete(bitka.kuda) { podatak(o.ikonica, "Odbrana: \(o.naziv). \(o.opis)") }
            if let t = Teren.opis(odakle: bitka.odakle, kuda: bitka.kuda) { podatak("mountain.2.fill", t) }
            if rivalIgrac == nil, bitka.napadam, (model.stanje.oblasti[bitka.odakle]?.vojske ?? 0) - 1 >= Pravila.vojskiBezGubitkaNaNeutralnoj {
                podatak("scalemass.fill", "Jaka vojska: greška ti ne odnosi vojsku.")
            }
            if bitka.sabotiranSam { podatak(Karta.sabotaza.ikonica, "Rival je odigrao Sabotažu: računa ti se jedan tačan manje.") }
            if bitka.spijun { podatak(Karta.spijun.ikonica, "Špijun: na prvom pitanju ti otkriva tačan odgovor.") }
            karteBitke
        }
    }

    private func podatak(_ ikonica: String, _ tekst: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Image(systemName: ikonica).font(.system(size: 17, weight: .bold)).frame(width: 24)
            Text(tekst).font(.tekst(16, .semibold)).fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: Pitanja

    private var pitanja: some View {
        let p = bitka.prikazi[bitka.redni]
        return VStack(spacing: 12) {
            semafor
            // Vlasnik 03.11: Špijun služi da vidiš odgovor na prvo pitanje bitke.
            if bitka.spijun && bitka.redni == 0, p.opcije.indices.contains(p.tacan) {
                Label("Špijun: tačan odgovor je „\(p.opcije[p.tacan])”", systemImage: Karta.spijun.ikonica).font(.tekst(14, .bold)).foregroundStyle(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            PitanjeKartica(oznaka: (bitka.prikazi.count > 1 ? "Pitanje \(bitka.redni + 1) od \(bitka.prikazi.count)" : "Jedno pitanje") + (bitka.tema.map { ", \($0.lowercased())" } ?? ""),
                           prikaz: p, sekundi: bitka.uslov.sekundi + dodatno, eliminisani: sklonjeni.union(bitka.iskljuceni), stoji: bitka.satStoji,
                           sigurno: bitka.siguran, stit: bitka.stit, boja: boja) { izabran, ms in
                model.odgovorUBitci(izabran, ms: ms)
            }
            .id("\(bitka.id)-\(bitka.redni)-\(bitka.zamena)")
            .onChange(of: "\(bitka.redni)-\(bitka.zamena)") { _, _ in sklonjeni = []; dodatno = 0; slovo = nil; oznacen = nil }
            if let slovo {
                Label("Nagoveštaj: tačan odgovor počinje na „\(slovo)”", systemImage: PomocVojske.nagovestaj.ikonica)
                    .font(.tekst(15, .bold)).foregroundStyle(.white).frame(maxWidth: .infinity, alignment: .leading)
            }
            if let oznacen, p.opcije.indices.contains(oznacen) {
                Label("Mudraci kažu: „\(p.opcije[oznacen])” (tačno u 3 od 4 slučaja)", systemImage: PomocVojske.savetMudraca.ikonica)
                    .font(.tekst(15, .bold)).foregroundStyle(.white).frame(maxWidth: .infinity, alignment: .leading)
            }
            if bitka.moci.contains(.prisluskivanje) {
                Label(bitka.rivalPoznat.map { "Prisluškivanje: \(bitka.rivalIme) ima \($0.tacnih) od \(bitka.prikazi.count) tačnih" } ?? "Prisluškivanje: \(bitka.rivalIme) još odgovara",
                      systemImage: PomocVojske.prisluskivanje.ikonica)
                    .font(.tekst(15, .bold)).foregroundStyle(Color.zuta).frame(maxWidth: .infinity, alignment: .leading)
            }
            if !bitka.iskljuceni.isEmpty {
                Label("Drugi pokušaj: biraj još jednom", systemImage: PomocVojske.drugiPokusaj.ikonica)
                    .font(.tekst(15, .bold)).foregroundStyle(.white).frame(maxWidth: .infinity, alignment: .leading)
            }
            if !bitka.uslov.bezPomoci { pomociVojske(p) }
            if model.mozePovlacenje {
                Button { withAnimation { model.povuciSe() } } label: {
                    Label("Povuci se: vojska ostaje, potez je gotov", systemImage: "arrow.uturn.left").font(.tekst(16, .semibold))
                        .frame(maxWidth: .infinity).frame(height: 48)
                        .background(.black.opacity(0.22), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
            }
            if bitka.uslov.bezPomoci {
                Label("Odbrana „Bez pomoći”: ovde ne možeš da igraš karte.", systemImage: "nosign").font(.tekst(13, .semibold)).foregroundStyle(.white)
            } else {
                karteBitke
            }
        }
    }

    /// Tri pomoći izabrane vojske; svaka jednom po krugu (posle toga siva do sledećeg kruga).
    @ViewBuilder private func pomociVojske(_ p: Prikaz) -> some View {
        if let v = model.mojaVojska, let t = model.mojTim {
            HStack(spacing: 8) {
                ForEach(v.pomoci) { pomoc in
                    let aktivna = pomoc.svoja && aktivno(pomoc)
                    let iskorisceno = model.stanje.iskoriscenaPomoc(t, pomoc)
                    let moze = !iskorisceno && model.mozeMoc(pomoc, bitka)
                    Button { primeni(pomoc, p) } label: {
                        Image(systemName: pomoc.ikonica).font(.system(size: 23, weight: .bold))
                            .foregroundStyle(aktivna ? Color.tinta : .white).frame(maxWidth: .infinity).frame(height: 54)
                            .background { if aktivna { RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.zuta) } }
                            .opacity(moze || aktivna ? 1 : 0.35)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(!moze)
                    .accessibilityLabel("\(pomoc.naziv): \(pomoc.opis)\(iskorisceno ? " Iskorišćeno u ovom krugu." : "")")
                }
            }
            // Ikonice nemaju natpis: rečenica ispod kaže šta je glavna moć ili šta upravo radi.
            Text(v.pomoci.first(where: { $0.svoja && aktivno($0) }).map { "\($0.naziv): \($0.opis.prefix(1).lowercased() + $0.opis.dropFirst())" }
                 ?? v.pomoci.filter { !model.stanje.iskoriscenaPomoc(t, $0) && model.mozeMoc($0, bitka) }.map(\.naziv).joined(separator: ", "))
                .font(.tekst(14, .semibold)).multilineTextAlignment(.center).frame(maxWidth: .infinity)
        }
    }

    private func primeni(_ pomoc: PomocVojske, _ p: Prikaz) {
        guard let d = model.iskoristiPomocVojske(pomoc) else { return }
        let netacni = (0..<p.opcije.count).filter { $0 != p.tacan && !sklonjeni.contains($0) }.shuffled()
        switch d {
        case .tacanOdgovor: sklonjeni.formUnion(netacni)
        case .jedanManje: sklonjeni.formUnion(netacni.prefix(1))
        case .nagovestaj: if p.opcije.indices.contains(p.tacan) { slovo = String(p.opcije[p.tacan].prefix(1)).uppercased() }
        case .savetMudraca: oznacen = Double.random(in: 0..<1) < 0.75 ? p.tacan : netacni.first ?? p.tacan
        default: break
        }
    }

    /// Moć koja čeka odgovor (Štit, Juriš, Siguran udar, Vreme stoji).
    private func aktivno(_ p: PomocVojske) -> Bool {
        switch p.dejstvo {
        case .stit: bitka.stit; case .dvostruko: bitka.dvostruko; case .siguran: bitka.siguran; case .drugiPokusaj: bitka.drugiPokusaj
        case .plen, .utvrdjenje, .temelj, .radionica, .garnizon, .spijunskaMreza, .bedem, .munja, .prisluskivanje: bitka.moci.contains(p)
        default: false
        }
    }

    /// Ratne karte za bitku (Špijun, Drugi pokušaj, Sabotaža); svaka se vidi samo kad može da se odigra.
    @ViewBuilder private var karteBitke: some View {
        let ruka = model.mojeKarte
        let protivIgraca = model.stanje.oblasti[bitka.kuda]?.vlasnik != nil
        let moguce: [Karta] = [
            !bitka.spijun && bitka.korak == .uvod ? .spijun : nil,
            bitka.korak == .pitanja ? .drugiPokusaj : nil,
            bitka.napadam && protivIgraca && !bitka.sabotaza ? .sabotaza : nil,
        ].compactMap { $0 }.filter(ruka.contains)
        if !moguce.isEmpty {
            HStack(spacing: 14) {
                ForEach(moguce) { k in
                    Button { withAnimation { model.igrajKartuUBitci(k) } } label: {
                        RatnaKartaView(karta: k, sirina: 72)
                            .overlay(alignment: .topTrailing) {
                                if case let n = ruka.filter({ $0 == k }).count, n > 1 {
                                    Text("\(n)").font(.tekst(14, .heavy)).foregroundStyle(Color.tinta).frame(width: 26, height: 26).background(.white, in: Circle()).offset(x: 8, y: -8)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(k.naziv): \(k.opis)")
                }
            }
        }
        if bitka.sabotaza { Label("Sabotaža: rival gubi jedan tačan.", systemImage: Karta.sabotaza.ikonica).font(.tekst(15, .bold)) }
    }

    /// Ja levo, rival desno; svako pitanje je knjiga, tačno stoji, a netačno se nagne.
    private var semafor: some View {
        HStack(spacing: 8) {
            AvatarSlika(avatar: sesija.avatar ?? napredak.s.avatar, velicina: 42).clipShape(Circle())
            KnjigeBitke(ukupno: bitka.prikazi.count, tacnih: bitka.tacnih, odgovoreno: bitka.redni)
            Spacer(minLength: 4)
            Text(bitka.rivalPoznat.map { "\(bitka.tacnih) : \($0.tacnih)" } ?? "\(bitka.tacnih)").font(.naslov(26)).monospacedDigit()
            Spacer(minLength: 4)
            KnjigeBitke(ukupno: bitka.prikazi.count, tacnih: bitka.rivalPoznat?.tacnih ?? 0, odgovoreno: bitka.rivalPoznat == nil ? 0 : bitka.prikazi.count, boja: .zuta)
            if let v = rivalIgrac?.vojska { Image(v.grb).resizable().scaledToFit().frame(height: 42) }
            else { Image(systemName: "flag.fill").font(.system(size: 20, weight: .bold)).frame(width: 34) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(drzava.ime). Ti imaš \(bitka.tacnih) tačnih od \(bitka.redni).")
    }

    // MARK: Rezultat

    @ViewBuilder private var rezultat: some View {
        if let ishod = bitka.ishod, let pobedio {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        teritorija(pobedio)
                        Text(naslovRezultata(ishod)).font(.naslov(46)).tracking(-1.8).minimumScaleFactor(0.6).fixedSize(horizontal: false, vertical: true)
                        if let rival = bitka.rival {
                            // Vlasnik 03.11: prednost se vidi uz skor („+1 prednost”), da 4/5 protiv 4/5 ne izgleda kao nepravda.
                            let moja = bitka.pomak * (bitka.napadam ? 1 : -1)
                            VStack(spacing: 12) {
                                skor("Ti", bitka.tacnih, bitka.ms, prednost: max(0, moja), boja: .white)
                                skor(bitka.rivalIme, rival.tacnih, rival.ms, prednost: max(0, -moja), boja: .zuta)
                            }
                            .padding(16).background(.black.opacity(0.2), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        } else {
                            Text(pobedio ? "Tačan odgovor, zastava je tvoja." : ishod.gubitakNapadaca == 0 ? "Netačno, ali jaka vojska ne gubi ništa." : "Netačno. Gubiš jednu vojsku.").font(.tekst(18))
                        }
                        if ishod.izgubljenaDrzava {
                            podatak("flag.2.crossed.fill", bitka.napadam ? "\(bitka.rivalIme) uzima \(Mapa.oblast(bitka.odakle).ime)" : "Uzimaš \(Mapa.oblast(bitka.odakle).ime)")
                        }
                        if ishod.plen { podatak("crown.fill", "Prestonica pala: +\(Pravila.plenPrestonice) vojski") }
                        if ishod.proboj { podatak("bolt.fill", "Proboj: +\(Pravila.probojBonus) vojske") }
                        if pobedio, bitka.rival != nil {
                            if let k = model.novaKarta?.karta {
                                HStack(spacing: 18) {
                                    RatnaKartaView(karta: k, sirina: 100).rotationEffect(.degrees(-5))
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text("Nova ratna karta").font(.tekst(18, .bold))
                                        Text(k.opis).font(.tekst(16)).fixedSize(horizontal: false, vertical: true)
                                    }
                                }
                                .padding(.top, 6)
                            } else { podatak("rectangle.portrait.on.rectangle.portrait.fill", "+1 ratna karta") }
                        }
                    }
                    .padding(20)
                }
                .scrollBounceBehavior(.basedOnSize)
                let jos = bitka.napadam && model.covekNaPotezu ? model.stanje.napadaPoPotezu - model.stanje.bitaka : 0
                Button(pobedio && jos > 0 ? "Napadaj dalje" : "Nastavi") {
                    // Karta je već pokazana ovde, ne iskače još jednom na mapi.
                    if pobedio, bitka.rival != nil { model.novaKarta = nil }
                    withAnimation { model.zatvoriBitku() }
                }
                .buttonStyle(BeloDugme()).padding(.horizontal, 16)
                #if DEBUG
                .task { if LibrumKvizApp.demoIgrac { try? await Task.sleep(for: .seconds(1.5)); withAnimation { model.zatvoriBitku() } } }
                #endif
                Text(jos > 0 ? "Preostalo napada u ovom potezu: \(jos)" : " ").font(.tekst(15)).padding(.vertical, 10)
            }
            .sensoryFeedback(pobedio ? .success : .error, trigger: bitka.id)
            .onAppear { Zvuk.pusti(ishod.plen || ishod.proboj ? .prestonicaPala : pobedio ? .osvojeno : .netacno, jacina: 0.45) }
        } else {
            UcitavanjeMaskota(maskota: .zig, tekst: "\(bitka.rivalIme) odgovara…", velicina: 120)
        }
    }

    /// Država u mojoj boji sa zabodenom zastavom; poraz je tamna silueta bez zastave.
    private func teritorija(_ pobedio: Bool) -> some View {
        ZStack {
            Silueta(oblast: bitka.kuda).fill(.black.opacity(pobedio ? 0.35 : 0.24)).offset(y: pobedio ? 12 : 0)
            if pobedio {
                Silueta(oblast: bitka.kuda).fill(Color(hex: 0x7FD0AE))
                HStack(alignment: .top, spacing: 0) {
                    RoundedRectangle(cornerRadius: 3).fill(Color.tinta).frame(width: 7, height: 96)
                    Path { p in
                        p.move(to: .zero); p.addLine(to: CGPoint(x: 66, y: 0)); p.addLine(to: CGPoint(x: 52, y: 20)); p.addLine(to: CGPoint(x: 66, y: 40)); p.addLine(to: CGPoint(x: 0, y: 40)); p.closeSubpath()
                    }
                    .fill(Color.zuta).frame(width: 66, height: 40)
                }
                .offset(x: 30, y: zastava || manjeKretanja ? -48 : -260)
                .onAppear { withAnimation(.spring(duration: 0.55, bounce: 0.35).delay(0.25)) { zastava = true } }
            }
        }
        .frame(maxWidth: .infinity).frame(height: 220).padding(.top, 34)
        .accessibilityHidden(true)
    }

    private func naslovRezultata(_ ishod: Ishod) -> String {
        if bitka.napadam { return ishod.osvojeno ? osvojenaRecenica(drzava.ime) : "Odbrana je izdržala." }
        return ishod.osvojeno ? "Izgubljeno: \(drzava.ime)" : "Odbranjeno: \(drzava.ime)"
    }

    private func skor(_ ime: String, _ tacnih: Int, _ ms: Int, prednost: Int, boja: Color) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 0) {
                Text(ime).font(.tekst(17, .bold)).lineLimit(1)
                Text(String(format: "%.1f s", locale: .srpski, Double(ms) / 1000) + (prednost > 0 ? ", +\(prednost) prednost" : "")).font(.tekst(14)).monospacedDigit()
            }
            Spacer(minLength: 4)
            KnjigeBitke(ukupno: bitka.prikazi.count, tacnih: tacnih, odgovoreno: bitka.prikazi.count, boja: boja)
            Text("\(tacnih)").font(.naslov(30)).monospacedDigit().frame(minWidth: 26, alignment: .trailing)
        }
        .accessibilityElement(children: .combine)
    }
}
