import SwiftUI

private func boja(_ h: UInt32) -> Color { Color(hex: h) }

/// Brod odozgo, pramcem udesno: čamac (1), podmornica (2), razarač (3), nosač aviona (4).
struct BrodCrtez: View {
    let duzina: Int
    let uspravno: Bool
    let c: Double
    var potopljen = false

    var body: some View {
        let l = Double(duzina) * c
        Canvas { g0, v in
            var g = g0
            if uspravno { g.translateBy(x: v.width, y: 0); g.rotate(by: .degrees(90)) }
            // Sve mere su u stotim delovima polja.
            g.scaleBy(x: c / 100, y: c / 100)
            if potopljen { g.addFilter(.grayscale(0.9)); g.addFilter(.brightness(-0.25)) }
            switch duzina { case 1: camac(g); case 2: podmornica(g); case 3: razarac(g); default: nosac(g) }
        }
        .frame(width: uspravno ? c : l, height: uspravno ? l : c)
    }

    private func f(_ g: GraphicsContext, _ p: Path, _ h: UInt32) { g.fill(p, with: .color(boja(h))) }
    private func kv(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double = 4) -> Path { Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r) }
    private func kr(_ x: Double, _ y: Double, _ r: Double) -> Path { Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)) }

    /// Trup sa pramcem; `u` je uvlačenje od ivice.
    private func trup(_ d: Double, sirina: Double, nos: Double, _ u: Double = 0) -> Path {
        let a = 50 - sirina / 2 + u, b = 50 + sirina / 2 - u, x0 = 6 + u, x1 = d - 4 - u * 1.4
        var p = Path()
        p.move(to: CGPoint(x: x0 + 8, y: a)); p.addLine(to: CGPoint(x: x1 - nos, y: a))
        p.addCurve(to: CGPoint(x: x1, y: 50), control1: CGPoint(x: x1 - nos * 0.45, y: a), control2: CGPoint(x: x1 - nos * 0.1, y: 40))
        p.addCurve(to: CGPoint(x: x1 - nos, y: b), control1: CGPoint(x: x1 - nos * 0.1, y: 60), control2: CGPoint(x: x1 - nos * 0.45, y: b))
        p.addLine(to: CGPoint(x: x0 + 8, y: b)); p.addQuadCurve(to: CGPoint(x: x0, y: b - 10), control: CGPoint(x: x0, y: b))
        p.addLine(to: CGPoint(x: x0, y: a + 10)); p.addQuadCurve(to: CGPoint(x: x0 + 8, y: a), control: CGPoint(x: x0, y: a)); p.closeSubpath()
        return p
    }
    private func pena(_ g: GraphicsContext, _ p: Path) { g.stroke(p, with: .color(.white.opacity(0.55)), style: StrokeStyle(lineWidth: 9, lineJoin: .round)) }
    private func kupola(_ g: GraphicsContext, _ x: Double, _ r: Double, _ h: UInt32, _ cev: Double) {
        for dy in [-r * 0.4, r * 0.4] { f(g, kv(x, 50 + dy - 2.6, cev, 5.2, 2), 0x2B3340) }
        f(g, kr(x, 50, r), 0x2B3340); f(g, kr(x, 50, r - 3.5), h)
    }

    private func camac(_ g: GraphicsContext) {
        let t = trup(100, sirina: 58, nos: 44); pena(g, t)
        f(g, t, 0xFFFFFF); f(g, trup(100, sirina: 58, nos: 44, 7), 0xF4B90A)
        f(g, kv(24, 34, 30, 32, 7), 0xFFFFFF); f(g, kv(46, 37, 9, 26, 4), 0x2F6FA8)
        f(g, kv(2, 40, 11, 8, 2), 0x2B3340); f(g, kv(2, 52, 11, 8, 2), 0x2B3340); f(g, kr(33, 50, 6), 0xE2573A)
    }

    private func podmornica(_ g: GraphicsContext) {
        let t = Path(roundedRect: CGRect(x: 14, y: 27, width: 176, height: 46), cornerRadius: 23); pena(g, t)
        // Krila i propeler.
        f(g, kv(24, 13, 16, 74, 6), 0x176B77); f(g, kv(138, 17, 14, 66, 6), 0x176B77); f(g, kv(5, 32, 9, 36, 4), 0xF4B90A)
        f(g, t, 0x23929E)
        var d = g; d.clip(to: t); f(d, kv(10, 52, 190, 30, 0), 0x1B7985)
        for x in [38.0, 160] { f(g, kr(x, 50, 6), 0x176B77) }
        f(g, kv(74, 34, 50, 32, 16), 0x145963); f(g, kv(79, 38, 40, 24, 12), 0xF4B90A); f(g, kr(106, 50, 6), 0x2B3340); f(g, kv(86, 47, 13, 6, 3), 0x2B3340)
    }

    private func razarac(_ g: GraphicsContext) {
        let t = trup(300, sirina: 62, nos: 96); pena(g, t)
        f(g, t, 0xA33621); f(g, trup(300, sirina: 62, nos: 96, 6), 0xE2573A)
        f(g, kr(38, 50, 17), 0xFFFFFF); f(g, kr(38, 50, 12.5), 0xE2573A); f(g, kv(33, 41, 4, 18, 1), 0xFFFFFF); f(g, kv(40, 41, 4, 18, 1), 0xFFFFFF); f(g, kv(35, 48, 7, 4, 1), 0xFFFFFF)
        f(g, kv(70, 30, 108, 40, 9), 0xB8412A); f(g, kv(76, 34, 96, 32, 7), 0xFFF1DE)
        for x in [92.0, 118] { f(g, kr(x, 50, 10), 0x2B3340); f(g, kr(x, 50, 6), 0x6B7787) }
        f(g, kv(140, 37, 26, 26, 5), 0xE9D5B8); f(g, kv(160, 38, 8, 24, 3), 0x2F6FA8)
        kupola(g, 200, 14, 0xFFC7A8, 34); kupola(g, 240, 10, 0xFFC7A8, 26)
    }

    private func nosac(_ g: GraphicsContext) {
        var t = Path()
        t.addLines([CGPoint(x: 8, y: 20), CGPoint(x: 250, y: 12), CGPoint(x: 300, y: 12), CGPoint(x: 392, y: 32), CGPoint(x: 392, y: 66), CGPoint(x: 300, y: 82), CGPoint(x: 250, y: 90), CGPoint(x: 90, y: 90), CGPoint(x: 60, y: 82), CGPoint(x: 8, y: 80)]); t.closeSubpath()
        g.stroke(t, with: .color(.white.opacity(0.55)), style: StrokeStyle(lineWidth: 10, lineJoin: .round))
        g.stroke(t, with: .color(boja(0x4A2C8E)), style: StrokeStyle(lineWidth: 5, lineJoin: .round)); f(g, t, 0x6C43C0)
        // Pista ukoso, pa isprekidana linija.
        var d = g; d.clip(to: t)
        var p = Path(); p.move(to: CGPoint(x: 0, y: 62)); p.addLine(to: CGPoint(x: 400, y: 40))
        d.stroke(p, with: .color(boja(0x4A2C8E)), lineWidth: 34); d.stroke(p, with: .color(.white), style: StrokeStyle(lineWidth: 3.5, dash: [18, 13]))
        f(g, kv(160, 70, 74, 17, 5), 0xFFF1DE); f(g, kv(176, 74, 22, 9, 3), 0x2F6FA8); f(g, kr(218, 78.5, 6), 0xF4B90A)
        for (x, y) in [(278.0, 72.0), (118, 26), (160, 24), (322, 24)] { avion(g, x, y, 0.62, 0xFFFFFF) }
    }

    fileprivate func avion(_ g0: GraphicsContext, _ x: Double, _ y: Double, _ k: Double, _ h: UInt32) { crtajAvion(g0, x, y, k, h) }
}

