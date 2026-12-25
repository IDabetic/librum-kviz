import Foundation

/// Ne ljuti se, čoveče: četiri figure, šestica izvodi i daje novo bacanje, tri pokušaja dok nema figure na stazi.
/// Naš dodatak: ko treba da bude izbačen dobija pitanje; tačan odgovor spasava figuru, a napadač staje iza nje.
/// U ruci su karte (dve na početku, najviše tri): igra se jedna pre bacanja, a nova stiže sa polja i kad te izbace.
/// Na stazi su dva portala i osam polja sa moćima; moć se troši i na polju osvane druga.
struct NeLjutiSe: DrustvenaIgra {
    enum Korak: String, Codable { case baci, pomeri, nema, pitanje, ishod, moc, karta, kraj }
    enum Moc: String, Codable, CaseIterable { case napred, nazad, stit, bacanje, zamena, pauza, znanje, karta, portal }
    enum Karta: String, Codable, CaseIterable { case dupla, biram, banana, munja, stit, led }
    static let portali = [5, 25]

    struct Javno: Codable, Equatable {
        var korak: Korak
        var faza: String
        var rok: Date?
        /// Mesto za stolom → boja (0 do 3), figure i redosled na cilju.
        var boje: [Int: Int]
        var figure: [Int: [Int]]
        var naPotezu: Int
        var kocka: Int?
        var bacanja: Int
        var mogu: [Int]
        var stigli: [Int]
        var pitanje: String?
        var opcije: [String]?
        var pitan: Int?
        var spasen: Bool?
        var izbaceno: [Int: Int]
        /// Polje na stazi → moć; koja se upravo koristi; figure sa štitom (mesto · 4 + figura).
        var moci: [Int: Moc]
        var aktivna: Moc?
        var aktivnoPolje: Int?
        var stitovi: Set<Int>
        /// Pitanje je sa polja znanja, a ne za spasavanje figure.
        var znanje: Bool
        var karata: [Int: Int]
        var odigrana: Karta?
        /// Koga je karta pogodila.
        var pogodjen: Int?
        var banane: [Int]
        var dupla: Bool
    }
    struct Tajno: Codable, Equatable { var karte: [Karta] }

    static let staza = 40, ucilju = 44
    static let potezSekundi = 25.0, pitanjeSekundi = 15.0

    private(set) var boje: [Int: Int]
    /// -1 u kućici, 0…39 pređeno od svog starta, 40…43 na cilju.
    private(set) var figure: [Int: [Int]]
    private(set) var korak = Korak.baci
    private(set) var rok: Date?
    private(set) var stigli: [Int] = []
    private var red: [Int]
    private var naPotezu: Int
    private var kocka: Int?
    private var pokusaja = 0
    private var bacanja = 0
    private var brojac = 0
    private var cekaPotez: (figura: Int, zrtva: Int, zrtvinaFigura: Int)? { get { ceka.map { ($0[0], $0[1], $0[2]) } } set { ceka = newValue.map { [$0.figura, $0.zrtva, $0.zrtvinaFigura] } } }
    private var ceka: [Int]?
    private var pitanje: DrustvoPitanja.Pitanje?
    private var spasen: Bool?
    private var izbaceno: [Int: Int] = [:]
    /// Ko dvaput ne odigra na vreme, dalje ga telefon vodi brže da ostali ne čekaju.
    private var propusti: [Int: Int] = [:]
    private(set) var moci: [Int: Moc] = [:]
    private(set) var stitovi: Set<Int> = []
    private var naMoci: Int?
    private(set) var karte: [Int: [Karta]] = [:]
    private(set) var banane: [Int: Int] = [:]
    private var odigrana: Karta?
    private var pogodjen: Int?
    private var igraoKartu = false
    private var puta = 1
    private var pauziraju: Set<Int> = []
    private var josJednom = false
    private var r: Slucajno

