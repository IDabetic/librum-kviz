import SwiftUI

/// Mafija na telefonu svakog igrača. Noć je teget, dan breskva, presuda cigla; uloga se vidi samo dok držiš prst.
struct MafijaView: View {
    let soba: SobaDrustva<Mafija>
    @State private var gleda = false
    @State private var izabran: Int?
    @State private var poslato = ""

    private var j: Mafija.Javno { soba.javno! }
    private var t: Mafija.Tajno? { soba.tajno }
    private var ziv: Bool { j.zivi.contains(soba.mojeMesto) }
    private var noc: Bool { j.korak == .noc }

    private var pozadina: Color {
        switch j.korak {
        case .noc: .ljubicasta
        case .uloge: Color(hex: 0x16503C)
        case .jutro, .razgovor: .narandzasta
        case .glasanje: .zuta
        case .presuda: Color(hex: 0xD2441F)
        case .kraj: j.pobedila == .mafija ? .bordo : Color(hex: 0x1B7A5A)
        }
    }
    private var slova: Color { pozadina.slova }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                if let r = j.rok, [.noc, .razgovor, .glasanje].contains(j.korak) {
                    TimelineView(.periodic(from: .now, by: 1)) { v in
                        let s = max(0, Int(r.timeIntervalSince(v.date).rounded(.up)))
                        Text(s >= 60 ? "\(s / 60):\(String(format: "%02d", s % 60))" : "\(s)").font(.naslov(26)).monospacedDigit()
                    }
                }
            }
            .frame(height: 44).padding(.horizontal, 18)
            sadrzaj
        }
        .foregroundStyle(slova)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(GradCrtez(nebo: pozadina, noc: noc, sunce: j.korak == .jutro || j.korak == .razgovor, seme: j.dan).ignoresSafeArea())
        .environment(\.colorScheme, slova == .white ? .dark : .light)
        .animation(.easeInOut(duration: 0.5), value: j.korak)
        .onChange(of: j.faza) { _, _ in
            izabran = nil; gleda = false
            Zvuk.pusti(j.korak == .jutro && j.ispao != nil ? .uzbuna : j.korak == .kraj ? .pobeda : .noviKrug, jacina: 0.4)
        }
        .sensoryFeedback(.impact, trigger: j.faza)
    }

    @ViewBuilder private var sadrzaj: some View {
        switch j.korak {
        case .uloge: ulogeEkran
        case .noc:
            izborEkran(ziv ? nocNaslov : "Noć", ziv ? nocOpis : "Za tebe je kraj. Gledaj i ćuti.", dugme: "Potvrdi", mete: j.zivi.filter(mozeNocu))
        case .glasanje:
            glasanje
        case .jutro: vest(j.ispao.map { $0 == soba.mojeMesto ? "Noć je odnela tebe." : "\(soba.ime($0)) ne dočekuje jutro." } ?? "Svi su dočekali jutro.", j.ispao, j.ispao == nil ? "Doktor je bio brži, ili mafija nije pogodila." : "Uloga ostaje tajna do kraja.")
        case .razgovor: razgovor
        case .presuda: presuda
        case .kraj: kraj
        }
    }

    // MARK: Uloge

    static func naziv(_ u: Mafija.Uloga) -> String { switch u { case .mafija: "Mafija"; case .doktor: "Doktor"; case .inspektor: "Inspektor"; case .gradjanin: "Građanin" } }
    private static func ikonica(_ u: Mafija.Uloga) -> String { switch u { case .mafija: "theatermasks.fill"; case .doktor: "cross.case.fill"; case .inspektor: "magnifyingglass"; case .gradjanin: "house.fill" } }
    private static func boja(_ u: Mafija.Uloga) -> Color { switch u { case .mafija: Color(hex: 0xD2441F); case .doktor: .nebo; case .inspektor: .zuta; case .gradjanin: Color(hex: 0xF7F3E6) } }
    private static func zadatak(_ u: Mafija.Uloga) -> String {
        switch u {
        case .mafija: "Noću biraš žrtvu. Danju glumiš građanina."
        case .doktor: "Noću spasavaš jednog igrača, možeš i sebe."
        case .inspektor: "Noću proveravaš jednog igrača."
        case .gradjanin: "Slušaj, pitaj i glasaj protiv mafije."
        }
    }

    private var ulogeEkran: some View {
        let spreman = j.spremni.contains(soba.mojeMesto)
        return VStack(spacing: 20) {
            Spacer(minLength: 0)
            kartaUloge
            Spacer(minLength: 0)
            Button(spreman ? "Čekam ostale, \(j.spremni.count) od \(j.zivi.count)" : "Zapamćeno") { posalji(PotezDrustva()) }
                .buttonStyle(.zuto).disabled(spreman)
        }
        .padding(18)
    }

    /// Karta je okrenuta naličjem; lice se vidi samo dok je prst na njoj, jer drugi sede pored.
    private var kartaUloge: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 26, style: .continuous).fill(gleda ? Self.boja(t?.uloga ?? .gradjanin) : Color(hex: 0x0B0B0C))
            if gleda, let t {
                VStack(spacing: 14) {
                    Image(systemName: Self.ikonica(t.uloga)).font(.system(size: 76, weight: .bold)).frame(height: 96)
                    Text(Self.naziv(t.uloga)).font(.naslov(40))
                    Text(Self.zadatak(t.uloga)).font(.tekst(17, .semibold)).multilineTextAlignment(.center)
                    if !t.saucesnici.isEmpty { Text("Sa tobom: " + t.saucesnici.map(soba.ime).joined(separator: ", ")).font(.tekst(17, .bold)) }
                }
                .foregroundStyle(Self.boja(t.uloga).slova).padding(22)
            } else {
                VStack(spacing: 16) {
                    Image(systemName: "hand.tap.fill").font(.system(size: 54, weight: .bold))
                    Text("Drži prst da vidiš ulogu").font(.tekst(18, .bold))
                }
                .foregroundStyle(.white)
            }
        }
        .frame(maxWidth: 280, maxHeight: 400)
        .contentShape(Rectangle())
        .onLongPressGesture(minimumDuration: 60, maximumDistance: 400) {} onPressingChanged: { gleda = $0 }
        .sensoryFeedback(.selection, trigger: gleda)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(gleda ? "\(Self.naziv(t?.uloga ?? .gradjanin)). \(Self.zadatak(t?.uloga ?? .gradjanin))" : "Tvoja uloga, skrivena")
        .accessibilityAction(named: "Pročitaj ulogu") { gleda.toggle() }
    }

    // MARK: Noć

    private var nocNaslov: String { switch t?.uloga { case .mafija: "Koga sklanjate?"; case .doktor: "Koga spasavaš?"; case .inspektor: "Koga proveravaš?"; default: "Ko ti je sumnjiv?" } }
    private var nocOpis: String {
        if t?.uloga == .inspektor, let p = t?.provere, !p.isEmpty { return p.sorted { $0.key < $1.key }.map { "\(soba.ime($0.key)): \($0.value ? "mafija" : "nije mafija")" }.joined(separator: ", ") }
        return t?.uloga == .gradjanin ? "Niko ne vidi tvoj izbor." : "Svi sada biraju, pa te telefon ne odaje."
    }
    private func mozeNocu(_ m: Int) -> Bool {
        guard ziv else { return true }
        return switch t?.uloga { case .mafija: m != soba.mojeMesto && t?.saucesnici.contains(m) != true; case .doktor: m != t?.zabranjen; default: m != soba.mojeMesto }
    }

    private func izborEkran(_ naslov: String, _ opis: String, dugme: String, mete: [Int]) -> some View {
        let odigrao = j.spremni.contains(soba.mojeMesto) || poslato == j.faza
        return VStack(alignment: .leading, spacing: 8) {
            Text(naslov).font(.naslov(38)).tracking(-1)
            Text(opis).font(.tekst(16, .semibold)).opacity(0.85).fixedSize(horizontal: false, vertical: true)
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 14) {
                    ForEach(mete, id: \.self) { m in
                        let on = (izabran ?? t?.mojIzbor) == m
                        // Mafija vidi za koga su njeni.
                        let nasi = t?.izbori.filter { $0.value == m && $0.key != soba.mojeMesto }.count ?? 0
                        Button { izabran = m } label: {
                            VStack(spacing: 8) {
                                AvatarSlika(avatar: soba.avatar(m), velicina: 72)
                                Text(soba.ime(m)).font(.tekst(15, .bold)).lineLimit(1).minimumScaleFactor(0.7)
                            }
                            .padding(.vertical, 12).frame(maxWidth: .infinity)
                            .foregroundStyle(on ? Color.tinta : slova)
                            .background(on ? Color.white : slova.opacity(0.1), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .overlay(alignment: .topTrailing) { if nasi > 0 { Image(systemName: "theatermasks.fill").foregroundStyle(on ? Color.tinta : slova).padding(8) } }
                        }
                        .buttonStyle(BezPrigusenja()).disabled(!ziv).accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                .padding(.vertical, 12)
            }
            .scrollBounceBehavior(.basedOnSize)
            if ziv {
                Button(odigrao && izabran == nil ? "Čekam ostale, \(j.spremni.count) od \(j.zivi.count)" : dugme) { if let izabran { posalji(PotezDrustva(meta: izabran)); self.izabran = nil } }
                    .buttonStyle(.primarno).disabled(izabran == nil)
            }
        }
        .padding(18)
    }

    // MARK: Dan

    private func vest(_ naslov: String, _ ko: Int?, _ opis: String) -> some View {
        VStack(spacing: 18) {
            Spacer()
            if let ko { AvatarSlika(avatar: soba.avatar(ko), velicina: 170).grayscale(1).opacity(0.75) } else { Image(systemName: "sun.max.fill").font(.system(size: 120, weight: .bold)) }
            Text(naslov).font(.naslov(36)).tracking(-1).multilineTextAlignment(.center)
            Text(opis).font(.tekst(17, .semibold)).multilineTextAlignment(.center)
            Spacer()
        }
        .padding(18)
    }

    /// Dodirni nekoga, pa reci šta misliš: ruka i rečenica se vide na svim telefonima.
    private var razgovor: some View {
        let hoce = j.spremni.contains(soba.mojeMesto)
        return VStack(alignment: .leading, spacing: 4) {
            Text("Dan \(j.dan). Ko laže?").font(.naslov(38)).tracking(-1.4).lineLimit(1).minimumScaleFactor(0.7)
            Text(ziv ? "Dodirni nekoga i uperi prst." : "Za tebe je kraj. Gledaj i ćuti.").font(.tekst(17, .semibold))
            StoMafije(soba: soba, zivi: j.zivi, ruke: j.prsti.map { .init(ko: $0.ko, koga: $0.koga) }, izabran: izabran, moze: { ziv && $0 != soba.mojeMesto }, dodir: { izabran = izabran == $0 ? nil : $0 }) {
                VStack(alignment: .leading, spacing: 9) {
                    ForEach(j.prsti.suffix(4), id: \.ko) { p in
                        HStack(spacing: 6) {
                            AvatarSlika(avatar: soba.avatar(p.ko), velicina: 26)
                            (Text(p.koga == soba.mojeMesto ? "Ti: " : soba.ime(p.koga) + " ").fontWeight(.heavy) + Text(p.koga == soba.mojeMesto ? ["lažeš", "nisi mafija", "nešto ćutiš"][p.rec.rawValue] : p.rec.tekst)).font(.system(size: 15, weight: .medium)).lineLimit(1).minimumScaleFactor(0.7)
                        }
                        .transition(.move(edge: .bottom).combined(with: .opacity)).accessibilityElement(children: .ignore).accessibilityLabel("\(soba.ime(p.ko)) kaže: \(soba.ime(p.koga)) \(p.rec.tekst)")
                    }
                }
                .animation(.easeOut(duration: 0.25), value: j.prsti)
            }
            Group {
                if let m = izabran, ziv {
                    HStack(spacing: 8) {
                        AvatarSlika(avatar: soba.avatar(m), velicina: 44)
                        ForEach(Mafija.Rec.allCases, id: \.self) { rec in
                            Button(rec.tekst.prefix(1).uppercased() + rec.tekst.dropFirst()) { posalji(PotezDrustva(meta: m, broj: rec.rawValue)); izabran = nil }
                                .buttonStyle(.zuto).controlSize(.small).lineLimit(1).minimumScaleFactor(0.7)
                        }
                    }
                } else if ziv {
                    Button(hoce ? "Hoće da glasa \(j.spremni.count) od \(j.zivi.count)" : "Hoću da glasamo") { posalji(PotezDrustva()) }.buttonStyle(.primarno).disabled(hoce)
                }
            }
            .frame(height: 56)
        }
        .padding(.horizontal, 18).padding(.bottom, 12)
    }

    /// Glasanje je javno: dodir je glas, a ruke i spisak na stolu pokazuju ko je za koga.
    private var glasanje: some View {
        let moj = j.glasovi[soba.mojeMesto]
        let mete = Dictionary(grouping: j.glasovi.filter { $0.value >= 0 }, by: \.value).mapValues { $0.map(\.key).sorted() }.sorted { ($0.value.count, $1.key) > ($1.value.count, $0.key) }
        return VStack(alignment: .leading, spacing: 4) {
            Text("Ko je mafija?").font(.naslov(38)).tracking(-1.4)
            Text(!ziv ? "Za tebe je kraj, ne glasaš." : moj == nil ? "Dodirni onoga za koga glasaš." : "Glasalo je \(j.glasovi.count) od \(j.zivi.count). Možeš da se predomisliš.").font(.tekst(17, .semibold))
            StoMafije(soba: soba, zivi: j.zivi, ruke: j.glasovi.filter { $0.value >= 0 }.sorted { $0.key < $1.key }.map { .init(ko: $0.key, koga: $0.value) }, izabran: moj, moze: { ziv && $0 != soba.mojeMesto }, dodir: { posalji(PotezDrustva(meta: $0)) }) {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(mete.prefix(3), id: \.key) { koga, ko in
                        HStack(spacing: 6) {
                            AvatarSlika(avatar: soba.avatar(koga), velicina: 38)
                            Image(systemName: "arrow.left").font(.system(size: 12, weight: .heavy))
                            HStack(spacing: -7) { ForEach(ko.prefix(6), id: \.self) { AvatarSlika(avatar: soba.avatar($0), velicina: 25).overlay(Circle().strokeBorder(.white, lineWidth: 1.5)) } }
                        }
                        .accessibilityElement(children: .ignore).accessibilityLabel("\(soba.ime(koga)), glasaju: \(ko.map(soba.ime).joined(separator: ", "))")
                    }
                }
                .animation(.spring(duration: 0.35), value: j.glasovi)
            }
            Group {
                if ziv { Button(moj == -1 ? "Ne glasaš" : "Ne glasam") { posalji(PotezDrustva(meta: -1)) }.buttonStyle(.primarno).disabled(moj == -1) }
            }
            .frame(height: 56)
        }
        .padding(.horizontal, 18).padding(.bottom, 12)
    }

    private var presuda: some View {
        VStack(spacing: 14) {
            Spacer()
            if let k = j.ispao {
                AvatarSlika(avatar: soba.avatar(k), velicina: 150)
                Text(k == soba.mojeMesto ? "Ispadaš" : "\(soba.ime(k)) ispada").font(.naslov(38)).tracking(-1).multilineTextAlignment(.center)
                if let u = j.uloge[k] { Label(Self.naziv(u), systemImage: Self.ikonica(u)).font(.naslov(26)) }
            } else { Text("Niko ne ispada.").font(.naslov(42)).tracking(-1); Text("Nema većine.").font(.tekst(18, .semibold)) }
            VStack(spacing: 6) {
                ForEach(j.glasovi.sorted { $0.key < $1.key }, id: \.key) { ko, koga in
                    HStack { Text(soba.ime(ko)); Image(systemName: "arrow.right").font(.system(size: 13, weight: .bold)); Text(koga < 0 ? "ne glasa" : soba.ime(koga)).fontWeight(.bold) }.font(.tekst(15))
                }
            }
            .padding(.top, 10)
            Spacer()
        }
        .padding(18)
    }

    private var kraj: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(j.pobedila == .mafija ? "Mafija je preuzela grad." : "Grad je pobedio!").font(.naslov(44)).tracking(-1.5).fixedSize(horizontal: false, vertical: true)
            ScrollView {
                VStack(spacing: 10) {
                    ForEach(soba.svaMesta, id: \.self) { m in
                        let u = j.uloge[m] ?? .gradjanin
                        HStack(spacing: 12) {
                            AvatarSlika(avatar: soba.avatar(m), velicina: 46).grayscale(j.zivi.contains(m) ? 0 : 1)
                            Text(soba.ime(m)).font(.tekst(17, .bold))
                            Spacer()
                            Image(systemName: Self.ikonica(u)).font(.system(size: 18, weight: .bold))
                            Text(Self.naziv(u)).font(.tekst(16, .semibold))
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
            if soba.domacin { Button("Igramo ponovo") { soba.zapocni() }.buttonStyle(.zuto) }
        }
        .padding(18)
    }

    private func posalji(_ p: PotezDrustva) { poslato = j.faza; soba.posalji(p, faza: j.faza); Zvuk.pusti(.izborDrzave, jacina: 0.3) }
}
