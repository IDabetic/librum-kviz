import XCTest
@testable import LibrumKviz

final class DrustvoTests: XCTestCase {
    /// Partija samo sa računarima do kraja; vreme ide veštački.
    private func odigraj<I: DrustvenaIgra>(_ t: I.Type, igraca: Int, seme: UInt32, koraka: Int = 20_000, svaki: (I) -> Void = { _ in }) -> I {
        var sada = Date(timeIntervalSince1970: 0), r = Slucajno(seme: seme &+ 7), i = I(mesta: Array(0..<igraca), seme: seme, sada: sada)
        for _ in 0..<koraka where !i.gotovo {
            sada += 1
            for m in 0..<igraca { if let p = i.bot(m, &r) { i.primi(p, od: m, sada: sada) } }
            if let rok = i.rok, rok <= sada { i.istek(sada: sada) }
            svaki(i)
        }
        return i
    }

    func testMafijaUvekStigneDoKrajaIPodelaJeTacna() {
        var pobede: [Mafija.Uloga: Int] = [:]
        for n in 4...12 { for s in 0..<30 {
            let i = odigraj(Mafija.self, igraca: n, seme: UInt32(s))
            XCTAssertTrue(i.gotovo, "\(n) igrača, seme \(s)")
            XCTAssertEqual(i.uloge.values.filter { $0 == .mafija }.count, Mafija.mafijasa(n))
            XCTAssertEqual(i.uloge.values.filter { $0 == .doktor }.count, 1)
            XCTAssertEqual(i.uloge.values.filter { $0 == .inspektor }.count, 1)
            pobede[i.pobedila!, default: 0] += 1
        } }
        XCTAssertGreaterThan(pobede[.mafija] ?? 0, 20); XCTAssertGreaterThan(pobede[.gradjanin] ?? 0, 20)
    }

    /// Javno stanje pre kraja ne sme da otkrije ulogu živog igrača ni noćne žrtve, a tajno samo svoju.
    func testMafijaNeOdajeUloge() {
        for s in 0..<20 {
            _ = odigraj(Mafija.self, igraca: 8, seme: UInt32(s)) { i in
                let j = i.javno()
                if !i.gotovo { XCTAssertTrue(j.uloge.keys.allSatisfy { !i.zivi.contains($0) }) }
                if i.korak == .jutro { XCTAssertTrue(j.uloge.isEmpty) }
                for m in 0..<8 {
                    let t = i.tajno(m)!
                    XCTAssertEqual(t.uloga, i.uloge[m])
                    if t.uloga != .mafija { XCTAssertTrue(t.saucesnici.isEmpty && t.izbori.isEmpty) }
                    if t.uloga != .inspektor { XCTAssertTrue(t.provere.isEmpty) }
                }
            }
        }
    }

    func testMafijaOdbijaNedozvoljenPotez() {
        let t0 = Date(timeIntervalSince1970: 0)
        var i = Mafija(mesta: Array(0..<7), seme: 3, sada: t0)
        i.istek(sada: t0)
        let m = i.uloge.filter { $0.value == .mafija }.map(\.key), g = i.uloge.first { $0.value == .gradjanin }!.key
        i.primi(PotezDrustva(meta: m[1]), od: m[0], sada: t0)
        XCTAssertNil(i.tajno(m[0])!.mojIzbor, "mafija ne bira svog")
        i.primi(PotezDrustva(meta: g), od: g, sada: t0)
        XCTAssertNil(i.tajno(g)!.mojIzbor, "ne bira sebe")
        i.primi(PotezDrustva(meta: g), od: m[0], sada: t0); i.primi(PotezDrustva(meta: g), od: m[1], sada: t0)
        i.istek(sada: t0)
        XCTAssertFalse(i.zivi.contains(g)); XCTAssertEqual(i.javno().ispao, g)
        i.istek(sada: t0); i.istek(sada: t0)
        XCTAssertEqual(i.korak, .glasanje)
        i.primi(PotezDrustva(meta: m[0]), od: g, sada: t0)
        XCTAssertTrue(i.javno().spremni.isEmpty, "ispali ne glasa")
    }

