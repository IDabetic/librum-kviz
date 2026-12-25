import SwiftUI

/// Karijera (docs/KARIJERA-PRAVILA.md): izbor pozicije, probni rad u Korporaciji, posao,
/// moje firme, izazovi i linkovi ka berzi, CV-u i rang listi. Stanje uvek stiže sa servera.
struct KarijeraView: View {
    @Environment(Sesija.self) private var sesija
    @State private var stanje: Ucitano<Karijera.Stanje> = .ucitava
    @State private var poruka: String?
    @State private var radi = false
    @State private var izazovTema: Karijera.Firma?
    @State private var prihvatanje: Karijera.Izazov?
    @State private var odmorList = false
    @State private var talentiList = false

    var body: some View {
        #if DEBUG
        // Provera neba (`-nebo`): Karijera prikazuje sva vremena umesto svog sadržaja.
        if ProcessInfo.processInfo.arguments.contains("-nebo") { NeboProba() }
        else if ProcessInfo.processInfo.arguments.contains("-ishodProba") { IshodProba() }
        else if ProcessInfo.processInfo.arguments.contains("-sefProba") { SefProba() }
        else if ProcessInfo.processInfo.arguments.contains("-gradProba") { GradProba() }
        else if ProcessInfo.processInfo.arguments.contains("-ulicaProba") {
            ZStack(alignment: .bottom) {
                Nebo(mesto: "proba")
                Image("Karijera_Zgrada_3_5").resizable().scaledToFit().frame(height: 300)
                Ulica(mesto: "proba", gustina: 3)
            }
            .frame(height: 420).clipShape(RoundedRectangle(cornerRadius: 24)).padding(16)
        }
        else if ProcessInfo.processInfo.arguments.contains("-pripremaProba") { PripremaRunde(broj: 3, stavka: Zanimljivosti.sve.randomElement(), trac: Int.random(in: 0..<120)) } else { glavni }
        #else
        glavni
        #endif
    }

