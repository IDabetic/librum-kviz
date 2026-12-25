import SwiftUI

/// Crtež na pločici: od slova do biblioteke.
struct ZnakSpajanja: View {
    let nivo: Int
    static let boje: [(UInt32, Bool)] = [(0xFFF6E3, false), (0xFFE3A6, false), (0xF4B90A, false), (0xF08A2C, false), (0xE2573A, false), (0xE86FA4, false), (0x7A4BD0, true), (0x3B62D6, true), (0x1C76A3, true), (0x1D7A55, true), (0x20252E, true), (0x7E1F3A, true), (0x26428F, true)]
    static func boja(_ n: Int) -> Color { Color(hex: boje[min(n, boje.count) - 1].0) }
    static func slova(_ n: Int) -> Color { boje[min(n, boje.count) - 1].1 ? .white : .tinta }

    var body: some View {
        Canvas { g0, v in
            var g = g0; g.translateBy(x: (v.width - min(v.width, v.height)) / 2, y: (v.height - min(v.width, v.height)) / 2)
            let c = min(v.width, v.height) / 40, b = Self.slova(nivo), zuta = Color(hex: 0xF4B90A), krem = Color(hex: 0xFFF6E3)
            func kv(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double = 1, _ f: Color) { g.fill(Path(roundedRect: CGRect(x: x * c, y: y * c, width: w * c, height: h * c), cornerRadius: r * c), with: .color(f)) }
            func obl(_ t: [(Double, Double)], _ f: Color) { var p = Path(); p.addLines(t.map { CGPoint(x: $0.0 * c, y: $0.1 * c) }); p.closeSubpath(); g.fill(p, with: .color(f)) }
            func tekst(_ s: String, _ k: Double) { g.draw(Text(s).font(.system(size: k * c, weight: .black, design: .serif)).foregroundStyle(b), at: CGPoint(x: 20 * c, y: 20 * c)) }
            func zgrada(_ x: Double, _ s: Double) {
                obl([(x, 15 * s + 2), (x + 15 * s, 5 * s), (x + 30 * s, 15 * s + 2)], krem); kv(x + 1, 15 * s + 3, 28 * s, 2.5, 0.5, zuta)
                for i in 0..<4 { kv(x + (3 + Double(i) * 7) * s, 15 * s + 7, 3.4 * s, 15 * s, 0.6, krem) }
                kv(x, 30 * s + 7, 30 * s, 3, 0.6, krem)
            }
            switch nivo {
            case 1: tekst("A", 36)
            case 2: tekst("ma", 27)
            case 3: tekst("reč", 22)
            case 4: kv(5, 10, 30, 4, 2, b); kv(5, 18, 24, 4, 2, b); kv(5, 26, 15, 4, 2, b); kv(22, 25.5, 5, 5, 2.5, Color(hex: 0xA93A23))
            case 5: kv(9, 3, 23, 34, 2, krem); for i in 0..<5 { kv(13, 9 + Double(i) * 5, i == 4 ? 8 : 15, 2.2, 1, Color(hex: 0xA93A23)) }
            case 6: kv(6, 6, 22, 31, 2, Color(hex: 0xB44A7B)); kv(9, 4, 22, 31, 2, krem); obl([(23, 4), (29, 4), (29, 17), (26, 14), (23, 17)], Color(hex: 0xC8412A)); for i in 0..<3 { kv(12, 20 + Double(i) * 4.5, 15, 2, 1, Color(hex: 0xB44A7B)) }
            case 7: kv(7, 4, 26, 33, 3, zuta); kv(7, 4, 5, 33, 2, Color(hex: 0xBB8804)); kv(16, 11, 13, 3, 1, Color(hex: 0x55309C)); kv(16, 17, 9, 3, 1, Color(hex: 0x55309C)); kv(12, 32, 20, 3, 0.5, krem)
            case 8: for (i, f) in [zuta, Color(hex: 0xE2573A), krem].enumerated() { let x = 5 + Double(i) * 10.5; kv(x, 5, 9, 31, 1.5, f); kv(x + 2, 10, 5, 2, 1, Color(hex: 0x26428F)); kv(x + 2, 29, 5, 2, 1, Color(hex: 0x26428F)) }
            case 9:
                for red in 0..<2 { let y = Double(red) * 17; for (i, (h, f)) in [(11.0, zuta), (9, krem), (12, Color(hex: 0xE2573A)), (10, Color(hex: 0x7BD0A4)), (12, zuta), (9, Color(hex: 0xE86FA4))].enumerated() { kv(5 + Double((red == 0 ? i : 5 - i)) * 5, y + 17 - h, 4.3, h, 0.6, f) }; kv(2, y + 17, 36, 3, 1, Color(hex: 0xD79A5B)) }
            case 10: obl([(14, 4), (26, 4), (31, 15), (9, 15)], zuta); kv(18.7, 15, 2.6, 12, 0, krem); obl([(4, 27), (18, 24), (20, 27), (20, 35), (18, 32), (4, 34)], krem); obl([(36, 27), (22, 24), (20, 27), (20, 35), (22, 32), (36, 34)], Color(hex: 0xDCCBA8))
            case 11: zgrada(5, 1)
            case 12: kv(3, 14, 10, 23, 1, zuta); kv(27, 10, 10, 27, 1, Color(hex: 0xE86FA4)); for i in 0..<3 { kv(6, 18 + Double(i) * 6, 4, 3, 0.5, Color(hex: 0x7E1F3A)); kv(30, 14 + Double(i) * 6, 4, 3, 0.5, Color(hex: 0x7E1F3A)) }; g.drawLayer { l in l.translateBy(x: 10.5 * c, y: 15 * c); l.scaleBy(x: 0.62, y: 0.62); var p = Path(); p.addLines([CGPoint(x: 0, y: 12 * c), CGPoint(x: 15 * c, y: 0), CGPoint(x: 30 * c, y: 12 * c)]); p.closeSubpath(); l.fill(p, with: .color(krem)); l.fill(Path(CGRect(x: 0, y: 13 * c, width: 30 * c, height: 22 * c)), with: .color(krem)) }
            default: kv(4, 4, 32, 32, 16, Color(hex: 0x2FA7DE)); kv(9, 9, 11, 9, 4, Color(hex: 0x7BD0A4)); kv(19, 19, 13, 10, 5, Color(hex: 0x7BD0A4)); obl([(8, 22), (19, 19), (20, 21), (20, 32), (19, 30), (8, 32)], krem); obl([(32, 22), (21, 19), (20, 21), (20, 32), (21, 30), (32, 32)], Color(hex: 0xDCCBA8))
            }
        }
        .accessibilityHidden(true)
    }
}

