import Foundation

/// Srpski u rečenicama sa promenljivim delom. Rečenice o igraču pišu se u sadašnjem vremenu, da važe za oba roda.
enum Jezik {
    private static let vokativi: [String: String] = Bundle.main.url(forResource: "vokativ", withExtension: "json", subdirectory: "igre")
        .flatMap { try? Data(contentsOf: $0) }.flatMap { try? JSONDecoder().decode([String: String].self, from: $0) } ?? [:]

    /// „Mira” → „Miro”; nil kad ime nije u tabeli (nadimci), pa pozdrav ide bez imena.
    static func vokativ(_ ime: String?) -> String? {
        ime?.split(separator: " ").first.flatMap { vokativi[$0.lowercased(with: Locale(identifier: "sr_Latn_RS"))] }
    }
    /// 1 poen, 2 poena, 5 poena, 21 poen.
    static func oblik(_ n: Int, _ jedan: String, _ dva: String, _ pet: String) -> String {
        let d = abs(n) % 10, s = abs(n) % 100
        return d == 1 && s != 11 ? jedan : (2...4).contains(d) && !(12...14).contains(s) ? dva : pet
    }
    static func poena(_ n: Int) -> String { oblik(n, "poen", "poena", "poena") }
}