    private var glavni: some View {
        ScrollView {
            switch stanje {
            case .gotovo(let s) where s.pozicija != nil: sadrzaj(s)
            default:
                VStack(alignment: .leading, spacing: 14) {
                    // Na prvom ulasku IzborPozicijeView ima svoju strelicu nazad (korak po korak).
                    switch stanje {
                    case .ucitava:
                        GornjaTraka()
                        VStack(spacing: 12) { Skelet(visina: 300, radijus: 24); Skelet(visina: 40); Skelet(visina: 56, radijus: 15) }
                    case .greska(let p):
                        GornjaTraka()
                        StanjeEkrana(maskota: .lumi, naslov: "Karijerista se nije učitao", tekst: p, dugme: "Pokušaj ponovo") { Task { await ucitaj() } }
                    case .gotovo(let s):
                        IzborPozicijeView(pozicije: s.pozicije, talenti: s.katalog_talenata ?? []) { id, pol, t, p in Task { await izaberi(id, pol, t, p) } }
                    }
                }
                .padding(16)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { if case .gotovo(let s) = stanje, s.pozicija != nil { donjaTraka(s) } }
        // Posle izbora pozicije ekran kreće od vrha (inače ostaje skrolovan do dna spiska pozicija).
        .id(imaPoziciju)
        .background(Papir())
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .refreshable { await ucitaj() }
        .task { await ucitaj() }
        .overlay(alignment: .bottom) { if let poruka { porukaTraka(poruka) } }
        .overlay { if let f = izazovTema { IzborTemeList(naslov: "Tvoja tema u duelu", podnaslov: "Vlasnik bira prvu i treću temu, ti drugu.", firmaId: f.id, izbor: 1) { teme in
            izazovTema = nil; if let t = teme.first { Task { await izazovi(f, t) } }
        } zatvori: { izazovTema = nil } } }
        .overlay { if let z = prihvatanje { IzborTemeList(naslov: "Prihvati duel", podnaslov: z.pokusaj >= 4 ? "Biraš prvu temu; treća je nasumična (\(z.pokusaj). pokušaj)." : "Biraš prvu i treću temu. Izazivač je izabrao: \(z.tema_izazivac).",
                                                          firmaId: z.firma.id, izbor: z.pokusaj >= 4 ? 1 : 2, iskljuci: [z.tema_izazivac]) { teme in
            prihvatanje = nil; Task { await prihvati(z, teme) }
        } zatvori: { prihvatanje = nil } } }
        .overlay { if talentiList, case .gotovo(let s) = stanje { ZamenaTalentaList(stanje: s) { stari, novi in talentiList = false; Task { await radnja { try await Karijera.promeniTalenat(stari: stari, novi: novi) } } } zatvori: { talentiList = false } } }
        .overlay { if odmorList, case .gotovo(let s) = stanje { OdmorList(ostalo: s.odmor_ostalo, odmorDo: s.odmor_do, izaberi: { d in odmorList = false; Task { await odmor(d) } },
                                                                                       povuci: { odmorList = false; Task { await povuciOdmor() } }, zatvori: { odmorList = false }) } }
    }

    private var imaPoziciju: Bool { if case .gotovo(let s) = stanje { s.pozicija != nil } else { false } }

    // MARK: Sadržaj

    /// Mesto na kom se danas radi: Korporacija u probnom radu, inače posao ili prva svoja firma.
    private func radnoMesto(_ s: Karijera.Stanje) -> Karijera.Firma {
        s.uProbnom ? korporacijaFirma(s) : s.posao ?? s.firme.first?.kratko ?? korporacijaFirma(s)
    }

    /// Posao: tvoja zgrada je prvi prizor, ispod je samo ono što se radi danas.
    @ViewBuilder private func sadrzaj(_ s: Karijera.Stanje) -> some View {
        let f = radnoMesto(s)
        VStack(spacing: 0) {
            PrizorZgrade(slika: f.slika, mesto: f.korporacija ? "korporacija" : f.id, visina: 380)
                .overlay(alignment: .top) {
                    GornjaTraka {
                        NavigationLink { KarijeraPravilaView() } label: { ikonicaTrake("book.closed") }.accessibilityLabel("Pravila i saveti")
                        NavigationLink { KarijeraCVView(igrac: nil) } label: { ikonicaTrake("person.text.rectangle") }.accessibilityLabel("Moj CV")
                    }
                    .padding(.horizontal, 8)
                    .environment(\.colorScheme, PrizorZgrade.tamno ? .dark : .light)
                    // Tamni sat telefona se noću ne vidi na nebu.
                    .statusBarHidden(PrizorZgrade.tamno)
                }
            VStack(alignment: .leading, spacing: 18) {
                NavigationLink { FirmaView(firmaId: f.id, stanje: s) { Task { await ucitaj() } } } label: {
                    HStack(alignment: .lastTextBaseline) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(s.uProbnom ? "Korporacija, probni rad" : f.ime).font(.tekst(16)).foregroundStyle(Color.sivaTekst)
                            Naslov(tekst: "\(Karijera.titule[min(s.titula, 3)]) \((s.mojaPozicija?.naziv(pol: s.pol) ?? "").lowercased())", velicina: 32).multilineTextAlignment(.leading)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right").font(.system(size: 16, weight: .bold)).foregroundStyle(Color.sivaTekst)
                    }
                }
                .buttonStyle(.plain)
                if s.uProbnom { probni(s) } else { posao(s, f) }
                BrojeviURedu(stavke: [(Karijera.novac(s.kapital), "kapital"), (Karijera.novac(Double(s.ugled)), "ugled"), ("\(s.placenih_danas) od \(s.placenih_max)", "plaćenih rundi")])
                if let pravo = s.office_pravo { kljuc(s, pravo) }
                if s.uProbnom, let p = s.posao, !p.korporacija { drugiPosao(s, p) }
                if !s.firme.isEmpty {
                    Naslov(tekst: s.firme.count == 1 ? "Moja firma" : "Moje firme", velicina: 24).padding(.top, 6)
                    ForEach(s.firme) { f in
                        NavigationLink { FirmaView(firmaId: f.id, stanje: s) { Task { await ucitaj() } } } label: { FirmaKartica(firma: f.kratko, kasa: f.kasa, mojaFirma: true) }
                            .buttonStyle(.plain)
                        ForEach(f.izazovi.filter { $0.stanje != "gotov" }) { z in izazovRed(z, vlasnik: true, botovi: f.botovi) }
                    }
                    Button { withAnimation { odmorList = true } } label: { RedListe(ikonica: "sun.max", naziv: "Godišnji odmor", vrednost: "\(s.odmor_ostalo) dana") }
                        .buttonStyle(.plain).mirna()
                }
                if !s.moji_izazovi.isEmpty {
                    Naslov(tekst: "Moji izazovi", velicina: 24).padding(.top, 6)
                    ForEach(s.moji_izazovi) { z in izazovRed(z, vlasnik: false, botovi: []) }
                }
            }
            .padding(18)
        }
    }

    private func ikonicaTrake(_ ime: String) -> some View {
        Image(systemName: ime).font(.system(size: 18, weight: .semibold)).foregroundStyle(Color.mastilo).frame(width: 44, height: 44).contentShape(Rectangle())
    }

    private func donjaTraka(_ s: Karijera.Stanje) -> some View {
        HStack(spacing: 0) {
            NavigationLink { GradView(stanje: s) { Task { await ucitaj() } } } label: { stavkaTrake("map", "Grad") }
            NavigationLink { BerzaView(stanje: s) { Task { await ucitaj() } } } label: { stavkaTrake("building.2", "Poslovi") }
            NavigationLink { KarijeraRangView() } label: { stavkaTrake("trophy", "Lista") }
        }
        .buttonStyle(.plain)
        .frame(height: 54)
        .background { Color.krem.ignoresSafeArea() }
        .overlay(alignment: .top) { Color.kremTamnija.frame(height: 1) }
    }

    private func stavkaTrake(_ ikonica: String, _ naziv: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: ikonica).font(.system(size: 18, weight: .semibold))
            Text(naziv).font(.tekst(16, .semibold)).lineLimit(1).minimumScaleFactor(0.7)
        }
        .foregroundStyle(Color.mastilo).frame(maxWidth: .infinity, maxHeight: .infinity).contentShape(Rectangle())
    }

    @ViewBuilder private func probni(_ s: Karijera.Stanje) -> some View {
        let p = s.probni
        VStack(alignment: .leading, spacing: 9) {
            Prozori(ukupno: p.cilj, gotovo: p.runde)
            HStack {
                Text("Runda \(min(p.runde + 1, p.cilj)) od \(p.cilj)").font(.tekst(16, .bold))
                Spacer()
                Text(p.runde == 0 ? "za svoj office treba 60%" : "\(p.tacnih) tačnih od \(p.runde * 10)").font(.tekst(16)).foregroundStyle(Color.sivaTekst)
            }
        }
        if (p.danas ?? 0) >= Karijera.probniDnevno {
            Text("Danas si \(Karijera.rod("odigrao|odigrala")) \(Karijera.probniDnevno) rundi. Nastavi sutra.").font(.tekst(16, .semibold)).foregroundStyle(Color.sivaTekst)
        } else {
            NavigationLink { KarijeraRundaView(firma: korporacijaFirma(s), probni: true, pocetnaProbnaRunda: p.runde) { Task { await ucitaj() } }.bezSvajpaNazad() } label: { Text("Na posao") }
                .buttonStyle(.primarno)
        }
    }

    @ViewBuilder private func posao(_ s: Karijera.Stanje, _ f: Karijera.Firma) -> some View {
        NavigationLink { KarijeraRundaView(firma: f, botovi: s.firme.first { $0.id == f.id }?.botovi ?? []) { Task { await ucitaj() } }.bezSvajpaNazad() } label: { Text("Na posao") }
            .buttonStyle(.primarno)
        if s.probni.ishod == -1 && s.office_pravo == nil && s.firme.isEmpty { pao(s) }
        if s.posao?.id == f.id { rekord(s, f) }
    }

    /// Prvi put do svoje firme: ključ na žutoj kartici.
    private func kljuc(_ s: Karijera.Stanje, _ pravo: Int) -> some View {
        NavigationLink { OtvoriOfficeView(stanje: s, botova: pravo) { Task { await ucitaj() } } } label: {
            HStack(alignment: .bottom, spacing: 6) {
                VStack(alignment: .leading, spacing: 4) {
                    Image(systemName: "key.fill").font(.system(size: 24, weight: .bold))
                    Text("Otvori svoj office").font(.naslov(26)).tracking(-0.8)
                    Text(pravo == 0 ? "Zgrada je tvoja" : pravo == 1 ? "Zgrada i jedan asistent" : "Zgrada i \(pravo) asistenta").font(.tekst(15))
                }
                .padding(.vertical, 18)
                Spacer(minLength: 0)
                Image("Karijera_Zgrada_1_1").resizable().scaledToFit().frame(height: 120)
            }
            .foregroundStyle(Color.tinta).padding(.leading, 18).padding(.trailing, 6)
            .background(Color.zuta, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func pao(_ s: Karijera.Stanje) -> some View {
        let dana = s.probni.korporacija_dana ?? 0
        let moze = dana >= 3 || s.probni.bivsi_vlasnik == true
        return VStack(alignment: .leading, spacing: 10) {
            Text(moze ? "Možeš ponovo na probni rad." : "Novi probni rad je posle 3 radna dana.").font(.naslov(20)).tracking(-0.4)
            Prozori(ukupno: 3, gotovo: min(dana, 3)).frame(width: 150)
            Button("Novi probni rad") { Task { await noviProbni() } }.buttonStyle(.zuto).disabled(!moze || radi)
        }
    }

    /// Posao kod drugog igrača dok još traje probni rad.
    @ViewBuilder private func drugiPosao(_ s: Karijera.Stanje, _ f: Karijera.Firma) -> some View {
        NavigationLink { FirmaView(firmaId: f.id, stanje: s) { Task { await ucitaj() } } } label: { FirmaKartica(firma: f, kasa: nil, mojaFirma: false) }.buttonStyle(.plain)
        NavigationLink { KarijeraRundaView(firma: f, botovi: []) { Task { await ucitaj() } }.bezSvajpaNazad() } label: { Text("Runda u ovoj firmi") }.buttonStyle(.sekundarno)
        rekord(s, f)
    }

    @ViewBuilder private func rekord(_ s: Karijera.Stanje, _ f: Karijera.Firma) -> some View {
        let staz = s.zaposlen_od.flatMap(Karijera.datum).map { Date.now.timeIntervalSince($0) / 86400 } ?? 0
        if f.rekord_igrac == sesija.korisnikId && !f.korporacija {
            VStack(alignment: .leading, spacing: 10) {
                Label("Držiš rekord ove firme", systemImage: "trophy.fill").font(.naslov(20))
                Text(f.zasticena ? "Firma je trenutno zaštićena od izazova." : staz >= 3 ? "Možeš da tražiš firmu duelom." : "Izazov se šalje posle 3 dana u firmi.").font(.tekst(15))
                Button("Izazovi vlasnika") { withAnimation { izazovTema = f } }.buttonStyle(.primarno).disabled(staz < 3 || f.zasticena)
            }
            .padding(18).frame(maxWidth: .infinity, alignment: .leading).pop(.narandzasta, radijus: 20)
        }
    }

    @ViewBuilder private func izazovRed(_ z: Karijera.Izazov, vlasnik: Bool, botovi: [Karijera.Bot]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(vlasnik ? "\(z.izazivac_ime) traži tvoju firmu" : z.firma.ime).font(.naslov(19)).lineLimit(1)
                Spacer()
                if let r = z.rokDatum, z.stanje != "gotov" { Text(r, style: .relative).font(.tekst(12, .semibold)).foregroundStyle(Color.sivaTekst) }
            }
            Text(opisIzazova(z, vlasnik: vlasnik)).font(.tekst(15)).foregroundStyle(Color.sivaTekst).fixedSize(horizontal: false, vertical: true)
            if vlasnik && z.stanje == "ceka" {
                Button("Prihvati i izaberi teme") { withAnimation { prihvatanje = z } }.buttonStyle(.zuto)
            } else if z.stanje == "u_toku" && z.ja_odigrao == false {
                NavigationLink { KarijeraDuelView(izazov: z, botovi: botovi) { Task { await ucitaj() } }.bezSvajpaNazad() } label: { Text("Igraj duel (30 pitanja)") }
                    .buttonStyle(.primarno)
            }
        }
        .padding(14).mirna()
    }

    private func opisIzazova(_ z: Karijera.Izazov, vlasnik: Bool) -> String {
        switch z.stanje {
        case "ceka": return vlasnik ? "Pokušaj \(z.pokusaj). Ako ne prihvatiš u roku, firma prelazi na izazivača." : "Čeka se da vlasnik prihvati duel."
        case "u_toku":
            let teme = [z.tema1, z.tema_izazivac, z.tema3].compactMap { $0 }.joined(separator: ", ")
            return z.ja_odigrao == true ? "Tvoj deo je odigran. Čeka se drugi igrač. Teme: \(teme)." : "Teme: \(teme). Asistenti vlasnika: \(z.botova >= 99 ? "svi" : "\(z.botova)")."
        default:
            let pobeda = z.pobednik == sesija.korisnikId
            return "\(pobeda ? "Pobeda" : "Poraz"). \(z.ishod ?? "")"
        }
    }

    private func korporacijaFirma(_ s: Karijera.Stanje) -> Karijera.Firma {
        if let p = s.posao, p.korporacija { return p }
        return Karijera.Firma(id: s.korporacija, ime: "Korporacija", korporacija: true, npc: false, vlasnik: nil, vlasnik_ime: "Šef", pozicija: s.pozicija ?? "",
                              nivo: 5, stil: 1, udeo: "korporacija", kljucne: [], rekord: 0, rekord_ime: nil, rekord_igrac: nil, zaposlenih: 0, botova: 0, zastita_do: nil,
                              sef_tacno: 2, sef_netacno: 2, sef_ometanja: 2, struka_udeo: 60, sef_smeh: true, teza: false, sef_lik: "korporacija", slobodni: [6, 7], slobodan_danas: nil, stres: 0, fokus: [], fokus_udeo: [])
    }

    private func porukaTraka(_ p: String) -> some View {
        Text(p).font(.tekst(14, .bold)).foregroundStyle(Color.naMastilu)
            .padding(14).frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.mastilo, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .padding(16)
            .transition(.move(edge: .bottom).combined(with: .opacity))
            .onTapGesture { withAnimation { poruka = nil } }
            .task { try? await Task.sleep(for: .seconds(4)); withAnimation { poruka = nil } }
    }

    // MARK: Radnje

    private func ucitaj() async {
        if case .gotovo = stanje {} else { stanje = .ucitava }
        do { let s = try await Karijera.stanje(); Karijera.mojiTalenti = Set(s.talenti ?? []); Karijera.mojPol = s.pol ?? "m"; Karijera.mirni = s.mirni ?? false; if let p = s.pomoci, !p.isEmpty { Karijera.mojePomoci = p }; stanje = .gotovo(s) }
        catch { if case .gotovo = stanje { withAnimation { poruka = error.localizedDescription } } else { stanje = .greska(error.localizedDescription) } }
    }

    private func radnja(_ posao: () async throws -> Karijera.Stanje?) async {
        radi = true; defer { radi = false }
        do { if let s = try await posao() { stanje = .gotovo(s) } else { await ucitaj() } }
        catch { withAnimation { poruka = error.localizedDescription } }
    }

    private func izaberi(_ id: String, _ pol: String, _ t: [String], _ p: [String]) async { await radnja { try await Karijera.izaberiPoziciju(id, pol: pol, talenti: t, pomoci: p) } }
    private func noviProbni() async { await radnja { try await Karijera.noviProbni() } }
    private func odmor(_ d: Int) async { await radnja { try await Karijera.odmor(d) } }
    private func povuciOdmor() async { await radnja { try await Karijera.povuciOdmor() } }
    private func izazovi(_ f: Karijera.Firma, _ tema: String) async {
        await radnja { _ = try await Karijera.posaljiIzazov(f.id, tema: tema); return nil }
    }
    private func prihvati(_ z: Karijera.Izazov, _ teme: [String]) async {
        await radnja { _ = try await Karijera.prihvatiIzazov(z.id, tema1: teme[0], tema3: teme.count > 1 ? teme[1] : teme[0]); return nil }
    }
}

