import Foundation

// Pravila sve četiri mozgalice, bez ekrana. Isti fajl prevodi i alati/mozgalice/napravi.sh, koji pravi i rešava nivoe.

/// Ponovljiva sreća: isti nivo je isti na svakom telefonu.
struct Zrno: RandomNumberGenerator {
    var s: UInt64
    init(_ n: Int) { s = UInt64(truncatingIfNeeded: n) &* 0x9E3779B97F4A7C15 &+ 0x1234567 }
    mutating func next() -> UInt64 {
        s = s &+ 0x9E3779B97F4A7C15
        var z = s
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9; z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}

/// Tri zvezdice nose rešenja blizu najkraćeg; svako rešenje nosi bar jednu.
func zvezdice(potezi: Int, najmanje: Int) -> Int { potezi <= najmanje + max(1, najmanje / 8) ? 3 : potezi <= najmanje * 8 / 5 + 1 ? 2 : 1 }

// MARK: Izvuci knjigu

/// Polica 6 x 6 puna knjiga; svaka klizi samo po svojoj dužini, crvena mora napolje desno.
struct Izvuci: Equatable {
    struct Knjiga: Equatable { var red: Int, kol: Int; let duz: Int, uspravna: Bool }
    static let n = 6, red = 2
    var knjige: [Knjiga]

    /// 36 znakova, red po red; tačka je prazno, A je crvena knjiga.
    init(_ t: String) {
        let z = Array(t); knjige = []
        for s in Set(z).subtracting(["."]).sorted() {
            let m = z.indices.filter { z[$0] == s }
            knjige.append(Knjiga(red: m[0] / 6, kol: m[0] % 6, duz: m.count, uspravna: m[1] - m[0] == 6))
        }
    }
    init(knjige: [Knjiga]) { self.knjige = knjige }
    var zapis: String {
        var z = [Character](repeating: ".", count: 36)
        for (i, k) in knjige.enumerated() { for d in 0..<k.duz { z[(k.red + (k.uspravna ? d : 0)) * 6 + k.kol + (k.uspravna ? 0 : d)] = Character(UnicodeScalar(65 + i)!) } }
        return String(z)
    }
    var resena: Bool { knjige[0].kol == 4 }
    func mesto(_ i: Int) -> Int { knjige[i].uspravna ? knjige[i].red : knjige[i].kol }
    mutating func pomeri(_ i: Int, na m: Int) { if knjige[i].uspravna { knjige[i].red = m } else { knjige[i].kol = m } }

    private static func maska(_ k: Knjiga, _ m: Int) -> UInt64 {
        var x: UInt64 = 0
        for d in 0..<k.duz { x |= 1 << UInt64(k.uspravna ? (m + d) * 6 + k.kol : k.red * 6 + m + d) }
        return x
    }
    /// Dokle knjiga može da klizne, a da ništa ne preskoči.
    func opseg(_ i: Int) -> ClosedRange<Int> {
        let puno = knjige.indices.filter { $0 != i }.reduce(UInt64(0)) { $0 | Self.maska(knjige[$1], mesto($1)) }
        var a = mesto(i), b = a
        while a > 0, puno & Self.maska(knjige[i], a - 1) == 0 { a -= 1 }
        while b + knjige[i].duz < 6, puno & Self.maska(knjige[i], b + 1) == 0 { b += 1 }
        return a...b
    }

    private var kljuc: UInt64 { knjige.indices.reduce(0) { $0 | UInt64(mesto($1)) << UInt64($1 * 3) } }
    private func susedi(_ s: UInt64, _ maske: [[UInt64]], _ radi: (UInt64, Int, Int) -> Bool) {
        var puno: UInt64 = 0
        for i in knjige.indices { puno |= maske[i][Int(s >> UInt64(i * 3) & 7)] }
        for i in knjige.indices {
            let m = Int(s >> UInt64(i * 3) & 7), ostalo = puno & ~maske[i][m], cist = s & ~(7 << UInt64(i * 3))
            for k in [-1, 1] { var x = m + k; while x >= 0, x + knjige[i].duz <= 6, ostalo & maske[i][x] == 0 { if radi(cist | UInt64(x) << UInt64(i * 3), i, x) { return }; x += k } }
        }
    }
    private var maske: [[UInt64]] { knjige.map { k in (0...(6 - k.duz)).map { Self.maska(k, $0) } } }

