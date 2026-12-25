import SwiftUI

/// Duel iz kita (Battles): arena, brzi meč, privatna soba, izazov prijatelju,
/// traženje rivala, VS ekran, pitanja sa rezultatom uživo, ishod runde i kraj meča.
struct DuelView: View {
    /// Izazov sa profila: napravi sobu i pošalji izazov ovom igraču.
    var izazovi: (id: String, ime: String)? = nil
    /// Prihvaćen izazov: uđi u sobu ovim kodom.
    var kodSobe: String? = nil
    @Environment(Sesija.self) private var sesija
    @Environment(Napredak.self) private var napredak
    @Environment(\.dismiss) private var zatvori
    @State private var model: DuelModel?
    @State private var potvrdaIzlaska = false
    @State private var prijava = false

    var body: some View {
        ZStack {
            Papir()
            if !sesija.prijavljen {
                // Nazad iznad kartice, ne preko njene ivice.
                VStack(alignment: .leading, spacing: 12) {
                    KrugDugme(ikonica: "chevron.left", opis: "Nazad") { zatvori() }
                    StanjeEkrana(maskota: .zig, naslov: "Duel traži nalog", tekst: "Rival mora da zna protiv koga igra. Prijava traje pola minuta.",
                                 dugme: "Prijavi se") { prijava = true }
                        .padding(20).pop()
                }
                .padding(20)
                .frame(maxHeight: .infinity, alignment: .top)
            } else if let model {
                sadrzaj(model)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .fullScreenCover(isPresented: $prijava) { PrijavaTok() }
        .onAppear { if model == nil { model = DuelModel(sesija: sesija) } }
        .task(id: model == nil) {
            guard let m = model, sesija.prijavljen else { return }
            if let kod = kodSobe, m.faza == .lobi {
                m.kod = kod
                await m.pridruzi()
            } else if let cilj = izazovi, m.faza == .lobi {
                // Izazov bez čekanja: igram odmah, rival kad stigne (vidi DuelModel.izazovi).
                await m.izazovi(cilj.id, ime: cilj.ime)
            }
        }
        .onChange(of: model?.faza) { _, f in if f == .kraj { model?.zabelezi(napredak) } }
        .overlay {
            if potvrdaIzlaska {
                Dijalog(naslov: "Predaješ meč?", tekst: "Rival dobija 50 poena i pobedu.",
                        potvrda: "Predaj", odustani: "Ostani", opasno: true) {
                    Task { await model?.napusti(); zatvori() }
                } zatvori: { potvrdaIzlaska = false }
            }
        }
    }

    @ViewBuilder private func sadrzaj(_ m: DuelModel) -> some View {
        switch m.faza {
        case .lobi: DuelArena(model: m, zatvori: { zatvori() })
        case .trazenje: DuelTrazenje(model: m)
        // Vlasnik 03.11: izlaz na svakom koraku Duela, i dok se pojavljuje rival.
        case .pronadjen: DuelVS(model: m, ime: sesija.nadimak ?? "Ti", nivo: napredak.nivo)
            .overlay(alignment: .topLeading) { KrugDugme(ikonica: "xmark", opis: "Izađi iz meča") { potvrdaIzlaska = true }.padding(16) }
        case .cekanje: DuelSoba(model: m, zatvori: { zatvori() })
        case .igra: DuelIgra(model: m, ime: sesija.nadimak ?? "Ti") { potvrdaIzlaska = true }.bezSvajpaNazad()
        case .kraj: DuelKraj(model: m, novi: { model = DuelModel(sesija: sesija) }, revans: m.rivalId.map { id in
            { let ime = m.rivalIme; let nov = DuelModel(sesija: sesija); model = nov; Task { await nov.izazovi(id, ime: ime) } }
        }, zatvori: { zatvori() })
        }
    }
}

// MARK: 01 Arena

private struct DuelArena: View {
    @Environment(Napredak.self) private var napredak
    @Environment(Mreza.self) private var mreza
    @Bindable var model: DuelModel
    let zatvori: () -> Void
    @State private var privatna = false
    @State private var izazov = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                KrugDugme(ikonica: "chevron.left", opis: "Nazad", radnja: zatvori).environment(\.colorScheme, .dark).padding(.leading, -12)
                glava
                if !mreza.povezan { OfflineTraka() }
                Button("Nađi rivala") { Task { await model.brziMec() } }
                    .buttonStyle(.primarno).disabled(model.radi || !mreza.povezan)
                HStack(spacing: 12) {
                    plocica("Izazovi prijatelja", "person.2.fill", .nebo) { izazov = true }
                    plocica("Privatna soba", "key.fill", .zuta) { withAnimation { privatna.toggle() } }
                }
                if privatna { soba }
                MojiIzazovi(model: model)
                if let g = model.greska {
                    Label(g, systemImage: "exclamationmark.triangle").font(.tekst(14, .semibold)).foregroundStyle(Color.crvena)
                }
            }
            .padding(16)
        }
        .navigationDestination(isPresented: $izazov) { DuelIzazov(model: model) }
    }

    /// Dva lika jedan naspram drugog na dasci, preko cele širine.
    private var glava: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Duel").font(.naslov(46))
            Text("Jedan na jedan, \(DuelModel.brzihPitanja) pitanja. Pobeda do sada: \(napredak.s.pobedaDuel).").font(.tekst(17)).fixedSize(horizontal: false, vertical: true)
            HStack(alignment: .bottom) {
                MaskotaSlika(maskota: .mimi, velicina: 160)
                Spacer(minLength: 0)
                MaskotaSlika(maskota: .zig, velicina: 160).scaleEffect(x: -1)
            }
            .padding(.top, 14)
            Daska().padding(.horizontal, -16)
        }
        .foregroundStyle(.white)
        .background { Color(hex: 0xD2441F).padding(.top, -900).padding(.horizontal, -16) }
        .zIndex(-1)
    }

    private func plocica(_ naslov: String, _ ikonica: String, _ boja: Color, radnja: @escaping () -> Void) -> some View {
        Button(action: radnja) {
            VStack(alignment: .leading, spacing: 0) {
                Text(naslov).font(.naslov(22)).multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Image(systemName: ikonica).font(.system(size: 40, weight: .bold)).frame(maxWidth: .infinity, alignment: .trailing)
            }
            .foregroundStyle(Color.tinta).padding(16).frame(maxWidth: .infinity, alignment: .leading).frame(height: 150)
            .background(boja, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var soba: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Napravi sobu").font(.tekst(15, .bold))
            HStack(spacing: 8) {
                ForEach(DuelModel.formati, id: \.0) { f in
                    Button("\(f.0) pitanja") { Task { await model.napravi(brojPitanja: f.0) } }
                        .font(.tekst(14, .bold)).foregroundStyle(Color.mastilo).frame(maxWidth: .infinity).frame(height: 44)
                        .background(Color.kartica, in: RoundedRectangle(cornerRadius: 14))
                        .disabled(model.radi)
                }
            }
            Text("ili uđi kodom").font(.tekst(13, .semibold)).foregroundStyle(Color.sivaTekst)
            HStack(spacing: 8) {
                TextField("KOD", text: $model.kod).font(.naslov(22)).textInputAutocapitalization(.characters).autocorrectionDisabled()
                    .padding(.horizontal, 14).frame(height: 54)
                    .background(model.greska == nil ? Color.kartica : Color.crvenaSvetla, in: RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(model.greska == nil ? Color.mastilo : Color.crvena, lineWidth: 2))
                    .onChange(of: model.kod) { model.ocistiGresku() }
                Button { Task { await model.pridruzi() } } label: { Image(systemName: "arrow.right") }
                    .buttonStyle(.primarno).frame(width: 64).disabled(model.radi || model.kod.isEmpty).accessibilityLabel("Uđi u sobu")
            }
        }
        .padding(16).mirna()
        .transition(.opacity)
    }
}

