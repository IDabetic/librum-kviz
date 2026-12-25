import Foundation

/// Pitanja za društvene igre: poslednji preuzet paket, a bez njega rezerva iz aplikacije. Čita ih samo domaćinov telefon.
enum DrustvoPitanja {
    struct Pitanje: Codable, Equatable { let tekst: String; let opcije: [String]; let tacan: Int }

    static let sva: [Pitanje] = {
        let kes = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("paket-pitanja.json")
        if let d = try? Data(contentsOf: kes), let p = try? JSONDecoder().decode([LibrumKviz.Pitanje].self, from: d), p.count >= 30 {
            return p.map { Pitanje(tekst: $0.question_text, opcije: $0.options, tacan: $0.correct_answer) }
        }
        guard let u = Bundle.main.url(forResource: "rezervna-pitanja", withExtension: "json"), let d = try? Data(contentsOf: u),
              let r = try? JSONSerialization.jsonObject(with: d) as? [[Any]] else { return [] }
        return r.compactMap { x in
            guard x.count >= 3, let t = x[0] as? String, let o = x[1] as? [String], let c = x[2] as? Int else { return nil }
            return Pitanje(tekst: t, opcije: o, tacan: c)
        }
    }()

    /// Pitanje sa izmešanim ponudama.
    static func jedno(_ r: inout Slucajno) -> Pitanje? {
        guard !sva.isEmpty else { return nil }
        let p = sva[Int(r.sledeci() * Double(sva.count))], red = r.promesaj(Array(p.opcije.indices))
        return Pitanje(tekst: p.tekst, opcije: red.map { p.opcije[$0] }, tacan: red.firstIndex(of: p.tacan) ?? 0)
    }
}
