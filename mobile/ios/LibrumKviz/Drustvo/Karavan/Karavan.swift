import Foundation

/// Karavan: trgovci voze robu kroz kapiju i prijavljuju šta voze, a carinik bira koga pušta, a koga otvara.
struct Karavan: DrustvenaIgra {
    enum Roba: Int, Codable, CaseIterable, Equatable {
        case so, med, platno, vuna, svila, biber, zlato
        /// Zabranjena roba vredi više, ali se nikad ne prijavljuje.
        var zabranjena: Bool { rawValue >= 4 }
        var vredi: Int { [2, 3, 3, 4, 6, 7, 9][rawValue] }
        var kazna: Int { zabranjena ? 4 : 2 }
    }
    enum Korak: String, Codable { case pakovanje, pregled, ishod, kraj }
    struct Prijava: Codable, Equatable { var roba: Roba; var komada: Int; var mito: Int }
    struct Ishod: Codable, Equatable { var trgovac: Int; var otvoreno: Bool; var posteno: Bool; var tovar: [Roba]?; var oduzeto: [Roba]; var novac: Int }
    struct Trgovac: Codable, Equatable { var ruka: [Roba] = []; var novac = 20; var prodato: [Roba] = []; var tovar: [Roba] = []; var prijava: Prijava?; var spreman = false }
    struct Javno: Codable, Equatable {
        var korak: Korak; var faza: String; var rok: Date?; var krug: Int; var krugova: Int; var carinik: Int
        var novac: [Int: Int]; var spremni: [Int]
        /// Trgovac koji stoji na kapiji i njegova prijava.
        var naKapiji: Int?; var prijava: Prijava?; var red: [Int]; var ishod: Ishod?
        /// Na kraju: čija roba koliko vredi, i premije za najviše komada jedne robe.
        var prodato: [Int: [Roba]]; var premije: [Int: Int]; var ukupno: [Int: Int]
    }
    struct Tajno: Codable, Equatable { let ruka: [Roba]; let tovar: [Roba] }

    static let ruka = 6, najviseTovar = 4, premija = 5
    let mesta: [Int], krugova: Int
    private(set) var ljudi: [Int: Trgovac], korak = Korak.pakovanje, krug = 0, red: [Int] = [], ishod: Ishod?
    private(set) var rok: Date?
    private var r: Slucajno, potez = 0
    var gotovo: Bool { korak == .kraj }
    var faza: String { "\(korak.rawValue)-\(potez)" }
    var carinik: Int { mesta[krug % mesta.count] }

    init(mesta: [Int], seme: UInt32, sada: Date) {
        self.mesta = mesta; r = Slucajno(seme: seme); krugova = mesta.count <= 4 ? mesta.count * 2 : mesta.count
        ljudi = Dictionary(uniqueKeysWithValues: mesta.map { ($0, Trgovac()) })
        podeli(sada)
    }

    private mutating func podeli(_ sada: Date) {
        for m in mesta {
            // Oko dve trećine robe je dozvoljeno, a zlato je najređe.
            ljudi[m]!.ruka = (0..<Self.ruka).map { _ in let x = r.sledeci(); return x < 0.66 ? Roba(rawValue: Int(x / 0.66 * 4))! : x < 0.8 ? .svila : x < 0.92 ? .biber : .zlato }.sorted { $0.rawValue < $1.rawValue }
            ljudi[m]!.tovar = []; ljudi[m]!.prijava = nil; ljudi[m]!.spreman = m == carinik
        }
        korak = .pakovanje; potez += 1; ishod = nil; rok = sada.addingTimeInterval(60)
    }

    /// Pakovanje: niz = redni brojevi iz ruke, broj = prijavljena roba, meta = mito. Trgovac na kapiji: meta = novo, veće mito. Carinik: broj 1 pušta, 0 otvara.
    mutating func primi(_ p: PotezDrustva, od mesto: Int, sada: Date) {
        guard !gotovo, let ja = ljudi[mesto] else { return }
        switch korak {
        case .pakovanje:
            guard !ja.spreman, let n = p.niz, (1...Self.najviseTovar).contains(n.count), Set(n).count == n.count, n.allSatisfy(ja.ruka.indices.contains),
                  let q = p.broj.flatMap(Roba.init), !q.zabranjena, let mito = p.meta, (0...ja.novac).contains(mito) else { return }
            spakuj(mesto, n, q, mito); if ljudi.values.allSatisfy(\.spreman) { naKapiju(sada) }
        case .pregled:
            guard let t = red.first else { return }
            if mesto == t, let mito = p.meta, let stara = ja.prijava, mito > stara.mito, mito <= ja.novac { ljudi[t]!.prijava!.mito = mito; return }
            guard mesto == carinik, let b = p.broj, b == 0 || b == 1 else { return }
            presudi(t, otvori: b == 0, sada)
        case .ishod, .kraj: break
        }
    }
    private mutating func spakuj(_ m: Int, _ n: [Int], _ q: Roba, _ mito: Int) {
        ljudi[m]!.tovar = n.map { ljudi[m]!.ruka[$0] }; ljudi[m]!.prijava = Prijava(roba: q, komada: n.count, mito: mito); ljudi[m]!.spreman = true
    }
    private mutating func naKapiju(_ sada: Date) {
        let i = mesta.firstIndex(of: carinik)!
        red = (1..<mesta.count).map { mesta[(i + $0) % mesta.count] }; korak = .pregled; potez += 1; rok = sada.addingTimeInterval(40)
    }

