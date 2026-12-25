import Foundation

/// Mafija: telefon deli uloge, vodi noć i dan i broji glasove, pa niko ne mora da bude narator.
/// Noću SVI biraju nekoga (građanin svog sumnjivog), da se po dodirivanju telefona ne vidi ko ima ulogu.
struct Mafija: DrustvenaIgra {
    enum Uloga: String, Codable { case mafija, doktor, inspektor, gradjanin }
    enum Korak: String, Codable { case uloge, noc, jutro, razgovor, glasanje, presuda, kraj }

    /// Prst uperen u nekoga: šta se kaže.
    enum Rec: Int, Codable, CaseIterable { case laze, cist, cuti
        var tekst: String { switch self { case .laze: "laže"; case .cist: "nije mafija"; case .cuti: "nešto ćuti" } }
    }
    struct Prst: Codable, Equatable { let ko: Int; let koga: Int; let rec: Rec }

    struct Javno: Codable, Equatable {
        var korak: Korak
        var dan: Int
        var faza: String
        var rok: Date?
        var zivi: [Int]
        /// Ko je u ovoj fazi već odigrao (bez toga šta).
        var spremni: [Int]
        /// Noćna žrtva ili izglasani; nil = niko.
        var ispao: Int?
        /// Uloga izglasanog se otkriva, a na kraju sve.
        var uloge: [Int: Uloga]
        /// Danju: ko u koga trenutno pokazuje, najnoviji na kraju.
        var prsti: [Prst]
        /// Ko za koga glasa, uživo tokom glasanja i posle njega.
        var glasovi: [Int: Int]
        var pobedila: Uloga?
    }

    struct Tajno: Codable, Equatable {
        var uloga: Uloga
        /// Mafija zna svoje i vidi koga su izabrali.
        var saucesnici: [Int]
        var izbori: [Int: Int]
        /// Inspektor: koga je proverio i da li je mafija.
        var provere: [Int: Bool]
        var mojIzbor: Int?
        /// Doktor ne sme dvaput zaredom istog.
        var zabranjen: Int?
    }

    static let nocSekundi = 45.0, jutroSekundi = 8.0, razgovorSekundi = 180.0, glasanjeSekundi = 45.0, presudaSekundi = 8.0, ulogeSekundi = 60.0, predomisljajSekundi = 5.0

    private(set) var uloge: [Int: Uloga]
    private(set) var zivi: [Int]
    private(set) var korak = Korak.uloge
    private(set) var dan = 1
    private(set) var rok: Date?
    private var izbori: [Int: Int] = [:]
    private var glasovi: [Int: Int] = [:]
    private var spremni: Set<Int> = [], prsti: [Prst] = []
    /// Računar uzvraća prstom onome ko ga prozove, jednom dnevno.
    private var prozvan: [Int: Int] = [:], uzvratili: Set<Int> = []
    private var provere: [Int: Bool] = [:]
    private var spasen: Int?
    private var ispao: Int?
    private(set) var pobedila: Uloga?
    /// Prsti sa kraja razgovora: računar često glasa za najprozvanijeg.
    private var optuzbe: [Prst] = []
    private var r: Slucajno

    /// 4 do 6 igrača: jedan mafijaš, 7 do 9: dva, od 10: tri.
    static func mafijasa(_ n: Int) -> Int { n < 7 ? 1 : n < 10 ? 2 : 3 }

    init(mesta: [Int], seme: UInt32, sada: Date) {
        r = Slucajno(seme: seme)
        zivi = mesta.sorted()
        let m = Self.mafijasa(mesta.count)
        let podela = Array(repeating: Uloga.mafija, count: m) + [.doktor, .inspektor] + Array(repeating: .gradjanin, count: max(0, mesta.count - m - 2))
        uloge = Dictionary(uniqueKeysWithValues: zip(r.promesaj(zivi), podela))
        rok = sada.addingTimeInterval(Self.ulogeSekundi)
    }

    var faza: String { "\(korak.rawValue)\(dan)" }
    var gotovo: Bool { korak == .kraj }

