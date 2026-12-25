import SwiftUI
import CoreImage.CIFilterBuiltins

/// Ulaz u društvenu igru: nova soba, soba po kodu ili partija protiv računara.
struct DrustvoIgraView: View {
    var vrsta: VrstaDrustva? = nil
    var kod: String? = nil
    @Environment(Sesija.self) private var sesija
    @Environment(\.dismiss) private var zatvori
    @State private var ulaz: DrustvoServer.Ulaz?
    @State private var lokalno: VrstaDrustva?
    @State private var igraca = 6
    @State private var postavka: Int?
    @State private var unos = ""
    @State private var radi = false
    @State private var greska: String?

    var body: some View {
        Group {
            if let u = ulaz, let v = VrstaDrustva(rawValue: u.igra) { SobaEkran(vrsta: v, ulaz: u, postavka: postavka) }
            else if ulaz != nil {
                StanjeEkrana(maskota: .lumi, naslov: "Nova igra", tekst: "Ažuriraj aplikaciju i uđi u ovu sobu.", dugme: "Nazad") { zatvori() }.padding(18)
            } else if let lokalno { SobaEkran(vrsta: lokalno, ulaz: nil, igraca: igraca, postavka: postavka) }
            else if kod != nil {
                if let greska { StanjeEkrana(maskota: .lumi, naslov: "Ne ide", tekst: greska, dugme: "Nazad") { zatvori() }.padding(18) }
                else { UcitavanjeMaskota(tekst: "Ulazim u sobu…") }
            } else { izbor }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Papir())
        .toolbar(.hidden, for: .navigationBar).toolbar(.hidden, for: .tabBar)
        .task { if let kod, ulaz == nil { await udji(kod) } }
    }

    private var igra: IgraDrustva? { vrsta.flatMap { IgraDrustva(rawValue: $0.rawValue) } }

