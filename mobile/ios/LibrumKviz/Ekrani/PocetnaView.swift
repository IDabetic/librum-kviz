import SwiftUI

/// Početna: polica sa igrama (Osvajač prvi), dnevni izazov i igre reči, polica tema
/// i nedeljni vrh. Stanja: offline traka, učitavanje i greška vrha.
struct PocetnaView: View {
    @Environment(Sesija.self) private var sesija
    @Environment(Napredak.self) private var napredak
    @Environment(Mreza.self) private var mreza

    @State private var vrh: Ucitano<[RangListaView.Red]> = Kes.ucitano("vrh-pocetna")
    @State private var pravila: KvizStavka?
    @State private var objasnjenje: Objasnjenje?
    /// Sačuvana partija Osvajanja (na ovom telefonu): „Nastavi partiju” iznad kartice.
    @State private var sacuvana: OsvajanjeModel.Nastavak?
    /// Obaveštenja iz admina (/majmun/obavestenja); zatvorena se pamte po id-u na ovom telefonu.
    @State private var obavestenja: [ObavestenjeAdmina] = []
    @AppStorage("obavestenja.zatvorena") private var zatvorenaTekst = ""
    private var zatvorena: Set<Int> { Set(zatvorenaTekst.split(separator: ",").compactMap { Int($0) }) }
    @State private var nastavak: OsvajanjeModel.Nastavak?
    /// Aktivna pitanja na serveru (kviz + knjige + kafana); nil dok ne stigne prvi odgovor.
    @State private var pitanjaUIgri: Int?
    private static let osvezavanjePitanja: Double = 30