    mutating func primi(_ p: PotezDrustva, od mesto: Int, sada: Date) {
        guard zivi.contains(mesto) else { return }
        switch korak {
        case .uloge:
            spremni.insert(mesto)
            if spremni.isSuperset(of: zivi) { noc(sada) }
        case .noc:
            guard let meta = p.meta, zivi.contains(meta), dozvoljeno(meta, za: mesto) else { return }
            izbori[mesto] = meta
            if izbori.count == zivi.count { svane(sada) }
        case .razgovor:
            if let meta = p.meta, let rec = p.broj.flatMap(Rec.init(rawValue:)) {
                guard zivi.contains(meta), meta != mesto else { return }
                prsti.removeAll { $0.ko == mesto }; prsti.append(Prst(ko: mesto, koga: meta, rec: rec)); prozvan[mesto] = nil
                if rec != .cist, uzvratili.insert(meta).inserted { prozvan[meta] = mesto }
                return
            }
            // Više od pola hoće da glasa: nema čekanja do kraja vremena.
            spremni.insert(mesto)
            if spremni.count * 2 > zivi.count { glasaj(sada) }
        case .glasanje:
            // Meta -1 = uzdržan.
            guard let meta = p.meta, meta == -1 || (zivi.contains(meta) && meta != mesto) else { return }
            izbori[mesto] = meta
            // Glasovi se vide, pa i poslednji sme da promeni nečije mišljenje.
            if izbori.count == zivi.count { rok = min(rok!, sada.addingTimeInterval(Self.predomisljajSekundi)) }
        case .jutro, .presuda, .kraj: return
        }
    }

    private func dozvoljeno(_ meta: Int, za mesto: Int) -> Bool {
        switch uloge[mesto] {
        case .mafija: uloge[meta] != .mafija
        case .doktor: meta != spasen
        default: meta != mesto
        }
    }

    mutating func istek(sada: Date) {
        switch korak {
        case .uloge: noc(sada)
        case .noc: svane(sada)
        case .jutro: if !proveriKraj() { predji(.razgovor, Self.razgovorSekundi, sada) }
        case .razgovor: glasaj(sada)
        case .glasanje: presudi(sada)
        case .presuda: if !proveriKraj() { dan += 1; noc(sada) }
        case .kraj: return
        }
    }

    private mutating func predji(_ k: Korak, _ sekundi: Double, _ sada: Date) {
        if k == .glasanje { optuzbe = prsti }; prsti = []
        korak = k; rok = sada.addingTimeInterval(sekundi); izbori = [:]; spremni = []; prozvan = [:]; uzvratili = []
    }
    private mutating func noc(_ sada: Date) { glasovi = [:]; ispao = nil; predji(.noc, Self.nocSekundi, sada) }
    private mutating func glasaj(_ sada: Date) { predji(.glasanje, Self.glasanjeSekundi, sada) }

    private mutating func svane(_ sada: Date) {
        let zrtva = najvise(izbori.filter { uloge[$0.key] == .mafija })
        let lek = izbori.first { uloge[$0.key] == .doktor }?.value
        if let i = izbori.first(where: { uloge[$0.key] == .inspektor }) { provere[i.value] = uloge[i.value] == .mafija }
        spasen = lek
        ispao = zrtva == lek ? nil : zrtva
        zivi.removeAll { $0 == ispao }
        predji(.jutro, Self.jutroSekundi, sada)
    }

    private mutating func presudi(_ sada: Date) {
        glasovi = izbori
        // Nerešeno ili većina uzdržana: niko ne ispada.
        let zbir = Dictionary(grouping: izbori.values, by: { $0 }).mapValues(\.count)
        let naj = zbir.values.max() ?? 0
        let prvi = zbir.filter { $0.value == naj }.map(\.key)
        ispao = prvi.count == 1 && prvi[0] >= 0 ? prvi[0] : nil
        zivi.removeAll { $0 == ispao }
        predji(.presuda, Self.presudaSekundi, sada)
    }