// MARK: 02 Traženje rivala

private struct DuelTrazenje: View {
    let model: DuelModel
    @Environment(Mreza.self) private var mreza
    @State private var ugao = 0.0

    private var nemaRivala: Bool { model.trazimSekundi >= DuelModel.bezRivala }
    private var dugo: Bool { model.trazimSekundi >= DuelModel.dugoTrazenje }

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Button { Task { await model.otkaziTrazenje() } } label: {
                    Image(systemName: "xmark").font(.system(size: 17, weight: .bold)).foregroundStyle(.white)
                        .frame(width: 44, height: 44).contentShape(Rectangle())
                }
                .accessibilityLabel("Otkaži")
                Spacer()
            }
            Spacer()
            ZStack {
                ForEach([120.0, 190, 260], id: \.self) { r in Circle().stroke(.white.opacity(0.18), lineWidth: 1.5).frame(width: r, height: r) }
                if !nemaRivala && mreza.povezan {
                    ForEach(0..<3, id: \.self) { i in
                        AvatarSlika(avatar: [Maskota.bloop, .lumi, .zig][i].avatar, velicina: 44)
                            .rotationEffect(.degrees(-ugao - Double(i) * 120)).offset(x: 130).rotationEffect(.degrees(ugao + Double(i) * 120))
                    }
                }
                AvatarSlika(avatar: Maskota.mimi.avatar, velicina: 96)
            }
            .frame(height: 280)
            .accessibilityHidden(true)
            Text(!mreza.povezan ? "Nema veze" : nemaRivala ? "Nema rivala" : dugo ? "Još tražimo…" : "Tražimo rivala…").font(.naslov(34)).foregroundStyle(.white)
            Text(!mreza.povezan ? "Poveži se na internet da nađemo rivala." : nemaRivala ? "Trenutno niko ne igra brzi meč. Izazovi prijatelja kodom ili probaj kasnije."
                    : dugo ? "Malo je igrača u ovom trenutku." : "Spajamo te sa igračem koji takođe traži meč.")
                .font(.tekst(15, .semibold)).foregroundStyle(.white.opacity(0.9)).multilineTextAlignment(.center)
            if !nemaRivala && mreza.povezan {
                Text("\(model.trazimSekundi)").font(.system(size: 64, weight: .heavy)).monospacedDigit().foregroundStyle(.white)
                    .accessibilityLabel("\(model.trazimSekundi) sekundi")
            }
            Spacer()
            if nemaRivala || !mreza.povezan {
                Button("Nazad") { Task { await model.otkaziTrazenje() } }.buttonStyle(BeloDugme())
            } else {
                Button("Otkaži") { Task { await model.otkaziTrazenje() } }.buttonStyle(BeloDugme())
            }
        }
        .padding(20)
        .background(Color(hex: 0xD2441F).ignoresSafeArea())
        .statusBarHidden()
        .onAppear {
            withAnimation(.linear(duration: 6).repeatForever(autoreverses: false)) { ugao = 360 }
            Zvuk.pusti(.cekanje, jacina: 0.25, ponavljaj: true)
        }
        .onDisappear { Zvuk.stani(.cekanje) }
    }
}