/// Večernja ulica sa bibliotekom: za svaki dostignut nivo upali se jedan prozor.
private struct ZgradaSpajanja: View {
    let najvisi: Int
    var body: some View {
        Canvas { g, v in
            let w = v.width, h = v.height, kamen = Color(hex: 0xF2D9AE), senka = Color(hex: 0xD9B47C), tamno = Color(hex: 0x4A3A5C)
            func kv(_ x: Double, _ y: Double, _ a: Double, _ b: Double, _ r: Double, _ f: Color) { g.fill(Path(roundedRect: CGRect(x: x, y: y, width: a, height: b), cornerRadius: r), with: .color(f)) }
            for (x, s, k) in [(0.0, 0.16, 0.42), (0.13, 0.13, 0.3), (0.78, 0.12, 0.33), (0.88, 0.14, 0.46)] { kv(w * x, h * (1 - k) - 14, w * s, h * k + 20, 3, Color(hex: 0xD98E7E)) }
            let x = w * 0.11, s = w * 0.78, vrh = 34.0, dno = h - 16
            var kr = Path(); kr.move(to: CGPoint(x: x - 8, y: vrh)); kr.addLine(to: CGPoint(x: w / 2, y: 0)); kr.addLine(to: CGPoint(x: w - x + 8, y: vrh)); kr.closeSubpath(); g.fill(kr, with: .color(Color(hex: 0xC8412A)))
            kv(x - 8, vrh, s + 16, 8, 2, senka); kv(x, vrh + 8, s, dno - vrh - 8, 0, kamen)
            kv(0, dno, w, 16, 0, Color(hex: 0x8C5F6E)); kv(x - 14, dno - 6, s + 28, 8, 2, senka)
            let korak = s / 6, visina = (dno - vrh - 30) / 2
            // Pet prozora gore, četiri dole pa po jedan sa strane vrata; vrata su cilj, biblioteka.
            for i in 0..<10 {
                let gore = i >= 4, k = gore ? Double(i - 4) + 0.5 : [0.5, 1.5, 4.5, 5.5][i], a = min(korak * 0.62, visina * 0.8), px = x + k * korak - a / 2, py = vrh + 16 + (gore ? 0 : visina + 4), upaljen = i < najvisi
                g.fill(Path(roundedRect: CGRect(x: px - 2, y: py - 2, width: a + 4, height: visina - 4), cornerRadii: .init(topLeading: a / 2, bottomLeading: 2, bottomTrailing: 2, topTrailing: a / 2)), with: .color(senka))
                g.fill(Path(roundedRect: CGRect(x: px, y: py, width: a, height: visina - 8), cornerRadii: .init(topLeading: a / 2, bottomLeading: 1, bottomTrailing: 1, topTrailing: a / 2)), with: .color(upaljen ? Color(hex: 0xFFD65C) : tamno))
                if upaljen { for (j, f) in [0xC8412A, 0x1C76A3, 0x1D7A55].enumerated() { kv(px + a * (0.2 + Double(j) * 0.21), py + (visina - 8) * 0.55, a * 0.17, (visina - 8) * 0.45, 1, Color(hex: UInt32(f))) } }
            }
            let a = korak * 1.3, py = vrh + 16 + visina
            g.fill(Path(roundedRect: CGRect(x: w / 2 - a / 2, y: py, width: a, height: dno - py - 6), cornerRadii: .init(topLeading: a / 2, topTrailing: a / 2)), with: .color(najvisi >= SpajanjeSvet.cilj ? Color(hex: 0xFFD65C) : Color(hex: 0x7A3B2A)))
            kv(w / 2 - 1, py, 2, dno - py - 6, 0, senka)
        }
        .animation(.easeInOut(duration: 0.5), value: najvisi).accessibilityElement().accessibilityLabel("Upaljenih prozora \(min(11, najvisi)) od 11")
    }
}