/// Mlaznjak odozgo, nosom udesno; `k` = 1 daje raspon oko 36.
private func crtajAvion(_ g0: GraphicsContext, _ x: Double, _ y: Double, _ k: Double, _ h: UInt32) {
    var g = g0; g.translateBy(x: x, y: y); g.scaleBy(x: k, y: k)
    var p = Path(); p.addLines([CGPoint(x: 22, y: 0), CGPoint(x: 10, y: -4), CGPoint(x: -4, y: -18), CGPoint(x: -10, y: -18), CGPoint(x: -4, y: -4), CGPoint(x: -14, y: -4), CGPoint(x: -20, y: -10), CGPoint(x: -23, y: -10), CGPoint(x: -20, y: 0),
                                CGPoint(x: -23, y: 10), CGPoint(x: -20, y: 10), CGPoint(x: -14, y: 4), CGPoint(x: -4, y: 4), CGPoint(x: -10, y: 18), CGPoint(x: -4, y: 18), CGPoint(x: 10, y: 4)]); p.closeSubpath()
    g.fill(p, with: .color(Color(hex: h))); g.fill(Path(ellipseIn: CGRect(x: 6, y: -2.5, width: 9, height: 5)), with: .color(Color(hex: 0x2F6FA8)))
}

/// Napad preko table: raketa leti u luku, torpedo seče red, avioni bacaju bombe. Sve zavisi samo od vremena `t`.
struct NapadCrtez: View {
    let oruzje: Brodovi.Oruzje?
    let polja: [Int]
    let ishod: [Int: Int]
    let c: Double
    let pocetak: Date
    /// Trenutak udara; do tada tabla ne otkriva šta je pogođeno.
    static let udar = 0.85, trajanje = 1.75

