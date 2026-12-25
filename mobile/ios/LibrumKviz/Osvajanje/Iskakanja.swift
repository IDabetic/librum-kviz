import SwiftUI

/// Nova ratna karta (vlasnik 04.11.2026): karta uleti na sredinu ekrana, okrene se, pokaže šta radi, pa sama ode.
struct NovaKartaView: View {
    let karta: Karta
    let zatvori: () -> Void
    @State private var okrenuta = false
    @State private var ulaz = false
    @Environment(\.accessibilityReduceMotion) private var manjeKretanja

    var body: some View {
        ZStack {
            Color.senka.opacity(ulaz ? 0.82 : 0).ignoresSafeArea().onTapGesture(perform: zatvori)
            VStack(spacing: 12) {
                RatnaKartaView(karta: karta, sirina: 210)
                    .rotationEffect(.degrees(-4))
                    .rotation3DEffect(.degrees(okrenuta || manjeKretanja ? 0 : 90), axis: (x: 0, y: 1, z: 0))
                VStack(spacing: 6) {
                    Text("Nova ratna karta").font(.naslov(28)).tracking(-0.8)
                    Text(karta.opis).font(.tekst(17)).fixedSize(horizontal: false, vertical: true)
                    Text(karta.naMapi ? "Igraš je na mapi, iz karata u ruci." : "Igraš je u bitki.").font(.tekst(16, .bold)).foregroundStyle(Color.zuta)
                }
                .foregroundStyle(.white).multilineTextAlignment(.center).frame(maxWidth: 300).padding(.top, 16)
            }
            .scaleEffect(ulaz ? 1 : 0.3)
            .offset(y: ulaz ? 0 : 300)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Nova ratna karta: \(karta.naziv). \(karta.opis)")
        .task {
            withAnimation(.spring(duration: 0.45, bounce: 0.35)) { ulaz = true }
            try? await Task.sleep(for: .milliseconds(250))
            withAnimation(.spring(duration: 0.4)) { okrenuta = true }
            try? await Task.sleep(for: .seconds(2.6))
            withAnimation(.easeIn(duration: 0.25)) { ulaz = false }
            try? await Task.sleep(for: .milliseconds(250))
            zatvori()
        }
        .sensoryFeedback(.success, trigger: okrenuta)
    }
}

/// Vest na mapi. Bez `dodir` i običan dodir je sklanja (prevlačenje ne sme da bude jedini način).
struct Vest: Identifiable {
    let id: String
    var ikonica = ""
    var igrac: Igrac? = nil
    let naslov: String
    var tekst: String? = nil
    let boja: Color
    /// Posle koliko sekundi se sama sklanja; nil: dok važi.
    var trajanje: Double? = nil
    var dodir: (() -> Void)? = nil
    var sklonjena: (() -> Void)? = nil
}

/// Mala kartica koja prati prst: prevuci levo, desno ili gore i nema je.
struct VestKartica: View {
    let vest: Vest
    let skloni: () -> Void
    @State private var pomak: CGSize = .zero

