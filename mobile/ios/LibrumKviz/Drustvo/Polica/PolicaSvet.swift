import Foundation

/// Složi policu: knjige i kutije padaju na policu 9×16, pun red se sprema i nestaje.
struct PolicaSvet {
    enum Mod: String, CaseIterable { case klasika, moci, trka, poplava, mirno, duel }
    enum Moc: String, CaseIterable { case potres, sat, metla, stap }
    enum Dogadjaj { case okret, tresak(Int), redovi([Int], Int), moc(Int), dobijena(Moc), nivo(Int), poplava, kraj }
    struct Oblik: Equatable { var polja: [[Int]]; let boja: Int; var posebno: Int?; var vrsta = 0 }

    static let w = 9, h = 16
    /// Vrednost polja: 0 prazno, boja 1…9, a stotine su posebno: 1 bomba, 2 munja, 3 zlato. 9 je prašina.
    static let oblici: [[[Int]]] = [
        [[0, 0], [1, 0], [2, 0], [3, 0]], [[0, 0], [1, 0], [0, 1], [1, 1]], [[1, 0], [0, 1], [1, 1], [2, 1]], [[0, 0], [0, 1], [1, 1], [2, 1]],
        [[2, 0], [0, 1], [1, 1], [2, 1]], [[1, 0], [2, 0], [0, 1], [1, 1]], [[0, 0], [1, 0], [1, 1], [2, 1]], [[0, 0], [1, 0], [2, 0]], [[0, 0], [0, 1], [1, 1]],
    ]

    let mod: Mod
    private(set) var polja = Array(repeating: 0, count: w * h)
    private(set) var pada: Oblik, x = 3, y = 0
    private(set) var dalje: [Oblik] = []
    private(set) var ostavljen: Oblik?
    private(set) var poeni = 0, redova = 0, kombo = 0, vreme = 0.0, sat = 0.0
    private(set) var moci: [Moc: Int] = [:]
    private(set) var gotovo = false, uspeh = false
    private(set) var dogadjaji: [Dogadjaj] = []
    /// Redovi koje duel šalje protivniku.
    private(set) var zaSlanje = 0
    private var menjao = false, doPada = 0.0, stoji = 0.0, pomeranja = 0, doPoplave = 14.0
    private var r: Slucajno, vreca: [Int] = []

    init(mod: Mod, seme: UInt32) {
        self.mod = mod; r = Slucajno(seme: seme)
        pada = Oblik(polja: [], boja: 1, posebno: nil)
        if mod == .moci { moci = Dictionary(uniqueKeysWithValues: Moc.allCases.map { ($0, 1) }) }
        while dalje.count < 4 { dalje.append(izvuci()) }
        novi()
    }

    var nivo: Int { mod == .mirno ? 0 : mod == .trka ? 3 : redova / 8 }
    static let ciljTrke = 30
    private var korakPada: Double { max(0.06, 0.85 * pow(0.86, Double(nivo))) * (sat > 0 ? 3 : 1) }

    private mutating func izvuci() -> Oblik {
        if vreca.isEmpty { vreca = r.promesaj(Array(Self.oblici.indices)) }
        let i = vreca.removeLast(), a = r.sledeci(), b = r.sledeci()
        let p = mod == .moci && a < 0.3 ? 1 + Int(b * 3) : nil
        return Oblik(polja: Self.oblici[i], boja: i < 7 ? i + 1 : i == 7 ? 8 : 4, posebno: p, vrsta: i)
    }
    private mutating func novi() {
        pada = dalje.removeFirst(); dalje.append(izvuci()); postavi()
    }
    private mutating func postavi() {
        x = (Self.w - (pada.polja.map { $0[0] }.max()! + 1)) / 2; y = 0; doPada = 0; stoji = 0; pomeranja = 0
        guard staje(pada.polja, x, y) else {
            // Mirno nema kraja: gornja polovina se sprema.
            if mod == .mirno { for i in 0..<Self.w * 10 { polja[i] = 0 }; dogadjaji.append(.moc(0)) } else { gotovo = true; dogadjaji.append(.kraj) }
            return
        }
    }

