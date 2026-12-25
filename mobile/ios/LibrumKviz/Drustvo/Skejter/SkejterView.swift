import SwiftUI

/// Vrti svet u koraku ekrana i drži čestice; crtanje je u `SkejterCrtez`.
@MainActor @Observable
final class SkejterIgra: NSObject {
    struct Iskra { var x: Double, y: Double, vx: Double, vy: Double, t: Double, traje: Double, r: Double, boja: UInt32, teza: Double }
    private(set) var svet: SkejterSvet
    @ObservationIgnored private(set) var iskre: [Iskra] = []
    @ObservationIgnored private(set) var trag: [(Double, Double)] = []
    private(set) var natpis: (String, Double)?
    @ObservationIgnored private(set) var tresak = 0.0
    /// Gde je prst, u meri sveta. Smer se računa u svakom koraku, pa skejter staje iznad prsta i kad prst miruje.
    @ObservationIgnored var prst: Double?
    @ObservationIgnored private var sat: CADisplayLink?
    @ObservationIgnored private var pre: CFTimeInterval = 0
    private(set) var krenuo = false
    /// Izdvojeno iz sveta da se ceo ekran ne crta ponovo u svakom kadru.
    private(set) var pao = false
    var pauza = false
    /// Polica dosadašnjeg rekorda; crta se kao linija u tornju.
    @ObservationIgnored var rekordPolica = 0
    @ObservationIgnored private let lak = UIImpactFeedbackGenerator(style: .soft)
    @ObservationIgnored private let jak = UIImpactFeedbackGenerator(style: .rigid)
    @ObservationIgnored private var predeo = -1
    /// U trci pad vraća na police, a sama igra vraća kraj.
    @ObservationIgnored var trka = false
    @ObservationIgnored private var sam = false

    init(seme: UInt32, ekran: Double) {
        svet = SkejterSvet(seme: seme, ekran: ekran)
        super.init()
        #if DEBUG
        let n = UserDefaults.standard.integer(forKey: "polica")
        if n > 0 { sam = true; krenuo = true; for k in 0..<60_000 where svet.najvisi < n { if svet.pao { svet.ustani() }; svet.korak(1 / 120, smer: svet.sam()); obradi(1 / 120, tiho: true); if k % 4 == 0 { zapamtiTrag() } } }
        #endif
    }