    /// Danju se prst vidi svima, a glasovi se vide dok se glasa i mogu da se promene.
    func testMafijaPrstIJavnoGlasanje() {
        let t0 = Date(timeIntervalSince1970: 0)
        var i = Mafija(mesta: Array(0..<5), seme: 4, sada: t0)
        while i.korak != .razgovor { i.istek(sada: t0) }
        let z = i.zivi
        i.primi(PotezDrustva(meta: z[1], broj: 0), od: z[0], sada: t0); i.primi(PotezDrustva(meta: z[0], broj: 0), od: z[0], sada: t0)
        XCTAssertEqual(i.javno().prsti, [.init(ko: z[0], koga: z[1], rec: .laze)], "u sebe se ne pokazuje")
        XCTAssertTrue(i.javno().spremni.isEmpty, "prst nije zahtev za glasanje")
        var r = Slucajno(seme: 1); XCTAssertEqual(i.bot(z[1], &r)?.meta, z[0], "prozvani uzvraća")
        i.istek(sada: t0); XCTAssertEqual(i.korak, .glasanje); XCTAssertTrue(i.javno().prsti.isEmpty)
        for m in z { i.primi(PotezDrustva(meta: m == z[1] ? z[0] : z[1]), od: m, sada: t0) }
        XCTAssertEqual(i.korak, .glasanje); XCTAssertEqual(i.javno().glasovi[z[0]], z[1]); XCTAssertEqual(i.rok, t0.addingTimeInterval(5))
        i.primi(PotezDrustva(meta: -1), od: z[0], sada: t0); XCTAssertEqual(i.javno().glasovi[z[0]], -1)
        i.istek(sada: t0); XCTAssertEqual(i.javno().ispao, z[1])
    }
    func testIzborPolja() {
        for n in [5, 8, 12] {
            var i = NaSlovo(mesta: [0, 1], seme: 3, sada: Date()), r = Slucajno(seme: 2); i.podesi(n, sada: Date())
            XCTAssertEqual(Set(i.kategorije).count, n); XCTAssertEqual(i.odgovori[0]!.count, n)
            var sada = Date(); for _ in 0..<5000 where !i.gotovo { sada += 1; for m in 0...1 { if let p = i.bot(m, &r) { i.primi(p, od: m, sada: sada) } }; if let k = i.rok, k <= sada { i.istek(sada: sada) } }
            XCTAssertTrue(i.gotovo); XCTAssertGreaterThan(i.ukupno.values.max()!, n * 15)
        }
        for n in [8, 10, 12] { var i = NajduzaRec(mesta: [0], seme: 7, sada: Date()); i.podesi(n, sada: Date()); XCTAssertEqual(i.slova.count, n); XCTAssertGreaterThan(i.moguce.first!.count, n / 2) }
    }

    /// Domaćin gasi aplikaciju: zapis motora vraća istu partiju.
    func testMotorSeCuvaIVraca() throws {
        var i = Mafija(mesta: Array(0..<6), seme: 9, sada: Date(timeIntervalSince1970: 0))
        i.istek(sada: Date(timeIntervalSince1970: 60))
        let k = try JSONDecoder().decode(Mafija.self, from: JSONEncoder().encode(i))
        XCTAssertEqual(k.javno(), i.javno()); XCTAssertEqual(k.uloge, i.uloge)
    }

    func testNeLjutiSeStizeDoKraja() {
        XCTAssertEqual(Set(NeLjutiSeView.staza.map { "\($0.0),\($0.1)" }).count, 40, "staza bez ponavljanja")
        for n in 2...4 { for s in 0..<15 {
            let i = odigraj(NeLjutiSe.self, igraca: n, seme: UInt32(s)) { i in
                // Na jednom polju staze nikad dve figure.
                let p = i.figure.flatMap { m, f in f.compactMap { NeLjutiSe.polje(boja: i.boje[m]!, $0) } }
                XCTAssertEqual(Set(p).count, p.count)
            }
            XCTAssertTrue(i.gotovo); XCTAssertEqual(i.stigli.count, n)
            XCTAssertTrue(i.figure[i.stigli[0]]!.allSatisfy { $0 >= 40 })
        } }
    }

    func testJambPoeniIRedosled() {
        XCTAssertEqual(Jamb.poeni(.kenta, [2, 3, 4, 5, 6], bacanje: 2), 56)
        XCTAssertEqual(Jamb.poeni(.kenta, [1, 2, 3, 4, 6], bacanje: 1), 0)
        XCTAssertEqual(Jamb.poeni(.ful, [2, 2, 5, 5, 5], bacanje: 1), 49)
        XCTAssertEqual(Jamb.poeni(.poker, [4, 4, 4, 4, 1], bacanje: 3), 56)
        XCTAssertEqual(Jamb.poeni(.jamb, [6, 6, 6, 6, 6], bacanje: 3), 80)
        var i = Jamb(mesta: [0, 1], seme: 1, sada: Date())
        i.primi(PotezDrustva(niz: [0, 3, 1, 4, 4, 4, 1, 1]), od: 0, sada: Date())
        XCTAssertEqual(i.listici[0]!.popunjeno, 0, "na dole počinje od jedinica")
        i.primi(PotezDrustva(niz: [0, 0, 1, 4, 4, 4, 1, 1]), od: 0, sada: Date())
        XCTAssertEqual(i.listici[0]!.k[0][0], 2)
        let k = odigraj(Jamb.self, igraca: 3, seme: 4)
        XCTAssertTrue(k.gotovo); XCTAssertGreaterThan(k.listici[0]!.ukupno, 300)
    }

