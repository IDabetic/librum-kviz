import SwiftUI

// Polica: jezik cele aplikacije (vlasnik 24.12.2026). Igra je knjiga: korica sa jednim oblikom i naslovom,
// ili hrbat sa uspravnim naslovom i dve crte. Isti delovi crtaju početnu, rezultat, profil i rang listu.

/// Kako knjiga jedne igre izgleda na polici.
struct Knjiga: Identifiable, Hashable {
    /// Isti ključ kao `KvizStavka.id`; Karijerista je „karijera”.
    let id: String
    let naslov: String
    let opis: String
    let boja: Color
    var slova: Color = .white
    /// Širina i visina hrbata, da polica ne bude ravna.
    let sirina: CGFloat
    let visina: CGFloat

    static let igre: [Knjiga] = [
        Knjiga(id: "osvajanje", naslov: "Osvajač", opis: "171 država i bitke znanja", boja: Color(hex: 0x16503C), sirina: 50, visina: 296),
        Knjiga(id: "karijera", naslov: "Karijerista", opis: "Od Korporacije do svog nebodera", boja: .plava, sirina: 46, visina: 286),
        Knjiga(id: "pro", naslov: "PRO kviz", opis: "Deset života i kombo bonusi", boja: .ljubicasta, slova: .zuta, sirina: 40, visina: 258),
        Knjiga(id: "duel", naslov: "Duel", opis: "Jedan na jedan, ista pitanja", boja: Color(hex: 0xD2441F), sirina: 50, visina: 274),
        Knjiga(id: "slikari", naslov: "Slikari", opis: "Ko je naslikao ovo delo?", boja: .zuta, slova: .tinta, sirina: 42, visina: 292),
        Knjiga(id: "brzi", naslov: "Brzi kviz", opis: "Tačno ili netačno, 60 sekundi", boja: .nebo, slova: .ljubicasta, sirina: 44, visina: 264),
        Knjiga(id: "vesanje", naslov: "Vešanje", opis: "Pogodi reč slovo po slovo", boja: .bordo, sirina: 48, visina: 282),
        Knjiga(id: "book", naslov: "Book kviz", opis: "Preživljavanje sa knjiškim pitanjima", boja: Color(hex: 0x1B7A5A), sirina: 42, visina: 270),
    ]
    static func igra(_ id: String) -> Knjiga? { igre.first { $0.id == id } }
    /// Polica ide ukrug: mesto može biti bilo koji ceo broj, i negativan.
    static func naMestu(_ i: Int) -> Knjiga { igre[((i % igre.count) + igre.count) % igre.count] }
}

/// Knjiga okrenuta koricom.
struct Korica: View {
    let knjiga: Knjiga
    var sirina: CGFloat = 112
    var naslov = true

