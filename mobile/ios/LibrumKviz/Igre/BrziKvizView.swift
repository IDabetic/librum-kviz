import SwiftUI

/// Brzi kviz: 60 sekundi, za svaku izjavu „tačno” ili „netačno”.
struct BrziKvizView: View {
    @Environment(Sesija.self) private var sesija
    @Environment(Napredak.self) private var napredak
    @Environment(\.dismiss) private var zatvori

    @State private var igra = BrziKviz()
    @State private var pitanja: [Pitanje] = []
    @State private var indeks = 0
    @State private var dopunaRadi = false
    /// Vlasnik 03.11: pitanja se nigde ne ponavljaju; pre nego što paket istekne stiže nov (server šalje samo neviđena).
    private static let dopunaIspod = 15
    @State private var izjava: BrziKviz.Izjava?
    @State private var pocetak = Date()
    @State private var pocetakIzjave = Date()
    @State private var otkriveno: Bool?
    @State private var kraj = false
    @State private var pomocIskoriscena = false
    /// „Štit”: sledeći promašaj se ne računa (u tačno/netačno 50/50 nema smisla).
    @State private var stit = false
    @State private var nagovestaj: String?
    @State private var zbirMs = 0
    @State private var greska: String?
    @State private var sacuvano = false
    /// Prevlačenje kartice izjave: desno = tačno, levo = netačno.