    func testBrodoviFlotaITajna() throws {
        var r = Slucajno(seme: 9)
        for _ in 0..<50 { XCTAssertTrue(Brodovi.ispravno(Brodovi.nasumicno(&r))) }
        for n in 2...4 { for s in 0..<6 {
            let i = odigraj(Brodovi.self, igraca: n, seme: UInt32(s))
            XCTAssertTrue(i.gotovo); XCTAssertNotNil(i.pobednik)
        } }
        var i = Brodovi(mesta: [0, 1], seme: 3, sada: Date())
        XCTAssertNil(i.javno().flote, "flota je tajna do kraja")
        // Dva broda jedan uz drugi nisu dozvoljena.
        i.primi(PotezDrustva(niz: Brodovi.flota.enumerated().flatMap { [$0, 0, $1, 0] }), od: 0, sada: Date())
        XCTAssertFalse(i.javno().spremni.contains(0))
        for x in Brodovi.Rezim.allCases {
            var k = Brodovi(mesta: [0, 1], seme: 5, sada: Date()), r = Slucajno(seme: 1), n = 0
            k.primi(PotezDrustva(tekst: x.rawValue), od: 0, sada: Date()); XCTAssertEqual(k.rezim, x)
            while !k.gotovo, n < 3000 { n += 1; for m in 0...1 { if let p = k.bot(m, &r) { k.primi(p, od: m, sada: Date()) } } }
            XCTAssertTrue(k.gotovo, "\(x)")
        }
        i.primi(PotezDrustva(), od: 0, sada: Date()); i.primi(PotezDrustva(), od: 1, sada: Date())
        let m = i.naPotezu, d = 1 - m, cilj = i.flote[d]![0].polja[0]
        i.primi(PotezDrustva(meta: d, broj: cilj, tekst: "radar"), od: m, sada: Date())
        XCTAssertEqual(i.naPotezu, m); XCTAssertNotNil(i.tajno(m)!.radar[d]); XCTAssertTrue(i.tajno(d)!.radar.isEmpty)
        i.primi(PotezDrustva(meta: d, broj: cilj), od: m, sada: Date())
        XCTAssertEqual(i.more[d]![cilj], 2); XCTAssertEqual(i.naPotezu, m, "pogodak daje novi hitac")
    }

    func testNeLjutiSeKarte() {
        var i = NeLjutiSe(mesta: [0, 1], seme: 11, sada: Date())
        XCTAssertEqual(i.karte[0]!.count, 2)
        XCTAssertFalse(i.moze(.stit, 0), "štit nema na koga dok su sve u kućici")
        XCTAssertEqual(i.tajno(1)!.karte, i.karte[1]!)
        for s in 0..<200 where !(i.karte[i.javno().naPotezu]!.contains(.biram)) { i = NeLjutiSe(mesta: [0, 1], seme: UInt32(s), sada: Date()) }
        let m = i.javno().naPotezu
        i.primi(PotezDrustva(broj: 6, tekst: "biram"), od: m, sada: Date())
        XCTAssertEqual(i.javno().kocka, 6); XCTAssertEqual(i.korak, .pomeri); XCTAssertFalse(i.karte[m]!.count == 2)
    }

    /// Svaki toranj mora da može da se popne: vozač na automatu stiže bar do 60. police i isto seme daje isti toranj.
    func testSkejterToranjJeProhodan() {
        var visine: [Int] = []
        for seme in 0..<20 {
            var s = SkejterSvet(seme: UInt32(seme), ekran: 870), t = 0.0
            while t < 180, !s.pao { s.korak(1 / 120, smer: s.sam()); t += 1 / 120 }
            visine.append(s.najvisi)
        }
        print("SKEJTER", visine)
        XCTAssertGreaterThan(visine.sorted()[10], 60)
        let a = SkejterSvet(seme: 7, ekran: 870), b = SkejterSvet(seme: 7, ekran: 870)
        XCTAssertEqual(a.police.map(\.x), b.police.map(\.x))
    }

    func testSkejterDrugiSkokSamoJednomDoSletanja() {
        var s = SkejterSvet(seme: 3, ekran: 870)
        while s.vy > -100 || !s.imaDrugi { s.korak(1 / 120, smer: 0) }
        s.drugiSkok(); s.korak(1 / 120, smer: 0)
        XCTAssertGreaterThan(s.vy, 700); XCTAssertFalse(s.imaDrugi)
        while s.vy > -100 { s.korak(1 / 120, smer: 0) }
        s.drugiSkok(); s.korak(1 / 120, smer: 0)
        XCTAssertLessThan(s.vy, 0)
    }

