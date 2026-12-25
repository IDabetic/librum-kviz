import SwiftUI

/// Partija: igrači gore, mapa u sredini, radnje dole, pitanje preko svega.
struct OsvajanjeIgraView: View {
    @State var model: OsvajanjeModel
    @Environment(\.dismiss) private var zatvori
    @Environment(Napredak.self) private var napredak
    @Environment(Sesija.self) private var sesija
    @State private var dodatno = 0
    @State private var eliminisani: Set<Int> = []
    @State private var potvrdaIzlaska = false
    @State private var misija = false
    @State private var odbranaZa: Kontinent?
    @State private var videoMisiju = false
    /// Igrač kome se šalje brza poruka ili predlaže savez.
    @State private var porukaZa: Igrac?
    /// Vesti koje je igrač sklonio prstom.
    @State private var sklonjene: Set<String> = []
    @State private var reprodukcija = false
    @State private var zaradjenoXp: Int?
    /// Traka „Krug N od M” koja preleti ekran na početku kruga.
    @State private var banerKruga: Int?
    @State private var karte = false
    @State private var legenda = false
    @State private var savezList = false
    /// Obilazak sa strelicama na početku nove partije; X ili „Kreni” ga gase, ponovo se pokreće iz legende.
    @AppStorage("osvajanje.obilazakGotov") private var obilazakGotov = false
    @State private var obilazak: Int?
    @Environment(\.accessibilityReduceMotion) private var manjeKretanja