    var body: some View {
        ZStack {
            Papir()
            if let greska {
                VStack(spacing: 14) {
                    Naslov(tekst: "Pitanja nisu stigla", velicina: 26)
                    Text(greska).font(.tekst(15)).foregroundStyle(Color.sivaTekst).multilineTextAlignment(.center)
                    Button("Nazad") { zatvori() }.buttonStyle(.primarno)
                }
                .padding(24).mirna().padding(24)
            } else if kraj {
                krajEkran
            } else if let izjava {
                igraEkran(izjava)
            } else {
                UcitavanjeMaskota(maskota: .zig, tekst: "Spremam izjave…")
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .task {
            await ucitaj()
            #if DEBUG
            if CommandLine.arguments.contains("-krajProba") { kraj = true }
            #endif
        }
    }

    private func igraEkran(_ iz: BrziKviz.Izjava) -> some View {
        TimelineView(.periodic(from: .now, by: 0.25)) { kontekst in
            let ostaloRunda = max(0, Double(BrziKviz.sekundiRunde) - kontekst.date.timeIntervalSince(pocetak))
            let ostaloIzjava = max(0, Double(BrziKviz.sekundiPoIzjavi) - kontekst.date.timeIntervalSince(pocetakIzjave))
            let zavrsnica = ostaloRunda <= Double(BrziKviz.sekundiZavrsnice)
            let puta = igra.mnozilac * (zavrsnica ? 2 : 1)
            VStack(spacing: 0) {
                HStack(spacing: 14) {
                    KrugDugme(ikonica: "xmark", opis: "Prekini") { Task { await sacuvaj(); zatvori() } }
                    Spacer()
                    if puta > 1 { Text("×\(puta)").font(.naslov(24)).accessibilityLabel("Množilac \(puta)") }
                    Text("\(igra.poeni)").font(.naslov(24)).monospacedDigit().contentTransition(.numericText()).accessibilityLabel("\(igra.poeni) \(Jezik.poena(igra.poeni))")
                }
                .padding(.trailing, 20).padding(.leading, 8)
                HStack(alignment: .firstTextBaseline) {
                    Text("\(Int(ostaloRunda.rounded(.up)))").font(.system(size: 112, weight: .heavy)).tracking(-5).monospacedDigit()
                        .minimumScaleFactor(0.5).lineLimit(1).accessibilityLabel("Još \(Int(ostaloRunda.rounded(.up))) sekundi")
                    Spacer()
                    if zavrsnica { Text("Duplo").font(.naslov(26)).transition(.scale.combined(with: .opacity)) }
                }
                .padding(.horizontal, 20)
                Tvrdnja(iz: iz, otkriveno: otkriveno, ostalo: ostaloIzjava / Double(BrziKviz.sekundiPoIzjavi), nagovestaj: nagovestaj, odgovori: { odgovori($0) }) {
                    // Vreme pomera početak runde, pa sat dobija 10 sekundi.
                    PomociTraka(iskoriscena: $pomocIskoriscena,
                                polaPola: otkriveno == nil ? { stit = true } : nil,
                                nagovestaj: otkriveno == nil ? { nagovestaj = "Tačan odgovor počinje na „\(iz.tacanOdgovor.prefix(1).uppercased())”." } : nil,
                                vreme: { pocetak = pocetak.addingTimeInterval(10) },
                                preskok: otkriveno == nil ? { sledeca() } : nil,
                                polaPolaNaziv: "Štit", napomena: false)
                }
                .id(indeks)
            }
            .foregroundStyle(Color.tinta)
            .modifier(SvetlaTema(ukljuceno: true))
            .statusBarHidden()
            .background { NivoVremena(boja: .nebo, proslo: 1 - ostaloRunda / Double(BrziKviz.sekundiRunde)) }
            .onChange(of: Int(ostaloRunda)) { _, s in if s <= 0 { zavrsi() } }
            .onChange(of: Int(ostaloIzjava)) { _, s in if s <= 0 && otkriveno == nil { odgovori(nil) } }
        }
    }

    private var krajEkran: some View {
        VStack(alignment: .leading, spacing: 0) {
            KrugDugme(ikonica: "xmark", opis: "Zatvori") { zatvori() }.padding(.leading, -12)
            Text("Vreme je isteklo").font(.naslov(34)).padding(.top, 8)
            Text("\(igra.poeni)").font(.system(size: 132, weight: .heavy)).tracking(-6).monospacedDigit().minimumScaleFactor(0.4).lineLimit(1)
                .accessibilityLabel("\(igra.poeni) \(Jezik.poena(igra.poeni))")
            Text("\(igra.tacnih) tačnih, \(igra.netacnih) netačnih").font(.tekst(18, .bold))
            if !sesija.prijavljen { Text("Prijavi se da rezultat ode na rang listu.").font(.tekst(15)).padding(.top, 6) }
            Spacer()
            MaskotaSlika(maskota: .zig, velicina: 230).frame(maxWidth: .infinity)
            Daska().padding(.horizontal, -20)
            Button("Igraj ponovo") { Task { await ucitaj() } }.buttonStyle(.primarno).padding(.vertical, 20)
        }
        .padding(.horizontal, 20)
        .foregroundStyle(Color.tinta)
        .modifier(SvetlaTema(ukljuceno: true))
        .background { Color.nebo.ignoresSafeArea() }
        .task { await sacuvaj() }
    }

    private func ucitaj() async {
        do {
            pitanja = try await PaketPitanja.deljeni.ucitaj(.opste)
            igra = BrziKviz(); indeks = 0; kraj = false; sacuvano = false; otkriveno = nil; pomocIskoriscena = false; stit = false; zbirMs = 0
            pocetak = Date()
            sledeca()
        } catch { greska = error.localizedDescription }
    }

    private func dopuniAkoTreba() {
        guard pitanja.count - indeks < Self.dopunaIspod, !dopunaRadi else { return }
        dopunaRadi = true
        Task {
            if let nova = try? await PaketPitanja.deljeni.ucitaj(.opste) {
                let poznata = Set(pitanja.map(\.id))
                pitanja += nova.filter { !poznata.contains($0.id) }
            }
            dopunaRadi = false
        }
    }

    private func sledeca() {
        guard !pitanja.isEmpty else { return }
        izjava = BrziKviz.Izjava(pitanja[indeks % pitanja.count])
        indeks += 1
        dopuniAkoTreba()
        otkriveno = nil
        nagovestaj = nil
        pocetakIzjave = Date()
    }

    private func odgovori(_ kaze: Bool?) {
        guard let iz = izjava, otkriveno == nil, !kraj else { return }
        if kaze != nil { zbirMs += Int(Date().timeIntervalSince(pocetakIzjave) * 1000) }
        let pre = igra
        let zavrsnica = Double(BrziKviz.sekundiRunde) - Date().timeIntervalSince(pocetak) <= Double(BrziKviz.sekundiZavrsnice)
        otkriveno = igra.odgovor(iz, kaze: kaze, zavrsnica: zavrsnica)
        if stit, otkriveno == false {
            igra = pre
            stit = false
        }
        // Brzi kviz ima mnogo odgovora: tiše nego u ostalim igrama.
        Zvuk.pusti(otkriveno == true ? .tacno : kaze == nil ? .isteklo : .netacno, jacina: 0.3)
        Task {
            try? await Task.sleep(for: .milliseconds(700))
            if !kraj { sledeca() }
        }
    }

    private func zavrsi() { if !kraj { kraj = true; Zvuk.pusti(.kraj, jacina: 0.45) } }

    private func sacuvaj() async {
        guard !sacuvano, igra.tacnih + igra.netacnih > 0 else { return }
        sacuvano = true
        zavrsiPartiju(napredak, sesija, igra: "brzi", poeni: igra.poeni, tacnih: igra.tacnih, netacnih: igra.netacnih,
                      kategorija: "Opšte znanje", prosekMs: prosek(zbirMs, igra.tacnih + igra.netacnih))
        guard let id = sesija.korisnikId, let token = try? await sesija.vazeciToken() else { return }
        try? await Supabase.deljeni.upisi("quick_sessions", igra.red(korisnik: id, sekundi: Int(Date().timeIntervalSince(pocetak))), token: token)
    }
}

/// Tvrdnja sa karticom odgovora i dve polovine ekrana: levo netačno, desno tačno. Kartica se i prevlači.
struct Tvrdnja<Pomoc: View>: View {
    let iz: BrziKviz.Izjava
    let otkriveno: Bool?
    /// Deo vremena za ovu tvrdnju (1 = tek počela); nil gde tvrdnja nema svoj sat.
    var ostalo: Double? = nil
    var nagovestaj: String? = nil
    let odgovori: (Bool) -> Void
    @ViewBuilder var pomoc: Pomoc
    @State private var prevlacenje: CGFloat = 0
    private let prag: CGFloat = 90

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                Text(iz.pitanje).font(.naslov(27)).fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 20)
            }
            .scrollBounceBehavior(.basedOnSize)
            VStack(spacing: 10) {
                Text(iz.prikazano).font(.naslov(32)).multilineTextAlignment(.center).minimumScaleFactor(0.6)
                if let otkriveno {
                    Text(otkriveno ? "Tako je" : "Tačan odgovor: \(iz.tacanOdgovor)").font(.tekst(16, .bold))
                } else if let nagovestaj {
                    Text(nagovestaj).font(.tekst(15, .semibold))
                }
            }
            .foregroundStyle(otkriveno == nil ? Color.tinta : .white)
            .padding(20).frame(maxWidth: .infinity, minHeight: 150)
            .background(otkriveno.map { $0 ? Color(hex: 0x1B7A5A) : Color(hex: 0xD2441F) } ?? .white, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(alignment: .bottomLeading) {
                if let ostalo, otkriveno == nil {
                    GeometryReader { g in Color.tinta.frame(width: g.size.width * ostalo) }.frame(height: 5).accessibilityHidden(true)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .offset(x: prevlacenje).rotationEffect(.degrees(Double(prevlacenje) / 20))
            // Vlasnik 03.11: brže od dugmadi, prevuci karticu desno (tačno) ili levo (netačno).
            .gesture(DragGesture(minimumDistance: 12)
                .onChanged { v in if otkriveno == nil { prevlacenje = v.translation.width } }
                .onEnded { v in
                    withAnimation(.spring(duration: 0.3)) { prevlacenje = 0 }
                    if abs(v.translation.width) > prag, otkriveno == nil { odgovori(v.translation.width > 0) }
                })
            .accessibilityElement(children: .combine)
            .padding(.horizontal, 20)
            pomoc.padding(.horizontal, 20).padding(.vertical, 8)
            HStack(spacing: 0) {
                polovina("Netačno", "xmark", Color(hex: 0xD2441F), odgovor: false)
                polovina("Tačno", "checkmark", Color(hex: 0x1B7A5A), odgovor: true)
            }
            .disabled(otkriveno != nil)
        }
    }

    private func polovina(_ naziv: String, _ ikonica: String, _ boja: Color, odgovor: Bool) -> some View {
        // Polovina na koju kartica ide poraste.
        let raste = abs(prevlacenje) > 20 && (prevlacenje > 0) == odgovor
        return Button { odgovori(odgovor) } label: {
            VStack(spacing: 8) {
                Image(systemName: ikonica).font(.system(size: 34, weight: .heavy)).scaleEffect(raste ? 1.35 : 1)
                Text(naziv).font(.naslov(22))
            }
            .foregroundStyle(.white).frame(maxWidth: .infinity).frame(height: 132)
            .background { boja.ignoresSafeArea(edges: .bottom) }
            .contentShape(Rectangle())
        }
        .buttonStyle(BezPrigusenja())
        .animation(.spring(duration: 0.2), value: raste)
    }
}
