import SwiftUI
import UserNotifications

/// Upoznavanje iz kita (Onboarding): tri slajda, interesovanja, drugar, dnevni cilj,
/// obaveštenja, probno zagrevanje i „Spreman si”. Na kraju upisuje izbore u Napredak.
struct UvodView: View {
    @Environment(Napredak.self) private var napredak

    enum Korak: Int, CaseIterable { case slajdovi, interesovanja, drugar, cilj, obavestenja, zagrevanje, priprema, gotovo }
    #if DEBUG
    @State private var korak: Korak = LibrumKvizApp.uvodProba.flatMap(Korak.init) ?? .slajdovi
    #else
    @State private var korak: Korak = .slajdovi
    #endif
    @State private var interesovanja: Set<String> = []
    @State private var maskota: Maskota = .mimi
    @State private var cilj = 3
    @State private var podsetnik = true
    static let najvecaSirina: CGFloat = 560

    var body: some View {
        VStack(spacing: 0) {
            if ![.slajdovi, .priprema, .gotovo].contains(korak) {
                HStack {
                    KrugDugme(ikonica: "chevron.left", opis: "Nazad") { nazad() }
                    Spacer()
                    CrticeKoraka(ukupno: 5, trenutni: korak.rawValue - 1)
                    Spacer()
                    preskoci
                }
                .padding(.horizontal, 20).padding(.top, 8)
            }
            Group {
                switch korak {
                case .slajdovi: UvodSlajdovi(preskoci: zavrsi) { idi(.interesovanja) }
                case .interesovanja: UvodInteresovanja(izabrano: $interesovanja) { idi(.drugar) }
                case .drugar: UvodDrugar(maskota: $maskota) { idi(.cilj) }
                case .cilj: UvodCilj(cilj: $cilj, podsetnik: $podsetnik) { idi(.obavestenja) }
                case .obavestenja: UvodObavestenja(maskota: maskota) { idi(.zagrevanje) }
                case .zagrevanje: UvodZagrevanje(maskota: maskota) { idi(.priprema) }
                case .priprema: UvodPriprema(interesovanja: Array(interesovanja)) { zavrsiIzbore(); idi(.gotovo) }
                case .gotovo: UvodGotovo(maskota: maskota) { napredak.podesi { $0.uvodZavrsen = true } }
                }
            }
            .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading)).combined(with: .opacity))
        }
        // Na iPadu uvod ostaje širine telefona, na sredini (inače se kartice razvuku preko celog ekrana).
        .frame(maxWidth: Self.najvecaSirina)
        .frame(maxWidth: .infinity)
        // Zagrevanje je pravo pitanje: puna boja i vreme koje pada, kao u igri.
        .ekranPitanja(bezTrake: korak == .slajdovi || korak == .gotovo)
    }

    private var preskoci: some View {
        Button("Preskoči", action: zavrsi).font(.tekst(14, .semibold)).foregroundStyle(Color.sivaTekst)
    }

    private func idi(_ k: Korak) { withAnimation(.spring(duration: 0.4)) { korak = k } }
    private func nazad() { if let pre = Korak(rawValue: korak.rawValue - 1) { withAnimation(.spring(duration: 0.4)) { korak = pre } } }

    private func zavrsiIzbore() {
        napredak.podesi {
            $0.interesovanja = Array(interesovanja)
            $0.maskota = maskota.rawValue
            $0.cilj = cilj
            $0.podsetnik = podsetnik
        }
        Task { await napredak.zakaziPodsetnik() }
    }

    /// „Preskoči” zadržava podrazumevane izbore i odmah otvara aplikaciju.
    private func zavrsi() { zavrsiIzbore(); napredak.podesi { $0.uvodZavrsen = true } }
}

// MARK: 01 Uvodni slajdovi

private struct UvodSlajdovi: View {
    let preskoci: () -> Void
    let dalje: () -> Void
    @State private var strana = 0

