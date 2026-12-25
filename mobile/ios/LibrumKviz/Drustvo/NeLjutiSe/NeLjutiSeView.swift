import SwiftUI

/// Tabla od ivice do ivice; figure nose lica igrača i koračaju polje po polje.
struct NeLjutiSeView: View {
    let soba: SobaDrustva<NeLjutiSe>
    /// Ono što je trenutno nacrtano: kasni za pravim stanjem dok figure hodaju.
    @State private var prikaz: [Int: [Int]] = [:]
    @State private var hoda = false
    @State private var okret = 0.0
    @State private var licePrikaz = 6
    @State private var karta: Int?
    @State private var biraBroj = false

    private var j: NeLjutiSe.Javno { soba.javno! }
    private var moj: Bool { j.naPotezu == soba.mojeMesto }

    static let boje: [Color] = [Color(hex: 0xE2573A), .zuta, Color(hex: 0x1B7A5A), Color(hex: 0x3B62D6)]
    /// Staza od starta prve boje, u smeru kazaljke, na mreži 11×11.
    static let staza: [(Int, Int)] = {
        let rukav: [(Int, Int)] = [(0, 4), (1, 4), (2, 4), (3, 4), (4, 4), (4, 3), (4, 2), (4, 1), (4, 0), (5, 0)]
        // Svaki sledeći rukav je prethodni okrenut za četvrt kruga.
        return (0..<4).flatMap { k in rukav.map { p in (0..<k).reduce(p) { q, _ in (10 - q.1, q.0) } } }
    }()
    /// `okret` su četvrtine za koje je tabla okrenuta, da svako svoju kućicu vidi dole levo.
    static func mesto(boja: Int, figura: Int, _ p: Int, okret: Int) -> (Double, Double) {
        func okreni(_ q: (Double, Double)) -> (Double, Double) { (0..<(boja + okret) % 4).reduce(q) { x, _ in (10 - x.1, x.0) } }
        if p < 0 { return okreni((Double(figura % 2) * 1.7 + 0.65, Double(figura / 2) * 1.7 + 0.65)) }
        if p >= 40 { return okreni((Double(p - 39), 5)) }
        let s = staza[(p + (boja + okret) * 10) % 40]
        return (Double(s.0), Double(s.1))
    }