    /// Najkraće rešenje: (knjiga, novo mesto).
    func resi() -> [(Int, Int)]? {
        let maske = maske; var od: [UInt64: (UInt64, Int, Int)] = [kljuc: (0, -1, 0)], red = [kljuc], g = 0
        while g < red.count {
            let s = red[g]; g += 1
            if s & 7 == 4 { var put: [(Int, Int)] = [], x = s; while let p = od[x], p.1 >= 0 { put.append((p.1, p.2)); x = p.0 }; return put.reversed() }
            susedi(s, maske) { n, i, m in if od[n] == nil { od[n] = (s, i, m); red.append(n) }; return false }
        }
        return nil
    }
    /// Najteži raspored do kog se od ovog može stići, i koliko poteza traži.
    func najtezi(granica: Int) -> (Izvuci, Int)? {
        let maske = maske; var vidjeno: Set<UInt64> = [kljuc], red = [kljuc], g = 0
        while g < red.count { let s = red[g]; g += 1; if red.count > granica { return nil }; susedi(s, maske) { n, _, _ in if vidjeno.insert(n).inserted { red.append(n) }; return false } }
        var talas = red.filter { $0 & 7 == 4 }; if talas.isEmpty { return nil }
        var ostalo = vidjeno.subtracting(talas), dubina = 0
        while true {
            var sledeci: [UInt64] = []
            for s in talas { susedi(s, maske) { n, _, _ in if ostalo.remove(n) != nil { sledeci.append(n) }; return false } }
            if sledeci.isEmpty { break }
            talas = sledeci; dubina += 1
        }
        var r = self; let s = talas.min()!
        for i in knjige.indices { r.pomeri(i, na: Int(s >> UInt64(i * 3) & 7)) }
        return (r, dubina)
    }
}

// MARK: Razvrstaj police

/// Knjige stoje jedna na drugoj; uzima se samo gornja gomila iste boje, a na kraju je svaka polica u jednoj boji.
struct Razvrstaj: Hashable {
    static let visina = 4
    var police: [[Int]]
    var resena: Bool { police.allSatisfy { $0.isEmpty || $0.count == Self.visina && Set($0).count == 1 } }
    func gomila(_ a: Int) -> Int { guard let v = police[a].last else { return 0 }; return police[a].reversed().prefix { $0 == v }.count }
    func moze(_ a: Int, _ b: Int) -> Bool { a != b && !police[a].isEmpty && police[b].count < Self.visina && (police[b].isEmpty || police[b].last == police[a].last) }
    @discardableResult mutating func pomeri(_ a: Int, _ b: Int) -> Int {
        guard moze(a, b) else { return 0 }
        let k = min(gomila(a), Self.visina - police[b].count), v = police[a].last!
        police[a].removeLast(k); police[b] += Array(repeating: v, count: k); return k
    }
    private var prelomi: Int { police.reduce(0) { z, p in z + zip(p, p.dropFirst()).filter { $0 != $1 }.count } + police.reduce(into: [Int: Int]()) { if let f = $1.first { $0[f, default: 0] += 1 } }.values.reduce(0) { $0 + $1 - 1 } }

    /// Ponderisana A*: tezina 1 daje najkraće rešenje, veća brže kratko.
    func resi(tezina: Int = 2, granica: Int = 60_000) -> [(Int, Int)]? {
        var cvorovi: [(Razvrstaj, Int, Int, Int, Int)] = [(self, -1, 0, 0, 0)], videno: [[[Int]]: Int] = [:]
        var kofe: [[Int]] = Array(repeating: [], count: 400), k = prelomi * tezina; kofe[k] = [0]
        func kljuc(_ r: Razvrstaj) -> [[Int]] { r.police.sorted { $0.lexicographicallyPrecedes($1) } }
        videno[kljuc(self)] = 0
        while k < kofe.count {
            guard let c = kofe[k].popLast() else { k += 1; continue }
            let (r, _, _, _, g) = cvorovi[c]
            if videno[kljuc(r)]! < g { continue }
            if r.resena { var put: [(Int, Int)] = [], x = c; while cvorovi[x].1 >= 0 { put.append((cvorovi[x].2, cvorovi[x].3)); x = cvorovi[x].1 }; return put.reversed() }
            if cvorovi.count > granica { return nil }
            for a in police.indices where !r.police[a].isEmpty && !(r.gomila(a) == r.police[a].count && r.police[a].count == Self.visina) {
                var prazna = false
                for b in police.indices where r.moze(a, b) {
                    if r.police[b].isEmpty { if prazna || r.gomila(a) == r.police[a].count { continue }; prazna = true }
                    var s = r; s.pomeri(a, b); let kl = kljuc(s)
                    if let v = videno[kl], v <= g + 1 { continue }
                    videno[kl] = g + 1; let f = min(kofe.count - 1, g + 1 + s.prelomi * tezina)
                    cvorovi.append((s, c, a, b, g + 1)); kofe[f].append(cvorovi.count - 1); k = min(k, f)
                }
            }
        }
        return nil
    }
}

// MARK: Lavirint

/// Hodnici između polica. Svaki korak je potez: tada koraknu i moljci.
struct Lavirint {
    struct Moljac { let put: [Int]; func mesto(_ t: Int) -> Int { let p = put.count * 2 - 2, k = t % p; return put[k < put.count ? k : p - k] } }
    let sirina: Int, visina: Int
    /// Bit po strani koja je prohodna: 1 gore, 2 desno, 4 dole, 8 levo.
    private(set) var otvoreno: [Int]
    private(set) var knjige: [Int] = [], kljuc: Int?, vrata: (Int, Int)?, moljci: [Moljac] = []
    let pocetak: Int, izlaz: Int
    let mrak: Bool