    func pusti() {
        guard sat == nil else { return }
        let s = CADisplayLink(target: self, selector: #selector(kadar)); s.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120); s.add(to: .main, forMode: .common); sat = s; pre = 0
    }
    func stani() { sat?.invalidate(); sat = nil }
    func kreni() { krenuo = true }
    func drugiSkok() { svet.drugiSkok() }

    @objc private func kadar(_ l: CADisplayLink) {
        defer { pre = l.timestamp }
        // Posle povratka u aplikaciju prvi razmak je ogroman i ne sme da se odigra.
        guard pre > 0, krenuo, !pauza else { return }
        var dt = min(0.05, l.timestamp - pre)
        while dt > 0 {
            let k = min(dt, 1.0 / 120)
            svet.korak(k, smer: sam ? svet.sam() : prst.map { svet.ka($0) } ?? 0)
            obradi(k, tiho: false); dt -= k
        }
        zapamtiTrag()
        let z = min(4, svet.najvisi / 50)
        if z != predeo { predeo = z; Muzika.pusti(Muzika.skejter[z]) }
        if svet.pao { pao = !trka && !sam ; if trka { svet.ustani() } else if !sam { stani() } else { svet.ustani() } }
    }

    private func zapamtiTrag() { trag.append((svet.x, svet.visina + 16)); if trag.count > 16 { trag.removeFirst() } }

    private func prsni(_ n: Int, _ boje: [UInt32], brzina: Double, dy: Double = 0, r: Double = 4, teza: Double = 500) {
        for _ in 0..<n {
            let a = Double.random(in: 0...(2 * .pi)), b = Double.random(in: 0.3...1) * brzina
            iskre.append(Iskra(x: svet.x, y: svet.visina + dy, vx: cos(a) * b, vy: sin(a) * b, t: 0, traje: .random(in: 0.35...0.8), r: .random(in: 0.5...1) * r, boja: boje.randomElement()!, teza: teza))
        }
    }

    private func obradi(_ dt: Double, tiho: Bool) {
        for i in iskre.indices { iskre[i].t += dt; iskre[i].x += iskre[i].vx * dt; iskre[i].y += iskre[i].vy * dt; iskre[i].vy -= iskre[i].teza * dt }
        iskre.removeAll { $0.t > $0.traje }
        tresak = max(0, tresak - dt * 3)
        if let n = natpis { natpis = n.1 > dt ? (n.0, n.1 - dt) : nil }
        if svet.raketa > 0, Int(svet.vreme * 120) % 2 == 0 { prsni(1, [0xF5852A, 0xFFE07A, 0xE2331A], brzina: 70, dy: -14, r: 8, teza: 900) }
        for d in svet.dogadjaji {
            if !tiho { vibriraj(d) }
            switch d {
            case .skok: prsni(4, [0xFFFFFF], brzina: 90, r: 4); if !tiho { Zvuk.pusti(.slovoDa, jacina: 0.1) }
            case .drugi: prsni(16, [0x7A4BD0, 0x2FA7DE, 0xFFFFFF], brzina: 210, dy: -6); if !tiho { Zvuk.pusti(.kartaOdigrana, jacina: 0.22) }
            case .opruga: prsni(10, [0xF4B90A, 0xFFFFFF], brzina: 220); if !tiho { Zvuk.pusti(.kombo, jacina: 0.3) }
            case .sina: prsni(18, [0xFFE07A, 0xF5852A, 0xFFFFFF], brzina: 320, r: 3); natpis = ("Šina!", 0.8); if !tiho { Zvuk.pusti(.kartaOdigrana, jacina: 0.3) }
            case .uzeo(let p):
                prsni(12, [0xF4B90A, 0xE86FA4, 0x2FA7DE], brzina: 200, dy: 30)
                if let t = Self.naziv(p) { natpis = (t, 1) }
                if !tiho { Zvuk.pusti(.kartaDobijena, jacina: 0.3) }
            case .kombo(let n): prsni(14, [0xE2573A, 0xF4B90A, 0x7A4BD0, 0x2FA7DE], brzina: 260, dy: 20); natpis = ("Kombo ×\(n)", 0.9); if !tiho, n % 3 == 0 { Zvuk.pusti(.kombo, jacina: 0.3) }
            case .rec: prsni(50, [0xE2573A, 0xF4B90A, 0x7A4BD0, 0x2FA7DE, 0xFFFFFF], brzina: 420, dy: 30, r: 6); natpis = ("LIBRUM! +500", 1.6); tresak = 1; if !tiho { Zvuk.pusti(.pobeda, jacina: 0.4) }
            case .pukla: prsni(10, [0x8A5A3B, 0xB9773F], brzina: 160, r: 6); if !tiho { Zvuk.pusti(.netacno, jacina: 0.15) }
            case .moljac: prsni(16, [0xC9B6E8, 0xFFFFFF, 0x7A4BD0], brzina: 240); natpis = ("Moljac! +100", 0.9); if !tiho { Zvuk.pusti(.osvojeno, jacina: 0.3) }
            case .udarac: prsni(10, [0xE2331A, 0xFFFFFF], brzina: 220, dy: 30); natpis = ("Jao!", 0.7); tresak = 1; if !tiho { Zvuk.pusti(.netacno, jacina: 0.35) }
            case .spasen: prsni(24, [0x3B62D6, 0xFFFFFF], brzina: 300, dy: 20); natpis = ("Štit te čuva", 1); if !tiho { Zvuk.pusti(.osvojeno, jacina: 0.3) }
            case .visina(let n): natpis = ("\(n). polica", 1.6); if !tiho { Zvuk.pusti(.nivoGore, jacina: 0.35) }
            case .zid: prsni(3, [0xFFFFFF], brzina: 100, dy: 30, r: 3)
            }
        }
    }
    private func vibriraj(_ d: SkejterSvet.Dogadjaj) {
        switch d {
        case .skok, .zid: lak.impactOccurred(intensity: 0.35)
        case .drugi, .opruga, .sina, .uzeo, .pukla: lak.impactOccurred(intensity: 0.9)
        case .kombo, .moljac, .spasen, .udarac: jak.impactOccurred()
        case .rec, .visina: UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
    }
    private static func naziv(_ p: SkejterSvet.Predmet) -> String? {
        switch p { case .raketa: "Raketa!"; case .sat: "Vreme staje"; case .magnet: "Magnet"; case .stit: "Štit"; case .duplo: "Duplo!"; case .slovo: nil }
    }
}

/// Tabla sa prstom: skejter ide ka prstu.
struct SkejterPolje: View {
    @State private var trznuo = false
    let igra: SkejterIgra
    let avatar: UIImage?
    var ostali: [(ime: String, avatar: String?, visina: Int)] = []

    var body: some View {
        GeometryReader { g in
            let k = g.size.width / SkejterSvet.sirina
            Canvas { c, v in SkejterCrtez(svet: igra.svet, igra: igra, glava: avatar.map { Image(uiImage: $0) }).crtaj(&c, v) }
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0).onChanged { d in
                    if !igra.krenuo { igra.kreni() }
                    igra.prst = d.location.x / k
                    // Trzaj naviše je drugi skok; prst mora da se smiri pre sledećeg.
                    if d.velocity.height < -750, !trznuo { trznuo = true; igra.drugiSkok() } else if d.velocity.height > -150 { trznuo = false }
                }.onEnded { _ in igra.prst = nil; trznuo = false })
                .overlay(alignment: .topLeading) {
                    TrkaLica(ostali: ostali, moja: igra.svet.najvisi, y: { g.size.height - (SkejterSvet.y($0) - igra.svet.dno) * k }, dno: g.size.height, sirina: g.size.width)
                }
        }
        .ignoresSafeArea()
        .accessibilityElement().accessibilityLabel("Toranj, \(igra.svet.najvisi). polica, \(igra.svet.poeni) \(Jezik.poena(igra.svet.poeni))").accessibilityAddTraits(.allowsDirectInteraction)
    }
}

