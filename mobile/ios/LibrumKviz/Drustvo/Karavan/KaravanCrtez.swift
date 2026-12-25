import SwiftUI

extension Karavan.Roba {
    var naziv: String { ["So", "Med", "Platno", "Vuna", "Svila", "Biber", "Zlato"][rawValue] }
    var boja: Color { Color(hex: [0xDCEBF2, 0xFFD36B, 0xA9CDF0, 0xF3E3C6, 0xF2A7C6, 0xD98E6B, 0xF4B90A][rawValue]) }
}

/// Crtež robe na kartici i u sanduku.
struct RobaCrtez: View {
    let roba: Karavan.Roba
    var body: some View {
        Canvas { g, v in
            let c = min(v.width, v.height) / 40; var x = g; x.translateBy(x: (v.width - 40 * c) / 2, y: (v.height - 40 * c) / 2); x.scaleBy(x: c, y: c)
            func kv(_ a: Double, _ b: Double, _ w: Double, _ h: Double, _ r: Double, _ f: UInt32) { x.fill(Path(roundedRect: CGRect(x: a, y: b, width: w, height: h), cornerRadius: r), with: .color(Color(hex: f))) }
            func kr(_ a: Double, _ b: Double, _ r: Double, _ f: UInt32) { kv(a - r, b - r, 2 * r, 2 * r, r, f) }
            func dzak(_ s: UInt32, _ t: UInt32, _ gore: UInt32) { kr(20, 13, 9, gore); kv(6, 13, 28, 24, 9, s); kv(6, 26, 28, 11, 7, t); kv(5, 12, 30, 5.5, 2.7, t) }
            switch roba {
            case .so: dzak(0xF7F3E6, 0xCFC3A8, 0xFFFFFF); for (a, b) in [(15.0, 8.0), (20, 6), (25, 9)] { kv(a - 2, b - 2, 4, 4, 1, 0xBFDCE8) }
            case .med: kv(8, 12, 24, 25, 7, 0xE79A17); kv(8, 27, 24, 10, 6, 0xB86F0B); kv(7, 7, 26, 7, 3, 0x8A5327); kv(12, 18, 16, 10, 3, 0xFFF3D6); kr(20, 23, 3, 0xE79A17)
            case .platno: for (i, f) in [(0, 0x2B62C9), (1, 0x5E93E6), (2, 0x2B62C9)] as [(Int, UInt32)] { kv(5, 8 + Double(i) * 9, 27, 9, 4.5, f); kr(32, 12.5 + Double(i) * 9, 4.5, 0xDCE9FB); kr(32, 12.5 + Double(i) * 9, 2, f) }
            case .vuna: kr(20, 21, 15, 0xFFF9EC); var p = Path(); for i in 0..<4 { let d = Double(i) * 5; p.move(to: CGPoint(x: 8 + d, y: 14 + d * 0.3)); p.addQuadCurve(to: CGPoint(x: 18 + d, y: 34 - d * 0.6), control: CGPoint(x: 8 + d * 1.6, y: 27)) }; x.stroke(p, with: .color(Color(hex: 0xC9AF80)), style: StrokeStyle(lineWidth: 2.2, lineCap: .round)); kv(27, 32, 10, 2.2, 1.1, 0xC9AF80)
            case .svila: var p = Path(); p.move(to: CGPoint(x: 5, y: 9)); p.addCurve(to: CGPoint(x: 35, y: 9), control1: CGPoint(x: 14, y: 2), control2: CGPoint(x: 26, y: 16)); p.addLine(to: CGPoint(x: 35, y: 30)); p.addCurve(to: CGPoint(x: 5, y: 32), control1: CGPoint(x: 26, y: 38), control2: CGPoint(x: 14, y: 23)); p.closeSubpath(); x.fill(p, with: .color(Color(hex: 0xC2266F)))
                var q = Path(); q.move(to: CGPoint(x: 5, y: 15)); q.addCurve(to: CGPoint(x: 35, y: 15), control1: CGPoint(x: 14, y: 8), control2: CGPoint(x: 26, y: 22)); q.move(to: CGPoint(x: 5, y: 25)); q.addCurve(to: CGPoint(x: 35, y: 24), control1: CGPoint(x: 14, y: 17), control2: CGPoint(x: 26, y: 32)); x.stroke(q, with: .color(Color(hex: 0xF7A9CB)), lineWidth: 2.6)
            case .biber: dzak(0xC98F57, 0x9A6231, 0x3A2A22); for (a, b) in [(14.0, 8.0), (19, 6), (25, 8), (21, 10)] { kr(a, b, 2, 0x7A5A48) }; kr(20, 24, 4, 0x5A3517)
            case .zlato: for (a, b, n) in [(12.0, 34.0, 3), (27, 34, 4), (19.5, 37, 2)] { for i in 0..<n { let y = b - Double(i) * 5; kv(a - 8, y - 4, 16, 5.5, 2.5, 0xB97F06); kv(a - 8, y - 5.5, 16, 4.6, 2.3, 0xFFD85C) } }; kr(27, 9, 4.5, 0xFFD85C); kr(27, 9, 2.4, 0xB97F06)
            }
        }
        .accessibilityHidden(true)
    }
}

