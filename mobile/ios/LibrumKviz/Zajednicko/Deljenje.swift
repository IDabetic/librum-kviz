import SwiftUI

/// Kartica rezultata za Instagram story (9:16) ili objavu (4:5), crta se u sliku i deli.
struct KarticaRezultata: View {
    enum Format { case story, objava }
    let format: Format
    let igra: String
    let naslov: String
    let veliko: String
    let detalji: [String]
    let ilustracija: String?
    let ime: String?
    let avatar: String?
    var boja: Color = .zuta

    var body: some View {
        let story = format == .story
        // Boja igre preko cele slike, ogroman broj, a znak igre i igrač stoje na dasci.
        VStack(alignment: .leading, spacing: 0) {
            Text(igra).font(.system(size: 52, weight: .bold))
            Text(naslov).font(.system(size: story ? 104 : 88, weight: .heavy)).tracking(-3).lineLimit(2).minimumScaleFactor(0.6)
            Text(veliko).font(.system(size: story ? 440 : 330, weight: .heavy)).tracking(-18).monospacedDigit().lineLimit(1).minimumScaleFactor(0.3)
            Text(detalji.joined(separator: ", ")).font(.system(size: 52, weight: .semibold))
            Spacer(minLength: 20)
            HStack(alignment: .bottom, spacing: 40) {
                if let ilustracija { Image(ilustracija).resizable().scaledToFit().frame(maxWidth: 460, maxHeight: story ? 560 : 340, alignment: .bottom) }
                Spacer(minLength: 0)
                if ime != nil { AvatarSlika(avatar: avatar, velicina: story ? 300 : 220) }
            }
            Daska().scaleEffect(y: 3, anchor: .bottom).padding(.horizontal, -72)
            HStack {
                Text(ime.map { "\($0) te izaziva" } ?? "Možeš li bolje?").lineLimit(1).minimumScaleFactor(0.6)
                Spacer()
                Text("kviz.librum.club")
            }
            .font(.system(size: 44, weight: .bold)).padding(.top, 44)
        }
        .foregroundStyle(boja.slova)
        .padding(.horizontal, 72).padding(.vertical, story ? 170 : 64)
        .frame(width: 1080, height: story ? 1920 : 1350)
        .background(boja)
        .environment(\.colorScheme, .light)
    }
}

/// Dugme „Podeli”: pravi sliku za story ili objavu i otvara sistemsko deljenje (Instagram, poruke…).
struct PodeliRezultat: View {
    let igra: String
    let naslov: String
    let veliko: String
    let detalji: [String]
    var ilustracija: String? = nil
    var boja: Color = .zuta
    /// Ključ igre i poeni za objavu u kartici Igrači (rezultat ostaje i u toku zajednice).
    var objava: (igra: String, poeni: Int)? = nil
    @State private var objavljeno = false
    @Environment(Sesija.self) private var sesija
    @Environment(Napredak.self) private var napredak
    @State private var izbor = false

    var body: some View {
        Button { izbor = true } label: {
            Image(systemName: "square.and.arrow.up").font(.system(size: 17, weight: .bold)).frame(width: 44, height: 44).contentShape(Rectangle())
        }
        .accessibilityLabel("Podeli rezultat")
        .sheet(isPresented: $izbor) {
            VStack(spacing: 16) {
                Text("Podeli rezultat").font(.naslov(26))
                HStack(spacing: 14) {
                    ForEach([KarticaRezultata.Format.story, .objava], id: \.self) { f in
                        if let slika = slika(f) {
                            ShareLink(item: Image(uiImage: slika), preview: SharePreview("Librum igre", image: Image(uiImage: slika))) {
                                VStack(spacing: 8) {
                                    Image(uiImage: slika).resizable().scaledToFit().frame(height: 220)
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                    Text(f == .story ? "Story" : "Objava").font(.tekst(15, .bold)).foregroundStyle(Color.mastilo)
                                }
                            }
                        }
                    }
                }
                Text("Izaberi format, pa Instagram ili gde god želiš.").font(.tekst(13)).foregroundStyle(Color.sivaTekst)
                if let objava, sesija.prijavljen {
                    Button {
                        Task {
                            try? await Zajednica.objavi(sesija, vrsta: "rezultat", tekst: naslov, igra: objava.igra, poeni: objava.poeni)
                            objavljeno = true
                        }
                    } label: { Label(objavljeno ? "Objavljeno u Igračima" : "Objavi u Igračima", systemImage: objavljeno ? "checkmark" : "person.2") }
                    .buttonStyle(.zuto).disabled(objavljeno)
                }
            }
            .padding(20)
            .presentationDetents([.fraction(0.62), .large])
        }
    }

    @MainActor private func slika(_ f: KarticaRezultata.Format) -> UIImage? {
        let r = ImageRenderer(content: KarticaRezultata(format: f, igra: igra, naslov: naslov, veliko: veliko, detalji: detalji, ilustracija: ilustracija,
                                                        ime: sesija.nadimak, avatar: sesija.avatar ?? napredak.s.avatar, boja: boja))
        r.scale = 1
        return r.uiImage
    }
}

extension KarticaRezultata.Format: Hashable {}
