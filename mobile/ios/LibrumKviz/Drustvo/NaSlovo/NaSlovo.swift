import Foundation

/// Na slovo na slovo: isto slovo svima, 5, 8 ili 12 pojmova. Ko prvi završi, ostalima ostaje malo vremena.
struct NaSlovo: DrustvenaIgra {
    enum Korak: String, Codable { case pisanje, pregled, kraj }
    struct Javno: Codable, Equatable {
        var korak: Korak; var faza: String; var rok: Date?; var krug: Int; var slovo: String; var kategorije: [String]
        var gotovi: [Int]
        /// Ko je u toku pisanja izašao iz aplikacije; odgovori su mu zaključani na tom mestu.
        var izasli: [Int]
        /// Tek u pregledu: odgovori, ko osporava („mesto-kategorija”) i poeni.
        var odgovori: [Int: [String]]; var osporeno: [String: [Int]]; var poznato: [String]; var poeni: [Int: [Int]]
        var ukupno: [Int: Int]; var spremni: [Int]
    }
    struct Tajno: Codable, Equatable {}

    static let recnik: [String: [String]] = Bundle.main.url(forResource: "na-slovo", withExtension: "json", subdirectory: "igre")
        .flatMap { try? Data(contentsOf: $0) }.flatMap { try? JSONDecoder().decode([String: [String]].self, from: $0) } ?? [:]
    static let slova = "abvgdklmnoprstzij".map(String.init), krugova = 5

    let mesta: [Int]
    private(set) var korak = Korak.pisanje, krug = 0, slovo = "", kategorije: [String] = []
    private(set) var odgovori: [Int: [String]] = [:], gotovi: [Int] = [], izasli: [Int] = [], osporeno: [String: [Int]] = [:], spremni: [Int] = []
    private(set) var ukupno: [Int: Int], rok: Date?
    private var preostala: [String]
    private let promesane: [String]
    private var polja: Int { kategorije.count }
    var gotovo: Bool { korak == .kraj }
    var faza: String { "\(korak.rawValue)-\(krug)" }

    init(mesta: [Int], seme: UInt32, sada: Date) {
        var r = Slucajno(seme: seme)
        self.mesta = mesta; preostala = Array(r.promesaj(Self.slova).prefix(Self.krugova)); ukupno = Dictionary(uniqueKeysWithValues: mesta.map { ($0, 0) })
        promesane = r.promesaj(Self.recnik.keys.sorted()); kategorije = Array(promesane.prefix(5))
        pocni(sada)
    }
    mutating func podesi(_ n: Int, sada: Date) { kategorije = Array(promesane.prefix(n)); odgovori = prazno; rok = sada.addingTimeInterval(zaPisanje) }
    private var prazno: [Int: [String]] { Dictionary(uniqueKeysWithValues: mesta.map { ($0, Array(repeating: "", count: polja)) }) }
    /// 5 polja 90 sekundi, 8 polja 126, 12 polja 174.
    private var zaPisanje: Double { Double(30 + 12 * polja) }
    private var zaPregled: Double { Double(30 + 6 * polja) }
    private mutating func pocni(_ sada: Date) {
        slovo = preostala.removeFirst(); korak = .pisanje; gotovi = []; izasli = []; osporeno = [:]; spremni = []
        odgovori = prazno; rok = sada.addingTimeInterval(zaPisanje)
    }

    /// Lj, Nj i Dž su posebna slova: „Ljubljana” ne važi za L.
    static func pocinje(_ rec: String, _ slovo: String) -> Bool {
        let r = rec.trimmingCharacters(in: .whitespaces).lowercased()
        return r.count > 1 && r.hasPrefix(slovo) && !["lj", "nj", "dž"].contains { r.hasPrefix($0) }
    }
    /// Bez kvačica, jer nemaju svi srpsku tastaturu.
    private static func isto(_ s: String) -> String { s.lowercased().folding(options: .diacriticInsensitive, locale: nil).filter(\.isLetter) }
    func uRecniku(_ m: Int, _ k: Int) -> Bool { let o = Self.isto(odgovori[m]![k]); return Self.recnik[kategorije[k]]?.contains { Self.isto($0) == o } == true }
    /// Reč iz rečnika ne može da se ospori; ostale obara više od pola ostalih igrača.
    func vazi(_ m: Int, _ k: Int) -> Bool {
        Self.pocinje(odgovori[m]![k], slovo) && (uRecniku(m, k) || (osporeno["\(m)-\(k)"]?.count ?? 0) * 2 <= mesta.count - 1)
    }
    /// Jedini u kategoriji 15, svoj odgovor 10, isti kao tuđi 5.
    func poeni(_ m: Int) -> [Int] {
        kategorije.indices.map { k in
            guard vazi(m, k) else { return 0 }
            let ostali = mesta.filter { $0 != m && vazi($0, k) }
            return ostali.isEmpty ? 15 : ostali.contains { Self.isto(odgovori[$0]![k]) == Self.isto(odgovori[m]![k]) } ? 5 : 10
        }
    }