    func staje(_ p: [[Int]], _ x: Int, _ y: Int) -> Bool {
        p.allSatisfy { let a = $0[0] + x, b = $0[1] + y; return (0..<Self.w).contains(a) && b < Self.h && (b < 0 || polja[b * Self.w + a] == 0) }
    }
    static func okreni(_ p: [[Int]]) -> [[Int]] { let v = p.map { $0[1] }.max()!; return p.map { [v - $0[1], $0[0]] } }
    /// Dokle bi oblik pao.
    var dno: Int { var b = y; while staje(pada.polja, x, b + 1) { b += 1 }; return b }

    // MARK: Potezi

    @discardableResult mutating func pomeri(_ d: Int) -> Bool {
        guard !gotovo, staje(pada.polja, x + d, y) else { return false }
        x += d; produzi(); return true
    }
    mutating func okreni() {
        guard !gotovo else { return }
        let n = Self.okreni(pada.polja)
        for (dx, dy) in [(0, 0), (-1, 0), (1, 0), (0, -1), (-2, 0), (2, 0)] where staje(n, x + dx, y + dy) { pada.polja = n; x += dx; y += dy; produzi(); dogadjaji.append(.okret); return }
    }
    /// Dok se igrač pomera po dnu, oblik ne prianja, ali ne unedogled.
    private mutating func produzi() { if pomeranja < 14 { stoji = 0; pomeranja += 1 } }
    mutating func spusti() { guard !gotovo, staje(pada.polja, x, y + 1) else { return }; y += 1; poeni += 1; doPada = 0 }
    mutating func baci() { guard !gotovo else { return }; let d = dno; poeni += (d - y) * 2; dogadjaji.append(.tresak(d - y)); y = d; prilepi() }
    mutating func ostavi() {
        guard !gotovo, !menjao else { return }
        menjao = true
        var s = pada; s.polja = Self.oblici[s.vrsta]
        if let o = ostavljen { pada = o; ostavljen = s; postavi() } else { ostavljen = s; novi() }
    }

    mutating func korak(_ dt: Double) {
        guard !gotovo else { return }
        vreme += dt; sat = max(0, sat - dt); doPada += dt
        if mod == .poplava {
            doPoplave -= dt
            if doPoplave <= 0 { doPoplave = max(4.5, 14 - Double(redova) * 0.15); podigni(1); dogadjaji.append(.poplava) }
        }
        if staje(pada.polja, x, y + 1) { if doPada >= korakPada { doPada = 0; y += 1 } }
        else { stoji += dt; if stoji > 0.5 { prilepi() } }
    }
    mutating func ocisti() { dogadjaji = []; zaSlanje = 0 }

    /// Redovi prašine sa jednom rupom guraju policu naviše.
    mutating func podigni(_ n: Int) {
        guard n > 0, !gotovo else { return }
        for _ in 0..<n {
            if polja[..<Self.w].contains(where: { $0 != 0 }) { gotovo = true; dogadjaji.append(.kraj); return }
            let rupa = Int(r.sledeci() * Double(Self.w))
            polja.removeFirst(Self.w); polja += (0..<Self.w).map { $0 == rupa ? 0 : 9 }
        }
        while !staje(pada.polja, x, y), y > -4 { y -= 1 }
    }

    private mutating func prilepi() {
        for (i, p) in pada.polja.enumerated() {
            let b = y + p[1]; guard b >= 0 else { continue }
            polja[b * Self.w + x + p[0]] = pada.boja + (i == 1 ? (pada.posebno ?? 0) * 100 : 0)
        }
        spremi(); menjao = false
        if !gotovo { novi() }
    }