    /// Koja knjiga na polici stoji koricom.
    @AppStorage("polica.izabrana") private var izabrana = 0
    @State private var otvorena: Knjiga?
    private var knjiga: Knjiga { Knjiga.naMestu(izabrana) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 12) {
                    zaglavlje
                    if !mreza.povezan { OfflineTraka() }
                    ForEach(obavestenja.filter { !zatvorena.contains($0.id) }) { o in karticaObavestenja(o) }
                }
                .padding(.horizontal, 18)
                VStack(spacing: 0) {
                    PolicaIgara(izabrana: $izabrana) { otvorena = $0 }
                    izabranaIgra.padding(.horizontal, 18).padding(.top, 16)
                }
                HStack(spacing: 12) { dnevniIzazov; igreReci }.padding(.horizontal, 18)
                VStack(spacing: 10) {
                    HStack {
                        Naslov(tekst: "Sa društvom", velicina: 24)
                        Spacer()
                        NavigationLink { IgraonicaView() } label: { Image(systemName: "square.grid.2x2.fill").font(.system(size: 19, weight: .bold)).foregroundStyle(Color.mastilo).frame(width: 44, height: 44) }.accessibilityLabel("Sve igre za društvo")
                    }
                    .padding(.horizontal, 18)
                    PolicaDrustva(igre: [.skejter, .mafija, .zurka, .neljutise, .brodovi, .polica, .agent, .jamb, .neboder])
                    HStack(spacing: 10) {
                        // Vlasnik 03.11: kvizovi za 2–8 igrača ili timove, protiv računara ili pravih igrača.
                        NavigationLink { TakmicenjeView() } label: { precica("Kviz sa ekipom", "person.3.fill", .zuta) }
                        NavigationLink { DrustvoIgraView() } label: { precica("Imam kod", "qrcode", .udubljeno) }
                    }
                    .buttonStyle(BezPrigusenja()).padding(.horizontal, 18).padding(.top, 6)
                }
                mozgalice.padding(.horizontal, 18)
                policaTema
                nedeljniVrh.padding(.horizontal, 18)
            }
            .padding(.top, 8).padding(.bottom, 24)
        }
        .navigationDestination(item: $otvorena) { k in
            if k.id == "karijera" { KarijeraView() } else if let s = KvizKatalog.stavka(k.id) { KvizOdrediste(stavka: s) }
        }
        .background(Papir())
        .toolbar(.hidden, for: .navigationBar)
        .overlay { if let pravila { PravilaList(stavka: pravila) { self.pravila = nil } } }
        .overlay { if let objasnjenje { ObjasnjenjeList(vrsta: objasnjenje) { self.objasnjenje = nil } } }
        .task { await ucitajVrh() }
        .onAppear { sacuvana = OsvajanjeModel.sacuvana() }
        .fullScreenCover(item: $nastavak, onDismiss: { sacuvana = OsvajanjeModel.sacuvana() }) { OsvajanjeIgraView(model: OsvajanjeModel(nastavak: $0)) }
        .refreshable { await ucitajVrh() }
        .task { await pratiPitanjaUIgri() }
        .task { obavestenja = (try? await Supabase.deljeni.rpc("aktivna_obavestenja", ["p_platforma": "ios"])) ?? [] }
    }

    private func karticaObavestenja(_ o: ObavestenjeAdmina) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "megaphone.fill").font(.system(size: 16, weight: .bold)).foregroundStyle(Color.tinta)
                .frame(width: 40, height: 40).background(Color.zuta, in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 4) {
                Text(o.naslov).font(.tekst(16, .bold)).foregroundStyle(Color.mastilo)
                Text(o.tekst).font(.tekst(14)).foregroundStyle(Color.sivaTekst).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Button { withAnimation { zatvorenaTekst = (Array(zatvorena) + [o.id]).map(String.init).joined(separator: ",") } } label: {
                Image(systemName: "xmark").font(.system(size: 13, weight: .bold)).foregroundStyle(Color.sivaTekst).frame(width: 32, height: 32)
            }
            .buttonStyle(.plain).accessibilityLabel("Zatvori obaveštenje")
        }
        .padding(14).mirna()
        .transition(.opacity)
    }

    /// Vlasnik 03.11: na ulazu piše koliko je pitanja u igri, uživo. `.task` se gasi kad početna nestane.
    private func pratiPitanjaUIgri() async {
        struct Brojevi: Decodable { let kviz, knjige, kafana: Int }
        while !Task.isCancelled {
            if let b: Brojevi = try? await Supabase.deljeni.rpc("pitanja_u_igri", [:]) {
                withAnimation { pitanjaUIgri = b.kviz + b.knjige + b.kafana }
            }
            try? await Task.sleep(for: .seconds(PocetnaView.osvezavanjePitanja))
        }
    }

    private var zaglavlje: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Naslov(tekst: Jezik.vokativ(sesija.nadimak).map { "Zdravo, \($0)!" } ?? "Šta igramo?", velicina: 32).lineLimit(1).minimumScaleFactor(0.6)
                Spacer(minLength: 8)
                Button { objasnjenje = .niz } label: {
                    Label("\(napredak.s.nizDana)", systemImage: "flame.fill").foregroundStyle(Color.roze).frame(minWidth: 44, minHeight: 44)
                }
                .accessibilityLabel("Niz od \(napredak.s.nizDana) dana, objašnjenje")
                Button { objasnjenje = .pomoci } label: {
                    Label("\(napredak.pomociOstalo())", systemImage: "lifepreserver").foregroundStyle(Color.mastilo).frame(minWidth: 44, minHeight: 44)
                }
                .accessibilityLabel("Danas još \(napredak.pomociOstalo()) od \(napredak.fondPomoci) pomoći, objašnjenje")
            }
            .font(.tekst(17, .bold)).labelStyle(TesnaOznaka())
            Button { objasnjenje = .nivo } label: {
                Text("Nivo \(napredak.nivo), \(napredak.titula)" + (pitanjaUIgri.map { ". U igri je \($0.formatted(.number.locale(.srpski))) pitanja." } ?? ""))
                    .font(.tekst(15)).monospacedDigit().contentTransition(.numericText()).foregroundStyle(Color.sivaTekst)
                    .lineLimit(1).minimumScaleFactor(0.8)
            }
            .accessibilityHint("Objašnjenje nivoa")
        }
        .buttonStyle(.plain)
    }

    private func precica(_ t: String, _ i: String, _ boja: Color) -> some View {
        HStack(spacing: 9) { Image(systemName: i).font(.system(size: 17, weight: .bold)); Text(t).font(.tekst(16, .bold)).lineLimit(1).minimumScaleFactor(0.8) }
            .foregroundStyle(boja == .zuta ? Color.tinta : .mastilo).frame(maxWidth: .infinity, minHeight: 52).background(boja, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
    }

    /// Ispod daske: ime izabrane igre, pravila i veliko „Igraj”. Osvajač sa započetom partijom nastavlja nju.
    private var izabranaIgra: some View {
        let n = knjiga.id == "osvajanje" ? sacuvana : nil
        return HStack(spacing: 4) {
            VStack(alignment: .leading, spacing: 2) {
                Naslov(tekst: knjiga.naslov, velicina: 26)
                Text(n.map { "Nastavi, krug \(min($0.stanje.krug, $0.stanje.ukupnoKrugova)) od \($0.stanje.ukupnoKrugova)" } ?? knjiga.opis)
                    .font(.tekst(15)).foregroundStyle(Color.sivaTekst).lineLimit(1).minimumScaleFactor(0.8)
            }
            Spacer(minLength: 8)
            if let s = KvizKatalog.stavka(knjiga.id) { KrugDugme(ikonica: "info.circle", opis: "Pravila: \(s.naslov)") { withAnimation { pravila = s } } }
            Button { if let n { nastavak = n } else { otvorena = knjiga } } label: {
                Image(systemName: "play.fill").font(.system(size: 20, weight: .bold)).foregroundStyle(Color.naMastilu)
                    .frame(width: 56, height: 56).background(Color.mastilo, in: Circle())
            }
            .buttonStyle(BezPrigusenja())
            .accessibilityLabel(n == nil ? "Igraj \(knjiga.naslov)" : "Nastavi partiju")
        }
    }

    @ViewBuilder private var dnevniIzazov: some View {
        if let s = KvizKatalog.stavka("dnevni") {
            let danas = Date()
            NavigationLink { KvizOdrediste(stavka: s) } label: {
                VStack(alignment: .leading, spacing: 0) {
                    Text(danas.formatted(.dateTime.day().locale(.srpski)).filter(\.isNumber)).font(.naslov(44)).tracking(-1.8)
                    Text(danas.formatted(.dateTime.month(.wide).locale(.srpski))).font(.tekst(17, .bold))
                    Spacer(minLength: 8)
                    Text("Dnevni izazov").font(.tekst(15, .semibold))
                }
                .foregroundStyle(.white)
                .padding(16).frame(maxWidth: .infinity, minHeight: 146, maxHeight: .infinity, alignment: .leading)
                .background(Color(hex: 0xD2441F), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .accessibilityElement(children: .combine)
            }
            .buttonStyle(BezPrigusenja())
        }
    }

    private var mozgalice: some View {
        NavigationLink { MozgaliceView() } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Mozgalice").font(.naslov(25)).tracking(-0.7)
                    Spacer()
                    Text("4 igre, po 100 nivoa").font(.tekst(15, .semibold))
                }
                HStack(spacing: 8) { ForEach(Mozgalica.allCases) { KoricaMozgalice(m: $0).clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous)) } }
            }
            .foregroundStyle(Color.tinta).padding(16).background(Color.zuta, in: RoundedRectangle(cornerRadius: 20, style: .continuous)).accessibilityElement(children: .combine)
        }
        .buttonStyle(BezPrigusenja())
    }

    private var igreReci: some View {
        NavigationLink { IgreReciView() } label: {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 4) {
                    ForEach(Array(zip("SLOVO", [Color(hex: 0x1B7A5A), .white, Color(hex: 0x1B7A5A), .zuta, .white]).enumerated()), id: \.offset) { _, p in
                        Text(String(p.0)).font(.system(size: 13, weight: .heavy)).foregroundStyle(p.1 == Color(hex: 0x1B7A5A) ? .white : Color.tinta)
                            .frame(maxWidth: 26).frame(height: 26).background(p.1, in: RoundedRectangle(cornerRadius: 5))
                    }
                }
                .accessibilityHidden(true)
                Spacer(minLength: 8)
                Text("Igre reči").font(.tekst(17, .bold))
                Text("6 zagonetki dnevno").font(.tekst(15)).lineLimit(1).minimumScaleFactor(0.8)
            }
            .foregroundStyle(Color.tinta)
            .padding(16).frame(maxWidth: .infinity, minHeight: 146, maxHeight: .infinity, alignment: .leading)
            .background(Color.nebo, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(BezPrigusenja())
    }

    /// Teme kao knjige na polici; broj pri dnu je najbolji rezultat od 10.
    private var policaTema: some View {
        let teme = KvizKatalog.sve.filter { $0.id.hasPrefix("tema-") || $0.id.hasPrefix("zanr-") }
        let sirine: [CGFloat] = [50, 44, 54, 46, 52], visine: [CGFloat] = [214, 196, 226, 204, 218, 190, 222]
        return VStack(spacing: 0) {
            HStack {
                Naslov(tekst: "Teme", velicina: 24)
                Spacer()
                NavigationLink { IstraziView() } label: {
                    Image(systemName: "square.grid.2x2.fill").font(.system(size: 19, weight: .bold)).foregroundStyle(Color.mastilo).frame(width: 44, height: 44)
                }
                .accessibilityLabel("Sve teme")
            }
            .padding(.horizontal, 18)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .bottom, spacing: 5) {
                    ForEach(Array(teme.enumerated()), id: \.element.id) { i, s in
                        NavigationLink { KvizOdrediste(stavka: s) } label: {
                            Hrbat(naslov: s.naslov, boja: Color(hex: ScenaTeme.boja(s.id)), slova: Color(hex: ScenaTeme.boja(s.id)).slova, sirina: sirine[i % 5], visina: visine[i % 7],
                                  broj: napredak.s.najbolje[s.id].map(String.init))
                        }
                        .buttonStyle(BezPrigusenja())
                    }
                }
                .padding(.horizontal, 18).padding(.top, 8)
            }
            Daska()
        }
    }

    @ViewBuilder private var nedeljniVrh: some View {
        HStack {
            Naslov(tekst: "Vrh nedelje", velicina: 24)
            Spacer()
            Text("Osvajač").font(.tekst(15, .semibold)).foregroundStyle(Color.sivaTekst)
        }
        switch vrh {
        case .ucitava:
            VStack(spacing: 8) { ForEach(0..<3, id: \.self) { _ in Skelet(visina: 52) } }
        case .greska(let poruka):
            StanjeEkrana(maskota: .lumi, naslov: "Lista se nije učitala", tekst: poruka, dugme: "Pokušaj ponovo") { Task { await ucitajVrh() } }
                .mirna()
        case .gotovo(let redovi) where redovi.isEmpty:
            StanjeEkrana(maskota: .bloop, naslov: "Još niko ove nedelje", tekst: "Odigraj Osvajača i zauzmi vrh liste.").mirna()
        case .gotovo(let redovi):
            Podijum(prvi: redovi.prefix(3).map { .init(id: $0.user_id, ime: $0.nadimak, avatar: $0.avatar, vrednost: $0.poeni.srpski) }) { ProfilIgracaView(id: $0) }
        }
    }

    private func ucitajVrh() async {
        if case .gotovo = vrh {} else { vrh = .ucitava }
        do {
            let v = try await RangListaView.ucitajVrh()
            vrh = .gotovo(v)
            Kes.sacuvaj(v, "vrh-pocetna")
        } catch { if case .gotovo = vrh {} else { vrh = .greska(error.localizedDescription) } }
    }
}

