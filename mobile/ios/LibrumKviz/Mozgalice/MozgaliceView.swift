import SwiftUI

enum Mozgalica: String, CaseIterable, Identifiable {
    case izvuci, lavirint, put, police
    var id: String { rawValue }
    var naziv: String { switch self { case .izvuci: "Izvuci knjigu"; case .lavirint: "Lavirint"; case .put: "Nacrtaj put"; case .police: "Složi po boji" } }
    var opis: String {
        switch self {
        case .izvuci: "Pomeraj knjige i napravi mesta da crvena izađe."
        case .lavirint: "Pokupi sve knjige i nađi vrata. Kasnije pada mrak i stižu moljci."
        case .put: "Nacrtaj liniju niz koju će što više knjiga upasti u kutiju."
        case .police: "Premeštaj knjige dok na svakoj gomili ne ostane jedna boja."
        }
    }
    var svetla: UInt32 { switch self { case .izvuci: 0xF07A5A; case .lavirint: 0x8FCBFF; case .put: 0xF9D8B0; case .police: 0x7BD0A4 } }
    var tamna: UInt32 { switch self { case .izvuci: 0x7C2F1A; case .lavirint: 0x17304F; case .put: 0x2D3F8F; case .police: 0x1B5C49 } }

    static let nivoi: MozgaliceNivoi = try! JSONDecoder().decode(MozgaliceNivoi.self, from: Data(contentsOf: Bundle.main.url(forResource: "mozgalice", withExtension: "json")!))
}

/// Zvezdice po nivou, na ovom telefonu.
@Observable @MainActor final class NapredakMozgalica {
    static let deljeni = NapredakMozgalica()
    private var zvezde: [String: [Int]] = UserDefaults.standard.dictionary(forKey: "mozgalice") as? [String: [Int]] ?? [:]
    func zvezda(_ m: Mozgalica, _ nivo: Int) -> Int { let z = zvezde[m.rawValue] ?? []; return nivo < z.count ? z[nivo] : 0 }
    func reseno(_ m: Mozgalica) -> Int { (zvezde[m.rawValue] ?? []).count { $0 > 0 } }
    func zbir(_ m: Mozgalica) -> Int { (zvezde[m.rawValue] ?? []).reduce(0, +) }
    /// Uvek su otvorena tri nerešena nivoa, da jedan težak ne zaustavi igru.
    func otvoren(_ m: Mozgalica, _ nivo: Int) -> Bool { nivo < reseno(m) + 3 || zvezda(m, nivo) > 0 }
    func sledeci(_ m: Mozgalica) -> Int { (0..<100).first { zvezda(m, $0) == 0 } ?? 99 }
    func upisi(_ m: Mozgalica, _ nivo: Int, _ n: Int) {
        var z = zvezde[m.rawValue] ?? []; while z.count <= nivo { z.append(0) }
        z[nivo] = max(z[nivo], n); zvezde[m.rawValue] = z; UserDefaults.standard.set(zvezde, forKey: "mozgalice")
    }
}