/// Kartica firme sa slikom zgrade.
struct FirmaKartica: View {
    let firma: Karijera.Firma
    let kasa: Double?
    let mojaFirma: Bool
    var body: some View {
        HStack(spacing: 14) {
            SlicicaZgrade(slika: firma.slika)
            VStack(alignment: .leading, spacing: 3) {
                Text(firma.ime).font(.naslov(19)).tracking(-0.4).foregroundStyle(Color.mastilo).lineLimit(2).multilineTextAlignment(.leading)
                Text(firma.korporacija ? "Plata 40%, uvek otvorena" : "\(Karijera.naziviNivoa[firma.nivo - 1]), \(mojaFirma ? "vlasnik si" : firma.vlasnik_ime)")
                    .font(.tekst(15)).foregroundStyle(Color.sivaTekst).lineLimit(1)
                if let kasa { Text("Kasa \(Karijera.novac(kasa))").font(.tekst(16, .bold)).foregroundStyle(Color.teal) }
                else if !firma.korporacija { Text("Plata \(["skrt": "50%", "izdasan": "80%"][firma.udeo] ?? "65%"), rekord \(firma.rekord)").font(.tekst(15)).foregroundStyle(Color.sivaTekst).lineLimit(1) }
                if firma.slobodan_danas == true { Text("Slobodan dan, plata +10%").font(.tekst(14, .bold)).foregroundStyle(Color.roze) }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.system(size: 14, weight: .bold)).foregroundStyle(Color.sivaTekst)
        }
        .padding(10)
        .mirna()
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

/// Prvi ulazak (vlasnik 05.11): strana priče pa izbor, naizmenično (KarijeraVodic): šta je Karijera → struka →
/// probni rad → pol → pomoći → izbor 4 pomoći → firma → 3 talenta → rivali i duel → prvi dan uz muziku.
/// Strelica nazad vraća korak po korak; tek „Prijavljujem se za posao” šalje izbor serveru.
struct IzborPozicijeView: View {
    let pozicije: [Karijera.Pozicija]
    let talenti: [Karijera.Talenat]
    let izaberi: (String, String, [String], [String]) -> Void
    @Environment(\.dismiss) private var nazad
    @State private var korak = 0
    @State private var izabrana: Karijera.Pozicija?
    @State private var pol: String?
    @State private var izabranePomoci: [String] = []
    @State private var izabraniTalenti: [String] = []

    var body: some View {
        // Svaki korak kreće od vrha (spiskovi pomoći i talenata su dugi).
        ScrollViewReader { skrol in
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                KrugDugme(ikonica: "chevron.left", opis: korak == 0 ? "Nazad" : "Prethodni korak") {
                    if korak == 0 { nazad() } else { withAnimation { korak -= 1 } }
                }
                Spacer()
            }
            .id("vrh")
            CrticeKoraka(ukupno: 10, trenutni: korak)
            switch korak {
            case 0, 2, 4, 6, 8: VodicStranaView(strana: KarijeraVodic.strane[korak / 2], zensko: pol == "z") { korak += 1 }
            case 1: pozicijaKorak
            case 3: polKorak
            case 5: pomociKorak
            case 7: talentiKorak
            default: uvod
            }
        }
        .animation(.spring(duration: 0.3), value: korak)
        .onChange(of: korak) { skrol.scrollTo("vrh", anchor: .top) }
        }
    }

