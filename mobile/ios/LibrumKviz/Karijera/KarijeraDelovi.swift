import SwiftUI

// Delovi Karijeriste u jeziku police (vlasnik 24.12.2026): zgrada je prvi prizor, pitanje je sprat,
// šef uleti preko celog ekrana, plata stiže kao listić. Mokap: predlog4.png.

/// Zgrada na nebu tog dana, sa ulicom ispred. Ide od ivice do ivice i ispod sata telefona.
struct PrizorZgrade: View {
    let slika: String
    let mesto: String
    var visina: CGFloat = 350
    /// Manja i veća zgrada sa strane (odakle si krenuo i šta te čeka).
    var levo: String? = nil
    var desno: String? = nil
    /// Nazivi ispod zgrada (garaža, kancelarija, sprat); srednji je tvoj.
    var natpisi: [String] = []

    /// Noću i uveče su slova na nebu bela.
    static var tamno: Bool { Nebo.Doba.sada() == .noc }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .bottom, spacing: 0) {
                sused(levo, 0.26)
                Image(slika).resizable().scaledToFit().frame(height: visina * (natpisi.isEmpty ? (visina > 400 ? 0.62 : 0.74) : 0.56)).layoutPriority(1)
                sused(desno, 0.36).opacity(0.55)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            HStack(spacing: 0) {
                ForEach(Array(natpisi.enumerated()), id: \.offset) { i, n in
                    Text(n).font(.tekst(14, i == natpisi.count / 2 ? .bold : .regular)).lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: .infinity)
                }
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: natpisi.isEmpty ? 14 : 38)
            .background(Color(hex: 0x23262D))
        }
        .overlay(alignment: .bottom) { Ulica(mesto: mesto, gustina: 0.8).frame(height: 210).padding(.bottom, natpisi.isEmpty ? 5 : 34) }
        .frame(height: visina)
        .background { Nebo(mesto: mesto).padding(.top, -90) }
        .background { Nebo.Doba.sada().boje[0].padding(.top, -900) }
        .accessibilityHidden(true)
    }

    @ViewBuilder private func sused(_ slika: String?, _ deo: CGFloat) -> some View {
        if let slika { Image(slika).resizable().scaledToFit().frame(maxWidth: .infinity, maxHeight: visina * deo, alignment: .bottom) }
        else if !natpisi.isEmpty { Color.clear.frame(height: 1).frame(maxWidth: .infinity) }
    }
}

/// Runde kao prozori: upaljen je gotova runda, uokviren je sledeća.
struct Prozori: View {
    let ukupno: Int
    let gotovo: Int
    var prazno: Color = .udubljeno
    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<max(1, ukupno), id: \.self) { i in
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(i < gotovo ? Color.zuta : i == gotovo ? .clear : prazno)
                    .overlay { if i == gotovo { RoundedRectangle(cornerRadius: 5, style: .continuous).strokeBorder(Color.mastilo, lineWidth: 3) } }
                    .frame(height: 38)
            }
        }
        .accessibilityHidden(true)
    }
}

/// Zgrada runde: deset pitanja je deset spratova. Žut je rešen, crven promašen, beo je na redu.
struct Spratovi: View {
    let ishodi: [Bool]
    var body: some View {
        VStack(spacing: 3) {
            ForEach((0..<10).reversed(), id: \.self) { i in
                let tacno: Bool? = i < ishodi.count ? ishodi[i] : nil
                let naRedu = i == ishodi.count
                Text("\(i + 1)").font(.system(size: 14, weight: .heavy)).monospacedDigit()
                    .foregroundStyle(tacno == nil && !naRedu ? Color.white.opacity(0.6) : tacno == false ? .white : .tinta)
                    .frame(width: 52, height: 27)
                    .background(naRedu ? Color.white : tacno == true ? .zuta : tacno == false ? Color(hex: 0xD2441F) : .white.opacity(0.12),
                                in: RoundedRectangle(cornerRadius: 5, style: .continuous))
            }
        }
        .padding(4)
        .background(Color.ljubicasta, in: UnevenRoundedRectangle(topLeadingRadius: 9, bottomLeadingRadius: 4, bottomTrailingRadius: 4, topTrailingRadius: 9))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Sprat \(min(ishodi.count + 1, 10)) od 10, \(ishodi.filter { $0 }.count) tačnih")
    }
}

/// Oblačić sa repićem nadole.
struct Oblacic<Sadrzaj: View>: View {
    var rep: CGFloat = 0.6
    @ViewBuilder let sadrzaj: Sadrzaj
    var body: some View {
        sadrzaj.foregroundStyle(Color.tinta)
            .padding(20).frame(maxWidth: .infinity, alignment: .leading)
            .background(.white, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(alignment: .bottom) {
                GeometryReader { g in
                    Path { p in
                        let x = g.size.width * rep
                        p.move(to: CGPoint(x: x - 16, y: g.size.height - 1)); p.addLine(to: CGPoint(x: x + 16, y: g.size.height - 1)); p.addLine(to: CGPoint(x: x, y: g.size.height + 22)); p.closeSubpath()
                    }
                    .fill(.white)
                }
            }
            .padding(.bottom, 22)
    }
}

/// Posle odgovora, preko celog ekrana: šef sa rečenicom (kod svog gazde nema šefa, vidi se zgrada), dole tačan odgovor i sprat.
struct PosleOdgovora: View {
    let tacno: Bool
    let odgovor: String
    /// Redni broj sprata, 1 do 10.
    let sprat: Int
    var sef: (slika: String, tekst: String, zensko: Bool)? = nil
    var zgrada = "Karijera_Korporacija_1"
    var mesto = "korporacija"
    @State private var stigao = false
    @Environment(\.accessibilityReduceMotion) private var manjeKretanja