    func testSkejterStajeIznadPrsta() {
        for cilj in [60.0, 340] {
            var s = SkejterSvet(seme: 3, ekran: 870), najdalje = 0.0
            for k in 0..<240 { s.korak(1 / 120, smer: s.ka(cilj)); if k > 120 { najdalje = max(najdalje, abs(s.x - cilj)) } }
            XCTAssertLessThan(najdalje, 8)
        }
    }

    func testNeboderPravilno() {
        // Dobar igrač stiže visoko bez promašaja, a loš gubi posle tri.
        for seme in 0..<5 {
            var s = NeboderSvet(seme: UInt32(seme)), t = 0.0
            while s.spratovi.count < 40, t < 600 { if s.sadJeTrenutak() { s.pusti() }; s.korak(1 / 120); t += 1 / 120 }
            XCTAssertEqual(s.spratovi.count, 40); XCTAssertEqual(s.zivota, 3)
        }
        var l = NeboderSvet(seme: 1); l.pusti()
        for _ in 0..<20_000 where !l.pao { if abs(l.kranX - l.kameraX) > 115 { l.pusti() }; l.korak(1 / 120) }
        XCTAssertTrue(l.pao); XCTAssertEqual(l.spratovi.count, 1)
    }

    func testPolicaSlaziRedoveUSvimModovima() {
        for m in PolicaSvet.Mod.allCases {
            var s = PolicaSvet(mod: m, seme: 4)
            for _ in 0..<160 where !s.gotovo { s.odigrajSam(); XCTAssertEqual(s.polja.count, 144) }
            XCTAssertGreaterThan(s.redova, 20, "\(m)")
            for b in 0..<16 { XCTAssertFalse(s.polja[(b * 9)..<(b * 9 + 9)].allSatisfy { $0 != 0 }, "pun red nije spremljen") }
            if m == .trka { XCTAssertTrue(s.uspeh) }
        }
        // Bez poteza se polica napuni i igra se završi, a mirno se ne završava.
        for m in [PolicaSvet.Mod.klasika, .mirno] { var s = PolicaSvet(mod: m, seme: 4); for _ in 0..<60 { s.baci() }; XCTAssertEqual(s.gotovo, m == .klasika) }
    }
    func testPolicaMociIPrasina() {
        var s = PolicaSvet(mod: .moci, seme: 9)
        for _ in 0..<6 { s.baci() }
        let puna = s.polja.filter { $0 != 0 }.count
        s.upotrebi(.potres)
        for a in 0..<9 { let k = (0..<16).map { s.polja[$0 * 9 + a] != 0 }; XCTAssertEqual(k, k.sorted { !$0 && $1 }, "posle potresa nema rupa") }
        XCTAssertLessThanOrEqual(s.polja.filter { $0 != 0 }.count, puna); XCTAssertEqual(s.moci[.potres], 0)
        s.podigni(2); XCTAssertEqual(s.polja[(15 * 9)...].filter { $0 == 9 }.count, 8)
    }
    func testPolicaDuelSaljePrasinuIOstajePoslednji() {
        var i = PolicaDuel(mesta: [0, 1, 2], seme: 1, sada: Date())
        let t = String(repeating: "0", count: 144)
        i.primi(PotezDrustva(niz: [2, 0, 3, 300], tekst: t), od: 0, sada: Date()); XCTAssertEqual(i.prasina[1], 2)
        i.primi(PotezDrustva(niz: [99, 0, 3, 300], tekst: t), od: 0, sada: Date()); XCTAssertEqual(i.prasina[1], 2)
        i.primi(PotezDrustva(niz: [0, 1, 0, 0], tekst: t), od: 1, sada: Date())
        i.primi(PotezDrustva(niz: [1, 0, 4, 400], tekst: t), od: 0, sada: Date()); XCTAssertEqual(i.prasina[2], 1); XCTAssertFalse(i.gotovo)
        i.primi(PotezDrustva(niz: [0, 1, 0, 0], tekst: t), od: 2, sada: Date()); XCTAssertTrue(i.gotovo)
    }

