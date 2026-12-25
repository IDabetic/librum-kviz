import SwiftUI

/// Grad pri dnu ekrana, u tonu boje dana ili noći. Noću gore prozori i neko stoji ispod svetiljke.
struct GradCrtez: View {
    let nebo: Color
    let noc: Bool
    let sunce: Bool
    let seme: Int

    private func s(_ i: Int, _ k: Int = 0) -> Double { let x = sin(Double(i) * 127.1 + Double(k) * 311.7) * 43758.5453; return x - floor(x) }

    var body: some View {
        Canvas { g, v in
            let w = v.width, h = v.height, zuta = Color(hex: 0xF4B90A)
            func kv(_ x: Double, _ y: Double, _ a: Double, _ b: Double, _ r: Double = 0) -> Path { Path(roundedRect: CGRect(x: x, y: y, width: a, height: b), cornerRadius: r) }
            func kr(_ x: Double, _ y: Double, _ r: Double) -> Path { Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)) }
            g.fill(kv(0, 0, w, h), with: .color(nebo))
            if noc {
                for i in 0..<40 { g.fill(kr(s(i) * w, s(i, 1) * h * 0.62, 0.8 + s(i, 2) * 1.6), with: .color(.white.opacity(0.55))) }
                g.fill(kr(w * 0.86, h * 0.2, 27), with: .color(Color(hex: 0xFFEFC0))); g.fill(kr(w * 0.86 - 12, h * 0.2 - 6, 24), with: .color(nebo))
            } else if sunce {
                for k in 1...3 { g.fill(kr(w * 0.8, h * 0.17, 34 + Double(k) * 34), with: .color(.white.opacity(0.1))) }
                g.fill(kr(w * 0.8, h * 0.17, 38), with: .color(.white.opacity(0.45)))
            }
            // Dva reda kuća; prednji je tamniji.
            for (red, ton) in [0.12, 0.26].enumerated() {
                let dno = h * (red == 0 ? 0.8 : 0.86), n = red == 0 ? 7 : 6, sw = w / Double(n - 1)
                for i in 0..<n {
                    let kx = Double(i) * sw - sw * 0.6 + s(i, red) * 10, kw = sw * (0.86 + s(i, red + 4) * 0.2), kh = (red == 0 ? 110 : 62) + s(i, red + 8) * 90, y = dno - kh
                    var p = kv(kx, y, kw, h - y)
                    switch Int(s(i, red + 12) * 3) {
                    case 0: p.addLines([CGPoint(x: kx - 5, y: y + 1), CGPoint(x: kx + kw / 2, y: y - 30), CGPoint(x: kx + kw + 5, y: y + 1)])
                    case 1: p.addPath(kv(kx + kw * 0.6, y - 20, 10, 22))
                    default: p.addPath(kv(kx - 4, y - 7, kw + 8, 9, 2))
                    }
                    g.fill(p, with: .color(nebo)); g.fill(p, with: .color(.black.opacity(ton)))
                    for a in 0..<2 { for b in 0..<5 where Double(b) * 28 + 42 < kh + 20 {
                        let gori = s(i * 10 + b, a + red * 5 + (noc ? seme : 0)) > (noc ? 0.55 : 0.2)
                        if gori { g.fill(kv(kx + kw * (a == 0 ? 0.2 : 0.58), y + 14 + Double(b) * 28, 11, 15, 2), with: .color(noc ? zuta : .white.opacity(0.28))) }
                    } }
                }
            }
            g.fill(kv(0, h * 0.86, w, h * 0.14), with: .color(nebo)); g.fill(kv(0, h * 0.86, w, h * 0.14), with: .color(.black.opacity(0.42)))
            guard noc else { return }
            // Svetiljka i čovek sa šeširom.
            let x = w * 0.2, t = h * 0.866
            var snop = Path(); snop.addLines([CGPoint(x: x + 24, y: t - 112), CGPoint(x: x - 16, y: t), CGPoint(x: x + 64, y: t)]); snop.closeSubpath(); g.fill(snop, with: .color(zuta.opacity(0.28)))
            let crna = Color(hex: 0x0B0B14)
            g.fill(kv(x - 24, t - 122, 5, 122), with: .color(crna)); g.fill(kv(x - 24, t - 122, 50, 5, 2), with: .color(crna)); g.fill(kr(x + 24, t - 114, 6), with: .color(zuta))
            g.fill(kv(x + 14, t - 42, 21, 42, 7), with: .color(crna)); g.fill(kr(x + 24.5, t - 49, 7.5), with: .color(crna)); g.fill(kv(x + 12, t - 55, 25, 4, 2), with: .color(crna)); g.fill(kv(x + 17, t - 63, 15, 10, 3), with: .color(crna))
        }
        .accessibilityHidden(true)
    }
}
