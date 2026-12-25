import SwiftUI

/// Skraćenice za ravne crteže scena.
struct Crtac {
    var g: GraphicsContext
    func kv(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double, _ f: UInt32, _ a: Double = 1) { g.fill(Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r), with: .color(Color(hex: f).opacity(a))) }
    func kr(_ x: Double, _ y: Double, _ r: Double, _ f: UInt32, _ a: Double = 1) { kv(x - r, y - r, 2 * r, 2 * r, r, f, a) }
    func el(_ x: Double, _ y: Double, _ a: Double, _ b: Double, _ f: UInt32) { g.fill(Path(ellipseIn: CGRect(x: x - a, y: y - b, width: 2 * a, height: 2 * b)), with: .color(Color(hex: f))) }
    func obl(_ t: [(Double, Double)], _ f: UInt32, _ a: Double = 1) { var p = Path(); p.addLines(t.map { CGPoint(x: $0.0, y: $0.1) }); p.closeSubpath(); g.fill(p, with: .color(Color(hex: f).opacity(a))) }
    /// Meko brdo kroz date tačke, u udelima širine i visine.
    func brdo(_ v: CGSize, _ t: [(Double, Double)], _ f: UInt32) {
        var p = Path(); p.move(to: CGPoint(x: 0, y: v.height)); p.addLine(to: CGPoint(x: 0, y: v.height * t[0].1))
        for i in 1..<t.count { let a = t[i - 1], n = t[i], m = (a.0 + n.0) / 2 * v.width; p.addCurve(to: CGPoint(x: n.0 * v.width, y: n.1 * v.height), control1: CGPoint(x: m, y: a.1 * v.height), control2: CGPoint(x: m, y: n.1 * v.height)) }
        p.addLine(to: CGPoint(x: v.width, y: v.height)); p.closeSubpath(); g.fill(p, with: .color(Color(hex: f)))
    }
    static func sum(_ i: Int, _ k: Int = 0) -> Double { let x = sin(Double(i) * 127.1 + Double(k) * 311.7) * 43758.5453; return x - floor(x) }
}

/// Stara čitaonica: police do plafona, merdevine i zelena lampa.
struct StaraBiblioteka: View {
    var body: some View {
        Canvas { g, v in
            let c = Crtac(g: g), w = v.width, h = v.height, boje: [UInt32] = [0x8E2F2A, 0x1F5C55, 0xB9862F, 0x2D3F73, 0x6A3A5E, 0x4F6B3A, 0xA8552D]
            c.kv(0, 0, w, h, 0, 0x3A2018)
            for red in 0..<Int(h / 92) + 1 {
                let dno = Double(red) * 92 + 84; var x = 6.0, i = red * 40
                while x < w - 8 {
                    let s = 10 + Crtac.sum(i) * 13, vis = 50 + Crtac.sum(i, 1) * 24
                    if Crtac.sum(i, 2) > 0.09 { c.kv(x, dno - vis, s, vis, 1.5, boje[Int(Crtac.sum(i, 3) * 7)], 0.8); if s > 15 { c.kv(x + 3, dno - vis + 9, s - 6, 3, 1, 0xF1D9A0, 0.55) } } else { x += 14 }
                    x += s + 1.5; i += 1
                }
                c.kv(0, dno, w, 9, 0, 0x6B4028); c.kv(0, dno + 9, w, 4, 0, 0x23120C)
            }
            g.fill(Path(CGRect(origin: .zero, size: v)), with: .radialGradient(Gradient(colors: [Color(hex: 0xFFC766).opacity(0.3), Color(hex: 0x1D0E0A).opacity(0.62)]), center: CGPoint(x: w / 2, y: h * 0.26), startRadius: 30, endRadius: h * 0.62))
        }
        .ignoresSafeArea().accessibilityHidden(true)
    }
}