    var body: some View {
        ZStack(alignment: .topLeading) {
            knjiga.boja
            Image("Korica_\(knjiga.id)").resizable().scaledToFill()
                .frame(width: sirina, height: knjiga.id == "osvajanje" ? sirina * 1.17 : sirina * 1.5)
                .clipped()
                .frame(maxHeight: .infinity, alignment: .bottom)
            if naslov {
                // Naslov je deo korice i raste sa njom, ne sa veličinom slova telefona.
                Text(knjiga.naslov).font(.system(size: sirina * 0.147, weight: .heavy)).tracking(-sirina * 0.004)
                    .foregroundStyle(knjiga.id == "pro" ? .white : knjiga.slova).lineLimit(1).padding(sirina * 0.1)
            }
        }
        .frame(width: sirina, height: sirina * 1.5)
        .clipShape(RoundedRectangle(cornerRadius: max(4, sirina * 0.09), style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(knjiga.naslov)
    }
}

/// Knjiga okrenuta hrbatom: naslov uspravno, dve tanke crte kao na povezu, broj pri dnu.
struct Hrbat: View {
    var naslov = ""
    let boja: Color
    var slova: Color = .white
    let sirina: CGFloat
    let visina: CGFloat
    var broj: String? = nil

    var body: some View {
        UnevenRoundedRectangle(topLeadingRadius: 5, bottomLeadingRadius: 2, bottomTrailingRadius: 2, topTrailingRadius: 5)
            .fill(boja)
            .overlay(alignment: .top) {
                VStack(spacing: 3) { ForEach(0..<2, id: \.self) { _ in slova.opacity(0.45).frame(height: 2) } }.padding(.top, min(14, visina * 0.1))
            }
            .overlay(alignment: .top) {
                if !naslov.isEmpty {
                    Text(naslov).font(.system(size: min(17, sirina * 0.4), weight: .heavy)).foregroundStyle(slova)
                        .lineLimit(1).minimumScaleFactor(0.6)
                        .frame(width: max(20, visina - 34 - (broj == nil ? 8 : 34)), alignment: .leading)
                        .rotationEffect(.degrees(90))
                        .frame(width: sirina, height: max(20, visina - 34 - (broj == nil ? 8 : 34)))
                        .padding(.top, 32)
                }
            }
            .overlay(alignment: .bottom) {
                if let broj { Text(broj).font(.system(size: 15, weight: .heavy)).monospacedDigit().foregroundStyle(slova).padding(.bottom, 9) }
            }
            .frame(width: sirina, height: visina)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel([naslov, broj ?? ""].filter { !$0.isEmpty }.joined(separator: ", "))
    }
}

/// Daska police: crna linija od ivice do ivice.
struct Daska: View {
    var body: some View { Color.mastilo.frame(height: 7).accessibilityHidden(true) }
}

/// Polica sa igrama, bez kraja: izabrana stoji koricom, ostale hrbatom, a posle poslednje opet ide prva.
/// Prevlačenje okreće sledeću, dodir korice otvara igru.
struct PolicaIgara: View {
    @Binding var izabrana: Int
    let otvori: (Knjiga) -> Void
    @Environment(\.accessibilityReduceMotion) private var manjeKretanja

    static let sirinaKorice: CGFloat = 204
    private static let razmak: CGFloat = 6
    private static let najkraciPotez: CGFloat = 40
    /// Koliko knjiga stoji desno od izabrane: tri kruga popune i najširi iPad.
    private static let desno = Knjiga.igre.count * 3

    var body: some View {
        VStack(spacing: 0) {
            Color.clear.frame(height: 314).overlay(alignment: .bottomLeading) {
                HStack(alignment: .bottom, spacing: Self.razmak) {
                    ForEach(Array((izabrana - 1)...(izabrana + Self.desno)), id: \.self) { i in
                        let k = Knjiga.naMestu(i)
                        Button { if i == izabrana { otvori(k) } else { okreni(i) } } label: {
                            if i == izabrana {
                                Korica(knjiga: k, sirina: Self.sirinaKorice).shadow(color: .black.opacity(0.22), radius: 10, y: 6).padding(.trailing, 4)
                            } else {
                                Hrbat(naslov: k.naslov, boja: k.boja, slova: k.slova, sirina: k.sirina, visina: k.visina)
                            }
                        }
                        .buttonStyle(BezPrigusenja())
                        .accessibilityHidden(i < izabrana || i >= izabrana + Knjiga.igre.count)
                        .accessibilityHint(i == izabrana ? "Otvara igru" : "Okreće knjigu ka tebi")
                    }
                }
                .fixedSize()
                // Prethodna knjiga čeka levo od ivice, da se vrati bez skoka.
                .offset(x: -(Knjiga.naMestu(izabrana - 1).sirina + Self.razmak))
                .padding(.leading, 18)
            }
            .clipped()
            Daska()
        }
        .contentShape(Rectangle())
        .simultaneousGesture(DragGesture(minimumDistance: 20).onEnded { p in
            guard abs(p.translation.width) > Self.najkraciPotez, abs(p.translation.width) > abs(p.translation.height) else { return }
            okreni(izabrana + (p.translation.width < 0 ? 1 : -1))
        })
        .sensoryFeedback(.selection, trigger: izabrana)
    }

    private func okreni(_ i: Int) {
        withAnimation(manjeKretanja ? nil : .spring(duration: 0.45, bounce: 0.18)) { izabrana = i }
    }
}

/// Rezultat kao polica: tačan odgovor stoji, promašen je pao.
struct KnjigeRezultata: View {
    let tacno: [Bool]
    @State private var stigle = false
    @Environment(\.accessibilityReduceMotion) private var manjeKretanja
    private static let boje: [Color] = [.nebo, Color(hex: 0xE2573A), .zuta, .white, Color(hex: 0x7FD0AE), .ljubicasta, Color(hex: 0xE2573A), .zuta, .nebo, .white]
    private static let mere: [(CGFloat, CGFloat)] = [(27, 132), (25, 150), (29, 120), (24, 142), (28, 128), (24, 152), (27, 136), (26, 146), (25, 124), (27, 140)]

    var body: some View {
        let stoje = tacno.indices.filter { tacno[$0] }
        let pale = tacno.indices.filter { !tacno[$0] }
        HStack(alignment: .bottom, spacing: 3) {
            ForEach(stoje, id: \.self) { i in
                let m = Self.mere[i % 10], b = Self.boje[i % 10]
                Hrbat(boja: b, slova: b == .ljubicasta ? .white : .tinta, sirina: m.0, visina: m.1)
                    .offset(y: stigle || manjeKretanja ? 0 : 170)
                    .animation(.spring(duration: 0.5, bounce: 0.25).delay(Double(i) * 0.06), value: stigle)
            }
            VStack(alignment: .leading, spacing: 0) {
                ForEach(pale, id: \.self) { i in
                    UnevenRoundedRectangle(topLeadingRadius: 0, bottomLeadingRadius: 0, bottomTrailingRadius: 4, topTrailingRadius: 4)
                        .fill([Color.bordo, .nebo, .zuta][i % 3])
                        .frame(width: 88 + CGFloat((i * 13) % 26), height: max(12, min(25, 150 / CGFloat(pale.count))))
                }
            }
            .padding(.leading, 5)
        }
        .frame(maxWidth: .infinity, alignment: .leading).frame(height: 156, alignment: .bottomLeading)
        .clipped()
        .onAppear { stigle = true }
        .accessibilityHidden(true)
    }

    /// „Osam stoji, dve su pale.”
    static func recenica(tacnih n: Int, od ukupno: Int) -> String {
        let pale = ukupno - n
        if pale == 0 { return "Sve stoje!" }
        if n == 0 { return "Sve su pale. Idemo opet." }
        let prvo = "\(rec(n)) \((2...4).contains(n) ? "stoje" : "stoji")"
        let drugo = pale == 1 ? "jedna je pala" : (2...4).contains(pale) ? "\(rec(pale)) su pale" : "\(rec(pale)) je palo"
        return prvo.prefix(1).uppercased() + prvo.dropFirst() + ", " + drugo + "."
    }
    private static func rec(_ n: Int) -> String {
        let r = ["nula", "jedna", "dve", "tri", "četiri", "pet", "šest", "sedam", "osam", "devet", "deset"]
        return r.indices.contains(n) ? r[n] : "\(n)"
    }
}

/// Vrh ekrana rezultata: puna boja igre, ogroman broj i polica odgovora koja stoji na ivici.
struct RezultatGlava<Desno: View>: View {
    let igra: String
    let boja: Color
    let veliko: String
    var uz = ""
    var tacno: [Bool] = []
    let zatvori: () -> Void
    @ViewBuilder var desno: Desno

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                KrugDugme(ikonica: "xmark", opis: "Zatvori", radnja: zatvori)
                Spacer()
                Text(igra).font(.tekst(17, .semibold))
                Spacer()
                desno.frame(minWidth: 44, minHeight: 44)
            }
            .environment(\.colorScheme, .dark)
            HStack(alignment: .lastTextBaseline, spacing: 12) {
                Text(veliko).font(.system(size: veliko.count > 3 ? 96 : 160, weight: .heavy)).tracking(veliko.count > 3 ? -4 : -9)
                    .monospacedDigit().lineLimit(1).minimumScaleFactor(0.5)
                Text(uz).font(.naslov(26)).lineLimit(1)
            }
            .frame(height: 158, alignment: .bottomLeading)
            .accessibilityElement(children: .combine)
            if tacno.isEmpty { Color.clear.frame(height: 20) } else { KnjigeRezultata(tacno: tacno).padding(.top, 8) }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 18)
        .background { boja.ignoresSafeArea(edges: .top) }
        .statusBarHidden()
    }
}

