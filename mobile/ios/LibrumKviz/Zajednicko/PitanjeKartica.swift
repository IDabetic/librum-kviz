import SwiftUI

/// Kartica pitanja u boji igre: vreme je tamni sloj koji se spušta odozgo, odgovori su obeleživači. Javlja odgovor (indeks ili nil
/// na istek) i proteklo vreme; posle otkrivanja čeka `trajanjeOtkrivanja`.
struct PitanjeKartica: View {
    let oznaka: String
    let prikaz: Prikaz
    var sekundi = Pravila.sekundiPoPitanju
    var dodatak: String? = nil
    var eliminisani: Set<Int> = []
    /// Pomoć „Vreme stoji”: sat se zaustavlja, pitanje ne ističe.
    var stoji = false
    /// Pomoć „Siguran udar”: koji god odgovor da izabere, računa se kao tačan (pa se i prikazuje zeleno).
    var sigurno = false
    /// Pomoć „Štit”: pogrešan odgovor se ne vidi kao poraz, nego kao obrisana greška.
    var stit = false
    /// Boja igre: teget u kvizovima, cigla u Osvajaču, plava u Karijeristi.
    var boja: Color = .ljubicasta
    /// Karijerista: levo stoji zgrada runde, a sat i pitanje su desno od nje.
    var spratovi: Spratovi? = nil
    /// Javlja čim je odgovor izabran (pre otkrivanja tačnog), npr. da Karijera skloni ometanje.
    var izabrano: (() -> Void)? = nil
    let gotovo: (_ izabran: Int?, _ ms: Int) -> Void

    @State private var pocetak = Date()
    @State private var izabran: Int?
    @State private var otkriveno = false
    @State private var preostalo: Double = 1
    /// Siguran udar: posle pola sekunde pogrešan izbor pozeleni („priznato”).
    @State private var priznato = false

    private let trajanjeOtkrivanja: Duration = .milliseconds(3000)

