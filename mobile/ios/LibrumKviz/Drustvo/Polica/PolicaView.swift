import SwiftUI

@MainActor @Observable
final class PolicaIgra: NSObject {
    private(set) var svet: PolicaSvet
    @ObservationIgnored private(set) var iskre: [SkejterIgra.Iskra] = []
    @ObservationIgnored private(set) var tresak = 0.0
    /// Redovi koji upravo nestaju i koliko im je ostalo da bljeste.
    @ObservationIgnored private(set) var bljesak: ([Int], Double) = ([], 0)
    /// Trag brzog bacanja: kolone, odakle, dokle, koliko još.
    @ObservationIgnored private(set) var trag: (od: Int, do: Int, vrh: Int, dno: Int, t: Double)?
    private(set) var natpis: (String, Double)?
    private(set) var pao = false
    var pauza = false
    var krenuo = false
    /// Duel čita koliko je redova poslato od prošle poruke.
    @ObservationIgnored var poslato = 0
    @ObservationIgnored private var sat: CADisplayLink?
    @ObservationIgnored private var pre: CFTimeInterval = 0
    @ObservationIgnored private let lak = UIImpactFeedbackGenerator(style: .light)
    @ObservationIgnored private let jak = UIImpactFeedbackGenerator(style: .rigid)

    init(mod: PolicaSvet.Mod, seme: UInt32) {
        svet = PolicaSvet(mod: mod, seme: seme)
        super.init()
        #if DEBUG
        // `-komada 40` složi toliko komada pre prikaza.
        for _ in 0..<UserDefaults.standard.integer(forKey: "komada") where !svet.gotovo { svet.odigrajSam(); obradi(0.05, tiho: true) }
        #endif
    }
    func pokreni() {
        guard sat == nil else { return }
        let s = CADisplayLink(target: self, selector: #selector(kadar)); s.add(to: .main, forMode: .common); sat = s; pre = 0
    }
    func stani() { sat?.invalidate(); sat = nil }
    func potez(_ f: (inout PolicaSvet) -> Void) { guard krenuo, !pauza, !svet.gotovo else { return }; let vrh = svet.y; f(&svet); if case .tresak(let n)? = svet.dogadjaji.first(where: { if case .tresak = $0 { true } else { false } }), n > 1 { trag = (0, 0, vrh, vrh + n, 0) }; obradi(0, tiho: false) }
    func tik() { lak.impactOccurred(intensity: 0.5) }

    @objc private func kadar(_ l: CADisplayLink) {
        defer { pre = l.timestamp }
        guard pre > 0, krenuo, !pauza else { return }
        let dt = min(0.05, l.timestamp - pre)
        svet.korak(dt); obradi(dt, tiho: false)
    }

    private func prsni(_ n: Int, x: ClosedRange<Double>, y: Double, _ boje: [UInt32], brzina: Double) {
        for _ in 0..<n { iskre.append(.init(x: .random(in: x), y: y, vx: .random(in: -1...1) * brzina, vy: .random(in: -1.2...0.2) * brzina, t: 0, traje: .random(in: 0.4...0.9), r: .random(in: 0.08...0.2), boja: boje.randomElement()!, teza: -26)) }
    }

    /// Mere čestica su u poljima police, a y raste naniže.
    private func obradi(_ dt: Double, tiho: Bool) {
        for i in iskre.indices { iskre[i].t += dt; iskre[i].x += iskre[i].vx * dt; iskre[i].y += iskre[i].vy * dt; iskre[i].vy -= iskre[i].teza * dt }
        iskre.removeAll { $0.t > $0.traje }
        tresak = max(0, tresak - dt * 4); bljesak.1 = max(0, bljesak.1 - dt * 3.2)
        if let n = natpis { natpis = n.1 > dt ? (n.0, n.1 - dt) : nil }
        let d = svet.dogadjaji; poslato += svet.zaSlanje; svet.ocisti()
        for e in d {
            switch e {
            case .okret: if !tiho { lak.impactOccurred(intensity: 0.6) }
            case .tresak: tresak = max(tresak, 0.45); if !tiho { jak.impactOccurred(intensity: 0.8); Zvuk.pusti(.vojskaStavi, jacina: 0.3) }
            case .redovi(let r, let k):
                bljesak = (r, 1); tresak = min(1, 0.3 + Double(r.count) * 0.2)
                for b in r { prsni(16, x: 0...9, y: Double(b) + 0.5, PolicaCrtez.boje.map(\.0), brzina: 9) }
                natpis = (r.count >= 4 ? "Cela polica!" : k > 1 ? "Kombo ×\(k)" : r.count == 3 ? "Tri reda!" : r.count == 2 ? "Dva reda" : "", 0.9)
                if natpis?.0.isEmpty == true { natpis = nil }
                if !tiho { Zvuk.pusti(r.count >= 3 ? .osvojeno : k > 1 ? .kombo : .tacno, jacina: 0.35); jak.impactOccurred() }
            case .moc(let m): tresak = 0.8; if let t = [1: "Bum!", 2: "Munja!", 3: "Zlato +300"][m] { natpis = (t, 1) }; if !tiho { Zvuk.pusti(.kombo, jacina: 0.35) }
            case .dobijena(let m): natpis = ("+ \(PolicaView.naziv(m))", 1.2); if !tiho { Zvuk.pusti(.kartaDobijena, jacina: 0.35) }
            case .nivo(let n): natpis = ("Nivo \(n)", 1.2); if !tiho { Zvuk.pusti(.nivoGore, jacina: 0.35) }
            case .poplava: tresak = 0.3; if !tiho { lak.impactOccurred() }
            case .kraj: pao = true
            }
        }
        if let t = trag { trag = t.t > 0.25 ? nil : (t.0, t.1, t.2, t.3, t.4 + dt) }
    }
    func primiPrasinu(_ n: Int) { svet.podigni(n); if n > 0 { natpis = ("Prašina!", 0.9) }; obradi(0, tiho: false) }
}

/// Crta policu, oblik koji pada i male sličice.
@MainActor
struct PolicaCrtez {
    static let boje: [(UInt32, UInt32)] = [(0x2FA7DE, 0x1C76A3), (0xF4B90A, 0xBB8804), (0x7A4BD0, 0x55309C), (0x3B62D6, 0x26428F), (0xF08A2C, 0xB9610F), (0x2E9466, 0x1D6A47), (0xE2573A, 0xA93A23), (0xE86FA4, 0xB44A7B), (0x9A9187, 0x6F675E)]