/// Slova, poeni i kombo iznad igre.
struct SkejterVrh: View {
    let igra: SkejterIgra
    var body: some View {
        let s = igra.svet
        VStack(spacing: 10) {
            HStack(alignment: .top) {
                Color.clear.frame(width: 44, height: 44)
                Spacer()
                HStack(spacing: 4) {
                    ForEach(0..<6, id: \.self) { i in
                        Text(String(SkejterSvet.rec[i])).font(.naslov(15)).foregroundStyle(i < s.slova ? Color.tinta : .white).frame(width: 25, height: 29)
                            .background(i < s.slova ? Color.zuta : .black.opacity(0.32), in: RoundedRectangle(cornerRadius: 7)).scaleEffect(i == s.slova - 1 ? 1.12 : 1)
                    }
                }
                .padding(.top, 7).accessibilityElement(children: .ignore).accessibilityLabel("Slova: \(s.slova) od 6")
                Spacer()
                Text("\(s.poeni)").font(.naslov(26)).monospacedDigit().foregroundStyle(.white).padding(.horizontal, 10).frame(height: 40).background(.black.opacity(0.32), in: RoundedRectangle(cornerRadius: 11))
            }
            .padding(.horizontal, 12)
            if let n = igra.natpis {
                Text(n.0).font(.naslov(42)).tracking(-1.6).foregroundStyle(.white).shadow(color: .black.opacity(0.35), radius: 0, y: 3).id(n.0).transition(.scale(scale: 0.4).combined(with: .opacity)).padding(.top, 14)
            }
        }
        .animation(.spring(duration: 0.3, bounce: 0.5), value: igra.natpis?.0).allowsHitTesting(false)
    }
}

/// Igra za jednog: penji se dok te ekran ne stigne, pa još jednom.
struct SkejterView: View {
    @Environment(\.dismiss) private var zatvori
    @AppStorage("skejter.rekord") private var rekord = 0
    @AppStorage("skejter.polica") private var rekordPolica = 0
    @Environment(\.scenePhase) private var faza
    @State private var igra = SkejterIgra(seme: .random(in: 0...UInt32.max), ekran: 870)
    @State private var noviRekord = false

    var body: some View {
        ZStack(alignment: .top) {
            SkejterPolje(igra: igra, avatar: AvatarSlika.slika(Sesija.trenutna?.avatar) ?? AvatarSlika.slika(AvatarSlika.bota("Zig")))
            SkejterVrh(igra: igra)
            if !igra.krenuo { uvod }
            if igra.pauza { pauza }
            if igra.pao { kraj }
        }
        .overlay(alignment: .topLeading) { KrugDugme(ikonica: "xmark", opis: "Izađi") { zatvori() }.background(.white, in: Circle()).environment(\.colorScheme, .light).padding(.leading, 10) }
        .background(Color(hex: 0xFCE3B6)).toolbar(.hidden, for: .navigationBar).toolbar(.hidden, for: .tabBar).statusBarHidden().bezSvajpaNazad()
        .onAppear { igra.rekordPolica = rekordPolica; igra.pusti() }.onDisappear { igra.stani(); Muzika.stani() }
        .onChange(of: faza) { _, f in if f != .active, igra.krenuo, !igra.pao { igra.pauza = true; igra.prst = nil } }
        .onChange(of: igra.pauza) { _, p in Muzika.pauza(p) }
        .onChange(of: igra.pao) { _, p in if p { Task { await Sesija.trenutna?.upisiRezultat(igra: "skejter", poeni: igra.svet.poeni, tacnih: 0, netacnih: 0, prosekMs: nil) }; rekordPolica = max(rekordPolica, igra.svet.najvisi); noviRekord = igra.svet.poeni > rekord; rekord = max(rekord, igra.svet.poeni); Zvuk.pusti(noviRekord ? .pobeda : .kraj, jacina: 0.45) } }
    }