    func testSpajanjePravila() {
        func red(_ s: SpajanjeSvet, _ r: Int, _ do: Int) -> [Int] { (0..<`do`).map { s.na(r, $0)?.nivo ?? 0 } }
        // Četiri iste daju dve, a ne jednu; nova pločica ide na prazno mesto pa se gleda samo početak reda.
        var s = SpajanjeSvet(mod: .klasika, nivoi: [[1, 1, 1, 1], [2, 1, 1, 0], [0, 0, 0, 3], [1, 2, 1, 2]])
        XCTAssertTrue(s.gurni(.levo))
        XCTAssertEqual(red(s, 0, 2), [2, 2]); XCTAssertEqual(red(s, 1, 2), [2, 2]); XCTAssertEqual(red(s, 2, 1), [3]); XCTAssertEqual(red(s, 3, 4), [1, 2, 1, 2])
        XCTAssertEqual(s.poeni, 12); XCTAssertTrue(s.vrati()); XCTAssertEqual(red(s, 0, 4), [1, 1, 1, 1]); XCTAssertEqual(s.poeni, 0); XCTAssertFalse(s.vrati())
        var d = SpajanjeSvet(mod: .klasika, nivoi: [[1, 1, 1, 0], [0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0]])
        XCTAssertTrue(d.gurni(.desno)); XCTAssertEqual(d.na(0, 3)?.nivo, 2); XCTAssertEqual(d.na(0, 2)?.nivo, 1)
        // Potez bez pomeranja ne dodaje pločicu.
        var m = SpajanjeSvet(mod: .klasika, nivoi: [[1, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0]])
        XCTAssertFalse(m.gurni(.levo)); XCTAssertFalse(m.gurni(.gore)); XCTAssertEqual(m.plocice.count, 1)
        let puna = [[1, 2, 1, 2], [2, 1, 2, 1], [1, 2, 1, 2], [2, 1, 2, 1]]
        XCTAssertTrue(SpajanjeSvet(mod: .klasika, nivoi: puna).gotovo)
        var g = SpajanjeSvet(mod: .moci, nivoi: puna); XCTAssertFalse(g.gotovo)
        let a = g.na(0, 0)!.id, b = g.na(0, 1)!.id
        XCTAssertTrue(g.zameni(a, b)); XCTAssertEqual(g.na(0, 1)?.id, a); XCTAssertTrue(g.obrisi(a)); XCTAssertNil(g.na(0, 1))
    }
    func testSpajanjePartijaDoKrajaISacuvana() throws {
        for m in SpajanjeSvet.Mod.allCases {
            var s = SpajanjeSvet(mod: m, seme: 3)
            for i in 0..<4000 where s.imaPoteza {
                s.odigrajSam()
                XCTAssertEqual(Set(s.plocice.map { $0.r * s.n + $0.k }).count, s.plocice.count, "dve pločice na istom mestu")
                if i == 40 { var k = try JSONDecoder().decode(SpajanjeSvet.self, from: JSONEncoder().encode(s)); var o = s; k.odigrajSam(); o.odigrajSam(); XCTAssertEqual(k, o) }
            }
            XCTAssertGreaterThanOrEqual(s.najvisi, 6)
        }
    }

    func testAgentPartije() {
        var pobede = [0, 0], crna = 0
        for n in [4, 5, 7, 10] { for s in 0..<30 {
            let i = odigraj(Agent.self, igraca: n, seme: UInt32(s)) { i in
                XCTAssertEqual(i.tajno(i.kapiteni[0])?.boje, i.boje)
                for m in 0..<n where !i.kapiteni.contains(m) { XCTAssertNil(i.tajno(m)) }
                if !i.gotovo { XCTAssertNil(i.javno().svi) }
            }
            XCTAssertTrue(i.gotovo); XCTAssertEqual(Set(i.reci).count, 25); pobede[i.pobednik!] += 1
            if i.otkriveno.values.contains(Agent.dvostruki) { crna += 1 }
        } }
        XCTAssertGreaterThan(pobede[0], 20); XCTAssertGreaterThan(pobede[1], 20); XCTAssertGreaterThan(crna, 0)
    }
    func testAgentPravila() {
        XCTAssertFalse(Agent.ispravan("more", tabla: ["more"])); XCTAssertFalse(Agent.ispravan("primorje", tabla: ["morje"])); XCTAssertFalse(Agent.ispravan("dve reči", tabla: [])); XCTAssertTrue(Agent.ispravan("Zima", tabla: ["sneg"]))
        var i = Agent(mesta: [0, 1, 2, 3], seme: 2, sada: Date()); let k = i.kapiteni[0], saigrac = i.timovi[0][1], protivnik = i.timovi[1][1]
        i.primi(PotezDrustva(broj: 2, tekst: "xyzq"), od: saigrac, sada: Date()); XCTAssertEqual(i.korak, .nagovestaj)
        i.primi(PotezDrustva(broj: 2, tekst: "xyzq"), od: k, sada: Date()); XCTAssertEqual(i.korak, .pogadjanje); XCTAssertEqual(i.preostalo, 3)
        let svoja = i.boje.firstIndex(of: 0)!, tudja = i.boje.firstIndex(of: 1)!
        i.primi(PotezDrustva(broj: svoja), od: protivnik, sada: Date()); i.primi(PotezDrustva(broj: svoja), od: k, sada: Date()); XCTAssertNil(i.predlog)
        i.primi(PotezDrustva(broj: svoja), od: saigrac, sada: Date()); XCTAssertTrue(i.otkriveno.isEmpty)
        i.primi(PotezDrustva(broj: svoja), od: saigrac, sada: Date()); XCTAssertEqual(i.otkriveno[svoja], 0); XCTAssertEqual(i.naPotezu, 0)
        for _ in 0..<2 { i.primi(PotezDrustva(broj: tudja), od: saigrac, sada: Date()) }; XCTAssertEqual(i.naPotezu, 1); XCTAssertEqual(i.korak, .nagovestaj)
    }