    /// Jedno polje je kutija ili hrbat knjige; svaka boja ima i svoj znak, da se razlikuju i bez boje.
    static func polje(_ g: GraphicsContext, _ x: Double, _ y: Double, _ c: Double, _ v: Int) {
        let q = boje[max(0, v % 100 - 1) % 9]
        func f(_ p: Path, _ h: UInt32, _ a: Double = 1) { g.fill(p, with: .color(Color(hex: h).opacity(a))) }
        func kv(_ a: Double, _ b: Double, _ w: Double, _ h: Double, _ r: Double) -> Path { Path(roundedRect: CGRect(x: x + a * c, y: y + b * c, width: w * c, height: h * c), cornerRadius: r * c) }
        func kr(_ a: Double, _ b: Double, _ r: Double) -> Path { Path(ellipseIn: CGRect(x: x + (a - r) * c, y: y + (b - r) * c, width: 2 * r * c, height: 2 * r * c)) }
        f(kv(0.025, 0.025, 0.95, 0.95, 0.16), q.1); f(kv(0.025, 0.025, 0.95, 0.85, 0.16), q.0); f(kv(0.1, 0.08, 0.8, 0.08, 0.04), 0xFFFFFF, 0.4)
        switch v / 100 {
        case 1: f(kr(0.5, 0.52, 0.27), 0x20252E); f(kv(0.55, 0.12, 0.1, 0.2, 0.03), 0x20252E); f(kr(0.66, 0.14, 0.09), 0xFFE07A); f(kr(0.41, 0.43, 0.07), 0xFFFFFF, 0.8); return
        case 2: var p = Path(); p.addLines([(0.58, 0.12), (0.26, 0.52), (0.47, 0.52), (0.4, 0.82), (0.74, 0.4), (0.53, 0.4)].map { CGPoint(x: x + $0.0 * c, y: y + $0.1 * c) }); p.closeSubpath(); f(p, 0xFFFFFF); return
        case 3: f(kr(0.5, 0.48, 0.28), 0xFFF1B8); f(kr(0.5, 0.48, 0.21), 0xF4B90A); f(kv(0.46, 0.34, 0.08, 0.28, 0.02), 0xFFF1B8); return
        default: break
        }
        switch v % 100 {
        case 1: f(kv(0.2, 0.32, 0.6, 0.09, 0.03), 0xFFFFFF, 0.75); f(kv(0.2, 0.52, 0.6, 0.09, 0.03), 0xFFFFFF, 0.75)
        case 2: f(kr(0.5, 0.47, 0.17), 0xFFFFFF, 0.8)
        case 3: f(kv(0.3, 0.24, 0.12, 0.48, 0.03), 0xFFFFFF, 0.7); f(kv(0.56, 0.24, 0.12, 0.48, 0.03), 0xFFFFFF, 0.7)
        case 4: f(kv(0.32, 0.29, 0.36, 0.36, 0.05), 0xFFFFFF, 0.75)
        case 5: var p = Path(); p.addLines([(0.5, 0.24), (0.76, 0.68), (0.24, 0.68)].map { CGPoint(x: x + $0.0 * c, y: y + $0.1 * c) }); p.closeSubpath(); f(p, 0xFFFFFF, 0.75)
        case 6: f(kv(0.44, 0.24, 0.12, 0.48, 0.03), 0xFFFFFF, 0.75); f(kv(0.26, 0.42, 0.48, 0.12, 0.03), 0xFFFFFF, 0.75)
        case 7: f(kr(0.5, 0.47, 0.2), 0xFFFFFF, 0.8); f(kr(0.5, 0.47, 0.11), q.0)
        case 8: for a in [0.3, 0.5, 0.7] { f(kr(a, 0.47, 0.07), 0xFFFFFF, 0.8) }
        default: f(kr(0.32, 0.36, 0.08), 0xFFFFFF, 0.3); f(kr(0.64, 0.56, 0.12), 0xFFFFFF, 0.3)
        }
    }

