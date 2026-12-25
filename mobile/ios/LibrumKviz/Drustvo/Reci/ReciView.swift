import SwiftUI

private struct Vreme: View { let rok: Date?; var body: some View { ZStack { if let rok { Odbrojavanje(rok: rok) } }.frame(maxWidth: .infinity).frame(height: 44) } }
/// Polje za kucanje na beloj podlozi, isto u svim igrama rečima.
private struct Unos: View {
    let opis: String
    @Binding var tekst: String
    var velicina = 20.0
    var red = 1...1
    let posalji: () -> Void
    var body: some View {
        TextField(opis, text: $tekst, axis: red.upperBound > 1 ? .vertical : .horizontal).lineLimit(red).font(.tekst(velicina, .bold)).foregroundStyle(Color.tinta).tint(Color.tinta).autocorrectionDisabled().submitLabel(.send).onSubmit(posalji)
            .padding(.horizontal, 14).padding(.vertical, 12).frame(minHeight: 54).background(.white, in: RoundedRectangle(cornerRadius: 14)).environment(\.colorScheme, .light)
    }
}

// MARK: Lažno značenje

struct LaznoZnacenjeView: View {
    let soba: SobaDrustva<LaznoZnacenje>
    @State private var tekst = ""
    @State private var glas: Int?
    private var j: LaznoZnacenje.Javno { soba.javno! }
    private var ja: Int { soba.mojeMesto }

    var body: some View {
        VStack(spacing: 12) {
            Vreme(rok: j.rok)
            if j.korak == .kraj { KrajReci(soba: soba, naslov: "Majstor laži!", poeni: j.poeni) } else {
                LicaReci(soba: soba, poeni: j.poeni, gotovi: j.spremni)
                knjiga
                if j.korak == .pisanje { pisanje } else { ponude }
                Spacer(minLength: 0)
            }
        }
        .foregroundStyle(.white).frame(maxWidth: .infinity, maxHeight: .infinity).background(StaraBiblioteka()).environment(\.colorScheme, .dark)
        .onChange(of: j.faza) { _, _ in
            tekst = ""; glas = nil; Zvuk.pusti(j.korak == .otkrice ? ((j.dobitak[ja] ?? 0) > 0 ? .tacno : .netacno) : .noviKrug, jacina: 0.35)
        }
    }

    /// Otvorena knjiga sa reči kruga.
    private var knjiga: some View {
        VStack(spacing: 0) {
            Text(j.rec).font(.system(size: 44, weight: .black, design: .serif)).lineLimit(1).minimumScaleFactor(0.5)
            if j.korak == .pisanje { Text("Šta li to znači?").font(.tekst(16, .semibold)) }
        }
        .foregroundStyle(Color.tinta).padding(.horizontal, 26).frame(maxWidth: .infinity).frame(height: j.korak == .pisanje ? 126 : 84)
        .background {
            Canvas { g, v in
                let c = Crtac(g: g), w = v.width, h = v.height
                c.kv(0, 6, w, h - 6, 10, 0x8E2F2A); c.kv(7, 2, w / 2 - 7, h - 9, 7, 0xFFF6E3); c.kv(w / 2, 2, w / 2 - 7, h - 9, 7, 0xF5E8CC); c.kv(w / 2 - 1, 2, 2, h - 9, 0, 0xD9C59B)
            }
        }
        .padding(.horizontal, 16)
    }

    @ViewBuilder private var pisanje: some View {
        VStack(spacing: 10) {
            if j.spremni.contains(ja) { Text("Lepa laž. Čekaju se ostali.").font(.tekst(18, .bold)).padding(.top, 20) } else {
                Unos(opis: "Smisli ubedljivo značenje", tekst: $tekst, velicina: 19, red: 2...3) { posalji() }
                    .onChange(of: tekst) { _, n in if n.contains("\n") { tekst = n.replacingOccurrences(of: "\n", with: ""); posalji() } else if n.count > LaznoZnacenje.najduze { tekst = String(n.prefix(LaznoZnacenje.najduze)) } }
                Button("Podmetni") { posalji() }.buttonStyle(.zuto).disabled(tekst.trimmingCharacters(in: .whitespaces).count < 3)
            }
        }
        .padding(.horizontal, 16)
    }
    private func posalji() { guard tekst.trimmingCharacters(in: .whitespaces).count > 2 else { return }; soba.posalji(PotezDrustva(tekst: tekst), faza: j.faza) }