    func testKaravanPartije() {
        for n in 3...6 { for s in 0..<20 {
            let i = odigraj(Karavan.self, igraca: n, seme: UInt32(s)) { i in
                XCTAssertTrue(i.ljudi.values.allSatisfy { $0.novac >= 0 })
                // Ukupan novac se ne stvara i ne nestaje.
                XCTAssertEqual(i.ljudi.values.reduce(0) { $0 + $1.novac }, n * 20)
                if let o = i.ishod, !o.otvoreno { XCTAssertNil(o.tovar) }
                if !i.gotovo { XCTAssertTrue(i.javno().prodato.isEmpty) }
            }
            XCTAssertTrue(i.gotovo); XCTAssertEqual(i.krug, i.krugova)
        } }
    }
    func testKaravanKaznaIPostenje() {
        var i = Karavan(mesta: [0, 1, 2], seme: 5, sada: Date()), sada = Date()
        XCTAssertEqual(i.carinik, 0)
        i.primi(PotezDrustva(meta: 0, broj: Karavan.Roba.zlato.rawValue, niz: [0]), od: 1, sada: sada); XCTAssertFalse(i.ljudi[1]!.spreman, "zabranjena roba se ne prijavljuje")
        i.primi(PotezDrustva(meta: 99, broj: 0, niz: [0]), od: 1, sada: sada); XCTAssertFalse(i.ljudi[1]!.spreman, "mito veće od kase")
        // Prijavi robu koja sigurno nije ta prva.
        let prva = i.ljudi[1]!.ruka[0], laz = Karavan.Roba.allCases.first { !$0.zabranjena && $0 != prva }!
        i.primi(PotezDrustva(meta: 3, broj: laz.rawValue, niz: [0]), od: 1, sada: sada); i.istek(sada: sada)
        XCTAssertEqual(i.korak, .pregled); XCTAssertEqual(i.javno().naKapiji, 1)
        i.primi(PotezDrustva(broj: 0), od: 2, sada: sada); XCTAssertEqual(i.korak, .pregled)
        i.primi(PotezDrustva(meta: 5), od: 1, sada: sada); XCTAssertEqual(i.javno().prijava?.mito, 5)
        i.primi(PotezDrustva(broj: 0), od: 0, sada: sada)
        XCTAssertEqual(i.ishod?.posteno, false); XCTAssertEqual(i.ljudi[1]!.novac, 20 - prva.kazna); XCTAssertEqual(i.ljudi[0]!.novac, 20 + prva.kazna); XCTAssertTrue(i.ljudi[1]!.prodato.isEmpty)
        sada += 10; i.istek(sada: sada); XCTAssertEqual(i.javno().naKapiji, 2)
    }

    func testNaSlovoPartijaIPoeni() {
        for n in [2, 4, 8] { for s in 0..<8 {
            let i = odigraj(NaSlovo.self, igraca: n, seme: UInt32(s)) { i in if i.korak == .pisanje { XCTAssertTrue(i.javno().odgovori.isEmpty, "tuđi odgovori se ne vide dok se piše") } }
            XCTAssertTrue(i.gotovo); XCTAssertGreaterThan(i.ukupno.values.max()!, 60)
        } }
        XCTAssertFalse(NaSlovo.pocinje("Ljubljana", "l")); XCTAssertTrue(NaSlovo.pocinje("Lana", "l"))
        var i = NaSlovo(mesta: [0, 1, 2], seme: 3, sada: Date()), s = i.slovo
        let svi = i.kategorije.map { k in NaSlovo.recnik[k]!.first { NaSlovo.pocinje($0, s) } ?? s + "xx" }
        var moj = svi; moj[0] = s + "zzq"; moj[1] = ""
        i.primi(PotezDrustva(broj: 1, tekstovi: moj), od: 0, sada: Date()); XCTAssertTrue(i.gotovi.isEmpty, "prazno polje nije gotovo")
        i.primi(PotezDrustva(broj: 1, tekstovi: svi), od: 1, sada: Date()); XCTAssertEqual(i.gotovi, [1]); XCTAssertLessThan(i.rok!.timeIntervalSinceNow, 11)
        // Izlazak iz aplikacije zaključava: kasniji odgovori se ne primaju.
        i.primi(PotezDrustva(meta: 1, tekstovi: moj), od: 0, sada: Date()); i.primi(PotezDrustva(tekstovi: svi), od: 0, sada: Date())
        XCTAssertEqual(i.izasli, [0]); XCTAssertEqual(i.odgovori[0]![1], "")
        i.istek(sada: Date()); XCTAssertEqual(i.korak, .pregled)
        XCTAssertEqual(i.poeni(1)[1], 15); XCTAssertEqual(i.poeni(1)[0], 10); XCTAssertEqual(i.poeni(0)[0], 10); XCTAssertEqual(i.poeni(2), [0, 0, 0, 0, 0])
        i.primi(PotezDrustva(niz: [0, 0]), od: 0, sada: Date()); i.primi(PotezDrustva(niz: [0, 0]), od: 1, sada: Date()); XCTAssertEqual(i.poeni(0)[0], 10)
        i.primi(PotezDrustva(niz: [0, 0]), od: 2, sada: Date()); XCTAssertEqual(i.poeni(0)[0], 0); XCTAssertEqual(i.poeni(1)[0], 15); s = ""
    }