    private var uvod: some View {
        VStack(spacing: 8) {
            Text("Do krova!").font(.naslov(58)).tracking(-2.4)
            Text("Vodi ga prstom levo i desno, zalet diže više. Trzaj naviše je drugi skok.").font(.tekst(18, .semibold)).multilineTextAlignment(.center)
            if rekord > 0 { Text("Rekord \(rekord)").font(.tekst(17, .bold)).padding(.top, 4) }
        }
        .foregroundStyle(Color.tinta).padding(22).frame(maxWidth: .infinity).background(Color.zuta, in: RoundedRectangle(cornerRadius: 24)).padding(.horizontal, 20).padding(.top, 130).allowsHitTesting(false)
    }

    private var pauza: some View {
        VStack(spacing: 14) {
            Text("Pauza").font(.naslov(48)).tracking(-1.9)
            Button("Nastavi") { igra.pauza = false }.buttonStyle(.primarno)
        }
        .foregroundStyle(Color.tinta).padding(22).background(Color.zuta, in: RoundedRectangle(cornerRadius: 24)).padding(.horizontal, 20).environment(\.colorScheme, .light).frame(maxHeight: .infinity)
    }

    private var kraj: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(noviRekord ? "Novi rekord!" : "Kraj vožnje").font(.naslov(40)).tracking(-1.5)
            HStack(alignment: .firstTextBaseline) { Text("\(igra.svet.poeni)").font(.naslov(64)).monospacedDigit(); Spacer(); Text("\(igra.svet.najvisi). polica").font(.tekst(19, .bold)) }
            if !noviRekord { Text("Rekord \(rekord)").font(.tekst(17, .semibold)) }
            Button("Još jednom") { noviRekord = false; igra.stani(); igra = SkejterIgra(seme: .random(in: 0...UInt32.max), ekran: 870); igra.rekordPolica = rekordPolica; igra.kreni(); igra.pusti() }.buttonStyle(.primarno)
        }
        .foregroundStyle(Color.tinta).padding(22).background(Color.zuta.clipShape(UnevenRoundedRectangle(topLeadingRadius: 26, topTrailingRadius: 26)).ignoresSafeArea(edges: .bottom))
        .environment(\.colorScheme, .light).frame(maxHeight: .infinity, alignment: .bottom).transition(.move(edge: .bottom))
    }
}

/// Trka protiv društva: isti toranj, 90 sekundi, pad košta visinu.
struct SkejterTrkaView: View {
    let soba: SobaDrustva<SkejterTrka>
    @State private var igra: SkejterIgra?
    private var j: SkejterTrka.Javno { soba.javno! }

    var body: some View {
        TrkaOkvir(soba: soba, moja: igra?.svet.najvisi ?? 0, krenuo: igra?.krenuo ?? false, jedinica: "polica") {
            if let igra {
                SkejterPolje(igra: igra, avatar: AvatarSlika.slika(soba.avatar(soba.mojeMesto)) ?? AvatarSlika.slika(AvatarSlika.bota("Zig")),
                             ostali: soba.svaMesta.filter { $0 != soba.mojeMesto }.map { (soba.ime($0), soba.avatar($0), j.visine[$0] ?? 0) })
                SkejterVrh(igra: igra)
            }
        }
        .background(Color(hex: 0xFCE3B6))
        .task(id: j.seme) {
            igra?.stani()
            let i = SkejterIgra(seme: j.seme, ekran: 870); i.trka = true; igra = i
            try? await Task.sleep(for: .seconds(max(0, j.pocetak.timeIntervalSinceNow)))
            guard !Task.isCancelled else { return }
            i.kreni(); i.pusti()
            while !Task.isCancelled, !j.gotovo {
                try? await Task.sleep(for: .seconds(1.2))
                soba.posalji(PotezDrustva(niz: [i.svet.najvisi, i.svet.poeni]), faza: j.faza)
            }
            i.stani()
        }
        .onDisappear { igra?.stani() }
    }
}
