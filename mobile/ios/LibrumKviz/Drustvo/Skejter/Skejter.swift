import Foundation

/// Mali skejter: skače sam čim dotakne policu, prstom se vodi levo i desno. Što je zalet veći, skok je viši.
/// Isto seme daje iste police, pa u trci svi penju isti toranj. Visina raste naviše, sve mere su u tačkama ekrana širine 400.
struct SkejterSvet {
    enum VrstaPolice { case obicna, pokretna, trula, opruga, sina }
    enum Predmet { case raketa, sat, magnet, stit, duplo, slovo }
    /// Knjiški moljac leti levo-desno: odozgo se nagazi, a s druge strane obara skejtera.
    struct Moljac { let x0: Double; let y: Double; let seme: Double; var oboren: Double? }
    struct Polica { let red: Int; var x: Double; let sirina: Double; let vrsta: VrstaPolice; var pukla: Double?; let seme: Int }
    struct Stvar { let red: Int; let x: Double; let y: Double; let vrsta: Predmet; var uzeta = false }
    enum Dogadjaj { case skok, drugi, opruga, uzeo(Predmet), kombo(Int), rec, pukla, zid, sina, moljac, udarac, spasen, visina(Int) }

    static let sirina = 400.0, razmak = 82.0, teza = 1900.0, rec = Array("LIBRUM")
    static func y(_ red: Int) -> Double { Double(red) * razmak }

    private(set) var x = 200.0, visina = 0.0, vx = 0.0, vy = 0.0, vreme = 0.0
    /// Donja ivica ekrana; sama se penje sve brže.
    private(set) var dno = -150.0
    private(set) var police: [Polica] = []
    private(set) var stvari: [Stvar] = []
    private(set) var moljci: [Moljac] = []
    private(set) var stit = false, duplo = 0.0, omamljen = 0.0
    private(set) var najvisi = 0, poeni = 0, kombo = 0, slova = 0
    private(set) var raketa = 0.0, sporo = 0.0, magnet = 0.0, okret = 0.0
    private(set) var pao = false
    /// Drugi skok u vazduhu; vraća se sletanjem.
    private(set) var imaDrugi = true
    private var trazenDrugi = false
    private(set) var dogadjaji: [Dogadjaj] = []
    private var poslednji = 0, r: Slucajno
    let ekran: Double

    init(seme: UInt32, ekran: Double) {
        r = Slucajno(seme: seme); self.ekran = ekran
        while police.count < 16 { dodajRed() }
    }

    private mutating func dodajRed() {
        let red = police.last.map { $0.red + 1 } ?? 0
        // Redosled izvlačenja je stalan da isto seme uvek da isti toranj.
        let a = r.sledeci(), b = r.sledeci(), c = r.sledeci(), d = r.sledeci()
        if red == 0 { police.append(Polica(red: 0, x: 200, sirina: 400, vrsta: .obicna, seme: 1)); return }
        let odmor = red % 50 == 0
        let s = odmor ? Self.sirina : max(72, 168 - Double(red) * 0.45) * (0.85 + b * 0.3)
        let v: VrstaPolice = odmor || red < 8 ? .obicna : c < 0.08 ? .opruga : c < 0.16 ? .sina : c < 0.16 + min(0.25, Double(red) / 500) ? .pokretna : c > 1 - min(0.2, Double(red) / 600) ? .trula : .obicna
        let x = odmor ? 200 : s / 2 + a * (Self.sirina - s)
        police.append(Polica(red: red, x: x, sirina: s, vrsta: v, seme: Int(d * 10_000)))
        guard red > 5, !odmor else { return }
        let p: Predmet? = d < 0.025 ? .raketa : d < 0.045 ? .sat : d < 0.065 ? .magnet : d < 0.085 ? .stit : d < 0.11 ? .duplo : d < 0.3 ? .slovo : nil
        if let p { stvari.append(Stvar(red: red, x: min(370, max(30, x + (b - 0.5) * s)), y: Self.y(red) + 34 + c * 30, vrsta: p)) }
        else if red > 22, d > 0.93 { moljci.append(Moljac(x0: 80 + a * 240, y: Self.y(red) + 46, seme: b * 6)) }
    }

    /// Slovo koje je na redu; sva slova u vazduhu pokazuju isto, pa se uvek zna šta se hvata.
    var trazeno: Character { Self.rec[slova] }
    var brzina: Double { vreme < 3 || najvisi < 4 ? 0 : min(210, 42 + Double(najvisi) * 0.55 + vreme * 0.25) * (sporo > 0 ? 0.35 : 1) }

    /// Mesto police u ovom trenutku: pokretne klize levo-desno.
    func mesto(_ p: Polica) -> Double {
        guard p.vrsta == .pokretna else { return p.x }
        let hod = (Self.sirina - p.sirina) / 2
        return 200 + sin(vreme * 1.1 + Double(p.seme)) * hod
    }

    func mesto(_ m: Moljac) -> Double { min(375, max(25, m.x0 + sin(vreme * 1.6 + m.seme) * 90)) }

