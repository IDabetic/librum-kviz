import Foundation

/// Potapanje brodova za 2 do 4 igrača: na svoj red biraš čije more gađaš, pogodak daje novi hitac.
/// Sa arsenalom svaka klasa brodova nosi oružje koje radi samo dok je bar jedan takav brod na vodi.
/// U moru su i dve mine (ko je pogodi, preskače red) i sanduk (ko ga pogodi, dobija oružje).
struct Brodovi: DrustvenaIgra {
    enum Korak: String, Codable { case postavljanje, gadjanje, kraj }
    enum Rezim: String, Codable, CaseIterable { case arsenal, paljba, klasika }
    enum Oruzje: String, Codable, CaseIterable {
        case radar, torpedo, raketa, avioni
        /// Dužina broda koji ga nosi.
        var brod: Int { switch self { case .radar: 1; case .torpedo: 2; case .raketa: 3; case .avioni: 4 } }
    }
    static let n = 10, flota = [4, 3, 3, 2, 2, 2, 1, 1, 1, 1]
    static let postavljanjeSekundi = 90.0, potezSekundi = 30.0

    struct Brod: Codable, Equatable {
        var red: Int, kolona: Int, duzina: Int, uspravno: Bool
        var polja: [Int] { (0..<duzina).map { uspravno ? (red + $0) * Brodovi.n + kolona : red * Brodovi.n + kolona + $0 } }
        var naTabli: Bool { red >= 0 && kolona >= 0 && (uspravno ? red + duzina : red + 1) <= Brodovi.n && (uspravno ? kolona + 1 : kolona + duzina) <= Brodovi.n }
    }
    /// 1 promašaj, 2 pogodak, 3 potopljeno, 4 mina, 5 sanduk; polje koje nije gađano nije u spisku.
    struct Javno: Codable, Equatable {
        var korak: Korak; var faza: String; var rok: Date?
        var spremni: [Int]
        var naPotezu: Int
        var more: [Int: [Int: Int]]
        var ziva: [Int]
        /// Preostali brodovi po dužini, za svako more.
        var ostalo: [Int: [Int]]
        var rezim: Rezim
        var arsenal: [Int: [Oruzje: Int]]
        var hitaca: Int
        /// Šta je gađalo i šta se desilo, za animaciju i poruku.
        var oruzje: Oruzje?; var dobitak: Oruzje?; var strelac: Int?
        /// Poslednji hitac: čije more i koja polja, za prskanje i zvuk.
        var meta: Int?; var hitac: [Int]; var broj: Int
        var pobednik: Int?
        /// Na kraju se otkrivaju sve flote.
        var flote: [Int: [Brod]]?
    }
    struct Tajno: Codable, Equatable { var brodovi: [Brod]; var mine: [Int]; var radar: [Int: [Int: Int]] }

    private(set) var flote: [Int: [Brod]]
    private(set) var more: [Int: [Int: Int]]
    private(set) var korak = Korak.postavljanje
    private(set) var rok: Date?
    private(set) var naPotezu: Int
    private(set) var pobednik: Int?
    private var spremni: Set<Int> = []
    private(set) var rezim = Rezim.arsenal
    private(set) var arsenal: [Int: [Oruzje: Int]]
    private(set) var mine: [Int: Set<Int>] = [:]
    private(set) var sanduci: [Int: Set<Int>] = [:]
    private var preskace: Set<Int> = []
    private var hitaca = 1
    private var oruzje: Oruzje?
    private var dobitak: Oruzje?
    private var strelac: Int?
    private var radar: [Int: [Int: [Int: Int]]] = [:]
    private var brojac = 0
    private var meta: Int?
    private var hitac: [Int] = []
    private var r: Slucajno

    init(mesta: [Int], seme: UInt32, sada: Date) {
        var x = Slucajno(seme: seme)
        let m = mesta.sorted()
        flote = Dictionary(uniqueKeysWithValues: m.map { ($0, Self.nasumicno(&x)) })
        more = Dictionary(uniqueKeysWithValues: m.map { ($0, [:]) })
        arsenal = Dictionary(uniqueKeysWithValues: m.map { ($0, [.radar: 2, .torpedo: 1, .raketa: 1, .avioni: 1]) })
        naPotezu = m[Int(x.sledeci() * Double(m.count))]
        r = x
        rok = sada.addingTimeInterval(Self.postavljanjeSekundi)
    }

    var faza: String { "\(korak.rawValue)\(brojac)" }
    var gotovo: Bool { korak == .kraj }

    /// Polje i svi njegovi susedi, i po dijagonali.
    static func okolina(_ p: Int) -> [Int] {
        (-1...1).flatMap { a in (-1...1).compactMap { b in let x = p / n + a, y = p % n + b; return (0..<n).contains(x) && (0..<n).contains(y) ? x * n + y : nil } }
    }
    /// Polja koja oružje pokriva; torpedo staje na prvom brodu, a to zna samo domaćin.
    static func polja(_ o: Oruzje, _ p: Int) -> [Int] {
        switch o {
        case .radar, .raketa: okolina(p)
        case .torpedo: (0..<n).map { p / n * n + $0 }
        case .avioni: (max(0, p % n - 2)...min(n - 1, p % n + 2)).map { p / n * n + $0 }
        }
    }
    static func krst(_ p: Int) -> [Int] { okolina(p).filter { $0 / n == p / n || $0 % n == p % n } }