    private mutating func presudi(_ t: Int, otvori: Bool, _ sada: Date) {
        let tr = ljudi[t]!, p = tr.prijava!, sporno = tr.tovar.filter { $0 != p.roba }, cisto = tr.tovar.filter { $0 == p.roba }
        if !otvori {
            // Šta je prošlo zna samo trgovac.
            ljudi[t]!.novac -= p.mito; ljudi[carinik]!.novac += p.mito; ljudi[t]!.prodato += tr.tovar
            ishod = Ishod(trgovac: t, otvoreno: false, posteno: true, tovar: nil, oduzeto: [], novac: p.mito)
        } else if sporno.isEmpty {
            let k = min(ljudi[carinik]!.novac, tr.tovar.count * 2)
            ljudi[carinik]!.novac -= k; ljudi[t]!.novac += k; ljudi[t]!.prodato += tr.tovar
            ishod = Ishod(trgovac: t, otvoreno: true, posteno: true, tovar: tr.tovar, oduzeto: [], novac: k)
        } else {
            let k = min(tr.novac, sporno.reduce(0) { $0 + $1.kazna })
            ljudi[t]!.novac -= k; ljudi[carinik]!.novac += k; ljudi[t]!.prodato += cisto
            ishod = Ishod(trgovac: t, otvoreno: true, posteno: false, tovar: tr.tovar, oduzeto: sporno, novac: k)
        }
        korak = .ishod; potez += 1; rok = sada.addingTimeInterval(otvori ? 6 : 4)
    }

    mutating func istek(sada: Date) {
        switch korak {
        case .pakovanje:
            for m in mesta where !ljudi[m]!.spreman {
                // Ko ne stigne, pošteno šalje robu koje ima najviše.
                let h = ljudi[m]!.ruka, q = Roba.allCases.filter { !$0.zabranjena }.max { a, b in h.filter { $0 == a }.count < h.filter { $0 == b }.count }!
                let n = Array(h.indices.filter { h[$0] == q }.prefix(Self.najviseTovar))
                spakuj(m, n.isEmpty ? [0] : n, q, 0)
            }
            naKapiju(sada)
        case .pregled: if let t = red.first { presudi(t, otvori: false, sada) }
        case .ishod:
            red.removeFirst(); ishod = nil
            if !red.isEmpty { korak = .pregled; potez += 1; rok = sada.addingTimeInterval(40); return }
            krug += 1
            if krug == krugova { korak = .kraj; potez += 1; rok = nil } else { podeli(sada) }
        case .kraj: break
        }
    }

    /// Premija onome ko je proveo najviše komada svake dozvoljene robe; kod izjednačenja je dobijaju svi.
    var premije: [Int: Int] {
        var o = Dictionary(uniqueKeysWithValues: mesta.map { ($0, 0) })
        for q in Roba.allCases where !q.zabranjena {
            let k = mesta.map { m in ljudi[m]!.prodato.filter { $0 == q }.count }, naj = k.max()!
            if naj > 0 { for (i, m) in mesta.enumerated() where k[i] == naj { o[m]! += Self.premija } }
        }
        return o
    }
    func ukupno(_ m: Int) -> Int { ljudi[m]!.novac + ljudi[m]!.prodato.reduce(0) { $0 + $1.vredi } + premije[m]! }

    func javno() -> Javno {
        Javno(korak: korak, faza: faza, rok: rok, krug: min(krug, krugova - 1), krugova: krugova, carinik: carinik, novac: ljudi.mapValues(\.novac), spremni: mesta.filter { ljudi[$0]!.spreman },
              naKapiji: korak == .pregled || korak == .ishod ? red.first : nil, prijava: korak == .pregled || korak == .ishod ? red.first.flatMap { ljudi[$0]!.prijava } : nil, red: korak == .pakovanje ? [] : red, ishod: ishod,
              prodato: gotovo ? ljudi.mapValues(\.prodato) : [:], premije: gotovo ? premije : [:], ukupno: gotovo ? Dictionary(uniqueKeysWithValues: mesta.map { ($0, ukupno($0)) }) : [:])
    }
    func tajno(_ mesto: Int) -> Tajno? { ljudi[mesto].map { Tajno(ruka: $0.ruka, tovar: $0.tovar) } }

    func bot(_ mesto: Int, _ r: inout Slucajno) -> PotezDrustva? {
        guard !gotovo, let ja = ljudi[mesto] else { return nil }
        if korak == .pakovanje, !ja.spreman {
            let h = ja.ruka, q = Roba.allCases.filter { !$0.zabranjena }.max { a, b in h.filter { $0 == a }.count < h.filter { $0 == b }.count }!
            let ciste = h.indices.filter { h[$0] == q }, sverc = h.indices.filter { h[$0].zabranjena }.sorted { h[$0].vredi > h[$1].vredi }
            if ciste.isEmpty || !sverc.isEmpty && r.sledeci() < 0.45 {
                let n = Array((sverc.prefix(1 + Int(r.sledeci() * 3)) + ciste).prefix(Self.najviseTovar))
                return PotezDrustva(meta: r.sledeci() < 0.6 ? min(ja.novac, 1 + Int(r.sledeci() * 5)) : 0, broj: q.rawValue, niz: n)
            }
            return PotezDrustva(meta: 0, broj: q.rawValue, niz: Array(ciste.prefix(Self.najviseTovar)))
        }
        if korak == .pregled, mesto == carinik, let t = red.first, let p = ljudi[t]!.prijava {
            // Veći tovar je sumnjiviji, a mito umiruje savest.
            let sumnja = 0.2 + Double(p.komada) * 0.1 - Double(p.mito) * 0.07
            return PotezDrustva(broj: r.sledeci() < sumnja ? 0 : 1)
        }
        return nil
    }
}