    private var ponude: some View {
        let otk = j.korak == .otkrice, glasao = j.spremni.contains(ja) || glas != nil
        return ScrollView {
            VStack(spacing: 9) {
                ForEach(j.opcije.indices, id: \.self) { i in
                    let o = otk ? j.otkrivene[i] : nil, moja = soba.tajno?.mojaOpcija == i, prava = o?.prava == true
                    Button { glas = i; soba.posalji(PotezDrustva(broj: i), faza: j.faza) } label: {
                        HStack(spacing: 8) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(j.opcije[i]).font(.system(size: 18, weight: .semibold, design: .serif)).fixedSize(horizontal: false, vertical: true)
                                if prava { Text("Ovo je pravo značenje").font(.tekst(14, .heavy)) } else if let a = o?.autori { Text(a.isEmpty ? "Podmetnula igra" : a.map { $0 == ja ? "Ti" : soba.ime($0) }.joined(separator: " i ") + (a.count > 1 ? " lažu" : a[0] == ja ? " lažeš" : " laže")).font(.tekst(14, .heavy)) } else if moja { Text("Tvoja laž").font(.tekst(14, .heavy)) }
                            }
                            Spacer(minLength: 0)
                            if otk { HStack(spacing: -10) { ForEach(j.glasovi.filter { $0.value == i }.keys.sorted(), id: \.self) { AvatarSlika(avatar: soba.avatar($0), velicina: 32).overlay(Circle().strokeBorder(.white, lineWidth: 2)) } } }
                        }
                        .foregroundStyle(Color.tinta).padding(14).frame(maxWidth: .infinity, alignment: .leading)
                        .background(prava ? Color.zuta : glas == i ? Color(hex: 0xFFE08A) : Color(hex: moja || otk ? 0xDCCFB2 : 0xFFF6E3), in: RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(BezPrigusenja()).disabled(otk || moja || glasao)
                }
                if !j.znali.isEmpty { Text("Pravo značenje, bez pogađanja: " + j.znali.map { $0 == ja ? "ti" : soba.ime($0) }.joined(separator: ", ")).font(.tekst(16, .bold)) }
            }
            .padding(.horizontal, 16).padding(.bottom, 20)
        }
        .scrollIndicators(.hidden)
    }
}

// MARK: Uljez

struct UljezView: View {
    let soba: SobaDrustva<Uljez>
    @State private var tekst = ""
    @State private var gleda = false
    @State private var glas: Int?
    private var j: Uljez.Javno { soba.javno! }
    private var ja: Int { soba.mojeMesto }

    var body: some View {
        VStack(spacing: 10) {
            Vreme(rok: j.rok)
            if j.korak == .kraj { KrajReci(soba: soba, naslov: "Njuh ti radi!", poeni: j.poeni) } else {
                if j.korak == .otkrice { otkrice } else { mojaRec }
                igraci
                Spacer(minLength: 0)
                dno
            }
        }
        .foregroundStyle(Color.tinta).frame(maxWidth: .infinity, maxHeight: .infinity).background(Livada(otkriven: j.korak == .otkrice)).environment(\.colorScheme, .light)
        .onChange(of: j.faza) { _, _ in
            glas = nil
            if j.korak == .nagovestaj, j.naPotezu == ja { tekst = ""; Zvuk.pusti(.tvojPotez, jacina: 0.35) } else if j.korak == .glasanje { Zvuk.pusti(.noviKrug, jacina: 0.35) } else if j.korak == .otkrice { Zvuk.pusti(j.uhvacen ? .osvojeno : .izdaja, jacina: 0.4) }
        }
    }