    /// Propisna flota: tačni brodovi, na tabli i bez dodirivanja.
    static func ispravno(_ f: [Brod]) -> Bool {
        guard f.map(\.duzina).sorted(by: >) == flota, f.allSatisfy(\.naTabli) else { return false }
        return !f.indices.contains { i in sudara(f[i], sa: f.indices.filter { $0 != i }.map { f[$0] }) }
    }
    static func sudara(_ b: Brod, sa ostali: [Brod]) -> Bool {
        let o = Set(b.polja.flatMap(okolina))
        return ostali.contains { !o.isDisjoint(with: $0.polja) }
    }

    static func nasumicno(_ r: inout Slucajno) -> [Brod] {
        while true {
            var f: [Brod] = []
            for d in flota {
                for _ in 0..<60 {
                    let u = r.sledeci() < 0.5, a = Int(r.sledeci() * Double(n - d + 1)), b = Int(r.sledeci() * Double(n))
                    let x = Brod(red: u ? a : b, kolona: u ? b : a, duzina: d, uspravno: u)
                    if !sudara(x, sa: f) { f.append(x); break }
                }
            }
            if f.count == flota.count { return f }
        }
    }

    private func ziv(_ m: Int) -> Bool { !potopljena(m) }
    private func potopljena(_ m: Int) -> Bool { flote[m]!.allSatisfy { $0.polja.allSatisfy { more[m]![$0] == 3 } } }

    /// Postavljanje: niz = 4 broja po brodu. Gađanje: meta = čije more, broj = polje, tekst = moć.
    mutating func primi(_ p: PotezDrustva, od mesto: Int, sada: Date) {
        switch korak {
        case .postavljanje:
            guard flote[mesto] != nil, !spremni.contains(mesto) else { return }
            // Režim bira domaćin dok se flote raspoređuju.
            if let t = p.tekst { if mesto == flote.keys.min(), let x = Rezim(rawValue: t) { rezim = x }; return }
            if let x = p.niz {
                guard x.count == Self.flota.count * 4, x.allSatisfy({ (0...Self.n).contains($0) }) else { return }
                let f = stride(from: 0, to: x.count, by: 4).map { Brod(red: x[$0], kolona: x[$0 + 1], duzina: x[$0 + 2], uspravno: x[$0 + 3] == 1) }
                guard Self.ispravno(f) else { return }
                flote[mesto] = f
            }
            spremni.insert(mesto)
            if spremni.count == flote.count { pocni(sada) }
        case .gadjanje:
            guard mesto == naPotezu, let m = p.meta, m != mesto, more[m] != nil, ziv(m), let polje = p.broj, (0..<Self.n * Self.n).contains(polje) else { return }
            oruzje = nil; dobitak = nil; strelac = mesto
            if let ime = p.tekst {
                guard let o = Oruzje(rawValue: ime), ima(mesto, o) else { return }
                arsenal[mesto]![o]! -= 1
                oruzje = o
                if o == .radar {
                    let brod = Set(flote[m]!.flatMap(\.polja))
                    radar[mesto, default: [:]][m, default: [:]][polje] = Self.okolina(polje).filter { brod.contains($0) }.count
                    meta = m; hitac = []
                    // Radar ne troši hitac.
                    return faza(sada)
                }
                var cilj = Self.polja(o, polje)
                if o == .torpedo {
                    let brod = Set(flote[m]!.flatMap(\.polja))
                    if let k = cilj.firstIndex(where: { brod.contains($0) && more[m]![$0] == nil }) { cilj = Array(cilj[...k]) }
                }
                gadjaj(m, cilj.filter { more[m]![$0] == nil }, sada)
            } else {
                guard more[m]![polje] == nil else { return }
                gadjaj(m, [polje], sada)
            }
        case .kraj: break
        }
    }

    private mutating func faza(_ sada: Date) { brojac += 1; rok = sada.addingTimeInterval(Self.potezSekundi) }
    private mutating func pocni(_ sada: Date) {
        if rezim == .arsenal {
            for m in flote.keys.sorted() {
                let brod = Set(flote[m]!.flatMap(\.polja)), prazna = r.promesaj((0..<Self.n * Self.n).filter { !brod.contains($0) })
                mine[m] = Set(prazna[..<2]); sanduci[m] = [prazna[2]]
            }
        } else { arsenal = arsenal.mapValues { _ in [:] } }
        korak = .gadjanje; hitaca = poRedu; faza(sada)
    }
    private var poRedu: Int { rezim == .paljba ? 3 : 1 }

    /// Oružje radi dok ga ima i dok je bar jedan brod te klase na vodi.
    func ima(_ m: Int, _ o: Oruzje) -> Bool { (arsenal[m]?[o] ?? 0) > 0 && flote[m]!.contains { $0.duzina == o.brod && !$0.polja.allSatisfy { more[m]![$0] == 3 } } }

