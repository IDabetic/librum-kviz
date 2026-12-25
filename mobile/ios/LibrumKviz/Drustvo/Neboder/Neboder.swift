import Foundation

/// Neboder: kran njiše sprat, dodir ga pušta. Zgrada se klati sve jače, a savršeno spuštanje je smiruje.
struct NeboderSvet {
    enum VrstaSprata { case obican, siroki, zlatni, beton }
    struct Sprat { let x: Double; let sirina: Double; let vrsta: VrstaSprata; let seme: Int; var savrsen = false }
    struct Otpad { var x: Double, y: Double, vx: Double, vy: Double, ugao: Double; let okret: Double; let sprat: Sprat }
    enum Dogadjaj { case pusten, sleteo, savrsen(Int), promasaj, vetar, visina(Int) }

    static let h = 78.0, ekran = 870.0, tlo = 120.0
    private(set) var spratovi: [Sprat] = []
    private(set) var otpad: [Otpad] = []
    private(set) var vreme = 0.0, faza = 0.0, klati = 0.0
    /// Koliko je zgrada nemirna: krivi spratovi dižu, savršeni i betonski spuštaju.
    private(set) var nemir = 0.0
    private(set) var kamera = 0.0, kameraX = 0.0
    private(set) var padaY: Double?, padaX = 0.0, brzina = 0.0
    private(set) var poeni = 0, kombo = 0, zivota = 3
    private(set) var vetar = 0.0
    private(set) var ceka = 0.0
    private(set) var dogadjaji: [Dogadjaj] = []
    private(set) var sledeci: Sprat
    private var r: Slucajno
    /// U trci promašaj košta samo vreme.
    let trka: Bool

    init(seme: UInt32, trka: Bool = false) {
        r = Slucajno(seme: seme); self.trka = trka
        sledeci = Sprat(x: 0, sirina: 150, vrsta: .siroki, seme: 0)
    }

    var pao: Bool { zivota <= 0 }
    var vrh: Double { Double(spratovi.count) * Self.h }
    private var zamah: Double { min(64, Double(spratovi.count) * 0.9 + nemir * 34) }
    /// Pomeraj sprata `i` zbog klaćenja: vrh ide najviše, a niži sve manje.
    func pomeraj(_ i: Int) -> Double { sin(klati) * zamah * max(0, 1 - Double(spratovi.count - 1 - i) * 0.11) * min(1, Double(i) / 3) }
    var kranY: Double { kamera + Self.ekran - Self.tlo - 330 }
    var kranX: Double { kameraX + sin(faza) * 128 }
    private var brzinaKrana: Double { 1.55 + min(1.35, Double(spratovi.count) * 0.024) }

    mutating func korak(_ dt: Double) {
        dogadjaji = []
        vreme += dt; klati += dt * 1.35
        if !pao { faza += dt * brzinaKrana; ceka = max(0, ceka - dt) }
        let cilj = max(0, vrh - Self.ekran * 0.24)
        kamera += (cilj - kamera) * min(1, dt * 5); kameraX += ((spratovi.last?.x ?? 0) - kameraX) * min(1, dt * 4)
        for i in otpad.indices { otpad[i].vy -= 2000 * dt; otpad[i].x += otpad[i].vx * dt; otpad[i].y += otpad[i].vy * dt; otpad[i].ugao += otpad[i].okret * dt }
        otpad.removeAll { $0.y < kamera - 400 }
        guard var y = padaY else { return }
        brzina += (sledeci.vrsta == .beton ? 3400 : 2300) * dt; y -= brzina * dt; padaX += vetar * dt
        padaY = y
        if y <= vrh { padaY = nil; sleti() }
    }

    mutating func pusti() {
        guard padaY == nil, ceka == 0, !pao else { return }
        padaX = kranX; padaY = kranY; brzina = 0; dogadjaji.append(.pusten)
    }

    private mutating func sleti() {
        let i = spratovi.count - 1, dole = i >= 0 ? spratovi[i].x + pomeraj(i) : 0, dx = padaX - dole
        let nosi = i >= 0 ? spratovi[i].sirina : 400
        guard i < 0 || abs(dx) < (nosi + sledeci.sirina) / 4 else {
            // Ako je ipak dodirnuo ivicu, prevrće se preko nje; inače samo propada.
            let dodir = abs(dx) < (nosi + sledeci.sirina) / 2
            otpad.append(Otpad(x: padaX, y: vrh, vx: dodir ? (dx < 0 ? -170 : 170) : 0, vy: dodir ? 260 : -brzina, ugao: 0, okret: dodir ? (dx < 0 ? 3.4 : -3.4) : 0.3, sprat: sledeci))
            kombo = 0; nemir = min(1.6, nemir + 0.3); ceka = trka ? 1.6 : 0.7
            if !trka { zivota -= 1 }
            dogadjaji.append(.promasaj); noviSprat(); return
        }
        let savrsen = i < 0 || abs(dx) < 9
        let duplo = sledeci.vrsta == .zlatni ? 2 : 1
        if savrsen { kombo += i < 0 ? 0 : 1; nemir *= 0.62; poeni += (10 + kombo * 10) * duplo; dogadjaji.append(i < 0 ? .sleteo : .savrsen(kombo)) }
        else { kombo = 0; nemir = min(1.6, nemir * 0.9 + abs(dx) / 70); poeni += 10 * duplo; dogadjaji.append(.sleteo) }
        if sledeci.vrsta == .beton { nemir *= 0.4 }
        // Mesto se pamti bez klaćenja, pa se sprat dalje njiše sa zgradom.
        spratovi.append(Sprat(x: i < 0 ? 0 : spratovi[i].x + (savrsen ? 0 : dx), sirina: sledeci.sirina, vrsta: sledeci.vrsta, seme: sledeci.seme, savrsen: savrsen))
        if spratovi.count % 10 == 0 { dogadjaji.append(.visina(spratovi.count)) }
        ceka = 0.25; noviSprat()
    }

    private mutating func noviSprat() {
        let a = r.sledeci(), b = r.sledeci(), c = r.sledeci(), n = spratovi.count
        let v: VrstaSprata = n < 4 ? .obican : a < 0.1 ? .zlatni : a < 0.2 ? .siroki : a < 0.3 ? .beton : .obican
        sledeci = Sprat(x: 0, sirina: v == .siroki ? 150 : 112, vrsta: v, seme: 1 + Int(b * 9999))
        let duva = n > 14 && c < 0.28
        if duva { dogadjaji.append(.vetar) }
        vetar = duva ? (b < 0.5 ? -1 : 1) * (45 + min(60, Double(n))) : 0
    }

    /// Da li bi sprat pušten sad legao savršeno; za probu i snimke.
    func sadJeTrenutak(_ greska: Double = 6) -> Bool {
        guard let g = spratovi.last else { return true }
        let t = (2 * (kranY - vrh) / (sledeci.vrsta == .beton ? 3400 : 2300)).squareRoot()
        var posle = self; posle.klati += t * 1.35
        return abs(kranX + vetar * t - g.x - posle.pomeraj(spratovi.count - 1)) < greska
    }
}
