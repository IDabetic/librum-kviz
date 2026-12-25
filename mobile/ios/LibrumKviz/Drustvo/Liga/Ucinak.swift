import Foundation

// Plasman na kraju partije, za ligu društva.
private func jedanima(_ sva: some Sequence<Int>, _ da: (Int) -> Bool) -> [Int: Int] { Dictionary(uniqueKeysWithValues: sva.map { ($0, da($0) ? 1 : 0) }) }

extension Mafija { var ucinak: [Int: Int] { jedanima(uloge.keys) { (uloge[$0] == .mafija) == (pobedila == .mafija) } } }
extension NeLjutiSe { var ucinak: [Int: Int] { Dictionary(uniqueKeysWithValues: boje.keys.map { m in (m, stigli.firstIndex(of: m).map { 10 - $0 } ?? 0) }) } }
extension Brodovi { var ucinak: [Int: Int] { jedanima(flote.keys) { $0 == pobednik } } }
extension TrkaUVis { var ucinak: [Int: Int] { visine.reduce(into: [:]) { $0[$1.key] = $1.value * 1_000_000 + min(poeni[$1.key] ?? 0, 999_999) } } }
extension PolicaDuel { var ucinak: [Int: Int] { let j = javno(); return j.redova.reduce(into: [:]) { u, x in u[x.key] = ispali.firstIndex(of: x.key) ?? 100 + x.value } } }
extension Jamb { var ucinak: [Int: Int] { listici.mapValues(\.ukupno) } }
extension Agent { var ucinak: [Int: Int] { jedanima(timovi.joined()) { m in pobednik.map { timovi[$0].contains(m) } ?? false } } }
extension Karavan { var ucinak: [Int: Int] { javno().ukupno } }
extension NaSlovo { var ucinak: [Int: Int] { ukupno } }
extension LaznoZnacenje { var ucinak: [Int: Int] { poeni } }
extension Uljez { var ucinak: [Int: Int] { poeni } }
extension Kaladont { var ucinak: [Int: Int] { let r = javno().redosled; return Dictionary(uniqueKeysWithValues: r.enumerated().map { ($1, r.count - $0) }) } }
extension NajduzaRec { var ucinak: [Int: Int] { poeni } }
extension Puzzle { var ucinak: [Int: Int] { poeni } }
extension Zurka { var ucinak: [Int: Int] { poeni } }
