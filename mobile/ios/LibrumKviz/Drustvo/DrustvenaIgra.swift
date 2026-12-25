import Foundation

/// Potez igrača u društvenoj igri, isti oblik za sve igre; igra čita samo polja koja joj trebaju.
struct PotezDrustva: Codable, Equatable {
    var meta: Int? = nil
    var broj: Int? = nil
    var niz: [Int]? = nil
    var tekst: String? = nil
    var tekstovi: [String]? = nil
}

/// Pravila jedne društvene igre, bez ekrana i mreže. Vodi ih domaćinov telefon: prima poteze, meri vreme
/// i deli svakom igraču samo ono što sme da vidi (`javno` svima, `tajno` jednom mestu).
protocol DrustvenaIgra: Codable {
    associatedtype Javno: Codable & Equatable
    associatedtype Tajno: Codable & Equatable

    /// `mesta` su redni brojevi igrača za stolom (0 je domaćin); `seme` čini igru ponovljivom u testu.
    init(mesta: [Int], seme: UInt32, sada: Date)
    /// Domaćinov izbor pre partije (`VrstaDrustva.izbor`), odmah posle `init`.
    mutating func podesi(_ n: Int, sada: Date)
    /// Potez poslat za drugu fazu je zakasneo i odbacuje se.
    var faza: String { get }
    /// Kad ističe faza; nil = nema roka.
    var rok: Date? { get }
    var gotovo: Bool { get }
    /// Nevažeći potez ne menja ništa.
    mutating func primi(_ p: PotezDrustva, od mesto: Int, sada: Date)
    /// Vreme faze je isteklo.
    mutating func istek(sada: Date)
    func javno() -> Javno
    func tajno(_ mesto: Int) -> Tajno?
    /// Kraj partije: veći broj je bolji plasman. Po ovome se dele bodovi u ligi.
    var ucinak: [Int: Int] { get }
    /// Potez računara za ovo mesto, ili nil ako nije na redu.
    func bot(_ mesto: Int, _ r: inout Slucajno) -> PotezDrustva?
}

extension DrustvenaIgra { mutating func podesi(_ n: Int, sada: Date) {} }

/// Koje igre postoje, kako se zovu i za koliko igrača su.
enum VrstaDrustva: String, CaseIterable, Identifiable, Codable {
    case mafija, neljutise, brodovi, skejter, neboder, polica, jamb, agent, karavan, naslovo, laznoznacenje, uljez, kaladont, najduzarec, puzzle, zurka
    var id: String { rawValue }
    var naziv: String { switch self { case .mafija: "Mafija"; case .neljutise: "Ne ljuti se, čoveče"; case .brodovi: "Potapanje brodova"; case .skejter: "Do krova!"; case .neboder: "Neboder"; case .polica: "Složi policu"; case .jamb: "Jamb"; case .agent: "Dvostruki agent"; case .karavan: "Karavan"; case .naslovo: "Na slovo, na slovo"; case .laznoznacenje: "Lažno značenje"; case .uljez: "Uljez"; case .kaladont: "Kaladont"; case .najduzarec: "Najduža reč"; case .puzzle: "Puzzle zajedno"; case .zurka: "Žurka" } }
    var opis: String { switch self { case .mafija: "Ko laže? Grad glasa."; case .neljutise: "Polja sa moćima, a tačan odgovor spasava figuru."; case .brodovi: "Radar, salva i čista sreća."; case .polica: "Slaži redove i šalji prašinu protivniku. Ostaje poslednji."; case .neboder: "Ko sazida višu zgradu za 90 sekundi."; case .skejter: "Skejter skače po policama, ko će više za 90 sekundi."; case .jamb: "Svi bacaju u isto vreme, niko ne čeka red."; case .agent: "Kapiten kaže jednu reč, tim traži svoje ljude."; case .karavan: "Slaži carinika u lice, ili plati."; case .naslovo: "Jedno slovo, 5, 8 ili 12 pojmova. Ko izađe iz igre, zaključava odgovore."; case .laznoznacenje: "Slaži šta znači retka reč i prevari sve."; case .uljez: "Jedan ima drugu reč, a ni on to ne zna."; case .kaladont: "Poslednja dva slova voze dalje."; case .najduzarec: "Slova plivaju u supi. Ko izvadi najdužu reč?"; case .puzzle: "Slažete slavnu sliku, prvo zajedno, pa trka."; case .zurka: "Kviz na TV-u ili ovom telefonu, ostali ulaze preko QR koda, bez aplikacije." } }
    /// Šta domaćin bira pre partije; prvo je podrazumevano.
    var izbor: (naslov: String, opcije: [Int])? { switch self { case .naslovo: ("Koliko polja", [5, 8, 12]); case .najduzarec: ("Koliko slova", [12, 10, 8]); default: nil } }
    var najmanje: Int { switch self { case .mafija: 4; case .neljutise: 2; case .brodovi: 2; case .skejter, .neboder, .polica: 2; case .jamb: 1; case .agent: 4; case .karavan: 3; case .naslovo: 2; case .laznoznacenje: 3; case .uljez: 3; case .kaladont: 2; case .najduzarec: 1; case .puzzle: 1; case .zurka: 3 } }
    var najvise: Int { switch self { case .mafija: 12; case .neljutise: 4; case .brodovi: 4; case .skejter, .neboder: 8; case .polica: 6; case .jamb: 8; case .agent: 10; case .karavan: 6; case .naslovo: 8; case .laznoznacenje: 8; case .uljez: 10; case .kaladont: 6; case .najduzarec: 8; case .puzzle: 6; case .zurka: 30 } }
}

extension Slucajno {
    /// Fišer-Jejts; isti niz za isto seme.
    mutating func promesaj<T>(_ x: [T]) -> [T] {
        var o = x
        for i in stride(from: o.count - 1, to: 0, by: -1) { o.swapAt(i, Int(sledeci() * Double(i + 1))) }
        return o
    }
}
