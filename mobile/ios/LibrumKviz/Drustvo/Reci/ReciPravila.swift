import Foundation

/// Lažno značenje: svi izmišljaju šta znači retka reč, pa traže pravo značenje među lažnim.
struct LaznoZnacenje: DrustvenaIgra {
    enum Korak: String, Codable { case pisanje, glasanje, otkrice, kraj }
    struct Opcija: Codable, Equatable { let tekst: String; let autori: [Int]; let prava: Bool }
    struct Javno: Codable, Equatable {
        var korak: Korak; var faza: String; var rok: Date?; var krug: Int; var rec: String; var spremni: [Int]; var opcije: [String]
        var otkrivene: [Opcija]; var glasovi: [Int: Int]; var znali: [Int]; var dobitak: [Int: Int]; var poeni: [Int: Int]
    }
    struct Tajno: Codable, Equatable { let mojaOpcija: Int? }
    static let krugova = 6, najduze = 80

    let mesta: [Int]
    private(set) var korak = Korak.pisanje, krug = 0, rec = "", znacenje = "", napisano: [Int: String] = [:], opcije: [Opcija] = [], glasovi: [Int: Int] = [:], znali: [Int] = [], dobitak: [Int: Int] = [:], poeni: [Int: Int], rok: Date?
    private var r: Slucajno, bile: [String] = []
    var gotovo: Bool { korak == .kraj }
    var faza: String { "\(korak.rawValue)-\(krug)" }

    init(mesta: [Int], seme: UInt32, sada: Date) { self.mesta = mesta; r = Slucajno(seme: seme); poeni = Dictionary(uniqueKeysWithValues: mesta.map { ($0, 0) }); pocni(sada) }
    private mutating func pocni(_ sada: Date) {
        let z = DrustvoReci.znacenja; var i = Int(r.sledeci() * Double(z.count))
        while bile.contains(z[i].rec) || z[i].znacenje.count > Self.najduze { i = (i + 1) % z.count }
        (rec, znacenje) = z[i]; bile.append(rec); napisano = [:]; opcije = []; glasovi = [:]; znali = []; dobitak = [:]; korak = .pisanje; rok = sada.addingTimeInterval(60)
    }
    private static func isto(_ a: String) -> String { a.lowercased().filter(\.isLetter) }

    mutating func primi(_ p: PotezDrustva, od mesto: Int, sada: Date) {
        guard mesta.contains(mesto) else { return }
        if korak == .pisanje, napisano[mesto] == nil, let t = p.tekst?.trimmingCharacters(in: .whitespacesAndNewlines), t.count > 2 {
            napisano[mesto] = String(t.prefix(Self.najduze)); if napisano.count == mesta.count { naGlasanje(sada) }
        } else if korak == .glasanje, glasovi[mesto] == nil, let b = p.broj, opcije.indices.contains(b), !opcije[b].autori.contains(mesto) {
            glasovi[mesto] = b; if glasovi.count == mesta.count { otkrij(sada) }
        }
    }
    private mutating func naGlasanje(_ sada: Date) {
        // Ko je napisao pravo značenje dobija poene odmah, a isti tekstovi se spajaju.
        znali = mesta.filter { napisano[$0].map(Self.isto) == Self.isto(znacenje) }
        var lazne: [Opcija] = []
        for m in mesta where !znali.contains(m) {
            guard let t = napisano[m] else { continue }
            if let i = lazne.firstIndex(where: { Self.isto($0.tekst) == Self.isto(t) }) { lazne[i] = Opcija(tekst: lazne[i].tekst, autori: lazne[i].autori + [m], prava: false) } else { lazne.append(Opcija(tekst: t, autori: [m], prava: false)) }
        }
        // Bar tri ponude, i kad neko ne stigne da napiše.
        while lazne.count < 2 { let z = DrustvoReci.znacenja[Int(r.sledeci() * Double(DrustvoReci.znacenja.count))]; if z.rec != rec { lazne.append(Opcija(tekst: z.znacenje, autori: [], prava: false)) } }
        opcije = r.promesaj(lazne + [Opcija(tekst: znacenje, autori: [], prava: true)]); korak = .glasanje; rok = sada.addingTimeInterval(35)
    }
    private mutating func otkrij(_ sada: Date) {
        for m in mesta { dobitak[m] = znali.contains(m) ? 2 : 0 }
        for (m, g) in glasovi { if opcije[g].prava { dobitak[m]! += 2 } else { for a in opcije[g].autori { dobitak[a]! += 1 } } }
        for m in mesta { poeni[m]! += dobitak[m]! }
        korak = .otkrice; rok = sada.addingTimeInterval(12)
    }
    mutating func istek(sada: Date) {
        switch korak {
        case .pisanje: naGlasanje(sada)
        case .glasanje: otkrij(sada)
        case .otkrice: krug += 1; if krug == Self.krugova { korak = .kraj; rok = nil } else { pocni(sada) }
        case .kraj: break
        }
    }
    func javno() -> Javno {
        Javno(korak: korak, faza: faza, rok: rok, krug: krug, rec: rec, spremni: korak == .pisanje ? napisano.keys.sorted() : korak == .glasanje ? glasovi.keys.sorted() : [], opcije: opcije.map(\.tekst),
              otkrivene: korak == .otkrice ? opcije : [], glasovi: korak == .otkrice ? glasovi : [:], znali: korak == .otkrice ? znali : [], dobitak: korak == .otkrice ? dobitak : [:], poeni: poeni)
    }
    func tajno(_ mesto: Int) -> Tajno? { Tajno(mojaOpcija: korak == .glasanje ? opcije.firstIndex { $0.autori.contains(mesto) } : nil) }
    func bot(_ mesto: Int, _ r: inout Slucajno) -> PotezDrustva? {
        if korak == .pisanje, napisano[mesto] == nil { return PotezDrustva(tekst: DrustvoReci.znacenja[Int(r.sledeci() * Double(DrustvoReci.znacenja.count))].znacenje) }
        if korak == .glasanje, glasovi[mesto] == nil {
            let moze = opcije.indices.filter { !opcije[$0].autori.contains(mesto) }
            return PotezDrustva(broj: r.sledeci() < 0.35 ? opcije.firstIndex { $0.prava }! : moze[Int(r.sledeci() * Double(moze.count))])
        }
        return nil
    }
}

