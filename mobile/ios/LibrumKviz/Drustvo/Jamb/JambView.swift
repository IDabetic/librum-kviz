import SwiftUI

/// Listić preko celog ekrana, dole poslužavnik sa kockama. Dodir na polje bira upis, dugme ga potvrđuje.
struct JambView: View {
    let soba: SobaDrustva<Jamb>
    @State private var kocke = [1, 2, 3, 4, 5]
    @State private var cuvam: Set<Int> = []
    @State private var bacanje = 0
    @State private var najavljeno: Jamb.Polje?
    @State private var izbor: Izbor?
    @State private var okret = 0.0
    @State private var gledam: Int?
    /// Upis koji još nije stigao od domaćina, da se polje popuni odmah.
    @State private var ceka: (Izbor, Int)?
    private struct Izbor: Equatable { let k: Jamb.Kolona; let p: Jamb.Polje }

    private var j: Jamb.Javno { soba.javno! }
    private var mesto: Int { gledam ?? soba.mojeMesto }
    private var listic: Jamb.Listic {
        var l = j.listici[mesto] ?? .init()
        if mesto == soba.mojeMesto, let c = ceka { l.k[c.0.k.rawValue][c.0.p.rawValue] = c.1 }
        return l
    }
    private static let boje: [Color] = [Color(hex: 0xE2573A), .zuta, Color(hex: 0x1B7A5A), .ljubicasta]
    private static let nazivi = ["1", "2", "3", "4", "5", "6", "max", "min", "kenta", "triling", "ful", "poker", "jamb"]

