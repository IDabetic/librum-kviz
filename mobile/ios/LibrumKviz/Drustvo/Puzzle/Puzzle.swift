import Foundation

/// Puzzle zajedno: prvu sliku slažu svi na istoj tabli, drugu svako na svojoj, ko pre. Posle svake pitanje ko ju je naslikao.
struct Puzzle: DrustvenaIgra {
    struct Slika: Codable, Equatable { let naziv: String; let slika: String; let ponude: [String]; let godina: String?; let muzej: String?; let tezina: String }
    enum Korak: String, Codable { case zajedno, trka, pitanje, kraj }
    struct Javno: Codable, Equatable {
        var korak: Korak; var faza: String; var rok: Date?; var slika: String; var naziv: String; var ponude: [String]
        /// Zajednička tabla, ili početni raspored trke.
        var tabla: [Int]; var napredak: [Int: Int]; var odgovorili: [Int]; var poeni: [Int: Int]; var prosla: [String]
    }
    struct Tajno: Codable, Equatable {}
    static let kolona = 4, redova = 5, komada = 20
    static let slike: [Slika] = (Bundle.main.url(forResource: "slikari", withExtension: "json", subdirectory: "igre").flatMap { try? Data(contentsOf: $0) }.flatMap { try? JSONDecoder().decode([Slika].self, from: $0) } ?? []).filter { $0.tezina == "lako" && $0.ponude.count == 4 }

    let mesta: [Int]
    private(set) var korak = Korak.zajedno, runda = 0, table: [Int: [Int]] = [:], poeni: [Int: Int], odgovori: [Int: Int] = [:], stigli: [Int] = [], rok: Date?
    private var izbor: [Slika], ponude: [[String]]
    private let pocetnaTrke: [Int]
    var gotovo: Bool { korak == .kraj }
    var faza: String { "\(korak.rawValue)-\(runda)" }
    private var slika: Slika { izbor[runda] }

    init(mesta: [Int], seme: UInt32, sada: Date) {
        var r = Slucajno(seme: seme)
        self.mesta = mesta; poeni = Dictionary(uniqueKeysWithValues: mesta.map { ($0, 0) })
        izbor = Array(r.promesaj(Self.slike).prefix(2)); ponude = izbor.map { r.promesaj($0.ponude) }
        let prva = Self.izmesaj(&r), druga = Self.izmesaj(&r)
        table = [-1: prva]; pocetnaTrke = druga; for m in mesta { table[m] = druga }
        rok = sada.addingTimeInterval(150)
    }
    /// Nijedan komad ne kreće sa svog mesta.
    private static func izmesaj(_ r: inout Slucajno) -> [Int] { var t: [Int]; repeat { t = r.promesaj(Array(0..<komada)) } while t.indices.contains { t[$0] == $0 }; return t }
    static func nameseno(_ t: [Int]) -> Int { t.indices.filter { t[$0] == $0 }.count }
    /// Namešten komad više ne može da se pomeri.
    static func zameni(_ t: inout [Int], _ a: Int, _ b: Int) -> Bool {
        guard t.indices.contains(a), t.indices.contains(b), a != b, t[a] != a, t[b] != b else { return false }
        t.swapAt(a, b); return true
    }

    /// Zajedno: niz = dva mesta. Trka: niz = ceo raspored igrača. Pitanje: broj = ponuda.
    mutating func primi(_ p: PotezDrustva, od mesto: Int, sada: Date) {
        guard mesta.contains(mesto) else { return }
        switch korak {
        case .zajedno:
            guard let n = p.niz, n.count == 2 else { return }
            let pre = Self.nameseno(table[-1]!)
            guard Self.zameni(&table[-1]!, n[0], n[1]) else { return }
            let posle = Self.nameseno(table[-1]!); poeni[mesto]! += (posle - pre) * 10
            if posle == Self.komada { pitaj(sada) }
        case .trka:
            guard !stigli.contains(mesto), let n = p.niz, n.sorted() == Array(0..<Self.komada) else { return }
            table[mesto] = n
            if Self.nameseno(n) == Self.komada {
                poeni[mesto]! += [100, 80, 60][min(stigli.count, 2)]; stigli.append(mesto)
                if stigli.count == mesta.count { pitaj(sada) } else { rok = min(rok!, sada.addingTimeInterval(30)) }
            }
        case .pitanje:
            guard odgovori[mesto] == nil, let b = p.broj, slika.ponude.indices.contains(b) else { return }
            odgovori[mesto] = b
            if odgovori.count == mesta.count { oceni(sada) }
        case .kraj: break
        }
    }
    private mutating func pitaj(_ sada: Date) {
        // Ko nije stigao u trci dobija poen po nameštenom komadu.
        if korak == .trka { for m in mesta where !stigli.contains(m) { poeni[m]! += Self.nameseno(table[m]!) } }
        korak = .pitanje; odgovori = [:]; rok = sada.addingTimeInterval(20)
    }
    private mutating func oceni(_ sada: Date) {
        for (m, b) in odgovori where ponude[runda][b] == slika.ponude[0] { poeni[m]! += 50 }
        if runda == 0 { runda = 1; korak = .trka; rok = sada.addingTimeInterval(180) } else { korak = .kraj; rok = nil }
    }
    mutating func istek(sada: Date) { if korak == .pitanje { oceni(sada) } else if korak != .kraj { pitaj(sada) } }

    func javno() -> Javno {
        let kraj = korak == .kraj, prosle = izbor.prefix(kraj ? 2 : runda)
        return Javno(korak: korak, faza: faza, rok: rok, slika: slika.slika, naziv: slika.naziv, ponude: korak == .pitanje ? ponude[runda] : [], tabla: korak == .zajedno ? table[-1]! : pocetnaTrke,
                     napredak: korak == .trka ? table.filter { $0.key >= 0 }.mapValues(Self.nameseno) : [:], odgovorili: odgovori.keys.sorted(), poeni: poeni, prosla: prosle.last.map { [$0.naziv, $0.ponude[0], $0.godina ?? "", $0.muzej ?? ""] } ?? [])
    }
    func tajno(_ mesto: Int) -> Tajno? { nil }
    func bot(_ mesto: Int, _ r: inout Slucajno) -> PotezDrustva? {
        switch korak {
        case .zajedno, .trka:
            guard korak == .zajedno || !stigli.contains(mesto), r.sledeci() < (korak == .zajedno ? 0.12 : 0.3) else { return nil }
            var t = table[korak == .zajedno ? -1 : mesto]!
            guard let a = t.indices.first(where: { t[$0] != $0 }) else { return nil }
            let b = t[a]
            if korak == .zajedno { return PotezDrustva(niz: [a, b]) }
            t.swapAt(a, b); return PotezDrustva(niz: t)
        case .pitanje: return odgovori[mesto] == nil ? PotezDrustva(broj: r.sledeci() < 0.5 ? ponude[runda].firstIndex(of: slika.ponude[0])! : Int(r.sledeci() * 4)) : nil
        case .kraj: return nil
        }
    }
}