    private mutating func spremi() {
        let puni = (0..<Self.h).filter { b in polja[(b * Self.w)..<((b + 1) * Self.w)].allSatisfy { $0 != 0 } }
        guard !puni.isEmpty else { kombo = 0; return }
        kombo += 1
        let staroNivo = nivo
        // Prvo prorade posebna polja, pa se redovi spuštaju.
        var brisi = Set(puni.flatMap { b in (0..<Self.w).map { b * Self.w + $0 } }), red = Array(brisi), obradjena: Set<Int> = []
        while let p = red.popLast() {
            guard obradjena.insert(p).inserted else { continue }
            let posebno = polja[p] / 100, a = p % Self.w, b = p / Self.w
            var jos: [Int] = []
            if posebno == 1 { for q in max(0, b - 1)...min(Self.h - 1, b + 1) { for z in max(0, a - 1)...min(Self.w - 1, a + 1) { jos.append(q * Self.w + z) } } }
            if posebno == 2 { jos = (0..<Self.h).map { $0 * Self.w + a } }
            if posebno == 3 { poeni += 300 }
            if posebno > 0 { dogadjaji.append(.moc(posebno)) }
            for q in jos where polja[q] != 0 { brisi.insert(q); red.append(q) }
        }
        for p in brisi { polja[p] = 0 }
        var ostaju = (0..<Self.h).filter { !puni.contains($0) }.map { Array(polja[($0 * Self.w)..<(($0 + 1) * Self.w)]) }
        while ostaju.count < Self.h { ostaju.insert(Array(repeating: 0, count: Self.w), at: 0) }
        polja = ostaju.flatMap { $0 }
        redova += puni.count
        poeni += [0, 100, 300, 500, 800][min(4, puni.count)] * (nivo + 1) + (kombo - 1) * 50
        dogadjaji.append(.redovi(puni, kombo))
        zaSlanje += [0, 0, 1, 2, 4][min(4, puni.count)] + (kombo >= 3 ? 1 : 0)
        if nivo > staroNivo { dogadjaji.append(.nivo(nivo + 1)) }
        if mod == .moci, puni.count >= 3 || kombo % 3 == 0 {
            let m = Moc.allCases[Int(r.sledeci() * 4)]
            if moci[m, default: 0] < 3 { moci[m, default: 0] += 1; dogadjaji.append(.dobijena(m)) }
        }
        if mod == .trka, redova >= Self.ciljTrke { gotovo = true; uspeh = true; dogadjaji.append(.kraj) }
    }

    mutating func upotrebi(_ m: Moc) {
        guard !gotovo, (moci[m] ?? 0) > 0 else { return }
        moci[m]! -= 1
        switch m {
        case .potres:
            // Sve pada u rupe ispod sebe.
            for a in 0..<Self.w {
                let k = (0..<Self.h).map { polja[$0 * Self.w + a] }.filter { $0 != 0 }, praznih = Self.h - k.count
                for b in 0..<Self.h { polja[b * Self.w + a] = b < praznih ? 0 : k[b - praznih] }
            }
            spremi()
        case .sat: sat = 12
        case .metla: polja = Array(repeating: 0, count: Self.w * 2) + polja.dropLast(Self.w * 2)
        case .stap: pada = Oblik(polja: Self.oblici[0], boja: 1, posebno: nil)
        }
        // Potres može da zauzme mesto oblika koji pada.
        while !staje(pada.polja, x, y), y > -4 { y -= 1 }
        if !staje(pada.polja, x, y) { postavi() }
        dogadjaji.append(.moc(10))
    }

    /// Najbolje mesto za oblik koji pada: što niže i sa što manje rupa. Za probu, snimke i testove.
    func najbolje() -> (okreta: Int, x: Int) {
        var naj = (Double.infinity, 0, 0), p = pada.polja
        for o in 0..<4 {
            for a in 0..<Self.w where staje(p, a, y) {
                var b = y; while staje(p, a, b + 1) { b += 1 }
                var t = polja; for q in p where b + q[1] >= 0 { t[(b + q[1]) * Self.w + a + q[0]] = 1 }
                var rupa = 0, visine: [Int] = []
                for z in 0..<Self.w { let vrh = (0..<Self.h).first { t[$0 * Self.w + z] != 0 } ?? Self.h; visine.append(Self.h - vrh); rupa += (vrh..<Self.h).filter { t[$0 * Self.w + z] == 0 }.count }
                let puni = (0..<Self.h).filter { q in t[(q * Self.w)..<((q + 1) * Self.w)].allSatisfy { $0 != 0 } }.count
                let c = Double(rupa) * 7.5 + Double(visine.reduce(0, +)) * 0.5 + Double(zip(visine, visine.dropFirst()).map { abs($0 - $1) }.reduce(0, +)) * 1.8 - Double(puni) * 7.6
                if c < naj.0 { naj = (c, o, a) }
            }
            p = Self.okreni(p)
        }
        return (naj.1, naj.2)
    }
    mutating func odigrajSam() {
        let n = najbolje(); for _ in 0..<n.okreta { okreni() }
        while x < n.x, pomeri(1) {}; while x > n.x, pomeri(-1) {}
        baci()
    }
}

