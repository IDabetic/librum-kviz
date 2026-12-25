import SwiftUI

/// Lik ispod kartice: agent crvenih ili plavih, prolaznik ili dvostruki agent sa maskom.
struct LikAgenta: View {
    let vrsta: Int
    static func boja(_ v: Int) -> Color { [Color(hex: 0xD8432B), Color(hex: 0x2B62C9), Color(hex: 0xD9C6A0), Color(hex: 0x15161C)][v] }
    var body: some View {
        Canvas { g, v in
            let c = min(v.width / 50, v.height / 50); var x = g; x.translateBy(x: v.width / 2, y: v.height - 50 * c); x.scaleBy(x: c, y: c)
            func kv(_ a: Double, _ b: Double, _ w: Double, _ h: Double, _ r: Double, _ f: UInt32) { x.fill(Path(roundedRect: CGRect(x: a, y: b, width: w, height: h), cornerRadius: r), with: .color(Color(hex: f))) }
            func obl(_ t: [(Double, Double)], _ f: UInt32) { var p = Path(); p.addLines(t.map { CGPoint(x: $0.0, y: $0.1) }); p.closeSubpath(); x.fill(p, with: .color(Color(hex: f))) }
            let kaput: UInt32 = [0x8F2415, 0x173C86, 0x8D7A55, 0x3A3C48][vrsta], sesir: UInt32 = [0x6E190D, 0x102C66, 0x6F5F40, 0x000000][vrsta]
            // Kaput sa podignutom kragnom.
            obl([(-20, 50), (-17, 37), (-7, 32), (7, 32), (17, 37), (20, 50)], kaput)
            kv(-8.5, 14, 17, 19, 8, vrsta == 3 ? 0xE8C9A6 : 0xF3C9A0)
            obl([(-12, 27), (-3, 38), (-1, 50), (-13, 50)], sesir); obl([(12, 27), (3, 38), (1, 50), (13, 50)], sesir)
            if vrsta == 2 { // prolaznik: gologlav, sa brkovima
                kv(-9.5, 9, 19, 8, 5, 0x5B3A22); kv(-5, 25.5, 10, 2.4, 1.2, 0x5B3A22); kv(-5.5, 20, 2.6, 2.6, 1.3, 0x20252E); kv(3, 20, 2.6, 2.6, 1.3, 0x20252E)
            } else {
                kv(-17, 13, 34, 4, 2, sesir); kv(-10, 3, 20, 12, 4, sesir); kv(-10, 10.5, 20, 2.8, 0, vrsta == 3 ? 0xF4B90A : 0xFFF3D6)
                if vrsta == 3 { kv(-9, 18, 18, 6.5, 3, 0x000000); kv(-6, 20, 4, 2.4, 1.2, 0xFFFFFF); kv(2, 20, 4, 2.4, 1.2, 0xFFFFFF); kv(-3, 28, 7, 1.6, 0.8, 0x7E1F1F) }
                else { kv(-7.5, 18.5, 6.5, 5, 2, 0x20252E); kv(1, 18.5, 6.5, 5, 2, 0x20252E); kv(-2, 20, 4, 1.4, 0, 0x20252E) }
            }
        }
        .accessibilityHidden(true)
    }
}

