import SwiftUI

/// Crta grad, nebo, zgradu i kran. Svet je širok 400, y raste naviše od trotoara.
@MainActor
struct NeboderCrtez {
    let svet: NeboderSvet
    let igra: NeboderIgra
    private static let mirno = UIAccessibility.isReduceMotionEnabled
    private func b(_ h: UInt32, _ a: Double = 1) -> GraphicsContext.Shading { .color(Color(hex: h).opacity(a)) }
    private func kr(_ x: Double, _ y: Double, _ r: Double) -> Path { Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)) }
    private func kv(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double = 0) -> Path { Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r) }
    private func s(_ i: Int, _ k: Int = 0) -> Double { let x = sin(Double(i) * 127.1 + Double(k) * 311.7) * 43758.5453; return x - floor(x) }

    func crtaj(_ c: inout GraphicsContext, _ v: CGSize) {
        let k = v.width / 400, h = v.height / k
        c.scaleBy(x: k, y: k)
        // Na kraju se kamera odmakne da stane cela zgrada.
        let u = igra.odmak, visina = svet.vrh + 330, mera = 1 - u * (1 - min(1, h * 0.62 / visina)), kam = svet.kamera * (1 - u)
        nebo(c, h, kam)
        if igra.tresak > 0, !Self.mirno { c.translateBy(x: sin(igra.tresak * 40) * 5 * igra.tresak, y: 0) }
        c.translateBy(x: 200, y: h - NeboderSvet.tlo - u * h * 0.22); c.scaleBy(x: mera, y: mera); c.translateBy(x: -svet.kameraX, y: kam)
        // Odavde je 0 trotoar, a naviše je minus.
        tlo(c)
        for (i, f) in svet.spratovi.enumerated() where u > 0 || Double(i + 2) * NeboderSvet.h > kam - 200 {
            var g = c; let d = svet.pomeraj(i), g1 = i > 0 ? svet.pomeraj(i - 1) : 0
            g.translateBy(x: f.x + d, y: -Double(i) * NeboderSvet.h); g.rotate(by: .radians((d - g1) / NeboderSvet.h * 0.9))
            // Sveže spušten sprat se kratko slegne.
            if i == svet.spratovi.count - 1, igra.sleganje > 0, !Self.mirno { let q = sin(igra.sleganje * .pi) * 0.1; g.scaleBy(x: 1 + q, y: 1 - q) }
            sprat(g, f, i)
        }
        for o in svet.otpad { var g = c; g.translateBy(x: o.x, y: -o.y - 39); g.rotate(by: .radians(-o.ugao)); g.translateBy(x: 0, y: 39); sprat(g, o.sprat, 9) }
        if !svet.pao {
            if let y = svet.padaY { var g = c; g.translateBy(x: svet.padaX, y: -y); sprat(g, svet.sledeci, svet.spratovi.count) }
            kran(c)
        }
        for i in igra.iskre { c.fill(kr(i.x, -i.y, i.r * (1 - i.t / i.traje)), with: b(i.boja)) }
        if svet.vetar != 0, !svet.pao {
            for i in 0..<9 {
                let x = svet.kameraX + (s(i) * 460 + svet.vreme * svet.vetar * 5).truncatingRemainder(dividingBy: 460) - (svet.vetar < 0 ? -230 : 230), y = -kam - 60 - s(i, 3) * 560
                var p = Path(); p.move(to: CGPoint(x: x, y: y)); p.addQuadCurve(to: CGPoint(x: x + 62, y: y), control: CGPoint(x: x + 31, y: y - 11)); c.stroke(p, with: b(0xFFFFFF, 0.75), style: StrokeStyle(lineWidth: 4, lineCap: .round))
            }
        }
    }

    // MARK: Nebo

    /// Boja neba po visini; između dva praga se meša.
    private static let boje: [(Double, UInt32)] = [(0, 0xBDE8F7), (1300, 0x8FD3F2), (2600, 0xFFBE94), (3900, 0x4B3F9C), (5600, 0x17123D)]
    private func mesaj(_ y: Double) -> Color {
        let n = Self.boje.lastIndex { $0.0 <= y } ?? 0; guard n + 1 < Self.boje.count else { return Color(hex: Self.boje[n].1) }
        let p = Self.boje[n], q = Self.boje[n + 1], u = (y - p.0) / (q.0 - p.0)
        func k(_ m: UInt32) -> Double { let a = Double(p.1 >> m & 255), z = Double(q.1 >> m & 255); return (a + (z - a) * u) / 255 }
        return Color(red: k(16), green: k(8), blue: k(0))
    }

    private func nebo(_ c: GraphicsContext, _ h: Double, _ kam: Double) {
        c.fill(kv(-10, -10, 420, h + 20), with: .linearGradient(Gradient(colors: [mesaj(kam + h), mesaj(kam)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
        let noc = min(1, max(0, (kam - 2800) / 900))
        if noc > 0 { for i in 0..<60 { c.fill(kr(s(i) * 400, (s(i, 1) * h + kam * 0.1).truncatingRemainder(dividingBy: h), 1 + s(i, 2) * 2), with: b(0xFFFFFF, noc * (0.5 + 0.5 * abs(sin(svet.vreme * 1.5 + Double(i)))))) } }
        let sy = h * 0.2 + kam * 0.16; c.fill(kr(318, sy, 46), with: b(0xFFFFFF, 0.35)); c.fill(kr(318, sy, 33), with: b(0xFFD55C))
        if noc > 0 { let my = h * 0.24; c.fill(kr(86, my, 34), with: b(0xFFEFC0, noc)); for (x, y, r) in [(76.0, -8.0, 7.0), (98, 8, 9), (84, 16, 5)] { c.fill(kr(x, my + y, r), with: b(0xE8D28E, noc)) } }
        // Daleki grad u dva reda, spušta se sporije od zgrade.
        for (brz, boja, dy, seme) in [(0.25, UInt32(0x9CCFE6), 150.0, 0), (0.45, 0x6FB3D2, 60, 40)] {
            let y = h - NeboderSvet.tlo + kam * brz + 4; guard y - 260 < h else { continue }
            for i in 0..<9 { let w = 38 + s(i + seme) * 26, v = dy + s(i + seme, 1) * 130, x = Double(i) * 48 - 14
                c.fill(kv(x, y - v, w, v + 300, 3), with: b(boja)); if s(i, seme) > 0.6 { c.fill(kv(x + w / 2 - 2, y - v - 26, 4, 28), with: b(boja)) }
                for r in 0..<5 { for q in 0..<2 where s(i * 7 + r, q + seme) > 0.45 { c.fill(kv(x + 8 + Double(q) * (w / 2 - 3), y - v + 14 + Double(r) * 24, 9, 12, 2), with: b(0xFFFFFF, 0.4)) } } }
        }
        func sloj(_ brz: Double, _ korak: Double, _ od0: Double, _ f: (Int, Double) -> Void) { let d = kam * brz; for i in Int(floor((d - 200) / korak))...Int((d + h + 200) / korak) where Double(i) * korak > od0 { f(i, h - (Double(i) * korak - d)) } }
        sloj(0.55, 210, 420) { i, y in
            let x = (s(i) * 480 + svet.vreme * (6 + s(i, 1) * 10)).truncatingRemainder(dividingBy: 520) - 60, k = 0.7 + s(i, 2) * 0.7, a = 0.95 - noc * 0.75
            // U jednom sloju, da se providni krugovi ne vide jedan kroz drugi.
            var o = c; o.opacity = a; o.drawLayer { l in for (dx, dy, r) in [(-38.0, 6.0, 22.0), (-12, -8, 30), (20, -2, 26), (44, 8, 18)] { l.fill(kr(x + dx * k, y + dy * k, r * k), with: b(0xFFFFFF)) }; l.fill(kv(x - 58 * k, y + 4 * k, 118 * k, 24 * k, 12 * k), with: b(0xFFFFFF)) }
        }
        // Avion vuče natpis, kasnije satelit.
        sloj(0.7, 900, 800) { i, y in
            let x = 480 - (svet.vreme * 34 + s(i) * 700).truncatingRemainder(dividingBy: 760)
            if noc < 0.6 {
                c.fill(kv(x + 62, y - 11, 92, 24, 3), with: b(0xF4B90A)); c.draw(Text("LIBRUM").font(.system(size: 15, weight: .heavy)).foregroundStyle(Color(hex: 0x0B0B0C)), at: CGPoint(x: x + 108, y: y + 1)); c.fill(kv(x + 28, y, 36, 2), with: b(0xFFFFFF))
                c.fill(kv(x - 26, y - 9, 56, 18, 9), with: b(0xE2573A)); c.fill(kv(x + 20, y - 22, 9, 18, 3), with: b(0xB8412A)); c.fill(kv(x - 12, y - 1, 26, 7, 3), with: b(0xFFF1DE)); c.fill(kr(x - 14, y - 4, 4), with: b(0x2F6FA8)); c.fill(kv(x - 31, y - 13 + 9 * abs(sin(svet.vreme * 30)), 4, 18, 2), with: b(0x2B3340))
            } else { c.fill(kv(x - 34, y - 9, 24, 18, 2), with: b(0x3B62D6)); c.fill(kv(x + 10, y - 9, 24, 18, 2), with: b(0x3B62D6)); c.fill(kv(x - 10, y - 13, 20, 26, 5), with: b(0xFFFFFF)) }
        }
    }

    private func tlo(_ c: GraphicsContext) {
        guard svet.kamera < 700 || igra.odmak > 0 else { return }
        let w = 3000.0
        c.fill(kv(-w, 0, 2 * w, 900), with: b(0x8CCB7A)); c.fill(kv(-w, 0, 2 * w, 13), with: b(0xEADFC8)); c.fill(kv(-w, 13, 2 * w, 7), with: b(0xCDBFA2)); c.fill(kv(-w, 20, 2 * w, 62), with: b(0x55606E))
        for i in -30..<30 { c.fill(kv(Double(i) * 62, 48, 34, 5, 2), with: b(0xFFFFFF, 0.85)) }
        for (x, boja) in [(-165.0, UInt32(0x2E9466)), (152, 0x3FAE78), (196, 0xE98A2E), (-215, 0xE98A2E)] { c.fill(kv(x - 4, -40, 8, 42), with: b(0x8A5A3B)); c.fill(kr(x, -62, 29), with: b(boja)); c.fill(kr(x + 9, -56, 16), with: b(0x000000, 0.08)) }
        // Auto i bicikl prolaze ulicom.
        for (i, boja) in [UInt32(0xE2573A), 0x7A4BD0].enumerated() {
            let x = (svet.vreme * (52 + Double(i) * 26) + Double(i) * 330).truncatingRemainder(dividingBy: 620) - 310, y = 34.0 + Double(i) * 28
            c.fill(kv(x - 26, y - 14, 54, 15, 6), with: b(boja)); c.fill(kv(x - 14, y - 26, 30, 15, 6), with: b(boja)); c.fill(kv(x - 9, y - 23, 9, 9, 2), with: b(0xD8F1FB)); c.fill(kv(x + 3, y - 23, 9, 9, 2), with: b(0xD8F1FB)); for t in [-14.0, 15] { c.fill(kr(x + t, y + 1, 6), with: b(0x20252E)); c.fill(kr(x + t, y + 1, 2.4), with: b(0xFFFFFF)) }
        }
    }

    // MARK: Sprat

    private static let fasade: [(UInt32, UInt32)] = [(0xE2573A, 0xB8412A), (0xFFF1DE, 0xE2CDAE), (0x2FA7DE, 0x1F7FAE), (0x7A4BD0, 0x5A33A3), (0xF08BB4, 0xCB6690), (0x2E9466, 0x1F6E4A)]

    /// Osnova je na y = 0, sprat ide naviše 78.
    private func sprat(_ c: GraphicsContext, _ f: NeboderSvet.Sprat, _ i: Int) {
        let w = f.sirina, h = NeboderSvet.h, x = -w / 2, noc = svet.kamera > 3000
        var q = Self.fasade[f.seme % 6]
        if f.vrsta == .zlatni { q = (0xF4B90A, 0xC08F05) } else if f.vrsta == .beton { q = (0xA9B3BF, 0x7F8A98) }
        c.fill(kv(x, -h, w, h), with: b(q.0)); c.fill(kv(x + w - 13, -h, 13, h), with: b(q.1)); c.fill(kv(x - 6, -h, w + 12, 9, 3), with: b(q.1)); c.fill(kv(x - 6, -h, w + 12, 4, 2), with: b(0xFFFFFF, 0.45)); c.fill(kv(x, -5, w, 5), with: b(0x000000, 0.14))
        if f.seme == 0 { knjizara(c, x, w); return }
        let n = f.vrsta == .siroki ? 3 : 2, sw = 30.0, raz = (w - 13 - Double(n) * sw) / Double(n + 1), lepa = q.0 == 0xFFF1DE ? UInt32(0xC9805A) : 0xFFFFFF
        for k in 0..<n {
            let wx = x + raz + Double(k) * (sw + raz), wy = -h + 18, t = Int(s(f.seme, k) * 7), svetlo = noc || t == 3
            c.fill(kv(wx - 4, wy - 4, sw + 8, 48, 5), with: b(lepa)); c.fill(kv(wx, wy, sw, 40, 3), with: b(svetlo ? 0xFFE08A : 0x9ADAF2)); var g = c; g.clip(to: kv(wx, wy, sw, 40, 3))
            switch t {
            case 0, 1, 2:
                // Stanar maše kad je sprat legao savršeno.
                let kosa: UInt32 = [0x3A2417, 0xE9A23B, 0x20252E][t], mase = f.savrsen ? sin(svet.vreme * 9 + Double(k)) * 5 : 0
                g.fill(kv(wx + 5, wy + 25, 20, 22, 8), with: b([0x3B62D6, 0xE2573A, 0x2E9466][t])); g.fill(kr(wx + 15, wy + 18, 8), with: b(0xFFD3B0)); g.fill(kv(wx + 7, wy + 8, 16, 7, 4), with: b(kosa)); g.fill(kr(wx + 12.5, wy + 18, 1.3), with: b(0x20252E)); g.fill(kr(wx + 17.5, wy + 18, 1.3), with: b(0x20252E))
                if f.savrsen { g.fill(kr(wx + 26, wy + 17 + mase, 3.6), with: b(0xFFD3B0)) }
            case 3: g.fill(kv(wx, wy, 9, 40), with: b(0xE2573A)); g.fill(kv(wx + sw - 9, wy, 9, 40), with: b(0xE2573A)); g.fill(kr(wx + 15, wy + 8, 5), with: b(0xFFFFFF))
            case 4:
                g.fill(kv(wx + 8, wy + 22, 15, 18, 7), with: b(0x4A4F5C)); g.fill(kr(wx + 15, wy + 19, 7.5), with: b(0x4A4F5C)); for z in [-5.0, 5] { var u = Path(); u.addLines([CGPoint(x: wx + 15 + z - 3, y: wy + 14), CGPoint(x: wx + 15 + z, y: wy + 7), CGPoint(x: wx + 15 + z + 3, y: wy + 14)]); u.closeSubpath(); g.fill(u, with: b(0x4A4F5C)) }
                g.fill(kr(wx + 12.5, wy + 19, 1.6), with: b(0xF4B90A)); g.fill(kr(wx + 17.5, wy + 19, 1.6), with: b(0xF4B90A))
            case 5: for m in 0..<4 { g.fill(kv(wx + 3 + Double(m) * 6.4, wy + 18 - s(f.seme, m + 9) * 7, 5.4, 30, 1), with: b([0xE2573A, 0xF4B90A, 0x3B62D6, 0x2E9466][m])) }
            default: g.fill(kr(wx + 10, wy + 20, 8), with: b(0x2E9466)); g.fill(kr(wx + 20, wy + 17, 9), with: b(0x3FAE78)); g.fill(kv(wx + 9, wy + 27, 13, 13, 2), with: b(0xE98A2E))
            }
            c.fill(kv(wx + 3, wy + 3, 4, 14, 2), with: b(0xFFFFFF, 0.5))
            if s(f.seme, k + 20) > 0.55, f.vrsta != .beton { c.fill(kv(wx - 6, wy + 39, sw + 12, 8, 2), with: b(0x8A5A3B)); for m in 0..<4 { c.fill(kr(wx + 1 + Double(m) * 9.4, wy + 37, 4.4), with: b(m % 2 == 0 ? 0xE86FA4 : 0x3FAE78)) } }
        }
        if (i + 1) % 10 == 0 { c.fill(kv(-19, -21, 38, 19, 5), with: b(0x0B0B0C)); c.draw(Text("\(i + 1)").font(.system(size: 14, weight: .heavy)).foregroundStyle(.white), at: CGPoint(x: 0, y: -11.5)) }
    }

    private func knjizara(_ c: GraphicsContext, _ x: Double, _ w: Double) {
        c.fill(kv(x + 8, -46, 46, 38, 3), with: b(0xD8F1FB)); for m in 0..<6 { c.fill(kv(x + 11 + Double(m) * 7, -30 + s(m) * 6, 6, 24, 1), with: b([0xE2573A, 0xF4B90A, 0x3B62D6, 0x2E9466, 0x7A4BD0, 0xE98A2E][m])) }
        c.fill(kv(x + 62, -46, 28, 46, 3), with: b(0x8A5A3B)); c.fill(kv(x + 66, -41, 20, 24, 2), with: b(0xD8F1FB)); c.fill(kr(x + 84, -12, 2.4), with: b(0xF4B90A)); c.fill(kv(x + 97, -46, 34, 30, 3), with: b(0xD8F1FB))
        for m in 0..<10 { c.fill(kv(x - 4 + Double(m) * (w + 8) / 10, -62, (w + 8) / 10, 14, 0), with: b(m % 2 == 0 ? 0xE2331A : 0xFFFFFF)); c.fill(kr(x - 4 + (Double(m) + 0.5) * (w + 8) / 10, -48, (w + 8) / 20), with: b(m % 2 == 0 ? 0xE2331A : 0xFFFFFF)) }
    }

    private func kran(_ c: GraphicsContext) {
        let nosi = svet.padaY == nil && svet.ceka == 0, x = svet.kranX, y = -svet.kranY - (svet.padaY == nil ? 0 : 60), px = svet.kameraX, py = -svet.kranY - 520
        // Sajla od tačke van ekrana do kuke.
        var p = Path(); p.move(to: CGPoint(x: px, y: py)); p.addLine(to: CGPoint(x: x, y: y - NeboderSvet.h - 34)); c.stroke(p, with: b(0x2B3340), lineWidth: 4)
        var g = c; g.translateBy(x: x, y: y); g.rotate(by: .radians(atan2(px - x, 520) * 0.5))
        let hy = -NeboderSvet.h - 34
        g.fill(kv(-17, hy - 12, 34, 22, 6), with: b(0xF4B90A)); g.fill(kv(-17, hy - 2, 34, 5), with: b(0x0B0B0C)); g.fill(kr(0, hy + 13, 6), with: b(0x2B3340))
        guard nosi else { return }
        let w = svet.sledeci.sirina / 2 - 8
        for z in [-w, w] { var l = Path(); l.move(to: CGPoint(x: 0, y: hy + 13)); l.addLine(to: CGPoint(x: z, y: -NeboderSvet.h)); g.stroke(l, with: b(0x2B3340), lineWidth: 3) }
        sprat(g, svet.sledeci, svet.spratovi.count)
    }
}