    /// Kratki odgovori (godine, brojevi) idu u mrežu dva puta dva, velikim slovima.
    private var kratki: Bool { prikaz.opcije.count == 4 && prikaz.opcije.allSatisfy { $0.count <= Self.najduziKratak } }
    private static let najduziKratak = 6

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let spratovi {
                HStack(alignment: .top, spacing: 18) {
                    spratovi
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(alignment: .top) { sat.padding(.vertical, -10); Spacer(); PrijaviPitanjeDugme(prikaz: prikaz) }
                        Oznaka(tekst: oznaka, boja: .white)
                        tekstPitanja
                    }
                }
            } else {
                HStack(alignment: .top) {
                    Oznaka(tekst: oznaka, boja: .white).padding(.top, 8)
                    Spacer()
                    PrijaviPitanjeDugme(prikaz: prikaz)
                    sat
                }
                tekstPitanja
            }
            if kratki {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) { odgovori }
            } else {
                VStack(spacing: 10) { odgovori }.padding(.trailing, -Self.margina)
            }
            if otkriveno, sigurno, priznato, izabran != nil, izabran != prikaz.tacan {
                Label("Siguran udar: računa se kao tačan.", systemImage: "scope").font(.tekst(15, .bold))
            } else if otkriveno, stit, izabran != prikaz.tacan {
                Label("Štit je obrisao grešku: stiže novo pitanje.", systemImage: "shield.fill").font(.tekst(15, .bold))
            }
            if otkriveno, let dodatak { Text(dodatak).font(.tekst(15, .bold)) }
        }
        .foregroundStyle(.white)
        .preference(key: VremePitanja.self, value: VremePitanja.Stanje(boja: boja, pocetak: pocetak, sekundi: sekundi, kraj: otkriveno ? zavrseno : nil, stoji: stoji))
        .onChange(of: otkriveno) { _, da in if da { zavrseno = Date() } }
        .onAppear {
            pocetak = Date()
            #if DEBUG
            // Snimak za sajt: igrač „razmisli” pa odgovori (uglavnom tačno).
            if LibrumKvizApp.demoIgrac { Task { try? await Task.sleep(for: .seconds(2.4)); izaberi(Int.random(in: 0..<10) < 8 ? prikaz.tacan : (prikaz.tacan + 1) % prikaz.opcije.count) } }
            #endif
        }
        .onDisappear { Zvuk.stani(.tikanje) }
        .onChange(of: stoji) { _, s in if s { Zvuk.stani(.tikanje) } }
        .sensoryFeedback(trigger: otkriveno) { _, _ in izabran == prikaz.tacan || (sigurno && izabran != nil) ? .success : .error }
    }

    private var tekstPitanja: some View {
        Text(prikaz.tekst).font(.naslov(prikaz.tekst.count > (spratovi == nil ? 90 : 60) ? 22 : 27)).tracking(-0.6).foregroundStyle(.white)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.bottom, 8)
    }

    /// Ekrani drže 16 sa strane; odgovori izlaze do same ivice.
    private static let margina: CGFloat = 16
    @State private var zavrseno: Date?

    private var odgovori: some View {
        ForEach(Array(prikaz.opcije.enumerated()), id: \.offset) { i, opcija in
            OdgovorDugme(slovo: ["A", "B", "C", "D"][i], tekst: opcija, stanje: stanje(i), veliko: kratki) { izaberi(i) }
                .disabled(otkriveno || eliminisani.contains(i))
                .opacity(eliminisani.contains(i) && !otkriveno ? 0.3 : 1)
        }
    }

    @ViewBuilder private var sat: some View {
        if stoji {
            Image(systemName: "pause.fill").font(.system(size: 30, weight: .bold)).frame(height: spratovi == nil ? 48 : 88)
                .accessibilityLabel("Sat stoji")
        } else {
            TimelineView(.periodic(from: .now, by: 0.25)) { kontekst in
                let ostalo = max(0, Double(sekundi) - kontekst.date.timeIntervalSince(pocetak))
                let zuri = ostalo <= 5 && !otkriveno
                Text("\(Int(ostalo.rounded(.up)))").font(.naslov(spratovi == nil ? 48 : 88)).tracking(spratovi == nil ? -2 : -5).monospacedDigit().lineLimit(1)
                    .foregroundStyle(zuri ? Color.zuta : .white)
                    .scaleEffect(zuri ? 1 + 0.12 * (ostalo.truncatingRemainder(dividingBy: 1)) : 1)
                    .onChange(of: Int(ostalo)) { _, sec in
                        if sec == 0 && !otkriveno { izaberi(nil) }
                        // Tihi sat samo u poslednjih 5 sekundi.
                        if sec == 5 && !otkriveno { Zvuk.pusti(.petSekundi, jacina: 1.0); Zvuk.pusti(.tikanje, jacina: 0.25, ponavljaj: true) }
                    }
                    .accessibilityLabel("\(Int(ostalo)) sekundi")
            }
        }
    }

    private func stanje(_ i: Int) -> OdgovorDugme.Stanje {
        guard otkriveno else { return .obicno }
        if i == prikaz.tacan { return .tacno }
        if i == izabran { return sigurno && priznato ? .tacno : .netacno }
        return .bledo
    }

    private func izaberi(_ i: Int?) {
        guard !otkriveno else { return }
        izabran = i
        otkriveno = true
        izabrano?()
        Zvuk.stani(.tikanje)
        let uspeh = i != nil && (i == prikaz.tacan || sigurno)
        // Siguran udar sa pogrešnim izborom: prvo zvuk greške, pa „priznato” (gore).
        Zvuk.pusti(i == nil && !sigurno ? .isteklo : (uspeh && !(sigurno && i != prikaz.tacan)) ? .tacno : stit ? .pomocVojske : .netacno, jacina: 0.5)
        let ms = Int(Date().timeIntervalSince(pocetak) * 1000)
        if sigurno, i != nil, i != prikaz.tacan {
            Task { try? await Task.sleep(for: .milliseconds(700)); withAnimation(.spring(duration: 0.4)) { priznato = true }; Zvuk.pusti(.pomocVojske, jacina: 0.45) }
        }
        Task {
            try? await Task.sleep(for: trajanjeOtkrivanja)
            gotovo(i, ms)
        }
    }
}