    private static let slajdovi: [(naslov: String, tekst: String, boja: Color, tamna: Bool)] = [
        ("Kviz o svemu,\nkad god!", "Opšte znanje, knjige, geografija i svet. Nova pitanja stižu svaki dan.", .narandzasta, false),
        ("Izazovi društvo\nuživo!", "Duel jedan na jedan u realnom vremenu. Vidi ko stvarno zna.", Color(hex: 0xD2441F), true),
        ("Sakupljaj bedževe,\npenji se!", "Čuvaj niz, otključaj bedževe i popni se na nedeljnu rang listu.", Color(hex: 0x1B7A5A), true),
    ]

    var body: some View {
        let tamna = Self.slajdovi[strana].tamna
        VStack(spacing: 0) {
            HStack {
                CrticeKoraka(ukupno: 3, trenutni: strana)
                Spacer()
                Button("Preskoči", action: preskoci).font(.tekst(15, .semibold)).frame(minHeight: 44)
            }
            .padding(.horizontal, 20)
            TabView(selection: $strana) {
                ForEach(Self.slajdovi.indices, id: \.self) { i in
                    let s = Self.slajdovi[i]
                    VStack(alignment: .leading, spacing: 12) {
                        Text(s.naslov).font(.naslov(40)).tracking(-1.4).fixedSize(horizontal: false, vertical: true)
                        Text(s.tekst).font(.tekst(17)).fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 12)
                        crtez(i).frame(maxWidth: .infinity)
                    }
                    .foregroundStyle(s.tamna ? .white : Color.tinta)
                    .padding(.horizontal, 20).padding(.top, 20)
                    .tag(i)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            Button(strana < 2 ? "Dalje" : "Krenimo") {
                if strana < 2 { withAnimation { strana += 1 } } else { dalje() }
            }
            .buttonStyle(.primarno).padding(.horizontal, 20).padding(.vertical, 14)
            .background { Color(tamna ? .black : .white).opacity(0.001) }
        }
        .foregroundStyle(tamna ? .white : Color.tinta)
        .environment(\.colorScheme, tamna ? .dark : .light)
        .background { Self.slajdovi[strana].boja.ignoresSafeArea().animation(.easeInOut(duration: 0.35), value: strana) }
        .statusBarHidden()
    }

    @ViewBuilder private func crtez(_ i: Int) -> some View {
        switch i {
        case 0:
            VStack(alignment: .leading, spacing: 0) {
                Text("160.000+").font(.system(size: 84, weight: .heavy)).tracking(-5).lineLimit(1).minimumScaleFactor(0.6)
                Text("pitanja").font(.naslov(26)).padding(.bottom, 18)
                RedKnjiga(visina: 0.72).padding(.horizontal, -20)
            }
        case 1:
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    Text("3").frame(maxWidth: .infinity)
                    Text(":").opacity(0.6)
                    Text("2").frame(maxWidth: .infinity)
                }
                .font(.system(size: 130, weight: .heavy))
                .accessibilityLabel("Tri prema dva")
                HStack(alignment: .bottom, spacing: 12) {
                    MaskotaSlika(maskota: .bloop, velicina: 164)
                    MaskotaSlika(maskota: .lumi, velicina: 164)
                }
                
                Color.tinta.frame(height: 7).padding(.horizontal, -20)
            }
        default:
            VStack(spacing: 0) {
                HStack(alignment: .bottom, spacing: 8) {
                    postolje("2", .nebo, 96, nil)
                    postolje("1", .zuta, 168, .zig)
                    postolje("3", .narandzasta, 62, nil)
                }
                Color.tinta.frame(height: 7).padding(.horizontal, -20)
            }
            .accessibilityHidden(true)
        }
    }

    /// Postolje je knjiga koja leži na polici mesta: broj je na hrbatu.
    private func postolje(_ mesto: String, _ boja: Color, _ visina: CGFloat, _ m: Maskota?) -> some View {
        VStack(spacing: 0) {
            if let m { MaskotaSlika(maskota: m, velicina: 118).zIndex(1) }
            UnevenRoundedRectangle(topLeadingRadius: 8, topTrailingRadius: 8).fill(boja).frame(height: visina)
                .overlay { Text(mesto).font(.system(size: 54, weight: .heavy)).foregroundStyle(Color.tinta) }
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: 02 Interesovanja

private struct UvodInteresovanja: View {
    @Binding var izabrano: Set<String>
    let dalje: () -> Void
    @State private var teme: Ucitano<[Tema]> = .ucitava

    struct Tema: Hashable { let naziv: String; let ikonica: String; let boja: Color; var slova: Color = .white }
    static let minimum = 3

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Naslov(tekst: "Šta te\nzanima?", velicina: 36).padding(.top, 18)
            Text("Izaberi bar tri i složi svoju policu.").font(.tekst(15)).foregroundStyle(Color.sivaTekst)
            ScrollView {
                switch teme {
                case .ucitava:
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
                        ForEach(0..<9, id: \.self) { _ in Skelet(visina: 104, radijus: 20) }
                    }
                    .padding(.vertical, 14)
                case .greska(let poruka):
                    StanjeEkrana(maskota: .lumi, naslov: "Teme nisu stigle", tekst: poruka, dugme: "Pokušaj ponovo") { Task { await ucitaj() } }
                case .gotovo(let lista):
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
                        ForEach(lista, id: \.self) { t in plocica(t) }
                    }
                    .padding(.vertical, 14)
                }
            }
            mojaPolica
            Button("Nastavi", action: dalje).buttonStyle(.primarno).disabled(izabrano.count < Self.minimum).padding(.bottom, 12)
        }
        .padding(.horizontal, 20)
        .task { await ucitaj() }
    }

    private var poruka: String {
        switch izabrano.count {
        case 0: "Polica je prazna"
        case 1..<Self.minimum: "Još \(Self.minimum - izabrano.count) do kraja"
        default: "Na polici: \(izabrano.count)"
        }
    }

    /// Svaka izabrana tema odmah stane na policu kao knjiga.
    private var mojaPolica: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(poruka).font(.tekst(15, .bold)).foregroundStyle(Color.mastilo).contentTransition(.numericText())
            VStack(spacing: 0) {
                HStack(alignment: .bottom, spacing: 4) {
                    ForEach(sve.filter { izabrano.contains($0.naziv) }, id: \.self) { t in
                        let i = abs(sve.firstIndex(of: t) ?? 0)
                        Hrbat(boja: t.boja, slova: t.slova, sirina: [26, 30, 24, 28][i % 4], visina: [70, 62, 76, 66, 72][i % 5])
                            .overlay { Image(systemName: t.ikonica).font(.system(size: 13, weight: .bold)).foregroundStyle(t.slova).padding(.top, 14) }
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading).frame(height: 78, alignment: .bottom).clipped()
                Daska().padding(.horizontal, -20)
            }
        }
        .animation(.spring(duration: 0.4, bounce: 0.25), value: izabrano)
        .padding(.bottom, 14)
        .accessibilityElement(children: .combine)
    }
    private var sve: [Tema] { if case .gotovo(let l) = teme { l } else { [] } }

    private func plocica(_ t: Tema) -> some View {
        let da = izabrano.contains(t.naziv)
        return Button {
            if da { izabrano.remove(t.naziv) } else { izabrano.insert(t.naziv) }
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                Text(t.naziv).font(.tekst(14, .bold)).lineLimit(2).minimumScaleFactor(0.75).multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                HStack {
                    Image(systemName: da ? "checkmark" : t.ikonica).font(.system(size: 21, weight: .bold)).contentTransition(.symbolEffect(.replace))
                    Spacer(minLength: 0)
                }
            }
            .foregroundStyle(da ? t.slova : Color.mastilo)
            .padding(.vertical, 12).padding(.leading, 17).padding(.trailing, 8)
            .frame(maxWidth: .infinity, minHeight: 112, alignment: .topLeading)
            .background(da ? t.boja : Color.kartica)
            .overlay(alignment: .leading) { (da ? Color.black.opacity(0.16) : t.boja).frame(width: 7) }
            .clipShape(UnevenRoundedRectangle(topLeadingRadius: 4, bottomLeadingRadius: 4, bottomTrailingRadius: 13, topTrailingRadius: 13, style: .continuous))
        }
        .buttonStyle(BezPrigusenja())
        .accessibilityAddTraits(da ? .isSelected : [])
    }

    /// Teme su žanrovi iz stvarnog fonda Book pitanja, plus opšte znanje i geografija.
    private func ucitaj() async {
        teme = .ucitava
        do {
            // Paket se učitava da bi prvi kviz radio i bez mreže; spisak žanrova je stalan.
            _ = try await PaketPitanja.deljeni.ucitaj(.book)
            let zanrovi = KvizKatalog.zanrovi
            let boje: [(Color, Color)] = [(Color(hex: 0xD2441F), .white), (.ljubicasta, .white), (.narandzasta, .tinta), (.nebo, .tinta), (Color(hex: 0x1B7A5A), .white), (.bordo, .white), (.zuta, .tinta)]
            teme = .gotovo([Tema(naziv: "Opšte znanje", ikonica: "lightbulb", boja: .zuta, slova: .tinta),
                            Tema(naziv: "Geografija", ikonica: "globe.europe.africa", boja: .plava),
                            Tema(naziv: "Knjige", ikonica: "book", boja: Color(hex: 0x1B7A5A))]
                + zanrovi.enumerated().map { i, z in Tema(naziv: z, ikonica: KvizKatalog.ikonica(zanra: z), boja: boje[i % boje.count].0, slova: boje[i % boje.count].1) })
        } catch {
            teme = .greska("Police sa kvizovima su se zaljuljale. Proveri internet i pokušaj ponovo.")
        }
    }
}