    static func tabla(_ g0: GraphicsContext, _ igra: PolicaIgra, _ c: Double) {
        let s = igra.svet, w = Double(PolicaSvet.w), h = Double(PolicaSvet.h); var g = g0
        if igra.tresak > 0, !UIAccessibility.isReduceMotionEnabled { g.translateBy(x: 0, y: sin(igra.tresak * .pi) * c * 0.16) }
        // Zadnja strana ormara sa daskama.
        g.fill(Path(roundedRect: CGRect(x: -10, y: -10, width: w * c + 20, height: h * c + 22), cornerRadius: 14), with: .color(Color(hex: 0x8A5327)))
        g.fill(Path(roundedRect: CGRect(x: -10, y: -10, width: w * c + 20, height: h * c + 16), cornerRadius: 14), with: .color(Color(hex: 0xB9773F)))
        g.fill(Path(roundedRect: CGRect(x: 0, y: 0, width: w * c, height: h * c), cornerRadius: 5), with: .color(Color(hex: 0x3B2A20)))
        for b in 0..<PolicaSvet.h { for a in 0..<PolicaSvet.w where (a + b) % 2 == 0 { g.fill(Path(CGRect(x: Double(a) * c, y: Double(b) * c, width: c, height: c)), with: .color(.white.opacity(0.035))) } }
        var t = g; t.clip(to: Path(CGRect(x: 0, y: 0, width: w * c, height: h * c)))
        for (i, v) in s.polja.enumerated() where v != 0 { polje(t, Double(i % PolicaSvet.w) * c, Double(i / PolicaSvet.w) * c, c, v) }
        if !s.gotovo {
            // Snop svetla pokazuje kolone u koje oblik pada, a crta na dnu gde staje.
            let kol = Set(s.pada.polja.map { $0[0] + s.x }), dno = s.dno
            for a in kol {
                let naj = s.pada.polja.filter { $0[0] + s.x == a }.map { $0[1] }.max()!, od = Double(s.y + naj + 1) * c, d = Double(dno + naj + 1) * c
                if d > od { t.fill(Path(CGRect(x: Double(a) * c, y: od, width: c, height: d - od)), with: .linearGradient(Gradient(colors: [Color(hex: boje[s.pada.boja - 1].0).opacity(0.04), Color(hex: boje[s.pada.boja - 1].0).opacity(0.38)]), startPoint: CGPoint(x: 0, y: od), endPoint: CGPoint(x: 0, y: d))) }
                t.fill(Path(roundedRect: CGRect(x: Double(a) * c + 2, y: d - 4, width: c - 4, height: 4), cornerRadius: 2), with: .color(.white.opacity(0.85)))
            }
            for (i, p) in s.pada.polja.enumerated() { polje(t, Double(p[0] + s.x) * c, Double(p[1] + s.y) * c, c, s.pada.boja + (i == 1 ? (s.pada.posebno ?? 0) * 100 : 0)) }
        }
        if igra.bljesak.1 > 0 { let u = igra.bljesak.1; for b in igra.bljesak.0 { let sir = w * c * u; t.fill(Path(roundedRect: CGRect(x: (w * c - sir) / 2, y: (Double(b) + 0.5 - u / 2) * c, width: sir, height: c * u), cornerRadius: 6), with: .color(.white.opacity(0.95))) } }
        for i in igra.iskre { let r = i.r * c * (1 - i.t / i.traje); g.fill(Path(roundedRect: CGRect(x: i.x * c - r, y: i.y * c - r, width: 2 * r, height: 2 * r), cornerRadius: r * 0.4), with: .color(Color(hex: i.boja))) }
    }
}

/// Mali oblik za „sledeći” i „ostavljen”.
private struct OblikMali: View {
    let oblik: PolicaSvet.Oblik?
    var c = 14.0
    var body: some View {
        Canvas { g, v in
            guard let o = oblik else { return }
            let w = Double(o.polja.map { $0[0] }.max()! + 1) * c, h = Double(o.polja.map { $0[1] }.max()! + 1) * c
            for (i, p) in o.polja.enumerated() { PolicaCrtez.polje(g, (v.width - w) / 2 + Double(p[0]) * c, (v.height - h) / 2 + Double(p[1]) * c, c, o.boja + (i == 1 ? (o.posebno ?? 0) * 100 : 0)) }
        }
        .frame(width: 4 * c + 4, height: 2 * c + 6)
    }
}

/// Cela igra: gore ostavljeni i sledeći, u sredini polica, dole moći. Koriste je i solo i duel.
struct PolicaPolje: View {
    let igra: PolicaIgra
    var dno: AnyView?
    @State private var baza = 0.0
    @State private var bazaY = 0.0
    @State private var rukuje = false
    @State private var zavrsen = false