struct OdgovorDugme: View {
    enum Stanje { case obicno, tacno, netacno, bledo }
    let slovo: String
    let tekst: String
    let stanje: Stanje
    /// Veliko polje u mreži dva puta dva; inače obeleživač koji izlazi preko desne ivice.
    var veliko = false
    let radnja: () -> Void
    @Environment(\.accessibilityReduceMotion) private var manjeKretanja
    @State private var pojavio = false

    /// Odgovori ulaze jedan za drugim (A, B, C, D), po 70 ms.
    private var kasnjenje: Double { Double(["A", "B", "C", "D"].firstIndex(of: slovo) ?? 0) * 0.07 }

    private var redni: Int { ["A", "B", "C", "D"].firstIndex(of: slovo) ?? 0 }
    /// Boja bloka sa slovom i boja slova: A žuta, B cigla, C zelena, D bordo.
    private static let blokovi: [(Color, Color)] = [(.zuta, .tinta), (Color(hex: 0xD2441F), .white), (Color(hex: 0x1B7A5A), .white), (.bordo, .white)]
    private static let uvlake: [CGFloat] = [0, 12, 4, 16]

    var body: some View {
        let (pozadina, boja): (Color, Color) = switch stanje {
        case .obicno, .bledo: (.white, .tinta)
        case .tacno: (Color(hex: 0x1B7A5A), .white)
        case .netacno: (Color(hex: 0xC22F1D), .white)
        }
        let znak: String? = stanje == .tacno ? "checkmark" : stanje == .netacno ? "xmark" : nil
        Button(action: radnja) {
            HStack(spacing: 0) {
                Group {
                    if let znak { Image(systemName: znak).font(.system(size: 18, weight: .heavy)) }
                    else if !veliko { Text(slovo).font(.tekst(19, .heavy)) }
                }
                .foregroundStyle(znak == nil ? Self.blokovi[redni].1 : .white)
                .frame(width: veliko ? (znak == nil ? 14 : 36) : 52).frame(maxHeight: .infinity)
                .background(znak == nil ? Self.blokovi[redni].0 : Color.black.opacity(0.18))
                Text(tekst).font(veliko ? .naslov(30) : .tekst(17, .semibold)).foregroundStyle(boja)
                    .multilineTextAlignment(veliko ? .center : .leading)
                    .lineLimit(veliko ? 1 : nil).minimumScaleFactor(0.6)
                    .padding(.vertical, 8).padding(.leading, veliko ? 4 : 16).padding(.trailing, veliko ? 8 : 26)
                    .frame(maxWidth: .infinity, alignment: veliko ? .center : .leading)
            }
            .frame(minHeight: veliko ? 84 : 58)
            .fixedSize(horizontal: false, vertical: true)
            .background(pozadina)
            .clipShape(UnevenRoundedRectangle(topLeadingRadius: 14, bottomLeadingRadius: 14, bottomTrailingRadius: veliko ? 14 : 0, topTrailingRadius: veliko ? 14 : 0, style: .continuous))
            .padding(.leading, veliko ? 0 : Self.uvlake[redni])
            .opacity(stanje == .bledo ? 0.4 : 1)
        }
        .buttonStyle(BezPrigusenja())
        .accessibilityLabel("\(slovo): \(tekst)")
        // Vlasnik 03.11, „kao da sam u igri”: tačan pulsira uz iskrice, pogrešan se zatrese.
        .keyframeAnimator(initialValue: Pokret(), trigger: stanje) { sadrzaj, p in
            sadrzaj.scaleEffect(p.razmera).offset(x: p.pomak)
        } keyframes: { _ in
            KeyframeTrack(\.razmera) {
                if stanje == .tacno && !manjeKretanja {
                    SpringKeyframe(1.06, duration: 0.18); SpringKeyframe(1, duration: 0.3)
                } else { LinearKeyframe(1, duration: 0.01) }
            }
            KeyframeTrack(\.pomak) {
                if stanje == .netacno && !manjeKretanja {
                    for x in [-10.0, 9, -7, 5, -3, 0] { LinearKeyframe(x, duration: 0.055) }
                } else { LinearKeyframe(0, duration: 0.01) }
            }
        }
        .overlay { if stanje == .tacno && !manjeKretanja { Iskrice().allowsHitTesting(false) } }
        .opacity(pojavio || manjeKretanja ? 1 : 0)
        .offset(y: pojavio || manjeKretanja ? 0 : 14)
        .onAppear { withAnimation(.spring(duration: 0.4, bounce: 0.3).delay(kasnjenje)) { pojavio = true } }
    }

