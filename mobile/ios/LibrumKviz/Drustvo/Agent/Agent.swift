import Foundation

/// Dvostruki agent: dva tima traže svoje ljude među 25 reči. Kapiten zna ko je ko i sme da kaže samo jednu reč i broj.
struct Agent: DrustvenaIgra {
    /// 0 i 1 su timovi.
    static let prolaznik = 2, dvostruki = 3
    enum Korak: String, Codable { case nagovestaj, pogadjanje, kraj }
    struct Nagovestaj: Codable, Equatable { let tim: Int; let rec: String; let broj: Int }

    struct Javno: Codable, Equatable {
        var korak: Korak; var faza: String; var rok: Date?
        var reci: [String]; var otkriveno: [Int: Int]; var naPotezu: Int
        var timovi: [[Int]]; var kapiteni: [Int]; var ostalo: [Int]
        var nagovestaj: Nagovestaj?; var preostalo: Int
        /// Predložena reč i ko je predložio; drugi dodir je otkriva.
        var predlog: Int?; var predlozio: Int?
        var poslednja: Int?; var pobednik: Int?
        var svi: [Int]?
    }
    struct Tajno: Codable, Equatable { let boje: [Int] }

    let reci: [String], boje: [Int], teme: [String: [String]]
    let timovi: [[Int]], kapiteni: [Int]
    private(set) var korak = Korak.nagovestaj, naPotezu = 0, potez = 0
    private(set) var otkriveno: [Int: Int] = [:]
    private(set) var nagovestaj: Nagovestaj?, preostalo = 0, predlog: Int?, predlozio: Int?, poslednja: Int?, pobednik: Int?
    private var iskoriscene: [String] = []
    private(set) var rok: Date?
    var gotovo: Bool { korak == .kraj }
    /// Predlog ne menja fazu, pa dvoje iz tima mogu da biraju u isto vreme.
    var faza: String { "\(korak.rawValue)-\(potez)" }

    init(mesta: [Int], seme: UInt32, sada: Date) {
        var r = Slucajno(seme: seme), izbor: [String] = [], t: [String: [String]] = [:]
        // Šest tema po nekoliko reči, da kapiten ima šta da poveže.
        for (ime, sve) in r.promesaj(DrustvoReci.sve.teme.sorted { $0.key < $1.key }) where izbor.count < 25 {
            let nove = r.promesaj(sve).filter { !izbor.contains($0) }.prefix(min(4, 25 - izbor.count))
            izbor += nove; t[ime] = sve
        }
        reci = r.promesaj(izbor); teme = t
        boje = r.promesaj(Array(repeating: 0, count: 9) + Array(repeating: 1, count: 8) + Array(repeating: Self.prolaznik, count: 7) + [Self.dvostruki])
        let red = r.promesaj(mesta)
        timovi = [0, 1].map { p in red.enumerated().filter { $0.offset % 2 == p }.map(\.element) }
        kapiteni = timovi.map { $0[0] }
        rok = sada.addingTimeInterval(Self.zaNagovestaj)
    }
    static let zaNagovestaj = 90.0, zaPogadjanje = 75.0

    func tim(_ m: Int) -> Int { timovi[0].contains(m) ? 0 : 1 }
    func ostalo(_ t: Int) -> Int { boje.indices.filter { boje[$0] == t && otkriveno[$0] == nil }.count }

    /// Jedna reč, bez reči sa table i bez njenog dela, kao „more” za „primorje”.
    static func ispravan(_ t: String, tabla: [String]) -> Bool {
        let r = t.trimmingCharacters(in: .whitespaces).lowercased()
        return (2...20).contains(r.count) && r.allSatisfy(\.isLetter) && !tabla.contains { $0.lowercased().contains(r) || r.contains($0.lowercased()) }
    }
    private var naTabli: [String] { reci.indices.filter { otkriveno[$0] == nil }.map { reci[$0] } }

    mutating func primi(_ p: PotezDrustva, od mesto: Int, sada: Date) {
        guard !gotovo, timovi[naPotezu].contains(mesto) else { return }
        switch korak {
        case .nagovestaj:
            guard mesto == kapiteni[naPotezu], let t = p.tekst?.trimmingCharacters(in: .whitespaces), let b = p.broj, (1...9).contains(b), Self.ispravan(t, tabla: naTabli) else { return }
            nagovestaj = Nagovestaj(tim: naPotezu, rec: t, broj: b); iskoriscene.append(t); preostalo = b + 1
            korak = .pogadjanje; rok = sada.addingTimeInterval(Self.zaPogadjanje)
        case .pogadjanje:
            guard mesto != kapiteni[naPotezu] else { return }
            if p.meta == -1 { predaj(sada); return }
            guard let i = p.broj, reci.indices.contains(i), otkriveno[i] == nil else { return }
            if predlog == i { otkrij(i, sada) } else { predlog = i; predlozio = mesto }
        case .kraj: break
        }
    }

