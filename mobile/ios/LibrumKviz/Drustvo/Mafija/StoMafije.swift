import SwiftUI

/// Okrugli sto: svi sede ukrug (ti dole), a ruke pokazuju ko koga proziva ili za koga glasa.
struct StoMafije<Sredina: View>: View {
    struct Potez: Identifiable, Equatable { let ko: Int; let koga: Int; var id: String { "\(ko)-\(koga)" } }
    let soba: SobaDrustva<Mafija>
    let zivi: [Int]
    let ruke: [Potez]
    let izabran: Int?
    let moze: (Int) -> Bool
    let dodir: (Int) -> Void
    @ViewBuilder let sredina: Sredina
    @Environment(\.accessibilityReduceMotion) private var bezPokreta

    private static var rukavi: [UInt32] { [0x2349B8, 0xD2441F, 0x1B7A5A, 0x7A3E9D, 0xF4B90A, 0x8FCBFF, 0x7A1F3D, 0xF07A5A, 0x14152B, 0x7BD0A4, 0xF6C9A8, 0x5A45C4] }
    private static var koze: [UInt32] { [0xF2C09A, 0x8E5B3F, 0xE8A77E, 0xC98A5E] }

    var body: some View {
        GeometryReader { g in
            let mesta = soba.svaMesta, n = mesta.count, tablet = g.size.width > 600, lice: CGFloat = tablet ? 96 : n > 9 ? 50 : 60, uvecaj: CGFloat = tablet ? 1.8 : 1
            let rx = g.size.width / 2 - lice / 2 - 6, ry = g.size.height / 2 - lice / 2 - 16
            let ja = mesta.firstIndex(of: soba.mojeMesto) ?? 0
            let gde: [Int: CGPoint] = Dictionary(uniqueKeysWithValues: mesta.enumerated().map { i, m in
                let u = Double(i - ja) / Double(n) * 2 * .pi + .pi / 2
                return (m, CGPoint(x: g.size.width / 2 + rx * cos(u), y: g.size.height / 2 - 6 + ry * sin(u)))
            })
            ZStack {
                Ellipse().fill(Color(hex: 0x5B3420)).overlay { Ellipse().inset(by: 9).fill(Color(hex: 0x1F6B4F)) }
                    .frame(width: rx * 2 - lice * 0.5, height: ry * 2 - lice * 0.35).position(x: g.size.width / 2, y: g.size.height / 2 - 6)
                sredina.foregroundStyle(.white).frame(width: (rx * 2 - lice * 2.1) / uvecaj, height: (ry * 2 - lice * 2.3) / uvecaj).scaleEffect(uvecaj).position(x: g.size.width / 2, y: g.size.height / 2 - 6)
                ForEach(ruke) { p in
                    if let a = gde[p.ko], let b = gde[p.koga] { ruka(a, b, p.ko, lice).transition(bezPokreta ? .opacity : .scale(scale: 0.1, anchor: UnitPoint(x: a.x / g.size.width, y: a.y / g.size.height))) }
                }
                ForEach(mesta, id: \.self) { m in osoba(m, lice).position(gde[m]!) }
            }
            .animation(bezPokreta ? nil : .spring(duration: 0.4, bounce: 0.35), value: ruke)
        }
    }

    /// Rukav, manžetna i šaka sa ispruženim prstom, od onoga ko pokazuje ka meti.
    private func ruka(_ a: CGPoint, _ b: CGPoint, _ ko: Int, _ lice: CGFloat) -> some View {
        let d = hypot(b.x - a.x, b.y - a.y), duga = max(34, min(d - lice, d * 0.5, lice * 1.4) - lice * 0.28), ugao = atan2(b.y - a.y, b.x - a.x), od = lice * 0.42
        return Canvas { g, v in
            let c = Crtac(g: g), w = v.width
            c.kv(-6, 6, w - 26, 16, 6, Self.rukavi[ko % 12]); c.kv(w - 33, 5, 7, 18, 2, 0xFFFFFF)
            let k = Self.koze[ko % 4]; c.kv(w - 27, 5, 16, 18, 7, k); c.kv(w - 17, 7, 17, 7, 3.5, k); c.kv(w - 24, 12, 10, 1.4, 0, 0x14152B, 0.25); c.kv(w - 24, 16.5, 10, 1.4, 0, 0x14152B, 0.25)
        }
        .frame(width: duga, height: 28).rotationEffect(.radians(ugao))
        .position(x: a.x + cos(ugao) * (od + duga / 2), y: a.y + sin(ugao) * (od + duga / 2))
        .allowsHitTesting(false).accessibilityHidden(true)
    }

    private func osoba(_ m: Int, _ lice: CGFloat) -> some View {
        let tu = zivi.contains(m), na = ruke.filter { $0.koga == m }, on = izabran == m
        return Button { dodir(m) } label: {
            VStack(spacing: 2) {
                AvatarSlika(avatar: soba.avatar(m), velicina: lice).grayscale(tu ? 0 : 1).opacity(tu ? 1 : 0.45)
                    .overlay(Circle().strokeBorder(on ? Color.zuta : .white, lineWidth: on ? 5 : 2.5)).background(.white, in: Circle())
                    .overlay(alignment: .topTrailing) {
                        if !na.isEmpty { Text("\(na.count)").font(.system(size: 15, weight: .heavy)).monospacedDigit().foregroundStyle(.white).frame(width: 25, height: 25).background(Color(hex: 0xB3261A), in: Circle()).overlay(Circle().strokeBorder(.white, lineWidth: 2)).offset(x: 7, y: -5) }
                    }
                Text(m == soba.mojeMesto ? "Ti" : soba.ime(m)).font(.system(size: 13, weight: .heavy)).strikethrough(!tu).lineLimit(1).foregroundStyle(.white).padding(.horizontal, 6).background(Color.tinta.opacity(0.82), in: RoundedRectangle(cornerRadius: 5))
            }
            .frame(width: lice + 22).contentShape(Rectangle())
        }
        .buttonStyle(BezPrigusenja()).disabled(!tu || !moze(m))
        .accessibilityLabel(soba.ime(m) + (tu ? "" : ", van igre") + (na.isEmpty ? "" : ", pokazuju: " + na.map { soba.ime($0.ko) }.joined(separator: ", ")))
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}