    var body: some View {
        TimelineView(.animation) { v in
            Canvas { g, vel in
                let t = v.date.timeIntervalSince(pocetak), m = 3 * c
                var g = g; g.translateBy(x: m, y: m)
                guard t < Self.trajanje, !polja.isEmpty else { return }
                let s = polja.map(sredina)
                switch oruzje {
                case .torpedo: torpedo(g, t, s)
                case .avioni: avioni(g, t, s)
                default: raketa(g, t, CGPoint(x: s.map(\.x).reduce(0, +) / Double(s.count), y: s.map(\.y).reduce(0, +) / Double(s.count)), velika: oruzje == .raketa)
                }
                for (i, p) in polja.enumerated() { udar(g, t - Self.udar - kasni(i), s[i], ishod[p] ?? 1) }
            }
            .frame(width: c * 16, height: c * 16).offset(x: -3 * c, y: -3 * c)
        }
        .allowsHitTesting(false).accessibilityHidden(true)
    }

    private func sredina(_ p: Int) -> CGPoint { CGPoint(x: (Double(p % 10) + 0.5) * c, y: (Double(p / 10) + 0.5) * c) }
    private func kasni(_ i: Int) -> Double { oruzje == .avioni ? Double(i) * 0.08 : oruzje == .raketa ? Double(i % 3) * 0.05 : 0 }