/// Uljez: svi imaju istu reč osim jednog, i niko ne zna da li je baš on taj. Dva kruga nagoveštaja, pa glasanje.
struct Uljez: DrustvenaIgra {
    enum Korak: String, Codable { case nagovestaj, glasanje, otkrice, kraj }
    struct Trag: Codable, Equatable { let mesto: Int; let tekst: String }
    struct Javno: Codable, Equatable {
        var korak: Korak; var faza: String; var rok: Date?; var runda: Int; var naPotezu: Int?; var tragovi: [Trag]; var glasali: [Int]
        var uljez: Int?; var reci: [String]; var glasovi: [Int: Int]; var uhvacen: Bool; var poeni: [Int: Int]
    }
    struct Tajno: Codable, Equatable { let rec: String }
    static let rundi = 3

    let mesta: [Int]
    private(set) var korak = Korak.nagovestaj, runda = 0, uljez = 0, par = 0, zamena = false, tragovi: [Trag] = [], glasovi: [Int: Int] = [:], uhvacen = false, poeni: [Int: Int], rok: Date?
    private var red: [Int] = [], r: Slucajno, bili: [Int] = []
    var gotovo: Bool { korak == .kraj }
    var faza: String { "\(korak.rawValue)-\(runda)-\(tragovi.count)" }
    private var krugova: Int { mesta.count > 6 ? 1 : 2 }

    init(mesta: [Int], seme: UInt32, sada: Date) { self.mesta = mesta; r = Slucajno(seme: seme); poeni = Dictionary(uniqueKeysWithValues: mesta.map { ($0, 0) }); pocni(sada) }
    private mutating func pocni(_ sada: Date) {
        repeat { par = Int(r.sledeci() * Double(DrustvoReci.sve.parovi.count)) } while bili.contains(par)
        bili.append(par); zamena = r.sledeci() < 0.5; uljez = mesta[Int(r.sledeci() * Double(mesta.count))]; red = r.promesaj(mesta)
        tragovi = []; glasovi = [:]; uhvacen = false; korak = .nagovestaj; rok = sada.addingTimeInterval(30)
    }
    func rec(_ m: Int) -> String { DrustvoReci.sve.parovi[par][(m == uljez) != zamena ? 1 : 0] }
    private var naPotezu: Int? { korak == .nagovestaj ? red[tragovi.count % red.count] : nil }

