import SwiftUI

/// Deset covera profila iz Librum eBook-a (isti crteži i boje), nacrtani kodom. Mere su za širinu 390 i rastu sa širinom.
struct UmetnickaPozadina: View {
    let broj: Int

    static let nazivi = ["Zalazak", "More", "Tačke", "Ruža", "Indigo", "Ćilibar", "Brda", "Lepeza", "Bauhaus", "Noćno nebo"]

    /// Stalna pozadina za čitaoca: ista na svakom telefonu i posle svakog otvaranja (zbir slova, ne hashValue
    /// koji se menja pri svakom pokretanju).
    ///
    /// Primer: `UmetnickaPozadina.za("ana.cita")` → uvek isti broj 0…9
    static func za(_ korisnicko: String) -> Int {
        korisnicko.unicodeScalars.reduce(0) { $0 + Int($1.value) } % nazivi.count
    }

    /// talasi: pozadina i slojevi od tamnijeg ka svetlijem (More, Ruža, Indigo, Ćilibar)
    private static let talasi: [Int: [UInt32]] = [
        1: [0x0F6E6A, 0x13887F, 0x2BA59A, 0x58C2B0, 0x7FD1C0, 0x97DCC8, 0xBCE8DA, 0xD5F2E6],
        3: [0x7A1F3D, 0x9E2A4F, 0xB8395F, 0xC2456A, 0xDB7093, 0xE68BA8, 0xEFA7BC, 0xFADDE6],
        4: [0x1B2A6B, 0x27408B, 0x33509F, 0x3F5FB5, 0x6A8BD6, 0x87A5E2, 0xA5BEEE, 0xDCE6FA],
        5: [0x8A3B12, 0xB0531A, 0xC16422, 0xD2732A, 0xE9A05A, 0xEFB577, 0xF4C994, 0xFBEBD4],
    ]

