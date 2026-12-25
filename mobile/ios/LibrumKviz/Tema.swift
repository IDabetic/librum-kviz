import SwiftUI

// Izgled „polica” (vlasnik 24.12.2026), u duhu Librum eBook: bela osnova, SF Pro, ravne pune boje,
// bez okvira i tvrdih senki. Mokapi: Claude/librum-vizuali/kviz-redizajn (napravi2, 3 i 4).

extension Color {
    init(hex: UInt32, alfa: Double = 1) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255, opacity: alfa)
    }
    /// Boja teme: svetla vrednost / tamna vrednost.
    init(svetlo: UInt32, tamno: UInt32, alfaSvetlo: Double = 1, alfaTamno: Double = 1) {
        self.init(uiColor: UIColor { t in
            let (h, a) = t.userInterfaceStyle == .dark ? (tamno, alfaTamno) : (svetlo, alfaSvetlo)
            return UIColor(red: CGFloat((h >> 16) & 0xFF) / 255, green: CGFloat((h >> 8) & 0xFF) / 255, blue: CGFloat(h & 0xFF) / 255, alpha: a)
        })
    }
    static let krem = Color(svetlo: 0xFFFFFF, tamno: 0x171615)          // osnova ekrana
    static let kremTamnija = Color(svetlo: 0xE8E8ED, tamno: 0x36332F)   // tanke linije
    static let udubljeno = Color(svetlo: 0xEAEAEE, tamno: 0x2E2B28)     // polje u kartici
    static let skelet = Color(svetlo: 0xEDEDF0, tamno: 0x36332F)
    static let kartica = Color(svetlo: 0xF4F4F6, tamno: 0x24221F)       // ravna kartica
    static let mastilo = Color(svetlo: 0x0B0B0C, tamno: 0xF5F5F7)       // tekst i glavno dugme
    static let naMastilu = Color(svetlo: 0xFFFFFF, tamno: 0x171615)
    static let senka = Color(svetlo: 0x0B0B0C, tamno: 0x000000)
    static let sivaTekst = Color(svetlo: 0x5F5F65, tamno: 0xA9A9AF)
    static let teal = Color(svetlo: 0x1B7A5A, tamno: 0x2F9B75)
    static let tealSvetla = Color(svetlo: 0xDDEFE7, tamno: 0x14271F)
    /// Ista svetla nijansa i u tamnom režimu: za pločice koje uvek crtaju tamni tekst (SvetlaTema).
    static let tealSvetlaUvek = Color(hex: 0xDDEFE7)
    static let roze = Color(svetlo: 0xD2441F, tamno: 0xE2573A)          // cigla
    static let narandzasta = Color(hex: 0xF6C9A8)                       // breskva
    static let nebo = Color(hex: 0xC5D4EF)
    static let ljubicasta = Color(hex: 0x24347A)                        // teget
    static let plava = Color(hex: 0x2F5BB7)
    static let bordo = Color(hex: 0x77263D)
    static let zuta = Color(hex: 0xF4B705)
    static let crvena = Color(svetlo: 0xC22F1D, tamno: 0xFF7A62)
    static let crvenaSvetla = Color(svetlo: 0xFBE3DD, tamno: 0x3A1C15)
    /// Tekst na svetlim bojama (žuta, breskva, nebo) ostaje taman u obe teme.
    static let tinta = Color(hex: 0x0B0B0C)
}

extension Font {
    /// Naslov: SF Pro, masno i zbijeno (razmak daje `Naslov`). Raste sa veličinom slova telefona.
    static func naslov(_ velicina: CGFloat) -> Font {
        Font(UIFontMetrics(forTextStyle: .title1).scaledFont(for: .systemFont(ofSize: velicina, weight: .heavy)))
    }
    static func tekst(_ velicina: CGFloat, _ tezina: Font.Weight = .regular) -> Font {
        Font(UIFontMetrics(forTextStyle: .body).scaledFont(for: .systemFont(ofSize: velicina, weight: tezina.uiTezina)))
    }
}

private extension Font.Weight {
    var uiTezina: UIFont.Weight {
        switch self {
        case .medium: .medium
        case .semibold: .semibold
        case .bold: .bold
        case .heavy, .black: .heavy
        default: .regular
        }
    }
}

