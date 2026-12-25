import SwiftUI

struct Liga: Decodable, Identifiable, Equatable {
    struct Clan: Decodable, Equatable { let ime: String; let avatar: String?; let ja: Bool; let bodovi: Int; let partija: Int; let pobeda: Int }
    let id: String; let kod: String; let naziv: String; let tabela: [Clan]

    static func pozovi(_ f: String, _ p: [String: Any] = [:]) async throws -> [Liga] { try await Supabase.deljeni.rpc(f, p, token: try await DrustvoServer.token()) }
    #if DEBUG
    static let proba = Liga(id: "p", kod: "PET234", naziv: "Petkom kod Pere", tabela: [("Luna", 47, 6, 3), ("Ti", 41, 6, 2), ("Max", 32, 5, 1), ("Sara", 19, 4, 0), ("Đole", 0, 0, 0)].map { Clan(ime: $0.0, avatar: $0.0 == "Ti" ? nil : AvatarSlika.bota($0.0), ja: $0.0 == "Ti", bodovi: $0.1, partija: $0.2, pobeda: $0.3) })
    #endif
}

/// Liga društva: ekipa koja stalno igra zajedno, sa tabelom koja kreće ispočetka svakog meseca.
struct LigaView: View {
    var kod: String? = nil
    @Environment(\.dismiss) private var zatvori
    @State private var lige: [Liga]?
    @State private var izabrana: String?
    @State private var dodaje = false
    @State private var unos = ""
    @State private var greska: String?
    @State private var radi = false
    @State private var izlaziIz: Liga?
    private var liga: Liga? { lige?.first { $0.id == izabrana } ?? lige?.first }
    private var mesec: String { Date().formatted(.dateTime.month(.wide).locale(Locale(identifier: "sr_Latn_RS"))) }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                KrugDugme(ikonica: dodaje && lige?.isEmpty == false ? "xmark" : "chevron.left", opis: "Nazad") { if dodaje, lige?.isEmpty == false { dodaje = false } else { zatvori() } }
                Spacer()
                if let liga, !dodaje {
                    ShareLink(item: "Uđi u ligu „\(liga.naziv)” u Librum igrama! Kod: \(liga.kod), \(linkPoziva("liga", liga.kod))") { Image(systemName: "square.and.arrow.up").font(.system(size: 20, weight: .bold)).frame(width: 44, height: 44) }.accessibilityLabel("Pozovi u ligu")
                    KrugDugme(ikonica: "plus", opis: "Nova liga") { dodaje = true }
                    KrugDugme(ikonica: "rectangle.portrait.and.arrow.right", opis: "Izađi iz lige") { izlaziIz = liga }
                }
            }
            .foregroundStyle(Color.mastilo).padding(.horizontal, 6)
            if lige == nil {
                if let greska { StanjeEkrana(maskota: .lumi, naslov: "Ne ide", tekst: greska, dugme: "Probaj ponovo") { Task { await ucitaj() } }.padding(18) } else { UcitavanjeMaskota(tekst: "Otvaram ligu…") }
            } else if dodaje || liga == nil { nova } else if let liga { tabela(liga) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top).background(Papir())
        .toolbar(.hidden, for: .navigationBar).toolbar(.hidden, for: .tabBar)
        .overlay { if let l = izlaziIz { Dijalog(naslov: "Izlaziš iz lige?", tekst: "Bodovi u ligi „\(l.naziv)” ti ostaju ako se vratiš istog meseca.", potvrda: "Izađi", odustani: "Ostani", opasno: true) { izlaziIz = nil; Task { await uradi("liga_izadji", ["p_id": l.id]) } } zatvori: { izlaziIz = nil } } }
        .task { await ucitaj() }
    }

    private func ucitaj() async {
        #if DEBUG
        if let p = UserDefaults.standard.string(forKey: "liga") { lige = p == "prazno" ? [] : [Liga.proba]; return }
        #endif
        greska = nil
        do { if let kod { lige = try await Liga.pozovi("liga_udji", ["p_kod": kod]) } else { lige = try await Liga.pozovi("liga_moje") }; if let kod { izabrana = lige?.first { $0.kod == kod }?.id } } catch { greska = Self.poruka(error) }
    }
    private func uradi(_ f: String, _ p: [String: Any]) async {
        radi = true; greska = nil; defer { radi = false }
        do {
            let pre = Set((lige ?? []).map(\.id)); let n = try await Liga.pozovi(f, p)
            lige = n; izabrana = n.first { !pre.contains($0.id) }?.id ?? n.first?.id; dodaje = false; unos = ""
        } catch { greska = Self.poruka(error) }
    }
    private static func poruka(_ g: Error) -> String {
        let p = (g as? Supabase.Greska)?.poruka ?? g.localizedDescription
        return p.contains("liga ne postoji") ? "Nema lige sa tim kodom." : p.contains("prijava") ? "Za ligu je potrebna prijava." : p.prefix(1).uppercased() + p.dropFirst()
    }

    private var nova: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Naslov(tekst: "Liga društva", velicina: 52)
                Text("Jednom okupite ekipu, a svaka partija bilo koje igre nosi bodove. Prvi 10, drugi 7, treći 5. Svakog meseca tabela kreće ispočetka.").font(.tekst(17)).foregroundStyle(Color.sivaTekst)
                TextField("Ime lige ili kod", text: $unos).font(.tekst(20, .bold)).autocorrectionDisabled().padding(.horizontal, 16).frame(height: 56).background(Color.udubljeno, in: RoundedRectangle(cornerRadius: 15)).onChange(of: unos) { _, n in unos = String(n.prefix(24)) }
                if let greska { Text(greska).font(.tekst(15, .semibold)).foregroundStyle(Color.crvena) }
                Button("Napravi ligu") { Task { await uradi("liga_napravi", ["p_naziv": unos]) } }.buttonStyle(.primarno).disabled(radi || unos.trimmingCharacters(in: .whitespaces).count < 2)
                Button("Uđi kodom") { Task { await uradi("liga_udji", ["p_kod": unos]) } }.buttonStyle(.sekundarno).disabled(radi || unos.trimmingCharacters(in: .whitespaces).count != 6)
            }
            .padding(18)
        }
    }

    private func tabela(_ l: Liga) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                if let sve = lige, sve.count > 1 {
                    ScrollView(.horizontal) { HStack(spacing: 18) { ForEach(sve) { x in Button { izabrana = x.id } label: { Text(x.naziv).font(.tekst(17, .bold)).foregroundStyle(x.id == l.id ? Color.mastilo : .sivaTekst).frame(minHeight: 44).overlay(alignment: .bottom) { if x.id == l.id { Rectangle().fill(Color.zuta).frame(height: 4) } } } } }.padding(.horizontal, 18) }.scrollIndicators(.hidden)
                }
                Naslov(tekst: l.naziv, velicina: 46).padding(.horizontal, 18)
                Text(mesec.prefix(1).uppercased() + mesec.dropFirst()).font(.tekst(18, .semibold)).foregroundStyle(Color.sivaTekst).padding(.horizontal, 18)
                postolje(l).padding(.top, 18)
                Daska()
                VStack(spacing: 0) {
                    ForEach(Array(l.tabela.enumerated()), id: \.offset) { i, c in
                        HStack(spacing: 12) {
                            Text("\(i + 1)").font(.naslov(20)).frame(width: 28, alignment: .leading); AvatarSlika(avatar: c.avatar, velicina: 42)
                            VStack(alignment: .leading, spacing: 1) { Text(c.ime).font(.tekst(18, c.ja ? .heavy : .semibold)).lineLimit(1); Text(c.partija == 0 ? "Ovog meseca još bez partije" : "Partije: \(c.partija), pobede: \(c.pobeda)").font(.tekst(14)).foregroundStyle(Color.sivaTekst) }
                            Spacer(); Text("\(c.bodovi)").font(.naslov(26)).monospacedDigit()
                        }
                        .padding(.horizontal, 18).frame(minHeight: 66).background(c.ja ? Color.zuta.opacity(0.2) : .clear).accessibilityElement(children: .combine)
                    }
                }
            }
            .padding(.bottom, 30)
        }
        .refreshable { await ucitaj() }
    }
    /// Prva trojica stoje na hrpama knjiga.
    private func postolje(_ l: Liga) -> some View {
        let r = l.tabela.prefix(3).filter { $0.bodovi > 0 }, red = r.count == 3 ? [1, 0, 2] : Array(r.indices), knjiga = [5, 3, 2], boje: [Color] = [.zuta, .teal, .narandzasta, .crvena, .nebo]
        return HStack(alignment: .bottom, spacing: 10) {
            ForEach(red, id: \.self) { i in
                VStack(spacing: 0) {
                    AvatarSlika(avatar: r[i].avatar, velicina: i == 0 ? 92 : 70).padding(.bottom, 4)
                    ForEach(0..<knjiga[i], id: \.self) { k in RoundedRectangle(cornerRadius: 4).fill(boje[(k + i * 2) % 5]).frame(height: 24).overlay(alignment: .leading) { Rectangle().fill(.white.opacity(0.7)).frame(width: 7).padding(.leading, 12) }.padding(.horizontal, CGFloat((k * 7 + i * 3) % 12)) }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, 22).accessibilityHidden(true)
    }
}
