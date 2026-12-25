import SwiftUI

/// Letnja noć u dvorištu: sijalice na žici, konfete i siluete društva.
struct Dvoriste: View {
    @Environment(\.accessibilityReduceMotion) private var bezPokreta
    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 20, paused: bezPokreta)) { t in
            Canvas { g, v in
                let c = Crtac(g: g), w = v.width, h = v.height, s = t.date.timeIntervalSinceReferenceDate, boje: [UInt32] = [0xF4B90A, 0xF07A5A, 0x7BD0A4, 0x8FCBFF, 0xF29AC0]
                c.kv(0, 0, w, h, 0, 0x2A1F5C)
                for i in 0..<34 { c.kr(Crtac.sum(i) * w, Crtac.sum(i, 1) * h * 0.7, 1.4, 0xFFFFFF, 0.55) }
                for red in 0..<2 {
                    let y0 = h * 0.09 + Double(red) * h * 0.075, pad = 34.0, n = max(6, Int(w / 52)); var p = Path()
                    for k in 0...40 { let u = Double(k) / 40, y = y0 + sin(u * .pi * 2 + Double(red) * 1.6) * 10 + 4 * pad * u * (1 - u); k == 0 ? p.move(to: CGPoint(x: 0, y: y)) : p.addLine(to: CGPoint(x: w * u, y: y)) }
                    g.stroke(p, with: .color(Color(hex: 0x15103A)), lineWidth: 2.5)
                    for k in 0..<n { let u = (Double(k) + 0.5) / Double(n), y = y0 + sin(u * .pi * 2 + Double(red) * 1.6) * 10 + 4 * pad * u * (1 - u) + 8, a = 0.65 + 0.35 * sin(s * 1.6 + Double(k * 2 + red)); c.kr(w * u, y, 15, boje[(k + red) % 5], 0.16 * a); c.kr(w * u, y, 6.5, boje[(k + red) % 5], a) }
                }
                for i in 0..<22 { let pad = (Crtac.sum(i, 5) * h + s * (16 + Crtac.sum(i, 6) * 22)).truncatingRemainder(dividingBy: h), x = Crtac.sum(i, 7) * w + sin(s + Double(i)) * 9; var k = g; k.translateBy(x: x, y: pad); k.rotate(by: .radians(s * 1.4 + Double(i))); k.fill(Path(CGRect(x: -4, y: -2.5, width: 8, height: 5)), with: .color(Color(hex: boje[i % 5]).opacity(0.75))) }
                c.kv(0, h - 26, w, 26, 0, 0x15103A)
                for i in 0..<Int(w / 44) + 1 { let x = Double(i) * 44 + 18, vis = 52 + Crtac.sum(i, 9) * 24, sk = bezPokreta ? 0 : abs(sin(s * 2.4 + Double(i) * 1.3)) * 5; c.kv(x - 15, h - vis * 0.62 - sk, 30, vis, 13, 0x15103A); c.kr(x, h - vis * 0.62 - 9 - sk, 11, 0x15103A); if i % 3 == 1 { c.obl([(x + 10, h - vis * 0.5 - sk), (x + 24, h - vis - 16 - sk), (x + 29, h - vis - 13 - sk), (x + 16, h - vis * 0.4 - sk)], 0x15103A) } }
            }
        }
        .ignoresSafeArea().accessibilityHidden(true)
    }
}

struct ZurkaView: View {
    let soba: SobaDrustva<Zurka>
    @State private var moj: Int?
    private var j: Zurka.Javno { soba.javno! }
    private var ja: Int { soba.mojeMesto }
    private var voditelj: Bool { soba.domacin }
    /// Iste boje su na vebu (src/app/zurka/Gost.tsx).
    static let boje: [UInt32] = [0xF4B90A, 0xF07A5A, 0x7BD0A4, 0x8FCBFF]
    private var red: [Int] { j.poeni.keys.sorted { (j.poeni[$0]!, $1) > (j.poeni[$1]!, $0) } }