/// Brda u sumrak, put i kamena kapija sa barjakom.
struct KaravanPut: View {
    var body: some View {
        Canvas { g, v in
            let w = v.width, h = v.height, t = h * 0.8
            func kv(_ x: Double, _ y: Double, _ a: Double, _ b: Double, _ r: Double, _ f: UInt32) { g.fill(Path(roundedRect: CGRect(x: x, y: y, width: a, height: b), cornerRadius: r), with: .color(Color(hex: f))) }
            func brdo(_ b: [(Double, Double)], _ f: UInt32) { var p = Path(); p.move(to: CGPoint(x: 0, y: h)); p.addLine(to: CGPoint(x: 0, y: h * b[0].1)); for i in 1..<b.count { let a = b[i - 1], n = b[i], m = (a.0 + n.0) / 2 * w; p.addCurve(to: CGPoint(x: n.0 * w, y: n.1 * h), control1: CGPoint(x: m, y: a.1 * h), control2: CGPoint(x: m, y: n.1 * h)) }; p.addLine(to: CGPoint(x: w, y: h)); p.closeSubpath(); g.fill(p, with: .color(Color(hex: f))) }
            g.fill(Path(CGRect(origin: .zero, size: v)), with: .linearGradient(Gradient(colors: [Color(hex: 0xF7A65E), Color(hex: 0xFFD99A)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: t)))
            let r = 34.0; kv(w * 0.3 - r * 1.5, h * 0.42 - r * 1.5, r * 3, r * 3, r * 1.5, 0xFFE3A6); kv(w * 0.3 - r, h * 0.42 - r, r * 2, r * 2, r, 0xFFF3D0)
            brdo([(0, 0.52), (0.22, 0.42), (0.45, 0.58), (0.7, 0.4), (1, 0.55)], 0xE28B5B); brdo([(0, 0.62), (0.3, 0.68), (0.55, 0.55), (0.8, 0.66), (1, 0.6)], 0xC26A48); brdo([(0, 0.74), (0.35, 0.69), (0.7, 0.77), (1, 0.72)], 0x7E8F4E)
            // Čempresi i zemlja.
            for (x, k) in [(0.05, 1.0), (0.12, 0.72), (0.5, 0.6), (0.56, 0.8)] { let a = 13 * k, b = 62 * k; g.fill(Path(ellipseIn: CGRect(x: w * x - a / 2, y: t - b, width: a, height: b + 6)), with: .color(Color(hex: 0x3F5A35))) }
            kv(0, t, w, h - t, 0, 0xE0B376); kv(0, t, w, 5, 0, 0xF1CD94); for i in 0..<9 { kv(Double(i) * w / 8.3 + 6, t + 16 + Double(i % 3) * 9, 20, 3, 1.5, 0xC4935A) }
            // Kapija sa kulama.
            let x = w - 104, y = t - 128
            kv(x - 16, y, 34, 134, 2, 0xB08D6A); kv(x + 74, y, 40, 134, 2, 0xB08D6A); kv(x + 12, y + 14, 70, 44, 0, 0xC7A27C)
            for i in 0..<3 { kv(x - 18 + Double(i) * 14, y - 10, 10, 14, 1, 0xB08D6A); kv(x + 72 + Double(i) * 14, y - 10, 10, 14, 1, 0xB08D6A) }
            for i in 0..<5 { kv(x + 16 + Double(i) * 13, y + 6, 8, 10, 1, 0xC7A27C) }
            var luk = Path(); luk.move(to: CGPoint(x: x + 18, y: t + 5)); luk.addLine(to: CGPoint(x: x + 18, y: y + 68)); luk.addArc(center: CGPoint(x: x + 46, y: y + 68), radius: 28, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false); luk.addLine(to: CGPoint(x: x + 74, y: t + 5)); luk.closeSubpath(); g.fill(luk, with: .color(Color(hex: 0x5A3A2C)))
            for (a, b) in [(-8.0, 30.0), (4, 62), (-10, 96), (84, 34), (96, 70), (82, 104)] { kv(x + a, y + b, 13, 6, 1.5, 0x957350) }
            kv(x - 1, y - 58, 3, 50, 0, 0x5A3A2C); var z = Path(); z.addLines([CGPoint(x: x + 2, y: y - 57), CGPoint(x: x + 38, y: y - 47), CGPoint(x: x + 2, y: y - 36)]); z.closeSubpath(); g.fill(z, with: .color(Color(hex: 0xC8412A)))
        }
        .accessibilityHidden(true)
    }
}

/// Magarac i kola sa sandukom; poklopac se diže kad carinik otvori.
struct KaravanKola: View {
    var otvoreno: Bool
    var body: some View {
        Canvas { g, v in
            let c = v.width / 190; var x = g; x.scaleBy(x: c, y: c)
            func kv(_ a: Double, _ b: Double, _ w: Double, _ h: Double, _ r: Double, _ f: UInt32) { x.fill(Path(roundedRect: CGRect(x: a, y: b, width: w, height: h), cornerRadius: r), with: .color(Color(hex: f))) }
            func obl(_ t: [(Double, Double)], _ f: UInt32) { var p = Path(); p.addLines(t.map { CGPoint(x: $0.0, y: $0.1) }); p.closeSubpath(); x.fill(p, with: .color(Color(hex: f))) }
            // Magarac gleda udesno, ka kapiji.
            for (a, f) in [(122.0, 0x6F6A72), (150, 0x6F6A72), (128, 0x8E8892), (156, 0x8E8892)] as [(Double, UInt32)] { kv(a, 84, 7, 26, 2, f); kv(a, 106, 7, 5, 1, 0x3B3840) }
            kv(118, 60, 50, 30, 13, 0x8E8892); kv(122, 78, 42, 12, 6, 0xC9C3CC); obl([(152, 66), (160, 38), (174, 40), (168, 78)], 0x8E8892)
            obl([(161, 22), (157, 4), (166, 20)], 0x6F6A72); obl([(168, 22), (169, 3), (174, 21)], 0x8E8892)
            kv(156, 18, 24, 20, 8, 0x8E8892); kv(170, 25, 17, 13, 6, 0xE3DEE5); kv(168, 23, 3.4, 3.8, 1.7, 0x20252E); kv(181, 29, 2.4, 2.4, 1.2, 0x3B3840)
            obl([(150, 62), (156, 38), (160, 36), (156, 64)], 0x4A4650); kv(113, 64, 4, 24, 2, 0x6F6A72); kv(111, 84, 8, 10, 4, 0x4A4650)
            kv(130, 56, 24, 10, 3, 0xC8412A); kv(130, 62, 24, 3, 0, 0xF4B90A)
            // Kola i sanduk.
            kv(60, 84, 74, 5, 2, 0x5A3A2C); kv(6, 80, 92, 11, 3, 0x7A4A23)
            kv(20, 44, 64, 37, 4, 0xB9773F); kv(20, 64, 64, 17, 4, 0x9A5F30); for a in [30.0, 68] { kv(a, 44, 6, 37, 0, 0x5A3A2C) }
            if otvoreno { kv(20, 40, 64, 7, 2, 0x3B2A20); obl([(18, 40), (24, 12), (86, 12), (86, 40)], 0xD79A5B); obl([(24, 36), (28, 17), (81, 17), (81, 36)], 0x9A5F30) }
            else { kv(17, 35, 70, 14, 5, 0xD79A5B); kv(46, 41, 12, 13, 3, 0xF4B90A); kv(50.5, 45, 3, 5, 1.5, 0x5A3A2C) }
            for a in [28.0, 76] { kv(a - 19, 73, 38, 38, 19, 0x5A3A2C); kv(a - 14, 78, 28, 28, 14, 0xE0B376); for k in 0..<4 { var q = x; q.translateBy(x: a, y: 92); q.rotate(by: .degrees(Double(k) * 45)); q.fill(Path(CGRect(x: -15, y: -1.7, width: 30, height: 3.4)), with: .color(Color(hex: 0x5A3A2C))) }; kv(a - 5, 87, 10, 10, 5, 0xF4B90A) }
        }
        .aspectRatio(190 / 112, contentMode: .fit).accessibilityHidden(true)
    }
}
