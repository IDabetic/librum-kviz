import SwiftUI

@MainActor @Observable
final class NeboderIgra: NSObject {
    private(set) var svet: NeboderSvet
    @ObservationIgnored private(set) var iskre: [SkejterIgra.Iskra] = []
    @ObservationIgnored private(set) var tresak = 0.0
    @ObservationIgnored private(set) var sleganje = 0.0
    /// 0 dok se zida, 1 kad kamera pokaže celu zgradu.
    @ObservationIgnored private(set) var odmak = 0.0
    private(set) var natpis: (String, Double)?
    private(set) var pao = false
    private(set) var krenuo = false
    var pauza = false
    @ObservationIgnored private var sat: CADisplayLink?
    @ObservationIgnored private var pre: CFTimeInterval = 0
    @ObservationIgnored private let lak = UIImpactFeedbackGenerator(style: .medium)
    @ObservationIgnored private let jak = UIImpactFeedbackGenerator(style: .heavy)

    init(seme: UInt32, trka: Bool = false) {
        svet = NeboderSvet(seme: seme, trka: trka)
        super.init()
        #if DEBUG
        // `-sprat 25` sazida zgradu do tog sprata, `-srusi` posle toga promašuje do kraja.
        let n = UserDefaults.standard.integer(forKey: "sprat")
        if n > 0 {
            krenuo = true
            for _ in 0..<200_000 where svet.spratovi.count < n && !svet.pao { if svet.sadJeTrenutak(svet.spratovi.count % 4 == 3 ? 16 : 6) { svet.pusti() }; svet.korak(1 / 120); obradi(1 / 120, tiho: true) }
            if ProcessInfo.processInfo.arguments.contains("-srusi") { for _ in 0..<6000 where !svet.pao { if abs(svet.kranX - svet.kameraX) > 110 { svet.pusti() }; svet.korak(1 / 120) } }
        }
        #endif
    }

    func pokreni() {
        guard sat == nil else { return }
        let s = CADisplayLink(target: self, selector: #selector(kadar)); s.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120); s.add(to: .main, forMode: .common); sat = s; pre = 0
    }
    func stani() { sat?.invalidate(); sat = nil }
    func kreni() { krenuo = true }
    func dodir() { if krenuo { svet.pusti(); zvuciPustanja() } else { krenuo = true } }
    private func zvuciPustanja() { if svet.padaY != nil { lak.impactOccurred(intensity: 0.4) } }

    @objc private func kadar(_ l: CADisplayLink) {
        defer { pre = l.timestamp }
        guard pre > 0, !pauza else { return }
        var dt = min(0.05, l.timestamp - pre)
        while dt > 0 { let k = min(dt, 1.0 / 120); svet.korak(k); obradi(k, tiho: false); dt -= k }
        if svet.pao { pao = true }
        if pao { odmak = min(1, odmak + (l.timestamp - pre) * 0.9) }
    }

    private func prsni(_ n: Int, _ boje: [UInt32], brzina: Double, r: Double) {
        guard let g = svet.spratovi.last else { return }
        for _ in 0..<n {
            let strana = Bool.random() ? 1.0 : -1
            iskre.append(.init(x: g.x + svet.pomeraj(svet.spratovi.count - 1) + strana * .random(in: 20...(g.sirina / 2)), y: svet.vrh - NeboderSvet.h, vx: strana * .random(in: 0.2...1) * brzina, vy: .random(in: 0.1...1) * brzina, t: 0, traje: .random(in: 0.4...0.9), r: .random(in: 0.5...1) * r, boja: boje.randomElement()!, teza: 420))
        }
    }

    private func obradi(_ dt: Double, tiho: Bool) {
        for i in iskre.indices { iskre[i].t += dt; iskre[i].x += iskre[i].vx * dt; iskre[i].y += iskre[i].vy * dt; iskre[i].vy -= iskre[i].teza * dt }
        iskre.removeAll { $0.t > $0.traje }
        tresak = max(0, tresak - dt * 3); sleganje = max(0, sleganje - dt * 4)
        if let n = natpis { natpis = n.1 > dt ? (n.0, n.1 - dt) : nil }
        for d in svet.dogadjaji {
            switch d {
            case .pusten: break
            case .sleteo: sleganje = 1; prsni(8, [0xFFFFFF, 0xE2CDAE], brzina: 130, r: 7); if !tiho { Zvuk.pusti(.vojskaStavi, jacina: 0.4); lak.impactOccurred() }
            case .savrsen(let n):
                sleganje = 1; prsni(26, [0xF4B90A, 0xE86FA4, 0x2FA7DE, 0xFFFFFF], brzina: 280, r: 6); natpis = (n > 1 ? "Savršeno ×\(n)" : "Savršeno!", 1)
                if !tiho { Zvuk.pusti(n % 3 == 0 ? .kombo : .tacno, jacina: 0.35); jak.impactOccurred() }
            case .promasaj: tresak = 1; natpis = ("Promašaj", 0.9); if !tiho { Zvuk.pusti(.netacno, jacina: 0.4); UINotificationFeedbackGenerator().notificationOccurred(.error) }
            case .vetar: natpis = ("Pazi, vetar", 1.3); if !tiho { Zvuk.pusti(.povlacenje, jacina: 0.25) }
            case .visina(let n): natpis = ("\(n). sprat!", 1.5); if !tiho { Zvuk.pusti(.nivoGore, jacina: 0.4) }
            }
        }
    }
}

struct NeboderPolje: View {
    let igra: NeboderIgra
    var ostali: [(ime: String, avatar: String?, visina: Int)] = []
    @State private var pritisnut = false