/// Zid u tajnoj sobi: plutana tabla, konac između slika i lampa odozgo.
private struct TajnaSoba: View {
    let tim: Int
    var body: some View {
        Canvas { g, v in
            let w = v.width, h = v.height
            g.fill(Path(CGRect(origin: .zero, size: v)), with: .color(Color(hex: tim == 0 ? 0x5A1D18 : 0x16294F)))
            for i in 0..<Int(w / 46) + 1 { g.fill(Path(CGRect(x: Double(i) * 46, y: 0, width: 23, height: h)), with: .color(.black.opacity(0.09))) }
            var snop = Path(); snop.addLines([CGPoint(x: w / 2 - 40, y: 0), CGPoint(x: w / 2 + 40, y: 0), CGPoint(x: w * 1.15, y: h * 0.75), CGPoint(x: -w * 0.15, y: h * 0.75)]); snop.closeSubpath()
            g.fill(snop, with: .linearGradient(Gradient(colors: [Color(hex: 0xFFE9A8).opacity(0.3), Color(hex: 0xFFE9A8).opacity(0)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: h * 0.75)))
        }
        .animation(.easeInOut(duration: 0.6), value: tim).ignoresSafeArea().accessibilityHidden(true)
    }
}

struct AgentView: View {
    let soba: SobaDrustva<Agent>
    @State private var rec = ""
    @State private var broj = 2
    @FocusState private var kuca: Bool
    private var j: Agent.Javno { soba.javno! }
    private var ja: Int { soba.mojeMesto }
    private var mojTim: Int { j.timovi[0].contains(ja) ? 0 : 1 }
    private var kapiten: Bool { j.kapiteni.contains(ja) }
    private var pogadjam: Bool { j.korak == .pogadjanje && j.naPotezu == mojTim && !kapiten }
    private static let ime = ["Crveni", "Plavi"]

    var body: some View {
        VStack(spacing: 10) {
            ZStack { rezultat; if let r = j.rok { Odbrojavanje(rok: r) } }.frame(height: 44).padding(.trailing, 14).padding(.leading, 62)
            timovi
            tabla
            Spacer(minLength: 0)
            dno.layoutPriority(1)
        }
        .foregroundStyle(.white).frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(TajnaSoba(tim: j.pobednik ?? j.naPotezu)).environment(\.colorScheme, .dark)
        .onChange(of: j.poslednja) { _, i in
            guard let i, let b = j.otkriveno[i] else { return }
            Zvuk.pusti(b == Agent.dvostruki ? .izdaja : b == j.nagovestaj?.tim ? .tacno : .netacno, jacina: 0.4)
        }
        .onChange(of: j.faza) { _, _ in rec = ""; kuca = false; if j.naPotezu == mojTim, j.korak != .kraj { Zvuk.pusti(.tvojPotez, jacina: 0.3) } }
        .sensoryFeedback(.impact(weight: .heavy), trigger: j.otkriveno.count)
    }

    private var rezultat: some View {
        HStack { broj(0); Spacer(); broj(1) }
    }
    private func broj(_ t: Int) -> some View {
        Text("\(j.ostalo[t])").font(.naslov(28)).monospacedDigit().contentTransition(.numericText()).frame(minWidth: 46, minHeight: 42).background(LikAgenta.boja(t), in: RoundedRectangle(cornerRadius: 11))
            .overlay { if j.naPotezu == t, j.korak != .kraj { RoundedRectangle(cornerRadius: 11).strokeBorder(Color.zuta, lineWidth: 3) } }
            .accessibilityLabel("\(Self.ime[t]) traže još \(j.ostalo[t])")
    }

    /// Lica oba tima; kapiten je prvi i ima šešir u boji tima.
    private var timovi: some View {
        HStack(spacing: 0) {
            ForEach(0..<2, id: \.self) { t in
                HStack(spacing: -7) {
                    ForEach(j.timovi[t], id: \.self) { m in
                        AvatarSlika(avatar: soba.avatar(m), velicina: j.kapiteni.contains(m) ? 42 : 34).overlay(Circle().strokeBorder(j.kapiteni.contains(m) ? Color.zuta : LikAgenta.boja(t), lineWidth: 3))
                            .accessibilityLabel("\(soba.ime(m))\(j.kapiteni.contains(m) ? ", kapiten" : ""), \(Self.ime[t])")
                    }
                }
                .frame(maxWidth: .infinity, alignment: t == 0 ? .leading : .trailing)
            }
        }
        .frame(height: 44).padding(.horizontal, 14)
    }

