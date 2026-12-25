import Foundation
// Pravi po 100 nivoa za svaku mozgalicu i svaki sam rešava. Upotreba: napravi.sh [izvuci|police|lavirint|put] izlaz.json
let sta = CommandLine.arguments[1], izlaz = CommandLine.arguments[2]
let brava = NSLock()
func paralelno(_ n: Int, _ f: @escaping @Sendable (Int) -> Void) { DispatchQueue.concurrentPerform(iterations: n, execute: f) }
func pisi<T: Encodable>(_ x: T) { let e = JSONEncoder(); e.outputFormatting = .sortedKeys; try! e.encode(x).write(to: URL(fileURLWithPath: izlaz)) }
let kraj = Date().addingTimeInterval(45)

switch sta {
case "izvuci":
    nonisolated(unsafe) var kofe: [Int: [String]] = [:]
    paralelno(6) { nit in
        var z = Zrno(1000 + nit)
        while Date() < kraj {
            var puno = Set<Int>(), k = [Izvuci.Knjiga(red: 2, kol: Int.random(in: 0...3, using: &z), duz: 2, uspravna: false)]
            func polja(_ x: Izvuci.Knjiga) -> [Int] { (0..<x.duz).map { (x.red + (x.uspravna ? $0 : 0)) * 6 + x.kol + (x.uspravna ? 0 : $0) } }
            puno.formUnion(polja(k[0])); let cilj = Int.random(in: 6...13, using: &z)
            for _ in 0..<120 where k.count < cilj {
                let u = Bool.random(using: &z), d = Int.random(in: 0..<10, using: &z) < 7 ? 2 : 3
                let x = Izvuci.Knjiga(red: Int.random(in: 0...(u ? 6 - d : 5), using: &z), kol: Int.random(in: 0...(u ? 5 : 6 - d), using: &z), duz: d, uspravna: u)
                if !u && x.red == 2 { continue }
                let p = polja(x); if puno.isDisjoint(with: p) { puno.formUnion(p); k.append(x) }
            }
            if let (r, n) = Izvuci(knjige: k).najtezi(granica: 30_000), n >= 2 {
                let t = r.zapis; brava.lock(); if kofe[n, default: []].count < 6, !kofe[n, default: []].contains(t) { kofe[n, default: []].append(t) }; brava.unlock()
            }
        }
    }
    let sve = kofe.sorted { $0.key < $1.key }.flatMap { k, v in v.sorted().map { MozgaliceNivoi.T(t: $0, n: k) } }
    print("izvuci: kandidata", sve.count, "najviše poteza", sve.last!.n)
    pisi((0..<100).map { sve[$0 * (sve.count - 1) / 99] })
case "police":
    nonisolated(unsafe) var r = [MozgaliceNivoi.P?](repeating: nil, count: 100)
    paralelno(100) { i in
        let boja = min(11, 3 + i / 11), prazne = i % 10 == 9 && boja >= 5 && boja < 9 ? 1 : 2
        for p in 0..<60 {
            var z = Zrno(i * 1000 + p); let knj = (0..<boja).flatMap { Array(repeating: $0, count: 4) }.shuffled(using: &z)
            let n = Razvrstaj(police: (0..<boja).map { Array(knj[$0 * 4..<$0 * 4 + 4]) } + Array(repeating: [], count: prazne))
            if n.police.contains(where: { $0.count == 4 && Set($0).count == 1 }) { continue }
            guard let v = n.resi(tezina: boja <= 5 ? 1 : 2, granica: 40_000) else { continue }
            brava.lock(); r[i] = .init(p: n.police, n: v.count); brava.unlock(); break
        }
    }
    print("police:", r.compactMap { $0 }.count, r.map { $0?.n ?? -1 }); pisi(r.map { $0! })
case "lavirint":
    nonisolated(unsafe) var r = [MozgaliceNivoi.L?](repeating: nil, count: 100)
    paralelno(100) { i in
        for p in 0..<60 {
            let l = Lavirint(seme: i * 1000 + p, nivo: i); if l.knjige.count < min(6, 1 + i / 14) || l.moljci.count < (i >= 55 ? 1 : 0) { continue }
            guard let v = l.resi() else { continue }
            brava.lock(); r[i] = .init(s: i * 1000 + p, n: v.count); brava.unlock(); break
        }
    }
    print("lavirint:", r.compactMap { $0 }.count, r.map { $0?.n ?? -1 }); pisi(r.map { $0! })
default:
    nonisolated(unsafe) var r = [PutNivo?](repeating: nil, count: 100)
    paralelno(100) { i in
        let f = Double(i) / 99
        for p in 0..<60 where Date() < kraj {
            var z = Zrno(i * 1000 + p); func d(_ o: ClosedRange<Double>) -> Double { (Double.random(in: o, using: &z) * 10).rounded() / 10 }
            let izvor = d(14...86), dalj = 22 + f * 30, strana = izvor > 50 ? -1.0 : 1
            let kx = min(86, max(14, izvor + strana * d(dalj...(dalj + 18)))), ky = d((112 - f * 14)...124)
            var n = PutNivo(izvor: izvor, kutija: Tacka(kx, ky), sirinaKutije: (24 - f * 7).rounded(), grede: [], vetrovi: [], broj: 10 + i / 10, treba: 0, mastilo: 0)
            // Prepreke: grede, od 25. opruge, od 45. vetar.
            for g in 0..<(i < 4 ? 0 : 1 + i / 22) {
                let x = d(8...92), y = d(34...92), l = d(10...22), u = d(-0.6...0.6)
                n.grede.append(.init(a: Tacka(x - l / 2 * cos(u), y - l / 2 * sin(u)), b: Tacka(x + l / 2 * cos(u), y + l / 2 * sin(u)), opruga: i >= 25 && (i + g) % 3 == 0))
            }
            if i >= 45, i % 3 != 1 { n.vetrovi.append(.init(x: d(6...50), y: d(38...70), w: d(26...44), h: d(16...26), snaga: (Bool.random(using: &z) ? 1 : -1) * d(35...(50 + f * 40)))) }
            if n.grede.contains(where: { min($0.a.y, $0.b.y) > ky - 22 && abs(($0.a.x + $0.b.x) / 2 - kx) < 24 }) { continue }
            let bez = PutSvet.ishod(n, []); if bez > n.broj / 3 { continue }
            var naj = 0, linija: [Tacka] = []
            for _ in 0..<260 {
                let a = Tacka(izvor - strana * d(3...10), d(22...80)), b = Tacka(kx - strana * d(-2...14), ky - d(16...40)); if b.y < a.y + 6 { continue }
                let m = Tacka((a.x + b.x) / 2 + d(-14...14), (a.y + b.y) / 2 + d(-10...14))
                // Kriva kroz tri tačke, kao potez prstom.
                let l = (0...14).map { k -> Tacka in let t = Double(k) / 14, u = 1 - t; return Tacka(((a.x * u * u + m.x * 2 * u * t + b.x * t * t) * 100).rounded() / 100, ((a.y * u * u + m.y * 2 * u * t + b.y * t * t) * 100).rounded() / 100) }
                let k = PutSvet.ishod(n, [l]); if k > naj || k == naj && k > 0 && PutSvet.duzina(l) < PutSvet.duzina(linija) { naj = k; linija = l }
            }
            if naj < n.broj * 7 / 10 { continue }
            n.najvise = naj; n.resenje = linija; n.treba = max(bez + 2, naj * (i < 30 ? 5 : 6) / 10); n.mastilo = (PutSvet.duzina(linija) * (1.9 - f * 0.55)).rounded()
            brava.lock(); r[i] = n; brava.unlock(); break
        }
    }
    print("put:", r.compactMap { $0 }.count, "nema:", r.indices.filter { r[$0] == nil }); if !r.contains(where: { $0 == nil }) { pisi(r.map { $0! }) }
}