    /// Reč se vidi samo dok je prst na njoj, jer drugi sede pored.
    private var mojaRec: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18).fill(gleda ? Color.zuta : Color.tinta)
            if gleda { Text(soba.tajno?.rec ?? "").font(.naslov(40)).tracking(-1.5).lineLimit(1).minimumScaleFactor(0.5).padding(.horizontal, 10) }
            else { HStack(spacing: 10) { Image(systemName: "hand.tap.fill").font(.system(size: 26, weight: .bold)); Text("Drži da vidiš svoju reč").font(.tekst(18, .bold)) }.foregroundStyle(.white) }
        }
        .frame(height: 76).padding(.horizontal, 16).contentShape(Rectangle()).onLongPressGesture(minimumDuration: 60, maximumDistance: 400) {} onPressingChanged: { gleda = $0 }
        .sensoryFeedback(.selection, trigger: gleda).accessibilityElement(children: .ignore).accessibilityLabel(gleda ? "Tvoja reč je \(soba.tajno?.rec ?? "")" : "Tvoja reč, skrivena").accessibilityAction(named: "Pročitaj reč") { gleda.toggle() }
    }

    private var otkrice: some View {
        VStack(spacing: 4) {
            Text(j.uhvacen ? "Uhvaćen!" : "Uljez se provukao").font(.naslov(40)).tracking(-1.6)
            if let u = j.uljez, j.reci.count == 2 { Text("\(u == ja ? "Ti si uljez" : "\(soba.ime(u)) je uljez"). Svi: \(j.reci[0]), uljez: \(j.reci[1]).").font(.tekst(17, .bold)).multilineTextAlignment(.center) }
        }
        .padding(.horizontal, 16).frame(minHeight: 76)
    }

    private var igraci: some View {
        ScrollView {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8, alignment: .top), count: soba.svaMesta.count > 4 ? 3 : 2), spacing: 8) {
                ForEach(soba.svaMesta, id: \.self) { m in
                    let t = j.tragovi.filter { $0.mesto == m }, glasovi = j.glasovi.filter { $0.value == m }.keys.sorted(), bira = j.korak == .glasanje && m != ja && !j.glasali.contains(ja)
                    Button { glas = m; soba.posalji(PotezDrustva(broj: m), faza: j.faza) } label: {
                        VStack(spacing: 4) {
                            AvatarSlika(avatar: soba.avatar(m), velicina: 52)
                            Text(m == ja ? "Ti" : soba.ime(m)).font(.tekst(14, .bold)).lineLimit(1)
                            ForEach(Array(t.enumerated()), id: \.offset) { _, x in Text(x.tekst.isEmpty ? "ćuti" : x.tekst).font(.tekst(16, .heavy)).lineLimit(1).minimumScaleFactor(0.6).padding(.horizontal, 6).frame(maxWidth: .infinity, minHeight: 28).background(Color(hex: 0xFFE08A), in: RoundedRectangle(cornerRadius: 7)) }
                            if !glasovi.isEmpty { HStack(spacing: -8) { ForEach(glasovi, id: \.self) { AvatarSlika(avatar: soba.avatar($0), velicina: 24).overlay(Circle().strokeBorder(.white, lineWidth: 2)) } } }
                        }
                        .foregroundStyle(Color.tinta).padding(9).frame(maxWidth: .infinity, minHeight: 96, alignment: .top).background(j.uljez == m ? Color(hex: 0xF6A08E) : .white.opacity(0.92), in: RoundedRectangle(cornerRadius: 16))
                        .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(j.naPotezu == m || glas == m ? Color.tinta : .clear, lineWidth: 4) }
                        .overlay(alignment: .topTrailing) { if j.glasali.contains(m), j.korak == .glasanje { Image(systemName: "checkmark").font(.system(size: 11, weight: .black)).foregroundStyle(.white).frame(width: 22, height: 22).background(Color.tinta, in: Circle()).padding(7) } }
                    }
                    .buttonStyle(BezPrigusenja()).disabled(!bira)
                }
            }
            .padding(.horizontal, 14).padding(.vertical, 4)
        }
        .scrollIndicators(.hidden).layoutPriority(1)
    }

    @ViewBuilder private var dno: some View {
        Group {
            if j.korak == .nagovestaj {
                if j.naPotezu == ja {
                    HStack(spacing: 10) { Unos(opis: "Kratak nagoveštaj", tekst: $tekst) { posalji() }; Button { posalji() } label: { Image(systemName: "arrow.up").font(.system(size: 22, weight: .black)).foregroundStyle(.white).frame(width: 58, height: 54).background(Color.tinta, in: RoundedRectangle(cornerRadius: 14)) }.disabled(tekst.count < 2).accessibilityLabel("Pošalji nagoveštaj") }
                } else if let n = j.naPotezu { traka("\(soba.ime(n)) smišlja nagoveštaj") }
            } else if j.korak == .glasanje { traka(j.glasali.contains(ja) ? "Čekaju se ostali glasovi" : "Pričajte, pa dodirni uljeza") }
        }
        .padding(.horizontal, 16).padding(.bottom, 10)
    }
    private func traka(_ t: String) -> some View { Text(t).font(.tekst(18, .bold)).frame(maxWidth: .infinity, minHeight: 54).background(Color.zuta, in: RoundedRectangle(cornerRadius: 14)) }
    private func posalji() { let t = tekst.trimmingCharacters(in: .whitespaces); guard t.count > 1 else { return }; soba.posalji(PotezDrustva(tekst: String(t.prefix(24))), faza: j.faza) }
}

