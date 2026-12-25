import Foundation

/// Žurka: domaćinov telefon (ili TV) pokazuje pitanje i ne igra, ostali odgovaraju sa svog telefona, i iz pregledača bez aplikacije.
/// Veb gost (src/app/zurka) čita ovaj `Javno`, pa se imena polja ne menjaju bez izmene na vebu.
struct Zurka: DrustvenaIgra {
    enum Korak: String, Codable { case pitanje, odgovor, kraj }
    struct Javno: Codable, Equatable {
        var korak: Korak; var faza: String; var rok: Date?; var broj: Int; var ukupno: Int; var pitanje: String; var opcije: [String]
        var tacan: Int?; var glasovi: [Int]; var odgovorili: [Int]; var dobitak: [Int: Int]; var poeni: [Int: Int]; var niz: [Int: Int]
    }
    struct Tajno: Codable, Equatable {}
    static let pitanja = 10, zaPitanje = 20.0

    let mesta: [Int]
    var igraci: [Int] { Array(mesta.dropFirst()) }
    private(set) var korak = Korak.pitanje, broj = 0, odgovori: [Int: Int] = [:], dobitak: [Int: Int] = [:], poeni: [Int: Int], rok: Date?
    /// Koliko je tačnih zaredom.
    private(set) var niz: [Int: Int] = [:]
    private var spisak: [DrustvoPitanja.Pitanje] = [], brzina: [Int: Double] = [:]
    var gotovo: Bool { korak == .kraj }
    var faza: String { "\(korak.rawValue)-\(broj)" }

    init(mesta: [Int], seme: UInt32, sada: Date) {
        self.mesta = mesta; poeni = Dictionary(uniqueKeysWithValues: mesta.dropFirst().map { ($0, 0) })
        var r = Slucajno(seme: seme)
        while spisak.count < Self.pitanja, let p = DrustvoPitanja.jedno(&r) { if !spisak.contains(where: { $0.tekst == p.tekst }) { spisak.append(p) } }
        rok = sada.addingTimeInterval(Self.zaPitanje)
    }
    mutating func primi(_ p: PotezDrustva, od mesto: Int, sada: Date) {
        if korak == .odgovor, mesto == mesta[0], p.broj == -1 { dalje(sada); return }
        guard korak == .pitanje, igraci.contains(mesto), odgovori[mesto] == nil, let b = p.broj, spisak[broj].opcije.indices.contains(b) else { return }
        odgovori[mesto] = b; brzina[mesto] = max(0, rok!.timeIntervalSince(sada) / Self.zaPitanje)
        if odgovori.count == igraci.count { oceni(sada) }
    }
    /// Tačno nosi 500, do još 500 za brzinu, i 100 kad je bar treće zaredom.
    private mutating func oceni(_ sada: Date) {
        dobitak = [:]
        for m in igraci {
            let t = odgovori[m] == spisak[broj].tacan
            niz[m] = t ? (niz[m] ?? 0) + 1 : 0
            dobitak[m] = t ? 500 + Int(500 * (brzina[m] ?? 0)) + (niz[m]! >= 3 ? 100 : 0) : 0
            poeni[m]! += dobitak[m]!
        }
        korak = .odgovor; rok = sada.addingTimeInterval(9)
    }
    private mutating func dalje(_ sada: Date) {
        if broj + 1 == spisak.count { korak = .kraj; rok = nil; return }
        broj += 1; odgovori = [:]; brzina = [:]; korak = .pitanje; rok = sada.addingTimeInterval(Self.zaPitanje)
    }
    mutating func istek(sada: Date) { if korak == .pitanje { oceni(sada) } else if korak == .odgovor { dalje(sada) } }
    func javno() -> Javno {
        let p = spisak[broj], o = korak == .odgovor
        return Javno(korak: korak, faza: faza, rok: rok, broj: broj + 1, ukupno: spisak.count, pitanje: p.tekst, opcije: p.opcije, tacan: o ? p.tacan : nil,
                     glasovi: o ? p.opcije.indices.map { i in odgovori.values.filter { $0 == i }.count } : [], odgovorili: odgovori.keys.sorted(), dobitak: o ? dobitak : [:], poeni: poeni, niz: niz)
    }
    func tajno(_ mesto: Int) -> Tajno? { nil }
    func bot(_ mesto: Int, _ r: inout Slucajno) -> PotezDrustva? {
        guard korak == .pitanje, igraci.contains(mesto), odgovori[mesto] == nil, r.sledeci() < 0.4 else { return nil }
        return PotezDrustva(broj: r.sledeci() < 0.55 ? spisak[broj].tacan : Int(r.sledeci() * Double(spisak[broj].opcije.count)))
    }
}