    /// Gore scena igre od ivice do ivice, ispod nje sve u boji te igre.
    private var izbor: some View {
        GeometryReader { g in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    scena(g.size.width).frame(width: g.size.width, height: min(g.size.width * 1.02, 430) + g.safeAreaInsets.top, alignment: .bottom).clipped()
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(vrsta?.naziv ?? "Imaš kod?").font(.naslov(46)).tracking(-2).fixedSize(horizontal: false, vertical: true)
                            Text(vrsta.map { "\($0.opis) Za \($0.najmanje == $0.najvise ? "dvoje." : "\($0.najmanje) do \($0.najvise) igrača.")" } ?? "Upiši šest znakova sa telefona domaćina.").font(.tekst(18, .medium)).fixedSize(horizontal: false, vertical: true)
                        }
                        if let vrsta { ulazi(vrsta) }
                        kodPolje
                        if let greska { Text(greska).font(.tekst(16, .bold)).foregroundStyle(Color.zuta) }
                        if let igra, !igra.koraci.isEmpty {
                            VStack(alignment: .leading, spacing: 14) {
                                Text("Kako se igra").font(.naslov(24)).tracking(-0.7)
                                ForEach(Array(igra.koraci.enumerated()), id: \.offset) { i, t in
                                    HStack(alignment: .top, spacing: 14) {
                                        Text("\(i + 1)").font(.naslov(20)).frame(width: 34, height: 46).background(Color(hex: igra.svetla), in: UnevenRoundedRectangle(topLeadingRadius: 4, topTrailingRadius: 4)).foregroundStyle(Color(hex: igra.svetla).slova)
                                        Text(t).font(.tekst(17, .medium)).fixedSize(horizontal: false, vertical: true).frame(minHeight: 46)
                                    }
                                    .accessibilityElement(children: .combine)
                                }
                            }
                            .padding(.top, 6)
                        }
                    }
                    .padding(.horizontal, 18).padding(.top, 18).padding(.bottom, 40)
                }
            }
            .ignoresSafeArea(edges: .top)
        }
        .foregroundStyle(.white).environment(\.colorScheme, .dark)
        .background(Color(hex: igra?.tamna ?? 0x2A1F5C).ignoresSafeArea())
        .statusBarHidden()
        .overlay(alignment: .topLeading) { KrugDugme(ikonica: "chevron.left", opis: "Nazad") { zatvori() }.background(.white, in: Circle()).environment(\.colorScheme, .light).padding(.leading, 12) }
    }

    @ViewBuilder private func scena(_ w: CGFloat) -> some View {
        if let igra { KoricaIgre(igra: igra, sirina: w, naslov: false, ivice: false).accessibilityHidden(true) } else {
            ZStack {
                Color(hex: 0xF4B90A)
                HStack(spacing: -34) {
                    ForEach(Array([IgraDrustva.brodovi, .mafija, .neljutise].enumerated()), id: \.offset) { i, k in KoricaIgre(igra: k, sirina: w * 0.39).rotationEffect(.degrees(Double(i - 1) * 9)).offset(y: i == 1 ? 6 : 26).zIndex(i == 1 ? 1 : 0).shadow(color: .black.opacity(0.25), radius: 8, y: 5) }
                }
                .padding(.top, 40).accessibilityHidden(true)
            }
        }
    }

    private func ulazi(_ vrsta: VrstaDrustva) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            if let i = vrsta.izbor { IzborPolja(izbor: i, izabrano: $postavka) }
            Button(radi ? "Pravim sobu…" : "Napravi sobu") { Task { await napravi(vrsta) } }.buttonStyle(.zuto).disabled(radi)
            if [.skejter, .neboder, .polica].contains(vrsta) {
                NavigationLink { IgraDrustva(rawValue: vrsta.rawValue)!.solo } label: { Text("Igraj solo").font(.tekst(17, .bold)).foregroundStyle(Color.tinta).frame(maxWidth: .infinity, minHeight: 56).background(.white, in: RoundedRectangle(cornerRadius: 15, style: .continuous)) }.buttonStyle(BezPrigusenja())
            }
            HStack(spacing: 4) {
                KrugDugme(ikonica: "minus", opis: "Manje igrača") { igraca = max(vrsta.najmanje, igraca - 1) }
                Text("\(igraca)").font(.naslov(30)).monospacedDigit().frame(minWidth: 36).accessibilityLabel("Igrača za stolom: \(igraca)")
                KrugDugme(ikonica: "plus", opis: "Više igrača") { igraca = min(vrsta.najvise, igraca + 1) }
                Text("Protiv računara").font(.tekst(17, .bold)).lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: .infinity, alignment: .leading)
                Button { lokalno = vrsta } label: { Image(systemName: "play.fill").font(.system(size: 18, weight: .bold)).foregroundStyle(Color.tinta).frame(width: 56, height: 44).background(.white, in: RoundedRectangle(cornerRadius: 12)) }.buttonStyle(BezPrigusenja()).accessibilityLabel("Igraj protiv računara")
            }
            .padding(6).background(.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 17, style: .continuous))
            .onAppear { igraca = min(max(igraca, vrsta.najmanje), vrsta.najvise); if postavka == nil { postavka = vrsta.izbor?.opcije[0] } }
        }
    }

    private var kodPolje: some View {
        HStack(spacing: 6) {
            TextField("", text: $unos, prompt: Text("Kod sobe").foregroundStyle(.white.opacity(0.8)))
                .font(.system(size: 21, weight: .heavy, design: .monospaced)).textInputAutocapitalization(.characters).autocorrectionDisabled().tint(.white)
                .padding(.horizontal, 12).frame(height: 44).accessibilityLabel("Kod sobe")
                .onChange(of: unos) { _, n in unos = String(n.uppercased().filter { $0.isLetter || $0.isNumber }.prefix(6)) }
            Button { Task { await udji(unos) } } label: {
                Image(systemName: "arrow.right").font(.system(size: 18, weight: .bold)).foregroundStyle(unos.count == 6 ? Color.tinta : .white).frame(width: 56, height: 44).background(unos.count == 6 ? Color.white : .white.opacity(0.18), in: RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(BezPrigusenja()).disabled(unos.count != 6 || radi).accessibilityLabel("Uđi u sobu")
        }
        .padding(6).background(.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 17, style: .continuous))
    }

    private func napravi(_ v: VrstaDrustva) async {
        radi = true; greska = nil; defer { radi = false }
        do { ulaz = try await DrustvoServer.napravi(v) } catch { greska = DrustvoServer.poruka(error) }
    }
    private func udji(_ k: String) async {
        radi = true; greska = nil; defer { radi = false }
        do { ulaz = try await DrustvoServer.udji(k) } catch { greska = DrustvoServer.poruka(error) }
    }
}