// MARK: 03 Rival pronađen

private struct DuelVS: View {
    let model: DuelModel
    let ime: String
    let nivo: Int

    var body: some View {
        ZStack {
            GeometryReader { g in
                Path { p in p.move(to: .zero); p.addLine(to: CGPoint(x: g.size.width, y: 0)); p.addLine(to: CGPoint(x: g.size.width, y: g.size.height * 0.4)); p.addLine(to: CGPoint(x: 0, y: g.size.height * 0.6)) }
                    .fill(Color.teal)
                Path { p in p.move(to: CGPoint(x: 0, y: g.size.height * 0.6)); p.addLine(to: CGPoint(x: g.size.width, y: g.size.height * 0.4)); p.addLine(to: CGPoint(x: g.size.width, y: g.size.height)); p.addLine(to: CGPoint(x: 0, y: g.size.height)) }
                    .fill(Color(hex: 0xD2441F))
            }
            .ignoresSafeArea()
            VStack {
                Color.clear.frame(height: 44)
                igrac(ime, "Nivo \(nivo)", .mimi, levo: true)
                Spacer()
                Text("VS").font(.system(size: 84, weight: .heavy)).tracking(-4).foregroundStyle(.white)
                Spacer()
                igrac(model.rivalIme, "Rival", .zig, levo: false)
                Text(model.rivalOtisao ? "Rival je otišao" : "Počinje za tren…").font(.tekst(17, .bold)).foregroundStyle(.white)
            }
            .padding(20)
        }
        .statusBarHidden()
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(ime) i \(model.rivalIme)")
    }

