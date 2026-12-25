import SwiftUI

private let bojeKnjiga: [UInt32] = [0xD2441F, 0x2F55C9, 0xF4B90A, 0x1F8A62, 0x8FCBFF, 0xC5A0F0, 0xF6C9A8, 0x7BD0A4, 0xE86FA4, 0x14152B, 0xFFF6E3, 0x8A5A32]

// MARK: Izvuci knjigu

struct IzvuciView: View {
    let nivo: Int
    let tok: MozgalicaTok
    @State private var x: Izvuci
    @State private var pre: [Izvuci] = []
    @State private var vuce: (i: Int, pomak: CGFloat, opseg: ClosedRange<Int>)?
    @State private var napolju = false
    init(nivo: Int, tok: MozgalicaTok) { self.nivo = nivo; self.tok = tok; _x = State(initialValue: Izvuci(Mozgalica.nivoi.izvuci[nivo].t)) }

    var body: some View {
        GeometryReader { g in
            let ram: CGFloat = 12, k = (min(g.size.width - 24, g.size.height - 40) - ram * 2) / 6
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 14).fill(Color(hex: 0x4A1E10)).frame(width: k * 6 + ram * 2, height: k * 6 + ram * 2)
                VStack(spacing: 0) { ForEach(0..<6, id: \.self) { r in HStack(spacing: 0) { ForEach(0..<6, id: \.self) { c in RoundedRectangle(cornerRadius: 5).fill(Color(hex: 0x2E120A)).padding(1.5).frame(width: k, height: k) } } } }.offset(x: ram, y: ram)
                // Izlaz: ram je tu probijen do ivice ekrana.
                Color(hex: 0x2E120A).frame(width: ram + (g.size.width - k * 6 - ram * 2) / 2, height: k).overlay { Image(systemName: "chevron.right").font(.system(size: 15, weight: .black)).foregroundStyle(Color.zuta) }.offset(x: ram + k * 6, y: ram + 2 * k)
                ForEach(x.knjige.indices, id: \.self) { i in knjiga(i, k).offset(x: ram, y: ram) }
            }
            .frame(width: k * 6 + ram * 2, height: k * 6 + ram * 2).position(x: g.size.width / 2, y: g.size.height / 2)
        }
        .onChange(of: tok.vrati) { _, _ in if let p = pre.popLast() { withAnimation(.snappy) { x = p }; tok.potezi -= 1 } }
        .onChange(of: tok.pomoc) { _, _ in if let p = x.resi()?.first { pomeri(p.0, p.1) } }
        .sensoryFeedback(.impact(weight: .light), trigger: tok.potezi)
    }

    private func knjiga(_ i: Int, _ k: CGFloat) -> some View {
        let q = x.knjige[i], d = CGFloat(q.duz) * k, pomak = vuce?.i == i ? vuce!.pomak : 0, van = i == 0 && napolju ? k * 6 : 0
        let boja = Color(hex: i == 0 ? bojeKnjiga[0] : bojeKnjiga[1 + (i * 5 + nivo) % 8])
        return KnjigaLezi(boja: boja, glavna: i == 0, duz: d - 5, deb: k - 5)
            .rotationEffect(.degrees(q.uspravna ? 90 : 0)).frame(width: q.uspravna ? k : d, height: q.uspravna ? d : k)
            .contentShape(Rectangle())
            .offset(x: CGFloat(q.kol) * k + (q.uspravna ? 0 : pomak) + van, y: CGFloat(q.red) * k + (q.uspravna ? pomak : 0))
            .gesture(DragGesture(minimumDistance: 3).onChanged { v in
                if vuce?.i != i { vuce = (i, 0, x.opseg(i)) }
                let m = CGFloat(x.mesto(i)), o = vuce!.opseg
                vuce!.pomak = min((CGFloat(o.upperBound) - m) * k, max((CGFloat(o.lowerBound) - m) * k, q.uspravna ? v.translation.height : v.translation.width))
            }.onEnded { _ in
                guard let v = vuce else { return }
                let na = x.mesto(i) + Int((v.pomak / k).rounded()); withAnimation(.snappy(duration: 0.18)) { vuce = nil }; pomeri(i, na)
            })
            .accessibilityElement().accessibilityLabel(i == 0 ? "Crvena knjiga" : "Knjiga \(i)").accessibilityValue("Red \(q.red + 1), kolona \(q.kol + 1)")
            .accessibilityAdjustableAction { s in let o = x.opseg(i), n = x.mesto(i) + (s == .increment ? 1 : -1); if o.contains(n) { pomeri(i, n) } }
    }
    private func pomeri(_ i: Int, _ na: Int) {
        guard na != x.mesto(i) else { return }
        pre.append(x); tok.potezi += 1; Zvuk.pusti(.vojskaStavi, jacina: 0.25)
        withAnimation(.snappy(duration: 0.22)) { x.pomeri(i, na: na) }
        if x.resena { withAnimation(.easeIn(duration: 0.45).delay(0.12)) { napolju = true } completion: { tok.gotovo(zvezdice(potezi: tok.potezi, najmanje: Mozgalica.nivoi.izvuci[nivo].n)) } }
    }
}

