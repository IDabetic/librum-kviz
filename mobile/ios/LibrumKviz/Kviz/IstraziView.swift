import SwiftUI

/// Sve teme kao korice na policama; mešanje otvara nasumičnu.
struct IstraziView: View {
    @Environment(Napredak.self) private var napredak
    @Environment(\.dismiss) private var zatvori
    @State private var nasumicna: KvizStavka?
    private static let police: [(naslov: String, stavke: [KvizStavka])] = {
        let teme = KvizKatalog.sve.filter { if case .tema = $0.vrsta { true } else { false } }
        return [("Znanje", teme.filter { $0.kategorija == "Teme" || $0.kategorija == "Opšte znanje" }), ("Knjige", teme.filter { $0.kategorija == "Knjige" }), ("Umetnost", teme.filter { $0.kategorija == "Umetnost" })]
    }()

    var body: some View {
        GeometryReader { g in
            let sirina = (g.size.width - 36 - 22) / 3
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    HStack(spacing: 0) {
                        KrugDugme(ikonica: "chevron.left", opis: "Nazad") { zatvori() }
                        Spacer()
                        KrugDugme(ikonica: "shuffle", opis: "Nasumična tema") { nasumicna = Self.police.flatMap(\.stavke).filter { napredak.nivo >= $0.nivo }.randomElement() }
                    }
                    .padding(.horizontal, 6).padding(.bottom, -18)
                    ForEach(Self.police, id: \.naslov) { p in
                        VStack(alignment: .leading, spacing: 14) {
                            Naslov(tekst: p.naslov, velicina: 34).padding(.horizontal, 18)
                            ForEach(Array(stride(from: 0, to: p.stavke.count, by: 3)), id: \.self) { i in
                                VStack(spacing: 0) {
                                    HStack(alignment: .bottom, spacing: 11) {
                                        ForEach(p.stavke[i..<min(i + 3, p.stavke.count)]) { s in NavigationLink { KvizOdrediste(stavka: s) } label: { KoricaTeme(stavka: s, sirina: sirina) }.buttonStyle(BezPrigusenja()) }
                                        Spacer(minLength: 0)
                                    }
                                    .padding(.horizontal, 18)
                                    Daska()
                                }
                            }
                        }
                    }
                }
                .padding(.bottom, 30)
            }
        }
        .background(Papir())
        .toolbar(.hidden, for: .navigationBar).toolbar(.hidden, for: .tabBar)
        .navigationDestination(item: $nasumicna) { KvizOdrediste(stavka: $0) }
    }
}