    var body: some View {
        GeometryReader { g in
            let k = g.size.width / 400
            Canvas { c, v in NeboderCrtez(svet: igra.svet, igra: igra).crtaj(&c, v) }
                .contentShape(Rectangle())
                // Pušta se na sam dodir, ne na podizanje prsta.
                .gesture(DragGesture(minimumDistance: 0).onChanged { _ in if !pritisnut { pritisnut = true; igra.dodir() } }.onEnded { _ in pritisnut = false })
                .overlay(alignment: .topLeading) {
                    TrkaLica(ostali: ostali, moja: igra.svet.spratovi.count, y: { g.size.height - (NeboderSvet.tlo + Double($0) * NeboderSvet.h - igra.svet.kamera) * k }, dno: g.size.height, sirina: g.size.width)
                }
        }
        .ignoresSafeArea()
        .accessibilityElement().accessibilityLabel("Zgrada, \(igra.svet.spratovi.count) spratova").accessibilityAddTraits(.isButton).accessibilityAction { igra.dodir() }
    }
}

struct NeboderVrh: View {
    let igra: NeboderIgra
    var body: some View {
        let s = igra.svet
        VStack(spacing: 10) {
            HStack {
                Color.clear.frame(width: 44, height: 44)
                Spacer()
                if !s.trka {
                    HStack(spacing: 5) { ForEach(0..<3, id: \.self) { i in Image(systemName: "house.fill").font(.system(size: 19, weight: .black)).foregroundStyle(i < s.zivota ? Color.zuta : .white.opacity(0.35)) } }
                        .padding(.horizontal, 10).frame(height: 40).background(.black.opacity(0.32), in: RoundedRectangle(cornerRadius: 11)).accessibilityElement(children: .ignore).accessibilityLabel("Ostalo promašaja: \(s.zivota)")
                }
                Spacer()
                Text("\(s.poeni)").font(.naslov(26)).monospacedDigit().foregroundStyle(.white).padding(.horizontal, 10).frame(height: 40).background(.black.opacity(0.32), in: RoundedRectangle(cornerRadius: 11))
            }
            .padding(.horizontal, 12)
            if let n = igra.natpis {
                Text(n.0).font(.naslov(40)).tracking(-1.5).foregroundStyle(.white).shadow(color: .black.opacity(0.45), radius: 0, y: 3).id(n.0).transition(.scale(scale: 0.4).combined(with: .opacity)).padding(.top, s.trka ? 46 : 0)
            }
        }
        .animation(.spring(duration: 0.3, bounce: 0.5), value: igra.natpis?.0).allowsHitTesting(false)
    }
}

struct NeboderView: View {
    @Environment(\.dismiss) private var zatvori
    @Environment(\.scenePhase) private var faza
    @AppStorage("neboder.rekord") private var rekord = 0
    @State private var igra = NeboderIgra(seme: .random(in: 0...UInt32.max))
    @State private var noviRekord = false