/// Livada sa stadom; uljez je vuk u ovčijem runu.
struct Livada: View {
    var otkriven: Bool
    var body: some View {
        Canvas { g, v in
            let c = Crtac(g: g), w = v.width, h = v.height
            g.fill(Path(CGRect(origin: .zero, size: v)), with: .linearGradient(Gradient(colors: [Color(hex: 0x8FD0F2), Color(hex: 0xDDF1E4)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: h * 0.8)))
            for (x, y, k) in [(0.2, 0.13, 1.0), (0.78, 0.2, 0.75)] { for (dx, dy, r) in [(-30.0, 4.0, 18.0), (0, -8, 25), (30, 4, 18)] { c.kr(w * x + dx * k, h * y + dy * k, r * k, 0xFFFFFF) }; c.kv(w * x - 48 * k, h * y + 2, 96 * k, 20 * k, 10 * k, 0xFFFFFF) }
            c.brdo(v, [(0, 0.72), (0.3, 0.66), (0.65, 0.74), (1, 0.67)], 0x9CCB7B); c.brdo(v, [(0, 0.8), (0.4, 0.76), (0.75, 0.8), (1, 0.75)], 0x74B25D); c.brdo(v, [(0, 0.88), (0.5, 0.85), (1, 0.89)], 0x579A4B)
            for i in 0..<8 { let x = w / 7 * Double(i); c.kv(x - 3, h * 0.755 - 26, 6, 34, 2, 0xFFF6E3) }; c.kv(0, h * 0.755 - 19, w, 5, 0, 0xFFF6E3); c.kv(0, h * 0.755 - 6, w, 5, 0, 0xFFF6E3)
            for (i, (x, y, k)) in [(0.12, 0.83, 0.75), (0.88, 0.82, 0.7), (0.35, 0.85, 0.85), (0.62, 0.87, 1.0), (0.2, 0.95, 1.1), (0.85, 0.95, 1.15)].enumerated() { ovca(c, w * x, h * y, k * 1.05, levo: i % 2 == 0, vuk: i == 3) }
        }
        .ignoresSafeArea().animation(.easeInOut, value: otkriven).accessibilityHidden(true)
    }
    private func ovca(_ c0: Crtac, _ x: Double, _ y: Double, _ k: Double, levo: Bool, vuk: Bool) {
        var g = c0.g; g.translateBy(x: x, y: y); g.scaleBy(x: levo ? -k : k, y: k); let c = Crtac(g: g), tamno: UInt32 = vuk ? 0x6B7280 : 0x3B3840
        if vuk { c.obl([(-28, -20), (-46, -30), (-40, -12), (-26, -10)], 0x6B7280) }
        for a in [-16.0, -7, 8, 17] { c.kv(a - 2.5, -8, 5, 17, 2, tamno) }
        for (a, b, r) in [(-18.0, -20.0, 12.0), (-8, -28, 13), (6, -29, 13), (18, -21, 12), (0, -16, 16), (-14, -12, 10), (14, -12, 10)] { c.kr(a, b, r, 0xFFFBF0) }
        if vuk {
            c.obl([(20, -36), (22, -49), (29, -38)], tamno); c.obl([(29, -38), (34, -50), (37, -36)], 0x565C68); c.kv(19, -39, 20, 19, 8, tamno); c.obl([(34, -32), (52, -25), (34, -21)], 0x9AA1AD); c.kr(51, -26, 2.6, 0x20252E); c.obl([(28, -33), (35, -31), (29, -29)], otkriven ? 0xF4B90A : 0xFFFBF0); c.obl([(38, -23), (41, -23), (39.5, -18)], 0xFFFFFF)
            for (a, b) in [(19.0, -40.0), (26, -43), (33, -40)] { c.kr(a, b, 5.5, 0xFFFBF0) }
        } else { c.el(20, -27, 6, 3.4, tamno); c.kv(23, -38, 15, 21, 7, tamno); c.kr(28, -39, 7, 0xFFFBF0); c.kr(32, -29, 1.9, 0xFFFFFF) }
    }
}

/// Predeo iza voza.
struct PredeoVoza: View {
    var pomak: Double
    var body: some View {
        Canvas { g, v in
            let c = Crtac(g: g), w = v.width, h = v.height
            g.fill(Path(CGRect(origin: .zero, size: v)), with: .linearGradient(Gradient(colors: [Color(hex: 0xFFB37A), Color(hex: 0xFFE2AE)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
            c.kr(w * 0.78, h * 0.34, 32, 0xFFF3D0)
            func niz(_ brzina: Double, _ sirina: Double, _ crtaj: (Double, Int) -> Void) { let p = pomak * brzina, prvi = Int(floor(p / sirina)); for i in prvi...(prvi + Int(w / sirina) + 1) { crtaj(Double(i) * sirina - p, i) } }
            niz(0.25, 170) { x, i in c.obl([(x - 40, h), (x + 85, h * (0.4 + Crtac.sum(i) * 0.16)), (x + 210, h)], 0xE58E6B) }
            niz(0.5, 130) { x, i in c.obl([(x - 40, h), (x + 65, h * (0.6 + Crtac.sum(i, 2) * 0.12)), (x + 175, h)], 0xB9654F) }
            niz(1, 58) { x, i in let k = 0.7 + Crtac.sum(i, 4) * 0.6; if Crtac.sum(i, 5) > 0.3 { c.kv(x - 2, h - 34, 4, 20, 0, 0x5A3A2C); c.obl([(x - 13 * k, h - 26), (x, h - 26 - 48 * k), (x + 13 * k, h - 26)], 0x3F6B4A) } }
            c.kv(0, h - 22, w, 22, 0, 0x7C5A3C); niz(1.6, 22) { x, _ in c.kv(x, h - 17, 13, 5, 1, 0x4F3524) }; c.kv(0, h - 20, w, 4, 0, 0x4B4F58)
        }
        .accessibilityHidden(true)
    }
}

/// Stolnjak na kocke i tanjir supe odozgo.
struct Stolnjak: View {
    var body: some View {
        Canvas { g, v in
            let c = Crtac(g: g), s = 46.0
            c.kv(0, 0, v.width, v.height, 0, 0xFFF6EC)
            for i in stride(from: 0, to: Int(v.width / s) + 1, by: 2) { c.kv(Double(i) * s, 0, s, v.height, 0, 0xE2573A, 0.42) }
            for i in stride(from: 0, to: Int(v.height / s) + 1, by: 2) { c.kv(0, Double(i) * s, v.width, s, 0, 0xE2573A, 0.42) }
        }
        .ignoresSafeArea().accessibilityHidden(true)
    }
}
struct TanjirSupe: View {
    var body: some View {
        Canvas { g, v in
            let r = min(v.width, v.height) / 2, x = v.width / 2, y = v.height / 2, c = Crtac(g: g)
            c.kr(x + 3, y + 8, r - 5, 0x7A2A1A, 0.28); c.kr(x, y, r - 4, 0xFFFFFF); c.kr(x, y, r - 9, 0x2FA7DE); c.kr(x, y, r - 13, 0xFFFFFF); c.kr(x, y, r - 30, 0xE6E0D6); c.kr(x, y + 2, r - 33, 0xF6B53C); c.kr(x, y, r - 33, 0xFFC95A)
            for i in 0..<9 { let u = Crtac.sum(i) * 6.28, d = (0.3 + Crtac.sum(i, 1) * 0.6) * (r - 48); c.el(x + cos(u) * d, y + sin(u) * d, 8, 5, 0xFFDC8C) }
            for i in 0..<6 { let u = Crtac.sum(i, 3) * 6.28, d = (0.75 + Crtac.sum(i, 4) * 0.2) * (r - 44); c.el(x + cos(u) * d, y + sin(u) * d, 4.5, 2.6, 0x4F8F3C) }
        }
        .accessibilityHidden(true)
    }
}

/// Kraj partije u igrama rečima: pobednik i poredak, preko pozadine same igre.
struct KrajReci<I: DrustvenaIgra>: View {
    let soba: SobaDrustva<I>
    let naslov: String
    let poeni: [Int: Int]
    var redosled: [Int]?
    private var red: [Int] { redosled ?? soba.svaMesta.sorted { (poeni[$0] ?? 0, $1) > (poeni[$1] ?? 0, $0) } }
    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            AvatarSlika(avatar: soba.avatar(red[0]), velicina: 116).overlay(Circle().strokeBorder(Color.zuta, lineWidth: 7)).padding(.bottom, -34).zIndex(1)
            VStack(spacing: 8) {
                Text(red[0] == soba.mojeMesto ? naslov : "\(soba.ime(red[0])) pobeđuje").font(.naslov(38)).tracking(-1.5).lineLimit(2).minimumScaleFactor(0.7).multilineTextAlignment(.center).padding(.top, 40).padding(.bottom, 4)
                ForEach(Array(red.enumerated()), id: \.element) { i, m in
                    HStack(spacing: 10) {
                        Text("\(i + 1).").font(.naslov(19)).frame(width: 26, alignment: .leading); AvatarSlika(avatar: soba.avatar(m), velicina: 36); Text(soba.ime(m)).font(.tekst(18, .bold)).lineLimit(1); Spacer()
                        if redosled == nil { Text("\(poeni[m] ?? 0)").font(.naslov(24)).monospacedDigit() }
                    }
                    .frame(height: 46)
                }
                if soba.domacin { Button("Igramo ponovo") { soba.zapocni() }.buttonStyle(.primarno).padding(.top, 6) }
            }
            .padding(20).background(Color.zuta, in: RoundedRectangle(cornerRadius: 26))
            Spacer(minLength: 0)
        }
        .foregroundStyle(Color.tinta).environment(\.colorScheme, .light).padding(.horizontal, 16).onAppear { Zvuk.pusti(.pobeda, jacina: 0.5) }
    }
}

/// Lica svih igrača sa poenima; kvačica za one koji su završili.
struct LicaReci<I: DrustvenaIgra>: View {
    let soba: SobaDrustva<I>
    let poeni: [Int: Int]
    var gotovi: [Int] = []
    var naPotezu: Int?
    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(soba.svaMesta, id: \.self) { m in
                VStack(spacing: 2) {
                    AvatarSlika(avatar: soba.avatar(m), velicina: soba.svaMesta.count > 6 ? 32 : 40).overlay(Circle().strokeBorder(naPotezu == m ? Color.zuta : .clear, lineWidth: 4)).scaleEffect(naPotezu == m ? 1.12 : 1)
                        .overlay(alignment: .bottomTrailing) { if gotovi.contains(m) { Image(systemName: "checkmark").font(.system(size: 9, weight: .black)).foregroundStyle(.white).frame(width: 18, height: 18).background(Color.tinta, in: Circle()) } }
                    Text("\(poeni[m] ?? 0)").font(.tekst(15, .heavy)).monospacedDigit().contentTransition(.numericText())
                }
                .frame(maxWidth: .infinity).accessibilityElement(children: .ignore).accessibilityLabel("\(soba.ime(m)), \(poeni[m] ?? 0)\(gotovi.contains(m) ? ", gotovo" : "")\(naPotezu == m ? ", na potezu" : "")")
            }
        }
        .padding(.horizontal, 10).animation(.spring(duration: 0.3), value: naPotezu)
    }
}