struct Naslov: View {
    let tekst: String
    var velicina: CGFloat = 34
    var body: some View {
        Text(tekst).font(.naslov(velicina)).tracking(-velicina * 0.03).foregroundStyle(Color.mastilo)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// Puna kartica: ravna boja, bez okvira i senke.
struct PopKartica: ViewModifier {
    var boja: Color = .kartica
    var radijus: CGFloat = 24
    /// Jarke kartice nose sadržaj u svetloj temi: tamna slova na žutoj i u tamnom režimu.
    private static let jarke: [Color] = [.zuta, .narandzasta, .nebo]

    func body(content: Content) -> some View {
        content
            .modifier(SvetlaTema(ukljuceno: Self.jarke.contains(boja)))
            .background(boja, in: RoundedRectangle(cornerRadius: radijus, style: .continuous))
    }
}

struct SvetlaTema: ViewModifier {
    let ukljuceno: Bool
    @ViewBuilder func body(content: Content) -> some View {
        // Crna slova kao podrazumevana: tekst bez svoje boje inače nasledi belu od roditelja (Osvajanje, Duel).
        if ukljuceno { content.foregroundStyle(Color.tinta).environment(\.colorScheme, .light) } else { content }
    }
}

/// Mirna bela kartica bez senke.
struct MirnaKartica: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(Color.kartica, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

extension View {
    func pop(_ boja: Color = .kartica, radijus: CGFloat = 24) -> some View { modifier(PopKartica(boja: boja, radijus: radijus)) }
    func mirna() -> some View { modifier(MirnaKartica()) }
}

/// Ravno dugme; pritisak ga blago smanji.
struct DugmeStil: ButtonStyle {
    enum Vrsta { case primarno, sekundarno, zuto, teal }
    var vrsta: Vrsta = .primarno

    func makeBody(configuration: Configuration) -> some View { DugmeTelo(konfiguracija: configuration, vrsta: vrsta) }
}

/// Telo dugmeta čita da li je omogućeno: onemogućeno je sivo.
private struct DugmeTelo: View {
    let konfiguracija: ButtonStyleConfiguration
    let vrsta: DugmeStil.Vrsta
    @Environment(\.isEnabled) private var omoguceno
    /// `.controlSize(.small)`: niže dugme (ekran partije Osvajanja).
    @Environment(\.controlSize) private var velicina

    private var boje: (Color, Color) {
        guard omoguceno else { return (.skelet, .sivaTekst) }
        return switch vrsta {
        case .primarno: (.mastilo, .naMastilu)
        case .sekundarno: (.kartica, .mastilo)
        case .zuto: (.zuta, .tinta)
        case .teal: (.teal, .white)
        }
    }

    var body: some View {
        let (pozadina, tekst) = boje
        let pritisnuto = konfiguracija.isPressed
        let malo = velicina == .small || velicina == .mini
        let (visina, radijus): (CGFloat, CGFloat) = malo ? (46, 13) : (56, 15)
        return konfiguracija.label
            .font(.tekst(malo ? 15 : 17, .bold))
            .foregroundStyle(tekst)
            .frame(maxWidth: .infinity, minHeight: visina)
            .background(pozadina, in: RoundedRectangle(cornerRadius: radijus, style: .continuous))
            .scaleEffect(pritisnuto ? 0.97 : 1)
            .animation(.spring(duration: 0.15), value: pritisnuto)
            .sensoryFeedback(.impact(weight: .light), trigger: pritisnuto) { _, novo in novo }
    }
}

extension ButtonStyle where Self == DugmeStil {
    static var primarno: DugmeStil { DugmeStil(vrsta: .primarno) }
    static var sekundarno: DugmeStil { DugmeStil(vrsta: .sekundarno) }
    static var zuto: DugmeStil { DugmeStil(vrsta: .zuto) }
    static var tealDugme: DugmeStil { DugmeStil(vrsta: .teal) }
}

/// Dugme sa ikonicom, bez kruga (nazad, zatvori); natpis ide samo u pristupačnost.
struct KrugDugme: View {
    let ikonica: String
    let opis: String
    let radnja: () -> Void
    var body: some View {
        Button(action: radnja) {
            Image(systemName: ikonica).font(.system(size: 17, weight: .bold)).foregroundStyle(Color.mastilo)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(opis)
    }
}

/// Mala oznaka iznad naslova, umesto kapsule.
struct Oznaka: View {
    let tekst: String
    var boja: Color = .sivaTekst
    var body: some View {
        Text(tekst).font(.tekst(14, .semibold)).foregroundStyle(boja)
    }
}

/// Osnova ekrana: čista bela, u tamnom režimu grafit.
struct Papir: View {
    var tamno = false
    var body: some View { (tamno ? Color(hex: 0x171615) : Color.krem).ignoresSafeArea().accessibilityHidden(true) }
}

/// Četiri glavna lika iz baze avatara Librum eBook-a (vlasnik 24.12): isti lik je veliki crtež i mali avatar.
enum Maskota: String, CaseIterable {
    case mimi = "Mimi", zig = "Zig", bloop = "Bloop", lumi = "Lumi"
    var avatar: String { AvatarSlika.bota(rawValue) }
}

struct MaskotaSlika: View {
    let maskota: Maskota
    var velicina: CGFloat = 120
    var body: some View {
        Image(maskota.rawValue).resizable().scaledToFit().frame(width: velicina, height: velicina).accessibilityHidden(true)
    }
}

/// Lik koji viri iza police; `izron` 0…1 je koliko je izašao.
struct LikNaPolici: View {
    let maskota: Maskota
    var velicina: CGFloat = 132
    var izron: CGFloat = 1
    var body: some View {
        VStack(spacing: 0) {
            MaskotaSlika(maskota: maskota, velicina: velicina).offset(y: velicina * (1 - izron)).clipped()
            Color.mastilo.frame(width: velicina * 1.7, height: 6)
        }
        .accessibilityHidden(true)
    }
}
