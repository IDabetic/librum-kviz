import SwiftUI

/// Svaka tema ima svoju scenu, 100 x 150 jedinica: ista je korica na polici i živa slika na vrhu teme.
struct ScenaTeme: View {
    let id: String
    /// Živa scena se kreće; na polici stoji.
    var ziva = false
    @Environment(\.accessibilityReduceMotion) private var bezPokreta

    /// (podloga scene, tamna boja ekrana teme na kojoj beo tekst prolazi AA)
    private static let boje: [String: (UInt32, UInt32)] = [
        "tema-muzika": (0xF07A5A, 0x7A2440), "tema-film i tv": (0x24183F, 0x3B1F5E), "tema-sport": (0x8FCBFF, 0x14573A), "tema-geografija": (0xF6C9A8, 0x1C5670),
        "tema-istorija": (0xF9C97A, 0x7A4420), "tema-ličnosti": (0x1F5C55, 0x14423D), "tema-jezik": (0xF4B90A, 0x2D3F8F), "tema-nauka": (0x1E2A63, 0x27357E), "tema-priroda": (0xBFE3D5, 0x1E5238),
        "tema-kultura": (0xA62B26, 0x7A1D1A), "tema-religija i mitologija": (0x39306E, 0x2C2558), "tema-hrana i piće": (0xFFE3A6, 0x8A3A1C), "tema-tehnika": (0x0E3B3A, 0x0B3231),
        "zanr-Domaći": (0xBDE4F5, 0x2F5E34), "zanr-Drama": (0x7A1D2B, 0x5B1420), "zanr-Fantastika": (0x4A3A9A, 0x33276E), "zanr-Horor": (0x1D2236, 0x171B2C), "zanr-Istorijski": (0xF6C9A8, 0x6B3A22),
        "zanr-Krimi": (0xD9D2BC, 0x3A3F55), "zanr-Ljubavni": (0xF7A9B8, 0x8E2447), "zanr-Triler": (0x14202E, 0x1B2B3E),
        "opste": (0x8FCBFF, 0x24418C), "knjige": (0xF9D8B0, 0x1B5C49), "slikari": (0xFFF1D6, 0x9A3A1E), "slikari-tesko": (0x24347A, 0x1D2A66), "tesko": (0x3A1020, 0x5A1730), "dnevni": (0xD2441F, 0x8E2A12),
    ]
    static func boja(_ id: String) -> UInt32 { boje[id]?.0 ?? 0x24347A }
    static func tamna(_ id: String) -> UInt32 { boje[id]?.1 ?? 0x24347A }