    init(mesta: [Int], seme: UInt32, sada: Date) {
        r = Slucajno(seme: seme)
        let sto = mesta.sorted()
        red = sto
        // Dvoje sede jedno naspram drugog.
        boje = Dictionary(uniqueKeysWithValues: sto.enumerated().map { ($1, sto.count == 2 ? $0 * 2 : $0) })
        figure = Dictionary(uniqueKeysWithValues: sto.map { ($0, [-1, -1, -1, -1]) })
        naPotezu = sto[Int(r.sledeci() * Double(sto.count))]
        for x in Self.portali { moci[x] = .portal }
        for m in sto { dajKartu(m); dajKartu(m) }
        for q in 0..<4 { for o in [3, 7] { moci[q * 10 + o] = novaMoc() } }
        naBacanje(sada)
    }

    /// Portal je stalan, pa se ne izvlači.
    private mutating func novaMoc() -> Moc { let m = Moc.allCases.filter { $0 != .portal }; return m[Int(r.sledeci() * Double(m.count))] }
    private mutating func dajKartu(_ m: Int) { if karte[m, default: []].count < 3 { karte[m, default: []].append(Karta.allCases[Int(r.sledeci() * Double(Karta.allCases.count))]) } }

    var faza: String { "\(korak.rawValue)\(brojac)" }
    var gotovo: Bool { korak == .kraj }

    /// Polje na stazi (0…39) za figuru, ili nil u kućici i na cilju.
    static func polje(boja: Int, _ p: Int) -> Int? { (0..<staza).contains(p) ? (p + boja * 10) % staza : nil }

    /// Figure koje mogu da se pomere za bačeni broj.
    func mogu(_ m: Int, _ k: Int) -> [Int] {
        let f = figure[m]!
        return f.indices.filter { i in
            let p = f[i], c = p < 0 ? 0 : p + k * puta
            if p < 0, k != 6 { return false }
            guard c < Self.ucilju, !f.contains(c) else { return false }
            // Na cilju se ne preskače.
            return !(p >= 0 && c >= Self.staza && f.contains { $0 >= Self.staza && $0 > p && $0 < c })
        }
    }

    mutating func primi(_ p: PotezDrustva, od mesto: Int, sada: Date) {
        switch korak {
        case .baci where mesto == naPotezu:
            propusti[mesto] = 0
            guard let t = p.tekst else { return baci(sada) }
            guard !igraoKartu, let k = Karta(rawValue: t), let i = karte[mesto]?.firstIndex(of: k), moze(k, mesto) else { return }
            if k == .biram { guard let b = p.broj, (1...6).contains(b) else { return }; karte[mesto]!.remove(at: i); igraoKartu = true; return baci(sada, broj: b) }
            karte[mesto]!.remove(at: i); igraoKartu = true
            odigraj(k, sada)
        case .pomeri where mesto == naPotezu:
            if let i = p.broj, mogu(mesto, kocka!).contains(i) { propusti[mesto] = 0; pomeri(i, sada) }
        case .pitanje where mesto == pitan:
            if let o = p.broj, let q = pitanje { odgovor(o == q.tacan, sada) }
        default: break
        }
    }

    mutating func istek(sada: Date) {
        switch korak {
        case .baci: propusti[naPotezu, default: 0] += 1; baci(sada)
        case .pomeri: pomeri(najbolja(naPotezu), sada)
        case .nema: sledeci(sada)
        case .pitanje: odgovor(false, sada)
        case .ishod: ceka == nil ? posleZnanja(sada) : izvrsi(sada)
        case .moc: primeni(sada)
        case .karta: naBacanje(sada)
        case .kraj: break
        }
    }

    private mutating func predji(_ k: Korak, _ sekundi: Double, _ sada: Date) { korak = k; brojac += 1; rok = sada.addingTimeInterval(sekundi) }

    private var pitan: Int? { ceka?[1] ?? (pitanje == nil ? nil : naPotezu) }

    private mutating func naBacanje(_ sada: Date) { kocka = nil; predji(.baci, propusti[naPotezu, default: 0] >= 2 ? 1 : Self.potezSekundi, sada) }