// MARK: 03 Drugar

private struct UvodDrugar: View {
    @Binding var maskota: Maskota
    let dalje: () -> Void

    static let opisi: [(Maskota, String, String, Color)] = [
        (.mimi, "Kraljica nagoveštaja", "Pričljiva, radoznala i uvek ima trag u rukavu.", .narandzasta),
        (.zig, "Demon brzine", "Brz, neustrašiv i voli igru na vreme. Nikad ne preskače izazov.", .zuta),
        (.bloop, "Navijač", "Uvek raspoložen, nikad ne osuđuje. Slavi svaki tačan odgovor.", .nebo),
        (.lumi, "Mudrica", "Mirna i pametna. Objasni zašto je odgovor tačan.", Color(hex: 0xFBE9C2)),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Naslov(tekst: "Izaberi svog\ndrugara", velicina: 36).padding(.top, 18)
            Text("Navija za tebe i šapuće nagoveštaje.").font(.tekst(15)).foregroundStyle(Color.sivaTekst)
            TabView(selection: $maskota) {
                ForEach(Self.opisi, id: \.0) { m, uloga, opis, boja in
                    VStack(alignment: .leading, spacing: 0) {
                        Text(uloga).font(.tekst(15, .semibold))
                        Text(m.rawValue).font(.system(size: 64, weight: .heavy)).tracking(-3)
                        Text(opis).font(.tekst(16)).fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 8)
                        MaskotaSlika(maskota: m, velicina: 230).frame(maxWidth: .infinity)
                    }
                    .foregroundStyle(Color.tinta)
                    .padding(22)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .padding(.bottom, -22)
                    .background(boja)
                    .clipShape(UnevenRoundedRectangle(topLeadingRadius: 6, bottomLeadingRadius: 6, bottomTrailingRadius: 26, topTrailingRadius: 26, style: .continuous))
                    .padding(.vertical, 12).padding(.horizontal, 2)
                    .tag(m)
                    .accessibilityElement(children: .combine)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            HStack { Spacer(); CrticeKoraka(ukupno: 4, trenutni: Self.opisi.firstIndex { $0.0 == maskota } ?? 0); Spacer() }
            Button("Biram \(maskota.rawValue)", action: dalje).buttonStyle(.primarno).padding(.bottom, 12)
        }
        .padding(.horizontal, 20)
    }
}

