import SwiftUI

extension Karijera {
    /// Zgrada u gradu (server `karijera_grad_mapa`, `karijera_trazi_firmu`); parcela određuje mesto na mapi (IsoRaspored).
    struct GradFirma: Decodable, Identifiable, Hashable {
        let id: String
        let ime: String
        let korporacija: Bool
        let nivo: Int
        let stil: Int
        let vlasnik_ime: String
        let parcela: Int
        var balon: String? = nil
        var slika: String { Karijera.slikaZgrade(korporacija: korporacija, nivo: nivo, stil: stil) }
    }
    /// Sve firme po 500 (keyset po parceli), dok ne stignu sve.
    static func mapaGrada() async throws -> [GradFirma] {
        var sve: [GradFirma] = []
        var posle = -1
        while true {
            let deo: [GradFirma] = try await rpc("karijera_grad_mapa", ["p_posle": posle])
            sve += deo
            guard deo.count == 500, let p = deo.last?.parcela else { return sve }
            posle = p
        }
    }
    static func traziFirmu(_ upit: String) async throws -> [GradFirma] { try await rpc("karijera_trazi_firmu", ["p_upit": upit]) }
}

/// Grad Karijere (vlasnik 05.11): jedna velika izometrijska mapa koja raste kako dolaze firme; pomeranje i zum prstima,
/// pretraga „Nađi firmu” vodi do zgrade, dodir na zgradu otvara firmu. Oko grada je zelenilo, van grada se ne ide.
struct GradView: View {
    let stanje: Karijera.Stanje
    let promena: () -> Void

    @State private var firme: [Karijera.GradFirma]?
    @State private var greska: String?
    @State private var upit = ""
    @State private var nadjene: [Karijera.GradFirma] = []
    @State private var oznacena: String?
    @State private var centriraj: Int?
    @State private var izabrana: Karijera.GradFirma?

    private var mojeFirme: Set<String> { Set(stanje.firme.map(\.id)) }

    var body: some View {
        ZStack {
            if let greska, firme == nil {
                StanjeEkrana(maskota: .lumi, naslov: "Grad nije učitan", tekst: greska, dugme: "Pokušaj ponovo") { Task { await ucitaj() } }.padding(16)
            } else if let firme {
                // Dodir na zgradu odmah pokazuje uslove, bez napuštanja mape.
                IsoGrad(firme: firme, moje: mojeFirme, posao: stanje.posao?.id, oznacena: oznacena, centriraj: $centriraj) { oznaci($0) }
                    .ignoresSafeArea()
            } else {
                Color(hex: 0x8CC56A).ignoresSafeArea()
                ProgressView().controlSize(.large).tint(.white)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .top) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 4) {
                    GornjaTraka().fixedSize()
                    Naslov(tekst: "Grad", velicina: 30)
                    Spacer()
                    KrugDugme(ikonica: "location", opis: "Moja firma") {
                        guard let f = firme else { return }
                        if let moja = f.first(where: { mojeFirme.contains($0.id) }) ?? f.first(where: { $0.id == stanje.posao?.id }) ?? f.first(where: \.korporacija) { oznaci(moja); centriraj = moja.parcela }
                    }
                }
                .padding(.horizontal, -10)
                pretraga
            }
            .padding(.horizontal, 18).padding(.bottom, 14)
            .background { UnevenRoundedRectangle(bottomLeadingRadius: 26, bottomTrailingRadius: 26, style: .continuous).fill(Color.krem).ignoresSafeArea() }
        }
        .overlay(alignment: .bottom) {
            if let f = firme?.first(where: { $0.id == oznacena }) {
                GradKartica(firma: f, stanje: stanje, promena: promena) { izabrana = f } zatvori: { withAnimation(.spring(duration: 0.3)) { oznacena = nil } }
                    .id(f.id).padding(12).transition(.move(edge: .bottom))
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .navigationDestination(item: $izabrana) { f in FirmaView(firmaId: f.id, stanje: stanje, promena: promena) }
        .task { if firme == nil { await ucitaj() } }
    }

    private func oznaci(_ f: Karijera.GradFirma) { withAnimation(.spring(duration: 0.35)) { oznacena = f.id } }

    private var pretraga: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").foregroundStyle(Color.sivaTekst)
                TextField("Nađi firmu po imenu", text: $upit).font(.tekst(16)).autocorrectionDisabled().textInputAutocapitalization(.never)
                    .submitLabel(.search)
            }
            .padding(.horizontal, 16).frame(height: 50)
            .background(Color.kartica, in: RoundedRectangle(cornerRadius: 16))
            .task(id: upit) {
                guard upit.count >= 2 else { nadjene = []; return }
                try? await Task.sleep(for: .milliseconds(300))
                nadjene = (try? await Karijera.traziFirmu(upit)) ?? []
            }
            if !nadjene.isEmpty {
                VStack(spacing: 0) {
                    ForEach(nadjene.prefix(6)) { f in
                        Button { oznaci(f); centriraj = f.parcela; upit = ""; nadjene = [] } label: {
                            HStack(spacing: 10) {
                                Image(f.slika).resizable().scaledToFit().frame(width: 34, height: 34)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(f.ime).font(.tekst(15, .bold)).foregroundStyle(Color.mastilo).lineLimit(1)
                                    Text(f.vlasnik_ime).font(.tekst(12)).foregroundStyle(Color.sivaTekst)
                                }
                                Spacer()
                            }
                            .padding(.horizontal, 12).padding(.vertical, 8).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        if f.id != nadjene.prefix(6).last?.id { Divider().overlay(Color.kremTamnija) }
                    }
                }
                .mirna()
            }
        }
    }

    private func ucitaj() async {
        do { firme = try await Karijera.mapaGrada(); greska = nil } catch { greska = error.localizedDescription }
    }
}