    var body: some View {
        let s = igra.svet
        VStack(spacing: 8) {
            HStack(alignment: .center, spacing: 10) {
                Button { igra.potez { $0.ostavi() } } label: {
                    ZStack { if s.ostavljen == nil { Image(systemName: "tray.and.arrow.down.fill").font(.system(size: 20, weight: .bold)).foregroundStyle(.white.opacity(0.7)) }; OblikMali(oblik: s.ostavljen) }
                        .frame(width: 74, height: 48).background(.black.opacity(0.22), in: RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(BezPrigusenja()).accessibilityLabel("Ostavi oblik za kasnije")
                VStack(spacing: 0) {
                    Text("\(s.poeni)").font(.naslov(28)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
                    Text(red2).font(.tekst(14, .bold)).monospacedDigit()
                }
                .frame(maxWidth: .infinity)
                HStack(spacing: 0) { OblikMali(oblik: s.dalje.first, c: 14); OblikMali(oblik: s.dalje[1], c: 9).opacity(0.75) }
                    .padding(.horizontal, 4).frame(height: 48).background(.black.opacity(0.22), in: RoundedRectangle(cornerRadius: 12)).accessibilityElement().accessibilityLabel("Sledeći oblici")
            }
            .foregroundStyle(.white).padding(.horizontal, 14)
            GeometryReader { g in
                let c = min((g.size.width - 44) / Double(PolicaSvet.w), (g.size.height - 26) / Double(PolicaSvet.h))
                let w = c * Double(PolicaSvet.w), h = c * Double(PolicaSvet.h)
                Canvas { x, v in x.translateBy(x: (v.width - w) / 2, y: (v.height - h) / 2); PolicaCrtez.tabla(x, igra, c) }
                    .contentShape(Rectangle()).gesture(prst(c))
                    .overlay(alignment: .top) {
                        if let n = igra.natpis { Text(n.0).font(.naslov(42)).tracking(-1.6).foregroundStyle(.white).shadow(color: .black.opacity(0.6), radius: 0, y: 3).id(n.0).transition(.scale(scale: 0.4).combined(with: .opacity)).padding(.top, h * 0.3).allowsHitTesting(false) }
                    }
                    .animation(.spring(duration: 0.3, bounce: 0.5), value: igra.natpis?.0)
            }
            .accessibilityElement().accessibilityLabel("Polica, složeno redova \(s.redova)").accessibilityAddTraits(.allowsDirectInteraction)
            .accessibilityAction(named: "Okreni") { igra.potez { $0.okreni() } }.accessibilityAction(named: "Levo") { igra.potez { $0.pomeri(-1) } }
            .accessibilityAction(named: "Desno") { igra.potez { $0.pomeri(1) } }.accessibilityAction(named: "Baci") { igra.potez { $0.baci() } }
            if let dno { dno } else if s.mod == .moci { moci }
        }
        .padding(.top, 52)
    }

    private var red2: String {
        let s = igra.svet
        switch s.mod {
        case .trka: return "\(s.redova) od \(PolicaSvet.ciljTrke), \(Self.vreme(s.vreme))"
        case .mirno, .duel: return "redova \(s.redova)"
        default: return "nivo \(s.nivo + 1), redova \(s.redova)"
        }
    }
    static func vreme(_ t: Double) -> String { "\(Int(t) / 60):\(String(format: "%02d", Int(t) % 60))" }

    /// Vuci levo i desno za pomeranje, dodir okreće, trzaj naniže baca, naviše ostavlja.
    private func prst(_ c: Double) -> some Gesture {
        DragGesture(minimumDistance: 0).onChanged { d in
            if !rukuje { rukuje = true; baza = 0; bazaY = 0; zavrsen = false }
            guard !zavrsen else { return }
            let dx = d.translation.width - baza, dy = d.translation.height - bazaY, korak = c * 0.8
            if abs(dx) >= korak { let n = Int(dx / korak); baza += Double(n) * korak; for _ in 0..<abs(n) { igra.potez { if $0.pomeri(n > 0 ? 1 : -1) { igra.tik() } } } }
            let uspravno = abs(d.translation.height) > abs(d.translation.width) * 1.4
            if uspravno, d.velocity.height > 1100, d.translation.height > 34 { zavrsen = true; igra.potez { $0.baci() } }
            else if uspravno, d.translation.height < -44, d.velocity.height < -300 { zavrsen = true; igra.potez { $0.ostavi() } }
            else if dy >= c * 0.8, d.velocity.height < 1000 { bazaY += c * 0.8; igra.potez { $0.spusti() } }
        }.onEnded { d in
            rukuje = false
            if !zavrsen, hypot(d.translation.width, d.translation.height) < 12 { igra.potez { $0.okreni() } }
        }
    }

    private var moci: some View {
        HStack(spacing: 10) {
            ForEach(PolicaSvet.Moc.allCases, id: \.self) { m in
                let n = igra.svet.moci[m] ?? 0
                Button { igra.potez { $0.upotrebi(m) } } label: {
                    VStack(spacing: 2) { Image(systemName: PolicaView.znak(m)).font(.system(size: 19, weight: .black)).frame(height: 22); Text(PolicaView.naziv(m)).font(.tekst(12, .bold)) }
                        .foregroundStyle(.white).frame(maxWidth: .infinity, minHeight: 52).background(PolicaView.boja(m), in: RoundedRectangle(cornerRadius: 13))
                        .overlay(alignment: .topTrailing) { if n > 1 { Text("\(n)").font(.naslov(13)).foregroundStyle(Color.tinta).frame(width: 22, height: 22).background(.white, in: Circle()).offset(x: 5, y: -7) } }
                }
                .buttonStyle(BezPrigusenja()).disabled(n == 0).opacity(n == 0 ? 0.35 : 1).accessibilityLabel("\(PolicaView.naziv(m)), ima \(n)")
            }
        }
        .padding(.horizontal, 14).padding(.bottom, 4)
    }
}

/// Zid iza ormara; boja se menja sa nivoom.
struct PolicaZid: View {
    let nivo: Int
    private static let boje: [(UInt32, UInt32)] = [(0x176B77, 0x125A65), (0x7A3B5E, 0x69304F), (0x26428F, 0x1E367A), (0x9A4A2A, 0x853D21), (0x1F6E4A, 0x195C3D), (0x55309C, 0x482786)]
    var body: some View {
        let q = Self.boje[nivo % Self.boje.count]
        Canvas { g, v in
            g.fill(Path(CGRect(origin: .zero, size: v)), with: .color(Color(hex: q.0)))
            // Tapet: redovi otvorenih knjiga.
            for b in 0..<Int(v.height / 58) + 1 { for a in 0..<Int(v.width / 74) + 2 {
                let x = Double(a) * 74 - (b % 2 == 0 ? 0 : 37), y = Double(b) * 58 + 16; var p = Path()
                p.move(to: CGPoint(x: x, y: y + 5)); p.addQuadCurve(to: CGPoint(x: x + 17, y: y + 5), control: CGPoint(x: x + 9, y: y - 3)); p.addQuadCurve(to: CGPoint(x: x + 34, y: y + 5), control: CGPoint(x: x + 25, y: y - 3))
                p.addLine(to: CGPoint(x: x + 34, y: y + 23)); p.addQuadCurve(to: CGPoint(x: x + 17, y: y + 23), control: CGPoint(x: x + 25, y: y + 15)); p.addQuadCurve(to: CGPoint(x: x, y: y + 23), control: CGPoint(x: x + 9, y: y + 15)); p.closeSubpath()
                g.fill(p, with: .color(Color(hex: q.1)))
            } }
        }
        .ignoresSafeArea().animation(.easeInOut(duration: 0.8), value: nivo).accessibilityHidden(true)
    }
}

struct PolicaView: View {
    @Environment(\.dismiss) private var zatvori
    @Environment(\.scenePhase) private var faza
    @State private var igra: PolicaIgra?
    @State private var noviRekord = false
    #if DEBUG
    private let odmah = UserDefaults.standard.string(forKey: "mod").flatMap(PolicaSvet.Mod.init)
    #else
    private let odmah: PolicaSvet.Mod? = nil
    #endif

    static func naziv(_ m: PolicaSvet.Moc) -> String { switch m { case .potres: "Potres"; case .sat: "Uspori"; case .metla: "Metla"; case .stap: "Štap" } }
    static func znak(_ m: PolicaSvet.Moc) -> String { switch m { case .potres: "arrow.down.to.line.compact"; case .sat: "hourglass"; case .metla: "wind"; case .stap: "rectangle.portrait.fill" } }
    static func boja(_ m: PolicaSvet.Moc) -> Color { switch m { case .potres: Color(hex: 0xC8412A); case .sat: Color(hex: 0x1D8A7F); case .metla: Color(hex: 0x3B62D6); case .stap: Color(hex: 0x7A4BD0) } }
    private static func naziv(_ m: PolicaSvet.Mod) -> (String, String, UInt32) {
        switch m {
        case .klasika: ("Klasika", "Sve brže, dok ima mesta", 0xF4B90A)
        case .moci: ("Moći", "Bombe, munje i četiri moći u ruci", 0xE2573A)
        case .trka: ("Trka", "Trideset redova što pre", 0x2FA7DE)
        case .poplava: ("Poplava", "Prašina raste odozdo", 0x2E9466)
        case .mirno: ("Mirno", "Bez žurbe i bez kraja", 0xC9B6E8)
        case .duel: ("Duel", "", 0)
        }
    }

    var body: some View {
        ZStack(alignment: .top) {
            PolicaZid(nivo: igra?.svet.nivo ?? 0)
            if let igra {
                PolicaPolje(igra: igra).allowsHitTesting(!igra.pao && !igra.pauza)
                if igra.pauza { pauza(igra) }
                if igra.pao { kraj(igra) }
            } else { izbor }
        }
        .overlay(alignment: .topLeading) { KrugDugme(ikonica: "xmark", opis: "Izađi") { if igra == nil { zatvori() } else { igra?.stani(); igra = nil } }.background(.white, in: Circle()).environment(\.colorScheme, .light).padding(.leading, 10) }
        .overlay(alignment: .topTrailing) { if let igra, !igra.pao { KrugDugme(ikonica: "pause.fill", opis: "Pauza") { igra.pauza = true }.background(.white, in: Circle()).environment(\.colorScheme, .light).padding(.trailing, 10) } }
        .toolbar(.hidden, for: .navigationBar).toolbar(.hidden, for: .tabBar).statusBarHidden().bezSvajpaNazad()
        .onAppear { Muzika.pusti("polica", jacina: 0.3); if let odmah { kreni(odmah) } }.onDisappear { igra?.stani(); Muzika.stani() }
        .onChange(of: faza) { _, f in if f != .active, let igra, !igra.pao { igra.pauza = true } }
        .onChange(of: igra?.pauza) { _, p in Muzika.pauza(p == true) }
        .onChange(of: igra?.pao) { _, p in if p == true, let igra { zavrsi(igra) } }
    }

    private func kreni(_ m: PolicaSvet.Mod) { igra?.stani(); noviRekord = false; let i = PolicaIgra(mod: m, seme: .random(in: 0...UInt32.max)); i.krenuo = true; i.pokreni(); igra = i }

    /// U trci je rekord najkraće vreme u sekundama, a drugde najviše poena.
    private static func rekord(_ m: PolicaSvet.Mod) -> Int { UserDefaults.standard.integer(forKey: "polica.rekord.\(m.rawValue)") }
    private func zavrsi(_ i: PolicaIgra) {
        let m = i.svet.mod, stari = Self.rekord(m), novi = m == .trka ? Int(i.svet.vreme) : i.svet.poeni
        if m == .klasika { Task { await Sesija.trenutna?.upisiRezultat(igra: "polica", poeni: novi, tacnih: 0, netacnih: 0, prosekMs: nil) } }
        noviRekord = m == .trka ? i.svet.uspeh && (stari == 0 || novi < stari) : novi > stari
        if noviRekord { UserDefaults.standard.set(novi, forKey: "polica.rekord.\(m.rawValue)") }
        Zvuk.pusti(noviRekord || i.svet.uspeh ? .pobeda : .kraj, jacina: 0.45)
    }

    private var izbor: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Složi policu").font(.naslov(52)).tracking(-2.2).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.7)
            Text("Vuci da pomeriš, dodirni da okreneš, trzni naniže da baciš.").font(.tekst(17, .semibold)).foregroundStyle(.white).fixedSize(horizontal: false, vertical: true).padding(.bottom, 6)
            ForEach(PolicaSvet.Mod.allCases.filter { $0 != .duel }, id: \.self) { m in
                let (n, o, b) = Self.naziv(m), r = Self.rekord(m)
                Button { kreni(m) } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 1) { Text(n).font(.naslov(27)).tracking(-0.8); Text(o).font(.tekst(15, .semibold)) }
                        Spacer(minLength: 6)
                        if r > 0 { Text(m == .trka ? PolicaPolje.vreme(Double(r)) : "\(r)").font(.naslov(20)).monospacedDigit() }
                    }
                    .foregroundStyle(Color.tinta).padding(.horizontal, 18).frame(maxWidth: .infinity, maxHeight: 96).background(Color(hex: b), in: RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(BezPrigusenja())
            }
        }
        .padding(.horizontal, 18).padding(.top, 74).padding(.bottom, 16)
    }