struct SpajanjeView: View {
    @Environment(\.dismiss) private var zatvori
    @Environment(\.scenePhase) private var faza
    @Environment(\.accessibilityReduceMotion) private var bezPokreta
    @State private var svet: SpajanjeSvet?
    @State private var gurnuto = false
    @State private var alat: SpajanjeSvet.Moc?
    @State private var prva: Int?
    @State private var natpis: String?
    @State private var skok: Set<Int> = []
    @State private var noviRekord = false
    @State private var slavi = false

    private static func opis(_ m: SpajanjeSvet.Mod) -> (String, String, UInt32) {
        switch m {
        case .klasika: ("Klasika", "Polako, do biblioteke", 0xF4B90A)
        case .moci: ("Moći", "Vrati, zameni i obriši", 0xE86FA4)
        case .brzo: ("Na vreme", "Veća spajanja vraćaju sekunde", 0x2FA7DE)
        case .veliko: ("Velika tabla", "Pet puta pet, za duge partije", 0x7BD0A4)
        }
    }
    private static func rekord(_ m: SpajanjeSvet.Mod) -> Int { UserDefaults.standard.integer(forKey: "spajanje.rekord.\(m.rawValue)") }
    private static func kljuc(_ m: SpajanjeSvet.Mod) -> String { "spajanje.partija.\(m.rawValue)" }
    private static func ucitaj(_ m: SpajanjeSvet.Mod) -> SpajanjeSvet? { UserDefaults.standard.data(forKey: kljuc(m)).flatMap { try? JSONDecoder().decode(SpajanjeSvet.self, from: $0) }.flatMap { $0.gotovo ? nil : $0 } }
    private func sacuvaj() { if let svet { UserDefaults.standard.set(svet.gotovo ? nil : try? JSONEncoder().encode(svet), forKey: Self.kljuc(svet.mod)) } }

    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(colors: [Color(hex: 0xF29C87), Color(hex: 0xFBD9A5)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            if let svet { igra(svet) } else { izbor }
        }
        .foregroundStyle(Color.tinta).environment(\.colorScheme, .light)
        .overlay(alignment: .topLeading) { KrugDugme(ikonica: "xmark", opis: "Izađi") { if svet == nil { zatvori() } else { sacuvaj(); svet = nil; alat = nil } }.background(.white, in: Circle()).environment(\.colorScheme, .light).padding(.leading, 10) }
        .toolbar(.hidden, for: .navigationBar).toolbar(.hidden, for: .tabBar).statusBarHidden().bezSvajpaNazad()
        .onAppear {
            Muzika.pusti("spajanje", jacina: 0.3)
            #if DEBUG
            // `-spoj moci -poteza 200` otvara partiju posle toliko poteza.
            if let m = UserDefaults.standard.string(forKey: "spoj").flatMap(SpajanjeSvet.Mod.init) { var s = SpajanjeSvet(mod: m, seme: 7); for _ in 0..<UserDefaults.standard.integer(forKey: "poteza") { s.odigrajSam() }; svet = s }
            #endif
        }
        .onDisappear { sacuvaj(); Muzika.stani() }
        .onChange(of: faza) { _, f in if f != .active { sacuvaj() } }
        .onChange(of: svet?.gotovo) { _, g in if g == true { zavrsi() } }
        .task(id: svet?.mod) {
            while !Task.isCancelled, svet?.mod == .brzo { try? await Task.sleep(for: .seconds(0.1)); if faza == .active, !slavi { svet?.otkucaj(0.1) } }
        }
    }