    /// Kod nerešenog izbora mafije odlučuje slučaj.
    private mutating func najvise(_ i: [Int: Int]) -> Int? {
        let zbir = Dictionary(grouping: i.values, by: { $0 }).mapValues(\.count)
        guard let naj = zbir.values.max() else { return nil }
        return r.promesaj(zbir.filter { $0.value == naj }.map(\.key).sorted()).first
    }

    private mutating func proveriKraj() -> Bool {
        let m = zivi.filter { uloge[$0] == .mafija }.count
        guard m == 0 || m * 2 >= zivi.count else { return false }
        pobedila = m == 0 ? .gradjanin : .mafija
        korak = .kraj; rok = nil
        return true
    }

    func javno() -> Javno {
        // Uloga noćne žrtve ostaje tajna do kraja; izglasanom se vidi odmah.
        let otkrivene = korak == .kraj ? uloge : korak == .presuda ? uloge.filter { $0.key == ispao } : [:]
        let gotovi = korak == .noc || korak == .glasanje ? Set(izbori.keys) : spremni
        return Javno(korak: korak, dan: dan, faza: faza, rok: rok, zivi: zivi, spremni: gotovi.sorted(), ispao: ispao, uloge: otkrivene,
                     prsti: korak == .razgovor ? prsti : [], glasovi: korak == .glasanje ? izbori : korak == .presuda ? glasovi : [:], pobedila: pobedila)
    }

    func tajno(_ mesto: Int) -> Tajno? {
        guard let u = uloge[mesto] else { return nil }
        let m = u == .mafija
        return Tajno(uloga: u, saucesnici: m ? uloge.filter { $0.value == .mafija && $0.key != mesto }.map(\.key).sorted() : [],
                     izbori: m && korak == .noc ? izbori.filter { uloge[$0.key] == .mafija } : [:],
                     provere: u == .inspektor ? provere : [:], mojIzbor: izbori[mesto], zabranjen: u == .doktor ? spasen : nil)
    }

    func bot(_ mesto: Int, _ r: inout Slucajno) -> PotezDrustva? {
        guard zivi.contains(mesto) else { return nil }
        switch korak {
        case .uloge: return spremni.contains(mesto) ? nil : PotezDrustva()
        case .razgovor:
            if let k = prozvan[mesto], zivi.contains(k) { return PotezDrustva(meta: k, broj: Rec.laze.rawValue) }
            if !prsti.contains(where: { $0.ko == mesto }) {
                if uloge[mesto] == .inspektor, let k = zivi.first(where: { provere[$0] == true }) { return PotezDrustva(meta: k, broj: Rec.laze.rawValue) }
                let mete = zivi.filter { $0 != mesto && !(uloge[mesto] == .mafija && uloge[$0] == .mafija) }
                return r.promesaj(mete).first.map { PotezDrustva(meta: $0, broj: Int(r.sledeci() * 3)) }
            }
            // Ne prekida razgovor: na glasanje ide tek za čovekom, ili sam kad je domaćin ispao.
            return spremni.contains(mesto) || (spremni.isEmpty && zivi.contains(0)) ? nil : PotezDrustva()
        case .noc, .glasanje:
            guard izbori[mesto] == nil else { return nil }
            var moguci = zivi.filter { korak == .noc ? dozvoljeno($0, za: mesto) : $0 != mesto }
            if korak == .glasanje {
                // Inspektor glasa za otkrivenog, mafijaš nikad za svog.
                if uloge[mesto] == .inspektor, let k = moguci.first(where: { provere[$0] == true }) { return PotezDrustva(meta: k) }
                if uloge[mesto] == .mafija { moguci.removeAll { uloge[$0] == .mafija } }
                let prozvani = Dictionary(grouping: optuzbe.filter { $0.rec != .cist && moguci.contains($0.koga) }, by: \.koga).mapValues(\.count)
                if r.sledeci() < 0.6, let k = prozvani.max(by: { ($0.value, $0.key) < ($1.value, $1.key) })?.key { return PotezDrustva(meta: k) }
            }
            return PotezDrustva(meta: r.promesaj(moguci).first ?? -1)
        case .jutro, .presuda, .kraj: return nil
        }
    }
}