    struct Pokret { var razmera = 1.0; var pomak = 0.0 }
}

/// Osam iskrica koje se razlete sa tačnog odgovora i nestanu (0,7 s).
struct Iskrice: View {
    @State private var pocetak = Date()
    var body: some View {
        TimelineView(.animation) { t in
            let f = min(1, t.date.timeIntervalSince(pocetak) / 0.7)
            Canvas { ctx, v in
                guard f < 1 else { return }
                let c = CGPoint(x: v.width * 0.82, y: v.height / 2)
                for i in 0..<8 {
                    let ugao = Double(i) / 8 * 2 * .pi
                    let d = 12 + 38 * (1 - pow(1 - f, 2))
                    let p = CGPoint(x: c.x + cos(ugao) * d, y: c.y + sin(ugao) * d * 0.8)
                    let r = 4.5 * (1 - f)
                    var z = Path()
                    z.move(to: CGPoint(x: p.x, y: p.y - r * 1.6)); z.addLine(to: CGPoint(x: p.x + r * 0.4, y: p.y))
                    z.addLine(to: CGPoint(x: p.x, y: p.y + r * 1.6)); z.addLine(to: CGPoint(x: p.x - r * 0.4, y: p.y)); z.closeSubpath()
                    ctx.fill(z, with: .color(i.isMultiple(of: 2) ? Color.zuta : Color.teal))
                }
            }
        }
    }
}

/// Dugme koje ne bledi kad je onemogućeno: posle otkrivanja tačan odgovor mora ostati jarko zelen.
struct BezPrigusenja: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}


/// Zastavica na kartici pitanja: prijava netačnog pitanja (RPC prijavi_pitanje; dve prijave gase pitanje do pregleda).
struct PrijaviPitanjeDugme: View {
    let prikaz: Prikaz
    @Environment(Sesija.self) private var sesija
    @State private var otvoreno = false
    @State private var poslato = false
    @State private var greska: String?
    private static let razlozi = ["Tačan odgovor nije tačan", "Više odgovora je tačno", "Pitanje je nejasno", "Pravopis ili greška u kucanju", "Zastarelo"]