/// Crtež mozgalice, 100 x 150 jedinica.
struct KoricaMozgalice: View {
    let m: Mozgalica
    var body: some View {
        Canvas { g, v in g.scaleBy(x: v.width / 100, y: v.width / 100); crtaj(Crtac(g: g)) }.aspectRatio(2 / 3, contentMode: .fit).accessibilityHidden(true)
    }
    private func crtaj(_ c: Crtac) {
        c.kv(0, 0, 100, 150, 0, m.svetla)
        switch m {
        case .izvuci:
            c.kv(8, 52, 78, 78, 5, 0x5B2A1A); c.kv(12, 56, 70, 70, 2, 0x3A1A10); c.kv(80, 79, 22, 13, 0, 0x3A1A10)
            for (x, y, w, h, f) in [(13.0, 57.0, 10.0, 33.0, 0x24418C), (25, 57, 33, 10, 0xF4B90A), (60, 57, 10, 21, 0x1B7A5A), (25, 69, 10, 21, 0x8FCBFF), (13, 92, 21, 10, 0x7BD0A4), (37, 92, 10, 33, 0xC5A0F0), (49, 92, 33, 10, 0x1F6F8F), (13, 104, 10, 21, 0xF6C9A8), (49, 104, 10, 21, 0xF4B90A), (61, 115, 21, 10, 0x24418C)] { c.kv(x, y, w, h, 2, UInt32(f)); if w > h { c.kv(x + 4, y, 1.6, h, 0, 0xFFFFFF, 0.5) } else { c.kv(x, y + 4, w, 1.6, 0, 0xFFFFFF, 0.5) } }
            c.kv(62, 80, 26, 11, 2, 0xD2441F); c.kv(66, 80, 1.6, 11, 0, 0xFFFFFF, 0.6); c.obl([(91, 80.5), (98, 85.5), (91, 90.5)], 0xFFF6E3)
        case .lavirint:
            c.kv(0, 44, 100, 106, 0, 0x17304F)
            var p = Path(); for (a, b) in [((10, 54), (90, 54)), ((10, 54), (10, 150)), ((90, 54), (90, 124)), ((10, 74), (42, 74)), ((58, 54), (58, 90)), ((26, 90), (74, 90)), ((74, 74), (74, 108)), ((26, 90), (26, 126)), ((42, 106), (58, 106)), ((42, 106), (42, 142)), ((58, 106), (58, 126)), ((58, 126), (90, 126))] as [((Int, Int), (Int, Int))] { p.move(to: .init(x: a.0, y: a.1)); p.addLine(to: .init(x: b.0, y: b.1)) }
            c.g.stroke(p, with: .color(Color(hex: 0xF9D8B0)), style: .init(lineWidth: 5, lineCap: .round))
            c.kr(50, 134, 13, 0xF4B90A, 0.25); c.kr(50, 134, 7, 0xF4B90A); c.kr(48, 133, 1, 0x14152B); c.kr(52.4, 133, 1, 0x14152B)
            for (x, y, f) in [(18.0, 82.0, 0xD2441F), (66, 100, 0x7BD0A4), (82, 64, 0xF07A5A)] { c.kv(x - 4, y - 5, 8, 10, 1, UInt32(f)); c.kv(x - 4, y - 3, 8, 1.2, 0, 0xFFFFFF, 0.7) }
        case .put:
            for r in 0..<9 { c.kv(0, 46 + Double(r) * 12, 100, 0.6, 0, 0xDDB37E) }
            var p = Path(); p.move(to: .init(x: 10, y: 72)); p.addCurve(to: .init(x: 62, y: 110), control1: .init(x: 24, y: 104), control2: .init(x: 40, y: 92)); c.g.stroke(p, with: .color(Color(hex: 0x2D3F8F)), style: .init(lineWidth: 4.5, lineCap: .round))
            for (x, y, u, f) in [(18.0, 44.0, 12.0, 0xD2441F), (15, 60, -20, 0x1B7A5A), (26, 79, 42, 0xF4B90A), (43, 88, 30, 0x24418C), (72, 122, 8, 0xD2441F), (83, 124, -14, 0x7BD0A4), (77, 110, 24, 0xF4B90A)] { var g = c.g; g.translateBy(x: x, y: y); g.rotate(by: .degrees(u)); let q = Crtac(g: g); q.kv(-6, -4.5, 12, 9, 1.4, UInt32(f)); q.kv(-3.6, -4.5, 1.4, 9, 0, 0xFFFFFF, 0.6) }
            c.kv(62, 112, 3.5, 28, 1, 0x7A4B26); c.kv(92, 112, 3.5, 28, 1, 0x7A4B26); c.kv(62, 130, 33.5, 11, 1, 0x9A6234)
        case .police:
            for (i, b) in [[0xD2441F, 0xF4B90A, 0xD2441F, 0x24418C], [0x24418C, 0x24418C, 0x24418C, 0x24418C], [0xF4B90A, 0xD2441F, 0xF4B90A]].enumerated() { for (r, f) in b.enumerated() { let x = 6 + Double(i) * 30.5 + Double((r * 7 + i) % 3) - 1, y = 126 - Double(r) * 14; c.kv(x, y, 27, 12.6, 2, UInt32(f)); c.kv(x + 4, y, 1.6, 12.6, 0, 0xFFFFFF, 0.55); c.kv(x + 21, y, 1.6, 12.6, 0, 0xFFFFFF, 0.55) } }
            c.kv(0, 139, 100, 11, 0, 0x14152B); var g = c.g; g.translateBy(x: 80, y: 66); g.rotate(by: .degrees(-9)); Crtac(g: g).kv(-13.5, -6, 27, 12.6, 2, 0xD2441F); Crtac(g: g).kv(-9, -6, 1.6, 12.6, 0, 0xFFFFFF, 0.55)
        }
    }
}