    var body: some View {
        Canvas { c, v in
            let w = v.width, h = v.height, s = w / 390, uspravno = h > w
            let sve = CGRect(origin: .zero, size: v)
            func krug(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ boja: UInt32, _ o: Double = 1) {
                c.fill(Path(ellipseIn: .init(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(Color(hex: boja).opacity(o)))
            }
            switch broj {
            case 0: // Zalazak: sunce u prugama
                c.fill(Path(sve), with: .linearGradient(.init(colors: [Color(hex: 0xFF8A5B), Color(hex: 0x7B3FA0)]), startPoint: .zero, endPoint: .init(x: 0, y: h)))
                let (cx, cy, r) = uspravno ? (w * 0.5, h * 0.68, w * 0.31) : (w * 0.69, h * 0.6, w * 0.18)
                krug(cx, cy, r, 0xFFD27A, 0.9)
                var y = cy + r * 0.15, i = 0.0
                while y < h { c.fill(Path(CGRect(x: 0, y: y, width: w, height: r * 0.09)), with: .color(Color(hex: 0x7B3FA0).opacity(min(0.9, 0.25 + i * 0.1)))); y += r * 0.19; i += 1 }
            case 1, 3, 4, 5: // talasi u četiri boje
                let b = Self.talasi[broj]!
                c.fill(Path(sve), with: .color(Color(hex: b[0])))
                let slojeva = b.count - 1
                let (vrh, korak) = uspravno ? (0.36, 0.085) : (0.16, 0.12)
                for n in 0..<slojeva {
                    let y0 = h * (vrh + Double(n) * korak)
                    var p = Path(); p.move(to: .init(x: 0, y: y0))
                    for x in stride(from: 0.0, through: w + 10 * s, by: 10 * s) { p.addLine(to: .init(x: x, y: y0 + sin(x / (45 * s) + Double(n)) * 12 * s)) }
                    p.addLine(to: .init(x: w, y: h)); p.addLine(to: .init(x: 0, y: h)); p.closeSubpath()
                    c.fill(p, with: .color(Color(hex: b[n + 1])))
                }
            case 2: // Tačke
                c.fill(Path(sve), with: .color(Color(hex: 0xF2B632)))
                var seme: UInt64 = 3
                let boje: [UInt32] = [0xE4572E, 0x1E3A8A, 0xFFF4E0, 0x2E8B57]
                var y = 18 * s, red = 0
                while y < h {
                    var x = (18 + Double(red % 2) * 18) * s
                    while x < w {
                        seme = seme &* 6364136223846793005 &+ 1442695040888963407
                        krug(x, y, 7 * s, boje[Int(seme >> 33) % boje.count]); x += 36 * s
                    }
                    y += 36 * s; red += 1
                }
            case 6: // Brda pod mesecom
                c.fill(Path(sve), with: .linearGradient(.init(colors: [Color(hex: 0x1B1F4B), Color(hex: 0x4C3F91)]), startPoint: .zero, endPoint: .init(x: 0, y: h)))
                krug(w * 0.77, uspravno ? h * 0.16 : h * 0.28, (uspravno ? 34 : 26) * s, 0xFDE2A6)
                let (vrh, korak, visina) = uspravno ? (0.68, 0.072, 50.0) : (0.48, 0.128, 40.0)
                for (n, b) in [UInt32(0x7A5CBF), 0x9B72CF, 0xC39BD3, 0xE8D5F2].enumerated() {
                    let y0 = h * (vrh + Double(n) * korak)
                    var p = Path(); p.move(to: .init(x: 0, y: y0))
                    for x in stride(from: 0.0, through: w + 10 * s, by: 10 * s) { p.addLine(to: .init(x: x, y: y0 - abs(sin(x / ((70 + Double(n) * 15) * s) + Double(n))) * visina * s)) }
                    p.addLine(to: .init(x: w, y: h)); p.addLine(to: .init(x: 0, y: h)); p.closeSubpath()
                    c.fill(p, with: .color(Color(hex: b)))
                }
            case 7: // Lepeza zraka
                c.fill(Path(sve), with: .color(Color(hex: 0xFDF0E3)))
                let zraka = uspravno ? 30 : 24
                let centar = CGPoint(x: w / 2, y: h + (uspravno ? 40 : 50) * s), duzina = max(w, h) * 2
                for i in 0..<zraka {
                    let a1 = .pi * Double(i) / Double(zraka) + .pi, a2 = .pi * (Double(i) + 0.5) / Double(zraka) + .pi
                    var p = Path(); p.move(to: centar)
                    p.addLine(to: .init(x: centar.x + duzina * cos(a1), y: centar.y + duzina * sin(a1)))
                    p.addLine(to: .init(x: centar.x + duzina * cos(a2), y: centar.y + duzina * sin(a2))); p.closeSubpath()
                    c.fill(p, with: .color(Color(hex: 0xF25C54)))
                }
                krug(centar.x, centar.y, (uspravno ? 130 : 90) * s, 0xF7B267)
            case 8: // Bauhaus
                c.fill(Path(sve), with: .color(Color(hex: 0xEDE6D6)))
                let traka = (uspravno ? 120 : 130) * s
                c.fill(Path(CGRect(x: 0, y: 0, width: traka, height: h)), with: .color(Color(hex: 0xC8553D)))
                krug(traka, uspravno ? 150 * s : h * 0.5, (uspravno ? 90 : 80) * s, 0x28536B)
                krug(w * 0.88, h, w * 0.26, 0xF2A541)
                var kv = c
                kv.translateBy(x: w * 0.76, y: uspravno ? h * 0.12 : h * 0.3); kv.rotate(by: .degrees(12))
                kv.fill(Path(CGRect(x: -45 * s, y: -45 * s, width: 90 * s, height: 90 * s)), with: .color(Color(hex: 0x28536B)))
                krug(w * 0.55, h * 0.8, 22 * s, 0xC8553D)
            default: // Noćno nebo
                c.fill(Path(sve), with: .radialGradient(.init(colors: [Color(hex: 0x2D6A4F), Color(hex: 0x081C15)]), center: .init(x: w * 0.7, y: h * 0.25), startRadius: 0, endRadius: max(w, h)))
                var seme: UInt64 = 11
                func sledeci() -> Double { seme = seme &* 6364136223846793005 &+ 1442695040888963407; return Double(seme >> 33) / Double(1 << 31) }
                for _ in 0..<Int(w * h / (1100 * s * s)) {
                    let r = (0.6 + sledeci() * 1.8) * s
                    krug(sledeci() * w, sledeci() * h, r, 0xF1FAEE, 0.4 + sledeci() * 0.6)
                }
                let (mx, my) = (w * 0.75, uspravno ? h * 0.16 : h * 0.3)
                krug(mx, my, 34 * s, 0xF1FAEE, 0.92)
                krug(mx + 13 * s, my - 8 * s, 30 * s, 0x0E2E22)
            }
        }
        .accessibilityHidden(true)
    }
}

/// Izbor covera: sličice u mreži, dodir bira odmah.
struct IzborCovera: View {
    @Binding var izabran: Int
    var kolona = 2

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: kolona), spacing: 10) {
            ForEach(UmetnickaPozadina.nazivi.indices, id: \.self) { i in
                Button { izabran = i } label: {
                    UmetnickaPozadina(broj: i).aspectRatio(1.6, contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: kolona > 3 ? 10 : 16, style: .continuous))
                        .padding(4)
                        .overlay { if izabran == i { RoundedRectangle(cornerRadius: kolona > 3 ? 14 : 20, style: .continuous).stroke(Color.mastilo, lineWidth: 3) } }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Cover \(UmetnickaPozadina.nazivi[i])").accessibilityAddTraits(izabran == i ? .isSelected : [])
            }
        }
        .sensoryFeedback(.selection, trigger: izabran)
    }
}