    private var izbor: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Od slova do biblioteke").font(.naslov(48)).tracking(-2).lineSpacing(-6).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 6) {
                plocica(1, 58); Image(systemName: "plus").font(.system(size: 17, weight: .black)); plocica(1, 58); Image(systemName: "equal").font(.system(size: 17, weight: .black)); plocica(2, 58)
            }
            .padding(.vertical, 8).accessibilityElement(children: .ignore).accessibilityLabel("Slovo i slovo daju slog")
            Text("Prevuci tablu. Dve iste pločice daju sledeću.").font(.tekst(17, .semibold)).padding(.bottom, 4)
            ForEach([SpajanjeSvet.Mod.klasika, .moci, .brzo, .veliko], id: \.self) { m in
                let (n, o, b) = Self.opis(m), nastavak = Self.ucitaj(m) != nil, r = Self.rekord(m)
                Button { noviRekord = false; svet = Self.ucitaj(m) ?? SpajanjeSvet(mod: m, seme: .random(in: 0...UInt32.max)) } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 1) { Text(n).font(.naslov(26)).tracking(-0.8); Text(nastavak ? "Nastavi započetu" : o).font(.tekst(15, .semibold)) }
                        Spacer(minLength: 6)
                        if r > 0 { Text("\(r)").font(.naslov(20)).monospacedDigit() }
                    }
                    .padding(.horizontal, 18).frame(maxWidth: .infinity, maxHeight: 92).background(Color(hex: b), in: RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(BezPrigusenja())
            }
        }
        .padding(.horizontal, 18).padding(.top, 66).padding(.bottom, 14)
    }

    private func plocica(_ nivo: Int, _ s: Double) -> some View {
        VStack(spacing: 0) {
            ZnakSpajanja(nivo: nivo).padding(.top, s * 0.08)
            Text(SpajanjeSvet.naziv(nivo)).font(.system(size: s * 0.155, weight: .heavy)).tracking(-0.3).lineLimit(1).minimumScaleFactor(0.7).foregroundStyle(ZnakSpajanja.slova(nivo)).padding(.horizontal, 3).padding(.bottom, s * 0.05)
        }
        .frame(width: s, height: s).background(ZnakSpajanja.boja(nivo), in: RoundedRectangle(cornerRadius: s * 0.13))
    }

    private func igra(_ s: SpajanjeSvet) -> some View {
        VStack(spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 0) { Text("\(s.poeni)").font(.naslov(44)).tracking(-1.6).monospacedDigit().contentTransition(.numericText()); Text("Rekord \(max(s.poeni, Self.rekord(s.mod)))").font(.tekst(15, .bold)).monospacedDigit() }
                Spacer()
                if s.mod == .brzo { Text("\(Int(s.preostalo.rounded(.up)))").font(.naslov(44)).monospacedDigit().foregroundStyle(s.preostalo < 10 ? Color(hex: 0x9C1F12) : Color.tinta).accessibilityLabel("Još \(Int(s.preostalo)) sekundi") }
            }
            .padding(.horizontal, 18).padding(.top, 54)
            tabla(s).padding(.horizontal, 14).layoutPriority(1)
            alati(s)
            ZgradaSpajanja(najvisi: s.najvisi).frame(maxWidth: .infinity, minHeight: 90, maxHeight: 210).frame(maxHeight: .infinity, alignment: .bottom).background(alignment: .bottom) { Color(hex: 0x8C5F6E).frame(height: 60).offset(y: 60) }
        }
        .overlay { if s.gotovo { kraj(s) } else if slavi { pobeda(s) } }
    }

    private func tabla(_ s: SpajanjeSvet) -> some View {
        GeometryReader { g in
            let razmak = s.n == 5 ? 6.0 : 8, a = (g.size.width - razmak * Double(s.n + 1)) / Double(s.n)
            let mesto = { (r: Int, k: Int) -> CGPoint in CGPoint(x: razmak + a / 2 + Double(k) * (a + razmak), y: razmak + a / 2 + Double(r) * (a + razmak)) }
            ZStack {
                RoundedRectangle(cornerRadius: 18).fill(Color(hex: 0x6B4030))
                ForEach(0..<s.n * s.n, id: \.self) { i in RoundedRectangle(cornerRadius: a * 0.13).fill(Color(hex: 0x83543F)).frame(width: a, height: a).position(mesto(i / s.n, i % s.n)) }
                ForEach(s.utopljene) { p in plocica(p.nivo, a).position(mesto(p.r, p.k)) }.transition(.identity)
                ForEach(s.plocice) { p in
                    plocica(p.nivo, a)
                        .overlay { if alat != nil { RoundedRectangle(cornerRadius: a * 0.13).strokeBorder(prva == p.id ? Color.tinta : .white, lineWidth: prva == p.id ? 6 : 3) } }
                        .scaleEffect(skok.contains(p.id) ? 1.14 : 1)
                        .onTapGesture { if alat != nil { izaberi(p.id) } }
                        .accessibilityElement(children: .ignore).accessibilityLabel("\(SpajanjeSvet.naziv(p.nivo)), red \(p.r + 1), kolona \(p.k + 1)").accessibilityAddTraits(alat == nil ? [] : .isButton)
                        .position(mesto(p.r, p.k)).transition(bezPokreta ? .opacity : .scale(scale: 0.2).combined(with: .opacity).animation(.spring(duration: 0.22, bounce: 0.35).delay(0.09)))
                }
                if let natpis { Text(natpis).font(.naslov(38)).tracking(-1.4).padding(.horizontal, 18).padding(.vertical, 8).background(Color.zuta, in: RoundedRectangle(cornerRadius: 14)).transition(.scale(scale: 0.5).combined(with: .opacity)).allowsHitTesting(false) }
            }
        }
        .aspectRatio(1, contentMode: .fit).contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 8).onChanged { d in
            guard !gurnuto, alat == nil, max(abs(d.translation.width), abs(d.translation.height)) > 22 else { return }
            gurnuto = true
            gurni(abs(d.translation.width) > abs(d.translation.height) ? (d.translation.width > 0 ? .desno : .levo) : (d.translation.height > 0 ? .dole : .gore))
        }.onEnded { _ in gurnuto = false })
        .accessibilityElement(children: .contain)
        .accessibilityAction(named: "Gurni levo") { gurni(.levo) }.accessibilityAction(named: "Gurni desno") { gurni(.desno) }.accessibilityAction(named: "Gurni gore") { gurni(.gore) }.accessibilityAction(named: "Gurni dole") { gurni(.dole) }
    }

    private func gurni(_ smer: SpajanjeSvet.Smer) {
        guard var n = svet, !slavi else { return }
        let vrh = n.najvisi
        guard n.gurni(smer) else { return }
        withAnimation(bezPokreta ? nil : .easeOut(duration: 0.12)) { svet = n }
        if n.spojene.isEmpty { UIImpactFeedbackGenerator(style: .light).impactOccurred(intensity: 0.5) }
        else {
            UIImpactFeedbackGenerator(style: .rigid).impactOccurred(); Zvuk.pusti(n.spojene.count > 1 ? .kombo : .tacno, jacina: 0.22)
            withAnimation(.easeOut(duration: 0.1).delay(0.08)) { skok = Set(n.spojene) }
            withAnimation(.spring(duration: 0.25, bounce: 0.4).delay(0.18)) { skok = [] }
        }
        guard n.najvisi > vrh, n.najvisi >= 4 else { return }
        if n.najvisi == SpajanjeSvet.cilj { Zvuk.pusti(.pobeda, jacina: 0.5); withAnimation { slavi = true }; return }
        Zvuk.pusti(.nivoGore, jacina: 0.35); let t = SpajanjeSvet.naziv(n.najvisi) + "!"
        withAnimation(.spring(duration: 0.35, bounce: 0.4)) { natpis = t }
        Task { try? await Task.sleep(for: .seconds(0.9)); if natpis == t { withAnimation { natpis = nil } } }
    }

    private func alati(_ s: SpajanjeSvet) -> some View {
        VStack(spacing: 6) {
            HStack(spacing: 12) {
                ForEach(SpajanjeSvet.Moc.allCases.filter { s.mod == .moci || $0 == .vrati }, id: \.self) { m in
                    let (ik, op) = m == .vrati ? ("arrow.uturn.backward", "Vrati potez") : m == .zameni ? ("arrow.left.arrow.right", "Zameni dve pločice") : ("eraser.fill", "Obriši pločicu"), n = s.moci[m] ?? 0
                    Button {
                        if m == .vrati { var k = s; if k.vrati() { withAnimation(.easeOut(duration: 0.15)) { svet = k } } } else { alat = alat == m ? nil : m; prva = nil }
                    } label: {
                        Image(systemName: ik).font(.system(size: 21, weight: .bold)).foregroundStyle(.white).frame(width: 60, height: 50).background(alat == m ? Color(hex: 0x9C1F12) : Color.tinta, in: RoundedRectangle(cornerRadius: 14))
                            .overlay(alignment: .topTrailing) { Text("\(n)").font(.naslov(14)).foregroundStyle(Color.tinta).frame(width: 24, height: 24).background(Color.zuta, in: Circle()).offset(x: 8, y: -8) }
                    }
                    .buttonStyle(BezPrigusenja()).disabled(n == 0).opacity(n == 0 ? 0.35 : 1).accessibilityLabel("\(op), ima \(n)")
                }
            }
            if let alat { Text(alat == .gumica ? "Dodirni pločicu koju brišeš." : prva == nil ? "Dodirni prvu pločicu." : "Dodirni drugu pločicu.").font(.tekst(16, .bold)) }
            else if !s.imaPoteza, !s.gotovo { Text(s.mod == .moci ? "Nema poteza. Moć te spasava." : "Nema poteza. Vrati jedan.").font(.tekst(16, .bold)) }
        }
        .padding(.top, 6)
    }
    private func izaberi(_ id: Int) {
        guard var k = svet, let a = alat else { return }
        if a == .gumica { _ = k.obrisi(id) } else if let p = prva { if p == id { prva = nil; return }; _ = k.zameni(p, id) } else { prva = id; return }
        Zvuk.pusti(.kombo, jacina: 0.3); withAnimation(.spring(duration: 0.35)) { svet = k }; alat = nil; prva = nil
    }

    private func zavrsi() {
        guard let s = svet else { return }
        if s.mod == .klasika { Task { await Sesija.trenutna?.upisiRezultat(igra: "spajanje", poeni: s.poeni, tacnih: 0, netacnih: 0, prosekMs: nil) } }
        sacuvaj(); noviRekord = s.poeni > Self.rekord(s.mod)
        if noviRekord { UserDefaults.standard.set(s.poeni, forKey: "spajanje.rekord.\(s.mod.rawValue)") }
        Zvuk.pusti(noviRekord ? .pobeda : .kraj, jacina: 0.45)
    }
    private func pobeda(_ s: SpajanjeSvet) -> some View {
        dno { HStack { Text("Biblioteka!").font(.naslov(44)).tracking(-1.8); Spacer(); ZnakSpajanja(nivo: 11).frame(width: 60, height: 60).padding(6).background(ZnakSpajanja.boja(11), in: RoundedRectangle(cornerRadius: 12)) }; Button("Gradi dalje") { withAnimation { slavi = false } }.buttonStyle(.primarno) }
    }
    private func kraj(_ s: SpajanjeSvet) -> some View {
        dno {
            HStack { VStack(alignment: .leading, spacing: 2) { Text(noviRekord ? "Novi rekord!" : s.mod == .brzo && s.preostalo <= 0 ? "Vreme je isteklo" : "Nema više poteza").font(.naslov(32)).tracking(-1.1).lineLimit(1).minimumScaleFactor(0.7); Text("\(s.poeni)").font(.naslov(52)).monospacedDigit() }; Spacer(); plocica(s.najvisi, 84) }
            Button("Još jednom") { noviRekord = false; withAnimation { svet = SpajanjeSvet(mod: s.mod, seme: .random(in: 0...UInt32.max)) } }.buttonStyle(.primarno)
        }
    }
    private func dno<V: View>(@ViewBuilder _ v: () -> V) -> some View {
        VStack(alignment: .leading, spacing: 14, content: v).padding(22).background(Color.zuta.clipShape(UnevenRoundedRectangle(topLeadingRadius: 26, topTrailingRadius: 26)).ignoresSafeArea(edges: .bottom)).frame(maxHeight: .infinity, alignment: .bottom).transition(.move(edge: .bottom))
    }
}
