import SwiftUI

/// Crteži za „Ne ljuti se, čoveče”: park odozgo, kućice kao knjige i čovečuljci. Sve je ravna boja u dva tona.
enum Park {
    static let trava = Color(hex: 0xBFE3B4), travaTamna = Color(hex: 0xA6D49B), senka = Color(hex: 0x7DB87A)
    static let kamen = Color(hex: 0xFFFBF0), ivica = Color(hex: 0xD9CBA6)
}

/// Pozadina preko celog ekrana: brežuljci, drveće, jezerce i cveće. Sredina ostaje prazna jer je tu tabla.
struct ParkPozadina: View {
    var body: some View {
        Canvas { g, v in
            let w = v.width, h = v.height
            func krug(_ x: Double, _ y: Double, _ r: Double, _ b: Color) { g.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)), with: .color(b)) }
            func elipsa(_ x: Double, _ y: Double, _ a: Double, _ b: Double, _ c: Color) { g.fill(Path(ellipseIn: CGRect(x: x - a, y: y - b, width: 2 * a, height: 2 * b)), with: .color(c)) }
            g.fill(Path(CGRect(origin: .zero, size: v)), with: .color(Park.trava))
            elipsa(w * 0.95, h * 0.06, w * 0.55, h * 0.13, Park.travaTamna)
            elipsa(w * 0.05, h * 0.99, w * 0.6, h * 0.12, Park.travaTamna)

            func drvo(_ x: Double, _ y: Double, _ r: Double, _ b: Color, _ s: Color) {
                elipsa(x + r * 0.2, y + r * 1.5, r * 0.95, r * 0.25, Park.senka)
                g.fill(Path(roundedRect: CGRect(x: x - r * 0.13, y: y + r * 0.5, width: r * 0.26, height: r), cornerRadius: r * 0.1), with: .color(Color(hex: 0x8A5A3B)))
                krug(x, y, r, b)
                var p = g; p.clip(to: Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)))
                p.fill(Path(ellipseIn: CGRect(x: x - r * 1.5, y: y - r * 1.5, width: 2 * r, height: 2.2 * r)), with: .color(s))
            }
            func cvet(_ x: Double, _ y: Double, _ b: Color) {
                for k in 0..<5 { let u = Double(k) / 5 * 2 * .pi; krug(x + cos(u) * 4, y + sin(u) * 4, 3.2, b) }
                krug(x, y, 2.6, .zuta)
            }
            func zbun(_ x: Double, _ y: Double, _ r: Double, _ b: Color) {
                elipsa(x, y + r * 0.7, r * 1.5, r * 0.3, Park.senka)
                krug(x - r * 0.7, y + r * 0.15, r * 0.6, b); krug(x + r * 0.7, y + r * 0.15, r * 0.6, b); krug(x, y - r * 0.1, r * 0.8, b)
            }
            drvo(w * 0.9, h * 0.13, 34, Color(hex: 0x2E9466), Color(hex: 0x4BB07F))
            drvo(w * 0.74, h * 0.09, 25, Color(hex: 0xE98A2E), Color(hex: 0xF5A74F))
            zbun(w * 0.93, h * 0.225, 17, Color(hex: 0x2E9466))
            // Jezerce sa listom lokvanja.
            elipsa(w * 0.74, h * 0.945, 78, 26, Color(hex: 0x7FC4EA)); elipsa(w * 0.70, h * 0.938, 46, 12, Color(hex: 0xA9DAF3))
            elipsa(w * 0.84, h * 0.947, 11, 5, Color(hex: 0x2E9466)); cvet(w * 0.845, h * 0.942, .white)
            drvo(w * 0.1, h * 0.915, 30, Color(hex: 0x2E9466), Color(hex: 0x4BB07F))
            drvo(w * 0.25, h * 0.94, 21, Color(hex: 0xE2573A), Color(hex: 0xF07A5C))
            zbun(w * 0.44, h * 0.955, 14, Color(hex: 0x4BB07F))
            for (x, y, b) in [(0.08, 0.235, Color.white), (0.52, 0.235, Color(hex: 0xF07A5C)), (0.6, 0.255, .white), (0.36, 0.9, .white), (0.52, 0.915, Color(hex: 0xF07A5C)), (0.95, 0.89, .white), (0.6, 0.06, .white)] { cvet(w * x, h * y, b) }
        }
        .ignoresSafeArea().accessibilityHidden(true)
    }
}

/// Kamena ploča staze sa donjom ivicom, da se vidi debljina.
struct KamenaPloca<S: View>: View {
    let c: Double
    var boja: Color = Park.kamen
    var ivica: Color = Park.ivica
    @ViewBuilder var znak: S
    var body: some View {
        let s = c * 0.9, r = c * 0.26
        ZStack {
            RoundedRectangle(cornerRadius: r).fill(ivica).frame(width: s, height: s).offset(y: c * 0.1)
            RoundedRectangle(cornerRadius: r).fill(boja).frame(width: s, height: s).overlay { znak }
        }
    }
}

