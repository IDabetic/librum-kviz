import SwiftUI

// Delovi izgleda Osvajača (mokap predlog3): silueta države, ratna karta u ruci, knjige bitke i mapa kraja.

extension Color {
    /// Boja igrača kao pozadina celog ekrana: svetle dobijaju tamniju nijansu da beo tekst ostane čitljiv.
    static func bojaBitke(_ hex: UInt32?) -> Color {
        switch hex {
        case nil: .ljubicasta
        case 0xE9AE1B: Color(hex: 0xA86400)
        case 0xE2573A: Color(hex: 0xD2441F)
        case 0x7C6BC4: Color(hex: 0x5E4DA8)
        case let h?: Color(hex: h)
        }
    }
}

/// Najveći komad države (bez udaljenih ostrva), uklopljen u okvir.
struct Silueta: Shape {
    let oblast: String

    private static let glavni: [String: Path] = Dictionary(uniqueKeysWithValues: Mapa.oblasti.map { o in
        let komadi = o.d.split(separator: "M").map { PutanjeMape.parsiraj("M" + $0) }
        func velicina(_ p: Path) -> CGFloat { p.boundingRect.width * p.boundingRect.height }
        return (o.id, komadi.max { velicina($0) < velicina($1) } ?? Path())
    })

    func path(in r: CGRect) -> Path {
        guard let p = Self.glavni[oblast], case let b = p.boundingRect, b.width > 0, b.height > 0 else { return Path() }
        let k = min(r.width / b.width, r.height / b.height)
        return p.applying(CGAffineTransform(translationX: -b.midX, y: -b.midY).concatenating(.init(scaleX: k, y: k)).concatenating(.init(translationX: r.midX, y: r.midY)))
    }
}

/// „Austrija je tvoja.” kad je rod siguran po završetku imena; inače „Osvojeno: Filipini”.
func osvojenaRecenica(_ ime: String) -> String {
    let reci = ime.split(separator: " ")
    if reci.count <= 2, reci.allSatisfy({ $0.hasSuffix("a") }), !ime.contains("strva") { return "\(ime) je tvoja." }
    if reci.count == 1, let z = ime.last, z.isLowercase, !"aei".contains(z) { return "\(ime) je tvoj." }
    return "Osvojeno: \(ime)"
}

extension Karta {
    var boja: Color {
        switch self {
        case .spijun: .ljubicasta; case .pojacanje: Color(hex: 0x1B7A5A); case .zamrzni: .nebo
        case .drugiPokusaj: .zuta; case .sabotaza: .bordo
        }
    }
    var slova: Color { self == .zamrzni || self == .drugiPokusaj ? .tinta : .white }
}

/// Ratna karta: puna boja, naziv gore, znak dole, beli rub.
struct RatnaKartaView: View {
    let karta: Karta
    var sirina: CGFloat = 78

    var body: some View {
        VStack(alignment: .leading) {
            Text(karta.naziv).font(.system(size: sirina * 0.155, weight: .bold)).lineLimit(2).minimumScaleFactor(0.7)
            Spacer(minLength: 0)
            Image(systemName: karta.ikonica).font(.system(size: sirina * 0.32, weight: .bold))
        }
        .foregroundStyle(karta.slova)
        .padding(sirina * 0.12)
        .frame(width: sirina, height: sirina * 1.4, alignment: .topLeading)
        .background(karta.boja)
        .clipShape(RoundedRectangle(cornerRadius: sirina * 0.12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: sirina * 0.12, style: .continuous).stroke(.white, lineWidth: max(2, sirina * 0.03)))
        .shadow(color: .black.opacity(0.18), radius: 5, y: 3)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(karta.naziv)
    }
}

/// Lepeza karata u ruci.
struct RukaKarata: View {
    let karte: [Karta]
    let otvori: () -> Void