    var body: some View {
        let slova: Color = vest.boja == .krem ? .mastilo : vest.boja.slova
        HStack(spacing: 8) {
            if let p = vest.igrac {
                AvatarSlika(avatar: p.covek ? nil : AvatarSlika.bota(p.ime), velicina: 26).overlay(Circle().stroke(Color(hex: p.boja), lineWidth: 2))
            } else {
                Image(systemName: vest.ikonica).font(.system(size: 14, weight: .bold)).frame(width: 18)
            }
            VStack(alignment: .leading, spacing: 0) {
                Text(vest.naslov).font(.tekst(13, .bold)).lineLimit(3)
                if let t = vest.tekst { Text(t).font(.tekst(13)).lineLimit(2) }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(slova).padding(.horizontal, 10).padding(.vertical, 7)
        .background(vest.boja, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .contentShape(Rectangle())
        .offset(pomak)
        .opacity(1 - min(0.8, max(abs(pomak.width), -pomak.height) / 200))
        .onTapGesture { if let d = vest.dodir { d() } else { skloni() } }
        .gesture(
            DragGesture(minimumDistance: 8)
                .onChanged { pomak = CGSize(width: $0.translation.width, height: min(0, $0.translation.height)) }
                .onEnded { d in
                    let k = d.predictedEndTranslation
                    guard abs(k.width) > 70 || k.height < -35 else { withAnimation(.spring(duration: 0.3)) { pomak = .zero }; return }
                    withAnimation(.easeOut(duration: 0.18)) { pomak = abs(k.width) > -k.height ? CGSize(width: k.width > 0 ? 420 : -420, height: 0) : CGSize(width: 0, height: -160) } completion: { skloni() }
                }
        )
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(named: "Skloni", skloni)
        .task(id: vest.id) {
            guard let t = vest.trajanje else { return }
            try? await Task.sleep(for: .seconds(t))
            if !Task.isCancelled { skloni() }
        }
    }
}

/// Ruka ratnih karata: svaka sa opisom; karte za mapu se odavde i igraju.
struct KarteList: View {
    let model: OsvajanjeModel
    let zatvori: () -> Void

    var body: some View {
        DonjiList(zatvori: zatvori) {
            VStack(alignment: .leading, spacing: 12) {
                Naslov(tekst: "Ratne karte", velicina: 28)
                Text("Dobijaš ih za pobedu nad igračem, ceo region, \(Pravila.osvajanjaZaKartu) osvojene države u potezu, proboj i \(Pravila.pobedaZaKartu) dobijene bitke zaredom. U ruci najviše \(Pravila.najviseKarata).")
                    .font(.tekst(13)).foregroundStyle(Color.sivaTekst).fixedSize(horizontal: false, vertical: true)
                let ruka = model.mojeKarte
                if ruka.isEmpty {
                    Text("Još nemaš nijednu kartu.").font(.tekst(15, .semibold)).foregroundStyle(Color.sivaTekst).padding(.vertical, 8)
                }
                ForEach(Karta.allCases) { k in
                    let broj = ruka.filter { $0 == k }.count
                    HStack(alignment: .top, spacing: 12) {
                        RatnaKartaView(karta: k, sirina: 62).saturation(broj > 0 ? 1 : 0)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(broj > 1 ? "\(k.naziv), imaš \(broj)" : k.naziv).font(.tekst(17, .bold))
                            Text(k.opis).font(.tekst(15)).foregroundStyle(Color.sivaTekst).fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                        if k.naMapi && broj > 0 && model.covekNaPotezu && model.stanje.faza == .napad {
                            Button("Igraj") { model.igrajKartuNaMapi(k); zatvori() }
                                .font(.tekst(14, .bold)).foregroundStyle(Color.naMastilu).padding(.horizontal, 14).frame(height: 38)
                                .background(Color.mastilo, in: RoundedRectangle(cornerRadius: 12))
                        }
                    }
                    .foregroundStyle(Color.mastilo)
                    .opacity(broj > 0 ? 1 : 0.55)
                }
            }
        }
    }
}

/// Legenda mape (vlasnik 04.11: novi igrači ne znaju šta su zvezdice, krune i linije).
struct LegendaList: View {
    let stanje: Stanje
    var vodic: (() -> Void)? = nil
    let zatvori: () -> Void

    var body: some View {
        DonjiList(zatvori: zatvori) {
            // Spisak je viši od ekrana: skrol u 3/4 visine, da X i vrh lista ostanu ispod statusne trake.
            ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Naslov(tekst: "Šta je šta na mapi", velicina: 28)
                if let vodic {
                    Button(action: vodic) {
                        Label("Ponovi vodič kroz igru", systemImage: "figure.wave").font(.tekst(15, .bold)).foregroundStyle(Color.tinta)
                            .frame(maxWidth: .infinity).frame(height: 46).background(Color.zuta, in: RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                }
                red("crown.fill", .zuta, "Kruna", "Prestonica. Ko je osvoji, dobija +\(Pravila.plenPrestonice) vojski plena.")
                red("star.fill", .zuta, "Zvezdica", "Čudo sveta: država sa posebnim bonusom (spisak ispod).")
                red("circle.dashed", .sivaTekst, "Isprekidan krug", "Malo ostrvo ili mala država, da se lakše vidi i dodirne.")
                red("point.topleft.down.to.point.bottomright.curvepath", .sivaTekst, "Isprekidana linija preko mora", "Morska veza: ove dve države su susedi. Napad preko mora traži jedan tačan više.")
                red("square.dashed", .crvena, "Crvena isprekidana ivica", "Tvoja država je odsečena od prestonice: ne stižu joj pojačanja i gubi vojsku.")
                red("square", .zuta, "Žuta ivica", "Odatle možeš da napadneš u ovom potezu.")
                red("number.square", .mastilo, "≤2, 3–5…", "Magla rata: tačan broj tuđih vojski ne vidiš dok nisi pored.")
                Text("Čuda sveta").font(.tekst(16, .bold)).padding(.top, 6)
                ForEach(Cudo.sva.filter { stanje.oblasti[$0.oblast] != nil }, id: \.oblast) { c in
                    let drzi = stanje.igraci.first { $0.tim == stanje.oblasti[c.oblast]?.vlasnik }
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "star.fill").font(.system(size: 13)).foregroundStyle(Color.zuta)
                            .frame(width: 26, height: 26).background(Color.tinta, in: Circle())
                        VStack(alignment: .leading, spacing: 1) {
                            Text("\(c.naziv), \(Mapa.oblast(c.oblast).ime)").font(.tekst(14, .bold))
                            Text(c.opis).font(.tekst(13)).foregroundStyle(Color.sivaTekst).fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                        Text(drzi?.ime ?? "slobodno").font(.tekst(12, .bold)).foregroundStyle(drzi.map { Color(hex: $0.boja) } ?? Color.sivaTekst)
                    }
                }
            }
            .foregroundStyle(Color.mastilo)
            .padding(.top, 30)
            }
            .scrollBounceBehavior(.basedOnSize)
            .containerRelativeFrame(.vertical) { h, _ in h * 0.75 }
        }
    }

    private func red(_ ikonica: String, _ boja: Color, _ naslov: String, _ opis: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: ikonica).font(.system(size: 16, weight: .bold)).foregroundStyle(boja == .zuta ? Color.tinta : boja)
                .frame(width: 38, height: 38).background(boja == .zuta ? Color.zuta : Color.kartica, in: RoundedRectangle(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 1) {
                Text(naslov).font(.tekst(15, .bold))
                Text(opis).font(.tekst(13)).foregroundStyle(Color.sivaTekst).fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// Efekat preko ekrana: kombo, ceo region, pala prestonica, tvoj potez; sam nestaje.
struct EfekatView: View {
    let efekat: OsvajanjeModel.Efekat
    let gotovo: () -> Void
    @State private var ulaz = false
    @Environment(\.accessibilityReduceMotion) private var manjeKretanja

    private var tekst: (naslov: String, pod: String?, boja: Color, konfete: Bool) {
        switch efekat.vrsta {
        case .kombo(let n): ("Kombo ×\(n)!", n >= Pravila.probojSvakih ? "Proboj: +\(Pravila.probojBonus) vojske i karta" : "Osvajaj dalje!", .roze, n >= 3)
        case .region(let r): ("Ceo region!", r, .teal, true)
        case .prestonica: ("Prestonica pala!", "+\(Pravila.plenPrestonice) vojski plena", .narandzasta, true)
        case .izgubio: ("Država je izgubljena", nil, .crvena, false)
        case .tvojPotez: ("Tvoj potez!", nil, .zuta, false)
        case .pobeda: ("Pobeda!", nil, .teal, true)
        }
    }

    var body: some View {
        let t = tekst
        ZStack {
            if t.konfete && !manjeKretanja { Konfete() }
            VStack(spacing: 4) {
                Text(t.naslov).font(.naslov(efekat.vrsta == .tvojPotez ? 30 : 40)).foregroundStyle(t.boja == .zuta ? Color.tinta : .white)
                if let p = t.pod { Text(p).font(.tekst(16, .bold)).foregroundStyle(t.boja == .zuta ? Color.tinta : .white.opacity(0.9)) }
            }
            .padding(.horizontal, 26).padding(.vertical, 14)
            .background(t.boja, in: RoundedRectangle(cornerRadius: 22))
            .rotationEffect(.degrees(ulaz ? -3 : -18))
            .scaleEffect(ulaz ? 1 : 0.2)
            .opacity(ulaz ? 1 : 0)
        }
        .allowsHitTesting(false)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(t.naslov + (t.pod.map { ", \($0)" } ?? ""))
        .sensoryFeedback(.impact(weight: .heavy), trigger: ulaz)
        .task {
            withAnimation(.spring(duration: 0.4, bounce: 0.5)) { ulaz = true }
            try? await Task.sleep(for: .seconds(efekat.vrsta == .tvojPotez ? 1.1 : 1.6))
            withAnimation(.easeIn(duration: 0.25)) { ulaz = false }
            try? await Task.sleep(for: .milliseconds(260))
            gotovo()
        }
    }
}

/// Kratko tresenje ekrana kad igrač izgubi državu.
struct Tresenje: ViewModifier {
    let udarac: Int
    @State private var pomak: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var manjeKretanja

    func body(content: Content) -> some View {
        content.offset(x: pomak)
            .onChange(of: udarac) { _, _ in
                guard !manjeKretanja else { return }
                Task {
                    for x in [10.0, -8, 6, -4, 2, 0] {
                        withAnimation(.linear(duration: 0.05)) { pomak = x }
                        try? await Task.sleep(for: .milliseconds(50))
                    }
                }
            }
            .sensoryFeedback(.error, trigger: udarac)
    }
}
