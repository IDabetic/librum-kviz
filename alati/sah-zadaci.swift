// Zadaci za šah („mat u jednom”, „mat u dva”) iz partija računara protiv računara, našim motorom, bez tuđe baze.
// swiftc -O -parse-as-library mobile/ios/LibrumKviz/Drustvo/Sah/Sah{Pravila,Racunar,Ucenje}.swift alati/sah-zadaci.swift -o /tmp/z && /tmp/z > src/lib/igre/sah-zadaci.json
import Foundation

struct Lcg { var s: UInt64; mutating func d() -> Double { s = s &* 6364136223846793005 &+ 1442695040888963407; return Double(s >> 33) / Double(1 << 31) } }

@main struct Zadaci {
    static func main() async {
        let cilj = [1: 60, 2: 140]
        let nadjeno = await withTaskGroup(of: [SahUcenje.Zadatak].self) { g in
            for i in 0..<8 { g.addTask { partije(seme: UInt64(1000 + i)) } }
            return await g.reduce(into: []) { $0 += $1 }
        }
        var vidjeno = Set<String>(), izlaz: [SahUcenje.Zadatak] = []
        for z in nadjeno where vidjeno.insert(z.fen).inserted && izlaz.filter({ $0.mat == z.mat }).count < cilj[z.mat]! { izlaz.append(z) }
        izlaz.sort { ($0.mat, $0.fen) < ($1.mat, $1.fen) }
        let e = JSONEncoder(); e.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        print("[\n" + izlaz.map { String(data: try! e.encode($0), encoding: .utf8)! }.joined(separator: ",\n") + "\n]")
        FileHandle.standardError.write(Data("mat u 1: \(izlaz.filter { $0.mat == 1 }.count), mat u 2: \(izlaz.filter { $0.mat == 2 }.count)\n".utf8))
    }

    static func partije(seme: UInt64) -> [SahUcenje.Zadatak] {
        var r = Lcg(s: seme), o: [SahUcenje.Zadatak] = []
        let kraj = Date().addingTimeInterval(75)
        while Date() < kraj {
            var s = Sah.pocetak, uzeto = Set<Int>()
            for potez in 0..<140 where s.kraj() == nil && Date() < kraj {
                // Jedinstven prvi potez, da zadatak ima jedno rešenje; najviše jedan zadatak po vrsti iz partije.
                if potez > 14 {
                    let svi = s.potezi()
                    let u1 = svi.filter { SahUcenje.vodiUMat(s, $0, za: 1) }
                    if u1.count == 1, u1[0].unapredi == nil, uzeto.insert(1).inserted { o.append(.init(fen: s.fen, mat: 1)) }
                    if u1.isEmpty, !uzeto.contains(2), s.tabla.filter({ $0 != 0 }).count < 26 {
                        let u2 = svi.filter { SahUcenje.vodiUMat(s, $0, za: 2) }
                        if u2.count == 1, u2[0].unapredi == nil { uzeto.insert(2); o.append(.init(fen: s.fen, mat: 2)) }
                    }
                }
                let p = SahRacunar.predlozi(s, dubina: 2, sekundi: 1)
                let blizu = p.filter { p[0].ocena - $0.ocena < 70 }
                s.odigraj(blizu[Int(r.d() * Double(blizu.count))].potez)
            }
        }
        return o
    }
}