    var body: some View {
        Group { if voditelj { ekran } else { dugmad } }
            .foregroundStyle(.white).frame(maxWidth: .infinity, maxHeight: .infinity).background(Dvoriste())
            .onAppear { if voditelj { Okretanje.dozvoli(true) } }.onDisappear { if voditelj { Okretanje.dozvoli(false) } }
            .onChange(of: j.faza) { _, _ in
                if j.korak == .pitanje { moj = nil }
                if voditelj { Zvuk.pusti(j.korak == .kraj ? .pobeda : j.korak == .odgovor ? .osvojeno : .noviKrug, jacina: 0.5) } else if j.korak == .odgovor { Zvuk.pusti((j.dobitak[ja] ?? 0) > 0 ? .tacno : .netacno, jacina: 0.4) }
            }
    }

    // MARK: Veliki ekran

    private var ekran: some View {
        GeometryReader { g in
            let siroko = g.size.width > g.size.height
            VStack(spacing: siroko ? 10 : 16) {
                HStack(spacing: 14) {
                    if let r = j.rok, j.korak == .pitanje { Odbrojavanje(rok: r) }
                    Spacer()
                    if j.korak != .kraj { Text("\(j.broj) od \(j.ukupno)").font(.naslov(20)) }
                    Button { Okretanje.okreni(polozeno: !siroko) } label: { Image(systemName: siroko ? "rectangle.portrait" : "rectangle").font(.system(size: 21, weight: .bold)).frame(width: 44, height: 44) }.accessibilityLabel(siroko ? "Uspravi ekran" : "Okreni ekran za TV")
                }
                .frame(height: 44).padding(.leading, 56)
                switch j.korak {
                case .pitanje, .odgovor:
                    Text(j.pitanje).font(.naslov(siroko ? 32 : 30)).tracking(-1).multilineTextAlignment(.center).lineLimit(5).minimumScaleFactor(0.5).frame(maxWidth: .infinity, maxHeight: .infinity)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: siroko ? 2 : 1), spacing: 10) { ForEach(j.opcije.indices, id: \.self) { i in ponuda(i, siroko ? 58 : 64) } }
                    if j.korak == .pitanje { lica(siroko ? 34 : 44) } else { vodeci(siroko) }
                case .kraj: postolje(siroko)
                }
            }
            .padding(.horizontal, 16).padding(.bottom, siroko ? 6 : 26)
        }
    }
    private func ponuda(_ i: Int, _ h: Double) -> some View {
        let otk = j.korak == .odgovor, da = j.tacan == i
        return HStack(spacing: 12) {
            Text(["A", "B", "C", "D", "E", "F"][i]).font(.naslov(24)); Text(j.opcije[i]).font(.tekst(20, .bold)).lineLimit(2).minimumScaleFactor(0.6); Spacer(minLength: 0)
            if otk { if da { Image(systemName: "checkmark").font(.system(size: 22, weight: .black)) }; Text("\(j.glasovi[i])").font(.naslov(26)).monospacedDigit() }
        }
        .foregroundStyle(Color.tinta).padding(.horizontal, 16).frame(maxWidth: .infinity).frame(height: h).background(Color(hex: Self.boje[i % 4]), in: RoundedRectangle(cornerRadius: 15)).opacity(otk && !da ? 0.5 : 1).accessibilityElement(children: .combine)
    }
    private func lica(_ v: Double) -> some View {
        HStack(spacing: 8) { ForEach(red.sorted().prefix(9), id: \.self) { m in AvatarSlika(avatar: soba.avatar(m), velicina: v).opacity(j.odgovorili.contains(m) ? 1 : 0.35).overlay(Circle().strokeBorder(j.odgovorili.contains(m) ? Color.zuta : .clear, lineWidth: 3)) } }
            .frame(height: 56).accessibilityElement(children: .ignore).accessibilityLabel("Odgovorilo \(j.odgovorili.count) od \(j.poeni.count)")
    }
    private func vodeci(_ siroko: Bool) -> some View {
        HStack(spacing: 10) {
            ForEach(red.prefix(3), id: \.self) { m in HStack(spacing: 7) { AvatarSlika(avatar: soba.avatar(m), velicina: 36); VStack(alignment: .leading, spacing: 0) { Text(soba.ime(m)).font(.tekst(14, .bold)).lineLimit(1); Text("\(j.poeni[m] ?? 0)").font(.naslov(17)).monospacedDigit() } }.frame(maxWidth: .infinity) }
            Button { soba.posalji(PotezDrustva(broj: -1), faza: j.faza) } label: { Image(systemName: "arrow.right").font(.system(size: 20, weight: .black)).foregroundStyle(Color.tinta).frame(width: 52, height: 52).background(Color.zuta, in: RoundedRectangle(cornerRadius: 14)) }.accessibilityLabel("Sledeće pitanje")
        }
        .frame(height: 56)
    }
    private func postolje(_ siroko: Bool) -> some View {
        let r = Array(red.prefix(3)), poredak = r.count == 3 ? [1, 0, 2] : Array(r.indices), visine = siroko ? [92.0, 64, 44] : [190.0, 132, 90]
        return VStack(spacing: 10) {
            Text("\(soba.ime(r[0])) vlada žurkom!").font(.naslov(siroko ? 34 : 46)).tracking(-1.8).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.6).padding(.top, siroko ? 0 : 70)
            Spacer(minLength: 0)
            HStack(alignment: .bottom, spacing: 6) {
                ForEach(poredak, id: \.self) { i in
                    VStack(spacing: 6) {
                        AvatarSlika(avatar: soba.avatar(r[i]), velicina: siroko ? 46 : 74); Text(soba.ime(r[i])).font(.tekst(16, .bold)).lineLimit(1)
                        VStack(spacing: 0) { Text("\(i + 1)").font(.naslov(siroko ? 26 : 44)); Text("\(j.poeni[r[i]] ?? 0)").font(.tekst(16, .heavy)).monospacedDigit() }.foregroundStyle(Color.tinta).frame(maxWidth: .infinity).frame(height: visine[i]).background(Color(hex: Self.boje[i]), in: UnevenRoundedRectangle(topLeadingRadius: 14, topTrailingRadius: 14))
                    }
                }
            }
            .frame(maxWidth: 480)
            Button("Još jedna runda") { soba.zapocni() }.buttonStyle(.zuto).frame(maxWidth: 480)
        }
    }

    // MARK: Telefon igrača

    private var dugmad: some View {
        VStack(spacing: 12) {
            HStack { Spacer(); Text("\(j.poeni[ja] ?? 0)").font(.naslov(26)).monospacedDigit().contentTransition(.numericText()) }.frame(height: 44).padding(.horizontal, 6)
            if j.korak == .pitanje, moj == nil, !j.odgovorili.contains(ja) {
                Text(j.pitanje).font(.naslov(22)).tracking(-0.5).multilineTextAlignment(.center).lineLimit(4).minimumScaleFactor(0.6).frame(minHeight: 70)
                ForEach(j.opcije.indices, id: \.self) { i in
                    Button { moj = i; Zvuk.pusti(.slovoDa, jacina: 0.3); soba.posalji(PotezDrustva(broj: i), faza: j.faza) } label: { VStack(spacing: 2) { Text(["A", "B", "C", "D", "E", "F"][i]).font(.naslov(34)); Text(j.opcije[i]).font(.tekst(18, .bold)).lineLimit(2).minimumScaleFactor(0.6) }.foregroundStyle(Color.tinta).frame(maxWidth: .infinity, maxHeight: .infinity).background(Color(hex: Self.boje[i % 4]), in: RoundedRectangle(cornerRadius: 22)) }.buttonStyle(BezPrigusenja())
                }
            } else {
                let d = j.dobitak[ja] ?? 0, mesto = (red.firstIndex(of: ja) ?? 0) + 1
                Spacer()
                Text(j.korak == .pitanje ? "Zapisano" : j.korak == .kraj ? "\(mesto). mesto" : d > 0 ? "+\(d)" : "Nije to").font(.naslov(68)).tracking(-3).lineLimit(1).minimumScaleFactor(0.5)
                Text(j.korak == .pitanje ? "Čekaju se ostali." : j.korak == .kraj ? "Osvojeno: \(j.poeni[ja] ?? 0)" : (j.niz[ja] ?? 0) >= 3 ? "\(j.niz[ja]!) zaredom!" : "Trenutno \(mesto). mesto").font(.tekst(20, .semibold))
                Spacer(); Spacer()
            }
        }
        .padding(.horizontal, 14).padding(.bottom, 12)
    }
}