    private mutating func otkrij(_ i: Int, _ sada: Date) {
        otkriveno[i] = boje[i]; poslednja = i; predlog = nil; predlozio = nil; preostalo -= 1
        if boje[i] == Self.dvostruki { zavrsi(1 - naPotezu); return }
        for t in 0...1 where ostalo(t) == 0 { zavrsi(t); return }
        if boje[i] != naPotezu || preostalo == 0 { predaj(sada) } else { rok = sada.addingTimeInterval(Self.zaPogadjanje) }
    }
    private mutating func predaj(_ sada: Date) {
        naPotezu = 1 - naPotezu; potez += 1; korak = .nagovestaj; predlog = nil; predlozio = nil; preostalo = 0
        rok = sada.addingTimeInterval(Self.zaNagovestaj)
    }
    private mutating func zavrsi(_ t: Int) { pobednik = t; korak = .kraj; rok = nil; predlog = nil }
    mutating func istek(sada: Date) { predaj(sada) }

    func javno() -> Javno {
        Javno(korak: korak, faza: faza, rok: rok, reci: reci, otkriveno: otkriveno, naPotezu: naPotezu, timovi: timovi, kapiteni: kapiteni, ostalo: [ostalo(0), ostalo(1)],
              nagovestaj: nagovestaj, preostalo: preostalo, predlog: predlog, predlozio: predlozio, poslednja: poslednja, pobednik: pobednik, svi: gotovo ? boje : nil)
    }
    func tajno(_ mesto: Int) -> Tajno? { kapiteni.contains(mesto) ? Tajno(boje: boje) : nil }

    func bot(_ mesto: Int, _ r: inout Slucajno) -> PotezDrustva? {
        guard !gotovo, timovi[naPotezu].contains(mesto) else { return nil }
        func skrivene(_ t: Int) -> [Int] { reci.indices.filter { boje[$0] == t && otkriveno[$0] == nil } }
        if korak == .nagovestaj {
            guard mesto == kapiteni[naPotezu] else { return nil }
            // Tema u kojoj ima najviše svojih, a dvostrukog agenta nema.
            let moje = skrivene(naPotezu).map { reci[$0] }, crna = reci[boje.firstIndex(of: Self.dvostruki)!]
            let ocene = teme.filter { Self.ispravan($0.key, tabla: naTabli) && !iskoriscene.contains($0.key) && !$0.value.contains(crna) }
                .map { ($0.key, $0.value.filter(moje.contains).count) }.filter { $0.1 > 0 }.sorted { ($0.1, $0.0) > ($1.1, $1.0) }
            if let n = ocene.first { return PotezDrustva(broj: n.1, tekst: n.0) }
            // Sve teme su potrošene: opšta reč, tim pogađa napamet.
            return PotezDrustva(broj: 1, tekst: ["Slutnja", "Predosećaj", "Osećaj", "Hrabrost", "Sreća", "Prilika"][potez % 6])
        }
        guard mesto != kapiteni[naPotezu] else { return nil }
        if let p = predlog, predlozio != mesto || timovi[naPotezu].count == 2 { return PotezDrustva(broj: p) }
        guard predlog == nil else { return nil }
        if preostalo == 1, r.sledeci() < 0.75 { return PotezDrustva(meta: -1) }
        // Na poznatu temu bira njene reči; na tuđu reč pogađa kao osrednji saigrač.
        if let n = nagovestaj, let t = teme[n.rec], let i = reci.indices.first(where: { otkriveno[$0] == nil && t.contains(reci[$0]) }) { return PotezDrustva(broj: i) }
        let x = r.sledeci(), vrsta = x < 0.72 ? naPotezu : x < 0.88 ? Self.prolaznik : x < 0.98 ? 1 - naPotezu : Self.dvostruki
        let izbor = skrivene(vrsta).isEmpty ? skrivene(naPotezu) : skrivene(vrsta)
        return PotezDrustva(broj: izbor[Int(r.sledeci() * Double(izbor.count))])
    }
}