/// Ulaz: četiri mozgalice preko celog ekrana.
struct MozgaliceView: View {
    @Environment(\.dismiss) private var zatvori
    private var n: NapredakMozgalica { .deljeni }
    var body: some View {
        GeometryReader { g in
            let sirina = min((g.size.width - 48) / 2, (g.size.height - 230) / 3)
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    KrugDugme(ikonica: "chevron.left", opis: "Nazad") { zatvori() }
                    Spacer()
                    Label("\(Mozgalica.allCases.reduce(0) { $0 + n.zbir($1) })", systemImage: "star.fill").font(.naslov(20)).monospacedDigit().padding(.trailing, 12).accessibilityLabel("Zvezdica ukupno: \(Mozgalica.allCases.reduce(0) { $0 + n.zbir($1) })")
                }
                .padding(.horizontal, 6)
                Text("Mozgalice").font(.naslov(56)).tracking(-2.8).lineLimit(1).minimumScaleFactor(0.7).padding(.horizontal, 18)
                Spacer(minLength: 10)
                LazyVGrid(columns: [GridItem(.fixed(sirina), spacing: 12), GridItem(.fixed(sirina))], spacing: 14) {
                    ForEach(Mozgalica.allCases) { m in
                        NavigationLink { MozgaliceNivoiView(m: m) } label: {
                            VStack(alignment: .leading, spacing: 7) {
                                KoricaMozgalice(m: m).frame(width: sirina, height: sirina * 1.5)
                                    .overlay(alignment: .topLeading) { Text(m.naziv).font(.system(size: sirina * 0.135, weight: .heavy)).tracking(-0.6).lineLimit(2).padding(sirina * 0.08) }
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                HStack(spacing: 8) {
                                    GeometryReader { p in RoundedRectangle(cornerRadius: 3).fill(Color.tinta.opacity(0.18)).overlay(alignment: .leading) { RoundedRectangle(cornerRadius: 3).fill(Color.tinta).frame(width: p.size.width * Double(n.reseno(m)) / 100) } }.frame(height: 7)
                                    Text("\(n.reseno(m))/100").font(.tekst(14, .bold)).monospacedDigit().fixedSize()
                                }
                            }
                            .accessibilityElement(children: .ignore).accessibilityLabel("\(m.naziv), rešeno \(n.reseno(m)) od 100")
                        }
                        .buttonStyle(BezPrigusenja())
                    }
                }
                .frame(maxWidth: .infinity)
                Spacer(minLength: 10)
            }
        }
        .foregroundStyle(Color.tinta).environment(\.colorScheme, .light)
        .background(Color.zuta.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar).toolbar(.hidden, for: .tabBar)
    }
}