// MARK: Kaladont

struct KaladontView: View {
    let soba: SobaDrustva<Kaladont>
    @State private var tekst = ""
    @State private var pomak = 0.0
    @FocusState private var kuca: Bool
    @Environment(\.accessibilityReduceMotion) private var bezPokreta
    private var j: Kaladont.Javno { soba.javno! }
    private var ja: Int { soba.mojeMesto }
    private var moj: Bool { j.naPotezu == ja && !j.gotovo }
    private var poslednja: String { j.vagoni.last?.rec ?? "" }
    private static let boje: [UInt32] = [0xC8412A, 0x2B62C9, 0x1D8A5F, 0x7A4BD0, 0xD67A18]

    var body: some View {
        VStack(spacing: 10) {
            Vreme(rok: j.rok)
            if j.gotovo { KrajReci(soba: soba, naslov: "Poslednji u vozu!", poeni: [:], redosled: j.redosled) } else {
                LicaReci(soba: soba, poeni: j.zivoti, naPotezu: j.naPotezu)
                voz.padding(.bottom, -10)
                VStack(spacing: 8) {
                    Text(j.odbijeno != nil && moj ? j.odbijeno! : j.izgubio.map { "\($0 == ja ? "Ti gubiš" : "\(soba.ime($0)) gubi") život, kreće nov voz." } ?? j.znacenje.map { "\(poslednja): \($0)" } ?? (moj ? "Nastavi voz" : "\(soba.ime(j.naPotezu)) smišlja")).font(.tekst(17, .bold)).multilineTextAlignment(.center).lineLimit(2).frame(minHeight: 44)
                    if j.zivoti[ja] ?? 0 > 0 {
                        HStack(spacing: 10) {
                            HStack(spacing: 0) {
                                Text(poslednja.suffix(2)).font(.naslov(26)).foregroundStyle(Color.tinta).padding(.horizontal, 10).frame(height: 54).background(Color.zuta)
                                TextField("", text: $tekst).focused($kuca).font(.naslov(26)).foregroundStyle(Color.tinta).tint(Color.tinta).autocorrectionDisabled().textInputAutocapitalization(.never).submitLabel(.send).onSubmit { posalji() }.padding(.horizontal, 8).accessibilityLabel("Nastavak reči na \(String(poslednja.suffix(2)))")
                            }
                            .background(.white).clipShape(RoundedRectangle(cornerRadius: 14)).environment(\.colorScheme, .light)
                            Button { posalji() } label: { Image(systemName: "arrow.up").font(.system(size: 22, weight: .black)).foregroundStyle(.white).frame(width: 58, height: 54).background(Color.tinta, in: RoundedRectangle(cornerRadius: 14)) }.disabled(!moj || tekst.isEmpty).accessibilityLabel("Pošalji reč")
                        }
                        .opacity(moj ? 1 : 0.55)
                    }
                }
                .padding(.horizontal, 16).padding(.top, 10).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top).background(Color(hex: 0xE9C08E).ignoresSafeArea())
            }
        }
        .foregroundStyle(Color.tinta).frame(maxWidth: .infinity, maxHeight: .infinity).background(Color(hex: 0xFFB37A).ignoresSafeArea()).environment(\.colorScheme, .light)
        .onAppear { kuca = true }
        .onChange(of: poslednja) { _, _ in tekst = ""; Zvuk.pusti(.slovoDa, jacina: 0.4); if !bezPokreta { withAnimation(.easeInOut(duration: 0.9)) { pomak += 150 } } }
        .onChange(of: j.odbijeno) { _, o in if o != nil, moj { Zvuk.pusti(.slovoNe, jacina: 0.35) } }
        .onChange(of: j.izgubio) { _, i in if i != nil { Zvuk.pusti(.zivot, jacina: 0.4) } }
        .onChange(of: j.naPotezu) { _, n in if n == ja { kuca = true; Zvuk.pusti(.tvojPotez, jacina: 0.25) } }
    }
    /// Prva dva slova su već u vagonu; ko ih ipak otkuca, ne dobija ih dvaput.
    private func posalji() {
        let p = String(poslednja.suffix(2)), t = tekst.lowercased().trimmingCharacters(in: .whitespaces)
        guard moj, !t.isEmpty else { return }
        soba.posalji(PotezDrustva(tekst: t.hasPrefix(p) && t.count > 3 && DrustvoReci.postoji(t) ? t : p + t), faza: j.faza)
    }

    private var voz: some View {
        PomicniPredeo(pomak: pomak).overlay(alignment: .bottomTrailing) {
            HStack(alignment: .bottom, spacing: 7) {
                ForEach(Array(j.vagoni.enumerated()), id: \.element.rec) { i, x in vagon(x, j.ukupno - j.vagoni.count + i, zadnji: i == j.vagoni.count - 1).transition(.move(edge: .trailing).combined(with: .opacity)) }
            }
            .fixedSize().padding(.trailing, 16).padding(.bottom, 14).animation(.spring(duration: 0.7, bounce: 0.18), value: j.ukupno)
        }
        .frame(minHeight: 130, maxHeight: 250).clipped().accessibilityElement().accessibilityLabel("Poslednja reč je \(poslednja), nastavi na \(String(poslednja.suffix(2)))")
    }
    private func vagon(_ x: Kaladont.Vagon, _ i: Int, zadnji: Bool) -> some View {
        let s = zadnji ? 34.0 : 20
        return VStack(spacing: 0) {
            ZStack(alignment: .top) {
                HStack(spacing: 0) {
                    Text(x.rec.dropLast(2)).padding(.leading, 12)
                    Text(x.rec.suffix(2)).foregroundStyle(Color.tinta).padding(.horizontal, 3).background(Color.zuta, in: RoundedRectangle(cornerRadius: 5)).padding(.trailing, 10)
                }
                .font(.naslov(s)).foregroundStyle(.white).frame(height: s * 1.9).background(Color(hex: Self.boje[i % 5]), in: RoundedRectangle(cornerRadius: 9)).overlay(alignment: .top) { RoundedRectangle(cornerRadius: 3).fill(Color(hex: 0x3B3840)).frame(height: 7).padding(.horizontal, -3) }
                if let m = x.mesto { AvatarSlika(avatar: soba.avatar(m), velicina: zadnji ? 36 : 24).overlay(Circle().strokeBorder(.white, lineWidth: 2)).offset(y: zadnji ? -30 : -20) }
            }
            HStack { Circle().frame(width: 20, height: 20).overlay(Circle().fill(Color(hex: 0xD9D2BC)).padding(6)); Spacer(); Circle().frame(width: 20, height: 20).overlay(Circle().fill(Color(hex: 0xD9D2BC)).padding(6)) }.foregroundStyle(Color(hex: 0x2B2E36)).padding(.horizontal, 12).padding(.top, -6)
        }
    }
}
/// Pomeranje predela se crta kadar po kadar dok voz prilazi sledećem vagonu.
private struct PomicniPredeo: View, @MainActor Animatable { var pomak: Double; var animatableData: Double { get { pomak } set { pomak = newValue } }; var body: some View { PredeoVoza(pomak: pomak) } }

