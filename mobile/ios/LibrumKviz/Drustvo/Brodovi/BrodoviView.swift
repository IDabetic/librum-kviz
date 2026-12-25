import SwiftUI

/// Otvoreno more preko celog ekrana: gore protivnikova voda na dodir, dole svoja flota i moći.
struct BrodoviView: View {
    let soba: SobaDrustva<Brodovi>
    @State private var flota: [Brodovi.Brod] = []
    @State private var vucem: (i: Int, pomak: CGSize)?
    @State private var cilj: Int?
    @State private var gledam: Int?
    @State private var oruzje: Brodovi.Oruzje?
    @State private var napad: Napad?
    /// Veliko more: tvoj cilj kad si na redu, a tvoje kad gađaju tebe. Menja se tek kad se napad završi.
    @State private var veliko: Int?
    @State private var trese = 0
    private struct Napad: Equatable { let kod: Int; let polja: [Int]; let oruzje: Brodovi.Oruzje?; let pocetak: Date; var skriva = true }

    private var j: Brodovi.Javno { soba.javno! }
    private var moj: Bool { j.korak == .gadjanje && j.naPotezu == soba.mojeMesto }
    private var protivnici: [Int] { soba.svaMesta.filter { $0 != soba.mojeMesto } }
    /// Dok gađa drugi, gleda se more koje on gađa.
    private var meta: Int {
        if let g = gledam, j.ziva.contains(g) { return g }
        return protivnici.first { j.ziva.contains($0) } ?? protivnici.first ?? soba.mojeMesto
    }

    var body: some View {
        VStack(spacing: 0) {
            switch j.korak {
            case .postavljanje: postavljanje
            case .gadjanje: gadjanje
            case .kraj: kraj
            }
        }
        .foregroundStyle(Color.tinta).environment(\.colorScheme, .light)
        .frame(maxWidth: .infinity, maxHeight: .infinity).background(MorePozadina())
        .onAppear { if flota.isEmpty { flota = soba.tajno?.brodovi ?? [] } }
        .onChange(of: j.broj) { _, _ in cilj = nil; oruzje = nil; Task { await ispali() } }
        .onAppear { veliko = moj ? meta : soba.mojeMesto }
        .onChange(of: gledam) { _, n in if let n { veliko = n } }
    }