// MARK: 04 Dnevni cilj

private struct UvodCilj: View {
    @Binding var cilj: Int
    @Binding var podsetnik: Bool
    let dalje: () -> Void

    static let nivoi: [(Int, String, String, Color)] = [
        (1, "Opušteno", "~3 min", .plava), (3, "Redovno", "~10 min", Color(hex: 0x1B7A5A)), (5, "Ozbiljno", "~15 min", .zuta), (10, "Kviz zver", "~30 min", Color(hex: 0xD2441F)),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Naslov(tekst: "Postavi dnevni\ncilj", velicina: 36).padding(.top, 18)
            Text("Mali nizovi donose velike pobede. Možeš da promeniš kad hoćeš.").font(.tekst(15)).foregroundStyle(Color.sivaTekst)
            ScrollView {
                VStack(spacing: 10) {
                    gomile
                    if let n = Self.nivoi.first(where: { $0.0 == cilj }) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(n.1).font(.naslov(30)).tracking(-0.9).foregroundStyle(Color.mastilo)
                            Text("\(cilj == 1 ? "1 kviz" : cilj < 5 ? "\(cilj) kviza" : "\(cilj) kvizova") dnevno, \(n.2)").font(.tekst(17)).foregroundStyle(Color.sivaTekst)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading).padding(.top, 14).padding(.bottom, 16)
                    }
                    HStack(spacing: 14) {
                        Image(systemName: podsetnik ? "bell" : "bell.slash").font(.system(size: 18, weight: .semibold)).frame(width: 44, height: 44)
                            .background(Color.udubljeno, in: RoundedRectangle(cornerRadius: 12))
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Dnevni podsetnik").font(.tekst(16, .bold))
                            Text(podsetnik ? "19:30, svaki dan" : "Isključen, nećemo te budžiti").font(.tekst(13)).foregroundStyle(Color.sivaTekst)
                        }
                        Spacer()
                        Prekidac(ukljuceno: $podsetnik, naziv: "Dnevni podsetnik")
                    }
                    .padding(14).mirna()
                }
                .padding(.vertical, 12)
            }
            .scrollClipDisabled()
            Button("Nastavi", action: dalje).buttonStyle(.primarno).padding(.bottom, 12)
        }
        .padding(.horizontal, 20)
    }
}