    var body: some View {
        ZStack {
            Papir()
            if let greska = model.greska {
                VStack(spacing: 14) {
                    LikNaPolici(maskota: .zig, velicina: 110)
                    Naslov(tekst: "Pitanja nisu stigla", velicina: 26)
                    Text(greska).font(.tekst(15)).foregroundStyle(Color.sivaTekst).multilineTextAlignment(.center)
                    Button("Nazad") { zatvori() }.buttonStyle(.primarno)
                }
                .padding(24).mirna().padding(24)
            } else if !model.spremno {
                UcitavanjeMaskota(maskota: .mimi, tekst: "Spremam bojno polje…")
            } else {
                igra
            }
        }
        .task(id: ObjectIdentifier(model)) { await model.pokreni() }
        // Ekran ne sme da se ugasi usred poteza (gašenje je izbacivalo iz partije).
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false; model.napusti() }
        .task(id: ObjectIdentifier(model)) { await model.slusaj() }
        .overlay { pitanje }
        .overlay { baner }
        .onChange(of: model.stanje.krug) { stari, novi in
            guard novi > stari, model.stanje.faza != .kraj else { return }
            withAnimation(.spring(duration: 0.45, bounce: 0.25)) { banerKruga = novi }
            Task {
                try? await Task.sleep(for: .seconds(1.4))
                withAnimation(.easeIn(duration: 0.3)) { banerKruga = nil }
            }
        }
        .overlay { if let b = model.bitka { BitkaView(model: model, bitka: b) } }
        .overlay { kraj }
        .onChange(of: model.stanje.faza == .kraj) { _, gotovo in
            guard gotovo, let covek = model.stanje.igraci.first(where: \.covek) else { return }
            // Stalni savez pobeđuje zajedno: pobeda je i kad pobedi saveznik.
            let pobedio = (model.stanje.pobednik ?? model.stanje.poredak.first?.igrac.tim).map { model.stanje.strana($0) } == model.stanje.strana(covek.tim)
            Zvuk.pusti(pobedio ? .pobeda : .kraj, jacina: 0.5)
            // XP po mestu: 1. +150, 2. +80, 3. +40, ostali +20, pobeda još +50 (pobeda se ne broji kao duel).
            let timovi = model.stanje.poredak.map(\.igrac.tim).reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }
            let mesto = pobedio ? 0 : timovi.firstIndex(of: covek.tim) ?? 3
            let ishod = zavrsiPartiju(napredak, sesija, igra: "osvajanje", poeni: model.stanje.poeni(covek.id), tacnih: model.tacnih, netacnih: model.netacnih,
                                      kategorija: "Geografija", prosekMs: prosek(model.zbirMs, model.tacnih + model.netacnih),
                                      dodatniXp: (mesto < 3 ? [150, 80, 40][mesto] : 20) + (pobedio ? 50 : 0), nacin: model.nacinZaProfil,
                                      izdaja: model.stanje.izdaje?[covek.tim] ?? 0)
            zaradjenoXp = ishod.xp
            OsvajanjeModel.obrisiSacuvanu()
        }
    }

    private var igra: some View {
        // Vlasnik 03.11: bez debelih okvira i kartica; mapa je glavna, sve ostalo stoji na njoj.
        VStack(spacing: 0) {
            // Strelica saveta se crta dok igrač još ništa nije izabrao; posle ide njegov izbor.
            let savetna = model.izabrana == nil ? model.aktivanPredlog : nil
            MapaView(stanje: model.stanje, izabrana: model.izabrana ?? (savetna?.kuda != nil ? savetna?.odakle : nil), mete: model.mete,
                     meta: model.meta ?? savetna?.kuda, izvori: model.izvori,
                     // Kamera prati bitke i poteze botova, ali ne igračev dodir (inače mapa skače pri maršu).
                     fokus: model.pokazana ?? model.otvoreno?.kuda ?? (model.covekNaPotezu ? nil : model.izabrana), prviKadar: model.stanje.igraci.first(where: \.covek)?.prestonica,
                     efekti: .init(udar: model.udar, iskoci: model.iskoci, zatvoreni: model.zatvoreni),
                     magla: model.magla, odsecene: model.mojTim.map { model.stanje.odsecene($0) } ?? [], bezOkvira: true,
                     mojPotez: model.mojPotez, moje: model.mojId.map { model.stanje.oblastiIgraca($0) } ?? []) { model.dodir($0) }
                .ciljObilaska(.mapa)
                .ignoresSafeArea(edges: .top)
                .padding(.bottom, -28)
            listPoteza
        }
        .overlay(alignment: .top) { vrhPoteza }
        // Dodir mete otvara državu preko celog ekrana: ime, vlasnik, zanimljivost, uslov bitke, pa Napadni.
        .overlay {
            if let izvor = model.izabrana, let meta = model.meta {
                panelNapada(izvor, meta).transition(manjeKretanja ? .opacity : .move(edge: .bottom))
            }
        }
        .animation(.easeOut(duration: 0.25), value: model.meta)
        .overlay { if misija, let t = model.mojTim { misijaList(t) } }
        .overlay { if let o = model.obavestenjeMisije, model.bitka == nil { obavestenjeMisije(o) } }
        .overlay { if let ponuda = model.ponudaMisija { KarteMisijaView(model: model, ponuda: ponuda) } }
        .overlay { if let e = model.efekat, model.bitka == nil { EfekatView(efekat: e) { if model.efekat == e { model.efekat = nil } }.id(e.id) } }
        .modifier(Tresenje(udarac: model.udarac))
        .overlay { if let k = model.novaKarta, model.bitka == nil { NovaKartaView(karta: k.karta) { model.novaKarta = nil }.id(k.id) } }
        .overlay { if karte { KarteList(model: model) { karte = false } } }
        .overlay { if legenda { LegendaList(stanje: model.stanje, vodic: { legenda = false; obilazak = 0 }) { legenda = false } } }
        .overlay { if savezList { savezPredlog } }
        .overlay { if model.pauza { pauzaList } }
        .overlay { if let k = odbranaZa { odbranaList(k) } }
        .overlay { if let p = porukaZa { porukaList(p) } }
        .overlay {
            if let id = model.izdajaZa {
                Dijalog(naslov: "Izdaja?", tekst: "\(Mapa.oblast(id).ime) drži tvoj saveznik. Napad prekida savez: gubiš sve karte, dva kruga nemaš moći vojske ni pomoć saveznika, svi vide oznaku izdajnika, a izdaja ostaje na tvom profilu.",
                        potvrda: "Izdaj", odustani: "Ostani veran", opasno: true) { model.potvrdiIzdaju() } zatvori: { model.odustaniOdIzdaje() }
            }
        }
        .onChange(of: model.spremno, initial: true) { _, da in
            guard da, model.postavka != nil, !videoMisiju else { return }
            videoMisiju = true
            if LibrumKvizApp.demo { return } // snimak za sajt: bez postavke
            // Vlasnik 04.11: prvo biraš države, pa vučeš tajnu misiju (na jednom kontinentu misije nema: cilj je ceo kontinent).
            model.otvori()
            if !obilazakGotov && !model.nastavljena { obilazak = 0 }
            if model.postavka?.teren != nil && !model.nastavljena { model.javi("Cilj: osvoji ceo kontinent") }
        }
        .overlay {
            if potvrdaIzlaska {
                Dijalog(naslov: "Napuštaš partiju?", tekst: model.veza == nil ? "Partija se čuva: nastavi je sa početne." : "Partija sa igračima se ne čuva.",
                        potvrda: "Izađi", odustani: "Ostani",
                        potvrdi: { model.napusti(); zatvori() }, zatvori: { potvrdaIzlaska = false })
            }
        }
        .overlayPreferenceValue(CiljeviObilaska.self) { a in
            GeometryReader { g in
                if let o = obilazak {
                    ObilazakView(korak: o, okviri: a.mapValues { g[$0] },
                                 dalje: { withAnimation(.easeOut(duration: 0.2)) { if o + 1 < KorakObilaska.svi.count { obilazak = o + 1 } else { zavrsiObilazak() } } },
                                 nazad: { withAnimation(.easeOut(duration: 0.2)) { obilazak = max(0, o - 1) } },
                                 ugasi: { withAnimation { zavrsiObilazak() } })
                }
            }
        }
    }

    /// Vrh mape: izlaz, igrači u beloj traci, obaveštenja i sporedna dugmad.
    private var vrhPoteza: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                dugmeMape("xmark", "Izađi") { potvrdaIzlaska = true }.ciljObilaska(.izlaz)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 9) { ForEach(model.stanje.igraci, id: \.id) { igrac($0) } }
                        .padding(.horizontal, 10)
                }
                .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
                .frame(height: 58)
                .background(Color.krem, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .ciljObilaska(.igraci)
            }
            HStack(alignment: .top, spacing: 10) {
                VStack(spacing: 8) {
                    if model.veza == nil {
                        dugmeMape("pause.fill", "Pauza") { model.pauziraj() }.disabled(!model.mozePauzu).ciljObilaska(.pauza)
                    }
                    dugmeMape("questionmark", "Legenda mape: čuda, prestonice, morske veze") { legenda = true }.ciljObilaska(.legenda)
                    if model.stanje.mozeSavez || mojSaveznik != nil {
                        dugmeMape(mojSaveznik == nil ? "link.badge.plus" : "link", mojSaveznik.map { "Savez: \($0.ime)" } ?? "Savez: predloži saveznika", aktivno: mojSaveznik != nil) {
                            if let p = mojSaveznik { porukaZa = p } else { savezList = true }
                        }
                        .ciljObilaska(.savez)
                    }
                }
                obavestenja
            }
        }
        .padding(.horizontal, 12).padding(.top, 4)
    }

    private func dugmeMape(_ ikonica: String, _ opis: String, aktivno: Bool = false, radnja: @escaping () -> Void) -> some View {
        Button(action: radnja) {
            Image(systemName: ikonica).font(.system(size: 16, weight: .bold)).foregroundStyle(aktivno ? Color.tinta : Color.mastilo)
                .frame(width: 44, height: 44).background(aktivno ? Color.zuta : Color.krem, in: Circle())
        }
        .buttonStyle(BezPrigusenja())
        .accessibilityLabel(opis)
    }

    /// Igrač u traci: lik u prstenu njegove boje i poeni; ko je na potezu ima pun prsten i crtu ispod.
    private func igrac(_ p: Igrac) -> some View {
        let naPotezu = p.id == model.stanje.trenutni.id && model.stanje.faza != .kraj
        let saveznik = model.mojTim.map { model.stanje.uSavezu($0, p.tim) } ?? false
        let znak: (String, Color)? = model.stanje.jeIzdajnik(p.tim) ? ("hand.raised.slash.fill", .crvena) : saveznik ? ("link", .teal)
            : p.kapiten && model.postavka?.nacin == .timovi ? ("crown.fill", .tinta) : nil
        return HStack(spacing: 6) {
            likIgraca(p, 34)
                .overlay(Circle().stroke(Color(hex: p.boja), lineWidth: naPotezu ? 4 : 2.5))
                .overlay(alignment: .bottomTrailing) {
                    if let (slika, boja) = znak {
                        Image(systemName: slika).font(.system(size: 9, weight: .bold)).foregroundStyle(.white)
                            .frame(width: 18, height: 18).background(boja, in: Circle()).offset(x: 4, y: 3)
                    }
                }
            // Moja brza poruka 6 s stoji umesto poena; tuđu pokazuje oblačić ispod trake.
            TimelineView(.periodic(from: .now, by: 1)) { k in
                if p.id == model.mojId, let t = model.stanje.svezaPoruka(p.id, sad: k.date) {
                    Text(t).font(.tekst(13, .bold)).foregroundStyle(Color.tinta).lineLimit(1).fixedSize()
                        .padding(.horizontal, 8).padding(.vertical, 4).background(Color.zuta, in: RoundedRectangle(cornerRadius: 8))
                } else {
                    Text("\(model.stanje.poeni(p.id))").font(.naslov(17)).monospacedDigit().foregroundStyle(Color.mastilo)
                        .contentTransition(.numericText())
                        .animation(.spring(duration: 0.4, bounce: 0.4), value: model.stanje.poeni(p.id))
                }
            }
        }
        .frame(height: 58)
        .overlay(alignment: .bottom) { if naPotezu { Rectangle().fill(Color(hex: p.boja)).frame(height: 4) } }
        .contentShape(Rectangle())
        .onTapGesture { if !p.covek { porukaZa = p } }
        .opacity(p.ispao ? 0.35 : 1)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(p.ime), \(model.stanje.poeni(p.id)) poena\(naPotezu ? ", na potezu" : "")\(saveznik ? ", saveznik" : "")\(model.stanje.jeIzdajnik(p.tim) ? ", izdajnik" : "")")
        .accessibilityHint(p.covek ? "" : "Poruka ili savez")
    }

    @ViewBuilder private func likIgraca(_ p: Igrac, _ velicina: CGFloat) -> some View {
        AvatarSlika(avatar: p.covek ? sesija.avatar ?? napredak.s.avatar : AvatarSlika.bota(p.ime), velicina: velicina)
    }

    /// Sve vesti sa mape na jednom mestu: desno od dugmadi, najviše dve odjednom, važnija prva; prevlačenje ih sklanja.
    private var obavestenja: some View {
        TimelineView(.periodic(from: .now, by: 1)) { k in
            let prikazane = vesti(k.date).filter { !sklonjene.contains($0.id) }.prefix(2)
            VStack(alignment: .leading, spacing: 6) {
                ForEach(prikazane) { v in
                    VestKartica(vest: v) { sklonjene.insert(v.id); v.sklonjena?() }
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .animation(.spring(duration: 0.3), value: prikazane.map(\.id))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Ključ stalnih vesti sadrži krug: sklonjena misija ili odbrana se vraća u sledećem krugu, da izbor ne propadne.
    private func vesti(_ sad: Date) -> [Vest] {
        let st = model.stanje
        var l: [Vest] = []
        for p in st.igraci where p.tim != model.mojTim && p.kapiten && st.misijaOd?[p.tim] != nil {
            l.append(Vest(id: "misija-\(p.id)-\(st.krug)", ikonica: "exclamationmark.triangle.fill", naslov: "\(p.ime) ispunjava misiju", tekst: "Zaustavi ga pre njegovog poteza.", boja: Color(hex: 0xC22F1D)))
        }
        if let t = model.mojTim, st.misijaOd?[t] != nil {
            l.append(Vest(id: "misija-\(st.krug)", ikonica: "flag.checkered", naslov: "Misija ispunjena!", tekst: "Drži je do svog sledećeg poteza.", boja: .zuta))
        }
        if let t = model.poruka { l.append(Vest(id: "javi-\(t)", ikonica: "info.circle.fill", naslov: t, boja: .zuta, sklonjena: { sklonjene.remove("javi-\(t)"); model.skloniPoruku() })) }
        if let p = model.primljenaPomoc {
            l.append(Vest(id: "pomoc-\(p.id)", ikonica: "arrow.right.circle.fill", naslov: "\(p.od): +\(Pravila.vojskiPomociSavezniku) vojske", tekst: "\(Mapa.oblast(p.u).ime), dodirni da vidiš",
                          boja: Color(hex: 0x1B7A5A), trajanje: 6, dodir: { model.pokaziDrzavu(p.u); model.primljenaPomoc = nil }, sklonjena: { if model.primljenaPomoc == p { model.primljenaPomoc = nil } }))
        }
        if let (p, tekst) = model.svezaPorukaRivala {
            l.append(Vest(id: "rival-\(p.id)-\(st.poruke?.last?.kad ?? 0)", igrac: p, naslov: p.ime, tekst: tekst, boja: .krem))
        }
        if let o = model.tudjiOdgovor, sad.timeIntervalSince(o.kad) < 6, model.bitka == nil {
            l.append(Vest(id: "odgovor-\(o.kad.timeIntervalSince1970)", ikonica: o.tacno ? "checkmark.circle.fill" : "xmark.circle.fill", naslov: "\(o.ime): \(o.odgovor)", tekst: o.pitanje, boja: .krem))
        }
        if let p = model.aktivanPredlog {
            l.append(Vest(id: "savet-\(p.tekst)", ikonica: "lightbulb.fill", naslov: p.tekst, boja: .krem, sklonjena: { sklonjene.remove("savet-\(p.tekst)"); model.predlog = nil }))
        }
        if let k = model.kontinentiBezOdbrane.first {
            l.append(Vest(id: "odbrana-\(k.id)-\(st.krug)", ikonica: "shield.lefthalf.filled", naslov: "Držiš \(k.ime)", tekst: "Dodirni i izaberi odbranu.", boja: Color(hex: 0x1B7A5A), dodir: { odbranaZa = k }))
        }
        if let d = st.dogadjaj, st.aktivanDogadjaj(d.kontinent) {
            l.append(Vest(id: "dogadjaj-\(d.kontinent)-\(d.od)", ikonica: d.ikonica, naslov: "\(d.naziv), do kraja \(d.doKruga). kruga", tekst: d.tekst, boja: .ljubicasta))
        }
        #if DEBUG
        if CommandLine.arguments.contains("-vestiProba") {
            l.append(Vest(id: "p1", ikonica: "exclamationmark.triangle.fill", naslov: "Mimi je ispunila misiju", tekst: "Zaustavi je pre njenog poteza.", boja: Color(hex: 0xC22F1D)))
            l.append(Vest(id: "p2", ikonica: "shield.lefthalf.filled", naslov: "Držiš Evropu", tekst: "Dodirni i izaberi odbranu.", boja: Color(hex: 0x1B7A5A)))
            l.append(Vest(id: "p3", ikonica: "lightbulb.fill", naslov: "Napadni Egipat iz Libije, tamo je samo jedna vojska.", boja: .krem))
        }
        #endif
        return l
    }

    private var naslovPoteza: String {
        if let p = model.postavljanje {
            let fali = Pravila.pocetnihDrzava - p.drzave.count
            if fali > 0 { return p.drzave.isEmpty ? "Izaberi prestonicu" : "Izaberi još \(fali)" }
            return model.zaPostavljanje > 0 ? "Rasporedi vojsku" : "Spremno!"
        }
        guard model.covekNaPotezu else {
            if let prvi = model.stanje.cekaPostavku?.first { return "Bira \(model.stanje.igraci.first { $0.id == prvi }?.ime ?? "rival")" }
            return "Igra \(model.stanje.trenutni.ime)"
        }
        if model.stanje.faza == .raspored { return "Rasporedi vojsku" }
        if model.utvrdjivanje { return model.izabrana == nil ? "Odakle ide vojska?" : "Gde ide vojska?" }
        if model.biraPohod { return "Koji region osvajaš?" }
        return model.izabrana == nil ? "Odakle napadaš?" : "Koga napadaš?"
    }

    /// Koliko vojski još treba rasporediti; tada veliki broj pokazuje njih umesto sata.
    private var zaRaspored: Int? {
        if let p = model.postavljanje { return p.drzave.count == Pravila.pocetnihDrzava ? model.zaPostavljanje : nil }
        return model.covekNaPotezu && model.stanje.faza == .raspored ? model.stanje.zaRaspored : nil
    }

    private var igracNaPotezu: Igrac {
        if model.postavljanje != nil, let ja = model.stanje.igraci.first(where: { $0.id == model.mojId }) { return ja }
        if let prvi = model.stanje.cekaPostavku?.first, let p = model.stanje.igraci.first(where: { $0.id == prvi }) { return p }
        return model.stanje.trenutni
    }

    /// Panel u boji igrača na potezu: jedno pitanje velikim slovima, vreme zatamnjuje panel, a radnje su pločice.
    private var listPoteza: some View {
        let ruka = model.mojeKarte
        let naPotezu = igracNaPotezu
        let boja = Color.bojaBitke(naPotezu.boja)
        let ja = model.covekNaPotezu || model.postavljanje != nil
        return VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(naslovPoteza).font(.naslov(34)).tracking(-1.3).lineLimit(2).minimumScaleFactor(0.7)
                        .contentTransition(.opacity).accessibilityAddTraits([.isHeader, .updatesFrequently]).accessibilityHint(model.uputstvo)
                    if ja, model.stanje.faza == .napad, model.postavljanje == nil { policaNapada }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if let n = zaRaspored {
                    Text("\(n)").font(.naslov(64)).tracking(-3).monospacedDigit().contentTransition(.numericText(countsDown: true))
                        .animation(.snappy, value: n).accessibilityLabel("Još \(n) vojski")
                } else if ja, let rok = model.rokPoteza {
                    TimelineView(.periodic(from: .now, by: 1)) { kontekst in
                        let ostalo = max(0, Int(rok.timeIntervalSince(kontekst.date).rounded(.up)))
                        // Poslednjih 10 sekundi broj požuti i poraste.
                        Text("\(ostalo)").font(.naslov(64)).tracking(-3).monospacedDigit().foregroundStyle(ostalo <= 10 ? Color.zuta : .white)
                            .contentTransition(.numericText(countsDown: true)).scaleEffect(ostalo <= 5 ? 1.12 : 1).animation(.snappy, value: ostalo)
                            .onChange(of: ostalo) { _, s in if s == 5 && model.bitka == nil { Zvuk.pusti(.petSekundi, jacina: 1.0) } }
                            .accessibilityLabel("Još \(ostalo) \(sekunde(ostalo)) za potez")
                    }
                } else if !ja {
                    // Rival sedi za panelom dok igra.
                    likIgraca(naPotezu, 84).padding(.bottom, -6).accessibilityHidden(true)
                }
            }
            .ciljObilaska(.uputstvo)
            HStack(spacing: 8) {
                misijaPlocica
                radnjePoteza
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 16).padding(.top, ruka.isEmpty ? 22 : 56).padding(.bottom, 8)
        .background {
            ZStack(alignment: .leading) {
                boja
                if ja, zaRaspored == nil, let rok = model.rokPoteza {
                    TimelineView(.animation(minimumInterval: 0.1)) { k in
                        let deo = 1 - max(0, min(1, rok.timeIntervalSince(k.date) / Double(Pravila.rokPotezaSekundi)))
                        GeometryReader { g in Color.black.opacity(0.22).frame(width: g.size.width * deo) }
                    }
                }
            }
            .clipShape(UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous))
            .ignoresSafeArea(edges: .bottom)
        }
        .overlay(alignment: .top) { krugovi.padding(.horizontal, 28).padding(.top, 9) }
        .overlay(alignment: .topLeading) {
            if !ruka.isEmpty { RukaKarata(karte: ruka) { karte = true }.padding(.leading, 18).offset(y: -72) }
        }
        .environment(\.colorScheme, .dark)
        .animation(.easeOut(duration: 0.25), value: ruka.isEmpty)
        .animation(.easeOut(duration: 0.35), value: naPotezu.id)
        .animation(.easeOut(duration: 0.2), value: naslovPoteza)
    }

    /// Partija kao tanka crta na vrhu panela: jedan deo je jedan krug.
    private var krugovi: some View {
        let ukupno = model.stanje.ukupnoKrugova, sada = min(model.stanje.krug, ukupno)
        return HStack(spacing: ukupno > 20 ? 1.5 : 3) {
            ForEach(1...max(ukupno, 1), id: \.self) { k in
                RoundedRectangle(cornerRadius: 1.5).fill(k < sada ? .white : k == sada ? Color.zuta : .white.opacity(0.28)).frame(height: 4)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Krug \(sada) od \(ukupno)")
        .ciljObilaska(.krug)
    }

    /// Napadi ovog poteza kao knjige: preostali stoje, potrošeni su prazna mesta.
    private var policaNapada: some View {
        let ukupno = model.stanje.napadaPoPotezu, ostalo = max(0, ukupno - model.stanje.bitaka)
        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .bottom, spacing: 3) {
                ForEach(0..<ukupno, id: \.self) { i in
                    let visina = [26.0, 22, 28, 24, 27][i % 5]
                    if i < ostalo {
                        UnevenRoundedRectangle(topLeadingRadius: 2, topTrailingRadius: 2).fill(i % 3 == 1 ? Color.zuta : .white).frame(width: 12, height: visina)
                            .transition(.move(edge: .top).combined(with: .opacity))
                    } else {
                        Color.clear.frame(width: 12, height: visina)
                    }
                }
            }
            .padding(.horizontal, 6)
            RoundedRectangle(cornerRadius: 2).fill(.black.opacity(0.35)).frame(width: CGFloat(ukupno) * 15 + 9, height: 5)
        }
        .animation(.spring(duration: 0.4, bounce: 0.25), value: ostalo)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Preostalo napada: \(ostalo) od \(ukupno)")
    }

    /// Tajna misija: pločica se puni žutom kako se misija ispunjava.
    @ViewBuilder private var misijaPlocica: some View {
        // Misija se ne vidi dok je moj tim ne izvuče (inače bi se videla domaćinova dodela pre karata).
        if let t = model.mojTim, model.stanje.misije[t] != nil, model.ponudaMisija == nil,
           !(model.stanje.cekaPostavku ?? []).contains(where: { id in model.stanje.igraci.first { $0.id == id }?.tim == t }) {
            let deo = model.stanje.napredakMisije(t)
            Button { misija = true } label: {
                Image(systemName: "flag.checkered").font(.system(size: 21, weight: .bold)).foregroundStyle(deo > 0.55 ? Color.tinta : .white)
                    .frame(width: 54, height: 54)
                    .background(alignment: .bottom) { Color.zuta.frame(height: 54 * deo) }
                    .background(.black.opacity(0.24))
                    .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
            }
            .buttonStyle(BezPrigusenja())
            .accessibilityLabel("Tajna misija, ispunjeno \(Int(deo * 100)) odsto")
            .ciljObilaska(.misija)
        }
    }

    private func sekunde(_ n: Int) -> String {
        let (d, s) = (n % 10, n % 100)
        return d == 1 && s != 11 ? "sekunda" : (2...4).contains(d) && !(12...14).contains(s) ? "sekunde" : "sekundi"
    }

    @ViewBuilder private var radnjePoteza: some View {
        if let p = model.postavljanje {
            ikonicaRadnje("arrow.counterclockwise", aktivna: false, opis: "Ispočetka") { model.ponistiPostavljanje() }
                .disabled(p.drzave.isEmpty).opacity(p.drzave.isEmpty ? 0.4 : 1)
            if p.drzave.count == Pravila.pocetnihDrzava && model.zaPostavljanje > 0 {
                Button("Automatski") { model.rasporediPostavljanjeSam() }.buttonStyle(BeloDugme())
            } else {
                let spremno = p.drzave.count == Pravila.pocetnihDrzava && model.zaPostavljanje <= 0
                Button("Kreni") { model.zavrsiPostavljanje() }.buttonStyle(BeloDugme()).disabled(!spremno).opacity(spremno ? 1 : 0.4)
            }
        } else if model.covekNaPotezu && model.stanje.faza == .raspored {
            savetDugme("Šta da radim? Savet za raspored")
            Button("Automatski") { model.rasporediSam() }.buttonStyle(BeloDugme())
        } else if model.covekNaPotezu && model.stanje.faza == .napad {
            if !model.stanje.utvrdjeno {
                ikonicaRadnje(model.utvrdjivanje ? "xmark" : "arrow.left.arrow.right", aktivna: model.utvrdjivanje, opis: model.utvrdjivanje ? "Odustani od marša" : "Marš: prebaci vojsku do 3 koraka") { model.prekidacUtvrdjivanja() }
            }
            ikonicaRadnje(model.biraPohod ? "xmark" : "scope", aktivna: model.biraPohod || model.mojPohod != nil,
                          opis: model.mojPohod.map { r in "Pohod: \(Mapa.regioni.first { $0.id == r }?.ime ?? r)" } ?? (model.biraPohod ? "Odustani od pohoda" : "Pohod: najavi region koji osvajaš")) { model.prekidacPohoda() }
                .disabled(model.mojPohod != nil)
            savetDugme("Šta da radim? Predlog najboljeg napada, jednom po potezu")
            Button { model.krajPoteza() } label: { Text("Kraj").lineLimit(1) }.buttonStyle(BeloDugme()).layoutPriority(1).accessibilityLabel("Kraj poteza")
        }
    }

    private func savetDugme(_ opis: String) -> some View {
        ikonicaRadnje("lightbulb", aktivna: false, opis: opis) { model.savet() }
            .disabled(!model.mozeSavet).opacity(model.mozeSavet ? 1 : 0.4)
    }

    @ViewBuilder private var pitanje: some View {
        if let o = model.otvoreno {
            ScrollView {
                    VStack(spacing: 18) {
                        PitanjeKartica(
                            oznaka: oznaka(o),
                            prikaz: o.prikaz,
                            sekundi: Pravila.sekundiPoPitanju + dodatno,
                            dodatak: o.rival.map { "Rival je odgovorio \($0.tacan ? "tačno" : "netačno") za \(String(format: "%.1f", locale: .srpski, Double($0.ms) / 1000)) s" },
                            eliminisani: eliminisani,
                            boja: Color(hex: 0x16503C)
                        ) { izabran, ms in eliminisani = []; dodatno = 0; model.odgovoreno(izabran, ms: ms) }
                        .id(o.id)
                        PomociTraka(iskoriscena: Binding(get: { model.pomocIskoriscena }, set: { model.pomocIskoriscena = $0 }),
                                    polaPola: { eliminisani = Set((0..<4).filter { $0 != o.prikaz.tacan }.shuffled().prefix(2)) },
                                    nagovestaj: { if let i = (0..<4).filter({ $0 != o.prikaz.tacan && !eliminisani.contains($0) }).randomElement() { eliminisani.insert(i) } },
                                    vreme: { dodatno += 10 },
                                    preskok: { eliminisani = []; dodatno = 0; model.zameniPitanje() },
                                    tamno: true, napomena: false)
                        Text(model.pomocIskoriscena ? "Pomoć je iskorišćena u ovoj partiji." : "Jedna pomoć po partiji, iz dnevnog fonda.")
                            .font(.tekst(13, .semibold)).foregroundStyle(.white)
                    }
                    .padding(16)
            }
            .scrollBounceBehavior(.basedOnSize)
            .ekranPitanja(bezTrake: true, osnova: Color(hex: 0x16503C))
            .transition(.opacity)
        }
    }

    /// Pre bitke: iz koje države, šta (prazno polje ili igrač), pod kojim uslovom i šta se rizikuje.
    private func panelNapada(_ izvor: String, _ meta: String) -> some View {
        let s = model.stanje
        let mojaVojska = s.oblasti[izvor]?.vojske ?? 0
        let cilj = s.oblasti[meta]
        let vlasnik = s.igraci.first { $0.tim == cilj?.vlasnik }
        let uslov = s.uslovBitke(meta)
        let ja = s.igraci.first { $0.tim == s.trenutni.tim }
        let ulozi = vlasnik.map { v in !v.covek && !v.id.hasPrefix("u:") && s.ultimatumKrug?[s.trenutni.tim] != s.krug && s.snaga(v.tim) < s.snaga(s.trenutni.tim) } ?? false
        return ZStack {
            Color.bojaBitke(vlasnik?.boja).ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    KrugDugme(ikonica: "xmark", opis: "Odustani od napada") { withAnimation { model.odustaniOdMete() } }
                    Spacer()
                    Text(vlasnik.map { "Drži \($0.ime)" } ?? "Prazno polje").font(.tekst(16, .semibold))
                }
                .padding(.horizontal, 12)
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Napadaš").font(.tekst(17, .semibold))
                            Text(Mapa.oblast(meta).ime).font(.naslov(50)).tracking(-2).lineLimit(2).minimumScaleFactor(0.6)
                        }
                        // Dve zanimljivosti; glavni grad je najmanje zanimljiv, pa ide poslednji.
                        ForEach((Cinjenice.sve[meta] ?? []).sorted { !$0.hasPrefix("Glavni grad") && $1.hasPrefix("Glavni grad") }.prefix(2), id: \.self) { c in
                            Text(c).font(.tekst(17)).fixedSize(horizontal: false, vertical: true)
                        }
                        Silueta(oblast: meta).fill(.black.opacity(0.2)).frame(maxWidth: .infinity).frame(height: 180).accessibilityHidden(true)
                        OdnosSnaga(moj: ja?.vojska, moje: mojaVojska, rival: vlasnik?.vojska, rivalIme: vlasnik?.ime, njihove: cilj?.vojske ?? 0,
                                   prednost: vlasnik == nil ? 0 : s.pomakBitke(odakle: izvor, kuda: meta))
                        VStack(alignment: .leading, spacing: 10) {
                            podatak("arrow.up.right", "Napadaš iz: \(Mapa.oblast(izvor).ime)")
                            podatak(vlasnik == nil ? "questionmark" : "timer", vlasnik == nil
                                    ? "\(uslov.pitanja == 1 ? "Jedno pitanje" : "\(uslov.pitanja) pitanja"), \(uslov.sekundi) s. \(mojaVojska - 1 >= Pravila.vojskiBezGubitkaNaNeutralnoj ? "Vojska ti je jaka: greška ti ne odnosi ništa." : "Ako pogrešiš, gubiš vojsku, a država ostaje prazna.")"
                                    : "\(uslov.pitanja) pitanja po \(uslov.sekundi) s. Ako izgubiš, \(vlasnik!.ime) uzima državu \(Mapa.oblast(izvor).ime).")
                            if let o = s.odbranaMete(meta) { podatak(o.ikonica, "Odbrana: \(o.naziv)") }
                            if let t = Teren.opis(odakle: izvor, kuda: meta) { podatak("mountain.2.fill", t) }
                            if let c = Cudo.za(meta) { podatak("star.fill", "Čudo sveta: \(c.naziv). \(c.opis)") }
                        }
                        if let v = vlasnik {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Ulog").font(.tekst(17, .bold))
                                PodvuceniIzbor(izbor: Binding(get: { model.ulog }, set: { model.ulog = $0 }), opcije: [(0, "Bez uloga"), (1, "+1"), (2, "+2")])
                                    .environment(\.colorScheme, .dark)
                                if model.ulog > 0 {
                                    Text("Pobeda: \(v.ime) gubi još \(model.ulog), osvojena država dobija \(model.ulog). Poraz: ti gubiš još \(model.ulog).").font(.tekst(14))
                                }
                            }
                            if ulozi {
                                Button { model.ultimatum(meta) } label: {
                                    Text("Ultimatum: predaj \(Mapa.oblast(meta).ime)").font(.tekst(16, .bold)).multilineTextAlignment(.center)
                                        .padding(.horizontal, 12).frame(maxWidth: .infinity, minHeight: 50)
                                        .background(.black.opacity(0.22), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                                }
                                .buttonStyle(BezPrigusenja())
                            }
                        }
                    }
                    .padding(.horizontal, 20).padding(.bottom, 16)
                }
                .scrollBounceBehavior(.basedOnSize)
                Button("Napadni") { model.napadni() }.buttonStyle(BeloDugme()).padding(.horizontal, 16).padding(.vertical, 8)
            }
            .foregroundStyle(.white)
        }
        .environment(\.colorScheme, .dark)
        .statusBarHidden()
        .accessibilityAddTraits(.isModal)
    }

    private func podatak(_ ikonica: String, _ tekst: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Image(systemName: ikonica).font(.system(size: 16, weight: .bold)).frame(width: 22)
            Text(tekst).font(.tekst(16)).fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }

    private func ikonicaRadnje(_ ikonica: String, aktivna: Bool, opis: String, radnja: @escaping () -> Void) -> some View {
        Button(action: radnja) {
            Image(systemName: ikonica).font(.system(size: 20, weight: .bold)).foregroundStyle(aktivna ? Color.tinta : .white)
                .frame(width: 54, height: 54)
                .background(aktivna ? Color.zuta : .black.opacity(0.24), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
        }
        .buttonStyle(BezPrigusenja())
        .accessibilityLabel(opis)
    }

    private func oznaka(_ o: OsvajanjeModel.Otvoreno) -> String { "Snabdevanje" }

    /// Savet sa sijalice: samo kaže šta (tekst + strelica na mapi); igrač dodiruje i igra sam.
    /// Pauza (samo sa botovima): sve stoji, sat poteza i botovi čekaju.
    private var pauzaList: some View {
        ZStack {
            Color.senka.opacity(0.85).ignoresSafeArea()
            VStack(spacing: 14) {
                Image(systemName: "pause.circle.fill").font(.system(size: 54, weight: .bold)).foregroundStyle(Color.zuta)
                Naslov(tekst: "Pauza", velicina: 34)
                Text("Krug \(model.stanje.krug) od \(model.stanje.ukupnoKrugova). Botovi i sat čekaju dok ne nastaviš.")
                    .font(.tekst(15, .semibold)).foregroundStyle(Color.sivaTekst).multilineTextAlignment(.center)
                Button("Nastavi") { model.nastaviPartiju() }.buttonStyle(.primarno)
                Button("Izađi, partija se čuva") { zatvori() }.buttonStyle(.sekundarno)
            }
            .padding(24).frame(maxWidth: 420).pop(radijus: 26).padding(20)
        }
        .transition(.opacity)
    }

    @ViewBuilder private var baner: some View {
        if let krug = banerKruga {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("Krug \(krug)").font(.naslov(46)).tracking(-1.8)
                Text("od \(model.stanje.ukupnoKrugova)").font(.tekst(19, .semibold))
            }
            .foregroundStyle(Color.tinta)
            .frame(maxWidth: .infinity).padding(.vertical, 18)
            .background(Color.zuta)
            .transition(.asymmetric(insertion: .move(edge: .leading), removal: .move(edge: .trailing)))
            .allowsHitTesting(false)
            .accessibilityLabel("Krug \(krug) od \(model.stanje.ukupnoKrugova)")
        }
    }

    @ViewBuilder private var kraj: some View {
        if model.stanje.faza == .kraj {
            let st = model.stanje
            let poredak = st.poredak
            let pobednik = st.pobednik.flatMap { t in st.igraci.first { $0.tim == t } } ?? poredak[0].igrac
            ZStack(alignment: .top) {
                Color.krem.ignoresSafeArea()
                Color(hex: 0xF7F3E6).frame(height: 300).ignoresSafeArea(edges: .top)
                ScrollView {
                    VStack(spacing: 0) {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                // Vlasnik 03.11: posle partije igrač ide na početak, ne korak nazad (u čekaonicu).
                                KrugDugme(ikonica: "xmark", opis: "Početak") { zatvori(); NotificationCenter.default.post(name: .naPocetak, object: nil) }
                                Spacer()
                                if model.istorija.count > 2 {
                                    KrugDugme(ikonica: "play.fill", opis: "Pogledaj kako se svet menjao") { reprodukcija = true }
                                }
                                if let ja = st.igraci.first(where: \.covek) {
                                    PodeliRezultat(igra: "Osvajač", naslov: pobednik.covek ? "Svet je moj!" : "Osvajač",
                                                   veliko: "\(st.oblastiIgraca(ja.id).count) \(Jezik.oblik(st.oblastiIgraca(ja.id).count, "država", "države", "država"))", detalji: ["\(st.poeni(ja.id)) \(Jezik.poena(st.poeni(ja.id)))"],
                                                   ilustracija: "Korica_osvajanje", boja: .teal, objava: ("osvajanje", st.poeni(ja.id)))
                                }
                            }
                            .padding(.horizontal, -8)
                            Text(pobednik.covek ? "Pobeda!" : "Pobeđuje \(pobednik.ime)").font(.naslov(54)).tracking(-2.2).lineLimit(2).minimumScaleFactor(0.6)
                            Text(st.pobednik.map { "Misija je ispunjena: \(st.tekstMisije(st.misije[$0]))" } ?? "Najviše poena posle \(st.ukupnoKrugova) krugova.")
                                .font(.tekst(17)).fixedSize(horizontal: false, vertical: true)
                            MapaKraja(stanje: st).padding(.horizontal, -20).padding(.vertical, 10)
                        }
                        .padding(.horizontal, 20)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .modifier(SvetlaTema(ukljuceno: true))
                        .background(Color(hex: 0xF7F3E6))
                        VStack(spacing: 14) {
                            ForEach(Array(poredak.enumerated()), id: \.offset) { i, red in
                                let drzave = st.oblastiIgraca(red.igrac.id)
                                let vojske = drzave.reduce(0) { $0 + (st.oblasti[$1]?.vojske ?? 0) }
                                let (tacnih, bitaka) = (st.tacnih[red.igrac.tim] ?? 0, st.pobedaBitaka?[red.igrac.tim] ?? 0)
                                HStack(spacing: 12) {
                                    Text("\(i + 1)").font(.tekst(17, .semibold)).foregroundStyle(Color.sivaTekst).frame(width: 18)
                                    likIgraca(red.igrac, 48).overlay(Circle().stroke(Color(hex: red.igrac.boja), lineWidth: 3))
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(red.igrac.ime).font(.tekst(17, .bold)).lineLimit(1)
                                        Text("\(red.igrac.vojska.map { "\($0.naziv), " } ?? "")država \(drzave.count), vojski \(vojske), tačnih \(tacnih), bitaka \(bitaka)")
                                            .font(.tekst(14)).foregroundStyle(Color.sivaTekst).lineLimit(2)
                                    }
                                    Spacer(minLength: 4)
                                    VStack(alignment: .trailing, spacing: 1) {
                                        Text("\(red.poeni)").font(.naslov(20)).monospacedDigit()
                                        if red.igrac.covek, let xp = zaradjenoXp { Text("+\(xp) XP").font(.tekst(14, .bold)).foregroundStyle(Color.teal) }
                                    }
                                }
                                .accessibilityElement(children: .combine)
                            }
                            Text("XP po mestu: 1. +150, 2. +80, 3. +40, ostali +20").font(.tekst(14)).foregroundStyle(Color.sivaTekst).padding(.top, 6)
                        }
                        .foregroundStyle(Color.mastilo)
                        .padding(20)
                    }
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            .safeAreaInset(edge: .bottom) {
                // Vlasnik 04.11: nova partija počinje podešavanjem (uvod), ne istom igrom.
                Button("Igraj ponovo") {
                    zaradjenoXp = nil
                    zatvori()
                    NotificationCenter.default.post(name: .novaPartijaOsvajanja, object: nil)
                }
                .buttonStyle(.primarno).padding(.horizontal, 16).padding(.vertical, 8).background(Color.krem)
            }
            .overlay { if pobednik.covek || st.strana(pobednik.tim) == model.mojTim.map({ st.strana($0) }) { Konfete().ignoresSafeArea() } }
            .overlay { if reprodukcija { ReprodukcijaView(istorija: model.istorija, stanje: st) { reprodukcija = false } } }
        }
    }

    /// Misija ispunjena (moja ili rivalova): jasno, na sredini, igra stoji dok igrač ne pritisne „Razumem”.
    private func obavestenjeMisije(_ o: OsvajanjeModel.ObavestenjeMisije) -> some View {
        ZStack {
            Color.senka.opacity(0.55).ignoresSafeArea().onTapGesture { withAnimation { model.zatvoriObavestenjeMisije() } }
            VStack(spacing: 14) {
                Image(systemName: o.moja ? "flag.checkered" : "exclamationmark.triangle.fill")
                    .font(.system(size: 34, weight: .bold)).foregroundStyle(o.moja ? Color.tinta : .white)
                    .frame(width: 72, height: 72).background(o.moja ? Color.zuta : Color.crvena, in: Circle())
                Naslov(tekst: o.moja ? "Misija ispunjena!" : "\(o.ime) ispunjava misiju!", velicina: 26).multilineTextAlignment(.center)
                Text(o.tekst).font(.tekst(15, .semibold)).foregroundStyle(Color.sivaTekst).multilineTextAlignment(.center)
                Text(o.moja
                     ? "Pobeda nije još gotova: zadrži ove države dok tvoj tim ponovo ne dođe na red. Rivali će sada pokušati da ti ih preotmu."
                     : "Ako zadrži ove države do svog sledećeg poteza, pobeđuje. Napadni njegove države i pokvari mu misiju.")
                    .font(.tekst(16, .semibold)).foregroundStyle(Color.mastilo).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                Button("Razumem") { withAnimation { model.zatvoriObavestenjeMisije() } }.buttonStyle(.primarno)
            }
            .padding(22).frame(maxWidth: 380)
            .background(Color.kartica, in: RoundedRectangle(cornerRadius: 26))
            .padding(24)
            .accessibilityElement(children: .contain).accessibilityAddTraits(.isModal)
        }
        .transition(.opacity)
    }

    /// Brza poruka igraču i predlog saveza (bot odgovara odmah).
    private func porukaList(_ p: Igrac) -> some View {
        DonjiList(zatvori: { porukaZa = nil }) {
            VStack(alignment: .leading, spacing: 12) {
                Oznaka(tekst: p.vojska?.naziv ?? "Rival", boja: Color(hex: p.boja))
                Naslov(tekst: p.ime, velicina: 28)
                if let v = p.vojska { MociVojske(vojska: v) }
                if let t = model.mojTim, model.stanje.uSavezu(t, p.tim), !model.mojeKarte.isEmpty {
                    Text("Razmeni kartu: daješ jednu, \(p.ime) vraća jednu koju nemaš.").font(.tekst(13)).foregroundStyle(Color.sivaTekst)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(Array(Set(model.mojeKarte)).sorted { $0.rawValue < $1.rawValue }) { k in
                                Button { model.razmeniKartu(k, sa: p); porukaZa = nil } label: {
                                    Label("Daj \(k.naziv)", systemImage: k.ikonica).font(.tekst(13, .bold)).foregroundStyle(Color.tinta)
                                        .padding(.horizontal, 12).frame(height: 40).background(Color.zuta, in: RoundedRectangle(cornerRadius: 12))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                if model.stanje.jeIzdajnik(p.tim) {
                    Label("\(p.ime) izdaje saveznika.", systemImage: "hand.raised.slash.fill").font(.tekst(13, .bold)).foregroundStyle(Color.crvena)
                }
                if let t = model.mojTim, model.stanje.uSavezu(t, p.tim) {
                    Button { model.posaljiPomoc(za: p); porukaZa = nil } label: {
                        Label("Pošalji \(Pravila.vojskiPomociSavezniku) vojske na granicu", systemImage: "arrow.right.circle.fill")
                            .font(.tekst(15, .bold)).foregroundStyle(Color.tinta).frame(maxWidth: .infinity).frame(height: 48)
                            .background(Color.zuta, in: RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                    .disabled(model.stanje.putPomoci(od: t, za: p.tim) == nil || !model.covekNaPotezu)
                    .accessibilityHint("Jednom po krugu, sa tvoje države sa bar tri vojske")
                }
                if let t = model.mojTim, model.stanje.uSavezu(t, p.tim) {
                    let kraj = model.stanje.savezi?[Stanje.kljucSaveza(t, p.tim)] ?? 0
                    Label(kraj >= Stanje.savezDoKraja ? "Saveznici ste: ne napadate se, pomažete jedan drugom i pobeđujete zajedno."
                                                       : "Savez je raskinut i važi do kraja ovog kruga.",
                          systemImage: "link").font(.tekst(14, .bold)).foregroundStyle(Color.teal)
                    savezRadnje(t, p, doKraja: kraj >= Stanje.savezDoKraja)
                } else if model.stanje.mozeSavez {
                    Text("Jedan saveznik, do kraja igre: ne napadate se i pobeđujete zajedno. Savez može da se raskine ili izda (izdaja: bez karata i bez moći dva kruga).")
                        .font(.tekst(13)).foregroundStyle(Color.sivaTekst).fixedSize(horizontal: false, vertical: true)
                }
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                    // Savez ima smisla tek sa bar tri strane; u dvoje bi niko nikog ne bi napadao.
                    ForEach(BrzaPoruka.ponuda.filter { $0 != "Savez?" || model.stanje.mozeSavez }, id: \.self) { t in
                        Button { model.posaljiPoruku(t, za: p); porukaZa = nil } label: {
                            Text(t).font(.tekst(15, .bold)).foregroundStyle(t == "Savez?" ? Color.tinta : Color.mastilo).frame(maxWidth: .infinity).frame(height: 48)
                                .background(t == "Savez?" ? Color.zuta : Color.kartica, in: RoundedRectangle(cornerRadius: 14))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func zavrsiObilazak() { obilazak = nil; obilazakGotov = true }

    /// Moj saveznik (jedan, do kraja igre), ako ga imam.
    private var mojSaveznik: Igrac? {
        guard let t = model.mojTim else { return nil }
        return model.stanje.igraci.first { $0.kapiten && !$0.ispao && model.stanje.uSavezu(t, $0.tim) }
    }

    /// Dugme Savez gore: pravila saveza i predlog svakom rivalu (bot odgovara odmah).
    private var savezPredlog: some View {
        DonjiList(zatvori: { savezList = false }) {
            VStack(alignment: .leading, spacing: 12) {
                Naslov(tekst: "Savez", velicina: 28)
                VStack(alignment: .leading, spacing: 6) {
                    Label("Jedan saveznik do kraja igre: ne napadate se i pobeđujete zajedno.", systemImage: "link")
                    Label("Šaljete jedan drugom vojsku, tražite pomoć i do \(Pravila.zamenaMisijaDoKruga). kruga menjate misije.", systemImage: "arrow.left.arrow.right")
                    Label("Savez možeš diplomatski da raskineš na svom potezu.", systemImage: "hand.wave")
                    Label("Napad na saveznika je izdaja: gubiš sve karte, dva kruga nemaš moći ni pomoć, i to ostaje na profilu.", systemImage: "hand.raised.slash.fill")
                }
                .font(.tekst(13, .semibold)).foregroundStyle(Color.mastilo).fixedSize(horizontal: false, vertical: true)
                Text("Kome predlažeš savez?").font(.tekst(15, .bold)).padding(.top, 4)
                ForEach(model.stanje.igraci.filter { !$0.covek && $0.kapiten && !$0.ispao && $0.tim != model.mojTim }, id: \.id) { p in
                    Button { model.posaljiPoruku("Savez?", za: p); savezList = false } label: {
                        HStack(spacing: 12) {
                            RoundedRectangle(cornerRadius: 6).fill(Color(hex: p.boja)).frame(width: 22, height: 22)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(p.ime).font(.tekst(16, .bold))
                                Text("\(model.stanje.oblastiIgraca(p.id).count) država\(model.stanje.jeIzdajnik(p.tim) ? ", izdajnik" : "")")
                                    .font(.tekst(12)).foregroundStyle(model.stanje.jeIzdajnik(p.tim) ? Color.crvena : Color.sivaTekst)
                            }
                            Spacer()
                            Image(systemName: "link.badge.plus").font(.system(size: 16, weight: .bold))
                        }
                        .foregroundStyle(Color.mastilo).padding(12)
                        .background(Color.kartica, in: RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Predloži savez: \(p.ime)")
                }
            }
        }
    }

    /// Radnje sa saveznikom: pomoć (tražim), zamena misije (do 5. kruga), diplomatski raskid.
    @ViewBuilder private func savezRadnje(_ t: String, _ p: Igrac, doKraja: Bool) -> some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                dugmeSaveza("Traži pomoć", "hand.raised.fill") { model.traziPomoc(od: p); porukaZa = nil }
                if model.stanje.krug <= Pravila.zamenaMisijaDoKruga, model.stanje.misije[t] != nil {
                    dugmeSaveza("Zameni misiju", "arrow.left.arrow.right") { model.zameniMisiju(sa: p); porukaZa = nil }
                }
            }
            if doKraja {
                dugmeSaveza("Raskini savez", "link.badge.plus", opasno: true) { model.raskiniSavez(); porukaZa = nil }
            }
            if model.stanje.podKaznom(t) {
                Label("Kazna za izdaju: bez moći vojske i pomoći do kraja \(model.stanje.kaznaIzdaje?[t] ?? 0). kruga.", systemImage: "hand.raised.slash.fill")
                    .font(.tekst(13, .bold)).foregroundStyle(Color.crvena)
            }
        }
    }

    private func dugmeSaveza(_ naziv: String, _ ikonica: String, opasno: Bool = false, radnja: @escaping () -> Void) -> some View {
        Button(action: radnja) {
            Label(naziv, systemImage: ikonica).font(.tekst(14, .bold)).foregroundStyle(opasno ? Color.crvena : Color.mastilo)
                .frame(maxWidth: .infinity).frame(height: 46)
                .background(Color.kartica, in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(opasno ? Color.crvena : Color.mastilo, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
    }

    private func misijaList(_ tim: String) -> some View {
        DonjiList(zatvori: { misija = false }) {
            VStack(alignment: .leading, spacing: 12) {
                Oznaka(tekst: "Tajna misija, vidi je samo tvoj tim", boja: .roze)
                Naslov(tekst: model.stanje.tekstMisije(model.stanje.misije[tim]), velicina: 26)
                if let meta = model.stanje.metaMisije[tim], let ime = model.stanje.igraci.first(where: { $0.tim == meta })?.ime {
                    Text("Meta: \(ime)").font(.tekst(15, .bold))
                }
                let n = model.stanje.napredakMisije(tim)
                GeometryReader { g in
                    RoundedRectangle(cornerRadius: 6).fill(Color.udubljeno)
                        .overlay(alignment: .leading) { RoundedRectangle(cornerRadius: 6).fill(Color.teal).frame(width: g.size.width * n) }
                }
                .frame(height: 12)
                Text("Ispunjeno \(Int(n * 100))%. Ispuni misiju i drži je do svog sledećeg poteza: pobeđuješ; inače posle poslednjeg kruga pobeđuje najviše poena.")
                    .font(.tekst(14)).foregroundStyle(Color.sivaTekst)
                Text("Kontinenti").font(.tekst(15, .bold)).padding(.top, 4)
                ForEach(Kontinenti.svi, id: \.id) { k in
                    let drzi = model.stanje.igraci.first { model.stanje.drziKontinent($0.tim, k.id) }
                    HStack {
                        Text(k.ime).font(.tekst(14, .semibold))
                        Spacer()
                        if let d = drzi {
                            Text(d.ime).font(.tekst(13, .bold)).foregroundStyle(Color(hex: d.boja))
                            if let o = model.stanje.odbrane[k.id] { Image(systemName: o.ikonica).accessibilityLabel(o.naziv) }
                        } else {
                            Text("niko ceo").font(.tekst(13)).foregroundStyle(Color.sivaTekst)
                        }
                    }
                }
                Text("Čuda sveta").font(.tekst(15, .bold)).padding(.top, 4)
                ForEach(Cudo.sva.filter { model.stanje.oblasti[$0.oblast] != nil }, id: \.oblast) { c in
                    let drzi = model.stanje.igraci.first { $0.tim == model.stanje.oblasti[c.oblast]?.vlasnik }
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "star.fill").font(.system(size: 12)).foregroundStyle(Color.zuta).padding(.top, 2)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("\(c.naziv), \(Mapa.oblast(c.oblast).ime)").font(.tekst(14, .semibold))
                            Text(c.opis).font(.tekst(12)).foregroundStyle(Color.sivaTekst)
                        }
                        Spacer()
                        Text(drzi?.ime ?? "slobodno").font(.tekst(13, .bold)).foregroundStyle(drzi.map { Color(hex: $0.boja) } ?? Color.sivaTekst)
                    }
                }
                Button("Važi") { misija = false }.buttonStyle(.primarno)
            }
        }
    }

    private func odbranaList(_ k: Kontinent) -> some View {
        DonjiList(zatvori: { odbranaZa = nil }) {
            VStack(alignment: .leading, spacing: 10) {
                Naslov(tekst: "Odbrana: \(k.ime)", velicina: 26)
                Text("Važi dok držiš ceo kontinent. Menja se najviše jednom po krugu, na tvom potezu. Cena se plaća vojskama iz pojačanja svakog kruga.")
                    .font(.tekst(13)).foregroundStyle(Color.sivaTekst)
                ForEach(Odbrana.allCases) { o in
                    Button { model.postaviOdbranu(k.id, o); odbranaZa = nil } label: {
                        HStack(spacing: 12) {
                            Image(systemName: o.ikonica).font(.system(size: 17, weight: .bold)).frame(width: 40, height: 40)
                                .background(Color.udubljeno, in: RoundedRectangle(cornerRadius: 12))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(o.naziv).font(.tekst(15, .bold))
                                Text(o.opis).font(.tekst(12)).foregroundStyle(Color.sivaTekst)
                            }
                            Spacer()
                            Text(o.cena == 0 ? "besplatno" : "\(o.cena) vojske/krug").font(.tekst(12, .bold))
                        }
                        .foregroundStyle(Color.mastilo).padding(10)
                        .background(Color.kartica, in: RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var tezina: Tezina {
        Tezina.allCases.first { $0.tacnost == model.stanje.tacnostBota } ?? .normalno
    }
}