    var ja: Int, uzeto = 0, imaKljuc = false, koraka = 0
    var sveKnjige: Bool { uzeto == (1 << knjige.count) - 1 }
    var resen: Bool { ja == izlaz && sveKnjige }

    func pomak(_ s: Int) -> Int { [-sirina, 1, sirina, -1][s] }
    /// Sused u pravcu 0 gore, 1 desno, 2 dole, 3 levo, ako nema zida ni zaključanih vrata.
    func sused(_ c: Int, _ s: Int, kljuc: Bool) -> Int? {
        guard otvoreno[c] & (1 << s) != 0 else { return nil }
        let n = c + pomak(s)
        if !kljuc, let v = vrata, v == (c, n) || v == (n, c) { return nil }
        return n
    }

    init(seme: Int, nivo: Int) {
        var z = Zrno(seme)
        let f = Double(nivo) / 99
        let sirina = 5 + Int(f * 5.99), visina = 6 + Int(f * 7.99), n = sirina * visina
        self.sirina = sirina; self.visina = visina
        var otvoreno = Array(repeating: 0, count: n)
        mrak = nivo >= 40 && (nivo % 3 != 2 || nivo >= 90)
        let pocetak = (visina - 1) * sirina + Int.random(in: 0..<sirina, using: &z); self.pocetak = pocetak; ja = pocetak
        // Dubinsko kopanje: dugi krivudavi hodnici.
        var stek = [pocetak], vidjen = Set(stek), od = [Int: Int]()
        while let c = stek.last {
            let p = (0..<4).filter { s in !(s == 0 && c < sirina || s == 1 && c % sirina == sirina - 1 || s == 2 && c >= n - sirina || s == 3 && c % sirina == 0) && !vidjen.contains(c + [-sirina, 1, sirina, -1][s]) }
            guard let s = p.randomElement(using: &z) else { stek.removeLast(); continue }
            let k = c + [-sirina, 1, sirina, -1][s]
            otvoreno[c] |= 1 << s; otvoreno[k] |= 1 << ((s + 2) % 4); vidjen.insert(k); od[k] = c; stek.append(k)
        }
        func dubina(_ c: Int) -> Int { var d = 0, x = c; while let p = od[x] { x = p; d += 1 }; return d }
        let izlaz = (0..<sirina).max { dubina($0) < dubina($1) }!; self.izlaz = izlaz
        var put = [izlaz]; while let p = od[put.last!] { put.append(p) }
        self.otvoreno = otvoreno
        let slepi = (0..<n).filter { otvoreno[$0].nonzeroBitCount == 1 && $0 != pocetak && $0 != izlaz }.shuffled(using: &z)
        let saVratima = nivo >= 15 && nivo % 2 == 1 && put.count > 6
        var slobodni = slepi
        if saVratima {
            let i = put.count / 2; let ulaz = put[i - 1]; vrata = (put[i], ulaz)
            // Iza vrata je sve što do starta ide kroz njih; ključ mora biti sa ove strane.
            func iza(_ c: Int) -> Bool { var x: Int? = c; while let y = x { if y == ulaz { return true }; x = od[y] }; return false }
            kljuc = slobodni.first { !iza($0) } ?? put.last { $0 != pocetak && !iza($0) }
            slobodni.removeAll { $0 == kljuc }
        } else {
            // Poneki srušen zid otvara prečice, pa put mora da se bira.
            for _ in 0..<(nivo / 12) {
                let c = Int.random(in: 0..<n, using: &z), s = Int.random(in: 1...2, using: &z)
                if s == 1 && c % sirina == sirina - 1 || s == 2 && c >= n - sirina { continue }
                otvoreno[c] |= 1 << s; otvoreno[c + [-sirina, 1, sirina, -1][s]] |= 1 << ((s + 2) % 4)
            }
        }
        self.otvoreno = otvoreno
        knjige = Array(slobodni.prefix(min(6, 1 + nivo / 14)))
        if nivo >= 55 {
            for _ in 0..<(1 + (nivo - 55) / 18) {
                for _ in 0..<40 {
                    let c = Int.random(in: 0..<n, using: &z), s = Int.random(in: 0..<4, using: &z); var p = [c]
                    while p.count < 4, let x = sused(p.last!, s, kljuc: false) { p.append(x) }
                    if p.count >= 3, !p.contains(pocetak), !p.contains(izlaz), !moljci.contains(where: { !Set($0.put).isDisjoint(with: p) }) { moljci.append(Moljac(put: p)); break }
                }
            }
        }
    }