    var body: some View {
        GeometryReader { g in
            let polozeno = g.size.width > g.size.height
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    igraci
                    if let r = j.rok { Odbrojavanje(rok: r).foregroundStyle(Color.crvena) }
                    if UIDevice.current.userInterfaceIdiom == .phone { KrugDugme(ikonica: polozeno ? "rectangle.portrait.rotate" : "rectangle.landscape.rotate", opis: polozeno ? "Uspravi listić" : "Položi listić") { Okretanje.okreni(polozeno: !polozeno) } }
                }
                if polozeno { tabelaPolozena } else { tabela }
                if gledam == nil { posluzavnik(polozeno) } else {
                    Button("Nazad na moj listić") { gledam = nil }.buttonStyle(.primarno).padding(polozeno ? 8 : 18)
                }
            }
        }
        .background(Papir())
        .onAppear { Okretanje.dozvoli(true) }.onDisappear { Okretanje.dozvoli(false) }
        .onChange(of: j.gotovo) { _, g in Okretanje.dozvoli(!g) }
        .onChange(of: j.listici[soba.mojeMesto]) { _, _ in ceka = nil }
        .overlay { if j.gotovo { kraj } }
    }

    private var igraci: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 14) {
                ForEach(soba.svaMesta.sorted { ($0 == soba.mojeMesto ? 1 : 0, j.listici[$0]?.ukupno ?? 0) > ($1 == soba.mojeMesto ? 1 : 0, j.listici[$1]?.ukupno ?? 0) }, id: \.self) { m in
                    Button { gledam = m == soba.mojeMesto ? nil : m } label: {
                        HStack(spacing: 8) {
                            AvatarSlika(avatar: soba.avatar(m), velicina: 36).padding(3).background(m == mesto ? Color.mastilo : .clear, in: Circle())
                            VStack(alignment: .leading, spacing: 0) {
                                Text(soba.ime(m)).font(.tekst(13)).lineLimit(1)
                                Text("\(j.listici[m]?.ukupno ?? 0)").font(.naslov(19)).monospacedDigit()
                            }
                        }
                        .foregroundStyle(Color.mastilo)
                    }
                    .buttonStyle(BezPrigusenja()).accessibilityLabel("\(soba.ime(m)), \(j.listici[m]?.ukupno ?? 0) \(Jezik.poena(j.listici[m]?.ukupno ?? 0)), pogledaj listić")
                }
            }
            .padding(.trailing, 26)
        }
        // Red koji se nastavlja bledi uz ivicu, umesto da poslednji lik bude presečen.
        .mask { HStack(spacing: 0) { Color.black; LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing).frame(width: 26) } }
        .padding(.leading, 60).frame(height: 54)
    }

    private func zaglavlje(_ k: Jamb.Kolona) -> some View {
        Group {
            if k == .najava { Text("N").font(.naslov(18)) } else { Image(systemName: ["arrow.down", "arrow.up.arrow.down", "arrow.up"][k.rawValue]).font(.system(size: 15, weight: .black)) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity).foregroundStyle(Self.boje[k.rawValue].slova).background(Self.boje[k.rawValue])
        .accessibilityLabel(["Na dole", "Slobodna", "Na gore", "Najava"][k.rawValue])
    }
    @ViewBuilder private func oznaka(_ p: Jamb.Polje, _ velicina: CGFloat) -> some View {
        if p.rawValue < 6 { Kockica(broj: p.rawValue + 1, velicina: 24, boja: .mastilo, tacke: .naMastilu) } else { Text(Self.nazivi[p.rawValue]).font(.tekst(velicina, .bold)).lineLimit(1).minimumScaleFactor(0.7) }
    }
    private func zbir(_ i: Int) -> Int { listic.gornji(i) + listic.srednji(i) + listic.donji(i) }

    /// Položen telefon: polja idu s leva na desno, a kolone su redovi.
    private var tabelaPolozena: some View {
        VStack(spacing: 2) {
            HStack(spacing: 2) {
                Color.clear.frame(width: 44)
                ForEach(Jamb.Polje.allCases, id: \.self) { oznaka($0, 13).frame(maxWidth: .infinity, maxHeight: .infinity) }
                Text("\(listic.ukupno)").font(.naslov(18)).monospacedDigit().frame(width: 48).accessibilityLabel("Ukupno \(listic.ukupno)")
            }
            .frame(height: 30)
            ForEach(Jamb.Kolona.allCases, id: \.self) { k in
                HStack(spacing: 2) {
                    zaglavlje(k).frame(width: 44)
                    ForEach(Jamb.Polje.allCases, id: \.self) { p in celija(Izbor(k: k, p: p)) }
                    Text("\(zbir(k.rawValue))").font(.naslov(17)).monospacedDigit().frame(width: 48)
                }
            }
        }
        .padding(.horizontal, 6).padding(.bottom, 8)
    }

    private var tabela: some View {
        VStack(spacing: 2) {
            HStack(spacing: 2) {
                Color.clear.frame(width: 64)
                ForEach(Jamb.Kolona.allCases, id: \.self) { k in
                    zaglavlje(k)
                }
            }
            ForEach(Jamb.Polje.allCases, id: \.self) { p in
                HStack(spacing: 2) {
                    oznaka(p, 15).frame(width: 64).frame(maxHeight: .infinity)
                    ForEach(Jamb.Kolona.allCases, id: \.self) { k in celija(Izbor(k: k, p: p)) }
                }
            }
            HStack(spacing: 2) {
                Text("\(listic.ukupno)").font(.naslov(21)).monospacedDigit().frame(width: 64)
                ForEach(0..<4, id: \.self) { i in
                    Text("\(zbir(i))").font(.naslov(17)).monospacedDigit().frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .accessibilityElement(children: .ignore).accessibilityLabel("Ukupno \(listic.ukupno)")
        }
        .padding(.horizontal, 6)
    }

    private func moze(_ i: Izbor) -> Bool {
        guard gledam == nil, ceka == nil, bacanje > 0, listic.sme(i.k, i.p) else { return false }
        if let n = najavljeno { return i.k == .najava && i.p == n }
        return i.k != .najava || bacanje == 1
    }

    private func celija(_ i: Izbor) -> some View {
        let v = listic.k[i.k.rawValue][i.p.rawValue], ok = moze(i), on = izbor == i, najava = najavljeno == i.p && i.k == .najava
        return Button { izbor = on ? nil : i } label: {
            Group {
                if let v { Text("\(v)").font(.naslov(18)) }
                else if ok { Text("\(Jamb.poeni(i.p, kocke, bacanje: bacanje))").font(.tekst(16, on ? .bold : .regular)).foregroundStyle(on ? Self.boje[i.k.rawValue].slova : Color.sivaTekst) }
                else { Color.clear }
            }
            .monospacedDigit().frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(on || najava ? Self.boje[i.k.rawValue] : ok ? Self.boje[i.k.rawValue].opacity(0.2) : Color.kartica)
            .contentShape(Rectangle())
        }
        .buttonStyle(BezPrigusenja()).disabled(!ok)
        .accessibilityLabel("\(Self.nazivi[i.p.rawValue]), kolona \(["na dole", "slobodna", "na gore", "najava"][i.k.rawValue]), \(v.map(String.init) ?? (ok ? "upis nosi \(Jamb.poeni(i.p, kocke, bacanje: bacanje))" : "prazno"))")
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    // MARK: Kocke

    /// Ostala je samo najava: posle prvog bacanja mora nešto da se najavi.
    private var moraNajava: Bool { najavljeno == nil && bacanje == 1 && !Jamb.Kolona.allCases.dropLast().contains { k in Jamb.Polje.allCases.contains { listic.sme(k, $0) } } }
    private var mozeBacanje: Bool { bacanje < 3 && ceka == nil && !moraNajava && listic.popunjeno < 52 && (bacanje == 0 || cuvam.count < 5) }

    private func posluzavnik(_ polozeno: Bool) -> some View {
        let raspored = polozeno ? AnyLayout(HStackLayout(spacing: 22)) : AnyLayout(VStackLayout(spacing: 14))
        return raspored {
            HStack(spacing: 10) {
                ForEach(0..<5, id: \.self) { i in
                    let c = cuvam.contains(i)
                    Button { if c { cuvam.remove(i) } else { cuvam.insert(i) } } label: {
                        Kockica(broj: kocke[i], velicina: polozeno ? 50 : 58, boja: c ? .zuta : .white).rotationEffect(.degrees(c ? 0 : okret)).offset(y: c ? 6 : 0).opacity(bacanje == 0 ? 0.35 : 1)
                    }
                    .buttonStyle(BezPrigusenja()).disabled(bacanje == 0 || bacanje == 3).accessibilityLabel("Kocka \(kocke[i])\(c ? ", čuvaš je" : "")")
                }
            }
            HStack(spacing: 10) {
                if let i = izbor, i.k == .najava, najavljeno == nil, bacanje == 1 {
                    Button("Najavi") { najavljeno = i.p; izbor = nil }.buttonStyle(.sekundarno)
                }
                if let i = izbor { Button("Upiši \(Jamb.poeni(i.p, kocke, bacanje: bacanje))") { upisi(i) }.buttonStyle(.zuto) }
                else {
                    Button(listic.popunjeno == 52 ? "Čekaš ostale" : bacanje == 0 ? "Baci" : moraNajava ? "Najavi polje" : mozeBacanje ? "Baci još \(3 - bacanje)" : "Izaberi polje") { baci() }.buttonStyle(.zuto).disabled(!mozeBacanje)
                }
            }
        }
        .padding(polozeno ? 10 : 18).frame(maxWidth: .infinity).background(Color(hex: 0x16503C).ignoresSafeArea())
        .sensoryFeedback(.impact, trigger: bacanje)
    }

    private func baci() {
        izbor = nil; bacanje += 1
        withAnimation(.easeOut(duration: 0.5)) { okret += 360 }
        Zvuk.pusti(.kartaOdigrana, jacina: 0.3)
        for i in 0..<5 where !cuvam.contains(i) { kocke[i] = .random(in: 1...6) }
    }

    private func upisi(_ i: Izbor) {
        ceka = (i, Jamb.poeni(i.p, kocke, bacanje: bacanje))
        soba.posalji(PotezDrustva(niz: [i.k.rawValue, i.p.rawValue, bacanje] + kocke), faza: j.faza)
        Zvuk.pusti(ceka!.1 > 0 ? .tacno : .netacno, jacina: 0.3)
        izbor = nil; najavljeno = nil; cuvam = []; bacanje = 0
    }

    private var kraj: some View {
        let red = soba.svaMesta.sorted { (j.listici[$0]?.ukupno ?? 0) > (j.listici[$1]?.ukupno ?? 0) }
        return VStack(alignment: .leading, spacing: 16) {
            Spacer()
            if let prvi = red.first {
                AvatarSlika(avatar: soba.avatar(prvi), velicina: 140)
                Text(red.count == 1 ? "\(j.listici[prvi]?.ukupno ?? 0) \(Jezik.poena(j.listici[prvi]?.ukupno ?? 0))" : prvi == soba.mojeMesto ? "Pobeda!" : "\(soba.ime(prvi)) pobeđuje").font(.naslov(50)).tracking(-2).fixedSize(horizontal: false, vertical: true)
            }
            ForEach(red, id: \.self) { m in
                HStack(spacing: 12) { AvatarSlika(avatar: soba.avatar(m), velicina: 42); Text(soba.ime(m)).font(.tekst(18, .bold)); Spacer(); Text("\(j.listici[m]?.ukupno ?? 0)").font(.naslov(24)).monospacedDigit() }
            }
            Spacer()
            if soba.domacin { Button("Igramo ponovo") { soba.zapocni() }.buttonStyle(.primarno) }
        }
        .foregroundStyle(Color.tinta).padding(22).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading).background(Color.zuta.ignoresSafeArea())
        .onAppear { Zvuk.pusti(.pobeda, jacina: 0.5) }
    }
}