private extension UvodCilj {
    /// Cilj se bira visinom gomile: svaka knjiga je jedan kviz dnevno.
    var gomile: some View {
        VStack(spacing: 0) {
            HStack(alignment: .bottom, spacing: 12) {
                ForEach(Self.nivoi, id: \.0) { broj, naziv, trajanje, boja in
                    let da = cilj == broj
                    Button { withAnimation(.spring(duration: 0.35, bounce: 0.3)) { cilj = broj } } label: {
                        VStack(spacing: 0) {
                            Text("\(broj)").font(.system(size: da ? 44 : 26, weight: .heavy)).foregroundStyle(da ? Color.mastilo : .sivaTekst).padding(.bottom, 8)
                            ForEach(0..<broj, id: \.self) { i in
                                RoundedRectangle(cornerRadius: 3).fill(da ? boja : Color.kremTamnija)
                                    .overlay(alignment: .leading) { Color.white.opacity(0.45).frame(width: 3).padding(.leading, 9) }
                                    .frame(height: 16).offset(x: [0, 4, -3, 2, -4][i % 5]).padding(.bottom, 1)
                            }
                        }
                        .padding(.horizontal, 4)
                        .frame(maxWidth: .infinity, minHeight: 236, alignment: .bottom).contentShape(Rectangle())
                    }
                    .buttonStyle(BezPrigusenja())
                    .accessibilityLabel("\(naziv), \(broj) dnevno, \(trajanje)")
                    .accessibilityAddTraits(da ? .isSelected : [])
                }
            }
            Daska().padding(.horizontal, -20)
        }
        .sensoryFeedback(.selection, trigger: cilj)
    }
}