    private func pauza(_ i: PolicaIgra) -> some View {
        VStack(spacing: 14) { Text("Pauza").font(.naslov(48)).tracking(-1.9); Button("Nastavi") { i.pauza = false }.buttonStyle(.primarno) }
            .foregroundStyle(Color.tinta).padding(22).background(Color.zuta, in: RoundedRectangle(cornerRadius: 24)).padding(.horizontal, 20).environment(\.colorScheme, .light).frame(maxHeight: .infinity)
    }

    private func kraj(_ i: PolicaIgra) -> some View {
        let m = i.svet.mod, trka = m == .trka
        return VStack(alignment: .leading, spacing: 12) {
            Text(noviRekord ? "Novi rekord!" : i.svet.uspeh ? "Složeno!" : "Nema više mesta").font(.naslov(40)).tracking(-1.5).lineLimit(1).minimumScaleFactor(0.7)
            HStack(alignment: .firstTextBaseline) { Text(trka ? PolicaPolje.vreme(i.svet.vreme) : "\(i.svet.poeni)").font(.naslov(60)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6); Spacer(); Text("redova \(i.svet.redova)").font(.tekst(18, .bold)) }
            Button("Još jednom") { kreni(m) }.buttonStyle(.primarno)
            Button("Drugi mod") { igra?.stani(); igra = nil }.font(.tekst(17, .bold)).frame(maxWidth: .infinity, minHeight: 44)
        }
        .foregroundStyle(Color.tinta).padding(22).background(Color.zuta.clipShape(UnevenRoundedRectangle(topLeadingRadius: 26, topTrailingRadius: 26)).ignoresSafeArea(edges: .bottom))
        .environment(\.colorScheme, .light).frame(maxHeight: .infinity, alignment: .bottom)
    }
}

struct PolicaDuelView: View {
    let soba: SobaDrustva<PolicaDuel>
    @State private var igra: PolicaIgra?
    @State private var primljeno = 0
    private var j: PolicaDuel.Javno { soba.javno! }
    /// Ko je duže ostao, pa ko ima više redova.
    private var red: [Int] { soba.svaMesta.sorted { (j.ispali.firstIndex(of: $0) ?? 99, j.redova[$0] ?? 0) > (j.ispali.firstIndex(of: $1) ?? 99, j.redova[$1] ?? 0) } }