    private var cetvrt: Int { (3 - (j.boje[soba.mojeMesto] ?? 3) + 4) % 4 }

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                Text(naslovKarte ?? j.aktivna.map(Self.nazivMoci) ?? (moj ? "Ti si na redu" : soba.ime(j.naPotezu))).font(.naslov(38)).tracking(-1.4).lineLimit(1).minimumScaleFactor(0.6)
                Text(uputstvo).font(.tekst(17, .semibold)).lineLimit(2, reservesSpace: true).minimumScaleFactor(0.8).frame(maxWidth: 260, alignment: .topLeading)
            }
            .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 20).padding(.top, 60)
            .accessibilityElement(children: .combine)
            Spacer(minLength: 8)
            HStack { igrac(ugao: 0); Spacer(minLength: 8); igrac(ugao: 1) }.padding(.horizontal, 14).padding(.bottom, 10)
            tabla
            HStack { igrac(ugao: 3); Spacer(minLength: 8); igrac(ugao: 2) }.padding(.horizontal, 14).padding(.top, 10)
            Spacer(minLength: 8)
            ruka
        }
        .foregroundStyle(Color.tinta).background(ParkPozadina()).environment(\.colorScheme, .light)
        .onAppear { prikaz = j.figure; licePrikaz = j.kocka ?? 6 }
        .onChange(of: j.figure) { _, n in Task { await prosetaj(do: n) } }
        .onChange(of: j.bacanja) { _, _ in Task { await zavrti() } }
        .overlay { if j.korak == .pitanje || (j.korak == .ishod && j.spasen != nil) { pitanje } }
        .overlay { if j.korak == .kraj, !hoda { kraj } }
    }

    /// Igrač sedi uz svoju kućicu; ko je na redu, kod njega je i kocka.
    @ViewBuilder private func igrac(ugao: Int) -> some View {
        let b = (ugao - cetvrt + 4) % 4, desno = ugao == 1 || ugao == 2
        if let m = soba.svaMesta.first(where: { j.boje[$0] == b }) {
            let na = m == j.naPotezu
            HStack(spacing: 10) {
                AvatarSlika(avatar: soba.avatar(m), velicina: 46).padding(3).background(.white, in: Circle()).padding(4).background(Self.boje[b], in: Circle())
                if na { kocka.transition(.scale) } else { Text(soba.ime(m)).font(.tekst(16, .bold)).lineLimit(1) }
            }
            .environment(\.layoutDirection, desno ? .rightToLeft : .leftToRight)
            .frame(height: 58).opacity(j.stigli.contains(m) ? 0.5 : 1).animation(.spring(duration: 0.3), value: j.naPotezu)
            .accessibilityElement(children: .contain).accessibilityLabel("\(soba.ime(m)), na cilju \(j.figure[m]?.filter { $0 >= 40 }.count ?? 0) od 4")
        } else { Color.clear.frame(width: 1, height: 58) }
    }

    private var kocka: some View {
        let bacam = moj && j.korak == .baci && !hoda
        return Button { soba.posalji(PotezDrustva(), faza: j.faza) } label: {
            Kockica(broj: licePrikaz, velicina: 54, boja: .white, tacke: Color(hex: 0x0B0B0C))
                .background(alignment: .bottom) { RoundedRectangle(cornerRadius: 12).fill(Park.ivica).frame(width: 54, height: 54).offset(y: 6) }.rotationEffect(.degrees(okret))
                .phaseAnimator([1.0, 1.1], trigger: bacam) { v, x in v.scaleEffect(bacam ? x : 1) } animation: { _ in bacam ? .easeInOut(duration: 0.5).repeatForever(autoreverses: true) : .default }
                .contentShape(Rectangle())
        }
        .buttonStyle(BezPrigusenja()).disabled(!bacam).accessibilityLabel(bacam ? "Baci kocku" : "Kocka, \(j.kocka ?? 0)")
    }

    private var tabla: some View {
        GeometryReader { g in
            let c = g.size.width / 11
            ZStack(alignment: .topLeading) {
                ForEach(0..<4, id: \.self) { b in
                    let u = (b + cetvrt) % 4
                    KnjigaKucica(c: c, boja: Self.boje[b]).position(x: (u == 0 || u == 3 ? 2 : 9) * c, y: (u < 2 ? 1.9 : 8.9) * c)
                    ForEach(0..<4, id: \.self) { i in
                        let p = Self.mesto(boja: b, figura: i, -1, okret: cetvrt)
                        Ellipse().fill(.white.opacity(0.4)).frame(width: c * 1.4, height: c * 0.86).position(x: (p.0 + 0.5) * c, y: (p.1 + 0.95) * c)
                    }
                    ForEach(40..<44, id: \.self) { p in
                        let q = Self.mesto(boja: b, figura: 0, p, okret: cetvrt)
                        KamenaPloca(c: c, boja: Self.boje[b], ivica: Self.boje[b].opacity(0.55)) { Image(systemName: "star.fill").font(.system(size: c * 0.34)).foregroundStyle(.white.opacity(0.55)) }.position(x: (q.0 + 0.5) * c, y: (q.1 + 0.5) * c)
                    }
                }
                KamenaPloca(c: c, boja: .zuta, ivica: Color(hex: 0xC98B12)) { Image(systemName: "crown.fill").font(.system(size: c * 0.42, weight: .black)) }.position(x: 5.5 * c, y: 5.5 * c)
                ForEach(0..<40, id: \.self) { i in
                    let q = Self.staza[(i + cetvrt * 10) % 40], start = i % 10 == 0, b = Self.boje[i / 10]
                    Group {
                        if let m = j.moci[i] { polje(m, c, sija: j.aktivnoPolje == i) }
                        else if start { KamenaPloca(c: c, boja: b, ivica: b.opacity(0.55)) { Image(systemName: "arrow.right").font(.system(size: c * 0.4, weight: .black)).rotationEffect(.degrees(Double(i / 10 + cetvrt) * 90)).foregroundStyle(b.slova) } }
                        else { KamenaPloca(c: c) { EmptyView() } }
                    }
                    .position(x: (Double(q.0) + 0.5) * c, y: (Double(q.1) + 0.5) * c)
                    if j.banane.contains(i) { BananaCrtez().frame(width: c * 0.9, height: c * 0.9).position(x: (Double(q.0) + 0.5) * c, y: (Double(q.1) + 0.5) * c).transition(.scale) }
                }
                ForEach(soba.svaMesta, id: \.self) { m in
                    ForEach(0..<4, id: \.self) { i in figura(m, i, c) }
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
    }

    /// Polje sa moći, svako u svojoj boji.
    private func polje(_ m: NeLjutiSe.Moc, _ c: Double, sija: Bool) -> some View {
        let (b, i): (Color, Color) = switch m {
        case .napred: (Color(hex: 0x2FA7DE), Color(hex: 0x1C76A3))
        case .nazad: (Color(hex: 0xC93A5B), Color(hex: 0x8C2440))
        case .stit: (Color(hex: 0x3B62D6), Color(hex: 0x26428F))
        case .bacanje: (Color(hex: 0x7A4BD0), Color(hex: 0x54309A))
        case .zamena: (Color(hex: 0xE98A2E), Color(hex: 0xA95E17))
        case .pauza: (Color(hex: 0x4A4F5C), Color(hex: 0x2B2E37))
        case .znanje: (Color(hex: 0xF4B90A), Color(hex: 0xB98505))
        case .karta: (Color(hex: 0xE86FA4), Color(hex: 0xA94473))
        case .portal: (Color(hex: 0x1FA69A), Color(hex: 0x117067))
        }
        return KamenaPloca(c: c, boja: b, ivica: i) {
            switch m {
            case .napred: Text("+3").font(.naslov(c * 0.42))
            case .nazad: Text("−3").font(.naslov(c * 0.42))
            default: Image(systemName: Self.znak(m)).font(.system(size: c * 0.4, weight: .black))
            }
        }
        .foregroundStyle(m == .znanje ? Color.tinta : .white).scaleEffect(sija ? 1.5 : 1)
        .animation(.spring(duration: 0.4, bounce: 0.5), value: sija).accessibilityLabel(Self.nazivMoci(m))
    }
    private static func znak(_ m: NeLjutiSe.Moc) -> String { switch m { case .stit: "shield.fill"; case .bacanje: "dice.fill"; case .zamena: "arrow.left.arrow.right"; case .pauza: "pause.fill"; case .karta: "rectangle.portrait.fill"; case .portal: "tornado"; default: "questionmark" } }
    private static func nazivMoci(_ m: NeLjutiSe.Moc) -> String { switch m { case .napred: "Tri napred"; case .nazad: "Tri nazad"; case .stit: "Štit"; case .bacanje: "Još jednom"; case .zamena: "Zamena"; case .pauza: "Pauza"; case .znanje: "Znanje"; case .karta: "Nova karta"; case .portal: "Portal" } }
    private static func opisMoci(_ m: NeLjutiSe.Moc) -> String {
        switch m {
        case .napred: "Figura skače tri polja."
        case .nazad: "Figura se vraća tri polja."
        case .stit: "Prvi napad na figuru ne važi."
        case .bacanje: "Isti igrač baca ponovo."
        case .zamena: "Menja mesto sa protivnikom ispred."
        case .pauza: "Preskače sledeći krug."
        case .znanje: "Tačno nosi pet napred, netačno tri nazad."
        case .karta: "Dobijaš kartu u ruku."
        case .portal: "Skok na drugi kraj parka."
        }
    }

    private func figura(_ m: Int, _ i: Int, _ c: Double) -> some View {
        let boja = j.boje[m] ?? 0, p = prikaz[m]?[i] ?? -1, q = Self.mesto(boja: boja, figura: i, p, okret: cetvrt)
        let moze = moj && m == soba.mojeMesto && j.korak == .pomeri && j.mogu.contains(i) && !hoda
        let c0 = c, c = p < 0 ? c * 1.32 : c
        return Button { soba.posalji(PotezDrustva(broj: i), faza: j.faza) } label: {
            Covek(avatar: soba.avatar(m), boja: Self.boje[boja], v: c * 0.98, stit: j.stitovi.contains(m * 4 + i))
            .phaseAnimator([0, 1], trigger: moze) { v, f in v.offset(y: moze ? -c * 0.22 * f : 0) } animation: { _ in moze ? .easeInOut(duration: 0.35).repeatForever(autoreverses: true) : .default }
        }
        .buttonStyle(BezPrigusenja()).disabled(!moze)
        .position(x: (q.0 + 0.5) * c0, y: (q.1 + (p < 0 ? 0.42 : 0.1)) * c0).zIndex(q.1 + (moze ? 20 : 0))
        .accessibilityLabel("Figura \(i + 1), \(p < 0 ? "u kućici" : p >= 40 ? "na cilju" : "polje \(p + 1) od 40")").accessibilityHidden(!moze)
    }

    // MARK: Pokreti

    private func prosetaj(do n: [Int: [Int]]) async {
        hoda = true
        // Prvo hoda napadač, pa tek onda izbačeni leti u kućicu.
        for (m, f) in n { for i in f.indices where f[i] >= 0 && abs(f[i] - (prikaz[m]?[i] ?? -1)) <= 12 {
            while let p = prikaz[m]?[i], p != f[i] {
                withAnimation(.spring(duration: 0.16)) { prikaz[m]![i] = p + (f[i] > p ? 1 : -1) }
                Zvuk.pusti(.slovoDa, jacina: 0.12)
                try? await Task.sleep(for: .milliseconds(150))
            }
        } }
        if prikaz != n {
            Zvuk.pusti(.izgubioDrzavu, jacina: 0.35)
            withAnimation(.spring(duration: 0.6, bounce: 0.35)) { prikaz = n }
            try? await Task.sleep(for: .milliseconds(500))
        }
        hoda = false
    }

    private func zavrti() async {
        withAnimation(.easeOut(duration: 0.6)) { okret += 360 }
        for _ in 0..<6 { licePrikaz = .random(in: 1...6); try? await Task.sleep(for: .milliseconds(80)) }
        licePrikaz = j.kocka ?? licePrikaz
        Zvuk.pusti(j.kocka == 6 ? .tacno : .kartaOdigrana, jacina: 0.3)
    }

    // MARK: Karte

    static func naziv(_ k: NeLjutiSe.Karta) -> String { switch k { case .dupla: "Dupla kocka"; case .biram: "Biram broj"; case .banana: "Banana"; case .munja: "Munja"; case .stit: "Štit"; case .led: "Led" } }
    private static func opis(_ k: NeLjutiSe.Karta) -> String {
        switch k {
        case .dupla: "Sledeće bacanje vredi duplo."
        case .biram: "Ti biraš šta je palo."
        case .banana: "Ostavljaš je iza sebe, ko nagazi klizi četiri nazad."
        case .munja: "Najbrži protivnik leti šest polja nazad."
        case .stit: "Tvoja najdalja figura izdrži jedan napad."
        case .led: "Sledeći igrač preskače red."
        }
    }
    private static func lik(_ k: NeLjutiSe.Karta) -> (String, Color) {
        switch k {
        case .dupla: ("die.face.6.fill", Color(hex: 0x7A4BD0)); case .biram: ("hand.point.up.left.fill", Color(hex: 0xE98A2E)); case .banana: ("", Color(hex: 0x2E9466))
        case .munja: ("bolt.fill", Color(hex: 0x26428F)); case .stit: ("shield.fill", Color(hex: 0x3B62D6)); case .led: ("snowflake", Color(hex: 0x2FA7DE))
        }
    }
    private var karte: [NeLjutiSe.Karta] { soba.tajno?.karte ?? [] }
    private var mozeKarta: Bool { moj && j.korak == .baci && !hoda }
    private var naslovKarte: String? { biraBroj ? "Šta je palo?" : j.odigrana.map(Self.naziv) ?? karta.flatMap { karte.indices.contains($0) ? Self.naziv(karte[$0]) : nil } }

    /// Prvi dodir diže kartu i objašnjava je gore, drugi je igra.
    private var ruka: some View {
        HStack(spacing: 10) {
            if biraBroj {
                ForEach(1...6, id: \.self) { n in
                    Button { biraBroj = false; karta = nil; soba.posalji(PotezDrustva(broj: n, tekst: NeLjutiSe.Karta.biram.rawValue), faza: j.faza) } label: { Kockica(broj: n, velicina: 48) }.buttonStyle(BezPrigusenja())
                }
            } else {
                ForEach(Array(karte.enumerated()), id: \.offset) { i, k in
                    let on = karta == i, (znak, b) = Self.lik(k)
                    Button { if on { odigraj(k) } else { karta = i } } label: {
                        VStack(spacing: 4) {
                            Group { if k == .banana { BananaCrtez() } else { Image(systemName: znak).font(.system(size: 26, weight: .black)) } }.frame(width: 40, height: 36)
                            Text(on ? "Igraj" : Self.naziv(k)).font(.tekst(12, .bold)).lineLimit(2).multilineTextAlignment(.center).minimumScaleFactor(0.8)
                        }
                        .foregroundStyle(.white).padding(4).frame(width: 72, height: 88).background(b, in: RoundedRectangle(cornerRadius: 12))
                        .padding(3).background(on ? Color.zuta : .white, in: RoundedRectangle(cornerRadius: 15)).background(alignment: .bottom) { RoundedRectangle(cornerRadius: 15).fill(Park.senka).offset(y: 5) }
                        .offset(y: on ? -14 : 0).rotationEffect(.degrees(on ? 0 : Double(i * 2 - karte.count + 1) * 4), anchor: .bottom)
                    }
                    .buttonStyle(BezPrigusenja()).disabled(!mozeKarta).accessibilityLabel("Karta \(Self.naziv(k)). \(Self.opis(k))").transition(.move(edge: .bottom))
                }
            }
        }
        .frame(height: 96).animation(.spring(duration: 0.3), value: karta).animation(.spring(duration: 0.4), value: karte).padding(.bottom, 6)
        .onChange(of: j.faza) { _, _ in karta = nil; biraBroj = false }
    }

    private func odigraj(_ k: NeLjutiSe.Karta) {
        if k == .biram { biraBroj = true; return }
        soba.posalji(PotezDrustva(tekst: k.rawValue), faza: j.faza)
        // Ako je karta i dalje u ruci, sad nema koga ili šta da pogodi.
        karta = nil
    }

    private var uputstvo: String {
        if let k = j.odigrana { return j.pogodjen.map { k == .munja ? "\(soba.ime($0)), šest polja nazad." : "\(soba.ime($0)) preskače red." } ?? Self.opis(k) }
        if !biraBroj, let i = karta, karte.indices.contains(i) { return Self.opis(karte[i]) }
        switch j.korak {
        case .baci: return moj ? (j.dupla ? "Dodirni kocku, vredi duplo." : karte.isEmpty ? "Dodirni kocku." : "Baci kocku ili prvo odigraj kartu.") : "Baca kocku."
        case .pomeri: return moj && j.mogu.count > 1 ? "Izaberi figuru." : "Pomera figuru."
        case .nema: return "Nema poteza."
        case .pitanje, .ishod: return "Figura je u opasnosti."
        case .moc: return j.aktivna.map(Self.opisMoci) ?? "Banana! Četiri nazad."
        case .karta: return ""
        case .kraj: return "Kraj."
        }
    }

    private var pitanje: some View {
        let ja = j.pitan == soba.mojeMesto, b = Self.boje[j.boje[j.pitan ?? 0] ?? 0]
        return ZStack(alignment: .bottom) {
            Color.black.opacity(0.45).ignoresSafeArea().accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    AvatarSlika(avatar: soba.avatar(j.pitan ?? 0), velicina: 56)
                    Text(naslovPitanja(ja)).font(.naslov(28)).tracking(-0.8).lineLimit(2).minimumScaleFactor(0.7)
                    Spacer(minLength: 0)
                    if j.korak == .pitanje, let r = j.rok { Odbrojavanje(rok: r) }
                }
                Text(j.pitanje ?? "").font(.tekst(20, .semibold)).fixedSize(horizontal: false, vertical: true)
                if j.korak == .pitanje {
                    ForEach(Array((j.opcije ?? []).enumerated()), id: \.offset) { i, o in
                        Button { soba.posalji(PotezDrustva(broj: i), faza: j.faza) } label: {
                            Text(o).font(.tekst(18, .bold)).multilineTextAlignment(.leading).foregroundStyle(Color(hex: 0x0B0B0C))
                                .frame(maxWidth: .infinity, minHeight: 54, alignment: .leading).padding(.horizontal, 18).background(.white, in: RoundedRectangle(cornerRadius: 15))
                        }
                        .disabled(!ja).opacity(ja ? 1 : 0.7)
                    }
                }
            }
            .foregroundStyle(b.slova).padding(22).frame(maxWidth: .infinity, alignment: .leading)
            .background(b.clipShape(UnevenRoundedRectangle(topLeadingRadius: 26, topTrailingRadius: 26)).ignoresSafeArea(edges: .bottom))
        }
        .transition(.move(edge: .bottom)).sensoryFeedback(.warning, trigger: j.faza)
    }

    private func naslovPitanja(_ ja: Bool) -> String {
        let ime = soba.ime(j.pitan ?? 0)
        if j.korak == .ishod { return j.znanje ? (j.spasen == true ? "Pet napred!" : "Tri nazad.") : j.spasen == true ? "Spasena!" : "Ne ljuti se, čoveče." }
        return j.znanje ? (ja ? "Za pet polja" : "\(ime) odgovara") : ja ? "Spasi figuru!" : "\(ime) spasava figuru"
    }

    private var kraj: some View {
        let prvi = j.stigli.first ?? 0, b = Self.boje[j.boje[prvi] ?? 0]
        return VStack(alignment: .leading, spacing: 18) {
            Spacer()
            AvatarSlika(avatar: soba.avatar(prvi), velicina: 150)
            Text(prvi == soba.mojeMesto ? "Pobeda!" : "\(soba.ime(prvi)) pobeđuje").font(.naslov(52)).tracking(-2).fixedSize(horizontal: false, vertical: true)
            ForEach(Array(j.stigli.enumerated()), id: \.element) { i, m in
                HStack(spacing: 12) {
                    Text("\(i + 1)").font(.naslov(24)).frame(width: 28)
                    AvatarSlika(avatar: soba.avatar(m), velicina: 44)
                    Text(soba.ime(m)).font(.tekst(18, .bold)); Spacer()
                    Text("izbačeno: \(j.izbaceno[m] ?? 0)").font(.tekst(16, .semibold))
                }
            }
            Spacer()
            if soba.domacin { Button("Igramo ponovo") { soba.zapocni() }.buttonStyle(.primarno) }
        }
        .foregroundStyle(b.slova).padding(22).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading).background(b.ignoresSafeArea())
        .onAppear { Zvuk.pusti(.pobeda, jacina: 0.5) }
    }
}