/// Knjiga viđena od gore: korice, listovi uz donju ivicu i dve trake na hrbatu.
private struct KnjigaLezi: View {
    let boja: Color
    let glavna: Bool
    let duz: CGFloat, deb: CGFloat
    var body: some View {
        RoundedRectangle(cornerRadius: 7, style: .continuous).fill(boja)
            .overlay(alignment: .bottom) { Color(hex: 0xFFF6E3).frame(height: 5).padding(.horizontal, 5).padding(.bottom, 4) }
            .overlay(alignment: .leading) { HStack(spacing: 4) { ForEach(0..<2, id: \.self) { _ in Color.white.opacity(0.55).frame(width: 3) } }.padding(.leading, 10) }
            .overlay { if glavna { Image(systemName: "arrow.right").font(.system(size: deb * 0.4, weight: .black)).foregroundStyle(.white).offset(x: 8, y: -3) } }
            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous)).frame(width: duz, height: deb).shadow(color: .black.opacity(0.35), radius: 2, y: 2)
    }
}

// MARK: Složi po boji

struct RazvrstajView: View {
    let nivo: Int
    let tok: MozgalicaTok
    @State private var x: Razvrstaj
    @State private var pre: [Razvrstaj] = []
    @State private var uzeta: Int?
    /// Najniža visina do koje je gomila do sada otkrivena; ispod nje su boje skrivene.
    @State private var otkriveno: [Int]
    private let skriveno: Bool
    private static let znaci = ["heart.fill", "star.fill", "sun.max.fill", "leaf.fill", "cloud.fill", "moon.fill", "flame.fill", "drop.fill", "music.note", "bolt.fill", "crown.fill"]
    init(nivo: Int, tok: MozgalicaTok) {
        self.nivo = nivo; self.tok = tok
        let p = Mozgalica.nivoi.police[nivo].p
        _x = State(initialValue: Razvrstaj(police: p)); skriveno = nivo >= 24 && nivo % 3 == 2
        _otkriveno = State(initialValue: p.map { max(0, $0.count - 1) })
    }

