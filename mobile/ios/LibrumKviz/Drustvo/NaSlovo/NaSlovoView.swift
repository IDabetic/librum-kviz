import SwiftUI

/// Školska klupa: sveska na linije, olovka i gumica.
private struct Klupa: View {
    var body: some View {
        Canvas { g, v in
            g.fill(Path(CGRect(origin: .zero, size: v)), with: .color(Color(hex: 0x3F9C86)))
            for i in 0..<Int(v.height / 74) + 1 { let y = Double(i) * 74; g.fill(Path(CGRect(x: 0, y: y, width: v.width, height: 3)), with: .color(Color(hex: 0x35866F))); g.fill(Path(CGRect(x: v.width * (i % 2 == 0 ? 0.3 : 0.7), y: y, width: 3, height: 74)), with: .color(Color(hex: 0x35866F))) }
        }
        .ignoresSafeArea().accessibilityHidden(true)
    }
}
private struct Sveska<S: View>: View {
    @ViewBuilder let sadrzaj: S
    var body: some View {
        sadrzaj.padding(.leading, 18).padding(.top, 26).background {
            Canvas { g, v in
                g.fill(Path(roundedRect: CGRect(x: 0, y: 6, width: v.width, height: v.height - 6), cornerRadius: 14), with: .color(Color(hex: 0xD9D2BC)))
                g.fill(Path(roundedRect: CGRect(x: 0, y: 6, width: v.width - 4, height: v.height - 11), cornerRadius: 14), with: .color(Color(hex: 0xFFFDF5)))
                g.fill(Path(CGRect(x: 14, y: 6, width: 2, height: v.height - 11)), with: .color(Color(hex: 0xE9857A)))
                for i in 0..<Int(v.width / 26) { let x = Double(i) * 26 + 16; g.fill(Path(ellipseIn: CGRect(x: x, y: 13, width: 9, height: 9)), with: .color(Color(hex: 0x35866F))); g.fill(Path(roundedRect: CGRect(x: x + 2.5, y: 0, width: 4, height: 18), cornerRadius: 2), with: .color(Color(hex: 0x5D646E))) }
            }
        }
        .foregroundStyle(Color.tinta)
    }
}

struct NaSlovoView: View {
    let soba: SobaDrustva<NaSlovo>
    @Environment(\.scenePhase) private var scena
    @State private var polja: [String]
    @State private var poslato: [String] = []
    @State private var zakljucano = false
    @FocusState private var fokus: Int?
    init(soba: SobaDrustva<NaSlovo>) { self.soba = soba; _polja = State(initialValue: Array(repeating: "", count: soba.javno?.kategorije.count ?? 5)) }
    private var j: NaSlovo.Javno { soba.javno! }
    private var ja: Int { soba.mojeMesto }
    private var pisem: Bool { j.korak == .pisanje && !j.gotovi.contains(ja) && !zakljucano }
    private var spremno: Bool { polja.allSatisfy { NaSlovo.pocinje($0, j.slovo) } }

    var body: some View {
        VStack(spacing: 10) {
            HStack { Spacer(); if let r = j.rok { Odbrojavanje(rok: r) }; Spacer() }.frame(height: 44)
            switch j.korak { case .pisanje: pisanje; case .pregled: pregled; case .kraj: kraj }
        }
        .foregroundStyle(.white).frame(maxWidth: .infinity, maxHeight: .infinity).background(Klupa())
        .onChange(of: j.faza) { _, _ in
            if j.korak == .pisanje { polja = Array(repeating: "", count: j.kategorije.count); poslato = []; zakljucano = false; fokus = 0; Zvuk.pusti(.noviKrug, jacina: 0.4) } else { fokus = nil }
            if j.korak == .pregled { Zvuk.pusti(.isteklo, jacina: 0.3) }; if j.korak == .kraj { Zvuk.pusti(.pobeda, jacina: 0.5) }
        }
        .onChange(of: j.gotovi.count) { a, b in if a == 0, b > 0, pisem { Zvuk.pusti(.uzbuna, jacina: 0.35) } }
        // Telefon šalje i nedovršene odgovore, da ih domaćin ima kad vreme istekne.
        .task(id: j.faza) { while !Task.isCancelled, j.korak == .pisanje { try? await Task.sleep(for: .seconds(1.5)); if pisem, polja != poslato { poslato = polja; soba.posalji(PotezDrustva(tekstovi: polja), faza: j.faza) } } }
        .onChange(of: scena) { _, s in if s == .background { izasao() } }
        .onAppear { if j.korak == .pisanje { fokus = 0 } }
    }