/// Dva do četiri broja u redu, razdvojena tankom linijom.
struct BrojeviURedu: View {
    let stavke: [(vrednost: String, naziv: String)]
    var naBoji = false
    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(stavke.enumerated()), id: \.offset) { i, s in
                if i > 0 { (naBoji ? Color.white.opacity(0.35) : Color.kremTamnija).frame(width: 1, height: 36).padding(.trailing, 14) }
                VStack(alignment: .leading, spacing: 1) {
                    Text(s.vrednost).font(.naslov(22)).tracking(-0.6).monospacedDigit().foregroundStyle(naBoji ? Color.white : Color.mastilo)
                    Text(s.naziv).font(.tekst(14)).foregroundStyle(naBoji ? Color.white.opacity(0.85) : Color.sivaTekst)
                }
                .lineLimit(1).minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
            }
        }
    }
}

/// Vrh ekrana sa formom: puna boja od ivice do ivice, veliki naslov i lik koji čita na donjoj ivici.
struct GlavaBoje<Traka: View>: View {
    let naslov: String
    let tekst: String
    var maskota: Maskota? = nil
    var boja: Color = .nebo
    @ViewBuilder var traka: Traka

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            traka.padding(.leading, -12)
            HStack(alignment: .bottom, spacing: 8) {
                VStack(alignment: .leading, spacing: 8) {
                    Naslov(tekst: naslov, velicina: 34)
                    Text(tekst).font(.tekst(16)).fixedSize(horizontal: false, vertical: true)
                }
                .padding(.bottom, 22)
                .frame(maxWidth: .infinity, alignment: .leading)
                if let maskota { MaskotaSlika(maskota: maskota, velicina: 124) }
            }
        }
        .padding(.horizontal, 20)
        .modifier(SvetlaTema(ukljuceno: true))
        .background { boja.padding(.top, -900) }
    }
}