    /// `smer` je od -1 do 1.
    mutating func korak(_ dt: Double, smer: Double) {
        dogadjaji = []
        guard !pao else { return }
        if trazenDrugi { trazenDrugi = false; if imaDrugi, raketa == 0, omamljen == 0 { imaDrugi = false; vy = max(vy, 860); okret = 1; dogadjaji.append(.drugi) } }
        vreme += dt; raketa = max(0, raketa - dt); sporo = max(0, sporo - dt); magnet = max(0, magnet - dt)
        duplo = max(0, duplo - dt); omamljen = max(0, omamljen - dt)
        let zeli = omamljen > 0 ? vx * 0.5 : smer * 430
        vx += max(-1500 * dt, min(1500 * dt, zeli - vx))
        x += vx * dt
        // Odbijanje od zida čuva zalet.
        if x < 16 || x > Self.sirina - 16 { x = min(Self.sirina - 16, max(16, x)); if abs(vx) > 120 { dogadjaji.append(.zid) }; vx = -vx * 0.85 }
        let pre = visina
        if raketa > 0 { vy = 1150 } else { vy -= Self.teza * dt }
        visina += vy * dt
        if okret > 0 { okret = max(0, okret - dt * 1.9) }

        if vy <= 0 {
            for i in police.indices.reversed() {
                let p = police[i], y = Self.y(p.red)
                guard pre >= y, visina <= y, (p.pukla ?? 0) == 0, abs(mesto(p) - x) <= p.sirina / 2 + 9 else { continue }
                visina = y; sleti(i); break
            }
        }
        for i in police.indices { if let t = police[i].pukla { police[i].pukla = t + dt } }
        for i in stvari.indices where !stvari[i].uzeta {
            let s = stvari[i], doseg = magnet > 0 ? 130.0 : 34
            if hypot(s.x - x, s.y - visina - 24) < doseg { stvari[i].uzeta = true; uzmi(s.vrsta) }
        }
        for i in moljci.indices where moljci[i].oboren == nil && raketa == 0 && omamljen == 0 {
            let m = moljci[i]
            guard abs(mesto(m) - x) < 32, m.y - visina < 52, visina - m.y < 14 else { continue }
            if vy < 0, visina > m.y - 14 { moljci[i].oboren = 0.001; vy = 1000; okret = 1; bodovi(100); dogadjaji.append(.moljac) }
            else if stit { stit = false; moljci[i].oboren = 0.001; dogadjaji.append(.spasen) }
            else { vy = min(vy, -120); omamljen = 0.5; kombo = 0; dogadjaji.append(.udarac) }
        }
        for i in moljci.indices { if let t = moljci[i].oboren { moljci[i].oboren = t + dt } }
        dno = max(dno + brzina * dt, visina - ekran * 0.52)
        while Self.y(police.last!.red) < dno + ekran + 200 { dodajRed() }
        police.removeAll { Self.y($0.red) < dno - 120 }; stvari.removeAll { $0.y < dno - 60 }; moljci.removeAll { $0.y < dno - 60 }
        if visina < dno - 50 {
            // Štit vraća u igru jednom.
            if stit { stit = false; visina = dno; vy = 0; raketa = 0.8; dogadjaji.append(.spasen) } else { pao = true }
        }
    }

    private mutating func bodovi(_ n: Int) { poeni += duplo > 0 ? n * 2 : n }

    private mutating func sleti(_ i: Int) {
        imaDrugi = true
        let p = police[i], preskok = p.red - poslednji
        if preskok >= 2 { kombo += 1; if kombo >= 2 { dogadjaji.append(.kombo(kombo)); bodovi(kombo * preskok * 5) } } else if preskok < 1 || raketa == 0 { kombo = 0 }
        poslednji = p.red
        if p.red > najvisi { bodovi((p.red - najvisi) * 10); if p.red / 50 > najvisi / 50 { dogadjaji.append(.visina(p.red / 50 * 50)) }; najvisi = p.red }
        vy = 770 + abs(vx) * 0.92
        if p.vrsta == .opruga { vy = 1420; okret = 1; dogadjaji.append(.opruga) } else if p.vrsta == .sina { vx = vx < 0 ? -430 : 430; vy = 1180; dogadjaji.append(.sina) } else { dogadjaji.append(.skok) }
        if vy > 1080, okret == 0 { okret = 1 }
        if p.vrsta == .trula { police[i].pukla = 0.001; dogadjaji.append(.pukla) }
    }

    private mutating func uzmi(_ v: Predmet) {
        switch v {
        case .raketa: raketa = 1.5
        case .sat: sporo = 7
        case .magnet: magnet = 9
        case .stit: stit = true
        case .duplo: duplo = 10
        case .slovo:
            slova += 1; bodovi(25)
            if slova == Self.rec.count { slova = 0; raketa = 2.4; bodovi(500); dogadjaji.append(.rec); return }
        }
        dogadjaji.append(.uzeo(v))
    }

    /// Smer ka tački, sa kočenjem na vreme da je ne promaši.
    func ka(_ cilj: Double) -> Double { let d = cilj - x; return max(-1, min(1, (d < 0 ? -1 : 1) * (2 * 1300 * abs(d)).squareRoot() / 430)) }

    mutating func drugiSkok() { trazenDrugi = true }

    /// Sam vodi skejtera: na najvišu policu koju ovaj skok dohvata. Za probu i snimke.
    func sam() -> Double {
        let vrh = visina + max(0, vy) * max(0, vy) / (2 * Self.teza)
        let p = police.filter { Self.y($0.red) < vrh - 4 && ($0.pukla ?? 0) == 0 && abs(mesto($0) - x) < 330 }.max { $0.red < $1.red } ?? police[0]
        return max(-1, min(1, (mesto(p) - x) / 40))
    }

    /// U trci pad ne izbacuje: nastavlja se sa police dole, uz izgubljenu visinu.
    mutating func ustani() {
        guard pao else { return }
        pao = false; vx = 0; kombo = 0; raketa = 0.9; visina = dno + 20; vy = 0; x = 200
    }
}