    enum Ishod { case zid, korak, uhvacen }
    /// Korak u pravcu `s`; nil je čekanje u mestu.
    @discardableResult mutating func korakni(_ s: Int?) -> Ishod {
        var n = ja
        if let s { guard let x = sused(ja, s, kljuc: imaKljuc) else { return .zid }; n = x }
        let pre = ja; ja = n; koraka += 1
        if let i = knjige.firstIndex(of: n) { uzeto |= 1 << i }
        if n == kljuc { imaKljuc = true }
        return moljci.contains { $0.mesto(koraka) == n || $0.mesto(koraka) == pre && $0.mesto(koraka - 1) == n } ? .uhvacen : .korak
    }

    /// Najkraći put od trenutnog stanja, sa svim knjigama i bez susreta sa moljcem.
    func resi() -> [Int?]? {
        let krug = 12, bita = knjige.count + 1
        func kod(_ l: Lavirint) -> Int { ((l.ja << bita | l.uzeto << 1 | (l.imaKljuc ? 1 : 0)) * krug) + (moljci.isEmpty ? 0 : l.koraka % krug) }
        var stanja = [(self, -1, Int?.none)], vidjeno: Set<Int> = [kod(self)], g = 0
        while g < stanja.count {
            let (l, _, _) = stanja[g]
            if l.resen { var p: [Int?] = [], x = g; while stanja[x].1 >= 0 { p.append(stanja[x].2); x = stanja[x].1 }; return p.reversed() }
            for s in [0, 1, 2, 3, nil] as [Int?] where s != nil || !moljci.isEmpty {
                var k = l; if k.korakni(s) == .korak, vidjeno.insert(kod(k)).inserted { stanja.append((k, g, s)) }
            }
            g += 1
        }
        return nil
    }
}

// MARK: Nacrtaj put

struct Tacka: Codable, Equatable { var x: Double, y: Double
    init(_ x: Double, _ y: Double) { self.x = x; self.y = y }
    static func + (a: Tacka, b: Tacka) -> Tacka { Tacka(a.x + b.x, a.y + b.y) }
    static func - (a: Tacka, b: Tacka) -> Tacka { Tacka(a.x - b.x, a.y - b.y) }
    static func * (a: Tacka, k: Double) -> Tacka { Tacka(a.x * k, a.y * k) }
    var duz: Double { (x * x + y * y).squareRoot() }
}

/// Nivo za crtanje, u svetu 100 x 130: odakle padaju knjige, gde je kutija i šta smeta.
struct PutNivo: Codable {
    struct Greda: Codable { var a: Tacka, b: Tacka; var opruga = false }
    struct Vetar: Codable { var x: Double, y: Double, w: Double, h: Double, snaga: Double }
    var izvor: Double
    var kutija: Tacka            // sredina dna
    var sirinaKutije: Double
    var grede: [Greda]
    var vetrovi: [Vetar]
    var broj: Int, treba: Int, mastilo: Double
    /// Linija kojom je računar rešio nivo; ista je i pomoć igraču.
    var resenje: [Tacka] = []
    var najvise = 0
}

/// Knjige padaju kao kuglice niz nacrtane linije. Korak je stalan, pa ista linija uvek daje isti ishod.
struct PutSvet {
    static let r = 2.5, korak = 1.0 / 120, visinaKutije = 15.0
    struct Telo { var p: Tacka, v: Tacka, ugao = 0.0, uKutiji = false }
    let nivo: PutNivo
    private(set) var tela: [Telo] = []
    private(set) var t = 0.0
    private var duzi: [(Tacka, Tacka, Bool)]
    private var pusteno = 0
    private var mirno = 0.0