/// Izbor pre partije: nekoliko brojeva u redu, npr. 5, 8 ili 12 polja.
struct IzborPolja: View {
    let izbor: (naslov: String, opcije: [Int])
    @Binding var izabrano: Int?
    var body: some View {
        HStack(spacing: 8) {
            Text(izbor.naslov).font(.tekst(17, .bold)).frame(maxWidth: .infinity, alignment: .leading)
            ForEach(izbor.opcije.sorted(), id: \.self) { n in
                let on = (izabrano ?? izbor.opcije[0]) == n
                Button { izabrano = n } label: { Text("\(n)").font(.naslov(22)).monospacedDigit().foregroundStyle(on ? Color.tinta : .white).frame(width: 56, height: 50).background(on ? Color.zuta : .white.opacity(0.14), in: RoundedRectangle(cornerRadius: 13)) }
                    .buttonStyle(BezPrigusenja()).accessibilityLabel("\(izbor.naslov): \(n)").accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .sensoryFeedback(.selection, trigger: izabrano)
    }
}

/// Bira pravila i ekran za vrstu igre.
struct SobaEkran: View {
    let vrsta: VrstaDrustva
    let ulaz: DrustvoServer.Ulaz?
    var igraca = 6
    var postavka: Int? = nil

    var body: some View {
        switch vrsta {
        case .mafija: SobaOkvir<Mafija, MafijaView>(vrsta: vrsta, ulaz: ulaz, igraca: igraca, postavka: postavka) { MafijaView(soba: $0) }
        case .neljutise: SobaOkvir<NeLjutiSe, NeLjutiSeView>(vrsta: vrsta, ulaz: ulaz, igraca: igraca, postavka: postavka) { NeLjutiSeView(soba: $0) }
        case .brodovi: SobaOkvir<Brodovi, BrodoviView>(vrsta: vrsta, ulaz: ulaz, igraca: igraca, postavka: postavka) { BrodoviView(soba: $0) }
        case .skejter: SobaOkvir<SkejterTrka, SkejterTrkaView>(vrsta: vrsta, ulaz: ulaz, igraca: igraca, postavka: postavka) { SkejterTrkaView(soba: $0) }
        case .neboder: SobaOkvir<NeboderTrka, NeboderTrkaView>(vrsta: vrsta, ulaz: ulaz, igraca: igraca, postavka: postavka) { NeboderTrkaView(soba: $0) }
        case .polica: SobaOkvir<PolicaDuel, PolicaDuelView>(vrsta: vrsta, ulaz: ulaz, igraca: igraca, postavka: postavka) { PolicaDuelView(soba: $0) }
        case .agent: SobaOkvir<Agent, AgentView>(vrsta: vrsta, ulaz: ulaz, igraca: igraca, postavka: postavka) { AgentView(soba: $0) }
        case .karavan: SobaOkvir<Karavan, KaravanView>(vrsta: vrsta, ulaz: ulaz, igraca: igraca, postavka: postavka) { KaravanView(soba: $0) }
        case .naslovo: SobaOkvir<NaSlovo, NaSlovoView>(vrsta: vrsta, ulaz: ulaz, igraca: igraca, postavka: postavka) { NaSlovoView(soba: $0) }
        case .laznoznacenje: SobaOkvir<LaznoZnacenje, LaznoZnacenjeView>(vrsta: vrsta, ulaz: ulaz, igraca: igraca, postavka: postavka) { LaznoZnacenjeView(soba: $0) }
        case .uljez: SobaOkvir<Uljez, UljezView>(vrsta: vrsta, ulaz: ulaz, igraca: igraca, postavka: postavka) { UljezView(soba: $0) }
        case .kaladont: SobaOkvir<Kaladont, KaladontView>(vrsta: vrsta, ulaz: ulaz, igraca: igraca, postavka: postavka) { KaladontView(soba: $0) }
        case .najduzarec: SobaOkvir<NajduzaRec, NajduzaRecView>(vrsta: vrsta, ulaz: ulaz, igraca: igraca, postavka: postavka) { NajduzaRecView(soba: $0) }
        case .puzzle: SobaOkvir<Puzzle, PuzzleView>(vrsta: vrsta, ulaz: ulaz, igraca: igraca, postavka: postavka) { PuzzleView(soba: $0) }
        case .zurka: SobaOkvir<Zurka, ZurkaView>(vrsta: vrsta, ulaz: ulaz, igraca: igraca, postavka: postavka) { ZurkaView(soba: $0) }
        case .jamb: SobaOkvir<Jamb, JambView>(vrsta: vrsta, ulaz: ulaz, igraca: igraca, postavka: postavka) { JambView(soba: $0) }
        }
    }
}

/// Čekaonica pa igra. Drži model sobe i njegovu petlju.
struct SobaOkvir<I: DrustvenaIgra, Ekran: View>: View {
    @State private var soba: SobaDrustva<I>
    private let ekran: (SobaDrustva<I>) -> Ekran
    private let vrsta: VrstaDrustva
    @Environment(\.dismiss) private var zatvori
    @State private var izlazi = false

    init(vrsta: VrstaDrustva, ulaz: DrustvoServer.Ulaz?, igraca: Int, postavka: Int? = nil, @ViewBuilder ekran: @escaping (SobaDrustva<I>) -> Ekran) {
        _soba = State(initialValue: ulaz.map { let s = SobaDrustva<I>(vrsta: vrsta, ulaz: $0); if let postavka { s.postavka = postavka }; return s }
            ?? SobaDrustva(vrsta: vrsta, protivRacunara: igraca, postavka: postavka, ime: Sesija.trenutna?.nadimak ?? "Ti", avatar: Sesija.trenutna?.avatar))
        self.ekran = ekran; self.vrsta = vrsta
    }

    var body: some View {
        ZStack {
            if soba.status == "otkazano" || soba.greska != nil {
                StanjeEkrana(maskota: .zig, naslov: "Soba je zatvorena", tekst: soba.greska ?? "Domaćin je završio igru.", dugme: "Nazad") { zatvori() }.padding(18)
            } else if soba.javno != nil { ekran(soba) } else { Cekaonica(soba: soba) }
        }
        .overlay(alignment: .topLeading) {
            if soba.status != "otkazano", soba.greska == nil { KrugDugme(ikonica: "xmark", opis: "Izađi") { if soba.status == "kraj" { zatvori() } else { izlazi = true } }.background(.white, in: Circle()).environment(\.colorScheme, .light).padding(.leading, 8) }
        }
        .overlay(alignment: .top) { if soba.bezVeze { Text("Tražim vezu…").font(.tekst(14, .bold)).foregroundStyle(Color.tinta).padding(.horizontal, 14).frame(height: 44).background(Color.zuta, in: RoundedRectangle(cornerRadius: 12)) } }
        .overlay {
            if izlazi {
                Dijalog(naslov: "Izlaziš iz igre?", tekst: soba.sobaId == nil ? "Partija se ne čuva." : soba.domacin ? "Ti si domaćin, pa se soba gasi svima." : "Ostali igraju dalje bez tebe.",
                        potvrda: "Izađi", odustani: "Ostani", opasno: true) {
                    let id = soba.sobaId
                    Task { if let id { await DrustvoServer.izadji(id) } }
                    zatvori()
                } zatvori: { izlazi = false }
            }
        }
        .bezSvajpaNazad().statusBarHidden(soba.javno != nil)
        .task { await soba.petlja() }
        // Telefon ne sme da zaspi dok se priča: domaćinov vodi igru.
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true; if vrsta != .skejter { Muzika.pusti(vrsta.rawValue, jacina: 0.22) } }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false; Muzika.stani() }
    }
}