    private func raketa(_ g: GraphicsContext, _ t: Double, _ cilj: CGPoint, velika: Bool) {
        let od = CGPoint(x: c * 1.5, y: c * 13), kraj = Self.udar
        func mesto(_ u: Double) -> CGPoint {
            // Kvadratna kriva preko tačke visoko iznad cilja.
            let q = CGPoint(x: (od.x + cilj.x) / 2 - c, y: min(cilj.y - c * 4, c * 2)), a = 1 - u
            return CGPoint(x: a * a * od.x + 2 * a * u * q.x + u * u * cilj.x, y: a * a * od.y + 2 * a * u * q.y + u * u * cilj.y)
        }
        let u = pow(min(1, t / kraj), 1.25)
        // Dim ostaje za raketom i širi se.
        for k in 0..<16 {
            let uk = Double(k) / 16; guard uk < u else { break }
            let star = t - pow(uk, 0.8) * kraj; guard star < 0.7 else { continue }
            let m = mesto(uk), r = c * (0.12 + star * 0.5)
            g.fill(Path(ellipseIn: CGRect(x: m.x - r, y: m.y - r, width: 2 * r, height: 2 * r)), with: .color(.white.opacity(0.75 * (1 - star / 0.7))))
        }
        guard u < 1 else { return }
        let p = mesto(u), n = mesto(min(1, u + 0.02)), k = (velika ? 1.5 : 1.0) * (1 + sin(u * .pi) * 0.9) * c / 60
        var r = g; r.translateBy(x: p.x, y: p.y); r.rotate(by: .radians(atan2(n.y - p.y, n.x - p.x))); r.scaleBy(x: k, y: k)
        let pl = 14 + 6 * sin(t * 60)
        func tri(_ a: CGPoint, _ b: CGPoint, _ d: CGPoint, _ h: UInt32) { var q = Path(); q.addLines([a, b, d]); q.closeSubpath(); r.fill(q, with: .color(Color(hex: h))) }
        tri(CGPoint(x: -20, y: -6), CGPoint(x: -20 - pl, y: 0), CGPoint(x: -20, y: 6), 0xF5852A); tri(CGPoint(x: -20, y: -3), CGPoint(x: -20 - pl * 0.6, y: 0), CGPoint(x: -20, y: 3), 0xFFE07A)
        tri(CGPoint(x: -20, y: -15), CGPoint(x: -4, y: -6), CGPoint(x: -20, y: -4), 0xA92A1B); tri(CGPoint(x: -20, y: 15), CGPoint(x: -4, y: 6), CGPoint(x: -20, y: 4), 0xA92A1B)
        r.fill(Path(roundedRect: CGRect(x: -20, y: -7, width: 32, height: 14), cornerRadius: 3), with: .color(.white)); r.fill(Path(CGRect(x: -20, y: 1, width: 32, height: 6)), with: .color(Color(hex: 0xD6DCE4)))
        var nos = Path(); nos.move(to: CGPoint(x: 11, y: -7)); nos.addQuadCurve(to: CGPoint(x: 11, y: 7), control: CGPoint(x: 38, y: 0)); nos.closeSubpath(); r.fill(nos, with: .color(Color(hex: 0xE2331A)))
        r.fill(Path(ellipseIn: CGRect(x: -2, y: -4, width: 8, height: 8)), with: .color(Color(hex: 0x2F6FA8)))
    }

    private func torpedo(_ g: GraphicsContext, _ t: Double, _ s: [CGPoint]) {
        let a = -c * 1.5, b = s.last!.x, x = a + (b - a) * min(1, t / Self.udar), y = s[0].y
        for k in 0..<18 { let d = Double(k) * c * 0.32, px = x - c * 0.5 - d; guard px > a else { break }; let r = c * 0.09 * (1 + Double(k % 3) * 0.4)
            g.fill(Path(ellipseIn: CGRect(x: px - r, y: y - r + sin(Double(k) * 2 + t * 9) * c * 0.1, width: 2 * r, height: 2 * r)), with: .color(.white.opacity(max(0, 0.9 - Double(k) * 0.05)))) }
        guard t < Self.udar else { return }
        g.fill(Path(roundedRect: CGRect(x: x - c * 0.5, y: y - c * 0.13, width: c * 0.9, height: c * 0.26), cornerRadius: c * 0.13), with: .color(Color(hex: 0x2B3340)))
        g.fill(Path(roundedRect: CGRect(x: x + c * 0.12, y: y - c * 0.13, width: c * 0.28, height: c * 0.26), cornerRadius: c * 0.13), with: .color(Color(hex: 0xE2331A)))
        g.fill(Path(CGRect(x: x - c * 0.56, y: y - c * 0.2, width: c * 0.12, height: c * 0.4)), with: .color(Color(hex: 0xF4B90A)))
    }