    /// Najdalja figura na stazi, sa njenim redom.
    private func najdalja(_ m: Int) -> Int? { figure[m]!.indices.filter { (0..<Self.staza).contains(figure[m]![$0]) }.max { figure[m]![$0] < figure[m]![$1] } }
    private var protivnici: [Int] { red.filter { $0 != naPotezu && !stigli.contains($0) } }
    private func poljeIza(_ m: Int) -> Int? {
        guard let i = najdalja(m), figure[m]![i] > 0, let q = Self.polje(boja: boje[m]!, figure[m]![i] - 1), q % 10 != 0, moci[q] == nil, banane[q] == nil, ko(na: q) == nil else { return nil }
        return q
    }

    /// Karta koja sad ne bi ništa uradila ne može da se potroši.
    func moze(_ k: Karta, _ m: Int) -> Bool {
        switch k {
        case .dupla, .biram, .led: true
        case .banana: poljeIza(m) != nil
        case .munja: protivnici.contains { najdalja($0) != nil }
        case .stit: najdalja(m).map { !stitovi.contains(m * 4 + $0) } ?? false
        }
    }

    private mutating func odigraj(_ k: Karta, _ sada: Date) {
        odigrana = k; pogodjen = nil
        switch k {
        case .dupla: puta = 2
        case .banana: if let q = poljeIza(naPotezu) { banane[q] = naPotezu }
        case .munja:
            // Pogađa figuru koja je najdalje odmakla.
            if let z = protivnici.filter({ najdalja($0) != nil }).max(by: { figure[$0]![najdalja($0)!] < figure[$1]![najdalja($1)!] }), let i = najdalja(z) {
                pogodjen = z
                if stitovi.remove(z * 4 + i) == nil { skoci(i, -6, igrac: z) }
            }
        case .stit: if let i = najdalja(naPotezu) { stitovi.insert(naPotezu * 4 + i) }
        case .led:
            var z = naPotezu
            repeat { z = red[(red.firstIndex(of: z)! + 1) % red.count] } while stigli.contains(z)
            pauziraju.insert(z); pogodjen = z
        case .biram: break
        }
        predji(.karta, 1.9, sada)
    }

    private mutating func baci(_ sada: Date, broj: Int? = nil) {
        let k = broj ?? 1 + Int(r.sledeci() * 6)
        kocka = k; bacanja += 1; pokusaja += 1; spasen = nil
        let m = mogu(naPotezu, k)
        // Jedina moguća figura krene sama, čim se kocka smiri.
        predji(m.isEmpty ? .nema : .pomeri, m.isEmpty ? 1.6 : m.count == 1 ? 1.3 : Self.potezSekundi, sada)
    }

    private mutating func pomeri(_ i: Int, _ sada: Date) {
        let p = figure[naPotezu]![i], c = p < 0 ? 0 : p + kocka! * puta
        if let polje = Self.polje(boja: boje[naPotezu]!, c), let (z, zf) = ko(na: polje), z != naPotezu {
            ceka = [i, z, zf]
            if stitovi.remove(z * 4 + zf) != nil { return odgovor(true, sada) }
            // Figura na sopstvenom startu se ne spasava pitanjem: polje mora da se oslobodi onome ko izlazi.
            if p >= 0, let q = DrustvoPitanja.jedno(&r) { pitanje = q; predji(.pitanje, Self.pitanjeSekundi, sada) } else { odgovor(false, sada) }
            return
        }
        figure[naPotezu]![i] = c
        stao(i, sada)
    }

    /// Posle svakog koraka: polje sa moći čeka da se vidi šta je, pa deluje.
    private mutating func stao(_ i: Int, _ sada: Date) {
        if let q = Self.polje(boja: boje[naPotezu]!, figure[naPotezu]![i]), moci[q] != nil || (banane[q] ?? naPotezu) != naPotezu { naMoci = i; predji(.moc, 1.7, sada) } else { posle(sada) }
    }