/// Kartica izabrane zgrade na dnu mape: uslovi i „Zaposli se”, strelica vodi u firmu.
private struct GradKartica: View {
    let firma: Karijera.GradFirma
    let stanje: Karijera.Stanje
    let promena: () -> Void
    let otvori: () -> Void
    let zatvori: () -> Void
    @State private var detalj: Karijera.FirmaDetalj?
    @State private var poruka: String?
    @State private var radi = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                SlicicaZgrade(slika: firma.slika, velicina: 84)
                VStack(alignment: .leading, spacing: 2) {
                    Text(firma.ime).font(.naslov(22)).tracking(-0.5).lineLimit(2).minimumScaleFactor(0.8)
                    Text(firma.korporacija ? "Uvek otvorena, prima početnike" : "\(Karijera.naziviNivoa[min(max(firma.nivo, 1), 5) - 1]), \(firma.vlasnik_ime)")
                        .font(.tekst(15)).foregroundStyle(Color.sivaTekst).lineLimit(2)
                }
                Spacer(minLength: 0)
                KrugDugme(ikonica: "xmark", opis: "Zatvori", radnja: zatvori).frame(maxHeight: .infinity, alignment: .top)
            }
            .fixedSize(horizontal: false, vertical: true)
            BrojeviURedu(stavke: brojevi)
            if let poruka { Text(poruka).font(.tekst(15, .semibold)).fixedSize(horizontal: false, vertical: true) }
            HStack(spacing: 10) {
                if mozeDaSeZaposli {
                    Button("Zaposli se") { Task { await zaposli() } }.buttonStyle(.primarno).disabled(radi || detalj == nil)
                    Button(action: otvori) { Image(systemName: "chevron.right") }.buttonStyle(.sekundarno).frame(width: 60).accessibilityLabel("Otvori firmu")
                } else {
                    Button("Uđi u firmu", action: otvori).buttonStyle(.primarno)
                }
            }
        }
        .padding(16)
        .background(Color.krem, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .task { detalj = try? await Karijera.firma(firma.id) }
    }

    private var mozeDaSeZaposli: Bool {
        !firma.korporacija && !stanje.uProbnom && stanje.posao?.id != firma.id && !stanje.firme.contains { $0.id == firma.id }
    }

    private var brojevi: [(vrednost: String, naziv: String)] {
        if firma.korporacija { return [("40%", "plata"), ("×1", "sve oblasti"), ("10", "rundi dnevno")] }
        guard let d = detalj else { return [("–", "plata"), ("–", "rekord"), ("–", "zaposlenih")] }
        return [(["skrt": "50%", "izdasan": "80%"][d.udeo] ?? "65%", "plata"), ("\(d.rekord)", "rekord"), ("\(d.zaposlenih)", "zaposlenih")]
    }

    private func zaposli() async {
        radi = true; defer { radi = false }
        do { _ = try await Karijera.zaposliSe(firma.id); Zvuk.pusti(.karijeraZvono, jacina: 0.6); promena(); otvori() }
        catch { poruka = error.localizedDescription }
    }
}