/// Prekidač u bojama kita (teal kad je uključen).
struct Prekidac: View {
    @Binding var ukljuceno: Bool
    let naziv: String
    var body: some View {
        Button { withAnimation(.spring(duration: 0.25)) { ukljuceno.toggle() } } label: {
            ZStack(alignment: ukljuceno ? .trailing : .leading) {
                RoundedRectangle(cornerRadius: 16).fill(ukljuceno ? Color.teal : Color.udubljeno).frame(width: 54, height: 32)
                Circle().fill(Color.white).frame(width: 22, height: 22).padding(5)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(naziv)
        .accessibilityValue(ukljuceno ? "Uključeno" : "Isključeno")
        .accessibilityAddTraits(.isToggle)
    }
}

// MARK: 05 Obaveštenja

private struct UvodObavestenja: View {
    let maskota: Maskota
    let dalje: () -> Void
    @State private var odbijeno = false

    var body: some View {
        VStack(spacing: 14) {
            Spacer()
            LikNaPolici(maskota: maskota, velicina: 210)
                .overlay(alignment: .topTrailing) {
                    Image(systemName: odbijeno ? "bell.slash.fill" : "bell.fill").font(.system(size: 44, weight: .bold)).foregroundStyle(Color.zuta)
                        .symbolEffect(.bounce, value: odbijeno).offset(x: -6, y: -26)
                }
            Naslov(tekst: odbijeno ? "Bez obaveštenja,\nbez problema" : "Ne propusti\nnijedan duel!", velicina: 32).multilineTextAlignment(.center)
            Text(odbijeno ? "Obaveštenja možeš da uključiš kad hoćeš u Podešavanjima. Tvom nizu ćeš nedostajati." :
                    "Javimo ti kad te drug izazove, kad je niz u opasnosti ili stigne novi kviz.")
                .font(.tekst(15)).foregroundStyle(Color.sivaTekst).multilineTextAlignment(.center).padding(.horizontal, 10)
            if !odbijeno {
                HStack(spacing: 12) {
                    AvatarSlika(avatar: AvatarSlika.bota("Ana"), velicina: 42)
                    VStack(alignment: .leading, spacing: 2) {
                        Oznaka(tekst: "Librum igre")
                        Text("Ana te izaziva na duel iz geografije!").font(.tekst(14, .bold))
                    }
                    Spacer()
                    Text("sada").font(.tekst(12)).foregroundStyle(Color.sivaTekst)
                }
                .padding(12).pop(radijus: 18).padding(.top, 8)
                .accessibilityLabel("Primer obaveštenja")
            }
            Spacer()
            if odbijeno {
                Button("Nastavi", action: dalje).buttonStyle(.primarno)
            } else {
                Button("Uključi obaveštenja") { Task { await trazi() } }.buttonStyle(.primarno)
                Button("Možda kasnije") { withAnimation { odbijeno = true } }.buttonStyle(.sekundarno)
            }
        }
        .padding(.horizontal, 20).padding(.bottom, 12)
    }

    private func trazi() async {
        let dozvoljeno = (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound])) ?? false
        if dozvoljeno { dalje() } else { withAnimation { odbijeno = true } }
    }
}

// MARK: 06 Zagrevanje

private struct UvodZagrevanje: View {
    let maskota: Maskota
    let dalje: () -> Void