    private mutating func gadjaj(_ m: Int, _ polja: [Int], _ sada: Date) {
        var pogodak = false, mina = false
        let ja = naPotezu
        for p in polja {
            if mine[m]?.contains(p) == true { more[m]![p] = 4; mina = true; continue }
            if sanduci[m]?.contains(p) == true, more[m]![p] == nil {
                let o = Oruzje.allCases[Int(r.sledeci() * 4)]
                more[m]![p] = 5; arsenal[ja]![o, default: 0] += 1; dobitak = o; pogodak = true
                continue
            }
            guard let b = flote[m]!.first(where: { $0.polja.contains(p) }) else { more[m]![p] = more[m]![p] ?? 1; continue }
            pogodak = true
            more[m]![p] = 2
            if b.polja.allSatisfy({ [2, 3].contains(more[m]![$0] ?? 0) }) {
                // Oko potopljenog broda sigurno nema ničega, pa se to polje samo otvara.
                for o in b.polja.flatMap(Self.okolina) where more[m]![o] == nil { more[m]![o] = mine[m]?.contains(o) == true ? 4 : sanduci[m]?.contains(o) == true ? 5 : 1 }
                for o in b.polja { more[m]![o] = 3 }
            }
        }
        meta = m; hitac = polja
        let zivi = flote.keys.filter(ziv)
        if zivi.count == 1 { pobednik = zivi[0]; korak = .kraj; brojac += 1; rok = nil; return }
        if mina { preskace.insert(ja); sledeci() }
        else if rezim == .paljba { hitaca -= 1; if hitaca == 0 { sledeci() } }
        else if !pogodak { sledeci() }
        faza(sada)
    }

    private mutating func sledeci() {
        let red = flote.keys.sorted()
        repeat { naPotezu = red[(red.firstIndex(of: naPotezu)! + 1) % red.count] } while !ziv(naPotezu) || preskace.remove(naPotezu) != nil
        hitaca = poRedu
    }

    mutating func istek(sada: Date) {
        switch korak {
        case .postavljanje: pocni(sada)
        case .gadjanje: hitac = []; oruzje = nil; sledeci(); faza(sada)
        case .kraj: break
        }
    }

    func javno() -> Javno {
        Javno(korak: korak, faza: faza, rok: rok, spremni: spremni.sorted(), naPotezu: naPotezu, more: more, ziva: flote.keys.filter(ziv).sorted(),
              ostalo: Dictionary(uniqueKeysWithValues: flote.map { m, f in (m, f.filter { more[m]![$0.polja[0]] != 3 }.map(\.duzina)) }), rezim: rezim, arsenal: arsenal.reduce(into: [:]) { z, x in z[x.key] = x.value.filter { ima(x.key, $0.key) } }, hitaca: hitaca,
              oruzje: oruzje, dobitak: dobitak, strelac: strelac, meta: meta, hitac: hitac, broj: brojac, pobednik: pobednik, flote: korak == .kraj ? flote : nil)
    }
    func tajno(_ mesto: Int) -> Tajno? { flote[mesto].map { Tajno(brodovi: $0, mine: (mine[mesto] ?? []).sorted(), radar: radar[mesto] ?? [:]) } }

    /// Računar gađa oko načetog broda, a inače šahovski po tabli; tuđe flote ne gleda.
    func bot(_ mesto: Int, _ r: inout Slucajno) -> PotezDrustva? {
        if korak == .postavljanje { return spremni.contains(mesto) ? nil : PotezDrustva() }
        guard korak == .gadjanje, mesto == naPotezu else { return nil }
        let mete = flote.keys.filter { $0 != mesto && ziv($0) }.sorted()
        let m = mete.first { more[$0]!.values.contains(2) } ?? mete[Int(r.sledeci() * Double(mete.count))], t = more[m]!
        let nacet = t.filter { $0.value == 2 }.keys.sorted()
        if let prvi = nacet.first {
            // Dva pogotka u nizu daju pravac.
            let niz = nacet.filter { nacet.count < 2 || $0 / Self.n == prvi / Self.n || $0 % Self.n == prvi % Self.n }
            let uspravno = niz.count > 1 && niz[1] % Self.n == prvi % Self.n
            let k = niz.flatMap { p in Self.krst(p).filter { t[$0] == nil && (niz.count == 1 || (uspravno ? $0 % Self.n == p % Self.n : $0 / Self.n == p / Self.n)) } }
            if !k.isEmpty { return PotezDrustva(meta: m, broj: k[Int(r.sledeci() * Double(k.count))]) }
        }
        let prazna = (0..<Self.n * Self.n).filter { t[$0] == nil }, sah = prazna.filter { ($0 / Self.n + $0 % Self.n) % 2 == 0 }
        let k = sah.isEmpty ? prazna : sah
        let p = k[Int(r.sledeci() * Double(k.count))]
        return PotezDrustva(meta: m, broj: p, tekst: t.count > 15 ? [Oruzje.raketa, .avioni, .torpedo].first { ima(mesto, $0) }.map(\Oruzje.rawValue) : nil)
    }
}