/// Kućica: zatvorena knjiga koja leži u travi, sa listovima dole i četiri mesta na koricama.
struct KnjigaKucica: View {
    let c: Double
    let boja: Color
    var body: some View {
        let s = c * 3.72, r = c * 0.3
        ZStack {
            RoundedRectangle(cornerRadius: r).fill(Park.senka).frame(width: s, height: s).offset(x: c * 0.08, y: c * 0.42)
            RoundedRectangle(cornerRadius: r).fill(boja).overlay(Color.black.opacity(0.28).clipShape(RoundedRectangle(cornerRadius: r))).frame(width: s, height: s).offset(y: c * 0.3)
            // Listovi.
            RoundedRectangle(cornerRadius: r * 0.8).fill(Color(hex: 0xFFF6E0)).frame(width: s * 0.95, height: s).offset(x: c * 0.05, y: c * 0.2)
                .overlay(alignment: .bottom) { VStack(spacing: c * 0.045) { ForEach(0..<2, id: \.self) { _ in Rectangle().fill(Park.ivica).frame(width: s * 0.86, height: 1) } }.offset(y: c * 0.14) }
            RoundedRectangle(cornerRadius: r).fill(boja).frame(width: s, height: s)
                .overlay(alignment: .leading) { UnevenRoundedRectangle(topLeadingRadius: r, bottomLeadingRadius: r).fill(.black.opacity(0.18)).frame(width: c * 0.34) }
                .overlay { RoundedRectangle(cornerRadius: r * 0.6).strokeBorder(.white.opacity(0.4), lineWidth: 2).padding(.leading, c * 0.5).padding([.vertical, .trailing], c * 0.16) }
        }
    }
}

/// Čovečuljak: telo kao kod drvene figure, a glava je lice igrača.
struct Covek: View {
    let avatar: String?
    let boja: Color
    let v: Double
    var stit = false

    private struct Telo: Shape {
        func path(in r: CGRect) -> Path {
            var p = Path()
            p.move(to: CGPoint(x: r.midX - r.width * 0.17, y: r.minY))
            p.addCurve(to: CGPoint(x: r.minX, y: r.maxY - r.height * 0.16), control1: CGPoint(x: r.midX - r.width * 0.2, y: r.midY), control2: CGPoint(x: r.minX + r.width * 0.02, y: r.midY))
            p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.maxY - r.height * 0.16), control: CGPoint(x: r.midX, y: r.maxY + r.height * 0.2))
            p.addCurve(to: CGPoint(x: r.midX + r.width * 0.17, y: r.minY), control1: CGPoint(x: r.maxX - r.width * 0.02, y: r.midY), control2: CGPoint(x: r.midX + r.width * 0.2, y: r.midY))
            p.closeSubpath()
            return p
        }
    }

    var body: some View {
        ZStack(alignment: .top) {
            Ellipse().fill(.black.opacity(0.2)).frame(width: v * 0.98, height: v * 0.32).offset(x: v * 0.05, y: v * 1.2)
            ZStack {
                Telo().stroke(.white, style: StrokeStyle(lineWidth: v * 0.12, lineJoin: .round))
                Telo().fill(boja)
                // Tamnija desna strana daje oblik bez preliva.
                Telo().fill(.black.opacity(0.2)).mask(alignment: .trailing) { Rectangle().frame(width: v * 0.32) }
            }
            .frame(width: v * 0.86, height: v * 0.8).offset(y: v * 0.6)
            Capsule().fill(.white).frame(width: v * 0.5, height: v * 0.13).offset(y: v * 0.72)
            AvatarSlika(avatar: avatar, velicina: v * 0.74).padding(v * 0.05).background(.white, in: Circle())
            if stit {
                Image(systemName: "shield.fill").font(.system(size: v * 0.5, weight: .black)).foregroundStyle(.white)
                    .overlay { Image(systemName: "shield.fill").font(.system(size: v * 0.38, weight: .black)).foregroundStyle(Color(hex: 0x3B62D6)) }.offset(x: v * 0.3, y: v * 0.75)
            }
        }
        .frame(width: v, height: v * 1.4, alignment: .top)
    }
}

/// Oguljena banana na stazi i na karti.
struct BananaCrtez: View {
    var body: some View {
        Canvas { g, v in
            let w = v.width, h = v.height
            g.fill(Path(ellipseIn: CGRect(x: w * 0.1, y: h * 0.74, width: w * 0.8, height: h * 0.2)), with: .color(.black.opacity(0.18)))
            func kora(_ x: Double, _ y: Double, _ b: UInt32) {
                var p = Path(); p.move(to: CGPoint(x: w * 0.42, y: h * 0.4)); p.addQuadCurve(to: CGPoint(x: w * x, y: h * y), control: CGPoint(x: w * (x < 0.5 ? 0.1 : 0.9), y: h * 0.42))
                p.addQuadCurve(to: CGPoint(x: w * 0.58, y: h * 0.45), control: CGPoint(x: w * (x < 0.5 ? 0.36 : 0.64), y: h * 0.86)); p.closeSubpath(); g.fill(p, with: .color(Color(hex: b)))
            }
            kora(0.06, 0.8, 0xE0A400); kora(0.94, 0.8, 0xE0A400); kora(0.42, 0.95, 0xF4C81E)
            var s = Path(); s.move(to: CGPoint(x: w * 0.38, y: h * 0.55)); s.addQuadCurve(to: CGPoint(x: w * 0.56, y: h * 0.06), control: CGPoint(x: w * 0.36, y: h * 0.2)); s.addQuadCurve(to: CGPoint(x: w * 0.62, y: h * 0.55), control: CGPoint(x: w * 0.7, y: h * 0.26)); s.closeSubpath()
            g.fill(s, with: .color(Color(hex: 0xFFF6CF))); g.fill(Path(ellipseIn: CGRect(x: w * 0.5, y: h * 0.03, width: w * 0.1, height: h * 0.09)), with: .color(Color(hex: 0x8A5A3B)))
        }
        .accessibilityHidden(true)
    }
}
