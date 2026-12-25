import SwiftUI

/// Pozivi servera za društvene sobe (scripts/2026-12-24_drustvene-igre.sql).
enum DrustvoServer {
    struct Igrac: Decodable, Equatable, Identifiable {
        let mesto: Int; let ime: String; let avatar: String?; let domacin: Bool; let tu: Bool
        var id: Int { mesto }
    }
    /// Ulazak ne zna unapred koja je igra, pa se prvo čita samo ovo.
    struct Ulaz: Decodable { let id: String; let kod: String; let igra: String; let domacin: Bool; let mesto: Int; let status: String }

    static func token() async throws -> String { try await Takmicenje.token() }
    static func napravi(_ v: VrstaDrustva) async throws -> Ulaz {
        try await Supabase.deljeni.rpc("drustvo_napravi", ["p_igra": v.rawValue, "p_najvise": v.najvise], token: try await token())
    }
    static func udji(_ kod: String) async throws -> Ulaz { try await Supabase.deljeni.rpc("drustvo_udji", ["p_kod": kod], token: try await token()) }
    static func izbaci(_ id: String, _ mesto: Int) async {
        guard let t = try? await token() else { return }
        _ = try? await Supabase.deljeni.zahtev("rest/v1/rpc/drustvo_izbaci", metod: "POST", telo: ["p_id": id, "p_mesto": mesto], token: t)
    }
    static func izadji(_ id: String) async {
        guard let t = try? await token() else { return }
        _ = try? await Supabase.deljeni.zahtev("rest/v1/rpc/drustvo_izadji", metod: "POST", telo: ["p_id": id], token: t)
    }

    static func poruka(_ g: Error) -> String {
        let p = (g as? Supabase.Greska)?.poruka ?? g.localizedDescription
        if p.contains("ne postoji") { return "Soba ne postoji ili je igra završena. Proveri kod." }
        if p.contains("puna") { return "Soba je puna." }
        if p.contains("već počela") { return "Igra je već počela bez tebe." }
        return p.prefix(1).uppercased() + p.dropFirst()
    }
}

/// Soba jedne društvene igre. Domaćinov telefon vodi pravila (`motor`) i objavljuje stanje, ostali ga čitaju i šalju poteze.
/// `sobaId` nil = igra na ovom telefonu protiv računara, bez servera.
@MainActor @Observable
final class SobaDrustva<I: DrustvenaIgra> {
    struct Bot: Codable, Equatable { let mesto: Int; let ime: String }
    /// Ono što vide svi: stanje igre i imena mesta koja igra računar.
    private struct Omot: Codable { var j: I.Javno?; var b: [Bot]? }
    private struct ZapisMotora: Codable { let i: I; let od: Int; let b: [Bot] }
    private struct Odgovor: Decodable {
        let verzija: Int; let status: String; let mesto: Int; let domacin: Bool
        let stanje: Omot?; let tajna: I.Tajno?; let igraci: [DrustvoServer.Igrac]
    }
    private struct Pristigli: Decodable { let id: Int; let mesto: Int; let faza: String; let sadrzaj: PotezDrustva }

    let vrsta: VrstaDrustva
    let sobaId: String?
    let kod: String?
    let domacin: Bool
    private(set) var mojeMesto: Int
    /// Domaćinov izbor iz `vrsta.izbor`.
    var postavka: Int?
    private(set) var igraci: [DrustvoServer.Igrac] = []
    private(set) var botovi: [Bot] = []
    private(set) var javno: I.Javno?
    private(set) var tajno: I.Tajno?
    private(set) var status = "ceka"
    private(set) var greska: String?
    /// Server se ne javlja: tiha oznaka na ekranu, petlja pokušava dalje.
    private(set) var bezVeze = false

    private var motor: I?
    private var verzija = -1
    private var poslednjiPotez = 0
    private var objavljeno: Data?
    /// Verzija partije čiji je rezultat već na serveru.
    private var upisano = -1
    private var slucajno = Slucajno(seme: .random(in: 0...UInt32.max))
    private var botMoze: [Int: Date] = [:]

    init(vrsta: VrstaDrustva, ulaz: DrustvoServer.Ulaz) {
        self.vrsta = vrsta; sobaId = ulaz.id; kod = ulaz.kod; domacin = ulaz.domacin; mojeMesto = ulaz.mesto; postavka = vrsta.izbor?.opcije[0]
    }