    var body: some View {
        if ziva, !bezPokreta { TimelineView(.animation(minimumInterval: 1 / 30)) { platno($0.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 3600)) } } else { platno(1.3) }
    }
    private func platno(_ t: Double) -> some View {
        Canvas { g, v in
            var k = g; k.scaleBy(x: v.width / 100, y: v.width / 100)
            let c = Crtac(g: k); c.kv(0, 0, 100, 150, 0, Self.boja(id)); crtaj(c, t)
        }
        .aspectRatio(2 / 3, contentMode: .fit).accessibilityHidden(true)
    }

    private func linija(_ c: Crtac, _ t: [(Double, Double)], _ s: Double, _ f: UInt32, _ a: Double = 1) {
        var p = Path(); p.addLines(t.map { CGPoint(x: $0.0, y: $0.1) }); c.g.stroke(p, with: .color(Color(hex: f).opacity(a)), style: .init(lineWidth: s, lineCap: .round, lineJoin: .round))
    }
    private func krug(_ c: Crtac, _ x: Double, _ y: Double, _ r: Double, _ s: Double, _ f: UInt32, _ a: Double = 1) { c.g.stroke(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)), with: .color(Color(hex: f).opacity(a)), lineWidth: s) }
    private func slovo(_ c: Crtac, _ s: String, _ x: Double, _ y: Double, _ v: Double, _ f: UInt32, serif: Bool = false) { c.g.draw(Text(s).font(.system(size: v, weight: .black, design: serif ? .serif : .default)).foregroundStyle(Color(hex: f)), at: CGPoint(x: x, y: y)) }
    private func okreni(_ c: Crtac, _ x: Double, _ y: Double, _ u: Double) -> Crtac { var g = c.g; g.translateBy(x: x, y: y); g.rotate(by: .degrees(u)); return Crtac(g: g) }
    private func brda(_ c: Crtac, _ t: [(Double, Double)], _ f: UInt32) { c.brdo(CGSize(width: 100, height: 150), t, f) }
    private func nota(_ c: Crtac, _ x: Double, _ y: Double, _ k: Double, _ f: UInt32) { c.el(x, y, 4.4 * k, 3.4 * k, f); c.kv(x + 3 * k, y - 17 * k, 1.8 * k, 17 * k, 0, f); c.obl([(x + 3 * k, y - 17 * k), (x + 12 * k, y - 12 * k), (x + 12 * k, y - 7 * k), (x + 3 * k, y - 12 * k)], f) }
    private func knjiga(_ c: Crtac, _ x: Double, _ dno: Double, _ w: Double, _ h: Double, _ f: UInt32) { c.kv(x, dno - h, w, h, 1.2, f); c.kv(x, dno - h + 4, w, 1.4, 0, 0xFFFFFF, 0.55); c.kv(x, dno - h + 7, w, 1.4, 0, 0xFFFFFF, 0.55) }

    private func crtaj(_ c: Crtac, _ t: Double) {
        let crna: UInt32 = 0x14152B, krem: UInt32 = 0xFFF6E3, zuta: UInt32 = 0xF4B90A
        switch id {
        case "tema-muzika":
            c.kr(50, 92, 62, 0xF58F6E); c.kr(50, 92, 50, 0xF9A583)
            c.kv(6, 62, 88, 80, 7, 0x7A2440); c.kv(6, 134, 88, 10, 4, 0x5B1730)
            c.kr(43, 98, 31, 0x14152B); for r in [27.0, 23, 19, 15] { krug(c, 43, 98, r, 0.6, 0x4A4C66) }
            let p = okreni(c, 43, 98, t * 70); p.kr(0, 0, 11, zuta); p.kv(-1, -9.5, 2, 6, 1, 0xD2441F); p.obl([(-3, -30), (3, -30), (1.4, -13), (-1.4, -13)], 0xFFFFFF, 0.28); p.obl([(-3, 30), (3, 30), (1.4, 13), (-1.4, 13)], 0xFFFFFF, 0.28); c.kr(43, 98, 2, krem)
            c.kr(84, 72, 6.5, krem); c.kr(84, 72, 3, crna); linija(c, [(84, 72), (83, 103), (66 + sin(t * 1.4) * 0.7, 111)], 3, krem); c.kv(61, 108, 9, 6, 1.5, crna)
            for i in 0..<4 { c.kr(80 + Double(i % 2) * 8, 122 + Double(i / 2) * 8, 2.3, i == 0 ? zuta : 0xF58F6E) }
            for (i, x) in [12.0, 32, 74, 90].enumerated() { let f = (t * 0.22 + Double(i) * 0.27).truncatingRemainder(dividingBy: 1); var q = c.g; q.opacity = 1 - f; nota(Crtac(g: q), x + sin(t * 2 + Double(i)) * 3, 62 - f * 34, 0.8, i % 2 == 0 ? krem : 0x7A2440) }
        case "tema-film i tv":
            c.obl([(76, 118), (2, 44), (2, 100)], 0xFFE9A8, 0.75 + sin(t * 19) * 0.08); c.kv(0, 40, 5, 64, 1, krem)
            c.kv(66, 106, 26, 20, 3, 0x7A5BD0); let a = okreni(c, 74, 98, t * 90), b = okreni(c, 90, 96, t * 90)
            for (k, r) in [(a, 10.0), (b, 8.0)] { k.kr(0, 0, r, crna); for i in 0..<5 { let u = Double(i) * 1.2566; k.kr(cos(u) * r * 0.55, sin(u) * r * 0.55, r * 0.2, 0x7A5BD0) } }
            c.kv(60, 112, 8, 8, 1, zuta); linija(c, [(78, 126), (70, 150)], 3, crna); linija(c, [(80, 126), (90, 150)], 3, crna)
            c.obl([(8, 112), (42, 112), (37, 150), (13, 150)], 0xD2441F); for i in 0..<3 { let x = 11 + Double(i) * 11; c.obl([(x, 112), (x + 5.5, 112), (x + 5.2, 150), (x + 1.6, 150)], krem) }
            for i in 0..<9 { c.kr(10 + Double(i % 5) * 7.4, 110 - Double(i / 5) * 6 - Crtac.sum(i) * 4, 5, i % 3 == 0 ? 0xFFE3A6 : krem) }
        case "tema-sport":
            c.kv(0, 60, 100, 40, 0, 0x5D7FB0); for i in 0..<70 { let u = abs(sin(t * 3 + Double(i % 14) * 0.45)); c.kr(4 + Double(i % 14) * 7.1, 66 + Double(i / 14) * 7 - u * 1.8, 2.6, [0xD2441F, krem, zuta, 0x24418C, 0xF2C09A][(i * 7) % 5]) }
            c.kv(0, 98, 100, 52, 0, 0x2F9B5F); for i in 0..<3 { c.kv(Double(i) * 36 - 6, 98, 18, 52, 0, 0x37AD6C) }; linija(c, [(0, 108), (100, 108)], 1, 0xFFFFFF); krug(c, 50, 150, 26, 1.2, 0xFFFFFF)
            for x in [26.0, 74] { c.kv(x - 1, 80, 2, 29, 0, 0xFFFFFF) }; c.kv(25, 79, 50, 2, 0, 0xFFFFFF); for i in 1..<8 { linija(c, [(26 + Double(i) * 6, 81), (26 + Double(i) * 6, 108)], 0.3, 0xFFFFFF, 0.7) }; for i in 1..<5 { linija(c, [(26, 81 + Double(i) * 5.4), (74, 81 + Double(i) * 5.4)], 0.3, 0xFFFFFF, 0.7) }
            let f = abs(sin(t * 2.4)), y = 134 - f * 40; c.el(50, 141, 11 - f * 5, 2.4, 0x1F6E43); let l = okreni(c, 50, y, t * 90); l.kr(0, 0, 11, 0xFFFFFF); l.kr(0, 0, 3.8, crna); for i in 0..<5 { let u = Double(i) * 1.2566; l.kr(cos(u) * 9, sin(u) * 9, 2.7, crna) }; krug(c, 50, y, 11, 0.7, crna)
        case "tema-geografija":
            c.kr(50, 92, 44, 0xF9D8B0); krug(c, 50, 92, 38, 3, 0xC98A2C); c.kr(50, 92, 32, 0x2B86C5)
            var g = c.g; g.clip(to: Path(ellipseIn: CGRect(x: 18, y: 60, width: 64, height: 64))); let z = Crtac(g: g), s = (t * 7).truncatingRemainder(dividingBy: 110)
            for d in [-110.0, 0, 110] { let x = d + s; z.el(x + 10, 78, 14, 10, 0x4FA36B); z.el(x + 18, 90, 7, 13, 0x4FA36B); z.el(x + 20, 108, 8, 12, 0x5DB87A); z.el(x + 62, 76, 20, 9, 0x4FA36B); z.el(x + 56, 98, 10, 15, 0xE2B65A); z.el(x + 82, 92, 9, 9, 0x5DB87A); z.el(x + 88, 112, 9, 6, 0xE2B65A) }
            z.kr(38, 78, 26, 0xFFFFFF, 0.1); c.kv(47, 128, 6, 12, 0, 0xC98A2C); c.kv(30, 139, 40, 6, 3, 0x8A5A1E)
            let av = okreni(c, 50 + cos(t * 0.5) * 42, 92 + sin(t * 0.5) * 42, t * 28.65 + 90); av.obl([(-7, 0), (7, -2), (8, 0), (7, 2)], 0xFFFFFF); av.obl([(-1, 0), (-5, -7), (-2, -7), (4, 0)], 0xD2441F); av.obl([(-1, 0), (-5, 7), (-2, 7), (4, 0)], 0xD2441F)
        case "tema-istorija":
            c.kr(50, 74, 26, 0xFFE9B8); brda(c, [(0, 0.74), (0.3, 0.68), (0.7, 0.75), (1, 0.69)], 0xE8A04E); c.kv(0, 128, 100, 22, 0, 0xC9742F)
            c.obl([(12, 74), (50, 54), (88, 74)], krem); c.obl([(26, 71), (50, 59), (74, 71)], 0xE0C79A); c.kv(12, 74, 76, 5, 0, 0xF1DDB4)
            for i in 0..<5 { let x = 16 + Double(i) * 15.4; c.kv(x, 82, 7, 40, 0, krem); c.kv(x + 2, 82, 1, 40, 0, 0xD9BE8C); c.kv(x + 4.4, 82, 1, 40, 0, 0xD9BE8C); c.kv(x - 1.4, 79, 9.8, 3.4, 0.6, krem); c.kv(x - 1.4, 121, 9.8, 3.4, 0.6, krem) }
            c.kv(10, 124, 80, 4, 0, 0xF1DDB4); c.kv(6, 128, 88, 5, 0, 0xE0C79A)
            for x in [9.0, 91] { c.kv(x - 1.5, 116, 3, 28, 0, 0x5B3420); c.kv(x - 4, 112, 8, 5, 1, 0x5B3420); let h = 12 + sin(t * 9 + x) * 2.5; c.obl([(x - 4, 112), (x + sin(t * 7) * 1.5, 112 - h), (x + 4, 112)], 0xE2573A); c.obl([(x - 2, 112), (x, 112 - h * 0.6), (x + 2, 112)], zuta) }
        case "tema-ličnosti":
            for i in 0..<9 { c.kv(Double(i) * 12, 0, 5, 150, 0, 0x1B524C) }; c.kv(0, 136, 100, 14, 0, 0x5B3420)
            for (i, (x, y, k)) in [(28.0, 74.0, 0.9), (74, 70, 0.76), (30, 118, 0.62), (72, 112, 0.98)].enumerated() {
                let r = okreni(c, x, y, sin(t * 0.9 + Double(i) * 2) * 1.6), w = 32 * k, h = 38 * k; r.kv(-w / 2 - 3, -h / 2 - 3, w + 6, h + 6, 2, 0xC98A2C); r.kv(-w / 2, -h / 2, w, h, 1, [0xF6C9A8, 0xC5D4EF, 0xBFE3D5, 0xF4B90A][i])
                var g = r.g; g.clip(to: Path(CGRect(x: -w / 2, y: -h / 2, width: w, height: h))); let o = Crtac(g: g); o.kv(-12 * k, 8 * k, 24 * k, 20 * k, 8 * k, [0x24347A, 0x7A1F3D, 0x3A2018, 0xD2441F][i]); o.el(0, 0, 7.6 * k, 9 * k, [0xF2C09A, 0xE8A77E, 0xF2C09A, 0xC98A5E][i])
                switch i { case 0: o.kv(-8 * k, -11 * k, 16 * k, 6 * k, 3 * k, 0x5B4A3A); o.kv(-6 * k, 3 * k, 12 * k, 2.6 * k, 1.3 * k, 0x5B4A3A); case 1: o.kr(0, -9 * k, 5 * k, crna); o.kv(-9 * k, -9 * k, 18 * k, 5 * k, 2.5 * k, crna); case 2: o.kv(-9 * k, -13 * k, 18 * k, 7 * k, 2 * k, 0x4F6B3A); default: o.kv(-8 * k, 3 * k, 16 * k, 11 * k, 5 * k, 0xE8E2D2); o.kv(-8 * k, -11 * k, 16 * k, 5 * k, 2 * k, 0xE8E2D2) }
                o.kr(-2.8 * k, -0.6 * k, 0.9 * k, crna); o.kr(2.8 * k, -0.6 * k, 0.9 * k, crna)
            }
        case "tema-jezik":
            for (i, (x, y, r, f, s)) in [(32.0, 74.0, 24.0, 0x2D3F8F, "Ž"), (72, 88, 19, 0xD2441F, "Đ"), (30, 122, 18, 0x1B7A5A, "Lj"), (70, 128, 16, 0x7A1F3D, "Č")].enumerated() {
                let d = sin(t * 1.6 + Double(i) * 1.5) * 2.4; c.kr(x, y + d, r, UInt32(f)); let l = i % 2 == 0 ? -1.0 : 1; c.obl([(x + l * r * 0.8, y + d + r * 0.35), (x + l * r * 1.05, y + d + r * 1.2), (x + l * r * 0.2, y + d + r * 0.9)], UInt32(f)); slovo(c, s, x, y + d, r * 1.15, 0xFFFFFF, serif: true)
            }
        case "tema-nauka":
            for i in 0..<22 { c.kr(Crtac.sum(i) * 100, Crtac.sum(i, 1) * 96, 0.7, 0xFFFFFF, 0.3 + 0.6 * abs(sin(t + Double(i)))) }
            for k in 0..<3 { var g = c.g; g.translateBy(x: 60, y: 66); g.rotate(by: .degrees(Double(k) * 60)); g.stroke(Path(ellipseIn: CGRect(x: -29, y: -10, width: 58, height: 20)), with: .color(Color(hex: 0x8FCBFF)), lineWidth: 1.6); let u = t * 2.2 + Double(k) * 2; Crtac(g: g).kr(cos(u) * 29, sin(u) * 10, 3, zuta) }; c.kr(60, 66, 5.5, 0xF07A5A)
            c.kv(0, 140, 100, 10, 0, 0x5B3420); c.obl([(27, 92), (37, 92), (37, 108), (54, 140), (10, 140), (27, 108)], 0xD8ECFF, 0.55); let h = sin(t * 2) * 1; c.obl([(22, 118 + h), (42, 118 - h), (54, 140), (10, 140)], 0x7BD0A4); c.kv(25, 89, 14, 4, 1.5, 0xD8ECFF)
            for i in 0..<6 { let f = (t * 0.4 + Double(i) * 0.17).truncatingRemainder(dividingBy: 1); c.kr(26 + Crtac.sum(i) * 13, 136 - f * 46, 1.2 + Crtac.sum(i, 2) * 1.8, 0xFFFFFF, 0.8 * (1 - f)) }
            for (i, (x, f, v)) in [(68.0, 0xD2441F, 24.0), (80, zuta, 17), (91, 0x8FCBFF, 21)].enumerated() { c.kv(x - 3.6, 108, 7.2, 32, 3.6, 0xD8ECFF, 0.5); c.kv(x - 3.6, 140 - v - sin(t * 2 + Double(i)), 7.2, v, 3.6, UInt32(f)) }
        case "tema-priroda":
            c.kr(74, 54, 12, 0xFFF3D6); brda(c, [(0, 0.55), (0.3, 0.46), (0.7, 0.56), (1, 0.48)], 0x8FCBB0); brda(c, [(0, 0.68), (0.5, 0.6), (1, 0.7)], 0x5DA583)
            for (x, y, k) in [(12.0, 112.0, 1.1), (30, 104, 0.8), (86, 110, 1.2), (70, 102, 0.7)] { let n = sin(t * 1.2 + x) * 1.4; c.kv(x - 1.5 * k, y, 3 * k, 14 * k, 0, 0x5B3420); for i in 0..<3 { let w = (15 - Double(i) * 3.6) * k, d = y + 4 * k - Double(i) * 11 * k; c.obl([(x - w, d), (x + w, d), (x + n * Double(i + 1) * 0.5, d - 18 * k)], i % 2 == 0 ? 0x1E6B45 : 0x26814F) } }
            brda(c, [(0, 0.82), (0.4, 0.78), (1, 0.84)], 0x2F8A57)
            // lisica
            c.el(52, 132, 15, 9, 0xE2732E); let r = sin(t * 3) * 10; let rep = okreni(c, 66, 130, -28 + r); rep.el(10, 0, 13, 5.4, 0xE2732E); rep.el(19, 0, 5, 3.8, krem); c.obl([(27, 112), (47, 112), (37, 131)], 0xE2732E); c.obl([(27, 113), (28, 103), (35, 112)], 0xE2732E); c.obl([(47, 113), (46, 103), (39, 112)], 0xE2732E); c.obl([(27, 112), (37, 131), (33, 116)], krem); c.obl([(47, 112), (37, 131), (41, 116)], krem); c.kr(33.5, 117, 1.2, crna); c.kr(40.5, 117, 1.2, crna); c.kr(37, 129.6, 1.7, crna); for x in [44.0, 58] { c.kv(x, 136, 4, 9, 1.5, crna) }
            for i in 0..<6 { let f = (t * 0.13 + Double(i) * 0.19).truncatingRemainder(dividingBy: 1); let l = okreni(c, Crtac.sum(i, 5) * 100 + sin(t + Double(i)) * 6, 40 + f * 100, t * 40 + Double(i) * 60); l.el(0, 0, 2.8, 1.4, i % 2 == 0 ? 0xE2732E : zuta) }
        case "tema-kultura":
            // Pirotski ćilim
            c.kv(8, 40, 84, 104, 0, 0x7A1D1A); for i in 0..<17 { linija(c, [(9 + Double(i) * 5.1, 144), (9 + Double(i) * 5.1, 150)], 1, krem) }
            for i in 0..<14 { for x in [8.0, 88] { let y = 41.5 + Double(i) * 7.4; c.obl([(x, y), (x + 4, y + 3.4), (x, y + 6.8)], krem) } }
            for (r, y) in [62.0, 92, 122].enumerated() { let k = 1 + sin(t * 1.2 + Double(r)) * 0.04
                for (d, f) in [(15.0, krem), (12, 0x24347A), (9, zuta), (6, 0xD2441F), (3, krem)] { let q = d * k; c.obl([(50 - q * 1.7, y), (50, y - q), (50 + q * 1.7, y), (50, y + q)], UInt32(f)) }
                for x in [22.0, 78] { for (d, f) in [(8.0, 0x1B7A5A), (5, krem), (2.4, 0xD2441F)] { c.obl([(x - d, y), (x, y - d), (x + d, y), (x, y + d)], UInt32(f)) } } }
            for y in [77.0, 107] { for i in 0..<9 { c.obl([(16 + Double(i) * 8, y - 2.4), (19 + Double(i) * 8, y), (16 + Double(i) * 8, y + 2.4), (13 + Double(i) * 8, y)], i % 2 == 0 ? zuta : krem) } }
        case "tema-religija i mitologija":
            for i in 0..<26 { c.kr(Crtac.sum(i) * 100, 36 + Crtac.sum(i, 1) * 70, 0.7, 0xFFFFFF, 0.3 + 0.6 * abs(sin(t * 0.8 + Double(i)))) }
            let blic = (t * 0.55).truncatingRemainder(dividingBy: 1) < 0.18 ? 1.0 : 0.75; if blic == 1 { c.kv(0, 0, 100, 150, 0, 0xFFFFFF, 0.1) }
            c.obl([(54, 66), (34, 100), (47, 100), (38, 132), (68, 92), (54, 92), (66, 66)], zuta, blic)
            for (x, y, r) in [(22.0, 62.0, 13.0), (38, 55, 16), (56, 57, 17), (74, 61, 14), (48, 66, 15), (86, 66, 9), (12, 67, 8)] { c.kr(x + sin(t * 0.5) * 1.5, y, r, 0xC9C2F0) }
            c.obl([(0, 150), (0, 140), (26, 122), (50, 140), (74, 120), (100, 138), (100, 150)], 0x1E1942); c.kv(16, 112, 20, 14, 0, krem); c.obl([(13, 112), (26, 104), (39, 112)], krem); for i in 0..<4 { c.kv(17.5 + Double(i) * 5, 113, 2, 12, 0, 0x39306E) }
        case "tema-hrana i piće":
            c.kv(0, 118, 100, 32, 0, 0xD2441F); for i in 0..<9 { c.kv(Double(i) * 12, 118, 6, 32, 0, krem, 0.45) }; c.kv(0, 124, 100, 6, 0, krem, 0.45); c.kv(0, 138, 100, 6, 0, krem, 0.45)
            c.kv(16, 90, 48, 34, 8, 0x24418C); c.kv(12, 86, 56, 7, 3, 0x1B3273); c.kv(8, 98, 8, 5, 2, 0x1B3273); c.kv(64, 98, 8, 5, 2, 0x1B3273); let p = okreni(c, 40, 84, sin(t * 11) * 1.6); p.el(0, 0, 25, 7, 0x3A5BB5); p.kr(0, -8, 3.4, zuta)
            for i in 0..<3 { var s = Path(); let x = 28 + Double(i) * 12; for k in 0..<14 { let y = 72 - Double(k) * 2.4, q = CGPoint(x: x + sin(Double(k) * 0.6 + t * 3 + Double(i)) * 3, y: y); if k == 0 { s.move(to: q) } else { s.addLine(to: q) } }; c.g.stroke(s, with: .color(.white.opacity(0.85)), style: .init(lineWidth: 2.4, lineCap: .round)) }
            c.obl([(76, 92), (92, 92), (89, 110), (79, 110)], 0xFFFFFF, 0.7); c.obl([(77, 98), (91, 98), (89, 110), (79, 110)], 0x9E1B3A); c.kv(83, 110, 2, 14, 0, 0xFFFFFF, 0.8); c.kv(78, 123, 12, 2, 1, 0xFFFFFF, 0.8)
            c.kr(24, 134, 7.5, 0xE2573A); c.kr(24, 134, 5.4, 0xF07A5A); for i in 0..<5 { let u = Double(i) * 1.2566; c.kr(24 + cos(u) * 3, 134 + sin(u) * 3, 0.9, 0xFFE3A6) }; c.el(76, 137, 15, 5.4, 0xC98A2C); for i in 0..<3 { linija(c, [(68 + Double(i) * 6, 134), (71 + Double(i) * 6, 138)], 1.2, 0x8A5A1E) }
        case "tema-tehnika":
            for (i, p) in [[(50.0, 92.0), (50, 40), (20, 40), (20, 0)], [(50, 92), (0, 92)], [(50, 92), (100, 80)], [(60, 92), (60, 150)], [(38, 92), (38, 128), (12, 128), (12, 150)], [(64, 92), (64, 62), (86, 62), (86, 0)], [(50, 100), (82, 100), (82, 150)]].enumerated() {
                linija(c, p, 1.8, 0x2A8A80); let f = (t * 0.45 + Double(i) * 0.31).truncatingRemainder(dividingBy: 1), n = Double(p.count - 1) * f, a = p[Int(n)], b = p[min(Int(n) + 1, p.count - 1)], u = n - floor(n); c.kr(a.0 + (b.0 - a.0) * u, a.1 + (b.1 - a.1) * u, 2.6, zuta)
            }
            for i in 0..<6 { for s in [0.0, 1] { c.kv(31 + Double(i) * 6.8, 63 + s * 56, 3, 7, 0.6, 0xE0C79A); c.kv(21 + s * 56, 72 + Double(i) * 6.8, 7, 3, 0.6, 0xE0C79A) } }
            c.kv(27, 69, 51, 51, 5, crna); c.kv(34, 76, 37, 37, 3, 0x2A2C4A); c.kr(44, 92, 3.4, 0x7BD0A4); c.kr(61, 92, 3.4, 0x7BD0A4); if sin(t * 1.1) > 0.95 { c.kv(38, 88, 30, 4, 0, 0x2A2C4A) }; linija(c, [(45, 101), (49, 104), (56, 104), (60, 101)], 2, 0x7BD0A4)
        case "zanr-Domaći":
            c.kr(76, 56, 10, 0xFFF3D6); brda(c, [(0, 0.6), (0.5, 0.52), (1, 0.62)], 0x9CCB7B); brda(c, [(0, 0.74), (0.6, 0.7), (1, 0.76)], 0x6DB56A)
            c.kv(22, 88, 50, 36, 0, krem); c.obl([(16, 90), (28, 66), (66, 66), (78, 90)], 0xC8412A); c.kv(58, 60, 8, 14, 0, 0x8A5A3A); for i in 0..<4 { let f = (t * 0.25 + Double(i) * 0.25).truncatingRemainder(dividingBy: 1); c.kr(62 + sin(f * 6) * 3 + f * 6, 58 - f * 26, 2 + f * 5, 0xFFFFFF, 0.8 * (1 - f)) }
            c.kv(42, 102, 11, 22, 0, 0x6B3E22); for x in [27.0, 58] { c.kv(x, 98, 10, 11, 0, 0x8FCBFF); c.kv(x - 3, 98, 3, 11, 0, 0x1B7A5A); c.kv(x + 10, 98, 3, 11, 0, 0x1B7A5A); c.kv(x + 4.5, 98, 1, 11, 0, krem) }
            c.kv(0, 124, 100, 26, 0, 0x4F9A52); for i in 0..<10 { let x = Double(i) * 11; c.kv(x, 122, 6, 22, 0, krem); c.obl([(x, 122), (x + 3, 117), (x + 6, 122)], krem) }; c.kv(0, 128, 100, 3, 0, krem); c.kv(0, 137, 100, 3, 0, krem)
        case "zanr-Drama":
            c.obl([(50, 20), (86, 132), (14, 132)], 0xFFE9A8, 0.22); c.kv(0, 130, 100, 20, 0, 0x4A2A18)
            for (x, y, u, f, s) in [(38.0, 82.0, -9.0, krem, 1.0), (63, 100, 9, zuta, -1)] { let m = okreni(c, x, y, u + sin(t * 1.3 + x) * 3); m.g.fill(Path { p in p.move(to: .init(x: -17, y: -17)); p.addQuadCurve(to: .init(x: 17, y: -17), control: .init(x: 0, y: -23)); p.addQuadCurve(to: .init(x: 0, y: 23), control: .init(x: 20, y: 14)); p.addQuadCurve(to: .init(x: -17, y: -17), control: .init(x: -20, y: 14)) }, with: .color(Color(hex: f)))
                m.el(-7, -5, 4, 2.6, 0x5B1420); m.el(7, -5, 4, 2.6, 0x5B1420); m.g.fill(Path { p in p.move(to: .init(x: -8, y: s > 0 ? 5 : 12)); p.addQuadCurve(to: .init(x: 8, y: s > 0 ? 5 : 12), control: .init(x: 0, y: s > 0 ? 18 : 0)); p.closeSubpath() }, with: .color(Color(hex: 0x5B1420))) }
            for i in 0..<4 { let w = 7.0 + sin(t + Double(i)) * 0.5; for l in [true, false] { let x = l ? Double(i) * 6 : 100 - Double(i) * 6 - w; c.kv(x, 0, w, 134, 3, i % 2 == 0 ? 0xC8293A : 0xA81F30) } }
        case "zanr-Fantastika":
            c.kr(70, 60, 17, 0xFDE2A6); for i in 0..<20 { c.kr(Crtac.sum(i) * 100, 36 + Crtac.sum(i, 1) * 60, 0.8, 0xFFFFFF, 0.3 + 0.6 * abs(sin(t + Double(i)))) }
            c.obl([(0, 150), (0, 128), (24, 112), (56, 116), (100, 130), (100, 150)], 0x241B52)
            for (x, w, h) in [(18.0, 12.0, 46.0), (32, 16, 62), (50, 12, 40)] { c.kv(x, 118 - h, w, h, 0, 0x6A52C8); c.obl([(x - 3, 118 - h), (x + w / 2, 100 - h), (x + w + 3, 118 - h)], 0xF07A5A); c.kv(x + w / 2 - 1.5, 126 - h, 3, 6, 1.5, zuta); linija(c, [(x + w / 2, 100 - h), (x + w / 2, 93 - h)], 0.8, krem); c.obl([(x + w / 2, 93 - h), (x + w / 2 + 7 + sin(t * 5) * 1, 95 - h), (x + w / 2, 97.5 - h)], zuta) }
            // zmaj
            let zx = 66 + sin(t * 0.7) * 10, zy = 88 + cos(t * 1.1) * 5, kr = sin(t * 5) * 9; var tl = Path(); tl.move(to: .init(x: zx + 24, y: zy + 10)); tl.addCurve(to: .init(x: zx - 14, y: zy), control1: .init(x: zx + 14, y: zy + 20), control2: .init(x: zx + 2, y: zy - 10)); c.g.stroke(tl, with: .color(Color(hex: 0x1B7A5A)), style: .init(lineWidth: 6, lineCap: .round)); c.obl([(zx - 2, zy), (zx + 9, zy + 1), (zx + 14, zy - 16 - kr), (zx + 4, zy - 9 - kr * 0.6), (zx - 6, zy - 18 - kr)], 0x2FA56F); c.el(zx - 17, zy - 1, 6, 4.4, 0x1B7A5A); c.kr(zx - 18, zy - 2.4, 1, zuta); c.obl([(zx - 22, zy), (zx - 33 - abs(kr) * 0.4, zy - 3), (zx - 33 - abs(kr) * 0.4, zy + 5)], 0xF4B90A)
        case "zanr-Horor":
            c.kr(66, 62, 20, 0xE8E2C0); c.kr(60, 58, 3, 0xD2CBA4); c.kr(72, 68, 4, 0xD2CBA4); c.obl([(0, 150), (0, 126), (50, 114), (100, 128), (100, 150)], 0x0C0F1A)
            c.kv(30, 82, 34, 38, 0, 0x0C0F1A); c.obl([(26, 84), (47, 60), (68, 84)], 0x0C0F1A); c.kv(56, 70, 12, 50, 0, 0x0C0F1A); c.obl([(53, 72), (62, 50), (71, 72)], 0x0C0F1A)
            for (i, (x, y)) in [(36.0, 92.0), (50, 92), (60, 78), (43, 73)].enumerated() { let on = sin(t * (2.3 + Double(i)) + Double(i) * 2) > -0.75; c.kv(x, y, 5, 8, 0.5, on ? zuta : 0x3A3520) }; c.kv(44, 106, 8, 14, 3, 0x3A1020)
            linija(c, [(12, 140), (14, 104), (6, 88)], 3, 0x0C0F1A); linija(c, [(14, 108), (24, 92)], 2, 0x0C0F1A); linija(c, [(14, 104), (16, 84)], 1.6, 0x0C0F1A)
            for i in 0..<5 { let x = (Crtac.sum(i) * 120 + t * (6 + Double(i))).truncatingRemainder(dividingBy: 120) - 10, y = 46 + Crtac.sum(i, 2) * 40 + sin(t * 2 + Double(i)) * 3, k = sin(t * 12 + Double(i)) * 3; c.obl([(x - 8, y - k), (x - 4, y - 2 - k * 0.4), (x, y + 1), (x + 4, y - 2 - k * 0.4), (x + 8, y - k), (x + 3, y + 3), (x, y + 5), (x - 3, y + 3)], 0x0C0F1A) }
            for i in 0..<3 { let x = (Double(i) * 46 + t * 3).truncatingRemainder(dividingBy: 140) - 20; c.el(x, 136 + Double(i) * 4, 26, 5, 0x3A4258) }
        case "zanr-Istorijski":
            brda(c, [(0, 0.62), (0.4, 0.54), (1, 0.64)], 0xE8A77E); brda(c, [(0, 0.8), (0.6, 0.76), (1, 0.82)], 0xB5673E)
            for (x, w, h) in [(14.0, 18.0, 64.0), (68, 18, 64), (30, 40, 44)] { c.kv(x, 128 - h, w, h, 0, 0x8A5A3A); for i in 0..<Int(w / 6) { c.kv(x + Double(i) * 6 + 0.6, 124 - h, 3.6, 5, 0, 0x8A5A3A) }; for r in 0..<Int(h / 12) { c.kv(x + 2 + Double(r % 2) * 5, 134 - h + Double(r) * 11, 6, 2.4, 0.6, 0x74482C) } }
            c.kv(41, 104, 18, 24, 8, 0x3A2018); c.kv(41, 116, 18, 12, 0, 0x3A2018); for i in 0..<4 { c.kv(43 + Double(i) * 4.4, 104, 1, 24, 0, 0xC98A2C) }; for x in [21.0, 75] { c.kv(x, 80, 4, 10, 2, 0x3A2018) }
            for (x, y) in [(23.0, 62.0), (77, 62)] { linija(c, [(x, y), (x, y - 18)], 1.2, 0x3A2018); var z = Path(); z.move(to: .init(x: x, y: y - 18)); for i in 0...6 { z.addLine(to: .init(x: x + Double(i) * 2.6, y: y - 18 + sin(t * 5 + Double(i) * 0.9) * 1.3)) }; for i in (0...6).reversed() { z.addLine(to: .init(x: x + Double(i) * 2.6, y: y - 9 + sin(t * 5 + Double(i) * 0.9) * 1.3)) }; c.g.fill(z, with: .color(Color(hex: 0xC8293A))) }
            c.kv(0, 128, 100, 22, 0, 0x8E4A2A); c.obl([(42, 128), (58, 128), (72, 150), (28, 150)], 0xE0B98A)
        case "zanr-Krimi":
            for i in 0..<7 { linija(c, [(14, 52 + Double(i) * 13), (86 - Crtac.sum(i) * 30, 52 + Double(i) * 13)], 2.4, 0xB4AB90) }; c.kv(56, 40, 30, 36, 1, 0xF4EFDF); c.kv(59, 43, 24, 24, 0, 0x5A6078); c.el(71, 56, 6, 7, 0xE8A77E); c.kv(64, 47, 14, 6, 2, crna); c.kv(62, 52, 18, 2, 1, crna); linija(c, [(60, 40), (57, 34)], 2, 0xC8293A)
            let lx = 42 + sin(t * 0.6) * 7, ly = 98 + cos(t * 0.8) * 5; linija(c, [(lx + 17, ly + 17), (lx + 36, ly + 38)], 8, 0x5B3420); c.kr(lx, ly, 26, crna); c.kr(lx, ly, 22, 0xE9F4FF); for r in stride(from: 3.0, through: 18, by: 3) { var p = Path(); p.addArc(center: .init(x: lx, y: ly + 3), radius: r, startAngle: .degrees(150 - r * 2), endAngle: .degrees(30 + r * 2), clockwise: false); c.g.stroke(p, with: .color(Color(hex: 0x3A3F55)), style: .init(lineWidth: 1.5, lineCap: .round)) }; c.obl([(lx - 14, ly - 9), (lx - 8, ly - 15), (lx - 4, ly - 13), (lx - 13, ly - 4)], 0xFFFFFF)
        case "zanr-Ljubavni":
            for i in 0..<8 { let f = (t * 0.14 + Double(i) * 0.125).truncatingRemainder(dividingBy: 1), k = 0.25 + Crtac.sum(i, 3) * 0.3; srce(c, Crtac.sum(i) * 96 + sin(t + Double(i)) * 4, 118 - f * 90, k, i % 2 == 0 ? 0xD2446A : 0xFFFFFF, 0.9 * (1 - f)) }
            c.kv(12, 88, 76, 52, 4, krem); c.obl([(12, 90), (50, 118), (88, 90)], 0xF2DFC4); linija(c, [(13, 90), (50, 118), (87, 90)], 1.2, 0xD9B99A); srce(c, 50, 112, 1 + abs(sin(t * 2.4)) * 0.12, 0xD2244F, 1)
        case "zanr-Triler":
            c.obl([(50, 60), (100, 150), (0, 150)], 0x24384F); for i in 0..<5 { let y = 78 + Double(i * i) * 4.5; linija(c, [(50 - (y - 60) * 0.55, y), (50 + (y - 60) * 0.55, y)], 0.8, 0x3B556F) }
            c.kv(38, 52, 24, 44, 0, 0xFFE9A8); c.obl([(38, 96), (62, 96), (86, 150), (14, 150)], 0xFFE9A8, 0.35)
            let b = sin(t * 8); c.kr(50, 70, 4.4, crna); linija(c, [(50, 76), (51, 88)], 6.4, crna); linija(c, [(51, 88), (46 - b * 3, 97), (43 - b * 5, 104)], 3.4, crna); linija(c, [(51, 88), (56 + b * 3, 97), (59 + b * 4, 105)], 3.4, crna); linija(c, [(50, 78), (43 + b * 3, 84), (46 + b * 5, 89)], 2.6, crna); linija(c, [(50, 78), (57 - b * 3, 84), (56 - b * 5, 89)], 2.6, crna); c.obl([(48 - b, 105), (54 - b, 105), (70, 150), (46, 150)], crna, 0.5)
        case "opste":
            let s = 0.5 + abs(sin(t * 1.3)) * 0.5; for i in 0..<10 { let u = Double(i) * 0.628 + t * 0.15; linija(c, [(50 + cos(u) * 37, 84 + sin(u) * 37), (50 + cos(u) * (41 + s * 5), 84 + sin(u) * (41 + s * 5))], 3, krem) }
            c.kr(50, 84, 30, zuta); c.obl([(33, 106), (67, 106), (61, 120), (39, 120)], zuta); c.kv(39, 119, 22, 17, 3, 0x5B6584); for i in 0..<3 { c.kv(37.5, 121 + Double(i) * 5, 25, 2.6, 1.3, 0x8A93B0) }; c.kv(45, 136, 10, 4, 2, crna)
            linija(c, [(42, 118), (39, 92), (45, 98), (50, 90), (55, 98), (61, 92), (58, 118)], 2.2, 0xD2441F); c.el(38, 72, 5, 8, 0xFFE9A8)
        case "knjige":
            c.kr(50, 78, 30, 0xFCEBD2); for i in 0..<7 { let f = (t * 0.2 + Double(i) * 0.143).truncatingRemainder(dividingBy: 1); var g = c.g; g.opacity = 1 - f; slovo(Crtac(g: g), ["A", "Š", "Ž", "Đ", "R", "Č", "K"][i], 28 + Crtac.sum(i, 4) * 44, 92 - f * 50, 9, [0xD2441F, 0x1B5C49, 0x24418C][i % 3], serif: true) }
            for s in [-1.0, 1] { c.g.fill(Path { p in p.move(to: .init(x: 50, y: 100)); p.addCurve(to: .init(x: 50 + s * 40, y: 94), control1: .init(x: 50 + s * 12, y: 88), control2: .init(x: 50 + s * 28, y: 88)); p.addLine(to: .init(x: 50 + s * 40, y: 122)); p.addCurve(to: .init(x: 50, y: 128), control1: .init(x: 50 + s * 28, y: 116), control2: .init(x: 50 + s * 12, y: 116)) }, with: .color(Color(hex: s < 0 ? 0xFFFFFF : 0xF4EBDC))); for r in 0..<4 { linija(c, [(50 + s * 8, 101 + Double(r) * 5.4), (50 + s * 34, 97 + Double(r) * 5.4)], 1.2, 0xC9B99A) } }
            for (i, (f, w)) in [(0xD2441F, 80.0), (0x24418C, 68), (0x1B7A5A, 86)].enumerated() { let y = 128 + Double(i) * 8; c.kv(50 - w / 2, y, w, 7.4, 1.5, UInt32(f)); c.kv(50 - w / 2 + 6, y, 2, 7.4, 0, 0xFFFFFF, 0.6); c.kv(50 - w / 2 + 10, y, 2, 7.4, 0, 0xFFFFFF, 0.6) }
        case "slikari":
            linija(c, [(30, 150), (48, 48)], 4, 0x8A5A32); linija(c, [(70, 150), (52, 48)], 4, 0x8A5A32); c.kv(16, 122, 68, 5, 1, 0x6B3E22)
            c.kv(18, 58, 64, 64, 1, 0xFFFFFF); c.kv(21, 61, 58, 58, 0, 0x24418C); for i in 0..<5 { let x = 28 + Crtac.sum(i) * 44, y = 67 + Crtac.sum(i, 1) * 20; for r in stride(from: 6.0, to: 0, by: -2) { krug(c, x, y, r * (0.8 + 0.2 * sin(t * 2 + Double(i))), 1, zuta, 0.9) } }
            c.obl([(21, 119), (21, 104), (40, 96), (58, 106), (79, 98), (79, 119)], 0x1B7A5A); c.obl([(30, 119), (34, 80), (39, 119)], 0x14352B)
            let k = okreni(c, 74 + sin(t * 1.8) * 7, 92 + cos(t * 2.3) * 7, 38); k.kv(-2, 6, 4, 34, 2, 0xC98A2C); k.kv(-2.6, 0, 5.2, 8, 0, 0xC9CCD6); k.obl([(-3, 0), (3, 0), (0, -10)], 0xD2441F)
        case "slikari-tesko":
            c.kv(0, 128, 100, 22, 0, 0x6B3E22); for i in 0..<5 { linija(c, [(Double(i) * 25, 128), (Double(i) * 32 - 14, 150)], 0.8, 0x4A2A18) }; c.obl([(50, 30), (80, 122), (20, 122)], 0xFFE9A8, 0.25)
            c.kv(22, 50, 56, 66, 2, 0xC98A2C); c.kv(25, 53, 50, 60, 1, 0xF4D27A); c.kv(28, 56, 44, 54, 0, 0x2B3A2F); c.brdo(CGSize(width: 0, height: 0), [(0, 0), (1, 0)], 0x2B3A2F); c.kv(28, 86, 44, 24, 0, 0x3F5B46); c.kv(38, 88, 24, 22, 8, 0x3A1F1A); c.el(50, 78, 8.6, 11, 0xE0B07E); c.kv(40, 66, 20, 7, 3.5, 0x2A1712); c.kv(39.6, 68, 4, 24, 2, 0x2A1712); c.kv(56.4, 68, 4, 24, 2, 0x2A1712); let o = sin(t * 0.8) * 1; c.kr(46.6 + o, 77, 1.1, crna); c.kr(53.4 + o, 77, 1.1, crna); linija(c, [(47, 84), (50, 85), (53, 84)], 1, 0x9A4A32)
            for x in [12.0, 88] { c.kv(x - 1.5, 116, 3, 26, 0, zuta); c.kr(x, 115, 3, zuta) }; var u = Path(); u.move(to: .init(x: 12, y: 120)); u.addQuadCurve(to: .init(x: 88, y: 120), control: .init(x: 50, y: 142 + sin(t) * 1.5)); c.g.stroke(u, with: .color(Color(hex: 0xC8293A)), lineWidth: 3.4)
        case "tesko":
            for (i, (f, k)) in [(0xD2441F, 1.0), (0xF07A2C, 0.74), (0xF4B90A, 0.48)].enumerated() { let n = sin(t * 6 + Double(i)) * 3; c.g.fill(Path { p in p.move(to: .init(x: 50 - 38 * k, y: 150)); p.addCurve(to: .init(x: 50 + n, y: 138 - 92 * k), control1: .init(x: 50 - 48 * k, y: 104), control2: .init(x: 50 - 8 * k + n, y: 92)); p.addCurve(to: .init(x: 50 + 38 * k, y: 150), control1: .init(x: 50 + 14 * k + n, y: 92), control2: .init(x: 50 + 50 * k, y: 104)) }, with: .color(Color(hex: UInt32(f)))) }
            slovo(c, "?", 50, 122, 46, 0x3A1020); for i in 0..<9 { let f = (t * 0.5 + Double(i) * 0.11).truncatingRemainder(dividingBy: 1); c.kr(18 + Crtac.sum(i) * 64, 110 - f * 70, 1.4, zuta, 1 - f) }
        case "dnevni":
            c.kv(14, 58, 72, 78, 6, krem); c.kv(14, 58, 72, 20, 6, 0x5B1420); c.kv(14, 70, 72, 8, 0, 0x5B1420); for x in [30.0, 50, 70] { c.kv(x - 2, 51, 4, 14, 2, 0xC9CCD6) }; slovo(c, Date().formatted(.dateTime.day().locale(.srpski)).filter(\.isNumber), 50, 107, 46, crna); let l = okreni(c, 84, 134, sin(t * 2) * 5); l.obl([(-16, 0), (0, -16), (2, 4)], 0xF2DFC4)
        default: for i in 0..<7 { knjiga(c, 8 + Double(i) * 12, 146, 11, 50 + Crtac.sum(i) * 40, [0xD2441F, zuta, 0x8FCBFF, 0x1B7A5A][i % 4]) }
        }
    }
    private func srce(_ c: Crtac, _ x: Double, _ y: Double, _ k: Double, _ f: UInt32, _ a: Double) {
        c.g.fill(Path { p in p.move(to: .init(x: x, y: y + 12 * k)); p.addCurve(to: .init(x: x, y: y - 6 * k), control1: .init(x: x - 24 * k, y: y - 4 * k), control2: .init(x: x - 8 * k, y: y - 18 * k)); p.addCurve(to: .init(x: x, y: y + 12 * k), control1: .init(x: x + 8 * k, y: y - 18 * k), control2: .init(x: x + 24 * k, y: y - 4 * k)) }, with: .color(Color(hex: f).opacity(a)))
    }
}