    var body: some View {
        ZStack(alignment: .top) {
            NeboderPolje(igra: igra).allowsHitTesting(!igra.pao && !igra.pauza)
            if !igra.pao { NeboderVrh(igra: igra) }
            if !igra.krenuo {
                VStack(spacing: 8) {
                    Text("Neboder").font(.naslov(58)).tracking(-2.4)
                    Text("Dodirni da pustiš sprat. Pravo na sredinu smiruje zgradu.").font(.tekst(18, .semibold)).multilineTextAlignment(.center)
                    if rekord > 0 { Text("Rekord \(rekord)").font(.tekst(17, .bold)) }
                }
                .foregroundStyle(Color.tinta).padding(22).frame(maxWidth: .infinity).background(Color.zuta, in: RoundedRectangle(cornerRadius: 24)).padding(.horizontal, 20).padding(.top, 330).allowsHitTesting(false)
            }
            if igra.pauza {
                VStack(spacing: 14) { Text("Pauza").font(.naslov(48)).tracking(-1.9); Button("Nastavi") { igra.pauza = false }.buttonStyle(.primarno) }
                    .foregroundStyle(Color.tinta).padding(22).background(Color.zuta, in: RoundedRectangle(cornerRadius: 24)).padding(.horizontal, 20).environment(\.colorScheme, .light).frame(maxHeight: .infinity)
            }
            if igra.pao { kraj }
        }
        .overlay(alignment: .topLeading) { KrugDugme(ikonica: "xmark", opis: "Izađi") { zatvori() }.background(.white, in: Circle()).environment(\.colorScheme, .light).padding(.leading, 10) }
        .background(Color(hex: 0xBDE8F7)).toolbar(.hidden, for: .navigationBar).toolbar(.hidden, for: .tabBar).statusBarHidden().bezSvajpaNazad()
        .onAppear { igra.pokreni(); Muzika.pusti("neboder", jacina: 0.3) }.onDisappear { igra.stani(); Muzika.stani() }
        .onChange(of: faza) { _, f in if f != .active, igra.krenuo, !igra.pao { igra.pauza = true } }
        .onChange(of: igra.pauza) { _, p in Muzika.pauza(p) }
        .onChange(of: igra.pao, initial: true) { _, p in if p { Task { await Sesija.trenutna?.upisiRezultat(igra: "neboder", poeni: igra.svet.poeni, tacnih: 0, netacnih: 0, prosekMs: nil) }; noviRekord = igra.svet.poeni > rekord; rekord = max(rekord, igra.svet.poeni); Zvuk.pusti(noviRekord ? .pobeda : .kraj, jacina: 0.45) } }
    }

    private var kraj: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) { Text(noviRekord ? "Novi rekord!" : "\(igra.svet.spratovi.count). sprat").font(.naslov(38)).tracking(-1.5).lineLimit(1).minimumScaleFactor(0.7); Spacer(); Text("\(igra.svet.poeni)").font(.naslov(38)).monospacedDigit() }
            if !noviRekord { Text("Rekord \(rekord)").font(.tekst(17, .semibold)) }
            Button("Još jednom") { noviRekord = false; igra.stani(); igra = NeboderIgra(seme: .random(in: 0...UInt32.max)); igra.kreni(); igra.pokreni() }.buttonStyle(.primarno)
        }
        .foregroundStyle(Color.tinta).padding(22).background(Color.zuta.clipShape(UnevenRoundedRectangle(topLeadingRadius: 26, topTrailingRadius: 26)).ignoresSafeArea(edges: .bottom))
        .environment(\.colorScheme, .light).frame(maxHeight: .infinity, alignment: .bottom)
    }
}

struct NeboderTrkaView: View {
    let soba: SobaDrustva<NeboderTrka>
    @State private var igra: NeboderIgra?
    private var j: NeboderTrka.Javno { soba.javno! }

    var body: some View {
        TrkaOkvir(soba: soba, moja: igra?.svet.spratovi.count ?? 0, krenuo: igra?.krenuo ?? false, jedinica: "sprat") {
            if let igra {
                NeboderPolje(igra: igra, ostali: soba.svaMesta.filter { $0 != soba.mojeMesto }.map { (soba.ime($0), soba.avatar($0), j.visine[$0] ?? 0) }).allowsHitTesting(igra.krenuo)
                NeboderVrh(igra: igra)
            }
        }
        .background(Color(hex: 0xBDE8F7))
        .task(id: j.seme) {
            igra?.stani()
            let i = NeboderIgra(seme: j.seme, trka: true); igra = i; i.pokreni()
            try? await Task.sleep(for: .seconds(max(0, j.pocetak.timeIntervalSinceNow)))
            guard !Task.isCancelled else { return }
            i.kreni()
            while !Task.isCancelled, !j.gotovo {
                try? await Task.sleep(for: .seconds(1.2))
                soba.posalji(PotezDrustva(niz: [i.svet.spratovi.count, i.svet.poeni]), faza: j.faza)
            }
            i.stani()
        }
        .onDisappear { igra?.stani() }
    }
}