    private func naslov(_ t: String, _ o: String) -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text(t).font(.naslov(36)).tracking(-1.3).lineLimit(1).minimumScaleFactor(0.6)
                Text(o).font(.tekst(16, .semibold)).fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            Spacer()
            if let r = j.rok { Odbrojavanje(rok: r) }
        }
        .padding(.horizontal, 20).padding(.top, 50)
    }

    // MARK: Postavljanje

    private var postavljanje: some View {
        let spreman = j.spremni.contains(soba.mojeMesto)
        return Group {
            naslov(spreman ? "Flota je spremna" : "Rasporedi flotu", spreman ? "Čekaš ostale, spremno \(j.spremni.count) od \(soba.svaMesta.count)." : "Prevuci brod, dodir ga okreće.")
            Spacer(minLength: 12)
            GeometryReader { g in
                let c = g.size.width / Double(Brodovi.n)
                ZStack(alignment: .topLeading) {
                    MrezaMora(c: c)
                    ForEach(flota.indices, id: \.self) { i in brodZaVucu(i, c) }
                }
            }
            .aspectRatio(1, contentMode: .fit).padding(.horizontal, 10).disabled(spreman)
            rezim
            Spacer(minLength: 12)
            HStack(spacing: 12) {
                Button { var r = Slucajno(seme: .random(in: 0...UInt32.max)); withAnimation(.spring(duration: 0.45, bounce: 0.3)) { flota = Brodovi.nasumicno(&r) }; Zvuk.pusti(.kartaOdigrana, jacina: 0.3) } label: {
                    Image(systemName: "shuffle").font(.system(size: 20, weight: .bold)).frame(width: 60, height: 56).background(.white, in: RoundedRectangle(cornerRadius: 15))
                }
                .accessibilityLabel("Promešaj flotu")
                Button("Isplovi") { soba.posalji(PotezDrustva(niz: flota.flatMap { [$0.red, $0.kolona, $0.duzina, $0.uspravno ? 1 : 0] }), faza: j.faza) }.buttonStyle(.primarno)
            }
            .disabled(spreman).opacity(spreman ? 0.4 : 1).padding(18)
        }
    }

    private static func naziv(_ x: Brodovi.Rezim) -> String { switch x { case .arsenal: "Arsenal"; case .paljba: "Paljba"; case .klasika: "Klasika" } }
    private static func opis(_ x: Brodovi.Rezim) -> String {
        switch x {
        case .arsenal: "Oružje, mine i sanduci. Svako oružje radi dok njegov brod pluta."
        case .paljba: "Tri hica u svakom redu, bez oružja."
        case .klasika: "Jedan hitac, a pogodak daje novi."
        }
    }
    private var rezim: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                ForEach(Brodovi.Rezim.allCases, id: \.self) { x in
                    let on = j.rezim == x
                    Button { soba.posalji(PotezDrustva(tekst: x.rawValue), faza: j.faza) } label: {
                        Text(Self.naziv(x)).font(.tekst(16, .bold)).foregroundStyle(on ? Color.tinta : .white).frame(maxWidth: .infinity, minHeight: 46).background(on ? Color.zuta : Color(hex: 0x2580BF), in: RoundedRectangle(cornerRadius: 13))
                    }
                    .buttonStyle(BezPrigusenja()).disabled(!soba.domacin).accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            Text(Self.opis(j.rezim)).font(.tekst(15, .semibold)).fixedSize(horizontal: false, vertical: true).frame(minHeight: 38, alignment: .top)
        }
        .padding(.horizontal, 14).padding(.top, 14)
    }

    private func brodZaVucu(_ i: Int, _ c: Double) -> some View {
        let b = flota[i], v = vucem?.i == i ? vucem!.pomak : .zero
        return BrodCrtez(duzina: b.duzina, uspravno: b.uspravno, c: c)
            .scaleEffect(vucem?.i == i ? 1.08 : 1)
            .offset(x: Double(b.kolona) * c + v.width, y: Double(b.red) * c + v.height).zIndex(vucem?.i == i ? 5 : 0)
            .gesture(DragGesture(minimumDistance: 6).onChanged { vucem = (i, $0.translation) }.onEnded { d in
                var n = b
                n.red += Int((d.translation.height / c).rounded()); n.kolona += Int((d.translation.width / c).rounded())
                spusti(i, n)
            })
            .onTapGesture { var n = b; n.uspravno.toggle(); spusti(i, uKorito(n)) }
            .accessibilityElement(children: .ignore).accessibilityLabel("Brod dužine \(b.duzina), red \(b.red + 1), kolona \(b.kolona + 1)").accessibilityAddTraits(.isButton)
            .accessibilityAction(named: "Okreni") { var n = b; n.uspravno.toggle(); spusti(i, uKorito(n)) }
    }

    /// Okrenut brod uz ivicu se pomeri na tablu.
    private func uKorito(_ b: Brodovi.Brod) -> Brodovi.Brod {
        var n = b
        if n.uspravno { n.red = min(n.red, Brodovi.n - n.duzina) } else { n.kolona = min(n.kolona, Brodovi.n - n.duzina) }
        return n
    }

    private func spusti(_ i: Int, _ n: Brodovi.Brod) {
        let ok = n.naTabli && !Brodovi.sudara(n, sa: flota.indices.filter { $0 != i }.map { flota[$0] })
        withAnimation(.spring(duration: 0.3)) { if ok { flota[i] = n }; vucem = nil }
        Zvuk.pusti(ok ? .slovoDa : .slovoNe, jacina: 0.25)
    }

    // MARK: Gađanje

    private var gadjanje: some View {
        Group {
            naslov(naslovReda, opisReda)
            if protivnici.count > 1 {
                HStack(spacing: 16) { ForEach(protivnici, id: \.self) { m in
                    Button { gledam = m; cilj = nil } label: {
                        HStack(spacing: 8) { AvatarSlika(avatar: soba.avatar(m), velicina: 40).padding(3).background(meta == m ? Color.tinta : .white, in: Circle()); Text(soba.ime(m)).font(.tekst(15, .bold)) }
                    }
                    .buttonStyle(BezPrigusenja()).disabled(!j.ziva.contains(m)).opacity(j.ziva.contains(m) ? 1 : 0.4).accessibilityAddTraits(meta == m ? .isSelected : [])
                } }
                .padding(.top, 10)
            }
            Spacer(minLength: 8)
            let v = veliko ?? meta, malo = v == soba.mojeMesto ? meta : soba.mojeMesto
            GeometryReader { g in more(v, c: g.size.width / Double(Brodovi.n), dodir: moj && v != soba.mojeMesto && napad == nil) }.aspectRatio(1, contentMode: .fit).padding(.horizontal, 10)
                .modifier(Tresak(koliko: trese)).zIndex(3)
            HStack(spacing: 8) { Text(v == soba.mojeMesto ? "Moje more" : soba.ime(v)).font(.tekst(14, .bold)); preostali(v) }.padding(.top, 10)
            Spacer(minLength: 8)
            HStack(alignment: .bottom, spacing: 14) {
                GeometryReader { g in more(malo, c: g.size.width / Double(Brodovi.n), dodir: false) }.frame(width: 140, height: 140).id(malo)
                VStack(spacing: 10) {
                    if j.rezim == .arsenal { HStack(spacing: 8) { ForEach(Brodovi.Oruzje.allCases, id: \.self) { dugmeOruzja($0) } } }
                    Button { pali() } label: { Text(cilj == nil ? "Izaberi" : oruzje == .radar ? "Skeniraj" : "Pali!") }.buttonStyle(.primarno).disabled(!moj || cilj == nil || napad != nil)
                }
            }
            .padding(.horizontal, 14).padding(.bottom, 10)
        }
    }

    static func naziv(_ o: Brodovi.Oruzje) -> String { switch o { case .radar: "Radar"; case .torpedo: "Torpedo"; case .raketa: "Raketa"; case .avioni: "Avioni" } }
    private static func opis(_ o: Brodovi.Oruzje) -> String {
        switch o {
        case .radar: "Broji brodska polja u kvadratu. Nosi ga čamac."
        case .torpedo: "Seče red sleva do prvog broda. Nosi ga podmornica."
        case .raketa: "Gađa devet polja. Nosi je razarač."
        case .avioni: "Pet bombi u redu. Nosi ih nosač."
        }
    }
    private static func znak(_ o: Brodovi.Oruzje) -> String { switch o { case .radar: "dot.radiowaves.left.and.right"; case .torpedo: "arrow.right.to.line"; case .raketa: "flame.fill"; case .avioni: "airplane" } }
    private static func boja(_ o: Brodovi.Oruzje) -> Color { switch o { case .radar: Color(hex: 0xC98B12); case .torpedo: Color(hex: 0x176B77); case .raketa: Color(hex: 0xC8412A); case .avioni: Color(hex: 0x6C43C0) } }

    private var naslovReda: String {
        if let o = j.dobitak, j.strelac == soba.mojeMesto { return "Dobijaš: \(Self.naziv(o).lowercased())" }
        return moj ? oruzje.map(Self.naziv) ?? "Tvoj hitac" : "\(soba.ime(j.naPotezu)) gađa"
    }
    private var opisReda: String {
        if let m = j.meta, j.hitac.contains(where: { j.more[m]?[$0] == 4 }), let s = j.strelac { return s == soba.mojeMesto ? "Mina! Preskačeš sledeći red." : "\(soba.ime(s)) je na mini i preskače red." }
        if !moj { return j.rezim == .paljba ? "Još \(j.hitaca == 1 ? "1 hitac" : "\(j.hitaca) hica") u redu." : "Pogodak daje novi hitac." }
        return oruzje.map(Self.opis) ?? (j.rezim == .paljba ? "Još \(j.hitaca == 1 ? "1 hitac" : "\(j.hitaca) hica") u redu." : "Izaberi polje, pa pali.")
    }

    private func dugmeOruzja(_ o: Brodovi.Oruzje) -> some View {
        let n = j.arsenal[soba.mojeMesto]?[o] ?? 0, on = oruzje == o
        return Button { oruzje = on ? nil : o } label: {
            Image(systemName: Self.znak(o)).font(.system(size: 20, weight: .bold)).foregroundStyle(on ? Color.tinta : .white).frame(maxWidth: .infinity, minHeight: 54)
                .background(on ? Color.zuta : Self.boja(o), in: RoundedRectangle(cornerRadius: 14))
                .overlay(alignment: .topTrailing) { if n > 1 { Text("\(n)").font(.naslov(13)).foregroundStyle(Color.tinta).frame(width: 22, height: 22).background(.white, in: Circle()).offset(x: 5, y: -7) } }
        }
        .disabled(n == 0 || !moj).opacity(n > 0 ? (moj ? 1 : 0.65) : 0.25).accessibilityLabel("\(Self.naziv(o)), ima \(n)").accessibilityAddTraits(on ? .isSelected : [])
    }

    private func pali() {
        guard let c = cilj else { return }
        soba.posalji(PotezDrustva(meta: veliko ?? meta, broj: c, tekst: oruzje?.rawValue), faza: j.faza)
    }

    private var oznacena: Set<Int> { cilj.map { c in Set(oruzje.map { Brodovi.polja($0, c) } ?? [c]) } ?? [] }

    private func more(_ m: Int, c: Double, dodir: Bool) -> some View {
        let t = j.more[m] ?? [:], moje = m == soba.mojeMesto
        let brodovi = moje ? (soba.tajno?.brodovi ?? []) : j.flote?[m] ?? Self.potopljeni(t)
        return ZStack(alignment: .topLeading) {
            MrezaMora(c: c)
            ForEach(Array(brodovi.enumerated()), id: \.offset) { _, b in
                BrodCrtez(duzina: b.duzina, uspravno: b.uspravno, c: c, potopljen: t[b.polja[0]] == 3).offset(x: Double(b.kolona) * c, y: Double(b.red) * c)
            }
            ForEach(t.keys.sorted(), id: \.self) { p in
                if !(napad?.kod == m && napad?.skriva == true && napad!.polja.contains(p)) {
                    Group {
                        switch t[p] {
                        case 1: Circle().strokeBorder(.white, lineWidth: max(1.5, c * 0.08)).padding(c * 0.27)
                        case 4: MinaCrtez()
                        case 5: SandukCrtez()
                        default: Plamen().padding(c * 0.12)
                        }
                    }
                        .frame(width: c, height: c).transition(.scale).offset(x: Double(p % Brodovi.n) * c, y: Double(p / Brodovi.n) * c)
                }
            }
            if moje, let mine = soba.tajno?.mine { ForEach(mine.filter { t[$0] == nil }, id: \.self) { p in MinaCrtez().opacity(0.6).frame(width: c, height: c).offset(x: Double(p % 10) * c, y: Double(p / 10) * c) } }
            if !moje, let radar = soba.tajno?.radar[m] {
                ForEach(radar.keys.sorted(), id: \.self) { p in
                    Text("\(radar[p]!)").font(.naslov(c * 0.6)).foregroundStyle(.white).frame(width: c * 3, height: c * 3).background(RoundedRectangle(cornerRadius: c * 0.4).strokeBorder(Color.ljubicasta, lineWidth: 3))
                        .offset(x: Double(p % Brodovi.n - 1) * c, y: Double(p / Brodovi.n - 1) * c).accessibilityLabel("Radar, \(radar[p]!) brodskih polja")
                }
            }
            if dodir {
                ForEach(Array(oznacena), id: \.self) { p in
                    RoundedRectangle(cornerRadius: c * 0.22).fill(Color.zuta.opacity(0.55)).overlay { if p == cilj { Image(systemName: "scope").font(.system(size: c * 0.7, weight: .bold)) } }
                        .frame(width: c, height: c).offset(x: Double(p % Brodovi.n) * c, y: Double(p / Brodovi.n) * c)
                }
            }
            if let n = napad, n.kod == m { NapadCrtez(oruzje: n.oruzje, polja: n.polja, ishod: t, c: c, pocetak: n.pocetak).frame(width: 0, height: 0, alignment: .topLeading) }
        }
        .frame(width: c * Double(Brodovi.n), height: c * Double(Brodovi.n), alignment: .topLeading).contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 0).onChanged { d in
            // Prst se vuče po moru dok nišan ne stane na pravo polje, jer je polje manje od prsta.
            let x = Int(d.location.x / c), y = Int(d.location.y / c)
            guard dodir, (0..<Brodovi.n).contains(x), (0..<Brodovi.n).contains(y) else { return }
            let p = y * Brodovi.n + x
            if oruzje != nil || t[p] == nil { cilj = p }
        }, including: dodir ? .all : .subviews)
        .sensoryFeedback(.selection, trigger: dodir ? cilj : nil)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(moje ? "Moje more, pogođeno \(t.values.filter { $0 == 2 || $0 == 3 }.count) polja" : "More, \(soba.ime(m)). Pogođeno \(t.values.filter { $0 == 2 || $0 == 3 }.count), promašeno \(t.values.filter { $0 == 1 }.count)\(cilj.map { ". Nišan: red \($0 / 10 + 1), kolona \($0 % 10 + 1)" } ?? "")")
        .accessibilityAdjustableAction { s in
            guard dodir else { return }
            let slobodna = (0..<100).filter { t[$0] == nil }, i = slobodna.firstIndex { $0 >= (cilj ?? 0) } ?? 0
            cilj = slobodna[(i + (s == .increment ? 1 : slobodna.count - 1)) % slobodna.count]
        }
    }

    private func preostali(_ m: Int) -> some View {
        let o = (j.ostalo[m] ?? []).sorted(by: >)
        return HStack(spacing: 7) { ForEach(Array(o.enumerated()), id: \.offset) { _, d in BrodCrtez(duzina: d, uspravno: false, c: 12) } }
            .accessibilityElement(children: .ignore).accessibilityLabel("Preostalo brodova: \(o.count)")
    }

    /// Potopljeni brodovi iz polja koja su svima vidljiva.
    static func potopljeni(_ t: [Int: Int]) -> [Brodovi.Brod] {
        let p = Set(t.filter { $0.value == 3 }.keys)
        return p.sorted().compactMap { x in
            if (x % 10 > 0 && p.contains(x - 1)) || p.contains(x - 10) { return nil }
            var d = 1; let u = p.contains(x + 10)
            while u ? p.contains(x + 10 * d) : (x % 10 + d < 10 && p.contains(x + d)) { d += 1 }
            return Brodovi.Brod(red: x / 10, kolona: x % 10, duzina: d, uspravno: u)
        }
    }

    /// Napad se prvo vidi, pa se tek posle udara otkriva šta je pogođeno i okreće more.
    private func ispali() async {
        if let m = j.meta, !j.hitac.isEmpty {
            let polja = j.hitac, n = Napad(kod: m, polja: polja, oruzje: j.oruzje, pocetak: Date())
            if j.strelac == soba.mojeMesto || m != soba.mojeMesto { veliko = m } else { veliko = soba.mojeMesto }
            napad = n
            Zvuk.pusti(.botNapada, jacina: 0.25)
            try? await Task.sleep(for: .seconds(NapadCrtez.udar))
            guard napad?.pocetak == n.pocetak else { return }
            let v = polja.compactMap { j.more[m]?[$0] }
            withAnimation(.spring(duration: 0.35, bounce: 0.5)) { napad?.skriva = false }
            if v.contains(where: { $0 == 2 || $0 == 3 || $0 == 4 }) { withAnimation(.linear(duration: 0.4)) { trese += 1 } }
            Zvuk.pusti(v.contains(3) ? .osvojeno : v.contains(2) ? .tacno : v.contains(4) ? .uzbuna : v.contains(5) ? .kartaDobijena : .slovoNe, jacina: 0.35)
            try? await Task.sleep(for: .seconds(NapadCrtez.trajanje - NapadCrtez.udar))
            guard napad?.pocetak == n.pocetak else { return }
            napad = nil
        }
        withAnimation(.easeInOut(duration: 0.3)) { veliko = moj ? meta : soba.mojeMesto }
    }

    private var kraj: some View {
        let ja = j.pobednik == soba.mojeMesto, p = j.pobednik ?? 0
        return VStack(alignment: .leading, spacing: 14) {
            Text(ja ? "Pobeda!" : "\(soba.ime(p)) pobeđuje").font(.naslov(50)).tracking(-2).fixedSize(horizontal: false, vertical: true).padding(.top, 60)
            HStack(spacing: 12) { AvatarSlika(avatar: soba.avatar(p), velicina: 56); Text(ja ? "More je tvoje." : "Ovo je pobednička flota.").font(.tekst(18, .bold)) }
            GeometryReader { g in more(p, c: g.size.width / 10, dodir: false) }.aspectRatio(1, contentMode: .fit)
            Spacer()
            if soba.domacin { Button("Igramo ponovo") { flota = []; soba.zapocni(); flota = soba.tajno?.brodovi ?? [] }.buttonStyle(.primarno) }
        }
        .padding(18).onAppear { Zvuk.pusti(ja ? .pobeda : .kraj, jacina: 0.5) }
    }
}