/// Šta znače vatrica, nivo i pomoći (docs/NAPREDAK.md), sa tvojim brojkama.
enum Objasnjenje { case niz, nivo, pomoci }

struct ObjasnjenjeList: View {
    @Environment(Napredak.self) private var napredak
    let vrsta: Objasnjenje
    let zatvori: () -> Void

    var body: some View {
        DonjiList(zatvori: zatvori) {
            VStack(alignment: .leading, spacing: 12) {
                switch vrsta {
                case .niz:
                    Naslov(tekst: "Niz: \(napredak.s.nizDana) \(napredak.s.nizDana == 1 ? "dan" : "dana")", velicina: 26)
                    stavke([
                        "Svaki dan u kom odigraš bar jednu partiju produžava niz. Preskočen dan ga vraća na 1.",
                        "3 dana zaredom: +1 pomoć dnevno. 7 dana: +2 pomoći dnevno.",
                        "Svaki dan niza dodaje 5% XP-a, najviše +50%.",
                        "Najduži niz: \(napredak.s.najduziNiz) dana.",
                    ])
                case .nivo:
                    let x = napredak.xpUNivou
                    Naslov(tekst: "Nivo \(napredak.nivo), \(napredak.titula)", velicina: 26)
                    ProgressView(value: Double(x.imam), total: Double(max(1, x.treba))).tint(Color.teal)
                    Text("\(x.imam) / \(x.treba) XP do nivoa \(napredak.nivo + 1)").font(.tekst(13, .semibold)).foregroundStyle(Color.sivaTekst)
                    stavke([
                        "XP: 10 po tačnom odgovoru, 20 za završenu partiju, 50 za pobedu, plus bonus niza.",
                        "Titule: Početnik (1), Znalac (5), Erudita (10), Mudrac (20), Legenda (35).",
                        "Nivo 2 otključava Slikare: majstori, nivo 3 Nemoguća pitanja.",
                        "Na svakih 5 nivoa dobijaš +1 pomoć dnevno (najviše +3).",
                    ])
                case .pomoci:
                    Naslov(tekst: "Pomoći: \(napredak.pomociOstalo()) od \(napredak.fondPomoci)", velicina: 26)
                    stavke([
                        "Jedna pomoć po partiji: 50/50, nagoveštaj, dodatno vreme ili preskok.",
                        "Dnevni fond je 7, +1 na svakih 5 nivoa i +1 ili +2 za niz dana (najviše 12).",
                        "Fond se puni 24 sata posle prve iskorišćene pomoći.",
                    ])
                }
                Button("Važi", action: zatvori).buttonStyle(.primarno).padding(.top, 6)
            }
        }
    }