    private var tabla: some View {
        // Kartice se skupe kad kapiten otvori tastaturu.
        VStack(spacing: 6) { ForEach(0..<5, id: \.self) { r in HStack(spacing: 6) { ForEach(0..<5, id: \.self) { k in karta(r * 5 + k) } } } }
        .padding(10).background(Color(hex: 0xC08A52), in: RoundedRectangle(cornerRadius: 14)).overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color(hex: 0x7A4A23), lineWidth: 5)).padding(.horizontal, 6)
    }

    private func karta(_ i: Int) -> some View {
        let otkriven = j.otkriveno[i] ?? j.svi?[i], tajna = soba.tajno?.boje[i], predlozena = j.predlog == i
        return Button {
            guard pogadjam, otkriven == nil else { return }
            soba.posalji(PotezDrustva(broj: i), faza: j.faza)
        } label: {
            ZStack {
                if let o = otkriven {
                    RoundedRectangle(cornerRadius: 7).fill(LikAgenta.boja(o))
                    LikAgenta(vrsta: o).padding(.top, 6)
                    if j.svi != nil { VStack { Spacer(); Text(j.reci[i]).font(.tekst(12, .bold)).lineLimit(1).minimumScaleFactor(0.6).foregroundStyle(.white).padding(.horizontal, 3).frame(maxWidth: .infinity, minHeight: 18).background(.black.opacity(0.65)) } }
                } else {
                    RoundedRectangle(cornerRadius: 7).fill(tajna.map { LikAgenta.boja($0) } ?? Color(hex: 0xFFF8E7))
                    Text(j.reci[i]).font(.system(size: 15, weight: .heavy)).tracking(-0.4).lineLimit(1).minimumScaleFactor(0.55).foregroundStyle(tajna.map { $0 == Agent.prolaznik ? Color.tinta : .white } ?? Color.tinta).padding(.horizontal, 3)
                    // Čioda; kod kapitena oblik govori isto što i boja.
                    VStack { if let tajna { Image(systemName: ["triangle.fill", "circle.fill", "minus", "xmark"][tajna]).font(.system(size: 10, weight: .black)).foregroundStyle(tajna == Agent.prolaznik ? Color.tinta.opacity(0.6) : .white) } else { Circle().fill(Color(hex: 0xD8432B)).frame(width: 8, height: 8) }; Spacer() }.padding(.top, 5)
                }
                if predlozena { RoundedRectangle(cornerRadius: 7).strokeBorder(Color.zuta, lineWidth: 4) }
            }
            .frame(maxWidth: .infinity, minHeight: 30, maxHeight: 92).clipShape(RoundedRectangle(cornerRadius: 7))
            .overlay(alignment: .topTrailing) { if predlozena, let m = j.predlozio { AvatarSlika(avatar: soba.avatar(m), velicina: 28).offset(x: 5, y: -8) } }
            .scaleEffect(predlozena ? 1.08 : 1).rotation3DEffect(.degrees(j.otkriveno[i] != nil ? 360 : 0), axis: (0, 1, 0)).animation(.spring(duration: 0.55), value: j.otkriveno[i]).animation(.spring(duration: 0.25, bounce: 0.4), value: predlozena)
        }
        .buttonStyle(BezPrigusenja()).zIndex(predlozena ? 1 : 0)
        .accessibilityLabel("\(j.reci[i])\((otkriven ?? tajna).map { ", " + ["crveni", "plavi", "prolaznik", "dvostruki agent"][$0] } ?? "")\(predlozena ? ", predloženo" : "")")
    }

    @ViewBuilder private var dno: some View {
        VStack(spacing: 12) {
            if let p = j.pobednik {
                Text(p == mojTim ? "Vaša mreža je sigurna!" : j.poslednja.flatMap { j.otkriveno[$0] } == Agent.dvostruki ? "Dvostruki agent!" : "\(Self.ime[p]) su brži").font(.naslov(36)).tracking(-1.4).lineLimit(1).minimumScaleFactor(0.6)
                if j.poslednja.flatMap({ j.otkriveno[$0] }) == Agent.dvostruki { Text("\(Self.ime[1 - p]) su naleteli na njega, pobeđuju \(Self.ime[p].lowercased()).").font(.tekst(16, .semibold)) }
                if soba.domacin { Button("Igramo ponovo") { soba.zapocni() }.buttonStyle(.zuto) }
            } else if j.korak == .nagovestaj {
                if kapiten, j.naPotezu == mojTim { unos }
                else { poruka("\(soba.ime(j.kapiteni[j.naPotezu])) smišlja", j.naPotezu == mojTim ? "Tvoj kapiten bira reč." : kapiten ? "Razmisli šta ćeš ti." : "Druga strana je na redu.") }
            } else if let n = j.nagovestaj {
                HStack(spacing: 12) {
                    Text(n.rec).font(.naslov(38)).tracking(-1.4).lineLimit(1).minimumScaleFactor(0.5)
                    Text("\(n.broj)").font(.naslov(32)).foregroundStyle(Color.tinta).frame(width: 52, height: 52).background(Color.zuta, in: RoundedRectangle(cornerRadius: 13))
                }
                .accessibilityElement(children: .combine)
                if pogadjam {
                    HStack(spacing: 12) {
                        Text(j.predlog == nil ? "Dodirni reč. Još \(j.preostalo)." : "Dodirni je opet da je otkriješ.").font(.tekst(16, .semibold)).frame(maxWidth: .infinity, alignment: .leading)
                        Button("Dosta") { soba.posalji(PotezDrustva(meta: -1), faza: j.faza) }.font(.tekst(17, .bold)).foregroundStyle(Color.tinta).padding(.horizontal, 20).frame(height: 50).background(.white, in: RoundedRectangle(cornerRadius: 14))
                    }
                } else { Text(kapiten && j.naPotezu == mojTim ? "Ćuti i ne odaj se licem." : "\(Self.ime[j.naPotezu]) traže svoje.").font(.tekst(16, .semibold)).frame(height: 50) }
            }
        }
        .frame(maxWidth: .infinity).padding(.horizontal, 18).padding(.bottom, 12)
    }
    private func poruka(_ a: String, _ b: String) -> some View {
        VStack(spacing: 4) { Text(a).font(.naslov(28)).tracking(-0.9).lineLimit(1).minimumScaleFactor(0.6); Text(b).font(.tekst(16, .semibold)) }.frame(minHeight: 112)
    }

    private var unos: some View {
        let vazi = Agent.ispravan(rec, tabla: j.reci.indices.filter { j.otkriveno[$0] == nil }.map { j.reci[$0] })
        return VStack(spacing: 10) {
            HStack(spacing: 10) {
                TextField("Jedna reč", text: $rec).focused($kuca).font(.tekst(21, .bold)).foregroundStyle(Color.tinta).tint(Color.tinta).autocorrectionDisabled().submitLabel(.done).environment(\.colorScheme, .light)
                    .padding(.horizontal, 14).frame(height: 54).background(.white, in: RoundedRectangle(cornerRadius: 14))
                HStack(spacing: 0) {
                    Button { broj = max(1, broj - 1) } label: { Image(systemName: "minus").frame(width: 44, height: 54) }.accessibilityLabel("Manje reči")
                    Text("\(broj)").font(.naslov(26)).frame(width: 26).accessibilityLabel("Broj reči \(broj)")
                    Button { broj = min(9, broj + 1) } label: { Image(systemName: "plus").frame(width: 44, height: 54) }.accessibilityLabel("Više reči")
                }
                .font(.system(size: 17, weight: .black)).background(.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 14))
            }
            Text(rec.isEmpty || vazi ? "Koliko reči pokriva tvoj nagoveštaj?" : "Jedna reč, i to ona koja nije na tabli.").font(.tekst(15, .semibold))
            Button("Pošalji") { soba.posalji(PotezDrustva(broj: broj, tekst: rec), faza: j.faza) }.buttonStyle(.zuto).disabled(!vazi)
        }
    }
}