/// Čekaonica: kod i QR gore, igrači za stolom dole.
struct Cekaonica<I: DrustvenaIgra>: View {
    let soba: SobaDrustva<I>
    /// U Žurku se ulazi i iz pregledača, pa kod vodi na sajt.
    private var link: String { soba.vrsta == .zurka ? "https://kviz.librum.club/zurka/\(soba.kod ?? "")" : linkPoziva("drustvo", soba.kod ?? "") }

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 14) {
                Text(soba.vrsta.naziv).font(.tekst(17, .bold)).frame(height: 44)
                if let qr = Self.qr(link) {
                    Image(uiImage: qr).interpolation(.none).resizable().scaledToFit().frame(width: 168, height: 168)
                        .padding(12).background(.white, in: RoundedRectangle(cornerRadius: 18)).accessibilityLabel("QR kod za ulazak u sobu")
                }
                HStack(spacing: 14) {
                    Text(soba.kod ?? "").font(.system(size: 42, weight: .heavy, design: .monospaced)).tracking(4).lineLimit(1).minimumScaleFactor(0.6).textSelection(.enabled)
                    ShareLink(item: "Igraj sa mnom u Librum igrama: \(soba.vrsta.naziv). Kod sobe: \(soba.kod ?? ""), \(link)") {
                        Image(systemName: "square.and.arrow.up").font(.system(size: 19, weight: .bold)).frame(width: 52, height: 52)
                            .foregroundStyle(.white).background(Color.tinta, in: RoundedRectangle(cornerRadius: 14))
                    }
                    .accessibilityLabel("Pošalji poziv")
                }
            }
            .foregroundStyle(Color.tinta).padding(.horizontal, 18).padding(.bottom, 22).frame(maxWidth: .infinity)
            .background(Color.zuta.ignoresSafeArea(edges: .top))
            Daska()
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if soba.domacin, let i = soba.vrsta.izbor { IzborPolja(izbor: i, izabrano: Bindable(soba).postavka).padding(.bottom, 6) }
                    Naslov(tekst: "Za stolom: \(soba.svaMesta.count)", velicina: 26)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 16) {
                        ForEach(soba.svaMesta, id: \.self) { m in clan(m) }
                        if soba.domacin, soba.svaMesta.count < soba.vrsta.najvise {
                            Button { soba.dodajRacunar() } label: {
                                VStack(spacing: 6) {
                                    Image(systemName: "plus").font(.system(size: 20, weight: .bold)).frame(width: 60, height: 60).background(Color.kartica, in: Circle())
                                    Text("Računar").font(.tekst(13, .semibold))
                                }
                                .foregroundStyle(Color.mastilo)
                            }
                            .accessibilityLabel("Dodaj računar kao igrača")
                        }
                    }
                }
                .padding(18)
            }
            Group {
                if soba.domacin {
                    let jos = soba.vrsta.najmanje - soba.svaMesta.count
                    Button(jos > 0 ? "Fali još \(jos)" : "Počni") { soba.zapocni() }.buttonStyle(.primarno).disabled(jos > 0)
                } else { Text("Čeka se domaćin.").font(.tekst(17, .semibold)).foregroundStyle(Color.sivaTekst).frame(height: 56) }
            }
            .padding(.horizontal, 18).padding(.bottom, 10)
        }
        .foregroundStyle(.white).environment(\.colorScheme, .dark)
        .background(Color(hex: IgraDrustva(rawValue: soba.vrsta.rawValue)?.tamna ?? 0x2A1F5C).ignoresSafeArea())
    }

    private func clan(_ m: Int) -> some View {
        let bot = soba.botovi.contains { $0.mesto == m }
        return VStack(spacing: 6) {
            AvatarSlika(avatar: soba.avatar(m), velicina: 60)
                .overlay(alignment: .topTrailing) {
                    if soba.domacin, m != 0 {
                        Button { if bot { soba.skloniRacunar(m) } else if let id = soba.sobaId { Task { await DrustvoServer.izbaci(id, m) } } } label: {
                            Image(systemName: "xmark").font(.system(size: 11, weight: .bold)).foregroundStyle(Color.naMastilu).frame(width: 24, height: 24).background(Color.mastilo, in: Circle())
                                .frame(width: 44, height: 44).contentShape(Rectangle())
                        }
                        .offset(x: 14, y: -14).accessibilityLabel("Ukloni: \(soba.ime(m))")
                    }
                }
            Text(soba.ime(m)).font(.tekst(13, .semibold)).lineLimit(1)
        }
    }

    static func qr(_ t: String) -> UIImage? {
        let f = CIFilter.qrCodeGenerator()
        f.message = Data(t.utf8); f.correctionLevel = "M"
        guard let o = f.outputImage, let c = CIContext().createCGImage(o, from: o.extent) else { return nil }
        return UIImage(cgImage: c)
    }
}