    /// Izlazak iz aplikacije zaključava odgovore i svi to vide. Pauza zbog poziva ili obaveštenja (inactive) ne broji se.
    private func izasao() {
        guard pisem else { return }
        zakljucano = true
        let posao = UIApplication.shared.beginBackgroundTask()
        soba.posalji(PotezDrustva(meta: 1, tekstovi: polja), faza: j.faza)
        Task { try? await Task.sleep(for: .seconds(4)); UIApplication.shared.endBackgroundTask(posao) }
    }

    private var slovoPlocica: some View {
        Text(j.slovo.uppercased()).font(.system(size: 50, weight: .black, design: .serif)).foregroundStyle(Color.tinta).frame(width: 74, height: 66).background(Color.zuta, in: RoundedRectangle(cornerRadius: 18)).rotationEffect(.degrees(-4)).accessibilityLabel("Slovo \(j.slovo.uppercased())")
    }

    private var pisanje: some View {
        VStack(spacing: 8) {
            HStack(spacing: 14) {
                slovoPlocica
                HStack(spacing: 6) {
                    ForEach(soba.svaMesta, id: \.self) { m in
                        AvatarSlika(avatar: soba.avatar(m), velicina: soba.svaMesta.count > 5 ? 28 : 38).opacity(j.gotovi.contains(m) ? 1 : 0.45)
                            .overlay(alignment: .bottomTrailing) { if j.gotovi.contains(m) { Image(systemName: j.izasli.contains(m) ? "rectangle.portrait.and.arrow.right" : "checkmark").font(.system(size: 9, weight: .black)).foregroundStyle(.white).frame(width: 19, height: 19).background(j.izasli.contains(m) ? Color(hex: 0xB3261A) : Color.tinta, in: Circle()) } }
                            .accessibilityLabel("\(soba.ime(m))\(j.izasli.contains(m) ? ", van igre" : j.gotovi.contains(m) ? ", gotovo" : ", piše")")
                    }
                }
                Spacer(minLength: 0)
            }
            // Dvanaest polja ne staje uz tastaturu: lista se sama pomera za poljem u kom pišeš.
            ScrollView {
            Sveska {
                VStack(spacing: 0) {
                    ForEach(polja.indices, id: \.self) { i in
                        HStack(spacing: 8) {
                            Text(j.kategorije[i]).font(.tekst(15, .bold)).frame(width: 88, alignment: .leading)
                            TextField("", text: polje(i)).focused($fokus, equals: i).font(.system(size: 23, weight: .semibold, design: .serif)).foregroundStyle(polja[i].isEmpty || NaSlovo.pocinje(polja[i], j.slovo) ? Color(hex: 0x1D3E8F) : Color(hex: 0xB3261A)).tint(Color(hex: 0x1D3E8F))
                                .autocorrectionDisabled().textInputAutocapitalization(.words).submitLabel(i < polja.count - 1 ? .next : .done).onSubmit { fokus = i < polja.count - 1 ? i + 1 : nil }.disabled(!pisem).accessibilityLabel(j.kategorije[i])
                        }
                        .padding(.horizontal, 10).frame(height: 46).overlay(alignment: .bottom) { Rectangle().fill(Color(hex: 0xBBD3EE)).frame(height: 1.5) }.contentShape(Rectangle()).onTapGesture { fokus = i }
                    }
                }
                .padding(.bottom, 10)
            }
            }
            .scrollBounceBehavior(.basedOnSize).scrollIndicators(.hidden)
            Group {
                if zakljucano || j.izasli.contains(ja) { Text("Igra je bila napuštena, pa su ti odgovori zaključani.").font(.tekst(17, .bold)).multilineTextAlignment(.center) }
                else if j.gotovi.contains(ja) { Text("Gotovo! Ostali imaju još malo.").font(.tekst(17, .bold)) }
                else { Button("Gotovo!") { fokus = nil; soba.posalji(PotezDrustva(broj: 1, tekstovi: polja), faza: j.faza) }.buttonStyle(.zuto).disabled(!spremno) }
            }
            .frame(minHeight: 54).padding(.bottom, 6)
        }
        .padding(.horizontal, 14)
    }
    /// Više od dva slova odjednom je lepljenje, i ne prima se.
    private func polje(_ i: Int) -> Binding<String> {
        Binding { polja[i] } set: { n in if n.count - polja[i].count <= 2 { polja[i] = String(n.prefix(30)) } }
    }