    var body: some View {
        ZStack(alignment: .top) {
            PolicaZid(nivo: igra?.svet.nivo ?? 0)
            if let igra {
                PolicaPolje(igra: igra, dno: AnyView(protivnici))
                if !igra.krenuo {
                    TimelineView(.periodic(from: .now, by: 0.2)) { v in Text("\(max(1, Int(j.pocetak.timeIntervalSince(v.date).rounded(.up))))").font(.naslov(130)).foregroundStyle(.white).frame(maxHeight: .infinity) }.allowsHitTesting(false)
                }
                if igra.pao, !j.gotovo { Text("Tvoja polica je puna, gledaj ostale").font(.tekst(18, .bold)).foregroundStyle(Color.tinta).padding(16).background(Color.zuta, in: RoundedRectangle(cornerRadius: 14)).frame(maxHeight: .infinity) }
            }
            if let r = j.rok { Odbrojavanje(rok: r).foregroundStyle(.white).frame(height: 44) }
            if j.gotovo { kraj }
        }
        .task(id: j.seme) {
            igra?.stani(); primljeno = 0
            let i = PolicaIgra(mod: .duel, seme: j.seme); igra = i; i.pokreni()
            try? await Task.sleep(for: .seconds(max(0, j.pocetak.timeIntervalSinceNow)))
            guard !Task.isCancelled else { return }
            i.krenuo = true
            while !Task.isCancelled, !j.gotovo {
                try? await Task.sleep(for: .seconds(1))
                let ispao = i.pao, salje = min(12, i.poslato); i.poslato -= salje
                soba.posalji(PotezDrustva(niz: [salje, ispao ? 1 : 0, i.svet.redova, i.svet.poeni], tekst: i.svet.polja.map { String($0 % 100) }.joined()), faza: j.faza)
                if ispao { break }
            }
        }
        .onChange(of: j.prasina[soba.mojeMesto]) { _, n in guard let n, n > primljeno else { return }; igra?.primiPrasinu(n - primljeno); primljeno = n }
        .onChange(of: j.gotovo) { _, g in if g { igra?.stani() } }
        .onDisappear { igra?.stani() }
    }