    /// Pisanje: tekstovi = svi odgovori, broj 1 = gotov, meta 1 = izašao iz aplikacije. Pregled: niz = [mesto, kategorija] menja osporavanje, broj 1 = spreman.
    mutating func primi(_ p: PotezDrustva, od mesto: Int, sada: Date) {
        guard mesta.contains(mesto) else { return }
        switch korak {
        case .pisanje:
            guard !gotovi.contains(mesto), let t = p.tekstovi, t.count == polja else { return }
            odgovori[mesto] = t.map { String($0.trimmingCharacters(in: .whitespacesAndNewlines).prefix(30)) }
            if p.meta == 1 { izasli.append(mesto); gotovi.append(mesto) }
            else if p.broj == 1, odgovori[mesto]!.allSatisfy({ Self.pocinje($0, slovo) }) {
                gotovi.append(mesto); rok = min(rok!, sada.addingTimeInterval(Double(5 + polja)))
            }
            if gotovi.count == mesta.count { korak = .pregled; rok = sada.addingTimeInterval(zaPregled) }
        case .pregled:
            if let n = p.niz, n.count == 2, mesta.contains(n[0]), n[0] != mesto, kategorije.indices.contains(n[1]), !uRecniku(n[0], n[1]) {
                let k = "\(n[0])-\(n[1])"; var o = osporeno[k] ?? []
                if let i = o.firstIndex(of: mesto) { o.remove(at: i) } else { o.append(mesto) }; osporeno[k] = o
            } else if p.broj == 1, !spremni.contains(mesto) { spremni.append(mesto); if spremni.count == mesta.count { dalje(sada) } }
        case .kraj: break
        }
    }
    private mutating func dalje(_ sada: Date) {
        for m in mesta { ukupno[m]! += poeni(m).reduce(0, +) }
        krug += 1
        if preostala.isEmpty { korak = .kraj; rok = nil } else { pocni(sada) }
    }
    mutating func istek(sada: Date) { if korak == .pisanje { korak = .pregled; rok = sada.addingTimeInterval(zaPregled) } else if korak == .pregled { dalje(sada) } }

    func javno() -> Javno {
        let p = korak == .pregled
        return Javno(korak: korak, faza: faza, rok: rok, krug: krug, slovo: slovo, kategorije: kategorije, gotovi: gotovi, izasli: izasli, odgovori: p ? odgovori : [:], osporeno: p ? osporeno : [:],
                     poznato: p ? mesta.flatMap { m in kategorije.indices.filter { uRecniku(m, $0) }.map { "\(m)-\($0)" } } : [], poeni: p ? Dictionary(uniqueKeysWithValues: mesta.map { ($0, poeni($0)) }) : [:], ukupno: ukupno, spremni: spremni)
    }
    func tajno(_ mesto: Int) -> Tajno? { nil }

    func bot(_ mesto: Int, _ r: inout Slucajno) -> PotezDrustva? {
        if korak == .pregled { return spremni.contains(mesto) ? nil : PotezDrustva(broj: 1) }
        guard korak == .pisanje, !gotovi.contains(mesto) else { return nil }
        // Računar popunjava po jedno polje, pa ponekad neko i preskoči.
        var o = odgovori[mesto]!
        guard let k = o.firstIndex(of: "") else { return PotezDrustva(broj: 1, tekstovi: o) }
        guard r.sledeci() < 0.22 else { return nil }
        let izbor = Self.recnik[kategorije[k]]!.filter { Self.pocinje($0, slovo) }
        guard !izbor.isEmpty else { return nil }
        o[k] = izbor[Int(r.sledeci() * Double(izbor.count))]
        return PotezDrustva(tekstovi: o)
    }
}