// MARK: Crteži

/// More sa ostrvom, jedrilicom i talasima; sredina je prazna zbog tabli.
struct MorePozadina: View {
    var body: some View {
        Canvas { g, v in
            let w = v.width, h = v.height
            func e(_ x: Double, _ y: Double, _ a: Double, _ b: Double, _ c: Int) { g.fill(Path(ellipseIn: CGRect(x: x - a, y: y - b, width: 2 * a, height: 2 * b)), with: .color(Color(hex: UInt32(c)))) }
            g.fill(Path(CGRect(origin: .zero, size: v)), with: .color(Color(hex: 0x8AD3E8)))
            e(w * 0.1, h * 0.02, w * 0.7, h * 0.1, 0x9FDDEE); e(w, h, w * 0.7, h * 0.14, 0x74C5DE)
            // Ostrvo sa palmama.
            let x = w * 0.6, y = h * 0.095
            e(x, y + 10, 62, 20, 0x74C5DE); e(x, y + 4, 54, 17, 0xF6DFA6); e(x - 6, y, 32, 9, 0x4BB07F)
            for (dx, dv) in [(-12.0, 34.0), (10, 24)] {
                var s = Path(); s.move(to: CGPoint(x: x + dx, y: y)); s.addQuadCurve(to: CGPoint(x: x + dx + 6, y: y - dv), control: CGPoint(x: x + dx - 4, y: y - dv / 2))
                g.stroke(s, with: .color(Color(hex: 0x8A5A3B)), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                for u in stride(from: -2.9, through: 0.1, by: 0.75) {
                    var l = Path(); l.move(to: CGPoint(x: x + dx + 6, y: y - dv)); l.addQuadCurve(to: CGPoint(x: x + dx + 6 + cos(u) * 20, y: y - dv + sin(u) * 11 + 9), control: CGPoint(x: x + dx + 6 + cos(u) * 14, y: y - dv + sin(u) * 14 - 4))
                    g.stroke(l, with: .color(Color(hex: 0x2E9466)), style: StrokeStyle(lineWidth: 6, lineCap: .round))
                }
            }
            for (a, b) in [(0.62, 0.19), (0.5, 0.075), (0.9, 0.7), (0.06, 0.73), (0.5, 0.985), (0.9, 0.205)] {
                var t = Path(); let p = CGPoint(x: w * a - 14, y: h * b); t.move(to: p)
                t.addQuadCurve(to: CGPoint(x: p.x + 14, y: p.y), control: CGPoint(x: p.x + 7, y: p.y - 8)); t.addQuadCurve(to: CGPoint(x: p.x + 28, y: p.y), control: CGPoint(x: p.x + 21, y: p.y - 8))
                g.stroke(t, with: .color(.white.opacity(0.8)), style: StrokeStyle(lineWidth: 3, lineCap: .round))
            }
        }
        .ignoresSafeArea().accessibilityHidden(true)
    }
}

/// Voda u kvadratima dva tona, bez linija.
struct MrezaMora: View {
    let c: Double
    var body: some View {
        Canvas { g, _ in
            for i in 0..<100 {
                let r = CGRect(x: Double(i % 10) * c, y: Double(i / 10) * c, width: c, height: c).insetBy(dx: c * 0.03, dy: c * 0.03)
                g.fill(Path(roundedRect: r, cornerRadius: c * 0.2), with: .color(Color(hex: (i / 10 + i) % 2 == 0 ? 0x2F8FD0 : 0x3B9BDA)))
            }
        }
        .frame(width: c * 10, height: c * 10).background(Color(hex: 0x2580BF), in: RoundedRectangle(cornerRadius: c * 0.3))
    }
}

/// Plamen na pogođenom polju.
struct Plamen: View {
    var body: some View {
        Canvas { g, v in
            func jezik(_ k: Double) -> Path {
                let w = v.width * k, h = v.height * k, x = (v.width - w) / 2, y = v.height - h
                var p = Path(); p.move(to: CGPoint(x: x + w * 0.5, y: y))
                p.addCurve(to: CGPoint(x: x + w * 0.5, y: y + h), control1: CGPoint(x: x + w * 1.05, y: y + h * 0.4), control2: CGPoint(x: x + w * 1.05, y: y + h))
                p.addCurve(to: CGPoint(x: x + w * 0.5, y: y), control1: CGPoint(x: x - w * 0.05, y: y + h), control2: CGPoint(x: x + w * 0.05, y: y + h * 0.55)); return p
            }
            g.fill(jezik(1), with: .color(Color(hex: 0xE2331A))); g.fill(jezik(0.7), with: .color(Color(hex: 0xF5852A))); g.fill(jezik(0.4), with: .color(Color(hex: 0xFFE07A)))
        }
    }
}

/// Kratko podrhtavanje table kad nešto eksplodira.
private struct Tresak: GeometryEffect {
    var animatableData: Double
    init(koliko: Int) { animatableData = Double(koliko) }
    func effectValue(size: CGSize) -> ProjectionTransform { ProjectionTransform(CGAffineTransform(translationX: sin(animatableData * 6 * .pi) * 7 * (1 - animatableData.truncatingRemainder(dividingBy: 1)), y: 0)) }
}