/// Duel: svako slaže svoju policu, a dva reda odjednom i više šalju prašinu sledećem protivniku. Ostaje poslednji.
struct PolicaDuel: DrustvenaIgra {
    struct Javno: Codable, Equatable {
        var seme: UInt32; var pocetak: Date; var rok: Date?; var gotovo: Bool; var faza: String
        /// Polica kao tekst od 144 znaka, za male slike protivnika.
        var police: [Int: String]; var redova: [Int: Int]; var poeni: [Int: Int]
        /// Ukupno poslato svakome; telefon sam dodaje razliku.
        var prasina: [Int: Int]; var ispali: [Int]
    }
    struct Tajno: Codable, Equatable {}
    let seme: UInt32, pocetak: Date
    private var mesta: [Int], police: [Int: String] = [:], redova: [Int: Int], poeni: [Int: Int]
    private(set) var prasina: [Int: Int], ispali: [Int] = []
    private(set) var rok: Date?
    private(set) var gotovo = false
    let faza = "duel"
    private enum CodingKeys: String, CodingKey { case seme, pocetak, mesta, police, redova, poeni, prasina, ispali, rok, gotovo }

    init(mesta: [Int], seme: UInt32, sada: Date) {
        self.seme = seme; pocetak = sada.addingTimeInterval(4); self.mesta = mesta
        let n = Dictionary(uniqueKeysWithValues: mesta.map { ($0, 0) }); redova = n; poeni = n; prasina = n
        rok = pocetak.addingTimeInterval(240)
    }
    /// niz = [poslato od prošlog puta, 1 ako je ispao, redova, poeni], tekst = polica.
    mutating func primi(_ p: PotezDrustva, od mesto: Int, sada: Date) {
        guard !gotovo, mesta.contains(mesto), !ispali.contains(mesto), let n = p.niz, n.count == 4, (0...12).contains(n[0]), n[2] >= redova[mesto]!, n[2] <= redova[mesto]! + 30, n[3] >= 0 else { return }
        if let t = p.tekst, t.count == PolicaSvet.w * PolicaSvet.h { police[mesto] = t }
        redova[mesto] = n[2]; poeni[mesto] = n[3]
        if n[0] > 0, let i = mesta.firstIndex(of: mesto), let cilj = (1..<mesta.count).map({ mesta[(i + $0) % mesta.count] }).first(where: { !ispali.contains($0) }) { prasina[cilj]! += n[0] }
        if n[1] == 1 { ispali.append(mesto) }
        if mesta.count - ispali.count <= 1 { gotovo = true; rok = nil }
    }
    mutating func istek(sada: Date) { gotovo = true; rok = nil }
    func javno() -> Javno { Javno(seme: seme, pocetak: pocetak, rok: rok, gotovo: gotovo, faza: faza, police: police, redova: redova, poeni: poeni, prasina: prasina, ispali: ispali) }
    func tajno(_ mesto: Int) -> Tajno? { nil }
    /// Računar: gomila raste i pada, a prašina ga obara. Mala slika prati visinu gomile.
    func bot(_ mesto: Int, _ r: inout Slucajno) -> PotezDrustva? {
        let t = Date().timeIntervalSince(pocetak); guard !gotovo, !ispali.contains(mesto), t > 0, r.sledeci() < 0.4 else { return nil }
        let red = redova[mesto]!, tempo = 0.3 + Double(mesto % 3) * 0.06, novih = Double(red) < t * tempo ? 1 + Int(r.sledeci() * 2.6) : 0
        let visina = 3 + Int(r.sledeci() * 4) + Int(Double(prasina[mesto]!) * 0.6 + t / 28)
        let slika = (0..<PolicaSvet.h).map { b in (0..<PolicaSvet.w).map { _ in b >= PolicaSvet.h - visina && r.sledeci() < 0.8 ? String(1 + Int(r.sledeci() * 7)) : "0" }.joined() }.joined()
        return PotezDrustva(niz: [novih >= 2 ? novih - 1 : 0, visina >= PolicaSvet.h ? 1 : 0, red + novih, (red + novih) * 110], tekst: slika)
    }
}