    private mutating func primeni(_ sada: Date) {
        guard let i = naMoci, let q = Self.polje(boja: boje[naPotezu]!, figure[naPotezu]![i]), let m = moci[q] else {
            // Banana: ko nagazi tuđu, klizi četiri nazad.
            if let i = naMoci, let q = Self.polje(boja: boje[naPotezu]!, figure[naPotezu]![i]), banane.removeValue(forKey: q) != nil { skoci(i, -4) }
            return posle(sada)
        }
        if m != .portal { moci[q] = novaMoc() }
        switch m {
        case .napred: skoci(i, 3)
        case .nazad: skoci(i, -3)
        case .stit: stitovi.insert(naPotezu * 4 + i)
        case .bacanje: josJednom = true
        case .zamena: if !zameni(i) { skoci(i, 3) }
        case .pauza: pauziraju.insert(naPotezu)
        case .karta: dajKartu(naPotezu)
        // Drugi portal je pola kruga dalje: ko je u prvoj polovini puta skače napred, ostali nazad.
        case .portal: skoci(i, figure[naPotezu]![i] < Self.staza / 2 ? 20 : -20)
        case .znanje:
            if let p = DrustvoPitanja.jedno(&r) { pitanje = p; return predji(.pitanje, Self.pitanjeSekundi, sada) }
        }
        posle(sada)
    }

    /// Polje znanja: tačno nosi pet napred, netačno tri nazad.
    private mutating func posleZnanja(_ sada: Date) {
        if let i = naMoci { skoci(i, spasen == true ? 5 : -3) }
        pitanje = nil
        posle(sada)
    }

    /// Skok po stazi, najdalje do poslednjeg polja pred ciljem. Protivnik na tom polju ispada, osim ako ima štit.
    private mutating func skoci(_ i: Int, _ za: Int, igrac: Int? = nil) {
        let m = igrac ?? naPotezu, p = figure[m]![i], ka = za > 0 ? -1 : 1
        var c = min(Self.staza - 1, max(0, p + za))
        while c != p, let (z, zf) = ko(na: Self.polje(boja: boje[m]!, c)!) {
            if z != m, stitovi.remove(z * 4 + zf) == nil { izbaci(z, zf); break }
            c += ka
        }
        figure[m]![i] = c
    }

    /// Zamena sa najbližim protivnikom ispred; niko ne sme da se vrati iza svog starta.
    private mutating func zameni(_ i: Int) -> Bool {
        let b = boje[naPotezu]!, p = figure[naPotezu]![i]
        for d in 1..<Self.staza where p + d < Self.staza {
            guard let (z, zf) = ko(na: Self.polje(boja: b, p + d)!), z != naPotezu, figure[z]![zf] >= d else { continue }
            figure[naPotezu]![i] = p + d; figure[z]![zf] -= d
            return true
        }
        return false
    }

    private mutating func izbaci(_ z: Int, _ zf: Int) { figure[z]![zf] = -1; stitovi.remove(z * 4 + zf); izbaceno[naPotezu, default: 0] += 1; josJednom = true; dajKartu(z) }

    private func ko(na polje: Int) -> (Int, Int)? {
        for m in red { for (i, p) in figure[m]!.enumerated() where Self.polje(boja: boje[m]!, p) == polje { return (m, i) } }
        return nil
    }

    private mutating func odgovor(_ tacno: Bool, _ sada: Date) { spasen = tacno; predji(.ishod, pitanje == nil ? 0.1 : 2.2, sada) }

    private mutating func izvrsi(_ sada: Date) {
        guard let c = ceka else { return }
        let i = c[0], z = c[1], zf = c[2], p = figure[naPotezu]![i], cilj = p < 0 ? 0 : p + kocka! * puta
        if spasen == true {
            // Napadač staje na prvo slobodno polje iza spasene figure, ili ostaje gde je bio.
            var q = cilj - 1
            while q > p, ko(na: Self.polje(boja: boje[naPotezu]!, q)!) != nil { q -= 1 }
            figure[naPotezu]![i] = max(q, p)
        } else {
            izbaci(z, zf)
            figure[naPotezu]![i] = cilj
        }
        ceka = nil; pitanje = nil
        // Kad je odbijen, stoji gde je stao; moć deluje samo posle punog poteza.
        spasen == true ? posle(sada) : stao(i, sada)
    }