    private func igrac(_ ime: String, _ opis: String, _ m: Maskota, levo: Bool) -> some View {
        VStack(alignment: levo ? .leading : .trailing, spacing: 4) {
            AvatarSlika(avatar: m.avatar, velicina: 140)
            Text(ime).font(.naslov(36)).lineLimit(1).minimumScaleFactor(0.6)
            Text(opis).font(.tekst(16, .semibold))
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, alignment: levo ? .leading : .trailing)
    }
}

// MARK: Privatna soba i izazov

private struct DuelSoba: View {
    let model: DuelModel
    let zatvori: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            KrugDugme(ikonica: "xmark", opis: "Odustani") { Task { await model.napusti(); zatvori() } }.padding(.leading, -12)
            Text("Kod sobe").font(.naslov(34))
            Text(model.soba?.room_code ?? "").font(.system(size: 84, weight: .heavy, design: .monospaced)).tracking(-2).lineLimit(1).minimumScaleFactor(0.4).textSelection(.enabled)
            Text(!model.jaSamDomacin ? "U sobi si. Domaćin pokreće duel." : model.soba?.guest_id == nil ? "Pošalji kod prijatelju i sačekaj da uđe." : "\(model.rivalIme) je u sobi!")
                .font(.tekst(18)).fixedSize(horizontal: false, vertical: true)
            Spacer()
            HStack(alignment: .bottom) {
                MaskotaSlika(maskota: .mimi, velicina: 170)
                Spacer(minLength: 0)
                // Mesto rivala je prazno dok ne uđe.
                if model.soba?.guest_id != nil { MaskotaSlika(maskota: .zig, velicina: 170).scaleEffect(x: -1).transition(.move(edge: .trailing)) }
            }
            .padding(.bottom, -14)
            Daska().padding(.horizontal, -20)
            if model.jaSamDomacin {
                if model.soba?.guest_id == nil {
                    ShareLink(item: "Igrajmo duel u Librum igrama. Kod sobe: \(model.soba?.room_code ?? ""), \(linkPoziva("duel", model.soba?.room_code ?? ""))") { Text("Pošalji kod") }
                        .buttonStyle(BeloDugme())
                } else {
                    Button("Počni duel") { Task { await model.zapocni() } }.buttonStyle(BeloDugme())
                }
            }
        }
        .animation(.spring(duration: 0.5), value: model.soba?.guest_id)
        .padding(20)
        .foregroundStyle(.white)
        .environment(\.colorScheme, .dark)
        .statusBarHidden()
        .background(Color(hex: 0xD2441F).ignoresSafeArea())
    }
}

/// Izazovi prijatelja: lista prijatelja još ne postoji (nema tabele), pa kit stanje
/// „Još nemaš prijatelje” i poziv linkom sa kodom privatne sobe.
private struct DuelIzazov: View {
    let model: DuelModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            GornjaTraka()
            Naslov(tekst: "Izazovi\nprijatelja", velicina: 36)
            StanjeEkrana(maskota: .zig, naslov: "Još nemaš prijatelje", tekst: "Napravi sobu i pošalji kod. Ko uđe, igra protiv tebe uživo.")
            Spacer()
            Button { Task { await model.napravi(brojPitanja: 10) } } label: {
                HStack(spacing: 12) {
                    Image(systemName: "link").font(.system(size: 18, weight: .bold)).frame(width: 44, height: 44)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Pozovi kodom sobe").font(.tekst(15, .bold))
                        Text("10 pitanja, kod deliš porukom").font(.tekst(13))
                    }
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold))
                }
                .foregroundStyle(Color.tinta).padding(14).pop(.zuta, radijus: 20)
            }
            .buttonStyle(.plain)
            .disabled(model.radi)
        }
        .padding(16)
        .background(Papir())
        .toolbar(.hidden, for: .navigationBar)
    }
}