    mutating func primi(_ p: PotezDrustva, od mesto: Int, sada: Date) {
        if korak == .nagovestaj, mesto == naPotezu, let t = p.tekst?.trimmingCharacters(in: .whitespacesAndNewlines), (2...24).contains(t.count), t.lowercased() != rec(mesto) { dodaj(Trag(mesto: mesto, tekst: t), sada) }
        else if korak == .glasanje, mesta.contains(mesto), let b = p.broj, b != mesto, mesta.contains(b), glasovi[mesto] == nil { glasovi[mesto] = b; if glasovi.count == mesta.count { presudi(sada) } }
    }
    private mutating func dodaj(_ t: Trag, _ sada: Date) {
        tragovi.append(t)
        if tragovi.count == red.count * krugova { korak = .glasanje; rok = sada.addingTimeInterval(75) } else { rok = sada.addingTimeInterval(30) }
    }
    private mutating func presudi(_ sada: Date) {
        let broj = Dictionary(grouping: glasovi.values) { $0 }.mapValues(\.count), naj = broj.values.max() ?? 0
        // Uhvaćen je samo ako je sam na vrhu.
        uhvacen = naj > 0 && broj.filter { $0.value == naj }.map(\.key) == [uljez]
        if uhvacen { for m in mesta where m != uljez { poeni[m]! += glasovi[m] == uljez ? 2 : 1 } } else { poeni[uljez]! += 3; for (m, g) in glasovi where g == uljez && m != uljez { poeni[m]! += 1 } }
        korak = .otkrice; rok = sada.addingTimeInterval(12)
    }
    mutating func istek(sada: Date) {
        switch korak {
        case .nagovestaj: dodaj(Trag(mesto: naPotezu!, tekst: ""), sada)
        case .glasanje: presudi(sada)
        case .otkrice: runda += 1; if runda == Self.rundi { korak = .kraj; rok = nil } else { pocni(sada) }
        case .kraj: break
        }
    }
    func javno() -> Javno {
        let o = korak == .otkrice
        return Javno(korak: korak, faza: faza, rok: rok, runda: min(runda, Self.rundi - 1), naPotezu: naPotezu, tragovi: tragovi, glasali: glasovi.keys.sorted(), uljez: o ? uljez : nil,
                     reci: o ? [rec(mesta.first { $0 != uljez }!), rec(uljez)] : [], glasovi: o ? glasovi : [:], uhvacen: o && uhvacen, poeni: poeni)
    }
    func tajno(_ mesto: Int) -> Tajno? { gotovo ? nil : Tajno(rec: rec(mesto)) }
    func bot(_ mesto: Int, _ r: inout Slucajno) -> PotezDrustva? {
        if mesto == naPotezu {
            let sve = DrustvoReci.sve.tragovi[par], nove = sve.filter { t in !tragovi.contains { $0.tekst.lowercased() == t } }, i = nove.isEmpty ? sve : nove
            return PotezDrustva(tekst: i[Int(r.sledeci() * Double(i.count))])
        }
        if korak == .glasanje, glasovi[mesto] == nil {
            let drugi = mesta.filter { $0 != mesto }
            return PotezDrustva(broj: mesto != uljez && r.sledeci() < 0.4 ? uljez : drugi[Int(r.sledeci() * Double(drugi.count))])
        }
        return nil
    }
}

/// Kaladont: nova reč počinje sa poslednja dva slova prethodne. Dvadeset sekundi po potezu, tri života.
struct Kaladont: DrustvenaIgra {
    struct Vagon: Codable, Equatable { let rec: String; let mesto: Int? }
    struct Javno: Codable, Equatable {
        var faza: String; var rok: Date?; var gotovo: Bool; var naPotezu: Int; var vagoni: [Vagon]; var ukupno: Int; var zivoti: [Int: Int]
        var odbijeno: String?; var izgubio: Int?; var redosled: [Int]; var znacenje: String?
    }
    struct Tajno: Codable, Equatable {}
    static let zaPotez = 20.0

    let mesta: [Int]
    private(set) var vagoni: [Vagon] = [], zivoti: [Int: Int], naPotezu: Int, odbijeno: String?, izgubio: Int?, ispali: [Int] = [], rok: Date?, potez = 0, gotovo = false
    private var r: Slucajno, bile: Set<String> = []
    var faza: String { "potez-\(potez)" }