    private var pozicijaKorak: some View {
        VStack(alignment: .leading, spacing: 14) {
            Naslov(tekst: "Čime se baviš?", velicina: 38)
            Text("Iz nje je 6 od 10 pitanja.").font(.tekst(16)).foregroundStyle(Color.sivaTekst)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(pozicije) { p in
                    let aktivna = izabrana == p
                    Button { withAnimation(.spring(duration: 0.25)) { izabrana = p } } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Image(systemName: p.ikonica).font(.system(size: 20, weight: .semibold))
                            Text(p.naziv).font(.tekst(15, .bold)).lineLimit(2).multilineTextAlignment(.leading)
                            Text(p.opis).font(.tekst(12)).foregroundStyle(aktivna ? Color.tinta.opacity(0.75) : .sivaTekst).lineLimit(2).multilineTextAlignment(.leading)
                        }
                        .foregroundStyle(aktivna ? Color.tinta : .mastilo)
                        .frame(maxWidth: .infinity, minHeight: 112, alignment: .topLeading)
                        .padding(12)
                        .pop(aktivna ? .zuta : .kartica, radijus: 18)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(aktivna ? .isSelected : [])
                }
            }
            Button("Dalje") { korak = 2 }.buttonStyle(.primarno).disabled(izabrana == nil)
        }
    }

    private var polKorak: some View {
        VStack(alignment: .leading, spacing: 14) {
            Naslov(tekst: "Ko kreće u karijeru?", velicina: 38)
            HStack(spacing: 12) {
                ForEach([("m", "Muško", "Karijera_Asistent_1"), ("z", "Žensko", "Karijera_Asistent_2")], id: \.0) { id, naziv, slika in
                    Button { pol = id } label: {
                        VStack(spacing: 8) {
                            Text(naziv).font(.naslov(22))
                            if let izabrana { Text(izabrana.naziv(pol: id)).font(.tekst(13)).foregroundStyle(pol == id ? Color.tinta.opacity(0.75) : .sivaTekst).lineLimit(1).minimumScaleFactor(0.8) }
                            Image(slika).resizable().scaledToFit().frame(maxWidth: .infinity).padding(.horizontal, -8)
                        }
                        .foregroundStyle(pol == id ? Color.tinta : .mastilo)
                        .frame(maxWidth: .infinity).padding([.top, .horizontal], 14)
                        .pop(pol == id ? .zuta : .kartica, radijus: 20)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(pol == id ? .isSelected : [])
                }
            }
            Button("Dalje") { korak = 4 }.buttonStyle(.primarno).disabled(pol == nil)
        }
    }

    private var pomociKorak: some View {
        VStack(alignment: .leading, spacing: 14) {
            Naslov(tekst: "Tvoje 4 pomoći", velicina: 38)
            Text("U svakoj rundi svaku možeš da iskoristiš jednom. Odgovor uz pomoć vredi manje i ne donosi ugled.")
                .font(.tekst(15)).foregroundStyle(Color.sivaTekst)
            Oznaka(tekst: "Izabrano \(izabranePomoci.count) od 4")
            VStack(spacing: 8) {
                ForEach(KarijeraPomoc.sve) { p in
                    let izabrana = izabranePomoci.contains(p.id)
                    Button {
                        if let i = izabranePomoci.firstIndex(of: p.id) { izabranePomoci.remove(at: i) }
                        else if izabranePomoci.count < 4 { izabranePomoci.append(p.id) }
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: p.ikonica).font(.system(size: 18, weight: .semibold)).frame(width: 34, height: 40)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(p.naziv).font(.tekst(15, .bold))
                                Text(p.opis).font(.tekst(13)).foregroundStyle(izabrana ? Color.tinta.opacity(0.75) : .sivaTekst).fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer(minLength: 0)
                            if izabrana { Image(systemName: "checkmark").font(.system(size: 15, weight: .black)) }
                        }
                        .foregroundStyle(izabrana ? Color.tinta : .mastilo)
                        .padding(12).pop(izabrana ? .zuta : .kartica, radijus: 16)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(izabrana ? .isSelected : [])
                }
            }
            Button("Dalje") { korak = 6 }.buttonStyle(.primarno).disabled(izabranePomoci.count != 4)
        }
    }

    private var talentiKorak: some View {
        VStack(alignment: .leading, spacing: 14) {
            Naslov(tekst: "Tvoja 3 talenta", velicina: 38)
            Text("Pomažu ti celu igru. Na svakih 200 tačnih odgovora možeš da zameniš jedan.")
                .font(.tekst(15)).foregroundStyle(Color.sivaTekst)
            Oznaka(tekst: "Izabrano \(izabraniTalenti.count) od 3")
            VStack(spacing: 8) {
                ForEach(talenti) { t in
                    TalenatRed(talenat: t, izabran: izabraniTalenti.contains(t.id)) {
                        if let i = izabraniTalenti.firstIndex(of: t.id) { izabraniTalenti.remove(at: i) }
                        else if izabraniTalenti.count < 3 { izabraniTalenti.append(t.id) }
                    }
                }
            }
            Button("Dalje") { korak = 8 }.buttonStyle(.primarno).disabled(izabraniTalenti.count != 3)
        }
    }

    /// Priča pre prvog dana: zgrada Korporacije, muzika i tekst u rodu igrača.
    private var uvod: some View {
        let z = pol == "z"
        let pozicija = izabrana?.naziv(pol: pol) ?? ""
        let pasusi = [
            "Dobrodošl\(z ? "a" : "i") u Korporaciju. Od danas radiš kao \(pozicija.lowercased()), na probnom radu.",
            "Ovde radiš za drugog. Šef prati svaki tvoj odgovor: kad pogrešiš, čućeš da \(z ? "si mogla" : "si mogao") bolje, a kad pogodiš, pohvaliće te. Ni jedno ni drugo ne shvataj lično: svaka primedba je znak da se boriš još jače.",
            "Kad položiš probni rad, dobijaš mogućnost da otvoriš svoju firmu. Onda ti \(z ? "si šefica" : "si šef"): zapošljavaš asistente (botove), a pravi igrači, ljudi kao ti, dolaze da rade kod tebe. Pazi: ti isti igrači mogu da ti preotmu firmu u duelu.",
            "Važno: niko te ovde neće zaista vređati. Šef je šala na račun kancelarije, a nijedan vlasnik firme kroz Karijeristu ne može da ti piše niti da te vređa. Cilj je samo zabava i učenje kroz pitanja.",
        ]
        return VStack(alignment: .leading, spacing: 14) {
            PrizorZgrade(slika: "Karijera_Korporacija_1", mesto: "korporacija", visina: 300)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            Naslov(tekst: "Tvoj prvi dan", velicina: 38)
            ForEach(Array(pasusi.enumerated()), id: \.offset) { i, t in
                UvodPasus(tekst: t, kasnjenje: Double(i) * 0.6, istaknut: i == pasusi.count - 1)
            }
            Button {
                if let izabrana, let pol { KarijeraMuzika.stani(); Zvuk.pusti(.karijeraZvono, jacina: 0.6); izaberi(izabrana.id, pol, izabraniTalenti, izabranePomoci) }
            } label: { Label("Prijavljujem se za posao", systemImage: "briefcase.fill") }
                .buttonStyle(.zuto).padding(.top, 4)
        }
        .onAppear { KarijeraMuzika.pusti(.karijeraUvod, jacina: 0.35) }
        .onDisappear { KarijeraMuzika.stani() }
    }
}