// MARK: 04–05 Pitanje i ishod runde

private struct DuelIgra: View {
    let model: DuelModel
    let ime: String
    let predaj: () -> Void
    @State private var pomocIskoriscena = false
    @State private var eliminisani: Set<Int> = []

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                HStack {
                    KrugDugme(ikonica: "xmark", opis: "Izađi iz meča", radnja: predaj)
                    Spacer()
                }
                TimelineView(.periodic(from: .now, by: 1)) { _ in tabla }
                if model.slabaVeza {
                    Label("Slaba veza. Odgovori se čuvaju čim se veza vrati.", systemImage: "wifi.exclamationmark").font(.tekst(13, .bold))
                        .foregroundStyle(Color.tinta).padding(10).frame(maxWidth: .infinity, alignment: .leading).pop(.zuta, radijus: 14)
                }
                if let p = model.prikaz {
                    DuelPitanje(model: model, prikaz: p, eliminisani: eliminisani).id(model.tekuce)
                    if !model.odgovorioSam {
                        PomociTraka(iskoriscena: $pomocIskoriscena,
                                    polaPola: { eliminisani = Set((0..<4).filter { $0 != p.tacan }.shuffled().prefix(2)) },
                                    nagovestaj: { if let i = (0..<4).filter({ $0 != p.tacan && !eliminisani.contains($0) }).randomElement() { eliminisani.insert(i) } },
                                    vreme: { model.dodatnoSekundi += 10 },
                                    preskok: { Task { await model.odgovori(nil, preskok: true) } })
                    }
                } else {
                    Skelet(visina: 360, radijus: 24)
                }
                if model.odgovorioSam && !model.otkriveno {
                    Label(model.rivalNeOdgovara ? "\(model.rivalIme) ne odgovara. Možda je veza pukla…" : "\(model.rivalIme) razmišlja…",
                          systemImage: model.rivalNeOdgovara ? "wifi.slash" : "ellipsis.bubble")
                        .font(.tekst(16, .bold)).foregroundStyle(.white)
                } else if !model.odgovorioSam && model.odgovorioJe && !model.otkriveno {
                    Label("\(model.rivalIme) već ima odgovor", systemImage: "bolt").font(.tekst(16, .bold)).foregroundStyle(.white)
                }
                if let r = model.runda { ishodRunde(r) }
            }
            .padding(16)
        }
        .scrollBounceBehavior(.basedOnSize)
        .ekranPitanja()
        .onChange(of: model.tekuce) { eliminisani = [] }
    }

    private var tabla: some View {
        let ukupno = max(1, model.mojiPoeni + model.njegoviPoeni)
        return VStack(spacing: 8) {
            HStack(spacing: 10) {
                AvatarSlika(avatar: Maskota.mimi.avatar, velicina: 52)
                Text("\(model.mojiPoeni)").font(.naslov(34)).monospacedDigit().contentTransition(.numericText())
                Spacer()
                Text("\(model.njegoviPoeni)").font(.naslov(34)).monospacedDigit().contentTransition(.numericText())
                AvatarSlika(avatar: Maskota.zig.avatar, velicina: 52)
            }
            .foregroundStyle(.white)
            GeometryReader { g in
                HStack(spacing: 0) {
                    Rectangle().fill(Color.zuta).frame(width: g.size.width * (model.mojiPoeni + model.njegoviPoeni == 0 ? 0.5 : Double(model.mojiPoeni) / Double(ukupno)))
                    Rectangle().fill(.white.opacity(0.35))
                }
                .clipShape(RoundedRectangle(cornerRadius: 5))
            }
            .frame(height: 10)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Ti \(model.mojiPoeni), \(model.rivalIme) \(model.njegoviPoeni)")
    }

    private func ishodRunde(_ r: DuelModel.Runda) -> some View {
        let (naslov, boja): (String, Color) = switch r {
        case .meni: ("Runda je tvoja!", .teal)
        case .rivalu: ("Runda za \(model.rivalIme)", .bordo)
        case .oboje: ("Oboje tačno!", .ljubicasta)
        case .niko: ("Niko ne boduje", .narandzasta)
        }
        let p = model.prikaz
        return VStack(alignment: .leading, spacing: 2) {
            Text(naslov).font(.naslov(28))
            if let p { Text("Tačno je \(p.opcije[p.tacan])").font(.tekst(17)) }
        }
        .foregroundStyle(boja.slova)
        .padding(18).padding(.trailing, 90).frame(maxWidth: .infinity, minHeight: 96, alignment: .leading)
        .background(alignment: .bottomTrailing) { MaskotaSlika(maskota: r == .meni ? .bloop : .zig, velicina: 92).padding(.trailing, 8) }
        .background(boja, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
}

/// Jedno pitanje duela: tajmer, ponude, posle otkrivanja i rivalov izbor.
private struct DuelPitanje: View {
    let model: DuelModel
    let prikaz: Prikaz
    var eliminisani: Set<Int> = []
    @State private var pocetak = Date()
    @State private var zavrseno: Date?

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.5)) { kontekst in
            let ostalo = max(0, DuelModel.sekundi - Int(kontekst.date.timeIntervalSince(pocetak)))
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .firstTextBaseline) {
                    Text(model.zlatno ? "Zlatno pitanje" : "Pitanje \(model.tekuce + 1) od \(model.ukupno)").font(.tekst(16, .semibold))
                    Spacer()
                    Text("\(ostalo)").font(.naslov(48)).tracking(-2).monospacedDigit().foregroundStyle(ostalo <= 5 ? Color.zuta : .white).padding(.trailing, 16)
                        .onChange(of: ostalo) { _, s in if s == 0 { Task { await model.istekloVreme() } } }
                }
                .foregroundStyle(.white)
                Text(prikaz.tekst).font(.naslov(prikaz.tekst.count > 90 ? 22 : 27)).foregroundStyle(.white).fixedSize(horizontal: false, vertical: true)
                ForEach(Array(prikaz.opcije.enumerated()), id: \.offset) { i, o in
                    OdgovorDugme(slovo: ["A", "B", "C", "D"][i], tekst: o, stanje: stanje(i)) { Task { await model.odgovori(i) } }
                        .disabled(model.odgovorioSam || eliminisani.contains(i))
                        .opacity(eliminisani.contains(i) && !model.otkriveno ? 0.25 : 1)
                        .overlay(alignment: .trailing) {
                            HStack(spacing: 4) {
                                if model.otkriveno, model.tekuce < model.moji.count, model.moji[model.tekuce] == i { znacka("Ti", .tinta) }
                                if model.otkriveno, model.tekuce < model.njegovi.count, model.njegovi[model.tekuce] == i { znacka(model.rivalIme, .plava) }
                            }
                            .padding(.trailing, 20).frame(maxHeight: .infinity)
                        }
                }
            }
        }
        .padding(.trailing, -16)
        .preference(key: VremePitanja.self, value: .init(boja: model.zlatno ? .bordo : Color(hex: 0xD2441F), pocetak: pocetak, sekundi: DuelModel.sekundi, kraj: model.otkriveno ? zavrseno : nil, stoji: false))
        .onChange(of: model.otkriveno) { _, da in if da { zavrseno = Date() } }
    }

    private func znacka(_ tekst: String, _ boja: Color) -> some View {
        Text(tekst).font(.tekst(13, .bold)).foregroundStyle(.white).lineLimit(1).padding(.horizontal, 8).padding(.vertical, 4)
            .background(boja, in: RoundedRectangle(cornerRadius: 7))
    }

    private func stanje(_ i: Int) -> OdgovorDugme.Stanje {
        let moj = model.tekuce < model.moji.count ? model.moji[model.tekuce] : nil
        guard model.otkriveno else { return model.odgovorioSam && moj != i ? .bledo : .obicno }
        if i == prikaz.tacan { return .tacno }
        if moj == i { return .netacno }
        return .bledo
    }
}