    static let pitanja: [(String, [String], Int, String)] = [
        ("Koja planeta se zove Crvena planeta?", ["Venera", "Mars", "Jupiter", "Merkur"], 1, "Mars je crven zbog gvožđe-oksida, odnosno rđe na površini."),
        ("Ko je napisao roman „Na Drini ćuprija”?", ["Meša Selimović", "Miloš Crnjanski", "Ivo Andrić", "Branko Ćopić"], 2, "Ivo Andrić je 1961. dobio Nobelovu nagradu za književnost."),
        ("Koji je glavni grad Australije?", ["Sidnej", "Melburn", "Pert", "Kanbera"], 3, "Kanbera je građena kao kompromis između Sidneja i Melburna."),
    ]
    static let sekundi = 12

    @State private var redni = 0
    @State private var izabran: Int?
    @State private var isteklo = false
    @State private var sklonjeni: Set<Int> = []
    @State private var nagovestaj = false
    @State private var pocetak = Date()
    @State private var zamrznuto: Date?

    private var p: (String, [String], Int, String) { Self.pitanja[redni] }
    private var otkriveno: Bool { izabran != nil || isteklo }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                Text("Zagrevanje, pitanje \(redni + 1) od 3").font(.tekst(15, .semibold)).foregroundStyle(.white)
                Spacer()
                TimelineView(.periodic(from: .now, by: 0.25)) { k in
                    let ostalo = max(0, Self.sekundi - Int((zamrznuto ?? k.date).timeIntervalSince(pocetak)))
                    Text("\(ostalo)").font(.system(size: 48, weight: .heavy)).tracking(-2).monospacedDigit().foregroundStyle(.white)
                        .accessibilityLabel("Još \(ostalo) sekundi")
                        .onChange(of: ostalo) { _, o in if o == 0 && !otkriveno { zamrznuto = Date(); withAnimation { isteklo = true } } }
                }
            }
            .padding(.top, 14)
            Text(p.0).font(.naslov(27)).tracking(-0.8).foregroundStyle(.white).fixedSize(horizontal: false, vertical: true).padding(.bottom, 8)
            ForEach(p.1.indices, id: \.self) { i in
                OdgovorDugme(slovo: ["A", "B", "C", "D"][i], tekst: p.1[i], stanje: stanje(i)) { odgovori(i) }
                    .padding(.trailing, -16)
                    .disabled(otkriveno || sklonjeni.contains(i))
                    .opacity(sklonjeni.contains(i) && !otkriveno ? 0.3 : 1)
            }
            .animation(.easeInOut(duration: 0.25), value: otkriveno)
            Spacer(minLength: 0)
            if otkriveno {
                MaskotaKaze(maskota: maskota, tekst: komentar)
                Button(redni < 2 ? "Sledeće pitanje" : "Završi zagrevanje") { sledece() }.buttonStyle(.primarno)
            } else {
                MaskotaKaze(maskota: maskota, tekst: nagovestaj ? "Dva netačna su sklonjena. Ostala su dva, biraj pametno." :
                                "Zapelo? Tapni sijalicu za nagoveštaj. U igri imaš 7 pomoći dnevno.")
                Button { withAnimation { iskoristiNagovestaj() } } label: { Image(systemName: "lightbulb") }
                    .buttonStyle(.zuto).disabled(nagovestaj).accessibilityLabel("Nagoveštaj")
            }
        }
        .padding(.horizontal, 16).padding(.bottom, 12)
        .preference(key: VremePitanja.self, value: .init(boja: .plava, pocetak: pocetak, sekundi: Self.sekundi, kraj: zamrznuto, stoji: false))
        .sensoryFeedback(trigger: otkriveno) { _, novo in novo ? (izabran == p.2 ? .success : .error) : nil }
    }

    private var komentar: String {
        if isteklo && izabran == nil { return "Bez brige, sat pobedi svakoga ponekad. Tačno je: \(p.1[p.2]). \(p.3)" }
        return izabran == p.2 ? "Bravo! \(p.3)" : "Blizu! Tačno je \(p.1[p.2]). \(p.3)"
    }

    private func stanje(_ i: Int) -> OdgovorDugme.Stanje {
        guard otkriveno else { return .obicno }
        if i == p.2 { return .tacno }
        return i == izabran ? .netacno : .bledo
    }

    private func odgovori(_ i: Int) { zamrznuto = Date(); withAnimation { izabran = i } }

    private func iskoristiNagovestaj() {
        nagovestaj = true
        sklonjeni = Set(p.1.indices.filter { $0 != p.2 }.shuffled().prefix(2))
    }

    private func sledece() {
        guard redni < 2 else { dalje(); return }
        withAnimation {
            redni += 1; izabran = nil; isteklo = false; sklonjeni = []; nagovestaj = false; pocetak = Date(); zamrznuto = nil
        }
    }
}