    func testLaznoZnacenje() {
        for n in [3, 5, 8] { for s in 0..<15 {
            let i = odigraj(LaznoZnacenje.self, igraca: n, seme: UInt32(s)) { i in
                if i.korak == .glasanje { XCTAssertGreaterThanOrEqual(i.opcije.count, 3); XCTAssertEqual(i.opcije.filter(\.prava).count, 1); XCTAssertTrue(i.javno().otkrivene.isEmpty) }
            }
            XCTAssertTrue(i.gotovo); XCTAssertGreaterThan(i.poeni.values.reduce(0, +), 0)
        } }
        var i = LaznoZnacenje(mesta: [0, 1, 2], seme: 1, sada: Date())
        i.primi(PotezDrustva(tekst: i.znacenje.uppercased()), od: 0, sada: Date()); i.primi(PotezDrustva(tekst: "vrsta kape"), od: 1, sada: Date()); i.primi(PotezDrustva(tekst: "vrsta čamca"), od: 2, sada: Date())
        XCTAssertEqual(i.znali, [0]); let moja = i.tajno(1)!.mojaOpcija!, prava = i.opcije.firstIndex { $0.prava }!
        i.primi(PotezDrustva(broj: moja), od: 1, sada: Date()); XCTAssertNil(i.glasovi[1], "za svoje se ne glasa")
        i.primi(PotezDrustva(broj: moja), od: 0, sada: Date()); i.primi(PotezDrustva(broj: prava), od: 1, sada: Date()); i.primi(PotezDrustva(broj: moja), od: 2, sada: Date())
        XCTAssertEqual(i.dobitak, [0: 2, 1: 4, 2: 0])
    }
    func testUljez() {
        var uhvacen = 0
        for n in [3, 5, 9] { for s in 0..<20 {
            let i = odigraj(Uljez.self, igraca: n, seme: UInt32(s)) { i in
                if !i.gotovo { XCTAssertEqual((0..<n).filter { i.rec($0) != i.rec(i.uljez) }.count, n - 1) }
                if i.korak != .otkrice { XCTAssertNil(i.javno().uljez); XCTAssertTrue(i.javno().reci.isEmpty) } else if i.uhvacen { uhvacen += 1 }
            }
            XCTAssertTrue(i.gotovo)
        } }
        XCTAssertGreaterThan(uhvacen, 5)
    }
    func testKaladont() {
        for n in [2, 4, 6] { for s in 0..<10 { let i = odigraj(Kaladont.self, igraca: n, seme: UInt32(s)); XCTAssertTrue(i.gotovo); XCTAssertEqual(Set(i.javno().redosled).count, n) } }
        var i = Kaladont(mesta: [0, 1], seme: 4, sada: Date()); let prva = i.vagoni[0].rec
        i.primi(PotezDrustva(tekst: "qqqq"), od: 0, sada: Date()); XCTAssertNotNil(i.odbijeno); XCTAssertEqual(i.naPotezu, 0)
        let dobra = DrustvoReci.poPocetku[i.trazi]!.first { $0 != prva }!
        i.primi(PotezDrustva(tekst: dobra), od: 1, sada: Date()); XCTAssertEqual(i.vagoni.count, 1)
        i.primi(PotezDrustva(tekst: dobra), od: 0, sada: Date()); XCTAssertEqual(i.vagoni.count, 2); XCTAssertEqual(i.naPotezu, 1)
        i.istek(sada: Date()); XCTAssertEqual(i.zivoti[1], 2); XCTAssertEqual(i.naPotezu, 0)
    }
    func testNajduzaRec() {
        for s in 0..<4 { let i = odigraj(NajduzaRec.self, igraca: 3, seme: UInt32(s)) { i in if i.korak == .slaganje { XCTAssertEqual(i.slova.count, 12); XCTAssertTrue(i.javno().reci.isEmpty) } }; XCTAssertTrue(i.gotovo); XCTAssertGreaterThan(i.poeni.values.max()!, 25) }
        XCTAssertTrue(NajduzaRec.moze("mama", ["m", "a", "m", "a"])); XCTAssertFalse(NajduzaRec.moze("mama", ["m", "a", "a", "r"]))
    }