// MARK: 06 Kraj meča

private struct DuelKraj: View {
    let model: DuelModel
    let novi: () -> Void
    /// Vlasnik 03.11: revanš istom rivalu jednim dodirom (izazov, rival igra kad stigne).
    var revans: (() -> Void)? = nil
    let zatvori: () -> Void

    private var pobeda: Bool { model.mojiPoeni > model.njegoviPoeni && !model.cekaRivala }
    private var nereseno: Bool { model.mojiPoeni == model.njegoviPoeni }

    var body: some View {
        if model.cekaRivala { cekaRivala } else { ishod }
    }

    /// Izazivač je odigrao: rezultat stoji, ishod stiže kad rival odigra (Sanduče i lista izazova u Areni).
    private var cekaRivala: some View {
        ekran(boja: .plava, naslov: "Izazov je poslat", veliko: "\(model.mojiPoeni)",
              tekst: "\(model.rivalIme) igra ista pitanja kad stigne, najkasnije za 24 h. Ishod te čeka u Sandučetu.") {
            MaskotaSlika(maskota: .lumi, velicina: 210)
        } dugmad: {
            Button("Nazad", action: zatvori).buttonStyle(BeloDugme())
        }
        .onAppear { Zvuk.pusti(.kraj, jacina: 0.5) }
    }