    var body: some View {
        if prikaz.id != nil && sesija.prijavljen {
            Button { otvoreno = true } label: {
                Image(systemName: poslato ? "flag.fill" : "flag").font(.system(size: 14, weight: .bold)).foregroundStyle(.white)
                    .frame(width: 44, height: 44).contentShape(Rectangle())
            }
            .buttonStyle(.plain).disabled(poslato)
            .accessibilityLabel(poslato ? "Pitanje je prijavljeno" : "Prijavi netačno pitanje")
            .sheet(isPresented: $otvoreno) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Šta nije u redu?").font(.naslov(24))
                    Text(prikaz.tekst).font(.tekst(14)).foregroundStyle(Color.sivaTekst).lineLimit(3)
                    VStack(spacing: 0) {
                        ForEach(Self.razlozi, id: \.self) { r in
                            Button { Task { await posalji(r) } } label: {
                                HStack { Text(r).font(.tekst(16, .semibold)); Spacer(); Image(systemName: "chevron.right").foregroundStyle(Color.sivaTekst) }
                                    .foregroundStyle(Color.mastilo).padding(.vertical, 13).contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    if let greska { Text(greska).font(.tekst(14, .semibold)).foregroundStyle(Color.crvena) }
                    Text("Kad dva igrača prijave isto pitanje, ono se sklanja dok ga urednik ne proveri.").font(.tekst(12)).foregroundStyle(Color.sivaTekst)
                }
                .padding(20)
                .presentationDetents([.medium])
            }
        }
    }

    private func posalji(_ razlog: String) async {
        guard let id = prikaz.id, let t = try? await sesija.vazeciToken() else { return }
        struct O: Decodable { let ok: Bool; let greska: String? }
        if let r: O = try? await Supabase.deljeni.rpc("prijavi_pitanje", ["p_id": id, "p_razlog": razlog], token: t) {
            if r.ok { poslato = true; otvoreno = false } else { greska = r.greska }
        } else { greska = "Prijava nije poslata. Proveri internet." }
    }
}

/// Kartica javlja ekranu boju igre i sat, a ekran ih crta od ivice do ivice (`ekranPitanja`).
struct VremePitanja: PreferenceKey {
    struct Stanje: Equatable {
        let boja: Color
        let pocetak: Date
        let sekundi: Int
        /// Trenutak odgovora: nivo ostaje gde je stao.
        let kraj: Date?
        let stoji: Bool
    }
    static let defaultValue: Stanje? = nil
    static func reduce(value: inout Stanje?, nextValue: () -> Stanje?) { value = nextValue() ?? value }
}

/// Boja igre i tamni sloj koji raste odozgo dok vreme curi.
struct NivoVremena: View {
    let boja: Color
    let proslo: Double
    var body: some View {
        GeometryReader { g in
            boja.overlay(alignment: .top) { Color.black.opacity(0.3).frame(height: g.size.height * min(1, max(0, proslo))) }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

private struct EkranPitanja: ViewModifier {
    let bezTrake: Bool
    /// Boja ekrana dok pitanja nema (uvod i ishod bitke).
    let osnova: Color?
    @Environment(\.colorScheme) private var sema
    @State private var vreme: VremePitanja.Stanje?
    func body(content: Content) -> some View {
        content
            // Na punoj boji i zaglavlje i pomoći crtaju belo, kao u tamnoj temi.
            .environment(\.colorScheme, vreme == nil ? sema : .dark)
            // Usred igre nema trake sa satom telefona: crna slova se na punoj boji ne vide.
            .statusBarHidden(vreme != nil || bezTrake)
            .onPreferenceChange(VremePitanja.self) { vreme = $0 }
            .background {
                if let v = vreme {
                    TimelineView(.animation(paused: v.kraj != nil || v.stoji)) { k in
                        NivoVremena(boja: v.boja, proslo: v.stoji ? 0 : (v.kraj ?? k.date).timeIntervalSince(v.pocetak) / Double(max(1, v.sekundi)))
                    }
                } else { if let osnova { osnova.ignoresSafeArea() } else { Papir() } }
            }
    }
}

extension View {
    /// Pozadina igre: dok je pitanje na ekranu puna boja sa nivoom vremena, inače obična osnova.
    func ekranPitanja(bezTrake: Bool = false, osnova: Color? = nil) -> some View { modifier(EkranPitanja(bezTrake: bezTrake, osnova: osnova)) }
}