    func testPuzzle() {
        for n in [1, 3, 6] { for s in 0..<6 { let i = odigraj(Puzzle.self, igraca: n, seme: UInt32(s)); XCTAssertTrue(i.gotovo); XCTAssertGreaterThan(i.poeni.values.reduce(0, +), 100) } }
        var i = Puzzle(mesta: [0, 1], seme: 5, sada: Date()); let t = i.javno().tabla
        i.primi(PotezDrustva(niz: [0, t[0]]), od: 1, sada: Date()); XCTAssertGreaterThanOrEqual(i.poeni[1]!, 10)
        let posle = i.javno().tabla; i.primi(PotezDrustva(niz: [t[0], 5]), od: 0, sada: Date()); XCTAssertEqual(i.javno().tabla, posle, "namešten komad se ne pomera")
    }
    func testZurka() {
        for n in [3, 7, 12] { let i = odigraj(Zurka.self, igraca: n, seme: 2) { i in if i.korak == .pitanje { XCTAssertNil(i.javno().tacan); XCTAssertTrue(i.javno().glasovi.isEmpty) } }; XCTAssertTrue(i.gotovo); XCTAssertNil(i.poeni[0], "voditelj ne igra") }
        let d = Date(); var i = Zurka(mesta: [0, 1, 2], seme: 1, sada: d)
        i.primi(PotezDrustva(broj: 0), od: 0, sada: d); XCTAssertTrue(i.odgovori.isEmpty)
        for b in 1...2 { i.primi(PotezDrustva(broj: 0), od: b, sada: d) }
        XCTAssertEqual(i.korak, .odgovor); let t = i.javno().tacan!; XCTAssertEqual(i.poeni[1], t == 0 ? 1000 : 0)
    }
}

final class JezikTests: XCTestCase {
    func testVokativIMnozina() {
        for (ime, v) in ["Mira": "Miro", "Marko": "Marko", "Milica": "Milice", "aleksandar": "Aleksandre", "Ivan Petrović": "Ivane", "Đorđe": "Đorđe", "Dusan": "Dusane", "Žika": "Žiko"] { XCTAssertEqual(Jezik.vokativ(ime), v) }
        XCTAssertNil(Jezik.vokativ("Zmaj99")); XCTAssertNil(Jezik.vokativ(nil)); XCTAssertNil(Jezik.vokativ(""))
        XCTAssertEqual([0, 1, 2, 11, 21, 112].map(Jezik.poena), ["poena", "poen", "poena", "poena", "poen", "poena"])
        XCTAssertEqual([1, 3, 5, 12, 22].map { Jezik.oblik($0, "država", "države", "država") }, ["država", "države", "država", "država", "države"])
    }
    /// Svaka igra na kraju daje učinak za svakog igrača; bez toga liga ne bi upisala partiju.
    func testUcinakZaLigu() {
        func proveri<I: DrustvenaIgra>(_ t: I.Type, _ n: Int) {
            var sada = Date(timeIntervalSince1970: 0), r = Slucajno(seme: 5), i = I(mesta: Array(0..<n), seme: 9, sada: sada)
            for _ in 0..<20_000 where !i.gotovo {
                sada += 1
                for m in 0..<n { if let p = i.bot(m, &r) { i.primi(p, od: m, sada: sada) } }
                if let k = i.rok, sada >= k { i.istek(sada: sada) }
            }
            XCTAssertTrue(i.gotovo, "\(t)"); XCTAssertEqual(i.ucinak.keys.sorted(), Array(0..<n), "\(t)")
        }
        proveri(Mafija.self, 6); proveri(NeLjutiSe.self, 4); proveri(Brodovi.self, 2); proveri(Jamb.self, 2); proveri(Agent.self, 4); proveri(Karavan.self, 3); proveri(NaSlovo.self, 3)
        proveri(LaznoZnacenje.self, 4); proveri(Uljez.self, 4); proveri(Kaladont.self, 3); proveri(NajduzaRec.self, 3); proveri(Puzzle.self, 2)
    }
}