    private var ishod: some View {
        let boja: Color = nereseno ? .plava : pobeda ? Color(hex: 0x1B7A5A) : .bordo
        return ekran(boja: boja, naslov: nereseno ? "Nerešeno" : pobeda ? "Pobeda" : "Poraz", veliko: "\(model.mojiPoeni):\(model.njegoviPoeni)",
                     tekst: model.rivalOtisao && pobeda ? "\(model.rivalIme) napušta meč. Dobijaš \(DuelModel.bonusNapustanja) \(Jezik.poena(DuelModel.bonusNapustanja))." :
                        nereseno ? "Isto znanje. Revanš?" : pobeda ? "\(model.rivalIme) ovog puta ostaje iza tebe." : "Ovog puta je ispred tebe \(model.rivalIme).") {
            // Pobednik je veći.
            HStack(alignment: .bottom) {
                MaskotaSlika(maskota: .mimi, velicina: pobeda ? 210 : nereseno ? 170 : 130)
                Spacer(minLength: 0)
                MaskotaSlika(maskota: .zig, velicina: pobeda ? 130 : nereseno ? 170 : 210).scaleEffect(x: -1)
            }
        } dugmad: {
            if let revans, !model.rivalOtisao { Button("Revanš", action: revans).buttonStyle(BeloDugme()) }
            Button("Novi meč", action: novi).font(.tekst(18, .bold)).frame(maxWidth: .infinity, minHeight: 48)
        }
        .overlay { if pobeda { Konfete() } }
        .onAppear { Zvuk.pusti(pobeda ? .pobeda : nereseno ? .kraj : .netacno, jacina: 0.5) }
    }

