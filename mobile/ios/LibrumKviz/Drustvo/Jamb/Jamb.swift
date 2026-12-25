import Foundation

/// Jamb u kome svi igraju istovremeno, svako svoj listić na svom telefonu, pa niko ne čeka red.
/// shortcut: kocke baca telefon igrača, a domaćin proverava samo pravila upisa; za takmičenje sa nagradama bacanje mora na server.
struct Jamb: DrustvenaIgra {
    enum Polje: Int, Codable, CaseIterable { case jedinice, dvojke, trojke, cetvorke, petice, sestice, maksimum, minimum, kenta, triling, ful, poker, jamb }
    enum Kolona: Int, Codable, CaseIterable { case dole, slobodno, gore, najava }

    /// Listić: kolona pa polje; nil = prazno.
    struct Listic: Codable, Equatable {
        var k: [[Int?]] = Array(repeating: Array(repeating: nil, count: 13), count: 4)
        var popunjeno: Int { k.joined().filter { $0 != nil }.count }

        func sme(_ kol: Kolona, _ p: Polje) -> Bool {
            let c = k[kol.rawValue]
            guard c[p.rawValue] == nil else { return false }
            switch kol {
            case .dole: return c.firstIndex { $0 == nil } == p.rawValue
            case .gore: return c.lastIndex { $0 == nil } == p.rawValue
            case .slobodno, .najava: return true
            }
        }
        /// Zbir gornjeg dela, sa 30 poena nagrade od 60 naviše.
        func gornji(_ i: Int) -> Int { let z = k[i][0...5].reduce(0) { $0 + ($1 ?? 0) }; return z >= 60 ? z + 30 : z }
        /// (Maksimum − minimum) puta broj jedinica.
        func srednji(_ i: Int) -> Int { guard let a = k[i][6], let b = k[i][7], let j = k[i][0] else { return 0 }; return max(0, a - b) * j }
        func donji(_ i: Int) -> Int { k[i][8...12].reduce(0) { $0 + ($1 ?? 0) } }
        var ukupno: Int { (0..<4).reduce(0) { $0 + gornji($1) + srednji($1) + donji($1) } }
    }

    struct Javno: Codable, Equatable { var listici: [Int: Listic]; var rok: Date?; var gotovo: Bool; var faza: String }
    struct Tajno: Codable, Equatable {}

    private(set) var listici: [Int: Listic]
    private(set) var rok: Date?
    private(set) var gotovo = false
    let faza = "igra"
    private enum CodingKeys: String, CodingKey { case listici, rok, gotovo }

    init(mesta: [Int], seme: UInt32, sada: Date) { listici = Dictionary(uniqueKeysWithValues: mesta.map { ($0, Listic()) }) }

    /// Poeni za kocke u polju; `bacanje` 1 do 3 utiče samo na kentu.
    static func poeni(_ p: Polje, _ kocke: [Int], bacanje: Int) -> Int {
        let z = kocke.reduce(0, +), b = (1...6).map { x in kocke.filter { $0 == x }.count }
        func isti(_ n: Int) -> Int? { (1...6).last { b[$0 - 1] >= n } }
        switch p {
        case .jedinice, .dvojke, .trojke, .cetvorke, .petice, .sestice: return b[p.rawValue] * (p.rawValue + 1)
        case .maksimum, .minimum: return z
        case .kenta: return b[1...4].allSatisfy { $0 == 1 } ? [66, 56, 46][min(3, max(1, bacanje)) - 1] : 0
        case .triling: return isti(3).map { $0 * 3 + 20 } ?? 0
        case .ful: return b.contains(3) && b.contains(2) ? z + 30 : 0
        case .poker: return isti(4).map { $0 * 4 + 40 } ?? 0
        case .jamb: return isti(5).map { $0 * 5 + 50 } ?? 0
        }
    }

    /// Upis: niz = [kolona, polje, bacanje, pet kocaka]. Poene računa domaćin.
    mutating func primi(_ p: PotezDrustva, od mesto: Int, sada: Date) {
        guard !gotovo, let n = p.niz, n.count == 8, let kol = Kolona(rawValue: n[0]), let pol = Polje(rawValue: n[1]), (1...3).contains(n[2]),
              n[3...].allSatisfy({ (1...6).contains($0) }), listici[mesto]?.sme(kol, pol) == true else { return }
        listici[mesto]!.k[kol.rawValue][pol.rawValue] = Self.poeni(pol, Array(n[3...]), bacanje: n[2])
        if listici.values.allSatisfy({ $0.popunjeno == 52 }) { gotovo = true; rok = nil }
        // Kad prvi završi, ostali imaju još pet minuta.
        else if rok == nil, listici[mesto]!.popunjeno == 52 { rok = sada.addingTimeInterval(300) }
    }
    mutating func istek(sada: Date) { gotovo = true; rok = nil }
    func javno() -> Javno { Javno(listici: listici, rok: rok, gotovo: gotovo, faza: faza) }
    func tajno(_ mesto: Int) -> Tajno? { Tajno() }

    /// Računar igra u korak sa najsporijim, da ne završi pre ljudi.
    func bot(_ mesto: Int, _ r: inout Slucajno) -> PotezDrustva? {
        guard !gotovo, let l = listici[mesto], l.popunjeno < 52, l.popunjeno <= listici.filter({ $0.key != mesto }).values.map(\.popunjeno).min() ?? 0 else { return nil }
        func baci() -> Int { 1 + Int(r.sledeci() * 6) }
        var k = (0..<5).map { _ in baci() }, bacanje = 1
        while bacanje < 3, Self.poeni(.kenta, k, bacanje: 1) == 0 {
            let cuva = (1...6).max { a, b in (k.filter { $0 == a }.count, a) < (k.filter { $0 == b }.count, b) }!
            if k.allSatisfy({ $0 == cuva }) { break }
            k = k.map { $0 == cuva ? $0 : baci() }; bacanje += 1
        }
        // Koliko upis vredi prema onome što se u tom polju obično dobije.
        let obicno: [Double] = [2.1, 4.2, 6.3, 8.4, 10.5, 12.6, 22, 11, 20, 24, 22, 14, 6]
        var izbor: (Double, Kolona, Polje)?
        for kol in Kolona.allCases { for p in Polje.allCases where l.sme(kol, p) {
            let x = Double(Self.poeni(p, k, bacanje: bacanje)), v = p == .minimum ? obicno[7] - x : (x - obicno[p.rawValue]) * (p.rawValue < 6 ? 1.4 : 1)
            if izbor == nil || v > izbor!.0 { izbor = (v, kol, p) }
        } }
        return izbor.map { PotezDrustva(niz: [$0.1.rawValue, $0.2.rawValue, bacanje] + k) }
    }
}
