import SwiftUI

/// Reči koje je igrač sačuvao, samo na ovom telefonu.
@Observable @MainActor final class MojRecnik {
    static let deljeni = MojRecnik()
    private(set) var reci: [String] = UserDefaults.standard.stringArray(forKey: "moj-recnik") ?? []
    func okreni(_ rec: String) {
        if let i = reci.firstIndex(of: rec) { reci.remove(at: i) } else { reci.insert(rec, at: 0) }
        UserDefaults.standard.set(reci, forKey: "moj-recnik")
    }
    /// Ista ređa reč za sve igrače tog dana.
    static var recDana: String? {
        let z = DrustvoReci.znacenja
        return z.isEmpty ? nil : z[Int(Date().timeIntervalSince1970 / 86_400) * 577 % z.count].rec // 577 je prost broj: susedni dani nisu susedne reči
    }
    /// Reči iz rešenja (ispisane velikim slovima) koje imaju značenje; ako ih nema, reč dana.
    static func izResenja(_ s: String) -> [String] {
        let r = s.split { !$0.isLetter }.map(String.init).filter { $0.count > 1 && $0 == $0.uppercased() }.map { $0.lowercased() }.filter { DrustvoReci.znacenje[$0] != nil }
        return r.isEmpty ? [recDana].compactMap { $0 } : r
    }
}

/// Reč sa značenjem iz Librum Grama i obeleživačem za Moj rečnik.
struct RecZnacenje: View {
    let rec: String
    private var ima: Bool { MojRecnik.deljeni.reci.contains(rec) }
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(rec).font(.naslov(23)).tracking(-0.6)
                Text(DrustvoReci.znacenje[rec] ?? "").font(.tekst(16)).foregroundStyle(Color.sivaTekst).fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: 0)
            Button { withAnimation(.snappy) { MojRecnik.deljeni.okreni(rec) }; Zvuk.pusti(.slovoDa, jacina: 0.3) } label: {
                Image(systemName: ima ? "bookmark.fill" : "bookmark").font(.system(size: 21, weight: .bold)).foregroundStyle(ima ? Color.crvena : .mastilo).frame(width: 44, height: 44)
            }
            .accessibilityLabel(ima ? "Izbaci iz Mog rečnika: \(rec)" : "Sačuvaj u Moj rečnik: \(rec)")
        }
    }
}

struct MojRecnikView: View {
    @State private var trazi = ""
    private var reci: [String] { trazi.isEmpty ? MojRecnik.deljeni.reci : MojRecnik.deljeni.reci.filter { $0.localizedStandardContains(trazi) } }
    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 14) {
                GornjaTraka()
                Naslov(tekst: "Moj rečnik")
                if let d = MojRecnik.recDana {
                    VStack(alignment: .leading, spacing: 6) { Text("Reč dana").font(.tekst(15, .bold)); RecZnacenje(rec: d) }
                        .padding(16).background(Color.zuta.opacity(0.22), in: RoundedRectangle(cornerRadius: 18))
                }
                if MojRecnik.deljeni.reci.isEmpty {
                    StanjeEkrana(maskota: .lumi, naslov: "Još nema reči", tekst: "Dodirni obeleživač pored reči na kraju zagonetke i ona ostaje ovde.")
                } else {
                    if MojRecnik.deljeni.reci.count > 8 { TextField("Traži reč", text: $trazi).font(.tekst(17)).autocorrectionDisabled().padding(.horizontal, 14).frame(height: 48).background(Color.udubljeno, in: RoundedRectangle(cornerRadius: 14)) }
                    ForEach(reci, id: \.self) { r in RecZnacenje(rec: r); Divider() }
                }
            }
            .padding(16)
        }
        .background(Papir()).toolbar(.hidden, for: .navigationBar)
    }
}