    var body: some View {
        Button(action: otvori) {
            HStack(spacing: -14) {
                ForEach(Array(karte.enumerated()), id: \.offset) { i, k in
                    let od = Double(i) - Double(karte.count - 1) / 2
                    RatnaKartaView(karta: k).rotationEffect(.degrees(od * 6)).offset(y: abs(od) * 4)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
        .buttonStyle(BezPrigusenja())
        .animation(.spring(duration: 0.4, bounce: 0.25), value: karte)
        .accessibilityLabel("Ratne karte: \(karte.count)")
        .accessibilityHint("Otvara karte i njihove opise")
    }
}

/// Pitanja jedne strane u bitki kao knjige: tačno stoji, netačno se nagnulo, ostalo je prazno mesto.
struct KnjigeBitke: View {
    let ukupno: Int
    let tacnih: Int
    let odgovoreno: Int
    var boja: Color = .white

    var body: some View {
        HStack(alignment: .bottom, spacing: 4) {
            ForEach(0..<ukupno, id: \.self) { i in
                if i < tacnih {
                    RoundedRectangle(cornerRadius: 2).fill(boja).frame(width: 9, height: 30)
                } else if i < odgovoreno {
                    RoundedRectangle(cornerRadius: 2).stroke(boja.opacity(0.7), lineWidth: 1.5).frame(width: 9, height: 28).rotationEffect(.degrees(16)).padding(.horizontal, 2)
                } else {
                    RoundedRectangle(cornerRadius: 2).stroke(boja.opacity(0.6), style: StrokeStyle(lineWidth: 1.2, dash: [3, 2.5])).frame(width: 9, height: 30)
                }
            }
        }
        .animation(.spring(duration: 0.4, bounce: 0.3), value: tacnih)
    }
}

/// Mapa sveta (ili kontinenta) u bojama igrača, bez znački: za kraj partije.
struct MapaKraja: View {
    let stanje: Stanje

    var body: some View {
        let igra = Mapa.oblasti.filter { stanje.oblasti[$0.id] != nil }
        let svet = igra.count == Mapa.oblasti.count
        let okvir = svet ? CGRect(x: 0, y: 0, width: Mapa.sirina, height: Mapa.visina)
            : igra.compactMap { PutanjeMape.sve[$0.id]?.boundingRect }.reduce(CGRect.null) { $0.union($1) }
        Canvas { ctx, v in
            let k = min(v.width / okvir.width, v.height / okvir.height)
            ctx.translateBy(x: (v.width - okvir.width * k) / 2 - okvir.minX * k, y: (v.height - okvir.height * k) / 2 - okvir.minY * k)
            ctx.scaleBy(x: k, y: k)
            for o in igra {
                guard let put = PutanjeMape.sve[o.id] else { continue }
                let boja = stanje.igraci.first { $0.tim == stanje.oblasti[o.id]?.vlasnik }.map { Color(hex: $0.boja) } ?? Color(hex: 0xDDD6C6)
                ctx.fill(put, with: .color(boja))
                ctx.stroke(put, with: .color(Color(hex: 0xF7F3E6)), lineWidth: 0.7 / k)
            }
        }
        .aspectRatio(okvir.width / max(1, okvir.height), contentMode: .fit)
        .accessibilityLabel("Mapa na kraju partije")
    }
}

/// Glavno dugme na punoj boji: belo, tamna slova.
struct BeloDugme: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.tekst(18, .bold)).foregroundStyle(Color.tinta)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(.white, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

/// Odnos snaga: moj grb i vojske levo, rivalov desno, prednost u sredini.
struct OdnosSnaga: View {
    let moj: VrstaVojske?
    let moje: Int
    let rival: VrstaVojske?
    let rivalIme: String?
    let njihove: Int
    /// Plus je za mene.
    let prednost: Int

    var body: some View {
        HStack(spacing: 10) {
            if let moj { Image(moj.grb).resizable().scaledToFit().frame(height: 54) }
            strana(moje, "Ti", .leading)
            Spacer(minLength: 4)
            if prednost != 0 {
                VStack(spacing: 0) {
                    Text("+\(abs(prednost)) \(abs(prednost) == 1 ? "tačan" : "tačna")").font(.tekst(16, .bold))
                    Text(prednost > 0 ? "tvoja prednost" : "prednost rivala").font(.tekst(14))
                }
                .lineLimit(1).minimumScaleFactor(0.7)
                Spacer(minLength: 4)
            }
            strana(njihove, rivalIme ?? "Bez vojske", .trailing)
            if let rival { Image(rival.grb).resizable().scaledToFit().frame(height: 54) }
        }
        .foregroundStyle(.white).padding(14)
        .background(.black.opacity(0.24), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func strana(_ n: Int, _ ime: String, _ poravnanje: HorizontalAlignment) -> some View {
        VStack(alignment: poravnanje, spacing: -2) {
            Text("\(n)").font(.naslov(30)).monospacedDigit()
            Text(ime).font(.tekst(14)).lineLimit(1)
        }
    }
}