    private var pregled: some View {
        VStack(spacing: 12) {
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(j.kategorije.indices, id: \.self) { k in
                        Sveska {
                            VStack(alignment: .leading, spacing: 0) {
                                Text("\(j.kategorije[k]) na \(j.slovo.uppercased())").font(.naslov(22)).tracking(-0.6).padding(.horizontal, 10).padding(.bottom, 4)
                                ForEach(soba.svaMesta, id: \.self) { m in odgovor(m, k) }
                            }
                            .padding(.bottom, 12)
                        }
                    }
                }
                .padding(.horizontal, 14).padding(.top, 4)
            }
            .scrollIndicators(.hidden)
            VStack(spacing: 8) {
                Text("Sumnjiva reč? Dodirni je, većina je obara.").font(.tekst(15, .semibold))
                Button(j.spremni.contains(ja) ? "Čekam ostale" : "Dalje") { soba.posalji(PotezDrustva(broj: 1), faza: j.faza) }.buttonStyle(.zuto).disabled(j.spremni.contains(ja))
            }
            .padding(.horizontal, 14).padding(.bottom, 8)
        }
    }
    private func odgovor(_ m: Int, _ k: Int) -> some View {
        let t = j.odgovori[m]?[k] ?? "", p = j.poeni[m]?[k] ?? 0, protiv = j.osporeno["\(m)-\(k)"] ?? [], sme = m != ja && !t.isEmpty && !j.poznato.contains("\(m)-\(k)") && NaSlovo.pocinje(t, j.slovo)
        return Button { soba.posalji(PotezDrustva(niz: [m, k]), faza: j.faza) } label: {
            HStack(spacing: 8) {
                AvatarSlika(avatar: soba.avatar(m), velicina: 30)
                Text(t.isEmpty ? "nema" : t).font(.system(size: 20, weight: .semibold, design: .serif)).foregroundStyle(p > 0 ? Color(hex: 0x1D3E8F) : Color(hex: 0x6B6B70)).strikethrough(p == 0 && !t.isEmpty, color: Color(hex: 0xB3261A)).lineLimit(1).minimumScaleFactor(0.6)
                Spacer(minLength: 4)
                HStack(spacing: -8) { ForEach(protiv, id: \.self) { AvatarSlika(avatar: soba.avatar($0), velicina: 22).overlay(Circle().strokeBorder(Color(hex: 0xB3261A), lineWidth: 2)) } }
                Text("\(p)").font(.naslov(20)).monospacedDigit().frame(width: 30, alignment: .trailing)
            }
            .padding(.horizontal, 10).frame(height: 44).overlay(alignment: .bottom) { Rectangle().fill(Color(hex: 0xBBD3EE)).frame(height: 1.5) }.contentShape(Rectangle())
        }
        .buttonStyle(BezPrigusenja()).disabled(!sme).accessibilityLabel("\(soba.ime(m)): \(t.isEmpty ? "nema odgovora" : t), \(p) \(Jezik.poena(p))\(protiv.isEmpty ? "" : ", osporava \(protiv.count)")")
    }

    private var kraj: some View {
        let red = soba.svaMesta.sorted { j.ukupno[$0] ?? 0 > j.ukupno[$1] ?? 0 }
        return VStack(alignment: .leading, spacing: 16) {
            Spacer(minLength: 0)
            Text(red[0] == ja ? "Petica za tebe!" : "\(soba.ime(red[0])) zna sve").font(.naslov(50)).tracking(-2.1).fixedSize(horizontal: false, vertical: true)
            Sveska {
                VStack(spacing: 0) {
                    ForEach(Array(red.enumerated()), id: \.element) { i, m in
                        HStack(spacing: 10) { Text("\(i + 1).").font(.naslov(20)).frame(width: 28); AvatarSlika(avatar: soba.avatar(m), velicina: 38); Text(soba.ime(m)).font(.tekst(18, .bold)); Spacer(); Text("\(j.ukupno[m] ?? 0)").font(.naslov(28)).monospacedDigit() }
                            .padding(.horizontal, 10).frame(height: 56).overlay(alignment: .bottom) { Rectangle().fill(Color(hex: 0xBBD3EE)).frame(height: 1.5) }
                    }
                }
                .padding(.bottom, 14)
            }
            Spacer(minLength: 0)
            if soba.domacin { Button("Igramo ponovo") { soba.zapocni() }.buttonStyle(.zuto) }
        }
        .padding(16)
    }
}
