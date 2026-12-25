import SwiftUI

/// Sa društvom: prvo koliko vas je, pa samo igre koje su za toliko ljudi. Ceo ekran uzima boju izabrane igre.
struct IgraonicaView: View {
    @Environment(\.dismiss) private var zatvori
    @Environment(\.accessibilityReduceMotion) private var bezPokreta
    @AppStorage("igraonica.ljudi") private var ljudi = 4
    @State private var izabrana: IgraDrustva? = .mafija
    @State private var kodovi = false
    @State private var otvorena: IgraDrustva?
    private static let lica = ["Ana", "Max", "Luna", "Đole", "Sara", "Pera", "Mila", "Zig", "Mimi", "Bloop", "Lumi", "Milica"]
    private var igre: [IgraDrustva] { IgraDrustva.redom.filter { $0.za(ljudi) } }
    private var igra: IgraDrustva { izabrana.flatMap { igre.contains($0) ? $0 : nil } ?? igre[0] }

    var body: some View {
        GeometryReader { g in
            let visina = min(390, max(170, g.size.height - 478))
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 0) {
                    KrugDugme(ikonica: "chevron.left", opis: "Nazad") { zatvori() }
                    Spacer()
                    KrugDugme(ikonica: "qrcode", opis: "Uđi u sobu kodom") { kodovi = true }
                    NavigationLink { LigaView() } label: { Image(systemName: "trophy.fill").font(.system(size: 19, weight: .bold)).frame(width: 44, height: 44) }.accessibilityLabel("Liga društva")
                }
                .padding(.horizontal, 6)
                kolikoVasJe.padding(.horizontal, 18)
                Spacer(minLength: 8)
                vrteska(visina, g.size.width)
                Spacer(minLength: 8)
                opis.padding(.horizontal, 18)
                Spacer(minLength: 8)
                hrbati
            }
        }
        .foregroundStyle(.white).environment(\.colorScheme, .dark)
        .background { Color(hex: igra.tamna).ignoresSafeArea().animation(.easeInOut(duration: 0.35), value: igra) }
        .toolbar(.hidden, for: .navigationBar).toolbar(.hidden, for: .tabBar).statusBarHidden()
        .navigationDestination(isPresented: $kodovi) { DrustvoIgraView() }
        .navigationDestination(item: $otvorena) { $0.ekran }
        .sensoryFeedback(.selection, trigger: izabrana)
        .sensoryFeedback(.impact(weight: .light), trigger: ljudi)
        .onAppear { if izabrana.map(igre.contains) != true { izabrana = igre[0] } }
    }

    private var kolikoVasJe: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Koliko vas je?").font(.naslov(38)).tracking(-1.5)
            HStack(spacing: 4) {
                dugme("minus", "Jedan manje", ljudi > 1) { ljudi -= 1 }
                Text("\(ljudi)").font(.naslov(44)).monospacedDigit().contentTransition(.numericText()).frame(width: 60).accessibilityLabel("Igrača: \(ljudi)")
                dugme("plus", "Jedan više", ljudi < 12) { ljudi += 1 }
                HStack(spacing: ljudi > 7 ? -19 : -10) {
                    ForEach(0..<ljudi, id: \.self) { i in
                        AvatarSlika(avatar: i == 11 ? "s1:4:8" : AvatarSlika.bota(Self.lica[i]), velicina: 40).overlay(Circle().strokeBorder(.white, lineWidth: 2)).transition(bezPokreta ? .opacity : .scale.combined(with: .opacity))
                    }
                }
                .padding(.leading, 10)
                Spacer(minLength: 0)
            }
        }
        .animation(.spring(duration: 0.35, bounce: 0.4), value: ljudi)
        .onChange(of: ljudi) { _, _ in if izabrana.map(igre.contains) != true { izabrana = igre[0] } }
    }
    private func dugme(_ i: String, _ opis: String, _ moze: Bool, _ r: @escaping () -> Void) -> some View {
        Button(action: r) { Image(systemName: i).font(.system(size: 19, weight: .heavy)).frame(width: 48, height: 48).background(.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 14)) }
            .buttonStyle(BezPrigusenja()).disabled(!moze).opacity(moze ? 1 : 0.4).accessibilityLabel(opis)
    }

    private func vrteska(_ visina: CGFloat, _ sirina: CGFloat) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 16) {
                ForEach(igre, id: \.self) { i in
                    Button { if i == igra { otvorena = i } else { withAnimation(.spring(duration: 0.4)) { izabrana = i } } } label: { KoricaIgre(igra: i, sirina: visina / 1.5).shadow(color: .black.opacity(0.3), radius: 12, y: 8) }
                        .buttonStyle(BezPrigusenja())
                        .scrollTransition(axis: .horizontal) { v, f in v.scaleEffect(bezPokreta ? 1 : 1 - abs(f.value) * 0.16).rotationEffect(.degrees(bezPokreta ? 0 : f.value * 5)) }
                }
            }
            .scrollTargetLayout().frame(height: visina + 24)
        }
        .contentMargins(.horizontal, (sirina - visina / 1.5) / 2, for: .scrollContent)
        .scrollTargetBehavior(.viewAligned).scrollPosition(id: $izabrana, anchor: .center)
        .frame(height: visina + 24)
    }

    private var opis: some View {
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text(igra.naziv).font(.naslov(30)).tracking(-1).lineLimit(1).minimumScaleFactor(0.6)
                Text(igra.kratko).font(.tekst(16, .medium)).lineLimit(2, reservesSpace: true).fixedSize(horizontal: false, vertical: true)
                Text(igra.gde).font(.tekst(14, .bold)).foregroundStyle(Color.zuta)
            }
            Spacer(minLength: 0)
            Button { otvorena = igra } label: { Image(systemName: "play.fill").font(.system(size: 24, weight: .bold)).foregroundStyle(Color.tinta).frame(width: 68, height: 68).background(Color.zuta, in: Circle()) }
                .buttonStyle(BezPrigusenja()).accessibilityLabel("Igraj \(igra.naziv)")
        }
        .contentTransition(.opacity).animation(.easeOut(duration: 0.2), value: igra)
    }

    /// Sve igre za ovoliko ljudi kao hrbati; izabrana je izvučena.
    private var hrbati: some View {
        VStack(spacing: 0) {
            ScrollViewReader { s in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .bottom, spacing: 4) {
                        ForEach(Array(igre.enumerated()), id: \.element) { i, k in
                            Button { withAnimation(.spring(duration: 0.4)) { izabrana = k } } label: {
                                Hrbat(naslov: k.naHrbatu, boja: Color(hex: k.svetla), slova: Color(hex: k.svetla).slova, sirina: 44, visina: [146, 134, 152, 140][i % 4]).offset(y: k == igra ? -12 : 0)
                            }
                            .buttonStyle(BezPrigusenja()).id(k).accessibilityAddTraits(k == igra ? .isSelected : [])
                        }
                    }
                    .padding(.horizontal, 18).padding(.top, 14)
                }
                .onChange(of: izabrana) { _, n in withAnimation { s.scrollTo(n, anchor: .center) } }
            }
            Color.tinta.frame(height: 7)
            Color.tinta.opacity(0.35).frame(height: 10).background(alignment: .top) { Color.tinta.opacity(0.35).ignoresSafeArea(edges: .bottom) }
        }
        .animation(.spring(duration: 0.35, bounce: 0.3), value: igra)
    }
}