/// Sto nivoa kao sto knjiga na dvadeset polica.
struct MozgaliceNivoiView: View {
    @Environment(\.dismiss) private var zatvori
    let m: Mozgalica
    @State private var igram: Int?
    private var n: NapredakMozgalica { .deljeni }
    var body: some View {
        let boja = Color(hex: m.svetla), sada = n.sledeci(m)
        GeometryReader { g in
            ScrollViewReader { s in
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        KoricaMozgalice(m: m).frame(width: g.size.width, height: g.size.width * 1.5).frame(height: g.size.width * 1.04 + g.safeAreaInsets.top, alignment: .bottom).clipped()
                        VStack(alignment: .leading, spacing: 8) {
                            Text(m.naziv).font(.naslov(46)).tracking(-2.2).lineLimit(1).minimumScaleFactor(0.6)
                            Text(m.opis).font(.tekst(18, .medium)).fixedSize(horizontal: false, vertical: true)
                            Button("Igraj nivo \(sada + 1)") { igram = sada }.buttonStyle(.zuto).padding(.top, 8)
                        }
                        .padding(18)
                        ForEach(0..<20, id: \.self) { red in
                            VStack(spacing: 0) {
                                HStack(alignment: .bottom, spacing: 6) { ForEach(red * 5..<red * 5 + 5, id: \.self) { knjiga($0, boja, sada) } }.padding(.horizontal, 18).padding(.top, 22)
                                Color.black.opacity(0.55).frame(height: 7)
                            }
                            .id(red)
                        }
                    }
                    .padding(.bottom, 40)
                }
                .ignoresSafeArea(edges: .top)
                .onChange(of: igram) { _, i in if i == nil, sada >= 10 { s.scrollTo(n.sledeci(m) / 5, anchor: .center) } }
            }
        }
        .foregroundStyle(.white).environment(\.colorScheme, .dark)
        .background(Color(hex: m.tamna).ignoresSafeArea())
        .overlay(alignment: .topLeading) { KrugDugme(ikonica: "chevron.left", opis: "Nazad") { zatvori() }.background(.white, in: Circle()).environment(\.colorScheme, .light).padding(.leading, 12) }
        .statusBarHidden().toolbar(.hidden, for: .navigationBar).toolbar(.hidden, for: .tabBar)
        .fullScreenCover(item: Binding(get: { igram.map { Nivo(id: $0) } }, set: { igram = $0?.id })) { MozgalicaIgraView(m: m, nivo: $0.id) }
    }
    private struct Nivo: Identifiable { let id: Int }

    private func knjiga(_ i: Int, _ boja: Color, _ sada: Int) -> some View {
        let z = n.zvezda(m, i), otvoren = n.otvoren(m, i), h: CGFloat = [92, 82, 100, 86, 96][(i * 3 + i / 5) % 5] + (i == sada ? 14 : 0)
        let f = i == sada ? Color.zuta : z > 0 ? boja : otvoren ? .white : .white.opacity(0.12)
        return Button { igram = i } label: {
            VStack(spacing: 0) {
                VStack(spacing: 3) { ForEach(0..<2, id: \.self) { _ in Color.tinta.opacity(0.3).frame(height: 1.5) } }.padding(.top, 9)
                Spacer(minLength: 0)
                if otvoren { Text("\(i + 1)").font(.naslov(25)).tracking(-1).monospacedDigit().foregroundStyle(Color.tinta) } else { Image(systemName: "lock.fill").font(.system(size: 15, weight: .bold)).foregroundStyle(.white.opacity(0.6)) }
                Spacer(minLength: 0)
                HStack(spacing: 1) { ForEach(0..<3, id: \.self) { k in Image(systemName: "star.fill").font(.system(size: 11, weight: .bold)).foregroundStyle(k < z ? Color.tinta : Color.tinta.opacity(otvoren ? 0.16 : 0)) } }.padding(.bottom, 8)
            }
            .frame(maxWidth: .infinity).frame(height: h).background(f, in: UnevenRoundedRectangle(topLeadingRadius: 6, topTrailingRadius: 6))
        }
        .buttonStyle(BezPrigusenja()).disabled(!otvoren)
        .accessibilityLabel("Nivo \(i + 1)" + (z > 0 ? ", zvezdica: \(z)" : otvoren ? "" : ", zaključan"))
    }
}

/// Ono što okvir i igra dele: broj poteza, pomoć i vraćanje.
@Observable @MainActor final class MozgalicaTok {
    var potezi = 0
    var pomoc = 0
    var vrati = 0
    var koriscenaPomoc = false
    var kraj: Int?
    func gotovo(_ z: Int) { guard kraj == nil else { return }; kraj = koriscenaPomoc ? 1 : z }
}

