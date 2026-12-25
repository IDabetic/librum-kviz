import SwiftUI

/// Igre reči: šest dnevnih zagonetki, ista za sve igrače.
struct IgreReciView: View {
    @Environment(Sesija.self) private var sesija
    private var stanje: IgreReci { IgreReci.deljeno }

    var body: some View {
        ZStack {
            Papir()
            #if DEBUG
            if case .gotovo(let d) = stanje.dan, let ime = Proba.ime, ime.hasPrefix("rec-") {
                odrediste(IgraReci.allCases.first { "rec-\($0.rawValue)" == ime } ?? .petSlova, d).zIndex(1)
            }
            #endif
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    GornjaTraka()
                        .overlay(alignment: .trailing) {
                            NavigationLink { MojRecnikView() } label: { Image(systemName: "bookmark").font(.system(size: 21, weight: .bold)).foregroundStyle(Color.mastilo).frame(width: 44, height: 44) }.accessibilityLabel("Moj rečnik")
                        }
                    Naslov(tekst: "Igre reči")
                    Text(podnaslov)
                        .font(.tekst(17)).foregroundStyle(Color.sivaTekst).fixedSize(horizontal: false, vertical: true)
                    switch stanje.dan {
                    case .ucitava:
                        UcitavanjeMaskota(maskota: .lumi, tekst: "Slažem zagonetke…").frame(maxWidth: .infinity).padding(.top, 40)
                    case .greska(let g):
                        StanjeEkrana(maskota: .bloop, naslov: "Zagonetke nisu stigle", tekst: g, dugme: "Pokušaj ponovo") {
                            Task { await stanje.ucitaj(sesija) }
                        }
                    case .gotovo(let d):
                        VStack(spacing: 22) {
                            polica([.premetaljka, .petSlova, .lanac], d)
                            polica([.sifra, .ukrstenica, .zmija], d)
                        }
                        .padding(.top, 8)
                        NavigationLink { TakmicenjeView(pocetnaIgra: .petSlova) } label: {
                            Text("Igraj sa drugima")
                        }
                        .buttonStyle(.primarno).padding(.top, 14)
                    }
                }
                .padding(16)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .task { await stanje.ucitaj(sesija) }
    }

    @ViewBuilder private func odrediste(_ igra: IgraReci, _ d: DanReci) -> some View {
        let z = d.igre
        Group {
            switch igra {
            case .premetaljka: if let p = z.premetaljka { PremetaljkaView(z: p, datum: d.datum) }
            case .petSlova: if let p = z.petSlova { PetSlovaView(z: p, datum: d.datum) }
            case .lanac: if let p = z.lanac { LanacView(z: p, datum: d.datum) }
            case .sifra: if let p = z.sifra { SifraView(z: p, datum: d.datum) }
            case .ukrstenica: if let p = z.ukrstenica { UkrstenicaView(z: p, datum: d.datum) }
            case .zmija: if let p = z.zmija { ZmijaView(z: p, datum: d.datum) }
            }
        }
        .bezSvajpaNazad()
        .statusBarHidden()
    }

    private var podnaslov: String {
        guard case .gotovo(let d) = stanje.dan, let t = d.igre.petSlova?.tezina else { return "Šest novih svaki dan, iste za sve." }
        // nedelja ide od lakog ka teškom (alati/igre_reci.py tezina_dana)
        return "Šest novih svaki dan, iste za sve. Danas su " + (t == "lako" ? "lake." : t == "tesko" ? "teške." : "srednje.")
    }

    /// Tri zagonetke na jednoj dasci, ispod svake stanje za danas.
    private func polica(_ igre: [IgraReci], _ d: DanReci) -> some View {
        VStack(spacing: 10) {
            VStack(spacing: 0) {
                HStack(alignment: .bottom, spacing: 12) {
                    ForEach(igre) { igra in
                        NavigationLink { odrediste(igra, d) } label: {
                            GeometryReader { g in KoricaReci(igra: igra, sirina: g.size.width) }.aspectRatio(2 / 3, contentMode: .fit)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(opis(igra))
                    }
                }
                Daska().padding(.horizontal, -16)
            }
            HStack(alignment: .top, spacing: 12) {
                ForEach(igre) { igra in
                    VStack(alignment: .leading, spacing: 2) {
                        if let moj = stanje.moj(igra) {
                            HStack(spacing: 5) {
                                Image(systemName: moj.resio ? "checkmark" : "xmark").font(.system(size: 13, weight: .heavy)).foregroundStyle(moj.resio ? Color.teal : Color.crvena)
                                Text(AzbukaReci.vreme(moj.sekundi)).font(.tekst(15, .bold)).monospacedDigit()
                            }
                        } else {
                            Text(igra.opis).font(.tekst(13)).foregroundStyle(Color.sivaTekst).fixedSize(horizontal: false, vertical: true)
                        }
                        if stanje.niz(igra) > 1 { Text("\(stanje.niz(igra)) dana zaredom").font(.tekst(12, .semibold)).foregroundStyle(Color.sivaTekst) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .accessibilityHidden(true)
        }
    }

    private func opis(_ igra: IgraReci) -> String {
        let niz = stanje.niz(igra)
        return "\(igra.naslov). \(igra.opis). " + (stanje.moj(igra).map { $0.resio ? "Rešeno danas." : "Odigrano danas." } ?? "Nije odigrano.") + (niz > 0 ? " Niz \(niz) dana." : "")
    }
}

extension IgraReci {
    var slova: Color { boja == .zuta || boja == .narandzasta || boja == .nebo ? .tinta : .white }
}

/// Zagonetka okrenuta koricom: naslov gore, znak igre preko donje polovine.
struct KoricaReci: View {
    let igra: IgraReci
    let sirina: CGFloat
    var body: some View {
        ZStack(alignment: .topLeading) {
            igra.boja
            Image(systemName: igra.ikonica).font(.system(size: sirina * 0.62, weight: .bold)).foregroundStyle(igra.slova)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom).padding(.bottom, sirina * 0.16)
            Text(igra.naslov).font(.system(size: sirina * 0.147, weight: .heavy)).foregroundStyle(igra.slova)
                .lineLimit(2).minimumScaleFactor(0.8).padding(sirina * 0.1)
        }
        .frame(width: sirina, height: sirina * 1.5)
        .clipShape(RoundedRectangle(cornerRadius: max(4, sirina * 0.09), style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(igra.naslov)
    }
}
