import SwiftUI

/// Sve društvene i male igre na jednom mestu: naziv, korica i ekran.
enum IgraDrustva: String, CaseIterable, Identifiable, Hashable {
    case skejter, neboder, polica, spajanje, mafija, zurka, neljutise, agent, karavan, jamb, brodovi, puzzle, naslovo, laznoznacenje, uljez, kaladont, najduzarec, zabranjene
    var id: String { rawValue }
    var vrsta: VrstaDrustva? { VrstaDrustva(rawValue: rawValue) }
    var naziv: String { switch self { case .spajanje: "Od slova do biblioteke"; case .zabranjene: "Zabranjene reči"; default: vrsta!.naziv } }
    /// Koliko igrača, za red ispod korice.
    var ljudi: String {
        switch self {
        case .spajanje: "Solo"
        case .zabranjene: "4 i više"
        case .skejter, .neboder, .polica: "Solo ili do \(vrsta!.najvise)"
        default: vrsta!.najmanje == 1 ? "Do \(vrsta!.najvise)" : "\(vrsta!.najmanje) do \(vrsta!.najvise)"
        }
    }
    fileprivate var tamanNaslov: Bool { [.neboder, .polica, .neljutise, .karavan, .puzzle, .naslovo, .uljez, .kaladont, .najduzarec, .spajanje, .brodovi].contains(self) }
}

/// Crtana korica igre, 100 x 150 jedinica.
struct KoricaIgre: View {
    let igra: IgraDrustva
    var sirina: CGFloat = 112
    var naslov = true
    /// Bez zaobljenja kad crtež ide od ivice do ivice ekrana.
    var ivice = true
    var body: some View {
        Canvas { g, v in
            g.scaleBy(x: v.width / 100, y: v.width / 100)
            crtaj(Crtac(g: g))
        }
        .overlay(alignment: .topLeading) {
            if naslov { Text(igra.naziv).font(.system(size: sirina * 0.135, weight: .heavy)).tracking(-sirina * 0.004).foregroundStyle(igra.tamanNaslov ? Color.tinta : .white).lineLimit(2).lineSpacing(-2).minimumScaleFactor(0.75).multilineTextAlignment(.leading).padding(sirina * 0.085) }
        }
        .frame(width: sirina, height: sirina * 1.5)
        .clipShape(RoundedRectangle(cornerRadius: ivice ? max(4, sirina * 0.09) : 0, style: .continuous))
        .accessibilityElement(children: .ignore).accessibilityLabel("\(igra.naziv), \(igra.ljudi)")
    }

    private func pod(_ c: Crtac, _ f: UInt32) { c.kv(0, 0, 100, 150, 0, f) }
    /// Glava i ramena.
    private func covek(_ c: Crtac, _ x: Double, _ y: Double, _ k: Double, koza: UInt32, kosa: UInt32, majica: UInt32) {
        c.kv(x - 17 * k, y + 13 * k, 34 * k, 40 * k, 13 * k, majica); c.kv(x - 4 * k, y + 6 * k, 8 * k, 11 * k, 3 * k, koza)
        c.kr(x, y - 2 * k, 13 * k, kosa); c.el(x, y + 1 * k, 10 * k, 11 * k, koza); c.kv(x - 11 * k, y - 13 * k, 22 * k, 8 * k, 4 * k, kosa)
        c.kr(x - 4 * k, y + 1 * k, 1.3 * k, 0x14152B); c.kr(x + 4 * k, y + 1 * k, 1.3 * k, 0x14152B); c.kv(x - 3 * k, y + 6 * k, 6 * k, 1.6 * k, 0.8 * k, 0x8E3B2F)
    }
    private func plocica(_ c: Crtac, _ s: String, _ x: Double, _ y: Double, _ a: Double, _ f: UInt32, ugao: Double = 0, slova: UInt32 = 0x14152B) {
        var g = c.g; g.translateBy(x: x, y: y); g.rotate(by: .degrees(ugao))
        let d = Crtac(g: g); d.kv(-a / 2, -a / 2 + 2, a, a, a * 0.16, 0x14152B, 0.25); d.kv(-a / 2, -a / 2, a, a, a * 0.16, f)
        g.draw(Text(s).font(.system(size: a * 0.62, weight: .heavy)).foregroundStyle(Color(hex: slova)), at: .zero)
    }
    private func linija(_ c: Crtac, _ t: [(Double, Double)], _ s: Double, _ f: UInt32) {
        var p = Path(); p.addLines(t.map { CGPoint(x: $0.0, y: $0.1) }); c.g.stroke(p, with: .color(Color(hex: f)), style: .init(lineWidth: s, lineCap: .round, lineJoin: .round))
    }
    private func knjige(_ c: Crtac, _ x: Double, _ y: Double, _ s: Double, _ b: [UInt32]) {
        for (i, f) in b.enumerated() { let w = s - Double((i * 5) % 9), z = y - Double(i + 1) * 9; c.kv(x - w / 2 + Double((i * 3) % 5), z, w, 8.6, 1.5, f); c.kv(x - w / 2 + 5 + Double((i * 3) % 5), z, 2.4, 8.6, 0, 0xFFFFFF, 0.6) }
    }

