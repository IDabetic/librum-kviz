import Foundation

/// Runda sa rečima na jednom telefonu.
struct RundaReci {
    struct Ishod: Identifiable { let id: Int; let rec: String; let tacno: Bool }
    private(set) var reci: [[String]], ishodi: [Ishod] = []
    init(_ reci: [[String]]) { self.reci = reci }
    var trenutna: [String]? { reci.first }
    var pogodjeno: Int { ishodi.filter(\.tacno).count }
    mutating func dalje(_ tacno: Bool) { guard !reci.isEmpty else { return }; ishodi.append(Ishod(id: ishodi.count, rec: reci.removeFirst()[0], tacno: tacno)) }
}