    init(mesta: [Int], seme: UInt32, sada: Date) {
        self.mesta = mesta; r = Slucajno(seme: seme); zivoti = Dictionary(uniqueKeysWithValues: mesta.map { ($0, 3) }); naPotezu = mesta[0]
        novaRec(); rok = sada.addingTimeInterval(Self.zaPotez)
    }
    /// Voz kreće poznatom rečju na koju sigurno ima nastavka.
    private mutating func novaRec() {
        let sve = DrustvoReci.sve.teme.sorted { $0.key < $1.key }.flatMap(\.value).filter { !bile.contains($0) && (DrustvoReci.poPocetku[String($0.suffix(2))]?.count ?? 0) > 15 }
        let x = sve[Int(r.sledeci() * Double(sve.count))]; bile.insert(x); vagoni = [Vagon(rec: x, mesto: nil)]
    }
    var trazi: String { String(vagoni.last!.rec.suffix(2)) }

    mutating func primi(_ p: PotezDrustva, od mesto: Int, sada: Date) {
        guard !gotovo, mesto == naPotezu, let t = p.tekst?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(), !t.isEmpty else { return }
        guard t.count > 2, t.allSatisfy(\.isLetter) else { odbijeno = "Najmanje tri slova."; return }
        guard t.hasPrefix(trazi) else { odbijeno = "Mora da počne na „\(trazi)”."; return }
        guard !bile.contains(t) else { odbijeno = "„\(t)” je već bila."; return }
        guard DrustvoReci.postoji(t) else { odbijeno = "„\(t)” nije u rečniku."; return }
        bile.insert(t); vagoni.append(Vagon(rec: t, mesto: mesto)); odbijeno = nil; izgubio = nil; sledeci(sada)
    }
    private mutating func sledeci(_ sada: Date) {
        let i = mesta.firstIndex(of: naPotezu)!
        naPotezu = (1...mesta.count).map { mesta[(i + $0) % mesta.count] }.first { zivoti[$0]! > 0 }!
        potez += 1; rok = sada.addingTimeInterval(Self.zaPotez)
    }
    mutating func istek(sada: Date) {
        zivoti[naPotezu]! -= 1; izgubio = naPotezu; odbijeno = nil
        if zivoti[naPotezu] == 0 { ispali.append(naPotezu) }
        if mesta.count - ispali.count == 1 { gotovo = true; rok = nil; potez += 1; return }
        novaRec(); sledeci(sada)
    }
    func javno() -> Javno {
        Javno(faza: faza, rok: rok, gotovo: gotovo, naPotezu: naPotezu, vagoni: Array(vagoni.suffix(6)), ukupno: vagoni.count, zivoti: zivoti, odbijeno: odbijeno, izgubio: izgubio,
              redosled: gotovo ? mesta.filter { !ispali.contains($0) } + ispali.reversed() : [], znacenje: DrustvoReci.znacenje[vagoni.last!.rec])
    }
    func tajno(_ mesto: Int) -> Tajno? { nil }
    func bot(_ mesto: Int, _ r: inout Slucajno) -> PotezDrustva? {
        // Svaki šesti potez računaru „ništa ne pada na pamet”.
        guard !gotovo, mesto == naPotezu, (potez * 7 + mesto * 5) % 6 != 4 else { return nil }
        let moze = (DrustvoReci.poPocetku[trazi] ?? []).filter { !bile.contains($0) }
        guard !moze.isEmpty else { return nil }
        // Od nekoliko nasumičnih najkraća, jer su kratke reči poznatije.
        return PotezDrustva(tekst: (0..<6).map { _ in moze[Int(r.sledeci() * Double(moze.count))] }.min { $0.count < $1.count })
    }
}

/// Najduža reč: dvanaest slova pliva u supi, svi slažu u isto vreme.
struct NajduzaRec: DrustvenaIgra {
    enum Korak: String, Codable { case slaganje, rezultat, kraj }
    struct Javno: Codable, Equatable {
        var korak: Korak; var faza: String; var rok: Date?; var krug: Int; var slova: [String]; var spremni: [Int]
        var reci: [Int: String]; var vazi: [Int]; var dobitak: [Int: Int]; var najbolja: String; var znacenje: String?; var poeni: [Int: Int]
    }
    struct Tajno: Codable, Equatable {}
    static let krugova = 5

    let mesta: [Int]
    private(set) var korak = Korak.slaganje, krug = 0, slova: [String] = [], reci: [Int: String] = [:], dobitak: [Int: Int] = [:], poeni: [Int: Int], rok: Date?
    private var broj = 12
    /// Reči koje mogu da se slože, najduže prve; po njima igra računar i vidi se šta je moglo.
    private(set) var moguce: [String] = []
    private var r: Slucajno
    var gotovo: Bool { korak == .kraj }
    var faza: String { "\(korak.rawValue)-\(krug)" }