    var body: some View {
        GeometryReader { g in
            let n = x.police.count, kol = n <= 6 ? 3 : 4, redova = (n + kol - 1) / kol
            let w = (g.size.width - 36 - CGFloat(kol - 1) * 12) / CGFloat(kol), h = min(34, (g.size.height - 30) / CGFloat(redova) / 5.6)
            VStack(spacing: h * 0.9) {
                ForEach(0..<redova, id: \.self) { r in
                    VStack(spacing: 0) {
                        HStack(alignment: .bottom, spacing: 12) { ForEach(r * kol..<min(n, r * kol + kol), id: \.self) { gomila($0, w, h) } }
                        Color.black.opacity(0.5).frame(height: 8)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .onChange(of: tok.vrati) { _, _ in if let p = pre.popLast() { withAnimation(.snappy) { x = p; uzeta = nil }; tok.potezi -= 1 } }
        .onChange(of: tok.pomoc) { _, _ in uzeta = nil; if let p = x.resi()?.first { premesti(p.0, p.1) } }
        .sensoryFeedback(.selection, trigger: uzeta)
    }

    private func gomila(_ i: Int, _ w: CGFloat, _ h: CGFloat) -> some View {
        let p = x.police[i], gore = uzeta == i ? x.gomila(i) : 0
        return VStack(spacing: 1.5) {
            Spacer(minLength: 0)
            ForEach(Array(p.enumerated()).reversed(), id: \.offset) { j, b in
                let tajna = skriveno && j < otkriveno[i], boja = Color(hex: tajna ? 0x3B5A50 : bojeKnjiga[b])
                RoundedRectangle(cornerRadius: 5, style: .continuous).fill(boja)
                    .overlay(alignment: .leading) { Color.white.opacity(tajna ? 0.15 : 0.5).frame(width: 3).padding(.leading, 8) }.overlay(alignment: .trailing) { Color.white.opacity(tajna ? 0.15 : 0.5).frame(width: 3).padding(.trailing, 8) }
                    .overlay { Image(systemName: tajna ? "questionmark" : Self.znaci[b]).font(.system(size: h * 0.46, weight: .bold)).foregroundStyle(boja.slova) }
                    .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                    .frame(width: w - CGFloat((j * 5 + i) % 3) * 3, height: h - 1.5).offset(y: j >= p.count - gore ? -h * 0.55 : 0)
            }
        }
        .frame(width: w, height: h * 4.6).background(alignment: .bottom) { if p.isEmpty { RoundedRectangle(cornerRadius: 6).strokeBorder(.white.opacity(0.35), style: .init(lineWidth: 2, dash: [6, 5])).frame(height: h * 4) } }
        .contentShape(Rectangle()).onTapGesture { dodir(i) }
        .accessibilityElement().accessibilityLabel("Gomila \(i + 1)").accessibilityValue(p.isEmpty ? "prazna" : "\(p.count) \(Jezik.oblik(p.count, "knjiga", "knjige", "knjiga")), gore znak \(p.last! + 1)").accessibilityAddTraits(uzeta == i ? [.isButton, .isSelected] : .isButton).accessibilityAction { dodir(i) }
    }
    private func dodir(_ i: Int) {
        guard let u = uzeta else { if !x.police[i].isEmpty { withAnimation(.snappy(duration: 0.15)) { uzeta = i } }; return }
        if x.moze(u, i) { premesti(u, i) } else { withAnimation(.snappy(duration: 0.15)) { uzeta = u == i || x.police[i].isEmpty ? nil : i } }
    }
    private func premesti(_ a: Int, _ b: Int) {
        pre.append(x); tok.potezi += 1; Zvuk.pusti(.vojskaStavi, jacina: 0.25)
        withAnimation(.snappy(duration: 0.24)) {
            x.pomeri(a, b); uzeta = nil
            otkriveno[a] = min(otkriveno[a], max(0, x.police[a].count - 1)); otkriveno[b] = min(otkriveno[b], x.police[b].count - 1)
        }
        if x.resena { Task { try? await Task.sleep(for: .milliseconds(420)); tok.gotovo(zvezdice(potezi: tok.potezi, najmanje: Mozgalica.nivoi.police[nivo].n)) } }
    }
}

// MARK: Lavirint

struct LavirintView: View {
    let nivo: Int
    let tok: MozgalicaTok
    @State private var x: Lavirint
    @State private var trci: Task<Void, Never>?
    @State private var osnova = CGPoint.zero
    @State private var staza: [Int] = []
    @State private var uhvacen = false
    @AppStorage("lavirint.uvod") private var uvod = true
    init(nivo: Int, tok: MozgalicaTok) { self.nivo = nivo; self.tok = tok; _x = State(initialValue: Lavirint(seme: Mozgalica.nivoi.lavirint[nivo].s, nivo: nivo)) }

    var body: some View {
        GeometryReader { g in
            let k = min((g.size.width - 20) / CGFloat(x.sirina), (g.size.height - 84) / CGFloat(x.visina)), w = k * CGFloat(x.sirina), h = k * CGFloat(x.visina)
            VStack(spacing: 14) {
                HStack(spacing: 10) {
                    ForEach(x.knjige.indices, id: \.self) { i in Image(systemName: "book.closed.fill").font(.system(size: 24, weight: .bold)).foregroundStyle(x.uzeto & (1 << i) != 0 ? Color(hex: bojeKnjiga[[0, 2, 7, 4, 5, 8][i]]) : .white.opacity(0.25)) }
                    if x.kljuc != nil { Image(systemName: "key.fill").font(.system(size: 22, weight: .bold)).foregroundStyle(x.imaKljuc ? Color.zuta : .white.opacity(0.25)) }
                }
                .frame(height: 40).accessibilityElement(children: .ignore).accessibilityLabel("Knjiga: \(x.uzeto.nonzeroBitCount) od \(x.knjige.count)" + (x.kljuc == nil ? "" : x.imaKljuc ? ", imaš ključ" : ", nemaš ključ"))
                ZStack(alignment: .topLeading) {
                    Canvas { c, _ in tabla(c, k) }.frame(width: w, height: h)
                    ForEach(x.moljci.indices, id: \.self) { i in let m = x.moljci[i].mesto(x.koraka); Moljac().frame(width: k * 0.8, height: k * 0.8).position(sredina(m, k)) }
                    AvatarSlika(avatar: Napredak.deljeni.s.avatar, velicina: k * 0.74).overlay(Circle().strokeBorder(.white, lineWidth: 2)).rotationEffect(.degrees(uhvacen ? 360 : 0)).scaleEffect(uhvacen ? 0.2 : 1).position(sredina(x.ja, k))
                    if x.mrak { RadialGradient(colors: [.clear, .clear, Color(hex: 0x060D18).opacity(0.97)], center: UnitPoint(x: sredina(x.ja, k).x / w, y: sredina(x.ja, k).y / h), startRadius: 0, endRadius: k * 3.1).frame(width: w, height: h).allowsHitTesting(false) }
                }
                .frame(width: w, height: h)
                Text("Prevuci prstom na stranu na koju ideš.").font(.tekst(17, .semibold)).opacity(uvod ? 1 : 0).accessibilityHidden(!uvod)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .contentShape(Rectangle())
        // Prst ne mora da se podiže: svaki novi zaokret prsta je novi pravac.
        .gesture(DragGesture(minimumDistance: 0).onChanged { v in
            if v.translation == .zero { osnova = v.location }
            let dx = v.location.x - osnova.x, dy = v.location.y - osnova.y
            if max(abs(dx), abs(dy)) > 22 { osnova = v.location; idi(abs(dx) > abs(dy) ? (dx > 0 ? 1 : 3) : (dy > 0 ? 2 : 0)) }
        }.onEnded { v in if abs(v.translation.width) + abs(v.translation.height) < 8, !x.moljci.isEmpty { korak(nil) } })
        .onChange(of: tok.pomoc) { _, _ in
            var l = x; var s = [l.ja]; for p in (l.resi() ?? []).prefix(14) { l.korakni(p); s.append(l.ja) }
            withAnimation { staza = s }
        }
        .onDisappear { trci?.cancel() }
        .accessibilityElement(children: .contain).accessibilityAction(named: "Gore") { idi(0) }.accessibilityAction(named: "Desno") { idi(1) }.accessibilityAction(named: "Dole") { idi(2) }.accessibilityAction(named: "Levo") { idi(3) }
    }
    private func sredina(_ c: Int, _ k: CGFloat) -> CGPoint { CGPoint(x: (CGFloat(c % x.sirina) + 0.5) * k, y: (CGFloat(c / x.sirina) + 0.5) * k) }

    /// Trči hodnikom do raskrsnice, knjige, zida ili moljca u blizini.
    private func idi(_ s: Int) {
        trci?.cancel(); uvod = false
        trci = Task {
            var smer = s
            while !Task.isCancelled, !uhvacen, tok.kraj == nil {
                let pre = (x.uzeto, x.imaKljuc)
                guard korak(smer) else { return }
                try? await Task.sleep(for: .milliseconds(85))
                let izlazi = (0..<4).filter { $0 != (smer + 2) % 4 && x.sused(x.ja, $0, kljuc: x.imaKljuc) != nil }
                if izlazi.count != 1 || pre != (x.uzeto, x.imaKljuc) || x.ja == x.izlaz { return }
                if x.moljci.contains(where: { m in let d = m.mesto(x.koraka); return abs(d % x.sirina - x.ja % x.sirina) + abs(d / x.sirina - x.ja / x.sirina) <= 2 }) { return }
                smer = izlazi[0]
            }
        }
    }
    @discardableResult private func korak(_ s: Int?) -> Bool {
        guard !uhvacen, tok.kraj == nil else { return false }
        let pre = (x.uzeto, x.imaKljuc); var ishod = Lavirint.Ishod.zid
        withAnimation(.linear(duration: 0.085)) { ishod = x.korakni(s); staza = [] }
        if ishod == .zid { return false }
        tok.potezi = x.koraka
        if ishod == .uhvacen {
            Zvuk.pusti(.netacno, jacina: 0.4); UINotificationFeedbackGenerator().notificationOccurred(.error)
            withAnimation(.easeIn(duration: 0.5)) { uhvacen = true } completion: { x = Lavirint(seme: Mozgalica.nivoi.lavirint[nivo].s, nivo: nivo); uhvacen = false; tok.potezi = 0 }
            return false
        }
        if pre != (x.uzeto, x.imaKljuc) { Zvuk.pusti(.slovoDa, jacina: 0.35); UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
        if x.resen { tok.gotovo(zvezdice(potezi: x.koraka, najmanje: Mozgalica.nivoi.lavirint[nivo].n)); return false }
        return true
    }

    private func tabla(_ g: GraphicsContext, _ k: CGFloat) {
        let c = Crtac(g: g), W = x.sirina, H = x.visina, w = Double(k) * Double(W), h = Double(k) * Double(H), d = Double(k), zid = max(4, d * 0.15)
        c.kv(0, 0, w, h, 6, 0x274A73)
        for i in 0..<W * H where (i % W + i / W) % 2 == 0 { c.kv(Double(i % W) * d, Double(i / W) * d, d, d, 0, 0x2C527E) }
        if staza.count > 1 { var p = Path(); p.addLines(staza.map { sredina($0, k) }); g.stroke(p, with: .color(.zuta), style: .init(lineWidth: d * 0.14, lineCap: .round, lineJoin: .round, dash: [d * 0.02, d * 0.3])) }
        // Izlaz: vrata su sjajna tek kad su sve knjige pokupljene.
        let e = sredina(x.izlaz, k), ex = Double(e.x), ey = Double(e.y); c.kv(ex - d * 0.32, ey - d * 0.4, d * 0.64, d * 0.84, d * 0.3, x.sveKnjige ? 0xF4B90A : 0x17304F); c.kv(ex - d * 0.23, ey - d * 0.3, d * 0.46, d * 0.74, d * 0.22, x.sveKnjige ? 0xFFF6E3 : 0x3E6794); c.kr(ex + d * 0.12, ey + d * 0.1, d * 0.045, 0x17304F)
        for (i, q) in x.knjige.enumerated() where x.uzeto & (1 << i) == 0 { let p = sredina(q, k), a = Double(p.x), b = Double(p.y); c.kv(a - d * 0.22, b - d * 0.29, d * 0.44, d * 0.58, 2, bojeKnjiga[[0, 2, 7, 4, 5, 8][i]]); c.kv(a - d * 0.22, b - d * 0.18, d * 0.44, d * 0.05, 0, 0xFFFFFF, 0.8); c.kv(a - d * 0.22, b - d * 0.08, d * 0.44, d * 0.05, 0, 0xFFFFFF, 0.8) }
        if let q = x.kljuc, !x.imaKljuc { let p = sredina(q, k); g.draw(Text(Image(systemName: "key.fill")).font(.system(size: k * 0.5, weight: .bold)).foregroundStyle(Color.zuta), at: p) }
        // Zidovi su police: tamna daska sa hrbatima.
        for i in 0..<W * H {
            let a = Double(i % W) * d, b = Double(i / W) * d
            if x.otvoreno[i] & 2 == 0 || i % W == W - 1 { polica(c, a + d - zid / 2, b - zid / 2, zid, d + zid, i) }
            if x.otvoreno[i] & 4 == 0 || i / W == H - 1 { polica(c, a - zid / 2, b + d - zid / 2, d + zid, zid, i + 7) }
            if i % W == 0 { polica(c, -zid / 2, b - zid / 2, zid, d + zid, i + 3) }
            if i < W { polica(c, a - zid / 2, -zid / 2, d + zid, zid, i + 5) }
        }
        if let (p, q) = x.vrata, !x.imaKljuc { let a = sredina(p, k), b = sredina(q, k), mx = Double(a.x + b.x) / 2, my = Double(a.y + b.y) / 2; let vod = abs(p - q) != 1; c.kv(mx - (vod ? d * 0.42 : d * 0.1), my - (vod ? d * 0.1 : d * 0.42), vod ? d * 0.84 : d * 0.2, vod ? d * 0.2 : d * 0.84, 3, 0xF4B90A); c.kr(mx, my, d * 0.13, 0x14152B) }
    }
    private func polica(_ c: Crtac, _ x: Double, _ y: Double, _ w: Double, _ h: Double, _ s: Int) {
        c.kv(x, y, w, h, 1.5, 0xE9C08C)
        let n = 5, u = w > h; for i in 0..<n where Crtac.sum(s, i) > 0.35 { let t = (Double(i) + 0.5) / Double(n), f = bojeKnjiga[Int(Crtac.sum(s, i + 9) * 8.9)]; if u { c.kv(x + w * t - 2, y + 1, 4, h - 2, 0.5, f) } else { c.kv(x + 1, y + h * t - 2, w - 2, 4, 0.5, f) } }
    }
}

private struct Moljac: View {
    @Environment(\.accessibilityReduceMotion) private var bezPokreta
    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: bezPokreta)) { t in
            let m = 0.7 + 0.3 * abs(sin(t.date.timeIntervalSinceReferenceDate * 9))
            Canvas { g, v in
                let k = v.width / 40; var q = g; q.scaleBy(x: k, y: k); let c = Crtac(g: q)
                for s in [-1.0, 1] { c.obl([(20, 18), (20 + s * 18 * m, 6), (20 + s * 16 * m, 22)], 0xE9DFF7); c.obl([(20, 21), (20 + s * 14 * m, 24), (20 + s * 9 * m, 34)], 0xC5A0F0) }
                c.kv(17, 10, 6, 22, 3, 0x5B3A7A); c.kr(18, 13, 1.4, 0xFFFFFF); c.kr(22, 13, 1.4, 0xFFFFFF)
            }
        }
        .accessibilityLabel("Moljac")
    }
}

// MARK: Nacrtaj put

@Observable @MainActor final class PutIgra: NSObject {
    let nivo: PutNivo
    var linije: [[Tacka]] = []
    private(set) var svet: PutSvet?
    private(set) var gotovo = false
    @ObservationIgnored private var sat: CADisplayLink?
    @ObservationIgnored private var pre: CFTimeInterval = 0
    @ObservationIgnored private var ostatak = 0.0
    init(nivo: PutNivo) { self.nivo = nivo }
    var ostalo: Double { max(0, nivo.mastilo - linije.reduce(0) { $0 + PutSvet.duzina($1) }) }

    func pocni(_ t: Tacka) { linije.append([t]) }
    func nastavi(_ t: Tacka) {
        guard let p = linije.last?.last else { return }
        let d = t - p, u = d.duz; guard u > 1.2, ostalo > 0 else { return }
        linije[linije.count - 1].append(p + d * min(1, ostalo / u))
    }
    func zavrsi() { if let l = linije.last, l.count < 2 { linije.removeLast() } }
    func pusti() {
        guard svet == nil, !linije.isEmpty else { return }
        svet = PutSvet(nivo: nivo, linije: linije); pre = 0; ostatak = 0; gotovo = false
        let s = CADisplayLink(target: self, selector: #selector(kadar)); s.add(to: .main, forMode: .common); sat = s
    }
    func stani() { sat?.invalidate(); sat = nil }
    func nazad() { stani(); svet = nil; gotovo = false }
    @objc private func kadar(_ l: CADisplayLink) {
        defer { pre = l.timestamp }
        guard pre > 0, var s = svet else { return }
        ostatak += min(0.05, l.timestamp - pre); let bilo = s.uKutiji
        while ostatak >= PutSvet.korak, !s.gotovo { s.pomeri(); ostatak -= PutSvet.korak }
        if s.uKutiji > bilo { UIImpactFeedbackGenerator(style: .light).impactOccurred(); Zvuk.pusti(.slovoDa, jacina: 0.2) }
        svet = s; if s.gotovo { gotovo = true; stani() }
    }
}

struct PutView: View {
    let nivo: Int
    let tok: MozgalicaTok
    @State private var igra: PutIgra
    @State private var crta = false
    @State private var malo: Int?
    init(nivo: Int, tok: MozgalicaTok) { self.nivo = nivo; self.tok = tok; _igra = State(initialValue: PutIgra(nivo: Mozgalica.nivoi.put[nivo])) }

    var body: some View {
        let n = igra.nivo
        VStack(spacing: 12) {
            GeometryReader { g in
                let k = min(g.size.width / 100, g.size.height / 130)
                TimelineView(.animation(minimumInterval: 1 / 30, paused: n.vetrovi.isEmpty)) { t in
                    Canvas { c, _ in c.scaleBy(x: k, y: k); crtaj(c, t.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1000)) }
                }
                .frame(width: 100 * k, height: 130 * k).clipShape(RoundedRectangle(cornerRadius: k == g.size.width / 100 ? 0 : 14))
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0).onChanged { v in
                    guard igra.svet == nil else { return }
                    let p = Tacka(min(100, max(0, v.location.x / k)), min(129, max(13, v.location.y / k)))
                    if crta { igra.nastavi(p) } else { crta = true; malo = nil; igra.pocni(p) }
                }.onEnded { _ in crta = false; igra.zavrsi() })
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .accessibilityElement().accessibilityLabel("Tabla za crtanje. U kutiju treba da upadne \(n.treba) od \(n.broj) knjiga.")
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 7) {
                    if let malo { Text("U kutiji \(malo), treba bar \(n.treba).").font(.tekst(17, .bold)) } else { Text("Bar \(n.treba) od \(n.broj) u kutiju").font(.tekst(17, .bold)) }
                    // Mastilo koje je ostalo.
                    GeometryReader { p in RoundedRectangle(cornerRadius: 5).fill(.white.opacity(0.18)).overlay(alignment: .leading) { RoundedRectangle(cornerRadius: 5).fill(Color(hex: 0xF9D8B0)).frame(width: p.size.width * igra.ostalo / n.mastilo) } }.frame(height: 10).accessibilityElement().accessibilityLabel("Mastila ostalo \(Int(igra.ostalo / n.mastilo * 100)) odsto")
                }
                Button { if igra.svet == nil { igra.pusti() } else { igra.nazad() } } label: {
                    Image(systemName: igra.svet == nil ? "play.fill" : "stop.fill").font(.system(size: 24, weight: .bold)).foregroundStyle(Color.tinta).frame(width: 64, height: 64).background(Color.zuta, in: Circle())
                }
                .buttonStyle(BezPrigusenja()).disabled(igra.linije.isEmpty).opacity(igra.linije.isEmpty ? 0.4 : 1).accessibilityLabel(igra.svet == nil ? "Pusti knjige" : "Zaustavi")
            }
            .padding(.horizontal, 18).padding(.bottom, 12)
        }
        .onChange(of: tok.vrati) { _, _ in igra.nazad(); _ = igra.linije.popLast(); malo = nil }
        .onChange(of: tok.pomoc) { _, _ in igra.nazad(); igra.linije = [n.resenje]; malo = nil }
        .onChange(of: igra.gotovo) { _, g in
            guard g, let u = igra.svet?.uKutiji else { return }
            if u >= n.treba { tok.potezi = u; tok.gotovo(u >= n.najvise ? 3 : u * 2 >= n.treba + n.najvise ? 2 : 1) } else { malo = u; Zvuk.pusti(.netacno, jacina: 0.3); igra.nazad() }
        }
        .onDisappear { igra.stani() }
        #if DEBUG
        .task { if ProcessInfo.processInfo.arguments.contains("-linija") { igra.linije = [n.resenje]; igra.pusti() } }
        #endif
    }

    private func crtaj(_ g: GraphicsContext, _ t: Double) {
        let c = Crtac(g: g), n = igra.nivo, q = n.kutija, w = n.sirinaKutije / 2, h = PutSvet.visinaKutije
        c.kv(0, 0, 100, 130, 0, 0xF9D8B0); for r in 1..<13 { c.kv(0, Double(r) * 10, 100, 0.35, 0, 0xE6BC87) }; for r in 1..<10 { c.kv(Double(r) * 10, 0, 0.35, 130, 0, 0xEFCB9C) }
        for v in n.vetrovi {
            c.kv(v.x, v.y, v.w, v.h, 2, 0x8FCBFF, 0.35)
            for i in 0..<6 { let f = (t * 0.7 + Double(i) * 0.17).truncatingRemainder(dividingBy: 1), a = v.snaga > 0 ? v.x + f * (v.w - 8) : v.x + v.w - 8 - f * (v.w - 8); c.kv(a, v.y + 2 + Double(i) * (v.h - 4) / 5.2, 8, 0.9, 0.45, 0xFFFFFF, sin(f * .pi)) }
        }
        // Levak iz kog padaju knjige.
        c.obl([(n.izvor - 9, 0), (n.izvor + 9, 0), (n.izvor + 4.4, 9), (n.izvor - 4.4, 9)], 0x7A4B26); c.kv(n.izvor - 5.4, 8, 10.8, 2.6, 1, 0x5B3420)
        for b in n.grede {
            var p = Path(); p.move(to: .init(x: b.a.x, y: b.a.y)); p.addLine(to: .init(x: b.b.x, y: b.b.y))
            g.stroke(p, with: .color(Color(hex: b.opruga ? 0xE86FA4 : 0x7A4B26)), style: .init(lineWidth: 2.6, lineCap: .round)); if b.opruga { g.stroke(p, with: .color(.white), style: .init(lineWidth: 0.9, lineCap: .round, dash: [0.1, 2.6])) }
        }
        for l in igra.linije where l.count > 1 { var p = Path(); p.addLines(l.map { CGPoint(x: $0.x, y: $0.y) }); g.stroke(p, with: .color(Color(hex: 0x2D3F8F)), style: .init(lineWidth: 1.8, lineCap: .round, lineJoin: .round)) }
        for (i, b) in (igra.svet?.tela ?? []).enumerated() { var z = g; z.translateBy(x: b.p.x, y: b.p.y); z.rotate(by: .radians(b.ugao)); let k = Crtac(g: z); k.kv(-2.7, -2.1, 5.4, 4.2, 0.6, bojeKnjiga[i % 9]); k.kv(-1.7, -2.1, 0.6, 4.2, 0, 0xFFFFFF, 0.7) }
        c.kv(q.x - w - 1.2, q.y - h, 2, h + 1.6, 0.6, 0x7A4B26); c.kv(q.x + w - 0.8, q.y - h, 2, h + 1.6, 0.6, 0x7A4B26); c.kv(q.x - w - 1.2, q.y - 0.4, 2 * w + 2.4, 2.4, 0.6, 0x7A4B26)
        c.kv(q.x - 6, q.y - 9.5, 12, 7.5, 1.4, 0x14152B, 0.8); g.draw(Text("\(igra.svet?.uKutiji ?? 0)").font(.system(size: 6.4, weight: .heavy)).foregroundStyle(.white), at: .init(x: q.x, y: q.y - 5.7))
    }
}