/// Pasus uvoda koji se pojavi sa malim zakašnjenjem (priča se „odvija”).
struct UvodPasus: View {
    let tekst: String
    let kasnjenje: Double
    var istaknut = false
    @State private var vidljiv = false
    var body: some View {
        Text(tekst).font(.tekst(16, istaknut ? .bold : .medium)).foregroundStyle(Color.mastilo)
            .fixedSize(horizontal: false, vertical: true)
            .padding(istaknut ? 14 : 0)
            .background(istaknut ? Color.kartica : .clear, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .opacity(vidljiv ? 1 : 0).offset(y: vidljiv ? 0 : 10)
            .onAppear { withAnimation(.easeOut(duration: 0.5).delay(kasnjenje)) { vidljiv = true } }
    }
}

struct TalenatRed: View {
    let talenat: Karijera.Talenat
    let izabran: Bool
    let radnja: () -> Void
    var body: some View {
        Button(action: radnja) {
            HStack(spacing: 12) {
                Image(systemName: talenat.ikonica).font(.system(size: 18, weight: .semibold)).frame(width: 34, height: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(talenat.naziv).font(.tekst(15, .bold))
                    Text(talenat.opis).font(.tekst(13)).foregroundStyle(izabran ? Color.tinta.opacity(0.75) : .sivaTekst).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                if izabran { Image(systemName: "checkmark").font(.system(size: 15, weight: .black)) }
            }
            .foregroundStyle(izabran ? Color.tinta : .mastilo)
            .padding(12)
            .pop(izabran ? .zuta : .kartica, radijus: 16)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(izabran ? .isSelected : [])
    }
}

/// Talenti i zamena: na svakih 200 tačnih jedna zamena (server proverava).
struct ZamenaTalentaList: View {
    let stanje: Karijera.Stanje
    let zameni: (String, String) -> Void
    let zatvori: () -> Void
    @State private var stari: String?
    @State private var novi: String?

    var body: some View {
        DonjiList(zatvori: zatvori) {
            VStack(alignment: .leading, spacing: 12) {
                Naslov(tekst: "Talenti", velicina: 26)
                let z = stanje.zamena_talenta
                let moze = (z?.dostupno ?? 0) > 0
                if let z {
                    ProgressView(value: Double(z.korak - z.do_sledece), total: Double(z.korak)).tint(Color.teal)
                    Text(moze ? "Imaš \(z.dostupno) \(z.dostupno == 1 ? "zamenu" : "zamene"). Izaberi talenat koji menjaš, pa novi."
                              : "Sledeća zamena za \(z.do_sledece) tačnih odgovora.")
                        .font(.tekst(14, .semibold)).foregroundStyle(Color.sivaTekst)
                }
                ScrollView {
                    VStack(spacing: 8) {
                        Oznaka(tekst: "Tvoji").frame(maxWidth: .infinity, alignment: .leading)
                        ForEach(stanje.mojiTalenti) { t in TalenatRed(talenat: t, izabran: stari == t.id) { if moze { stari = t.id } } }
                        if moze, stari != nil {
                            Oznaka(tekst: "Novi").frame(maxWidth: .infinity, alignment: .leading).padding(.top, 6)
                            ForEach((stanje.katalog_talenata ?? []).filter { !(stanje.talenti ?? []).contains($0.id) }) { t in
                                TalenatRed(talenat: t, izabran: novi == t.id) { novi = t.id }
                            }
                        }
                    }
                }
                .frame(maxHeight: 420)
                if moze { Button("Zameni") { if let stari, let novi { zameni(stari, novi) } }.buttonStyle(.primarno).disabled(stari == nil || novi == nil) }
            }
        }
    }
}

/// Donji list za izbor tema duela (iz tema firme sa bar 10 pitanja).
struct IzborTemeList: View {
    let naslov: String
    let podnaslov: String
    let firmaId: String
    /// Koliko tema se bira (1 izazivač, 2 vlasnik).
    let izbor: Int
    var iskljuci: [String] = []
    let gotovo: ([String]) -> Void
    let zatvori: () -> Void
    @State private var teme: Ucitano<[Karijera.Tema]> = .ucitava
    @State private var izabrane: [String] = []

    var body: some View {
        DonjiList(zatvori: zatvori) {
            VStack(alignment: .leading, spacing: 12) {
                Naslov(tekst: naslov, velicina: 26)
                Text(podnaslov).font(.tekst(14)).foregroundStyle(Color.sivaTekst)
                switch teme {
                case .ucitava: VStack(spacing: 8) { Skelet(visina: 48); Skelet(visina: 48) }
                case .greska(let p): Text(p).font(.tekst(14, .semibold)).foregroundStyle(Color.crvena)
                case .gotovo(let l):
                    ScrollView {
                        VStack(spacing: 8) {
                            ForEach(l.filter { !iskljuci.contains($0.tema) }, id: \.tema) { t in
                                let i = izabrane.firstIndex(of: t.tema)
                                Button { prebaci(t.tema) } label: {
                                    HStack {
                                        Text(i.map { "\($0 == 0 ? "1." : "3.") " } ?? "").font(.tekst(15, .bold)).frame(width: 26, alignment: .leading)
                                        Text(t.tema.capitalized).font(.tekst(15, .semibold))
                                        Spacer()
                                        Text("\(t.pitanja) pitanja").font(.tekst(12)).foregroundStyle(Color.sivaTekst)
                                    }
                                    .foregroundStyle(i != nil ? Color.tinta : .mastilo)
                                    .padding(12).frame(maxWidth: .infinity)
                                    .background(i != nil ? Color.zuta : Color.kartica, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .frame(maxHeight: 340)
                }
                Button("Potvrdi") { gotovo(izabrane) }.buttonStyle(.primarno).disabled(izabrane.count != izbor)
            }
        }
        .task {
            do { teme = .gotovo(try await Karijera.firma(firmaId).teme) } catch { teme = .greska(error.localizedDescription) }
        }
    }

    private func prebaci(_ t: String) {
        if let i = izabrane.firstIndex(of: t) { izabrane.remove(at: i) }
        else if izabrane.count < izbor { izabrane.append(t) }
        else { izabrane[izbor - 1] = t }
    }
}

struct OdmorList: View {
    let ostalo: Int
    let odmorDo: String?
    let izaberi: (Int) -> Void
    var povuci: (() -> Void)? = nil
    let zatvori: () -> Void
    var body: some View {
        DonjiList(zatvori: zatvori) {
            VStack(alignment: .leading, spacing: 12) {
                Naslov(tekst: "Godišnji odmor", velicina: 26)
                Text("Dok si na odmoru, asistenti ne daju otkaz i firma se ne zatvara. Mesečno 3 dana.")
                    .font(.tekst(15)).foregroundStyle(Color.sivaTekst)
                if let odmorDo {
                    Text("Odmor traje do \(odmorDo).").font(.tekst(14, .bold))
                    // Povlačenje odmora (vlasnik 05.11): neiskorišćeni dani se vraćaju u mesečni fond.
                    if let povuci { Button("Povuci odmor i vrati se na posao", action: povuci).buttonStyle(.zuto) }
                }
                HStack(spacing: 10) {
                    ForEach(1...3, id: \.self) { d in
                        Button("\(d) \(d == 1 ? "dan" : "dana")") { izaberi(d) }.buttonStyle(.sekundarno).disabled(d > ostalo)
                    }
                }
            }
        }
    }
}

private extension Ucitano {
    var jeGotovo: Bool { if case .gotovo = self { true } else { false } }
}

#if DEBUG
/// `-sefProba`: najduža rečenica šefa preko celog ekrana; `-sefTacno` pohvala, `-bezSefa` svoja firma.
private struct SefProba: View {
    var body: some View {
        let a = ProcessInfo.processInfo.arguments
        let tacno = a.contains("-sefTacno")
        let sve = tacno ? Sef.jakoTacno : Sef.netacno + Sef.jakoNetacno + Sef.isteklo
        let tekst = sve.map { Sef.oblik($0, zensko: true, sefZensko: true) }.max { $0.count < $1.count }!
        PosleOdgovora(tacno: tacno, odgovor: "CSS", sprat: 6, sef: a.contains("-bezSefa") ? nil : (Sef.slika(tacno ? .tacno : .netacno, lik: tacno ? "z_srednja" : "korporacija"), tekst, tacno), zgrada: "Karijera_Zgrada_3_2")
    }
}

/// `-ishodProba`: ekran posle runde sa izmišljenim brojkama, bez igranja na nalogu.
private struct IshodProba: View {
    var body: some View {
        let json = #"{"tacnih":5,"poeni":125,"placeno":true,"plata":50,"kasi":0,"ugled":30,"rekord":false,"probni":{"runde":1,"cilj":10,"tacnih":5,"danas":1},"placenih_danas":1,"prekovremeno":true}"#
        let ishod = try! JSONDecoder().decode(Karijera.IshodRunde.self, from: Data(json.utf8))
        let firma = Karijera.Firma(id: "proba", ime: "Korporacija", korporacija: true, npc: false, vlasnik: nil, vlasnik_ime: "Šef", pozicija: "",
                                   nivo: 5, stil: 1, udeo: "korporacija", kljucne: [], rekord: 0, rekord_ime: nil, rekord_igrac: nil, zaposlenih: 0, botova: 0, zastita_do: nil,
                                   sef_tacno: 2, sef_netacno: 2, sef_ometanja: 2, struka_udeo: 60, sef_smeh: true, teza: false, sef_lik: "korporacija", slobodni: [6, 7], slobodan_danas: nil, stres: 0, fokus: [], fokus_udeo: [])
        IshodRundeView(ishod: ishod, firma: firma) {} kuci: {}
    }
}
#endif