// MARK: Najduža reč

struct NajduzaRecView: View {
    let soba: SobaDrustva<NajduzaRec>
    @State private var izbor: [Int] = []
    @Environment(\.accessibilityReduceMotion) private var bezPokreta
    private var j: NajduzaRec.Javno { soba.javno! }
    private var ja: Int { soba.mojeMesto }
    private var rec: String { izbor.map { j.slova[$0] }.joined() }
    private var predao: Bool { j.spremni.contains(ja) }

    var body: some View {
        VStack(spacing: 10) {
            Vreme(rok: j.rok)
            if j.korak == .kraj { KrajReci(soba: soba, naslov: "Pun tanjir reči!", poeni: j.poeni) } else {
                LicaReci(soba: soba, poeni: j.poeni, gotovi: j.spremni)
                if j.korak == .rezultat { rezultat } else { supa }
            }
        }
        .foregroundStyle(Color.tinta).frame(maxWidth: .infinity, maxHeight: .infinity).background(Stolnjak()).environment(\.colorScheme, .light)
        .onChange(of: j.faza) { _, _ in if j.korak == .slaganje { izbor = [] }; Zvuk.pusti(j.korak == .rezultat ? (j.vazi.contains(ja) ? .tacno : .netacno) : .noviKrug, jacina: 0.35) }
    }