/// Okvir svake partije: nivo, potezi, pomoć, ispočetka i kraj sa zvezdicama.
struct MozgalicaIgraView: View {
    @Environment(\.dismiss) private var zatvori
    let m: Mozgalica
    @State var nivo: Int
    @State private var tok = MozgalicaTok()
    @State private var pokusaj = 0

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                KrugDugme(ikonica: "xmark", opis: "Zatvori") { zatvori() }
                Text("\(nivo + 1)").font(.naslov(34)).tracking(-1.4).monospacedDigit().padding(.leading, 6).accessibilityLabel("Nivo \(nivo + 1)")
                Spacer()
                if m == .izvuci || m == .police { Text("\(tok.potezi)").font(.naslov(24)).monospacedDigit().contentTransition(.numericText()).foregroundStyle(.white.opacity(0.85)).padding(.trailing, 6).accessibilityLabel("Potezi: \(tok.potezi)") }
                if m != .lavirint { KrugDugme(ikonica: "arrow.uturn.backward", opis: "Vrati potez") { tok.vrati += 1 } }
                KrugDugme(ikonica: "arrow.counterclockwise", opis: "Ispočetka") { iznova() }
                KrugDugme(ikonica: "lightbulb.fill", opis: "Pomoć, donosi najviše jednu zvezdicu") { tok.koriscenaPomoc = true; tok.pomoc += 1 }
            }
            .padding(.horizontal, 8)
            Group {
                switch m {
                case .izvuci: IzvuciView(nivo: nivo, tok: tok)
                case .lavirint: LavirintView(nivo: nivo, tok: tok)
                case .put: PutView(nivo: nivo, tok: tok)
                case .police: RazvrstajView(nivo: nivo, tok: tok)
                }
            }
            .id("\(nivo)-\(pokusaj)").frame(maxWidth: .infinity, maxHeight: .infinity).allowsHitTesting(tok.kraj == nil)
        }
        .overlay { if let z = tok.kraj { kraj(z) } }
        .foregroundStyle(.white).environment(\.colorScheme, .dark)
        .background(Color(hex: m.tamna).ignoresSafeArea())
        .statusBarHidden()
        .onChange(of: tok.kraj) { _, z in if let z { NapredakMozgalica.deljeni.upisi(m, nivo, z); Zvuk.pusti(z == 3 ? .pobeda : .tacno, jacina: 0.4) } }
        .sensoryFeedback(.success, trigger: tok.kraj) { _, n in n != nil }
    }
    private func iznova() { tok = MozgalicaTok(); pokusaj += 1 }

    private func kraj(_ z: Int) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .bottom, spacing: 10) { ForEach(0..<3, id: \.self) { ZvezdaKraja(puna: $0 < z, redni: $0) } }.frame(maxWidth: .infinity)
            VStack(alignment: .leading, spacing: 4) {
                Text(z == 3 ? "Savršeno!" : z == 2 ? "Bravo!" : "Rešeno!").font(.naslov(44)).tracking(-2)
                Text(poruka(z)).font(.tekst(18, .medium)).fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 10) {
                if nivo < 99 { Button("Sledeći nivo") { nivo += 1; iznova() }.buttonStyle(.primarno) } else { Button("Nazad na police") { zatvori() }.buttonStyle(.primarno) }
                Button { iznova() } label: { Image(systemName: "arrow.counterclockwise").font(.system(size: 20, weight: .bold)).foregroundStyle(Color.tinta).frame(width: 56, height: 56).background(Color.tinta.opacity(0.12), in: RoundedRectangle(cornerRadius: 15)) }.accessibilityLabel("Igraj ponovo")
            }
        }
        .padding(22).foregroundStyle(Color.tinta).environment(\.colorScheme, .light)
        .background(Color.zuta, in: UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous))
        .background(alignment: .bottom) { Color.zuta.frame(height: 60).offset(y: 50) }
        .frame(maxHeight: .infinity, alignment: .bottom)
        .background { Color.black.opacity(0.35).ignoresSafeArea() }
        .transition(.move(edge: .bottom)).accessibilityAddTraits(.isModal)
    }
    private func poruka(_ z: Int) -> String {
        let n = Mozgalica.nivoi, p = "\(tok.potezi) \(Jezik.oblik(tok.potezi, "potez", "poteza", "poteza"))"
        if tok.koriscenaPomoc { return "Uz pomoć. Bez nje možeš do tri zvezdice." }
        switch m {
        case .izvuci: return z == 3 ? "Gotovo za \(p)." : "Gotovo za \(p), a može i za \(n.izvuci[nivo].n)."
        case .police: return z == 3 ? "Gotovo za \(p)." : "Gotovo za \(p), a može i za \(n.police[nivo].n)."
        case .lavirint: return z == 3 ? "Našao se skoro najkraći put." : "Koraka: \(tok.potezi). Najkraći put ima \(n.lavirint[nivo].n)."
        case .put: return "U kutiji: \(tok.potezi) od \(n.put[nivo].broj)."
        }
    }
}

private struct ZvezdaKraja: View {
    let puna: Bool, redni: Int
    @Environment(\.accessibilityReduceMotion) private var bezPokreta
    @State private var tu = false
    var body: some View {
        Image(systemName: "star.fill").font(.system(size: redni == 1 ? 82 : 62, weight: .black)).foregroundStyle(puna ? Color.tinta : Color.tinta.opacity(0.15))
            .rotationEffect(.degrees(Double(redni - 1) * 10)).scaleEffect(tu || bezPokreta ? 1 : 0.2)
            .onAppear { withAnimation(.spring(duration: 0.45, bounce: 0.55).delay(0.12 * Double(redni))) { tu = true } }.accessibilityHidden(!puna).accessibilityLabel("Zvezdica")
    }
}
