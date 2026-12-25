import SwiftUI

struct KaravanView: View {
    let soba: SobaDrustva<Karavan>
    @State private var izbor: [Int] = []
    @State private var prijava: Karavan.Roba?
    @State private var mito = 0
    @State private var stigla = false
    @Environment(\.accessibilityReduceMotion) private var bezPokreta
    private var j: Karavan.Javno { soba.javno! }
    private var ja: Int { soba.mojeMesto }
    private var carinik: Bool { j.carinik == ja }
    private var novac: Int { j.novac[ja] ?? 0 }

    var body: some View {
        VStack(spacing: 0) {
            HStack { Spacer(); if let r = j.rok, j.korak != .ishod { Odbrojavanje(rok: r) }; Spacer() }.frame(height: 44).overlay(alignment: .trailing) { novcici(novac).padding(.trailing, 16) }
            if j.korak == .kraj { kraj } else {
                igraci
                Spacer(minLength: 0)
                govor
                scena
                dno
            }
        }
        .foregroundStyle(Color.tinta).frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(hex: 0xF7A65E).ignoresSafeArea())
        .environment(\.colorScheme, .light)
        .onChange(of: j.faza) { _, _ in
            if j.korak == .pakovanje { izbor = []; prijava = nil; mito = 0 }
            if j.korak == .pregled { stigla = false; withAnimation(bezPokreta ? nil : .spring(duration: 0.9, bounce: 0.15)) { stigla = true }; if carinik { Zvuk.pusti(.tvojPotez, jacina: 0.3) } }
            if let i = j.ishod { Zvuk.pusti(!i.otvoreno ? .kartaOdigrana : i.posteno ? .tacno : .uzbuna, jacina: 0.4); if !i.otvoreno { withAnimation(bezPokreta ? nil : .easeIn(duration: 1.6).delay(0.9)) { stigla = false } } }
            if j.korak == .kraj { Zvuk.pusti(.pobeda, jacina: 0.5) }
        }
        .onAppear { stigla = j.korak == .pregled || j.korak == .ishod }
        .sensoryFeedback(.impact(weight: .medium), trigger: j.faza)
    }

    private func novcici(_ n: Int) -> some View {
        HStack(spacing: 5) { Novcic(); Text("\(n)").font(.naslov(26)).monospacedDigit().contentTransition(.numericText()) }.accessibilityElement(children: .ignore).accessibilityLabel("\(n) dukata")
    }

    private var igraci: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(soba.svaMesta, id: \.self) { m in
                VStack(spacing: 3) {
                    AvatarSlika(avatar: soba.avatar(m), velicina: 46)
                        .overlay { Circle().strokeBorder(j.naKapiji == m ? Color.tinta : m == j.carinik ? Color(hex: 0xC8412A) : .clear, lineWidth: 4) }
                        .overlay(alignment: .top) { if m == j.carinik { Kapa().frame(width: 36, height: 20).offset(y: -12) } }
                        .overlay(alignment: .bottomTrailing) { if j.korak == .pakovanje, j.spremni.contains(m), m != j.carinik { Image(systemName: "checkmark").font(.system(size: 11, weight: .black)).foregroundStyle(.white).frame(width: 20, height: 20).background(Color.tinta, in: Circle()) } }
                    Text(m == ja ? "Ti" : soba.ime(m)).font(.tekst(13, .bold)).lineLimit(1)
                    Text("\(j.novac[m] ?? 0)").font(.tekst(13, .semibold)).monospacedDigit()
                }
                .frame(maxWidth: .infinity).accessibilityElement(children: .ignore).accessibilityLabel("\(soba.ime(m))\(m == j.carinik ? ", carinik" : ""), \(j.novac[m] ?? 0) dukata")
            }
        }
        .padding(.top, 16).padding(.horizontal, 10)
    }

    /// Najvažnija rečenica kruga, iznad puta.
    @ViewBuilder private var govor: some View {
        VStack(spacing: 6) {
            if let i = j.ishod {
                Text(!i.otvoreno ? "Prošlo je." : i.posteno ? "Sve je čisto!" : "Šverc!").font(.naslov(46)).tracking(-1.9)
                if let t = i.tovar {
                    HStack(spacing: 8) { ForEach(Array(t.enumerated()), id: \.offset) { _, q in roba(q, 58).overlay { if q != j.prijava?.roba { Image(systemName: "xmark").font(.system(size: 40, weight: .black)).foregroundStyle(Color(hex: 0xA3200F)) } } } }.transition(.scale)
                }
                Text(!i.otvoreno ? (i.novac > 0 ? "Carinik uzima \(i.novac), a šta je bilo unutra zna samo trgovac." : "Šta je bilo unutra zna samo trgovac.") : i.posteno ? "Carinik se izvinjava i plaća \(i.novac)." : "Roba je oduzeta, a kazna je \(i.novac).").font(.tekst(17, .bold)).multilineTextAlignment(.center)
            } else if j.korak == .pregled, let t = j.naKapiji, let p = j.prijava {
                Text(t == ja ? "Ti prijavljuješ" : "\(soba.ime(t)) prijavljuje").font(.tekst(18, .bold))
                HStack(spacing: 10) { Text("\(p.komada) ×").font(.naslov(50)).tracking(-2); roba(p.roba, 66); Text(p.roba.naziv.lowercased()).font(.naslov(50)).tracking(-2) }.accessibilityElement(children: .ignore).accessibilityLabel("\(p.roba.naziv): \(p.komada)")
                HStack(spacing: 6) { Text(p.mito > 0 ? "i nudi" : "i ne nudi ništa").font(.tekst(18, .bold)); if p.mito > 0 { novcici(p.mito) } }.frame(height: 32)
            } else if j.korak == .pakovanje, carinik || j.spremni.contains(ja) {
                Text(carinik ? "Ti si carinik" : "Sanduk je zatvoren").font(.naslov(42)).tracking(-1.7)
                Text(carinik ? "Gledaj ih dok pakuju." : "Čekaju se ostali.").font(.tekst(18, .bold))
            }
        }
        .padding(.horizontal, 16).animation(.spring(duration: 0.4, bounce: 0.35), value: j.faza)
    }

    private var scena: some View {
        KaravanPut().frame(height: pakujem ? 150 : 290)
            .overlay(alignment: .bottomLeading) {
                if j.korak != .pakovanje, let t = j.naKapiji {
                    GeometryReader { g in
                        KaravanKola(otvoreno: j.ishod?.otvoreno == true).frame(width: 190)
                            .overlay(alignment: .topLeading) { AvatarSlika(avatar: soba.avatar(t), velicina: 52).overlay(Circle().strokeBorder(.white, lineWidth: 3)).offset(x: 4, y: -26) }
                            .offset(x: stigla ? g.size.width - 306 : j.ishod == nil ? -200 : g.size.width, y: g.size.height * 0.8 - 104)
                    }
                    .clipped()
                }
            }
            .overlay(alignment: .bottomTrailing) { if !pakujem { AvatarSlika(avatar: soba.avatar(j.carinik), velicina: 46).overlay(Circle().strokeBorder(Color(hex: 0xC8412A), lineWidth: 3)).overlay(alignment: .top) { Kapa().frame(width: 36, height: 20).offset(y: -12) }.padding(.trailing, 35).padding(.bottom, 40) } }
    }
    private var pakujem: Bool { j.korak == .pakovanje && !carinik && !j.spremni.contains(ja) }

    @ViewBuilder private var dno: some View {
        VStack(spacing: 12) {
            if pakujem { pakovanje }
            else if j.korak == .pregled, carinik {
                HStack(spacing: 12) {
                    Button("Otvori") { soba.posalji(PotezDrustva(broj: 0), faza: j.faza) }.buttonStyle(.primarno)
                    Button("Pusti") { soba.posalji(PotezDrustva(broj: 1), faza: j.faza) }.buttonStyle(.zuto)
                }
            } else if j.korak == .pregled, j.naKapiji == ja, let p = j.prijava {
                HStack(spacing: 8) { Text("U sanduku:").font(.tekst(17, .bold)); ForEach(Array((soba.tajno?.tovar ?? []).enumerated()), id: \.offset) { _, q in roba(q, 40) } }
                Button("Ponudi još 2") { soba.posalji(PotezDrustva(meta: p.mito + 2), faza: j.faza) }.buttonStyle(.zuto).disabled(p.mito + 2 > novac)
            } else { Text("Krug \(j.krug + 1) od \(j.krugova)").font(.tekst(17, .bold)) }
        }
        .frame(maxWidth: .infinity).padding(.horizontal, 16).padding(.vertical, 12).frame(minHeight: 92).background(Color(hex: 0xE0B376).ignoresSafeArea(edges: .bottom))
    }

    private func roba(_ q: Karavan.Roba, _ s: Double) -> some View { RobaCrtez(roba: q).padding(s * 0.1).frame(width: s, height: s).background(q.boja, in: RoundedRectangle(cornerRadius: s * 0.2)) }

    private var pakovanje: some View {
        let ruka = soba.tajno?.ruka ?? []
        return VStack(alignment: .leading, spacing: 10) {
            Text("Spakuj do 4 komada").font(.naslov(26)).tracking(-0.9)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                ForEach(ruka.indices, id: \.self) { i in
                    let q = ruka[i], on = izbor.contains(i)
                    Button { if on { izbor.removeAll { $0 == i } } else if izbor.count < Karavan.najviseTovar { izbor.append(i); if prijava == nil, !q.zabranjena { prijava = q } } } label: {
                        VStack(spacing: 2) {
                            RobaCrtez(roba: q).frame(height: 48)
                            HStack(spacing: 4) { Text(q.naziv).font(.tekst(15, .bold)); Text("\(q.vredi)").font(.tekst(15, .heavy)).foregroundStyle(q.zabranjena ? Color(hex: 0x8E1B0C) : Color.tinta) }
                        }
                        .padding(.vertical, 8).frame(maxWidth: .infinity).background(q.boja, in: RoundedRectangle(cornerRadius: 14))
                        .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(on ? Color.tinta : .clear, lineWidth: 4) }
                        .overlay(alignment: .topLeading) { if q.zabranjena { Image(systemName: "nosign").font(.system(size: 15, weight: .black)).foregroundStyle(Color(hex: 0x8E1B0C)).padding(9) } }
                        .overlay(alignment: .topTrailing) { if on { Image(systemName: "checkmark").font(.system(size: 12, weight: .black)).foregroundStyle(.white).frame(width: 24, height: 24).background(Color.tinta, in: Circle()).padding(6) } }
                        .offset(y: on ? -4 : 0)
                    }
                    .buttonStyle(BezPrigusenja()).accessibilityLabel("\(q.naziv), vredi \(q.vredi)\(q.zabranjena ? ", zabranjeno" : "")").accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            .animation(.spring(duration: 0.25, bounce: 0.4), value: izbor)
            HStack(spacing: 8) {
                Text("Kažeš\nda je").font(.tekst(15, .bold)).fixedSize()
                ForEach(Karavan.Roba.allCases.filter { !$0.zabranjena }, id: \.self) { q in
                    Button { prijava = q } label: { roba(q, 48).overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(prijava == q ? Color.tinta : .clear, lineWidth: 4) } }.buttonStyle(BezPrigusenja()).accessibilityLabel("Prijavi \(q.naziv.lowercased())").accessibilityAddTraits(prijava == q ? .isSelected : [])
                }
                Spacer(minLength: 0)
            }
            HStack(spacing: 4) {
                Text("Mito").font(.tekst(15, .bold)); Spacer()
                KrugDugme(ikonica: "minus", opis: "Manje mito") { mito = max(0, mito - 1) }; novcici(mito).frame(minWidth: 62); KrugDugme(ikonica: "plus", opis: "Veće mito") { mito = min(novac, mito + 1) }
            }
            Button("Zatvori sanduk") { if let prijava { soba.posalji(PotezDrustva(meta: mito, broj: prijava.rawValue, niz: izbor), faza: j.faza) } }.buttonStyle(.primarno).disabled(izbor.isEmpty || prijava == nil)
        }
    }

    private var kraj: some View {
        let red = soba.svaMesta.sorted { j.ukupno[$0] ?? 0 > j.ukupno[$1] ?? 0 }, prvi = red[0]
        return VStack(alignment: .leading, spacing: 14) {
            Spacer(minLength: 0)
            Text(prvi == ja ? "Najviše dukata!" : "\(soba.ime(prvi)) ima najviše dukata").font(.naslov(46)).tracking(-1.9).fixedSize(horizontal: false, vertical: true)
            ForEach(red, id: \.self) { m in
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 10) { AvatarSlika(avatar: soba.avatar(m), velicina: 40); Text(soba.ime(m)).font(.tekst(18, .bold)); Spacer(); Text("\(j.ukupno[m] ?? 0)").font(.naslov(30)).monospacedDigit() }
                    HStack(spacing: 7) {
                        ForEach(Karavan.Roba.allCases, id: \.self) { q in let n = (j.prodato[m] ?? []).filter { $0 == q }.count; if n > 0 { HStack(spacing: 1) { roba(q, 24); Text("\(n)").font(.tekst(14, .bold)).monospacedDigit() } } }
                        Spacer(minLength: 0); if let p = j.premije[m], p > 0 { Text("premija \(p)").font(.tekst(14, .bold)) }
                    }
                }
                .padding(12).background(.white.opacity(m == prvi ? 0.75 : 0.4), in: RoundedRectangle(cornerRadius: 16))
            }
            Spacer(minLength: 0)
            if soba.domacin { Button("Igramo ponovo") { soba.zapocni() }.buttonStyle(.primarno) }
        }
        .padding(18)
    }
}

private struct Novcic: View {
    var body: some View { Circle().fill(Color(hex: 0xB97F06)).overlay(Circle().fill(Color(hex: 0xFFD85C)).padding(2.5)).overlay(Circle().strokeBorder(Color(hex: 0xB97F06), lineWidth: 1.6).padding(6)).frame(width: 25, height: 25) }
}
/// Carinikova kapa.
private struct Kapa: View {
    var body: some View {
        Canvas { g, v in
            let c = v.width / 36; func kv(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double, _ f: UInt32) { g.fill(Path(roundedRect: CGRect(x: x * c, y: y * c, width: w * c, height: h * c), cornerRadius: r * c), with: .color(Color(hex: f))) }
            kv(2, 1, 32, 11, 5, 0xC8412A); kv(6, 9, 24, 6, 1, 0x7E1F13); kv(4, 14, 28, 4, 2, 0x20252E); kv(15.5, 5, 5, 6, 1.5, 0xF4B90A)
        }
        .accessibilityHidden(true)
    }
}