    private func ekran<L: View, D: View>(boja: Color, naslov: String, veliko: String, tekst: String, @ViewBuilder likovi: () -> L, @ViewBuilder dugmad: () -> D) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                KrugDugme(ikonica: "xmark", opis: "Zatvori", radnja: zatvori)
                Spacer()
                if !model.cekaRivala {
                    PodeliRezultat(igra: "Duel", naslov: naslov, veliko: veliko, detalji: ["protiv igrača \(model.rivalIme)"], ilustracija: "Korica_duel", boja: boja, objava: ("duel", model.mojiPoeni))
                }
            }
            .padding(.horizontal, -12)
            Text(naslov).font(.naslov(40)).padding(.top, 8)
            Text(veliko).font(.system(size: 124, weight: .heavy)).tracking(-6).monospacedDigit().lineLimit(1).minimumScaleFactor(0.4)
            Text(tekst).font(.tekst(18)).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 12)
            likovi().frame(maxWidth: .infinity)
            Daska().padding(.horizontal, -20)
            VStack(spacing: 6) { dugmad() }.padding(.vertical, 18)
        }
        .padding(.horizontal, 20)
        .foregroundStyle(.white)
        .environment(\.colorScheme, .dark)
        .statusBarHidden()
        .background(boja.ignoresSafeArea())
    }
}

#if DEBUG
/// Ekrani duela sa probnim podacima (`-proba duel-arena`, `duel-trazenje`, `duel-vs`, `duel-kraj`, `duel-ceka`).
struct DuelProba: View {
    let ekran: String
    @Environment(Sesija.self) private var sesija
    var body: some View {
        let m = DuelModel(sesija: sesija)
        let _ = ekran.hasPrefix("duel-igra") || ekran == "duel-otkriveno" ? m.proba(otkriveno: ekran == "duel-otkriveno") : ()
        switch ekran {
        case "duel-igra", "duel-otkriveno": DuelIgra(model: m, ime: "Ana") {}
        case "duel-trazenje": DuelTrazenje(model: m)
        case "duel-vs": DuelVS(model: m, ime: "Ana Petrović", nivo: 7)
        case "duel-kraj": DuelKraj(model: m, novi: {}, revans: {}, zatvori: {})
        case "duel-soba": DuelSoba(model: m, zatvori: {})
        case "duel-izazov": DuelIzazov(model: m)
        default: DuelArena(model: m, zatvori: {})
        }
    }
}
#endif

/// Izazovi bez čekanja u Areni: koji čekaju mene (igraj), koje sam poslao (čeka se rival) i završeni (ishod).
private struct MojiIzazovi: View {
    let model: DuelModel
    @State private var izazovi: [DuelModel.MojIzazov] = []
    @State private var igraj: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !izazovi.isEmpty {
                Text("Izazovi").font(.tekst(15, .bold)).padding(.top, 4)
                VStack(spacing: 0) {
                    ForEach(Array(izazovi.enumerated()), id: \.element.id) { i, z in
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(z.rivalIme).font(.tekst(16, .bold))
                                Text(z.naMeni ? "Izazov, \(z.on) \(Jezik.poena(z.on))" : z.zavrsen ? "\(z.ja) – \(z.on)" : "Čeka se da odigra, ti \(z.ja)")
                                    .font(.tekst(13)).foregroundStyle(Color.sivaTekst)
                            }
                            Spacer()
                            if z.naMeni {
                                Button("Igraj") { igraj = z.soba.room_code }.buttonStyle(.zuto).frame(width: 110)
                            } else if z.zavrsen {
                                Text(z.ja > z.on ? "Pobeda" : z.ja < z.on ? "Poraz" : "Nerešeno").font(.tekst(14, .bold))
                                    .foregroundStyle(z.ja > z.on ? Color.teal : z.ja < z.on ? Color.crvena : Color.sivaTekst)
                            } else {
                                Image(systemName: "hourglass").foregroundStyle(Color.sivaTekst).accessibilityLabel("Čeka se")
                            }
                        }
                        .padding(.horizontal, 14).padding(.vertical, 12)
                        if i < izazovi.count - 1 { Divider().overlay(Color.kremTamnija) }
                    }
                }
                .mirna()
            }
        }
        .task { izazovi = await model.mojiIzazovi() }
        .navigationDestination(item: $igraj) { kod in DuelView(kodSobe: kod) }
    }
}