/// Jedna polica sa crtanim koricama koja se prevlači.
struct PolicaDrustva: View {
    let igre: [IgraDrustva]
    var sirina: CGFloat = 122
    var body: some View {
        VStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .bottom, spacing: 11) {
                    ForEach(igre) { i in NavigationLink { i.ekran } label: { KoricaIgre(igra: i, sirina: sirina) }.buttonStyle(BezPrigusenja()) }
                }
                .padding(.horizontal, 18)
            }
            Daska()
        }
    }
}

extension IgraDrustva {
    @MainActor @ViewBuilder var ekran: some View {
        switch self {
        case .spajanje: SpajanjeView()
        case .zabranjene: ZabranjeneReciView()
        default: DrustvoIgraView(vrsta: vrsta)
        }
    }
    /// Igra koja ima i partiju bez društva.
    @MainActor @ViewBuilder var solo: some View {
        switch self { case .skejter: SkejterView(); case .neboder: NeboderView(); default: PolicaView() }
    }
    static let redom: [IgraDrustva] = [.mafija, .skejter, .zurka, .neljutise, .brodovi, .agent, .karavan, .jamb, .polica, .naslovo, .laznoznacenje, .uljez, .zabranjene, .neboder, .kaladont, .najduzarec, .puzzle, .spajanje]
    /// Sam igraš sve gde računar popunjava mesta; inače samo igre baš za toliko ljudi.
    func za(_ n: Int) -> Bool {
        switch self {
        case .spajanje: n == 1
        case .zabranjene: n >= 4
        default: n == 1 || (vrsta!.najmanje...vrsta!.najvise).contains(n)
        }
    }
    var kratko: String { switch self { case .spajanje: "Dva ista slova prave jače, sve do biblioteke."; case .zabranjene: "Objasni reč, a da ne kažeš ono što svi pomisle."; default: vrsta!.opis } }
    var naHrbatu: String { switch self { case .neljutise: "Ne ljuti se"; case .brodovi: "Brodovi"; case .naslovo: "Na slovo"; case .laznoznacenje: "Značenje"; case .zabranjene: "Zabranjene"; case .puzzle: "Puzzle"; case .spajanje: "Biblioteka"; case .agent: "Agent"; default: naziv } }
    var gde: String { switch self { case .spajanje: "Solo"; case .zabranjene: "Jedan telefon za sve"; case .zurka: "TV ili jedan telefon, ostali preko koda"; default: "Svako na svom telefonu" } }
    /// Boja celog ekrana igre; beo tekst na njoj uvek prolazi AA.
    var tamna: UInt32 {
        switch self {
        case .skejter: 0x4A1F63; case .neboder: 0x7A4B3A; case .polica: 0x6B3E22; case .spajanje: 0x1B5C49; case .mafija: 0x332F66; case .zurka: 0x2A1F5C
        case .neljutise: 0x24573A; case .agent: 0x0E3B3A; case .karavan: 0x7F431F; case .jamb: 0x0B4631; case .brodovi: 0x1B4F7A; case .puzzle: 0x8A4A2C
        case .naslovo: 0x1F4E6E; case .laznoznacenje: 0x5B1F2B; case .uljez: 0x2F5E34; case .kaladont: 0x7C2A1A; case .najduzarec: 0x93361F; case .zabranjene: 0x5C1545
        }
    }
    /// Boja hrbata, ista kao na korici.
    var svetla: UInt32 {
        switch self {
        case .skejter: 0xC2417C; case .neboder: 0xF9D8B0; case .polica: 0xF4B90A; case .spajanje: 0xBFE3D5; case .mafija: 0x4B4794; case .zurka: 0x6A52C8
        case .neljutise: 0xA9DB9B; case .agent: 0x2A7A73; case .karavan: 0xF7A65E; case .jamb: 0x1F8A62; case .brodovi: 0xAFDCF2; case .puzzle: 0xF6C9A8
        case .naslovo: 0xFFF6DC; case .laznoznacenje: 0xA33A4E; case .uljez: 0xBDE4F5; case .kaladont: 0xCDE8D0; case .najduzarec: 0xF07A5A; case .zabranjene: 0xA83282
        }
    }
    /// Tri rečenice pre prve partije.
    var koraci: [String] {
        switch self {
        case .mafija: ["Svako na svom telefonu vidi svoju ulogu.", "Noću mafija bira žrtvu, a danju svi upiru prstom.", "Grad glasa. Ko je pogrešio, vidi se tek na kraju."]
        case .skejter: ["Nagni telefon ili vuci prstom, skejter skače sam.", "Hvataj raketu, krila i magnet, čuvaj se rupa.", "Ko je najviše posle 90 sekundi, pobeđuje."]
        case .neboder: ["Sprat visi sa krana i njiše se.", "Dodirni ekran da ga spustiš.", "Što preciznije slažeš, zgrada je stabilnija i viša."]
        case .polica: ["Knjige padaju, slaži ih u pune redove.", "Pun red nestaje i šalje prašinu protivniku.", "Ostaje poslednji kome polica nije puna."]
        case .zurka: ["Jedan ekran vodi kviz, na televizoru ili telefonu.", "Ostali skeniraju kod i odgovaraju sa svog telefona.", "Brži tačan odgovor nosi više poena."]
        case .neljutise: ["Baci kocku i izvedi figure iz kućice.", "Polja sa moćima te guraju napred ili vraćaju.", "Kad te pojedu, tačan odgovor spasava figuru."]
        case .agent: ["Kapiten vidi čiji je koji agent i kaže jednu reč.", "Tim po toj reči traži svoje ljude.", "Ko dodirne dvostrukog agenta, gubi odmah."]
        case .karavan: ["Spakuj robu i prijavi šta nosiš.", "Carinik ti veruje ili otvara sanduk.", "Laž donosi više, ali uhvaćen plaća kaznu."]
        case .brodovi: ["Rasporedi flotu na svojoj tabli.", "Gađaj polja, a radar i salva pomažu.", "Ko prvi potopi sve, pobeđuje."]
        case .jamb: ["Svi bacaju u isto vreme, najviše tri puta.", "Zadrži kockice koje valjaju i upiši polje.", "Veći zbir na kraju pobeđuje."]
        case .puzzle: ["Svi slažete istu slavnu sliku.", "Uzmi komad i spusti ga na njegovo mesto.", "Posle zajedničke ide trka."]
        case .naslovo: ["Svima stiže isto slovo.", "Popuni sva polja, prvi koji završi žuri ostale.", "Izmišljenu reč društvo može da obori."]
        case .laznoznacenje: ["Pojavi se reč koju skoro niko ne zna.", "Svako smisli značenje koje zvuči istinito.", "Poen nosi i pogođeno pravo i svaki prevareni."]
        case .uljez: ["Svi dobiju istu reč, samo jedan drugu.", "Redom opišite svoju reč, ne previše jasno.", "Glasajte ko je uljez."]
        case .kaladont: ["Nova reč počinje sa poslednja dva slova prethodne.", "Ko ne stigne, gubi život.", "Ko izgovori kaladont, izbacuje sledećeg."]
        case .najduzarec: ["Iz tanjira biraš slova.", "Složi što dužu reč za 60 sekundi.", "Svako slovo je poen, a najduža reč nosi još pet."]
        case .spajanje, .zabranjene: []
        }
    }
}