    private var protivnici: some View {
        HStack(spacing: 12) {
            ForEach(soba.svaMesta.filter { $0 != soba.mojeMesto }.prefix(5), id: \.self) { m in
                HStack(spacing: 5) {
                    Canvas { g, v in
                        let c = v.width / 9
                        g.fill(Path(CGRect(origin: .zero, size: v)), with: .color(Color(hex: 0x3B2A20)))
                        for (i, z) in (j.police[m] ?? "").enumerated() { if let b = z.wholeNumberValue, b > 0 { g.fill(Path(CGRect(x: Double(i % 9) * c, y: Double(i / 9) * c, width: c - 0.4, height: c - 0.4)), with: .color(Color(hex: PolicaCrtez.boje[b - 1].0))) } }
                    }
                    .frame(width: 36, height: 64).clipShape(RoundedRectangle(cornerRadius: 4))
                    AvatarSlika(avatar: soba.avatar(m), velicina: 30)
                }
                .grayscale(j.ispali.contains(m) ? 1 : 0).opacity(j.ispali.contains(m) ? 0.45 : 1).accessibilityElement().accessibilityLabel("\(soba.ime(m)), redova \(j.redova[m] ?? 0)\(j.ispali.contains(m) ? ", van igre" : "")")
            }
        }
        .padding(.bottom, 4)
    }

    private var kraj: some View {
        VStack(alignment: .leading, spacing: 14) {
            Spacer()
            AvatarSlika(avatar: soba.avatar(red[0]), velicina: 130)
            Text(red[0] == soba.mojeMesto ? "Tvoja polica!" : "\(soba.ime(red[0])) pobeđuje").font(.naslov(48)).tracking(-1.9).fixedSize(horizontal: false, vertical: true)
            ForEach(Array(red.enumerated()), id: \.element) { i, m in
                HStack(spacing: 12) { Text("\(i + 1)").font(.naslov(22)).frame(width: 26); AvatarSlika(avatar: soba.avatar(m), velicina: 42); Text(soba.ime(m)).font(.tekst(18, .bold)); Spacer(); Text("redova \(j.redova[m] ?? 0)").font(.tekst(17, .bold)).monospacedDigit() }
            }
            Spacer()
            if soba.domacin { Button("Igramo ponovo") { soba.zapocni() }.buttonStyle(.primarno) }
        }
        .foregroundStyle(Color.tinta).padding(22).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading).background(Color.zuta.ignoresSafeArea()).environment(\.colorScheme, .light)
        .onAppear { Zvuk.pusti(.pobeda, jacina: 0.5) }
    }
}