    private func crtaj(_ c: Crtac) {
        let g = c.g
        switch igra {
        case .skejter:
            g.fill(Path(CGRect(x: 0, y: 0, width: 100, height: 150)), with: .linearGradient(Gradient(colors: [Color(hex: 0x2B1B6B), Color(hex: 0xC2417C), Color(hex: 0xFF9D4D)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: 150)))
            c.kr(72, 74, 21, 0xFFE08A); for (x, w, h) in [(0.0, 17.0, 42.0), (16, 13, 58), (30, 18, 36), (50, 14, 50), (66, 17, 34), (84, 16, 55)] { c.kv(x, 150 - h, w, h, 0, 0x4A1F63); for r in 0..<4 { c.kv(x + 4, 150 - h + 6 + Double(r) * 9, 3, 4, 0, 0xFFD36B, 0.7); c.kv(x + 9, 150 - h + 6 + Double(r) * 9, 3, 4, 0, 0xFFD36B, 0.35) } }
            c.kv(-6, 122, 62, 6, 2, 0x1B7A5A); c.kv(-6, 116, 50, 6, 2, 0xF4B90A); c.kv(62, 98, 48, 6, 2, 0xD2441F); c.kv(66, 92, 40, 6, 2, 0xC5D4EF)
            for i in 0..<6 { c.kr(14 + Double(i) * 5.5, 108 - Double(i * i) * 0.9, 1.2 + Double(i) * 0.35, 0xFFFFFF, 0.25 + Double(i) * 0.1) }
            // skejter u skoku
            linija(c, [(36, 88), (62, 78)], 4, 0x14152B); c.kr(41, 90, 3, 0xF4B90A); c.kr(60, 82.5, 3, 0xF4B90A)
            linija(c, [(50, 66), (42, 74), (44, 84)], 5.4, 0x2F55C9); linija(c, [(51, 66), (59, 70), (57, 79)], 5.4, 0x2F55C9)
            linija(c, [(50, 66), (53, 53)], 10, 0xF4B90A); linija(c, [(52, 54), (39, 50), (33, 43)], 4, 0xF4B90A); linija(c, [(54, 54), (66, 56), (73, 49)], 4, 0xF4B90A)
            c.kr(33, 42.5, 2.6, 0xF2C09A); c.kr(73.5, 48.5, 2.6, 0xF2C09A); c.kr(55, 43, 7, 0xF2C09A); c.kv(47.5, 34.5, 15, 8, 4, 0xD2441F); c.kv(44, 39.8, 9, 3, 1.5, 0xD2441F)
        case .neboder:
            pod(c, 0xF9D8B0); c.kr(22, 52, 11, 0xFFF3D6); for (x, h) in [(2.0, 40.0), (78, 62), (90, 44)] { c.kv(x, 150 - h, 13, h, 0, 0xEDB98B) }
            c.kv(0, 142, 100, 8, 0, 0x7A4B3A)
            for (i, (dx, f)) in [(0.0, 0xD2441F), (3, 0x1B7A5A), (-2, 0x2F55C9), (2, 0xF4B90A), (-1, 0xD2441F)].enumerated() { let y = 128 - Double(i) * 14; c.kv(33 + dx, y, 34, 14, 1.5, UInt32(f)); for k in 0..<3 { c.kv(37.5 + dx + Double(k) * 9.5, y + 4, 6, 6.5, 1, 0xFFF3D6) } }
            linija(c, [(74, 0), (62, 48)], 1.6, 0x14152B)
            var q = g; q.translateBy(x: 62, y: 55); q.rotate(by: .degrees(-13)); let d = Crtac(g: q); d.kv(-17, -7, 34, 14, 1.5, 0x7A3E9D); for k in 0..<3 { d.kv(-12.5 + Double(k) * 9.5, -3, 6, 6.5, 1, 0xFFF3D6) }
        case .polica:
            pod(c, 0xF4B90A); c.kv(10, 38, 80, 104, 4, 0x6B3E22); c.kv(15, 43, 70, 94, 2, 0x3A2018)
            let b: [UInt32: [(Int, Int)]] = [0xD2441F: [(0, 7), (1, 7), (2, 7), (2, 6)], 0x2F55C9: [(3, 7), (4, 7), (5, 7), (5, 6)], 0x1B7A5A: [(0, 6), (1, 6), (0, 5), (1, 5)], 0xC5D4EF: [(6, 7), (6, 6), (6, 5), (6, 4)], 0xF6C9A8: [(3, 2), (4, 2), (3, 1), (2, 2)]]
            for (f, t) in b { for (x, y) in t { c.kv(15.5 + Double(x) * 10, 53 + Double(y) * 10.4, 9.4, 9.8, 1.5, f); c.kv(17.5 + Double(x) * 10, 55 + Double(y) * 10.4, 2, 5.8, 1, 0xFFFFFF, 0.5) } }
        case .spajanje:
            pod(c, 0xBFE3D5); c.kv(10, 48, 80, 80, 8, 0x1B5C49)
            for (i, (t, f)) in [("A", 0xFFFFFF), ("Б", 0xC5D4EF), ("", 0x2A7A62), ("Ž", 0xF6C9A8), ("Š", 0xF4B90A), ("", 0x2A7A62), ("", 0x2A7A62), ("Đ", 0xD2441F), ("★", 0x14152B)].enumerated() { let x = 25 + Double(i % 3) * 25, y = 63 + Double(i / 3) * 25; if t.isEmpty { c.kv(x - 11, y - 11, 22, 22, 4, UInt32(f)) } else { plocica(c, t == "Б" ? "B" : t, x, y, 22, UInt32(f), slova: i >= 7 ? 0xFFFFFF : 0x14152B) } }
        case .mafija:
            pod(c, 0x1A1838); c.kr(74, 52, 15, 0xF7E7B0); c.kr(68, 48, 13, 0x1A1838)
            for (x, w, h) in [(0.0, 20.0, 72.0), (18, 17, 54), (78, 22, 66), (62, 18, 48)] { c.kv(x, 150 - h, w, h, 0, 0x2B2857); for r in 0..<5 where (Int(x) + r) % 3 != 0 { c.kv(x + 4, 156 - h + Double(r) * 10, 4, 5, 0, 0xF4B90A, 0.8) } }
            c.obl([(18, 150), (26, 112), (42, 102), (58, 102), (74, 112), (82, 150)], 0x0C0B1C); c.obl([(43, 103), (50, 130), (57, 103)], 0xF4F1E6); c.obl([(48, 106), (52, 106), (54, 126), (50, 132), (46, 126)], 0xC3271B)
            c.el(50, 90, 13, 15, 0xD9A07A); c.kv(36, 82, 28, 9, 4, 0x0C0B1C); c.el(50, 80, 28, 5, 0x0C0B1C); c.kv(35, 62, 30, 18, 7, 0x0C0B1C); c.kv(35, 74, 30, 4, 0, 0xC3271B); c.kr(44.5, 88, 1.6, 0xFFFFFF); c.kr(55.5, 88, 1.6, 0xFFFFFF)
        case .zurka:
            pod(c, 0x2A1F5C)
            for (i, x) in [8.0, 24, 40, 56, 72, 88].enumerated() { let y = 40 + sin(x / 100 * 3.14) * 9; c.kr(x, y + 4, 7, [0xF4B90A, 0xF07A5A, 0x7BD0A4, 0x8FCBFF][i % 4], 0.2); c.kr(x, y + 4, 3.2, [0xF4B90A, 0xF07A5A, 0x7BD0A4, 0x8FCBFF][i % 4]) }
            linija(c, stride(from: 0.0, through: 100, by: 5).map { ($0, 40 + sin($0 / 100 * 3.14) * 9) }, 1, 0x15103A)
            c.kv(18, 62, 64, 42, 4, 0x15103A); for (i, f) in [0xF4B90A, 0xF07A5A, 0x7BD0A4, 0x8FCBFF].enumerated() { c.kv(22 + Double(i % 2) * 29, 66 + Double(i / 2) * 18, 27, 16, 2.5, UInt32(f)) }
            for (i, x) in [6.0, 27, 50, 73, 94].enumerated() { covek(c, x, 122 + Double(i % 2) * 5, 0.9, koza: [0xF2C09A, 0x8E5B3F, 0xF7D3B5][i % 3], kosa: [0x3A2018, 0x14152B, 0xC9571F][i % 3], majica: [0xD2441F, 0xF4B90A, 0x1B7A5A, 0x8FCBFF, 0x7A3E9D][i]) }
        case .neljutise:
            pod(c, 0xA9DB9B); c.brdo(CGSize(width: 100, height: 150), [(0, 0.46), (0.5, 0.41), (1, 0.47)], 0x6DB56A)
            var i = 0; for (x, y) in [(12, 138), (29, 141), (46, 138), (62, 131), (74, 118), (72, 102), (59, 93), (43, 93), (29, 88), (22, 75)] as [(Double, Double)] { c.el(x, y + 2.4, 8.6, 5.4, 0x4B8E48); c.el(x, y, 8.6, 5.4, i == 4 ? 0xF4B90A : i == 7 ? 0xC5D4EF : 0xFFF6E3); i += 1 }
            for (x, y, f, t) in [(46.0, 136.0, 0xD2441F, 0xA8321A), (59, 91, 0x2F55C9, 0x213E99), (22, 73, 0xF4B90A, 0xC99205)] { c.obl([(x - 7, y), (x - 3, y - 17), (x + 3, y - 17), (x + 7, y)], UInt32(f)); c.el(x, y, 7, 3.4, UInt32(f)); c.obl([(x + 1, y + 3), (x + 1, y - 17), (x + 3, y - 17), (x + 7, y)], UInt32(t)); c.kr(x, y - 21, 6.4, UInt32(f)); c.kr(x - 2, y - 23, 1.8, 0xFFFFFF, 0.7) }
            c.kv(76, 66, 17, 17, 4, 0xFFFFFF); for (x, y) in [(80.5, 70.5), (84.5, 74.5), (88.5, 78.5)] { c.kr(x, y, 1.7, 0x14152B) }
        case .agent:
            pod(c, 0x0E3B3A); linija(c, [(0, 60), (100, 44)], 0.8, 0x2A6B66); linija(c, [(0, 130), (100, 76)], 0.8, 0x2A6B66); linija(c, [(24, 34), (72, 150)], 0.8, 0x2A6B66); for (x, y) in [(20.0, 57.0), (84, 47), (15, 122), (88, 83)] { c.kr(x, y, 2.6, 0xD2441F) }
            c.obl([(50, 58), (84, 150), (50, 150)], 0xD2441F); c.obl([(50, 58), (16, 150), (50, 150)], 0xC5D4EF)
            c.el(50, 78, 14, 17, 0xF2C09A); g.fill(Path { p in p.addArc(center: CGPoint(x: 50, y: 78), radius: 17, startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: false) }.intersection(Path(ellipseIn: CGRect(x: 36, y: 61, width: 28, height: 34))), with: .color(Color(hex: 0xD9986F)))
            c.el(50, 67, 25, 4.6, 0x14152B); c.kv(37, 50, 26, 17, 6, 0x14152B); c.kv(37, 61, 26, 3.6, 0, 0xF4B90A); c.kv(38, 74, 10.5, 7, 3, 0x14152B); c.kv(51.5, 74, 10.5, 7, 3, 0x14152B); c.kv(47, 75.5, 6, 1.6, 0, 0x14152B); c.kv(46, 87, 8, 1.6, 0.8, 0x8E3B2F)
        case .karavan:
            pod(c, 0xF7A65E); c.kr(70, 58, 15, 0xFFE3A8); c.brdo(CGSize(width: 100, height: 150), [(0, 0.62), (0.45, 0.52), (1, 0.63)], 0xE88B45); c.brdo(CGSize(width: 100, height: 150), [(0, 0.78), (0.5, 0.74), (1, 0.8)], 0xC9692F)
            for x in [30.0, 38, 58, 66] { c.kv(x, 104, 4, 24, 1.5, 0x8A4A25) }
            c.el(50, 98, 24, 12, 0xB5672F); c.el(43, 85, 8, 9, 0xB5672F); c.el(59, 86, 7, 8, 0xB5672F); linija(c, [(71, 98), (80, 94), (82, 80)], 6, 0xB5672F); c.el(86, 77, 7.5, 4.6, 0xB5672F); c.kr(86, 75.5, 1, 0x14152B)
            c.obl([(34, 88), (66, 88), (62, 104), (38, 104)], 0xC3271B); c.kv(35, 92, 30, 3, 0, 0xF4B90A); c.kv(26, 90, 14, 16, 3, 0x1B7A5A); c.kv(58, 90, 14, 16, 3, 0x2F55C9); c.kv(26, 96, 14, 2, 0, 0xF4B90A); c.kv(58, 96, 14, 2, 0, 0xF4B90A)
            c.kv(8, 104, 4, 32, 1, 0x7A4B2A); for u in [(-13.0, 98.0), (-3, 93), (18, 95), (25, 104)] { linija(c, [(10, 104), (u.0, u.1)], 3.4, 0x2E7D4F) }
        case .jamb:
            pod(c, 0x0F5B3F); c.kv(46, 34, 46, 62, 3, 0xFFF9EA); for r in 0..<6 { c.kv(50, 43 + Double(r) * 8, 38, 0.9, 0, 0x9BB8D8) }; c.kv(63, 38, 0.9, 54, 0, 0x9BB8D8); c.kv(76, 38, 0.9, 54, 0, 0x9BB8D8); linija(c, [(65.5, 40), (68, 42.5), (73, 36.5)], 1.6, 0xD2441F)
            for (x, y, u, n) in [(28.0, 92.0, -14.0, 5), (62, 112, 11, 6), (26, 128, 7, 3)] {
                var q = g; q.translateBy(x: x, y: y); q.rotate(by: .degrees(u)); let d = Crtac(g: q); d.kv(-14, -11, 29, 29, 6, 0x083626, 0.6); d.kv(-14.5, -14.5, 29, 29, 6, 0xFFFFFF)
                let t: [(Double, Double)] = n == 5 ? [(-7, -7), (7, -7), (0, 0), (-7, 7), (7, 7)] : n == 6 ? [(-7, -8), (-7, 0), (-7, 8), (7, -8), (7, 0), (7, 8)] : [(-7, -7), (0, 0), (7, 7)]
                for (a, b) in t { d.kr(a, b, 2.8, n == 6 ? 0xD2441F : 0x14152B) }
            }
        case .brodovi:
            pod(c, 0xAFDCF2); c.kr(20, 56, 9, 0xFFF3D6); for (x, y) in [(60.0, 48.0), (68, 45), (76, 49)] { c.kr(x, y, 6, 0xFFFFFF) }
            c.brdo(CGSize(width: 100, height: 150), [(0, 0.63), (0.25, 0.61), (0.5, 0.63), (0.75, 0.61), (1, 0.63)], 0x2B86C5)
            c.obl([(8, 88), (92, 86), (82, 108), (18, 108)], 0x4B5B6E); c.kv(8, 92, 82, 3, 0, 0xD2441F); c.kv(32, 74, 34, 14, 2, 0x7C8DA0); c.kv(42, 62, 16, 13, 2, 0x94A5B7); c.kv(48, 50, 3, 13, 0, 0x4B5B6E); linija(c, [(66, 80), (84, 72)], 3.6, 0x4B5B6E); linija(c, [(32, 80), (17, 73)], 3.6, 0x4B5B6E); for k in 0..<3 { c.kr(40 + Double(k) * 9, 81, 2.2, 0xFFF3D6) }; c.kr(88, 69, 5, 0xF4B90A); c.kr(88, 69, 2.6, 0xFFFFFF)
            c.brdo(CGSize(width: 100, height: 150), [(0, 0.71), (0.3, 0.69), (0.6, 0.715), (1, 0.69)], 0x1C6DA8)
            c.kv(24, 126, 42, 10, 5, 0x14152B); c.obl([(24, 131), (14, 123), (14, 139)], 0xD2441F); c.kr(63, 131, 4.8, 0xD2441F); for k in 0..<3 { c.kr(9 - Double(k) * 5, 131, 2.2, 0xFFFFFF, 0.6) }
        case .puzzle:
            pod(c, 0xF6C9A8)
            let k = Path { p in
                p.move(to: .init(x: 0, y: 0)); p.addLine(to: .init(x: 11, y: 0)); p.addArc(center: .init(x: 16, y: -3), radius: 6, startAngle: .degrees(150), endAngle: .degrees(30), clockwise: false); p.addLine(to: .init(x: 32, y: 0)); p.addLine(to: .init(x: 32, y: 11)); p.addArc(center: .init(x: 35, y: 16), radius: 6, startAngle: .degrees(-120), endAngle: .degrees(120), clockwise: false); p.addLine(to: .init(x: 32, y: 32)); p.addLine(to: .init(x: 0, y: 32)); p.closeSubpath()
            }
            for (x, y, u, f) in [(16.0, 104.0, 0.0, 0x1B7A5A), (50, 104, 0, 0x2F55C9), (16, 69, 0, 0xF4B90A), (57, 55, 17, 0xD2441F)] { var q = g; q.translateBy(x: x, y: y); q.rotate(by: .degrees(u)); var s = q; s.translateBy(x: 1.5, y: 3); s.fill(k, with: .color(.black.opacity(0.18))); q.fill(k, with: .color(Color(hex: UInt32(f)))); q.stroke(k, with: .color(.white.opacity(0.5)), lineWidth: 1) }
        case .naslovo:
            pod(c, 0xFFF6DC); for r in 0..<14 { c.kv(0, 36 + Double(r) * 9, 100, 0.7, 0, 0x9BC0E6) }; c.kv(17, 0, 0.9, 150, 0, 0xE58A8A)
            for (i, (t, x, w)) in [("G", 24.0, 40.0), ("D", 24, 52), ("Ž", 24, 34), ("B", 24, 46)].enumerated() { let y = 68 + Double(i) * 18; g.draw(Text(t).font(.system(size: 15, weight: .heavy, design: .rounded)).foregroundStyle(Color(hex: 0x2F55C9)), at: CGPoint(x: x + 3, y: y - 6)); var p = Path(); p.move(to: .init(x: x + 11, y: y - 3)); for s in 1...8 { p.addQuadCurve(to: .init(x: x + 11 + w / 8 * Double(s), y: y - 3), control: .init(x: x + 11 + w / 8 * (Double(s) - 0.5), y: y - (s % 2 == 0 ? 10 : -1))) }; g.stroke(p, with: .color(Color(hex: 0x2F55C9)), style: .init(lineWidth: 1.8, lineCap: .round)) }
            var q = g; q.translateBy(x: 76, y: 112); q.rotate(by: .degrees(38)); let d = Crtac(g: q); d.kv(-5, -36, 10, 52, 1, 0xF4B90A); d.kv(-1.6, -36, 3.2, 52, 0, 0xFFD75A); d.kv(-5, -44, 10, 9, 2, 0xF07A5A); d.obl([(-5, 16), (5, 16), (0, 27)], 0xF2D2A8); d.obl([(-1.8, 23), (1.8, 23), (0, 27)], 0x14152B)
        case .laznoznacenje:
            pod(c, 0x5B1F2B); for i in 0..<9 { c.kv(4 + Double(i) * 10.4, 34, 8.6, 34, 1, [0x8E2F2A, 0x1F5C55, 0xB9862F, 0x2D3F73][i % 4], 0.7) }; c.kv(0, 68, 100, 4, 0, 0x3A1019)
            c.obl([(8, 88), (50, 96), (50, 140), (8, 130)], 0xFFF6E3); c.obl([(92, 88), (50, 96), (50, 140), (92, 130)], 0xF1E2C4); for r in 0..<4 { linija(c, [(14, 98 + Double(r) * 8), (43, 104 + Double(r) * 8)], 1.4, 0xB9A98A) }
            // nos koji raste
            c.kr(74, 100, 16, 0xF2C09A); linija(c, [(66, 102), (32, 92)], 5.4, 0xE8A77E); c.kr(70, 95, 1.8, 0x14152B); c.kr(80, 95, 1.8, 0x14152B); c.kv(70, 108, 12, 2, 1, 0x8E3B2F); c.obl([(58, 90), (90, 88), (74, 64)], 0xF4B90A); c.kr(74, 65, 3, 0xD2441F)
        case .uljez:
            pod(c, 0xBDE4F5); c.brdo(CGSize(width: 100, height: 150), [(0, 0.55), (0.5, 0.5), (1, 0.56)], 0x9CCB7B); c.brdo(CGSize(width: 100, height: 150), [(0, 0.68), (0.5, 0.65), (1, 0.7)], 0x6DB56A)
            for (x, y, k, vuk) in [(24.0, 92.0, 0.62, false), (74, 90, 0.62, false), (48, 124, 1.15, true)] {
                let t: UInt32 = vuk ? 0x6B7280 : 0x3B3840; for a in [-12.0, -5, 5, 12] { c.kv(x + a * k - 2 * k, y + 8 * k, 4 * k, 14 * k, 1.5, t) }
                for (a, b, r) in [(-15.0, -3.0, 10.0), (-7, -11, 11), (6, -11, 11), (15, -3, 10), (0, 2, 13), (-10, 5, 9), (10, 5, 9)] { c.kr(x + a * k, y + b * k, r * k, 0xFFFBF0) }
                if vuk { c.obl([(x - 13, y - 14), (x - 12, y - 32), (x - 3, y - 20)], t); c.obl([(x + 13, y - 14), (x + 12, y - 32), (x + 3, y - 20)], t); c.kv(x - 13, y - 23, 26, 25, 10, t); c.obl([(x - 7, y - 6), (x + 7, y - 6), (x, y + 9)], 0x9AA1AD); c.kr(x, y + 6, 2.6, 0x14152B); c.obl([(x - 10, y - 13), (x - 3, y - 10), (x - 9, y - 8)], 0xF4B90A); c.obl([(x + 10, y - 13), (x + 3, y - 10), (x + 9, y - 8)], 0xF4B90A) } else { c.kv(x - 5 * k, y - 14 * k, 10 * k, 15 * k, 4 * k, t); c.kr(x - 2 * k, y - 8 * k, 1, 0xFFFFFF); c.kr(x + 2 * k, y - 8 * k, 1, 0xFFFFFF) }
            }
        case .kaladont:
            pod(c, 0xCDE8D0); c.kr(78, 50, 9, 0xFFF3D6); c.brdo(CGSize(width: 100, height: 150), [(0, 0.6), (0.3, 0.5), (0.6, 0.6), (1, 0.5)], 0x8FC79A); c.kv(0, 126, 100, 24, 0, 0x5E9C6B); c.kv(0, 122, 100, 2.4, 0, 0x4A3A35); for k in 0..<11 { c.kv(Double(k) * 10, 124, 4, 4, 0, 0x7A5A45) }
            c.kv(66, 84, 34, 30, 3, 0xD2441F); c.kv(80, 72, 22, 14, 2, 0xA8321A); c.kv(84, 75, 10, 9, 1, 0xBDE4F5); c.kv(68, 68, 7, 18, 1, 0x14152B); c.kr(63, 60, 5, 0xFFFFFF, 0.9); c.kr(54, 54, 7, 0xFFFFFF, 0.8); c.kr(42, 49, 9, 0xFFFFFF, 0.65)
            c.kv(4, 90, 26, 24, 2, 0x2F55C9); c.kv(35, 90, 26, 24, 2, 0xF4B90A); for (t, x, f) in [("KA", 17.0, 0xFFFFFF), ("LA", 48, 0x14152B)] { g.draw(Text(t).font(.system(size: 14, weight: .heavy)).foregroundStyle(Color(hex: UInt32(f))), at: CGPoint(x: x, y: 102)) }
            for x in [10.0, 24, 41, 55, 74, 92] { c.kr(x, 117, 5.4, 0x14152B); c.kr(x, 117, 2, 0xC5D4EF) }
        case .najduzarec:
            pod(c, 0xF07A5A); for (i, t) in ["B", "I", "B", "L", "I", "O"].enumerated() { let y = 62 + Double(i) * 13.5; plocica(c, t, 28 + Double(i) * 9.4, y, 17, i % 2 == 0 ? 0xFFF6E3 : 0xF4B90A, ugao: Double([-8, 6, -4, 8, -6, 5][i])) }
            for (x, y, t) in [(80.0, 60.0, "Š"), (16, 118, "Č"), (32, 134, "Ž")] { plocica(c, t, x, y, 14, 0xD85C3C, ugao: 14, slova: 0xF9B7A3) }
        case .zabranjene:
            pod(c, 0x7A1F5C); for (x, f) in [(20.0, 0xF4B90A), (80, 0x8FCBFF)] { c.obl([(x, 30), (x - 24, 150), (x + 24, 150)], UInt32(f), 0.18) }
            c.kv(24, 56, 52, 72, 6, 0xFFF6E3); c.kv(24, 56, 52, 19, 6, 0xF4B90A); c.kv(24, 68, 52, 8, 0, 0xF4B90A); g.draw(Text("VOZ").font(.system(size: 12, weight: .heavy)).foregroundStyle(Color.tinta), at: CGPoint(x: 50, y: 66))
            for (i, t) in ["šine", "stanica", "karta"].enumerated() { let y = 88 + Double(i) * 13; g.draw(Text(t).font(.system(size: 9, weight: .bold)).foregroundStyle(Color(hex: 0x6B6E80)), at: CGPoint(x: 50, y: y)); linija(c, [(33, y + 0.6), (67, y - 0.6)], 1.8, 0xD2441F) }
        }
    }
}
