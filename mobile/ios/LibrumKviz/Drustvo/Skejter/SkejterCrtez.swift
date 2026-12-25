import SwiftUI

/// Crta jedan kadar: pozadinu po visini, police sa knjigama, predmete i skejtera. Svet je širok 400, y raste naviše.
@MainActor
struct SkejterCrtez {
    let svet: SkejterSvet
    let igra: SkejterIgra
    let glava: Image?
    private static let mirno = UIAccessibility.isReduceMotionEnabled

    private func b(_ h: UInt32, _ a: Double = 1) -> GraphicsContext.Shading { .color(Color(hex: h).opacity(a)) }
    private func kr(_ x: Double, _ y: Double, _ r: Double) -> Path { Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)) }
    private func kv(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double = 0) -> Path { Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r) }
    /// Stalan „slučajan” broj 0…1 za ukras na mestu `i`.
    private func s(_ i: Int, _ k: Int = 0) -> Double { let x = sin(Double(i) * 127.1 + Double(k) * 311.7) * 43758.5453; return x - floor(x) }

    func crtaj(_ c: inout GraphicsContext, _ v: CGSize) {
        let k = v.width / SkejterSvet.sirina, h = v.height / k
        c.scaleBy(x: k, y: k)
        if igra.tresak > 0, !Self.mirno { c.translateBy(x: sin(igra.tresak * 40) * 5 * igra.tresak, y: cos(igra.tresak * 34) * 4 * igra.tresak) }
        pozadina(c, h)
        /// Visina u svetu → y na ekranu.
        func ey(_ y: Double) -> Double { h - (y - svet.dno) }
        for p in svet.police { polica(c, p, ey(SkejterSvet.y(p.red))) }
        if igra.rekordPolica > 0 {
            let y = ey(SkejterSvet.y(igra.rekordPolica) + 36); var l = Path(); l.move(to: CGPoint(x: 0, y: y)); l.addLine(to: CGPoint(x: 400, y: y))
            c.stroke(l, with: b(0xFFFFFF), style: StrokeStyle(lineWidth: 3, dash: [10, 8])); c.fill(kv(8, y - 13, 74, 26, 8), with: b(0xE2573A))
            c.draw(Text("Rekord").font(.system(size: 15, weight: .heavy)).foregroundStyle(.white), at: CGPoint(x: 45, y: y))
        }
        for x in svet.stvari where !x.uzeta { predmet(c, x, ey(x.y)) }
        for m in svet.moljci { moljac(c, m, ey(m.y)) }
        // Trag u bojama kad se leti brzo.
        if svet.raketa > 0 || svet.kombo >= 2 || svet.vy > 1100 {
            for (i, t) in igra.trag.enumerated() { let a = Double(i) / Double(igra.trag.count)
                for (n, boja) in [UInt32(0xE2573A), 0xF4B90A, 0x2FA7DE].enumerated() { c.fill(kr(t.0 + Double(n - 1) * 9, ey(t.1), 5 + a * 5), with: b(boja, a * 0.55)) } }
        }
        skejter(c, svet.x, ey(svet.visina))
        for i in igra.iskre { c.fill(kr(i.x, ey(i.y), i.r * (1 - i.t / i.traje)), with: b(i.boja)) }
        // Donja ivica koja juri: talas prosutog mastila.
        if svet.brzina > 0 || svet.vreme > 3 {
            for (n, a) in [0.35, 1.0].enumerated() {
                var p = Path(); p.move(to: CGPoint(x: -5, y: h + 5))
                for x in stride(from: -5.0, through: 405, by: 12) { p.addLine(to: CGPoint(x: x, y: h - (n == 0 ? 26 : 15) + sin(x / 26 + svet.vreme * (n == 0 ? 2 : -2.6)) * 7)) }
                p.addLine(to: CGPoint(x: 405, y: h + 5)); p.closeSubpath(); c.fill(p, with: b(0x1B1540, a))
            }
        }
    }

    // MARK: Pozadina

    private static let nebo: [(UInt32, UInt32)] = [(0xFCE3B6, 0xF7D394), (0xFFB08A, 0xF98C74), (0x9BDCF5, 0x7CC9EC), (0x3A3A8F, 0x2C2C78), (0x1D1748, 0x150F38)]

    private func pozadina(_ c: GraphicsContext, _ h: Double) {
        // Svaki predeo traje 50 polica, a prelaz poslednjih osam.
        let red = max(0, (svet.dno + h * 0.5) / SkejterSvet.razmak) / 50, z = min(4, Int(red)), u = z == 4 ? 0 : max(0, (red - Double(z) - 0.84) / 0.16)
        predeo(c, z, h, 1); if u > 0 { predeo(c, z + 1, h, u) }
    }

    private func predeo(_ c0: GraphicsContext, _ z: Int, _ h: Double, _ a: Double) {
        var c = c0; c.opacity = a
        c.fill(kv(-10, -10, 420, h + 20), with: b(Self.nebo[z].0))
        // Dva sloja koji klize sporije od polica.
        func sloj(_ brz: Double, _ korak: Double, _ crtez: (Int, Double) -> Void) {
            let d = svet.dno * brz, od = Int(floor(d / korak)) - 1
            for i in (od...(od + Int(h / korak) + 3)).reversed() { crtez(i, h - (Double(i) * korak - d)) }
        }
        switch z {
        case 0:
            // Zid od ormara sa knjigama u tonu pozadine.
            sloj(0.35, 118) { i, y in
                c.fill(kv(0, y, 400, 9), with: b(0xE9BC74))
                var x = 6.0, n = 0
                while x < 396 { let w = 11 + s(i, n) * 14, v = 58 + s(i, n + 50) * 44; if s(i, n + 90) > 0.12 { c.fill(kv(x, y - v, w, v, 2), with: b(s(i, n + 20) > 0.5 ? 0xF3CD8C : 0xEFC27B)); c.fill(kv(x, y - v + 10, w, 4), with: b(0xFADDA6)) }; x += w + 3; n += 1 }
            }
            sloj(0.5, 560) { i, y in
                // Prozor sa suncem.
                let x = i % 2 == 0 ? 268.0 : 34
                c.fill(kv(x, y - 170, 100, 150, 50), with: b(0xD99A55)); c.fill(kv(x + 9, y - 161, 82, 132, 41), with: b(0xFFF6DC)); c.fill(kr(x + 62, y - 120, 17), with: b(0xF9C64B)); c.fill(kv(x + 46, y - 161, 7, 132), with: b(0xD99A55)); c.fill(kv(x + 9, y - 98, 82, 7), with: b(0xD99A55))
            }
        case 1:
            c.fill(kr(292, h * 0.3, 62), with: b(0xFFD98A)); c.fill(kr(292, h * 0.3, 46), with: b(0xFFE9B8))
            sloj(0.22, 270) { i, y in for n in 0..<5 { let x = Double(n) * 88 - 18 + s(i, n) * 20, v = 90 + s(i, n + 9) * 110; kuca(c, x, y, 82, v, 0xF7997B, 0xEE8468, i + n) } }
            sloj(0.45, 430) { i, y in for n in 0..<4 where s(i, n + 3) > 0.25 { let x = Double(n) * 108 - 10 + s(i, n) * 24, v = 80 + s(i, n + 7) * 90; kuca(c, x, y, 94, v, 0xD9614F, 0xB84A3E, i * 3 + n) } }
        case 2:
            sloj(0.2, 210) { i, y in oblak(c, s(i) * 380, y, 0.8 + s(i, 1) * 0.5, 0xB9E7F8) }
            sloj(0.5, 170) { i, y in oblak(c, s(i, 5) * 420 - 10 + sin(svet.vreme * 0.2 + Double(i)) * 16, y, 0.7 + s(i, 6) * 0.7, 0xFFFFFF) }
            sloj(0.38, 620) { i, y in balon(c, 70 + s(i, 2) * 250, y + sin(svet.vreme + Double(i)) * 8, i % 2 == 0 ? 0xE2573A : 0x7A4BD0) }
        case 3:
            zvezde(c, h, 0.12, 0xFFF1C2)
            c.fill(kr(310, h * 0.24, 46), with: b(0xFFEFC0)); c.fill(kr(292, h * 0.225, 40), with: b(Self.nebo[3].0))
            sloj(0.4, 260) { i, y in oblak(c, s(i, 5) * 400, y, 0.8 + s(i, 6) * 0.6, 0x55559F) }
        default:
            zvezde(c, h, 0.1, 0xFFFFFF)
            sloj(0.25, 520) { i, y in
                let x = 60 + s(i, 1) * 280, r = 34 + s(i, 2) * 34, boje: [(UInt32, UInt32)] = [(0xE86FA4, 0xC44C82), (0x2FA7DE, 0x1C7FB0), (0xF4B90A, 0xCB8F05), (0x1FA69A, 0x117067)], q = boje[abs(i) % 4]
                c.fill(kr(x, y, r), with: b(q.0)); var d = c; d.clip(to: kr(x, y, r)); d.fill(kr(x + r * 0.45, y + r * 0.35, r), with: b(q.1)); d.fill(kr(x - r * 0.35, y - r * 0.3, r * 0.2), with: b(0xFFFFFF, 0.35))
                if i % 2 == 0 { var o = c; o.translateBy(x: x, y: y); o.rotate(by: .degrees(-18)); o.stroke(Path(ellipseIn: CGRect(x: -r * 1.6, y: -r * 0.32, width: r * 3.2, height: r * 0.64)), with: b(0xFFFFFF, 0.8), lineWidth: 5) }
            }
        }
    }
    private func zvezde(_ c: GraphicsContext, _ h: Double, _ brz: Double, _ boja: UInt32) {
        for i in 0..<60 { let y = (s(i, 1) * h + svet.dno * brz).truncatingRemainder(dividingBy: h); c.fill(kr(s(i) * 400, y, 1 + s(i, 2) * 2.2), with: b(boja, 0.5 + 0.5 * abs(sin(svet.vreme * 1.5 + Double(i))))) }
    }
    private func kuca(_ c: GraphicsContext, _ x: Double, _ y: Double, _ w: Double, _ v: Double, _ zid: UInt32, _ krov: UInt32, _ i: Int) {
        c.fill(kv(x, y - v, w, v + 460), with: b(zid))
        var p = Path(); p.addLines([CGPoint(x: x - 7, y: y - v + 2), CGPoint(x: x + w / 2, y: y - v - 38), CGPoint(x: x + w + 7, y: y - v + 2)]); p.closeSubpath(); c.fill(p, with: b(krov))
        for r in 0..<4 { for q in 0..<3 where s(i, r * 3 + q) > 0.35 { c.fill(kv(x + 13 + Double(q) * (w - 26) / 2.6, y - v + 18 + Double(r) * 34, 13, 18, 3), with: b(0xFFE3A3)) } }
    }
    private func oblak(_ c: GraphicsContext, _ x: Double, _ y: Double, _ k: Double, _ boja: UInt32) {
        for (dx, dy, r) in [(-38.0, 6.0, 22.0), (-12, -8, 30), (20, -2, 26), (44, 8, 18)] { c.fill(kr(x + dx * k, y + dy * k, r * k), with: b(boja)) }
        c.fill(kv(x - 58 * k, y + 4 * k, 118 * k, 24 * k, 12 * k), with: b(boja))
    }
    private func balon(_ c: GraphicsContext, _ x: Double, _ y: Double, _ boja: UInt32) {
        c.fill(kr(x, y, 40), with: b(boja)); c.fill(Path(ellipseIn: CGRect(x: x - 15, y: y - 40, width: 30, height: 80)), with: b(0xFFFFFF, 0.55))
        for d in [-13.0, 13] { var p = Path(); p.move(to: CGPoint(x: x + d * 1.6, y: y + 32)); p.addLine(to: CGPoint(x: x + d * 0.7, y: y + 62)); c.stroke(p, with: b(0x8A5A3B), lineWidth: 2) }
        c.fill(kv(x - 12, y + 60, 24, 17, 4), with: b(0xB9773F))
    }

    // MARK: Police

    private static let korice: [UInt32] = [0xE2573A, 0xF4B90A, 0x1B7A5A, 0x3B62D6, 0x7A4BD0, 0xE86FA4, 0x2FA7DE, 0xFFF6E0]

    private func polica(_ c0: GraphicsContext, _ p: SkejterSvet.Polica, _ y0: Double) {
        var c = c0; var y = y0
        if let t = p.pukla { y += 700 * t * t; c.opacity = max(0, 1 - t * 1.6); if t > 0.7 { return } }
        let x = svet.mesto(p) - p.sirina / 2, w = p.sirina, z = min(4, p.red / 50)
        let boje: [(UInt32, UInt32)] = [(0xB9773F, 0x8A5327), (0x7B3B4B, 0x572836), (0xFFFFFF, 0xC5E3F0), (0xF4B90A, 0xBB8804), (0x8E7BE8, 0x6251B8)]
        var q = boje[z]
        if p.vrsta == .trula { q = (0xC7B299, 0x99866F) } else if p.vrsta == .sina { q = (0xDCE3EC, 0x8D99A9) } else if p.vrsta == .pokretna { q = (0x2FA7DE, 0x1C76A3) }
        // Knjige stoje iza skejtera, na jednom delu police.
        if p.vrsta == .obicna || p.vrsta == .pokretna, w > 90 {
            var kx = x + 8 + s(p.seme) * w * 0.35; let n = 2 + p.seme % 4 + (w > 300 ? 9 : 0)
            for i in 0..<n where kx < x + w - 20 {
                let bw = 9 + s(p.seme, i) * 8, bh = 26 + s(p.seme, i + 9) * 20, boja = Self.korice[(p.seme + i * 3) % 8]
                c.fill(kv(kx, y - bh, bw, bh, 2), with: b(boja)); c.fill(kv(kx, y - bh + 6, bw, 3), with: b(0xFFFFFF, 0.65)); c.fill(kv(kx + bw - 2.5, y - bh, 2.5, bh, 1), with: b(0x000000, 0.16)); kx += bw + 1.5
            }
        }
        c.fill(kv(x, y + 4, w, 14, 7), with: b(q.1)); c.fill(kv(x, y, w, 11, 5.5), with: b(q.0))
        switch p.vrsta {
        case .trula: for i in 1..<4 { let px = x + w * Double(i) / 4; var l = Path(); l.addLines([CGPoint(x: px, y: y), CGPoint(x: px + 5, y: y + 6), CGPoint(x: px - 2, y: y + 12)]); c.stroke(l, with: b(0x6B5A46), lineWidth: 2) }
        case .sina: for i in 0..<Int(w / 26) { c.fill(kv(x + 9 + Double(i) * 26, y + 3.5, 13, 4, 2), with: b(0xF4B90A)) }
        case .opruga:
            let sx = x + w / 2
            var l = Path(); for i in 0...6 { let pt = CGPoint(x: sx + (i % 2 == 0 ? -11 : 11), y: y - Double(i) * 3.6); i == 0 ? l.move(to: pt) : l.addLine(to: pt) }
            c.stroke(l, with: b(0x4A4F5C), style: StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round)); c.fill(kv(sx - 19, y - 28, 38, 8, 4), with: b(0xE2331A))
        default: break
        }
        if p.red % 10 == 0, p.red > 0 {
            c.fill(kv(200 - 21 + (p.sirina > 390 ? 0 : svet.mesto(p) - 200), y + 1, 42, 21, 6), with: b(0xF4B90A))
            c.draw(Text("\(p.red)").font(.system(size: 14, weight: .heavy)).foregroundStyle(Color(hex: 0x0B0B0C)), at: CGPoint(x: p.sirina > 390 ? 200 : svet.mesto(p), y: y + 11.5))
        }
    }

    // MARK: Predmeti i moljac

    private func predmet(_ c: GraphicsContext, _ p: SkejterSvet.Stvar, _ y0: Double) {
        let y = y0 + (Self.mirno ? 0 : sin(svet.vreme * 3 + Double(p.red)) * 4), x = p.x
        let (znak, boja): (String?, UInt32) = switch p.vrsta { case .slovo: (nil, 0xF4B90A); case .raketa: ("flame.fill", 0xE2331A); case .sat: ("hourglass", 0x1FA69A); case .magnet: ("bolt.horizontal.fill", 0x7A4BD0); case .stit: ("shield.fill", 0x3B62D6); case .duplo: (nil, 0xE86FA4) }
        c.fill(kr(x, y, 25), with: b(0xFFFFFF, 0.35))
        if case .slovo = p.vrsta {
            c.fill(kv(x - 15, y - 13, 30, 32, 8), with: b(0xB98505)); c.fill(kv(x - 15, y - 17, 30, 32, 8), with: b(boja))
            c.draw(Text(String(svet.trazeno)).font(.system(size: 22, weight: .heavy)).foregroundStyle(Color(hex: 0x0B0B0C)), at: CGPoint(x: x, y: y - 1)); return
        }
        c.fill(kr(x, y, 19), with: b(0xFFFFFF)); c.fill(kr(x, y, 16.5), with: b(boja))
        if let znak { var t = c.resolve(Image(systemName: znak)); t.shading = .color(.white); c.draw(t, in: CGRect(x: x - 9, y: y - 9.5, width: 18, height: 19)) }
        else { c.draw(Text("×2").font(.system(size: 16, weight: .heavy)).foregroundStyle(.white), at: CGPoint(x: x, y: y)) }
    }

    private func moljac(_ c0: GraphicsContext, _ m: SkejterSvet.Moljac, _ y0: Double) {
        var c = c0; let t = m.oboren ?? 0; if t > 0.8 { return }
        c.translateBy(x: svet.mesto(m), y: y0 + 500 * t * t + sin(svet.vreme * 4 + m.seme) * 5); if t > 0 { c.rotate(by: .radians(t * 7)) }
        let kr1 = abs(sin(svet.vreme * 14 + m.seme)) * 0.7 + 0.3
        for z in [-1.0, 1] { var k = c; k.scaleBy(x: z * kr1, y: 1); k.fill(kr(20, -9, 15), with: b(0xC9B6E8)); k.fill(kr(16, 9, 11), with: b(0xA98FD6)); k.fill(kr(21, -9, 6), with: b(0x7A4BD0)) }
        c.fill(kv(-7, -16, 14, 34, 7), with: b(0x5B4A7E)); c.fill(kr(-4, -11, 4.2), with: b(0xFFFFFF)); c.fill(kr(4, -11, 4.2), with: b(0xFFFFFF)); c.fill(kr(-3.4, -10.4, 2), with: b(0x0B0B0C)); c.fill(kr(3.4, -10.4, 2), with: b(0x0B0B0C))
        for z in [-1.0, 1] { var a = Path(); a.move(to: CGPoint(x: z * 3, y: -15)); a.addQuadCurve(to: CGPoint(x: z * 11, y: -27), control: CGPoint(x: z * 4, y: -24)); c.stroke(a, with: b(0x5B4A7E), style: StrokeStyle(lineWidth: 2.4, lineCap: .round)) }
    }

    // MARK: Skejter

    private func skejter(_ c0: GraphicsContext, _ x: Double, _ y: Double) {
        var c = c0
        let smer: Double = svet.vx < 0 ? -1 : 1, gore = svet.vy > 0
        c.translateBy(x: x, y: y - 34)
        if svet.okret > 0, !Self.mirno { c.rotate(by: .degrees((1 - svet.okret) * 360 * smer)) } else { c.rotate(by: .degrees(svet.vx / 430 * 16)) }
        if svet.omamljen > 0 { c.rotate(by: .degrees(sin(svet.vreme * 40) * 12)) }
        // Sve ispod gleda udesno; levo je u ogledalu.
        var t = c; t.scaleBy(x: smer * 1.08, y: 1.08)
        func crta(_ p: [CGPoint], _ boja: UInt32, _ w: Double) { var q = Path(); q.addLines(p); t.stroke(q, with: b(boja), style: StrokeStyle(lineWidth: w, lineCap: .round, lineJoin: .round)) }
        let cuci = gore ? 0.0 : 4.0
        // Daska sa podignutim krajevima i točkovima.
        var d = Path(); d.move(to: CGPoint(x: -29, y: 19)); d.addQuadCurve(to: CGPoint(x: -19, y: 25), control: CGPoint(x: -25, y: 25)); d.addLine(to: CGPoint(x: 19, y: 25)); d.addQuadCurve(to: CGPoint(x: 29, y: 19), control: CGPoint(x: 25, y: 25))
        t.stroke(d, with: b(0x7A4BD0), style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round))
        // Plavi točkovi: drugi skok je spreman.
        for wx in [-15.0, 15] { t.fill(kr(wx, 31, 4.8), with: b(0xFFFFFF)); t.fill(kr(wx, 31, 2.6), with: b(svet.imaDrugi ? 0x2FA7DE : 0x0B0B0C)) }
        if svet.raketa > 0 { let f = 24 + sin(svet.vreme * 60) * 7; for (w, l, boja) in [(13.0, f, UInt32(0xE2331A)), (8, f * 0.68, 0xF5852A), (4, f * 0.4, 0xFFE07A)] { var p = Path(); p.addLines([CGPoint(x: -w, y: 29), CGPoint(x: 0, y: 29 + l), CGPoint(x: w, y: 29)]); p.closeSubpath(); t.fill(p, with: b(boja)) } }
        // Noge, trup, ruke.
        crta([CGPoint(x: -5, y: 6 + cuci), CGPoint(x: -14, y: 13 + cuci / 2), CGPoint(x: -13, y: 21)], 0x26428F, 7.5); crta([CGPoint(x: 5, y: 6 + cuci), CGPoint(x: 15, y: 12 + cuci / 2), CGPoint(x: 13, y: 21)], 0x3B62D6, 7.5)
        for fx in [-12.0, 15] { t.fill(kv(fx - 6, 17.5, 13, 6, 3), with: b(0xFFFFFF)) }
        let ruka = gore ? 9.0 : -13
        crta([CGPoint(x: -8, y: -7 + cuci), CGPoint(x: -20, y: -4 + ruka * 0.3), CGPoint(x: -26, y: -4 + ruka)], 0xB8412A, 6.5)
        t.fill(kv(-11, -13 + cuci, 22, 24, 9), with: b(0xE2573A)); t.fill(kv(-11, -1 + cuci, 22, 5), with: b(0xFFFFFF, 0.9))
        crta([CGPoint(x: 8, y: -7 + cuci), CGPoint(x: 20, y: -5 + ruka * 0.3), CGPoint(x: 26, y: -6 + ruka)], 0xE2573A, 6.5); t.fill(kr(26, -6 + ruka, 3.8), with: b(0xFFD3B0)); t.fill(kr(-26, -4 + ruka, 3.8), with: b(0xFFD3B0))
        // Šal vijori suprotno od kretanja.
        for i in 0..<5 { let u = Double(i); t.fill(kr(-9 - u * 6, -14 + cuci + sin(svet.vreme * 14 - u) * (1 + u) * 0.9 - (gore ? -u * 1.6 : u * 2.4), 5 - u * 0.5), with: b(0xF4B90A)) }
        // Glava je lice igrača, bez ogledala, sa kacigom.
        let gy = -31 + cuci
        t.fill(kr(0, gy, 20), with: b(0xFFFFFF))
        var g = c; g.scaleBy(x: 1.08, y: 1.08); var l = g; l.clip(to: kr(0, gy, 17.5))
        if let glava { l.draw(glava, in: CGRect(x: -25, y: gy - 20, width: 50, height: 50)) } else { l.fill(kr(0, gy, 17.5), with: b(0xFFD3B0)) }
        var kaciga = Path(); kaciga.addArc(center: CGPoint(x: 0, y: gy - 2), radius: 20, startAngle: .degrees(196), endAngle: .degrees(344), clockwise: false); kaciga.closeSubpath()
        t.fill(kaciga, with: b(0x1B7A5A)); t.fill(kv(10, gy - 10, 16, 5, 2.5), with: b(0x125640)); t.fill(kv(-3, gy - 21.5, 6, 13, 3), with: b(0xFFFFFF, 0.85))
        if svet.stit { c.stroke(kr(0, -4, 44), with: b(0x3B62D6, 0.9), lineWidth: 3.5); c.fill(kr(0, -4, 44), with: b(0x9BDCF5, 0.28)) }
        if svet.magnet > 0 { for i in 0..<2 { let r = 50 + (svet.vreme * 60 + Double(i) * 35).truncatingRemainder(dividingBy: 70); c.stroke(kr(0, -4, r), with: b(0x7A4BD0, 1 - r / 120), lineWidth: 2.5) } }
    }
}