    /// Partija protiv računara; `seme` daje istu partiju u probi i testu.
    init(vrsta: VrstaDrustva, protivRacunara n: Int, postavka: Int? = nil, ime: String, avatar: String?, seme: UInt32 = .random(in: 0...UInt32.max)) {
        self.vrsta = vrsta; sobaId = nil; kod = nil; domacin = true; mojeMesto = 0; self.postavka = postavka
        igraci = [.init(mesto: 0, ime: ime, avatar: avatar, domacin: true, tu: true)]
        botovi = Self.imena(n - 1, od: 1)
        slucajno = Slucajno(seme: seme)
        zapocni(seme: seme)
        #if DEBUG
        premotaj()
        #endif
    }

    #if DEBUG
    /// Za snimke: `-premotaj <početak faze> -koraka <n>` odigra partiju do prve takve faze posle n koraka, i za moje mesto.
    private func premotaj() {
        guard let cilj = UserDefaults.standard.string(forKey: "premotaj") else { return }
        let n = UserDefaults.standard.integer(forKey: "koraka")
        for k in 0..<5000 where !motor!.gotovo {
            if k >= n, motor!.faza.hasPrefix(cilj) { break }
            // Računar ponekad namerno preskoči potez, pa se pita više puta pre isteka.
            var odigrano = false
            for _ in 0..<30 where !odigrano { for m in svaMesta { if let p = motor!.bot(m, &slucajno) { motor!.primi(p, od: m, sada: Date()); odigrano = true; break } } }
            if !odigrano { motor!.istek(sada: Date()) }
        }
        pokazi()
    }
    #endif

    private static func imena(_ n: Int, od: Int) -> [Bot] {
        zip(0..<n, ["Luna", "Max", "Sara", "Đole", "Ana", "Pera", "Mila", "Zig", "Mimi", "Bloop", "Lumi"]).map { Bot(mesto: od + $0, ime: $1) }
    }

    func ime(_ mesto: Int) -> String { igraci.first { $0.mesto == mesto }?.ime ?? botovi.first { $0.mesto == mesto }?.ime ?? "Igrač" }
    func avatar(_ mesto: Int) -> String? { igraci.first { $0.mesto == mesto }?.avatar ?? botovi.first { $0.mesto == mesto }.map { AvatarSlika.bota($0.ime) } }
    var svaMesta: [Int] { (igraci.map(\.mesto) + botovi.map(\.mesto)).sorted() }

    // MARK: Domaćin

    /// Koliko igrača igra računar, da ih bude bar `najmanje`.
    var fali: Int { max(0, vrsta.najmanje - igraci.count) }

    func dodajRacunar() {
        let slobodno = (0..<vrsta.najvise).filter { !svaMesta.contains($0) }
        let zauzeta = Set(botovi.map(\.ime))
        guard let m = slobodno.last, let i = Self.imena(11, od: 0).map(\.ime).first(where: { !zauzeta.contains($0) }) else { return }
        botovi.append(Bot(mesto: m, ime: i))
    }
    func skloniRacunar(_ mesto: Int) { botovi.removeAll { $0.mesto == mesto } }

    func zapocni(seme: UInt32 = .random(in: 0...UInt32.max)) {
        guard domacin, svaMesta.count >= vrsta.najmanje else { return }
        motor = I(mesta: svaMesta, seme: seme, sada: Date())
        if let postavka { motor!.podesi(postavka, sada: Date()) }
        botMoze = [:]
        status = "igra"
        pokazi()
    }

    private func pokazi() {
        guard let motor else { return }
        let j = motor.javno(), t = motor.tajno(mojeMesto)
        if j != javno { javno = j }
        if t != tajno { tajno = t }
        status = motor.gotovo ? "kraj" : "igra"
    }

    /// Potez ovog igrača: domaćin ga odmah primenjuje, ostali ga šalju.
    func posalji(_ p: PotezDrustva, faza: String) {
        if motor != nil {
            guard motor!.faza == faza else { return }
            motor!.primi(p, od: mojeMesto, sada: Date())
            pokazi()
            return
        }
        guard let sobaId else { return }
        Task {
            do {
                let telo = try JSONSerialization.jsonObject(with: JSONEncoder().encode(p))
                _ = try await Supabase.deljeni.zahtev("rest/v1/rpc/drustvo_potez", metod: "POST", telo: ["p_id": sobaId, "p_faza": faza, "p_sadrzaj": telo], token: try await DrustvoServer.token())
                await osvezi()
            } catch { bezVeze = true }
        }
    }

    // MARK: Petlja

    func petlja() async {
        if domacin, sobaId != nil, motor == nil { await vratiMotor() }
        while !Task.isCancelled {
            if sobaId != nil { await osvezi() }
            if motor != nil {
                if sobaId != nil { await primiPristigle() }
                otkucaj()
                if sobaId != nil { await objavi(); await upisiRezultat() }
            }
            try? await Task.sleep(for: .milliseconds(sobaId == nil ? 400 : 1100))
        }
    }