/// Kocka sa tačkama, za sve igre sa kockom.
struct Kockica: View {
    let broj: Int
    let velicina: Double
    var boja: Color = .white
    var tacke: Color = Color(hex: 0x0B0B0C)
    private static let raspored: [[(Double, Double)]] = [[], [(0.5, 0.5)], [(0.27, 0.27), (0.73, 0.73)], [(0.25, 0.25), (0.5, 0.5), (0.75, 0.75)], [(0.27, 0.27), (0.73, 0.27), (0.27, 0.73), (0.73, 0.73)],
                                                        [(0.26, 0.26), (0.74, 0.26), (0.5, 0.5), (0.26, 0.74), (0.74, 0.74)], [(0.27, 0.23), (0.27, 0.5), (0.27, 0.77), (0.73, 0.23), (0.73, 0.5), (0.73, 0.77)]]
    var body: some View {
        RoundedRectangle(cornerRadius: velicina * 0.22, style: .continuous).fill(boja).frame(width: velicina, height: velicina)
            .overlay { ForEach(Array(Self.raspored[min(6, max(0, broj))].enumerated()), id: \.offset) { _, t in Circle().fill(tacke).frame(width: velicina * 0.19).position(x: t.0 * velicina, y: t.1 * velicina) } }
            .accessibilityElement(children: .ignore).accessibilityLabel("Kocka \(broj)")
    }
}

/// Preostale sekunde do roka domaćinovog sata.
struct Odbrojavanje: View {
    let rok: Date
    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { v in
            let s = max(0, Int(rok.timeIntervalSince(v.date).rounded(.up)))
            Text(s >= 60 ? "\(s / 60):\(String(format: "%02d", s % 60))" : "\(s)").font(.naslov(28)).monospacedDigit()
        }
    }
}
