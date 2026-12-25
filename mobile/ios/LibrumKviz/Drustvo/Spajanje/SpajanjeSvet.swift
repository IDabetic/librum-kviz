import Foundation

/// Od slova do biblioteke: dve iste pločice daju sledeću, sve do biblioteke.
struct SpajanjeSvet: Codable, Equatable {
    enum Mod: String, CaseIterable, Codable { case klasika, veliko, moci, brzo }
    enum Moc: String, CaseIterable, Codable { case vrati, zameni, gumica }
    enum Smer: CaseIterable { case levo, desno, gore, dole }
    struct Plocica: Codable, Equatable, Identifiable { let id: Int; var nivo: Int; var r: Int; var k: Int }
    private struct Stanje: Codable, Equatable { var plocice: [Plocica]; var poeni: Int }

    static let nazivi = ["Slovo", "Slog", "Reč", "Rečenica", "Strana", "Poglavlje", "Knjiga", "Trilogija", "Polica", "Čitaonica", "Biblioteka", "Grad knjiga", "Svet knjiga"]
    static let cilj = 11
    static func naziv(_ n: Int) -> String { nazivi[min(n, nazivi.count) - 1] }

    let mod: Mod
    var n: Int { mod == .veliko ? 5 : 4 }
    private(set) var plocice: [Plocica] = []
    /// Pločice koje su se upravo utopile u drugu, samo da bi se videlo kako kližu.
    private(set) var utopljene: [Plocica] = []
    private(set) var spojene: [Int] = []
    private(set) var poeni = 0, najvisi = 1, preostalo = 60.0
    private(set) var moci: [Moc: Int]
    private var pre: [Stanje] = [], sledeci = 0, seme: UInt32

    init(mod: Mod, seme: UInt32) {
        self.mod = mod; self.seme = seme
        moci = [.vrati: mod == .moci ? 3 : 1, .zameni: mod == .moci ? 2 : 0, .gumica: mod == .moci ? 2 : 0]
        nova(); nova()
    }
    #if DEBUG
    init(mod: Mod, nivoi: [[Int]]) {
        self.init(mod: mod, seme: 1); plocice = []
        for (r, red) in nivoi.enumerated() { for (k, v) in red.enumerated() where v > 0 { sledeci += 1; plocice.append(Plocica(id: sledeci, nivo: v, r: r, k: k)) } }
        najvisi = plocice.map(\.nivo).max() ?? 1
    }
    #endif

    func na(_ r: Int, _ k: Int) -> Plocica? { plocice.first { $0.r == r && $0.k == k } }
    var imaPoteza: Bool {
        plocice.count < n * n || plocice.contains { p in na(p.r, p.k + 1)?.nivo == p.nivo || na(p.r + 1, p.k)?.nivo == p.nivo }
    }
    /// Gumica i zamena spasavaju punu tablu, pa se tada još ne završava.
    var gotovo: Bool { mod == .brzo && preostalo <= 0 || !imaPoteza && (moci[.gumica]! + moci[.zameni]! + (pre.isEmpty ? 0 : moci[.vrati]!)) == 0 }

    private mutating func nova() {
        // Seme se čuva uz partiju, pa nastavak ide istim redom.
        var r = Slucajno(seme: seme); let a = r.sledeci(), b = r.sledeci(); seme = UInt32(r.sledeci() * Double(UInt32.max))
        let prazna = (0..<n * n).filter { na($0 / n, $0 % n) == nil }
        guard !prazna.isEmpty else { return }
        let p = prazna[Int(a * Double(prazna.count))]; sledeci += 1
        plocice.append(Plocica(id: sledeci, nivo: b < 0.1 ? 2 : 1, r: p / n, k: p % n))
    }

    @discardableResult mutating func gurni(_ s: Smer) -> Bool {
        guard !gotovo else { return false }
        let staro = Stanje(plocice: plocice, poeni: poeni), vodoravno = s == .levo || s == .desno, kraj = s == .desno || s == .dole
        var nove: [Plocica] = [], utop: [Plocica] = [], spoj: [Int] = [], pomak = false, dobitak = 0
        for red in 0..<n {
            var niz = plocice.filter { (vodoravno ? $0.r : $0.k) == red }.sorted { (vodoravno ? $0.k : $0.r) < (vodoravno ? $1.k : $1.r) }
            if kraj { niz.reverse() }
            var mesto = 0, slobodna = false
            for var p in niz {
                if slobodna, let z = nove.last, z.nivo == p.nivo {
                    // Svaka pločica se spaja najviše jednom po potezu.
                    utop.append(z); p.nivo += 1; p.r = z.r; p.k = z.k; nove[nove.count - 1] = p
                    spoj.append(p.id); dobitak += 1 << p.nivo; slobodna = false; pomak = true; continue
                }
                let m = kraj ? n - 1 - mesto : mesto, r = vodoravno ? red : m, k = vodoravno ? m : red
                if r != p.r || k != p.k { pomak = true }
                p.r = r; p.k = k; nove.append(p); mesto += 1; slobodna = true
            }
        }
        guard pomak else { return false }
        pre.append(staro); if pre.count > 3 { pre.removeFirst() }
        plocice = nove; utopljene = utop; spojene = spoj; poeni += dobitak
        let vrh = nove.map(\.nivo).max()!
        if vrh > najvisi {
            najvisi = vrh
            if mod == .moci, vrh >= 5 { let m = Moc.allCases[vrh % 3]; moci[m] = min(5, moci[m]! + 1) }
        }
        if mod == .brzo { preostalo = min(90, preostalo + spoj.reduce(0) { a, id in a + Double(max(0, nove.first { $0.id == id }!.nivo - 2)) * 0.6 }) }
        nova(); return true
    }
    mutating func otkucaj(_ dt: Double) { if mod == .brzo { preostalo = max(0, preostalo - dt) } }

    mutating func vrati() -> Bool {
        guard moci[.vrati]! > 0, let p = pre.popLast() else { return false }
        moci[.vrati]! -= 1; plocice = p.plocice; poeni = p.poeni; utopljene = []; spojene = []; return true
    }
    mutating func zameni(_ a: Int, _ b: Int) -> Bool {
        guard moci[.zameni]! > 0, a != b, let i = plocice.firstIndex(where: { $0.id == a }), let j = plocice.firstIndex(where: { $0.id == b }) else { return false }
        moci[.zameni]! -= 1; utopljene = []; spojene = []
        (plocice[i].r, plocice[i].k, plocice[j].r, plocice[j].k) = (plocice[j].r, plocice[j].k, plocice[i].r, plocice[i].k); return true
    }
    mutating func obrisi(_ id: Int) -> Bool {
        guard moci[.gumica]! > 0, plocice.count > 1, plocice.contains(where: { $0.id == id }) else { return false }
        moci[.gumica]! -= 1; utopljene = []; spojene = []; plocice.removeAll { $0.id == id }; return true
    }
    /// Jednostavan igrač za probu, snimke i testove: drži velike pločice dole levo.
    mutating func odigrajSam() { for s in [Smer.dole, .levo, .desno, .gore] where gurni(s) { return } }
}