    init(nivo: PutNivo, linije: [[Tacka]]) {
        self.nivo = nivo
        let k = nivo.kutija, w = nivo.sirinaKutije / 2, h = Self.visinaKutije
        duzi = nivo.grede.map { ($0.a, $0.b, $0.opruga) } + [(Tacka(k.x - w, k.y - h), Tacka(k.x - w, k.y), false), (Tacka(k.x - w, k.y), Tacka(k.x + w, k.y), false), (Tacka(k.x + w, k.y), Tacka(k.x + w, k.y - h), false)]
        for l in linije { duzi += zip(l, l.dropFirst()).map { ($0, $1, false) } }
    }
    var uKutiji: Int { tela.filter(\.uKutiji).count }
    var gotovo: Bool { pusteno == nivo.broj && (mirno > 0.7 || t > Double(nivo.broj) * 0.22 + 9) || t > 0 && uKutiji == nivo.broj }

    mutating func pomeri() {
        let dt = Self.korak, r = Self.r
        t += dt
        if pusteno < nivo.broj, t > Double(pusteno) * 0.22 { tela.append(Telo(p: Tacka(nivo.izvor + Double(pusteno % 3 - 1) * 0.7, 3), v: Tacka(0, 12))); pusteno += 1 }
        var brzo = 0.0
        for i in tela.indices {
            var a = tela[i]
            if a.p.y > 140 || a.p.x < -12 || a.p.x > 112 { continue }
            a.v.y += 75 * dt
            for w in nivo.vetrovi where a.p.x > w.x && a.p.x < w.x + w.w && a.p.y > w.y && a.p.y < w.y + w.h { a.v.x += w.snaga * dt }
            let b = a.v.duz; if b > 95 { a.v = a.v * (95 / b) }
            a.p = a.p + a.v * dt
            for (s, e, opruga) in duzi {
                let d = e - s, q = d.x * d.x + d.y * d.y; if q < 1e-9 { continue }
                let k = max(0, min(1, ((a.p.x - s.x) * d.x + (a.p.y - s.y) * d.y) / q)), n = a.p - (s + d * k), u = n.duz
                if u < r, u > 1e-9 {
                    let m = n * (1 / u); a.p = a.p + m * (r - u)
                    let vn = a.v.x * m.x + a.v.y * m.y
                    if vn < 0 { a.v = a.v - m * (vn * (opruga ? 2.05 : 1.22)); if opruga, vn > -45 { a.v = a.v + m * 12 } }
                }
            }
            a.ugao += a.v.x * dt / r
            tela[i] = a
        }
        for i in tela.indices { for j in tela.indices where j > i {
            let d = tela[j].p - tela[i].p, u = d.duz
            if u < 2 * r, u > 1e-9 {
                let m = d * (1 / u), k = (2 * r - u) / 2; tela[i].p = tela[i].p - m * k; tela[j].p = tela[j].p + m * k
                let w = tela[j].v - tela[i].v, vn = w.x * m.x + w.y * m.y
                if vn < 0 { tela[i].v = tela[i].v + m * (vn * 0.55); tela[j].v = tela[j].v - m * (vn * 0.55) }
            }
        } }
        let k = nivo.kutija, w = nivo.sirinaKutije / 2
        for i in tela.indices {
            let p = tela[i].p; tela[i].uKutiji = abs(p.x - k.x) < w && p.y < k.y + 1 && p.y > k.y - Self.visinaKutije - 1
            if p.y < 140, p.x > -12, p.x < 112, !tela[i].uKutiji { brzo = max(brzo, tela[i].v.duz) }
        }
        mirno = brzo < 2.5 ? mirno + dt : 0
    }
    static func ishod(_ n: PutNivo, _ l: [[Tacka]]) -> Int { var s = PutSvet(nivo: n, linije: l); while !s.gotovo { s.pomeri() }; return s.uKutiji }
    static func duzina(_ l: [Tacka]) -> Double { zip(l, l.dropFirst()).reduce(0) { $0 + ($1.1 - $1.0).duz } }
}

/// Svi nivoi, napravljeni i rešeni unapred (mozgalice.json).
struct MozgaliceNivoi: Codable {
    struct T: Codable { var t: String, n: Int }
    struct P: Codable { var p: [[Int]], n: Int }
    struct L: Codable { var s: Int, n: Int }
    var izvuci: [T], police: [P], lavirint: [L], put: [PutNivo]
}