    private static let redni = ["Prvi", "Drugi", "Treći", "Četvrti", "Peti", "Šesti", "Sedmi", "Osmi", "Deveti", "Deseti"]

    var body: some View {
        VStack(spacing: 0) {
            if let sef {
                VStack(spacing: 0) {
                    Oblacic { Text(sef.tekst).font(.naslov(25)).tracking(-0.7).lineLimit(4).minimumScaleFactor(0.8) }
                        .scaleEffect(stigao || manjeKretanja ? 1 : 0.7, anchor: .bottom).opacity(stigao || manjeKretanja ? 1 : 0)
                    // Od ivice do ivice: ramena izlaze van ekrana, a donja traka seče poprsje.
                    Color.clear.overlay(alignment: .top) { Image(sef.slika).resizable().scaledToFill() }
                        .padding(.horizontal, -16)
                        .offset(y: stigao || manjeKretanja ? 0 : 260)
                }
                .padding(.horizontal, 16).padding(.top, 14)
                .clipped()
                .background { Color.zuta.ignoresSafeArea() }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(sef.zensko ? "Šefica" : "Šef") kaže: \(sef.tekst)")
            } else {
                GeometryReader { g in PrizorZgrade(slika: zgrada, mesto: mesto, visina: g.size.height) }.accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("Tačan odgovor").font(.tekst(15, .semibold))
                Text(odgovor).font(.naslov(38)).tracking(-1.2).lineLimit(2).minimumScaleFactor(0.5)
                Text("\(Self.redni[min(max(sprat, 1), 10) - 1]) sprat je \(tacno ? "osvojen" : "promašen")").font(.tekst(15, .semibold))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 20).padding(.top, 18).padding(.bottom, 14)
            .frame(maxWidth: .infinity, minHeight: 136, alignment: .leading)
            .background { (tacno ? Color(hex: 0x1B7A5A) : Color(hex: 0xC93E1A)).ignoresSafeArea() }
            .accessibilityElement(children: .combine)
        }
        .statusBarHidden()
        .onAppear { withAnimation(.spring(duration: 0.45, bounce: 0.3)) { stigao = true } }
    }
}

/// Dvoje kolega koji ogovaraju: jedno šapuće, drugo se smeje ili čudi. Isti broj daje isti par.
struct KolegeTrac: View {
    let broj: Int
    static let boje: [Color] = [.zuta, .narandzasta, .nebo, Color(hex: 0x7FD0AE)]
    var boja: Color { Self.boje[broj % Self.boje.count] }
    var body: some View {
        let levi = broj % 6 + 1, desni = (broj + 1 + broj / 6 % 5) % 6 + 1
        HStack(alignment: .bottom, spacing: -34) {
            Image("Karijera_Asistent_\(levi)_sapuce").resizable().scaledToFit().zIndex(1)
            Image("Karijera_Asistent_\(desni)_\(broj / 4 % 2 == 0 ? "smeh" : "sok")").resizable().scaledToFit()
        }
        .padding(.horizontal, -12)
        .accessibilityHidden(true)
    }
}

/// Listić od papira: donja ivica je otkinuta.
struct Listic: Shape {
    func path(in r: CGRect) -> Path {
        let zub: CGFloat = 9, broj = max(1, Int(r.width / 24)), korak = r.width / CGFloat(broj)
        var p = Path()
        p.move(to: CGPoint(x: r.minX + 8, y: r.minY)); p.addLine(to: CGPoint(x: r.maxX - 8, y: r.minY))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY + 8), control: CGPoint(x: r.maxX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        for i in 0..<broj {
            let x = r.maxX - CGFloat(i) * korak
            p.addLine(to: CGPoint(x: x - korak / 2, y: r.maxY - zub)); p.addLine(to: CGPoint(x: x - korak, y: r.maxY))
        }
        p.addLine(to: CGPoint(x: r.minX, y: r.minY + 8))
        p.addQuadCurve(to: CGPoint(x: r.minX + 8, y: r.minY), control: CGPoint(x: r.minX, y: r.minY))
        return p
    }
}

/// Isprekidana crta na listiću.
struct Perforacija: View {
    var body: some View {
        Path { p in p.move(to: .zero); p.addLine(to: CGPoint(x: 1000, y: 0)) }
            .stroke(Color(hex: 0xCFCFD4), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4])).frame(height: 1.5).clipped()
            .accessibilityHidden(true)
    }
}

/// Pločica koja ne bledi kad radnja nije moguća: opis kaže zašto, pa mora da se čita.
struct BezBledenja: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { configuration.label.opacity(configuration.isPressed ? 0.8 : 1) }
}

/// Kartica zgrade u malom: nebo, zgrada i ivica ulice.
struct SlicicaZgrade: View {
    let slika: String
    var velicina: CGFloat = 92
    var body: some View {
        Image(slika).resizable().scaledToFit().padding(.top, 8).padding(.horizontal, 5)
            .frame(width: velicina, height: velicina, alignment: .bottom)
            .background(Color(hex: 0xBFD9F2))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .accessibilityHidden(true)
    }
}