/// Tema na polici: scena, naslov i najbolji rezultat.
struct KoricaTeme: View {
    @Environment(Napredak.self) private var napredak
    let stavka: KvizStavka
    var sirina: CGFloat = 112
    var body: some View {
        let naj = napredak.s.najbolje[stavka.id]
        ScenaTeme(id: stavka.id).frame(width: sirina, height: sirina * 1.5)
            .overlay(alignment: .topLeading) { Text(stavka.naslov).font(.system(size: sirina * 0.135, weight: .heavy)).tracking(-sirina * 0.004).foregroundStyle(Color(hex: ScenaTeme.boja(stavka.id)).slova).lineLimit(2).lineSpacing(-2).minimumScaleFactor(0.7).padding(sirina * 0.085) }
            .overlay(alignment: .bottomTrailing) { if let naj { Text("\(naj)").font(.system(size: 14, weight: .heavy)).monospacedDigit().foregroundStyle(Color.tinta).frame(width: 27, height: 27).background(Color.zuta, in: RoundedRectangle(cornerRadius: 7)).padding(6) } }
            .overlay(alignment: .bottomTrailing) { if napredak.nivo < stavka.nivo { Image(systemName: "lock.fill").font(.system(size: 13, weight: .bold)).foregroundStyle(Color.tinta).frame(width: 27, height: 27).background(.white, in: RoundedRectangle(cornerRadius: 7)).padding(6) } }
            .clipShape(RoundedRectangle(cornerRadius: max(4, sirina * 0.09), style: .continuous))
            .accessibilityElement(children: .ignore).accessibilityLabel(stavka.naslov + (naj.map { ", najbolje \($0) od 10" } ?? "") + (napredak.nivo < stavka.nivo ? ", zaključano" : ""))
    }
}