    private func stavke(_ l: [String]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(l, id: \.self) { t in
                HStack(alignment: .top, spacing: 10) {
                    Circle().fill(Color.zuta).frame(width: 10, height: 10).padding(.top, 6)
                    Text(t).font(.tekst(15)).foregroundStyle(Color.mastilo).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

/// „Kako se igra” u donjem listu (pravila sa starog sajta, po pravilima aplikacije).
struct PravilaList: View {
    let stavka: KvizStavka
    let zatvori: () -> Void
    var body: some View {
        DonjiList(zatvori: zatvori) {
            VStack(alignment: .leading, spacing: 12) {
                // Osvajanje ima 20+ pravila: kad ne staju, skroluju se, a „Važi” ostaje vidljivo ispod.
                ViewThatFits(in: .vertical) {
                    spisak
                    ScrollView { spisak }.scrollIndicators(.visible)
                }
                Button("Važi", action: zatvori).buttonStyle(.primarno).padding(.top, 6)
            }
        }
    }

    private var spisak: some View {
        VStack(alignment: .leading, spacing: 12) {
            Naslov(tekst: "Kako se igra \(stavka.naslov)", velicina: 26)
            ForEach(Array(stavka.pravila.enumerated()), id: \.offset) { i, t in
                HStack(alignment: .top, spacing: 10) {
                    Text("\(i + 1)").font(.tekst(13, .bold)).foregroundStyle(Color.tinta).frame(width: 26, height: 26)
                        .background(Color(hex: stavka.boja), in: Circle())
                    Text(t).font(.tekst(15)).foregroundStyle(Color.mastilo).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}


/// Ikonica i broj jedno uz drugo.
struct TesnaOznaka: LabelStyle {
    func makeBody(configuration: Configuration) -> some View { HStack(spacing: 4) { configuration.icon; configuration.title } }
}

/// Obaveštenje iz admina (RPC aktivna_obavestenja).
struct ObavestenjeAdmina: Decodable, Identifiable { let id: Int; let naslov: String; let tekst: String }
