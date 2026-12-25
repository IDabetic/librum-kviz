import Foundation

/// Reči za društvene igre iz `src/lib/igre/` (isti fajlovi kao na vebu).
enum DrustvoReci {
    struct Sve: Decodable { let teme: [String: [String]]; let tabu: [[String]]; let parovi: [[String]]; let tragovi: [[String]] }
    private static func fajl(_ ime: String, _ vrsta: String) -> Data? { Bundle.main.url(forResource: ime, withExtension: vrsta, subdirectory: "igre").flatMap { try? Data(contentsOf: $0) } }
    static let sve: Sve = fajl("drustvo-reci", "json").flatMap { try? JSONDecoder().decode(Sve.self, from: $0) } ?? Sve(teme: [:], tabu: [], parovi: [], tragovi: [])

    /// Ređe reči i njihova značenja iz Librum Grama.
    static let znacenja: [(rec: String, znacenje: String)] = (fajl("gram-znacenja", "json").flatMap { try? JSONDecoder().decode([[String]].self, from: $0) } ?? []).filter { $0.count == 2 }.map { ($0[0], $0[1]) }
    static let znacenje: [String: String] = Dictionary(znacenja.map { ($0.rec, $0.znacenje) }) { a, _ in a }

    static let imenice: [String] = (fajl("imenice", "txt").flatMap { String(data: $0, encoding: .utf8) } ?? "").split(separator: "\n").map(String.init)
    private static let skup = Set(imenice)
    /// Imenice po prva dva slova, za kaladont.
    static let poPocetku: [String: [String]] = Dictionary(grouping: imenice.filter { (3...11).contains($0.count) }) { String($0.prefix(2)) }
    static func postoji(_ rec: String) -> Bool { let r = rec.lowercased(); return RecnikReci.postoji(r) || skup.contains(r) }
}