    /// Vreme i potezi računara.
    func otkucaj(sada: Date = Date()) {
        guard motor != nil else { return }
        if let r = motor!.rok, r <= sada { motor!.istek(sada: sada) }
        for b in botovi {
            guard motor!.bot(b.mesto, &slucajno) != nil else { botMoze[b.mesto] = nil; continue }
            // Računar „razmisli” 1 do 4 sekunde, da igra ne preleti ekran.
            guard let kad = botMoze[b.mesto] else { botMoze[b.mesto] = sada.addingTimeInterval(1 + slucajno.sledeci() * 3); continue }
            if kad <= sada, let p = motor!.bot(b.mesto, &slucajno) { motor!.primi(p, od: b.mesto, sada: sada); botMoze[b.mesto] = nil }
        }
        pokazi()
    }

    private func osvezi() async {
        guard let sobaId else { return }
        do {
            let o: Odgovor = try await Supabase.deljeni.rpc("drustvo_stanje", ["p_id": sobaId, "p_verzija": verzija], token: try await DrustvoServer.token())
            bezVeze = false
            if o.igraci != igraci { igraci = o.igraci }
            // Neko je ušao na mesto koje je domaćin dao računaru.
            if motor == nil { botovi.removeAll { b in o.igraci.contains { $0.mesto == b.mesto } } }
            if o.status == "otkazano" { status = o.status }
            guard motor == nil else { verzija = max(verzija, o.verzija); return }
            if o.verzija != verzija {
                verzija = o.verzija
                if let j = o.stanje?.j { javno = j; botovi = o.stanje?.b ?? [] }
                tajno = o.tajna
            }
            status = o.status
        } catch is CancellationError {
        } catch let g as Supabase.Greska where g.poruka.contains("nisi u ovoj sobi") { greska = "Domaćin te je uklonio iz sobe."
        } catch { bezVeze = true }
    }

    private func primiPristigle() async {
        guard let sobaId, let p: [Pristigli] = try? await Supabase.deljeni.rpc("drustvo_potezi_od", ["p_id": sobaId, "p_od": poslednjiPotez], token: try await DrustvoServer.token()) else { return }
        for x in p {
            poslednjiPotez = x.id
            if x.faza == motor?.faza { motor?.primi(x.sadrzaj, od: x.mesto, sada: Date()) }
        }
        pokazi()
    }

    private func objavi() async {
        guard let sobaId, let motor else { return }
        let k = JSONEncoder(); k.outputFormatting = .sortedKeys
        guard let m = try? k.encode(ZapisMotora(i: motor, od: poslednjiPotez, b: botovi)), m != objavljeno else { return }
        func json<T: Encodable>(_ x: T) throws -> Any { try JSONSerialization.jsonObject(with: k.encode(x)) }
        do {
            var tajne: [String: Any] = [:]
            for i in igraci { if let t = motor.tajno(i.mesto) { tajne["\(i.mesto)"] = try json(t) } }
            let v: Int = try await Supabase.deljeni.rpc("drustvo_objavi", [
                "p_id": sobaId, "p_verzija": max(0, verzija), "p_stanje": try json(Omot(j: motor.javno(), b: botovi)), "p_tajne": tajne,
                "p_motor": try JSONSerialization.jsonObject(with: m), "p_status": motor.gotovo ? "kraj" : "igra",
            ], token: try await DrustvoServer.token())
            verzija = v; objavljeno = m
        } catch { bezVeze = true }   // sledeći krug čita svežu verziju pa objavljuje ponovo
    }

    /// Rezultat za ligu; ako ne prođe, petlja pokušava ponovo, a server istu partiju broji jednom.
    private func upisiRezultat() async {
        guard let sobaId, let motor, motor.gotovo, upisano != verzija, objavljeno != nil else { return }
        let u = Dictionary(uniqueKeysWithValues: motor.ucinak.map { ("\($0.key)", $0.value) })
        if (try? await Supabase.deljeni.zahtev("rest/v1/rpc/drustvo_zavrsi", metod: "POST", telo: ["p_id": sobaId, "p_ucinak": u], token: try await DrustvoServer.token())) != nil { upisano = verzija }
    }

    /// Domaćin je zatvorio aplikaciju usred igre: nastavlja od poslednjeg objavljenog stanja.
    private func vratiMotor() async {
        guard let sobaId, let z: ZapisMotora? = try? await Supabase.deljeni.rpc("drustvo_motor", ["p_id": sobaId], token: try await DrustvoServer.token()), let z else { return }
        motor = z.i; poslednjiPotez = z.od; botovi = z.b
        pokazi()
    }
}