/// Red knjiga koje izranjaju iz daske, za uvod i pokretanje aplikacije.
struct RedKnjiga: View {
    var visina: CGFloat = 1
    @State private var stigle = false
    @Environment(\.accessibilityReduceMotion) private var manjeKretanja

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .bottom, spacing: 5) {
                ForEach(Array((Knjiga.igre + Knjiga.igre).enumerated()), id: \.offset) { i, k in
                    Hrbat(naslov: k.naslov, boja: k.boja, slova: k.slova, sirina: k.sirina, visina: k.visina * visina)
                        .offset(y: stigle || manjeKretanja ? 0 : 320)
                        .animation(.spring(duration: 0.55, bounce: 0.22).delay(Double(i) * 0.05), value: stigle)
                }
            }
            .fixedSize()
            .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading).padding(.leading, 18)
            .clipped()
            Daska()
        }
        .onAppear { stigle = true }
        .accessibilityHidden(true)
    }
}

extension Color {
    /// Boja slova na ovoj podlozi: crna na svetloj, bela na tamnoj.
    var slova: Color {
        var c: CGFloat = 0, z: CGFloat = 0, p: CGFloat = 0
        UIColor(self).getRed(&c, green: &z, blue: &p, alpha: nil)
        return 0.3 * c + 0.59 * z + 0.11 * p > 0.6 ? .tinta : .white
    }
}