// MARK: 07 Priprema i kraj

private struct UvodPriprema: View {
    let interesovanja: [String]
    let gotovo: () -> Void
    @State private var korak = 0

    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            RedKnjiga(visina: 0.8).padding(.horizontal, -30)
            Naslov(tekst: "Slažemo tvoje\nkvizove…", velicina: 32).multilineTextAlignment(.center)
            Text(interesovanja.isEmpty ? "Mešamo sve teme za tebe." : "Mešamo \(interesovanja.prefix(3).joined(separator: ", ")) samo za tebe.")
                .font(.tekst(15)).foregroundStyle(Color.sivaTekst).multilineTextAlignment(.center)
            VStack(alignment: .leading, spacing: 12) {
                stavka("Biramo tvoje teme", 0)
                stavka("Pogađamo tvoj nivo", 1)
                stavka("Slažemo današnje kvizove", 2)
            }
            .padding(.top, 10)
            Spacer()
        }
        .padding(.horizontal, 30)
        .task {
            for i in 1...3 { try? await Task.sleep(for: .milliseconds(700)); withAnimation { korak = i } }
            try? await Task.sleep(for: .milliseconds(400))
            gotovo()
        }
        .accessibilityElement(children: .combine)
    }

    private func stavka(_ tekst: String, _ i: Int) -> some View {
        HStack(spacing: 10) {
            Image(systemName: korak > i ? "checkmark.circle.fill" : korak == i ? "circle.dotted" : "circle")
                .font(.system(size: 20)).foregroundStyle(korak > i ? Color.teal : korak == i ? Color.roze : Color.kremTamnija)
            Text(tekst).font(.tekst(15, korak == i ? .bold : .medium)).foregroundStyle(korak >= i ? Color.mastilo : .sivaTekst)
        }
    }
}

private struct UvodGotovo: View {
    @Environment(Napredak.self) private var napredak
    let maskota: Maskota
    let kreni: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Spacer()
            MaskotaSlika(maskota: maskota, velicina: 250).accessibilityHidden(true).padding(.bottom, -16)
            Color.tinta.frame(height: 7).padding(.horizontal, -20).padding(.bottom, 14)
            Oznaka(tekst: "Bedž otključan", boja: .white)
            Naslov(tekst: "Sve je spremno,\nnovajlijo!", velicina: 36).multilineTextAlignment(.center)
            Text("Svaki dan imaš \(Napredak.pomociDnevno) pomoći za sve igre. \(napredak.s.cilj) kviza dnevno čuvaju niz.")
                .font(.tekst(16)).multilineTextAlignment(.center)
            HStack(spacing: 10) {
                Label("\(Napredak.pomociDnevno) pomoći dnevno", systemImage: "lifepreserver")
                Label("Dan 1 niza", systemImage: "flame")
            }
            .font(.tekst(13, .bold))
            Spacer()
            Button("Igraj prvi kviz", action: kreni).buttonStyle(.primarno)
        }
        .padding(.horizontal, 20).padding(.bottom, 12)
        .foregroundStyle(.white)
        .environment(\.colorScheme, .dark)
        .background { Color(hex: 0x1B7A5A).ignoresSafeArea() }
        .statusBarHidden()
    }
}