    private func avioni(_ g: GraphicsContext, _ t: Double, _ s: [CGPoint]) {
        let x = -c * 3 + c * 17 * t / 1.3, y = s[0].y
        for (dx, dy) in [(0.0, 0.0), (-1.5, -1.3), (-1.5, 1.3)] {
            crtajAvion(g, x + dx * c + c * 0.25, y + dy * c + c * 0.55, c / 22, 0x1F6CA5)
            crtajAvion(g, x + dx * c, y + dy * c, c / 20, 0xFFFFFF)
        }
        for (i, p) in s.enumerated() {
            let u = (t - 0.45 - Double(i) * 0.08) / 0.4; guard (0..<1).contains(u) else { continue }
            let r = c * (0.34 - 0.18 * u); g.fill(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r - c * (1 - u) * 0.8, width: 2 * r, height: 2 * r)), with: .color(Color(hex: 0x2B3340)))
        }
    }

    /// Pogodak: eksplozija u tri sloja sa iskrama; promašaj: krugovi na vodi i kapljice.
    private func udar(_ g: GraphicsContext, _ t: Double, _ p: CGPoint, _ v: Int) {
        guard t > 0, t < 0.8 else { return }
        let u = t / 0.8, van = 1 - pow(1 - u, 3)
        if v == 1 {
            for k in 0..<2 { let r = c * (0.15 + van * (0.55 + Double(k) * 0.35)); g.stroke(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r)), with: .color(.white.opacity(1 - u)), lineWidth: c * 0.1 * (1 - u)) }
            for k in 0..<7 { let a = Double(k) / 7 * 2 * .pi, d = c * 0.6 * van, h = sin(u * .pi) * c * 0.8, r = c * 0.09 * (1 - u * 0.5)
                g.fill(Path(ellipseIn: CGRect(x: p.x + cos(a) * d - r, y: p.y + sin(a) * d * 0.5 - h - r, width: 2 * r, height: 2 * r)), with: .color(.white.opacity(1 - u * 0.6))) }
            return
        }
        func zvezda(_ r: Double, _ h: UInt32, _ n: Int, _ okret: Double) {
            var q = Path()
            for k in 0..<(2 * n) { let a = Double(k) / Double(n) * .pi + okret, d = k % 2 == 0 ? r : r * 0.62; let x = CGPoint(x: p.x + cos(a) * d, y: p.y + sin(a) * d); k == 0 ? q.move(to: x) : q.addLine(to: x) }
            q.closeSubpath(); g.fill(q, with: .color(Color(hex: h).opacity(u > 0.6 ? (1 - u) / 0.4 : 1)))
        }
        zvezda(c * 1.25 * van, 0xE2331A, 9, 0.2); zvezda(c * 0.95 * van, 0xF5852A, 8, 0.7); zvezda(c * 0.6 * van, 0xFFE07A, 7, 0.1)
        for k in 0..<8 { let a = Double(k) / 8 * 2 * .pi + 0.3, d = c * 1.7 * van, r = c * 0.1 * (1 - u); g.fill(Path(ellipseIn: CGRect(x: p.x + cos(a) * d - r, y: p.y + sin(a) * d - r, width: 2 * r, height: 2 * r)), with: .color(Color(hex: 0xFFE07A))) }
    }
}

/// Mina i sanduk na otkrivenom polju.
struct MinaCrtez: View {
    var body: some View {
        Canvas { g, v in
            let c = v.width, o = CGPoint(x: c / 2, y: c / 2)
            for k in 0..<8 { let a = Double(k) / 8 * 2 * .pi; var p = Path(); p.move(to: o); p.addLine(to: CGPoint(x: o.x + cos(a) * c * 0.44, y: o.y + sin(a) * c * 0.44)); g.stroke(p, with: .color(Color(hex: 0x2B3340)), style: StrokeStyle(lineWidth: c * 0.11, lineCap: .round)) }
            g.fill(Path(ellipseIn: CGRect(x: c * 0.2, y: c * 0.2, width: c * 0.6, height: c * 0.6)), with: .color(Color(hex: 0x2B3340))); g.fill(Path(ellipseIn: CGRect(x: c * 0.38, y: c * 0.38, width: c * 0.24, height: c * 0.24)), with: .color(Color(hex: 0xE2331A)))
        }
    }
}
struct SandukCrtez: View {
    var body: some View {
        Canvas { g, v in
            let c = v.width
            g.fill(Path(roundedRect: CGRect(x: c * 0.14, y: c * 0.2, width: c * 0.72, height: c * 0.62), cornerRadius: c * 0.08), with: .color(Color(hex: 0xB9773F)))
            g.fill(Path(CGRect(x: c * 0.14, y: c * 0.4, width: c * 0.72, height: c * 0.1)), with: .color(Color(hex: 0x8A5327))); g.fill(Path(roundedRect: CGRect(x: c * 0.4, y: c * 0.34, width: c * 0.2, height: c * 0.24), cornerRadius: c * 0.04), with: .color(Color(hex: 0xF4B90A)))
        }
    }
}