    init(mesta: [Int], seme: UInt32, sada: Date) { self.mesta = mesta; r = Slucajno(seme: seme); poeni = Dictionary(uniqueKeysWithValues: mesta.map { ($0, 0) }); pocni(sada) }
    private mutating func pocni(_ sada: Date) {
        // Slova po učestalosti u srpskom; bez duge reči se meša ponovo.
        let v = Array("aaaaaaiiiiieeeeeoooouu"), s = Array("nnnnrrrrsssstttjjjvvvkkkddmmmlllppzzgbbučšžćhc".filter { $0 != "u" })
        repeat {
            var x: [String] = []
            for i in 0..<broj { let izvor = i < broj * 5 / 12 ? v : s; var c = String(izvor[Int(r.sledeci() * Double(izvor.count))]); while x.filter({ $0 == c }).count > 1 { c = String(izvor[Int(r.sledeci() * Double(izvor.count))]) }; x.append(c) }
            slova = r.promesaj(x); moguce = Self.slozive(slova)
        } while (moguce.first?.count ?? 0) < broj / 2 + 1
        reci = [:]; dobitak = [:]; korak = .slaganje; rok = sada.addingTimeInterval(60)
    }
    mutating func podesi(_ n: Int, sada: Date) { broj = n; pocni(sada) }
    static func moze(_ rec: String, _ slova: [String]) -> Bool { var s = slova; for c in rec { guard let i = s.firstIndex(of: String(c)) else { return false }; s.remove(at: i) }; return true }
    /// Računar ih ne slaže; igrač sme, ako su u rečniku.
    private static let nezgodne = ["oral", "anal", "seks", "penis", "vagin", "porn", "kurv", "govn"]
    private static func slozive(_ slova: [String]) -> [String] {
        let skup = Set(slova.joined().unicodeScalars)
        return Array(RecnikReci.reci.filter { (4...12).contains($0.count) && $0.unicodeScalars.allSatisfy(skup.contains) && !nezgodne.contains(where: $0.contains) && moze($0, slova) }.sorted { ($0.count, $1) > ($1.count, $0) }.prefix(600))
    }
    func vazi(_ m: Int) -> Bool { reci[m].map { $0.count > 1 && Self.moze($0, slova) && DrustvoReci.postoji($0) } ?? false }

    mutating func primi(_ p: PotezDrustva, od mesto: Int, sada: Date) {
        guard korak == .slaganje, mesta.contains(mesto), reci[mesto] == nil, let t = p.tekst?.lowercased(), Self.moze(t, slova) else { return }
        reci[mesto] = t; if reci.count == mesta.count { saberi(sada) }
    }
    /// Slovo je poen, a najduža reč u krugu nosi još pet.
    private mutating func saberi(_ sada: Date) {
        let naj = mesta.filter(vazi).map { reci[$0]!.count }.max() ?? 0
        for m in mesta { let n = vazi(m) ? reci[m]!.count : 0; dobitak[m] = n + (n > 0 && n == naj ? 5 : 0); poeni[m]! += dobitak[m]! }
        korak = .rezultat; rok = sada.addingTimeInterval(12)
    }
    mutating func istek(sada: Date) {
        if korak == .slaganje { saberi(sada) } else if korak == .rezultat { krug += 1; if krug == Self.krugova { korak = .kraj; rok = nil } else { pocni(sada) } }
    }
    func javno() -> Javno {
        let o = korak == .rezultat, naj = moguce.first ?? ""
        return Javno(korak: korak, faza: faza, rok: rok, krug: min(krug, Self.krugova - 1), slova: slova, spremni: reci.keys.sorted(), reci: o ? reci : [:], vazi: o ? mesta.filter(vazi) : [], dobitak: o ? dobitak : [:],
                     najbolja: o ? naj : "", znacenje: o ? DrustvoReci.znacenje[naj] : nil, poeni: poeni)
    }
    func tajno(_ mesto: Int) -> Tajno? { nil }
    func bot(_ mesto: Int, _ r: inout Slucajno) -> PotezDrustva? {
        guard korak == .slaganje, reci[mesto] == nil, r.sledeci() < 0.12 else { return nil }
        return PotezDrustva(tekst: moguce[Int((0.05 + r.sledeci() * 0.95) * Double(moguce.count - 1))])
    }
}