    private mutating func posle(_ sada: Date) {
        naMoci = nil
        // Na cilju štit više ne treba.
        for i in 0..<4 where figure[naPotezu]![i] >= Self.staza { stitovi.remove(naPotezu * 4 + i) }
        defer { josJednom = false; puta = 1 }
        if !stigli.contains(naPotezu), figure[naPotezu]!.allSatisfy({ $0 >= Self.staza }) {
            stigli.append(naPotezu)
            if stigli.count >= red.count - 1 {
                stigli += red.filter { !stigli.contains($0) }
                korak = .kraj; brojac += 1; rok = nil
                return
            }
        }
        if kocka == 6 || josJednom, !stigli.contains(naPotezu) { pokusaja = 3; naBacanje(sada) } else { sledeci(sada) }
    }

    private mutating func sledeci(_ sada: Date) {
        // Tri pokušaja dok ništa ne može da krene bez šestice.
        let zatvoren = figure[naPotezu]!.allSatisfy { $0 < 0 || $0 >= Self.staza }
        if korak == .nema, zatvoren, pokusaja < 3 { return naBacanje(sada) }
        pokusaja = 0; igraoKartu = false; puta = 1; odigrana = nil; pogodjen = nil
        repeat { naPotezu = red[(red.firstIndex(of: naPotezu)! + 1) % red.count] } while stigli.contains(naPotezu) || pauziraju.remove(naPotezu) != nil
        naBacanje(sada)
    }

    /// Izbacivanje, pa cilj, pa izlazak, pa najdalja figura.
    private func najbolja(_ m: Int) -> Int {
        let k = kocka ?? 1
        func vredi(_ i: Int) -> Int {
            let p = figure[m]![i], c = p < 0 ? 0 : p + k * puta
            if let q = Self.polje(boja: boje[m]!, c), let (z, _) = ko(na: q), z != m { return 1000 + c }
            let moc = Self.polje(boja: boje[m]!, c).flatMap { moci[$0] }
            return c >= Self.staza ? 500 : p < 0 ? 400 : p == 0 ? 300 : c + (moc == nil ? 0 : moc == .nazad || moc == .pauza ? -30 : 60)
        }
        return mogu(m, k).max { vredi($0) < vredi($1) } ?? 0
    }

    func javno() -> Javno {
        Javno(korak: korak, faza: faza, rok: rok, boje: boje, figure: figure, naPotezu: naPotezu, kocka: kocka, bacanja: bacanja, mogu: korak == .pomeri ? mogu(naPotezu, kocka!) : [],
              stigli: stigli, pitanje: pitanje?.tekst, opcije: pitanje?.opcije, pitan: pitan, spasen: korak == .ishod && pitanje != nil ? spasen : nil, izbaceno: izbaceno,
              moci: moci, aktivna: korak == .moc ? naMoci.flatMap { Self.polje(boja: boje[naPotezu]!, figure[naPotezu]![$0]) }.flatMap { moci[$0] } : nil,
              aktivnoPolje: korak == .moc ? naMoci.flatMap { Self.polje(boja: boje[naPotezu]!, figure[naPotezu]![$0]) } : nil, stitovi: stitovi, znanje: pitanje != nil && ceka == nil,
              karata: karte.mapValues(\.count), odigrana: korak == .karta ? odigrana : nil, pogodjen: korak == .karta ? pogodjen : nil, banane: banane.keys.sorted(), dupla: puta == 2)
    }
    func tajno(_ mesto: Int) -> Tajno? { Tajno(karte: karte[mesto] ?? []) }

    func bot(_ mesto: Int, _ r: inout Slucajno) -> PotezDrustva? {
        switch korak {
        case .baci where mesto == naPotezu:
            if !igraoKartu, r.sledeci() < 0.3, let k = karte[mesto]?.first(where: { moze($0, mesto) }) { PotezDrustva(broj: 6, tekst: k.rawValue) } else { PotezDrustva() }
        case .pomeri where mesto == naPotezu: PotezDrustva(broj: najbolja(mesto))
        case .pitanje where mesto == pitan: PotezDrustva(broj: r.sledeci() < 0.55 ? pitanje!.tacan : (pitanje!.tacan + 1) % 4)
        default: nil
        }
    }
}