    private var supa: some View {
        VStack(spacing: 14) {
            Spacer(minLength: 0)
            GeometryReader { g in
                let r = min(g.size.width, g.size.height) / 2
                ZStack {
                    TanjirSupe()
                    TimelineView(.animation(minimumInterval: 1 / 30, paused: bezPokreta)) { v in
                        let t = v.date.timeIntervalSinceReferenceDate
                        ZStack {
                            ForEach(j.slova.indices, id: \.self) { i in
                                // Tri slova u sredini, ostala u spoljnom krugu.
                                let van = j.slova.count - 3, u = i < van ? Double(i) / Double(van) * 2 * .pi : Double(i - van) / 3 * 2 * .pi + 0.5, d = i < van ? r * 0.57 : r * 0.21, n = t * 0.8 + Double(i) * 1.7
                                Button { if !izbor.contains(i), !predao { izbor.append(i); Zvuk.pusti(.slovoDa, jacina: 0.2) } } label: {
                                    Text(j.slova[i].uppercased()).font(.system(size: r * 0.27, weight: .black, design: .rounded)).foregroundStyle(Color(hex: 0xFFF9E6)).shadow(color: Color(hex: 0x9A5B0C), radius: 0, x: 0, y: 3).shadow(color: Color(hex: 0x9A5B0C), radius: 0.6).frame(width: 54, height: 54).contentShape(Circle())
                                }
                                .buttonStyle(BezPrigusenja()).rotationEffect(.degrees(sin(n) * 9)).scaleEffect(izbor.contains(i) ? 0.01 : 1).animation(.spring(duration: 0.25), value: izbor)
                                .position(x: g.size.width / 2 + cos(u) * d + sin(n) * 3, y: g.size.height / 2 + sin(u) * d + cos(n * 1.2) * 4).accessibilityLabel("Slovo \(j.slova[i])").accessibilityHidden(izbor.contains(i))
                            }
                        }
                    }
                }
            }
            .aspectRatio(1, contentMode: .fit).padding(.horizontal, 12)
            Spacer(minLength: 0)
            VStack(spacing: 12) {
                HStack(spacing: 10) {
                    Text(izbor.isEmpty ? "Dodirni slova" : rec.uppercased()).font(.naslov(izbor.isEmpty ? 22 : 34)).tracking(izbor.isEmpty ? -0.5 : 1).lineLimit(1).minimumScaleFactor(0.4).frame(maxWidth: .infinity)
                    if !izbor.isEmpty { Text("\(izbor.count)").font(.naslov(20)).frame(width: 36, height: 36).background(Color.zuta, in: Circle()).accessibilityLabel("\(izbor.count) slova") }
                    Button { _ = izbor.popLast() } label: { Image(systemName: "delete.left.fill").font(.system(size: 25, weight: .bold)).frame(width: 48, height: 48) }.disabled(izbor.isEmpty || predao).accessibilityLabel("Obriši slovo")
                }
                .frame(height: 56)
                Button(predao ? "Čekaju se ostali" : "Posluži reč") { soba.posalji(PotezDrustva(tekst: rec), faza: j.faza) }.buttonStyle(.primarno).disabled(izbor.count < 2 || predao)
            }
            .padding(14).background(.white, in: RoundedRectangle(cornerRadius: 22)).padding(.horizontal, 14).padding(.bottom, 8)
        }
    }

    private var rezultat: some View {
        VStack(spacing: 12) {
            Spacer(minLength: 0)
            VStack(spacing: 6) {
                Text("Moglo je i").font(.tekst(17, .bold)); Text(j.najbolja.uppercased()).font(.naslov(42)).tracking(0.5).lineLimit(1).minimumScaleFactor(0.4)
                if let z = j.znacenje { Text(z).font(.system(size: 17, weight: .medium, design: .serif)).multilineTextAlignment(.center) }
            }
            .padding(20).frame(maxWidth: .infinity).background(Color.zuta, in: RoundedRectangle(cornerRadius: 22))
            VStack(spacing: 0) {
                ForEach(soba.svaMesta.sorted { (j.dobitak[$0] ?? 0, $1) > (j.dobitak[$1] ?? 0, $0) }, id: \.self) { m in
                    HStack(spacing: 10) {
                        AvatarSlika(avatar: soba.avatar(m), velicina: 38)
                        Text(j.reci[m]?.uppercased() ?? "bez reči").font(.tekst(j.reci[m] == nil ? 16 : 21, .heavy)).strikethrough(j.reci[m] != nil && !j.vazi.contains(m), color: Color(hex: 0xB3261A)).lineLimit(1).minimumScaleFactor(0.6)
                        Spacer(); Text("+\(j.dobitak[m] ?? 0)").font(.naslov(24)).monospacedDigit()
                    }
                    .frame(height: 54)
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 6).background(.white, in: RoundedRectangle(cornerRadius: 22))
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
    }
}
