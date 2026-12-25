import SwiftUI

/// Survival igre sa 10 života: PRO kviz (opšti fond, Risk) i Book kviz (književnost).
enum Survival {
    case pro, book
    var naslov: String { self == .pro ? "PRO kviz" : "Book kviz" }
    var fond: Fond { self == .pro ? .opste : .book }
    var tabela: String { self == .pro ? "survivor_sessions" : "book_sessions" }
    var imaRisk: Bool { self == .pro }
    var maskota: Maskota { self == .pro ? .lumi : .zig }
}

/// PRO i Book kviz: 10 života, survival, rezultat ide na rang listu za prijavljene.
struct ProKvizView: View {
    var vrsta: Survival = .pro
    @Environment(Sesija.self) private var sesija
    @Environment(Napredak.self) private var napredak
    @Environment(\.dismiss) private var zatvori

    @State private var igra = ProKviz()
    @State private var spil: Spil?
    @State private var dopunaRadi = false
    /// Survival troši više od jednog paketa; nov stiže pre nego što špil krene ispočetka (pitanja se ne ponavljaju).
    private static let dopunaIspod = 15
    @State private var pitanje: Prikaz?
    @State private var kljuc = UUID()
    @State private var sekundi = ProKviz.sekundi
    @State private var eliminisani: Set<Int> = []
    @State private var poruka: String?
    @State private var greska: String?
    @State private var pocetak = Date()
    @State private var sacuvano = false
    @State private var potvrdaIzlaska = false
    @State private var pomocIskoriscena = false
    @State private var zbirMs = 0
    @State private var brojMs = 0

    var body: some View {
        ZStack {
            if let greska {
                VStack(spacing: 14) {
                    Naslov(tekst: "Pitanja nisu stigla", velicina: 26)
                    Text(greska).font(.tekst(15)).foregroundStyle(Color.sivaTekst).multilineTextAlignment(.center)
                    Button("Nazad") { zatvori() }.buttonStyle(.primarno)
                }
                .padding(24).mirna().padding(24)
            } else if igra.gotovo {
                kraj
            } else if let pitanje {
                ScrollView {
                    VStack(spacing: 14) {
                        zaglavlje
                        if igra.riskAktivan {
                            Text("Risk aktivan: duplo dobit, duplo gubitak").font(.tekst(14, .bold))
                                .frame(maxWidth: .infinity).padding(12).pop(.zuta, radijus: 14)
                        }
                        PitanjeKartica(oznaka: pitanje.zanr.map { "Pitanje \(igra.stigao + 1), \($0)" } ?? "Pitanje \(igra.stigao + 1)", prikaz: pitanje, sekundi: sekundi, eliminisani: eliminisani, boja: vrsta == .pro ? .ljubicasta : Color(hex: 0x1B7A5A)) { izabran, ms in
                            zbirMs += ms; brojMs += 1
                            odgovori(izabran == pitanje.tacan)
                        }
                        .id(kljuc)
                        pomoci(pitanje)
                    }
                    .padding(16)
                }
            } else {
                UcitavanjeMaskota(maskota: .lumi, tekst: "Spremam pitanja…")
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ekranPitanja()
        .overlay(alignment: .top) {
            if let poruka {
                Text(poruka).font(.tekst(15, .bold)).multilineTextAlignment(.center)
                    .padding(.horizontal, 18).padding(.vertical, 12).pop(.zuta, radijus: 16).padding(.top, 70).padding(.horizontal, 24)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .overlay {
            if potvrdaIzlaska {
                Dijalog(naslov: "Prekidaš partiju?", tekst: sesija.prijavljen ? "Rezultat do sada se upisuje na rang listu." : "Rezultat se ne čuva bez naloga.",
                        potvrda: "Prekini", odustani: "Nastavi") {
                    Task { await sacuvaj(); zatvori() }
                } zatvori: { potvrdaIzlaska = false }
            }
        }
        .animation(.spring(duration: 0.3), value: poruka)
        .task { await ucitaj() }
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
    }

    private var zaglavlje: some View {
        HStack(spacing: 18) {
            KrugDugme(ikonica: "xmark", opis: "Prekini") { potvrdaIzlaska = true }
            Spacer()
            pokazatelj("Niz", "flame.fill", igra.kombo)
            pokazatelj("Poeni", "star.fill", igra.poeni)
            pokazatelj("Životi", "heart.fill", igra.zivoti)
        }
    }

    private func pokazatelj(_ naziv: String, _ ikonica: String, _ vrednost: Int) -> some View {
        Label("\(vrednost)", systemImage: ikonica).labelStyle(TesnaOznaka()).font(.tekst(18, .bold)).monospacedDigit()
            .contentTransition(.numericText()).foregroundStyle(Color.mastilo)
            .accessibilityElement(children: .ignore).accessibilityLabel("\(naziv): \(vrednost)")
    }

    private func pomoci(_ p: Prikaz) -> some View {
        VStack(spacing: 8) {
            // PRO broji svoje pomoći (osvajaju se na pragovima); nagoveštaj sklanja jedan netačan odgovor.
            PomociTraka(iskoriscena: $pomocIskoriscena,
                        polaPola: igra.polaPola > 0 && eliminisani.isEmpty ? {
                            igra.polaPola -= 1; igra.iskorisceno.polaPola += 1
                            eliminisani = Set((0..<4).filter { $0 != p.tacan }.shuffled().prefix(2))
                        } : nil,
                        nagovestaj: eliminisani.count < 2 ? {
                            if let i = (0..<4).filter({ $0 != p.tacan && !eliminisani.contains($0) }).randomElement() { eliminisani.insert(i) }
                        } : nil,
                        vreme: igra.dodatnoVreme > 0 && sekundi == ProKviz.sekundi ? {
                            igra.dodatnoVreme -= 1; igra.iskorisceno.dodatnoVreme += 1; sekundi += 15
                        } : nil,
                        preskok: igra.preskoci > 0 ? { if igra.iskoristiPreskok() { sledece() } } : nil)
            // Risk je ulog, ne pomoć: ne troši dnevni fond.
            if vrsta.imaRisk { pomoc("Risk", "×2", aktivno: igra.riskDostupan, izFonda: false) { igra.aktivirajRisk() } }
        }
    }

    /// Pomoć iz dnevnog fonda (7 za sve igre), jednom po partiji; Risk ide mimo fonda.
    private func pomoc(_ naziv: String, _ ostalo: String, aktivno: Bool, izFonda: Bool = true, vrsta: String = "polaPola", radnja: @escaping () -> Void) -> some View {
        let aktivno = aktivno && (!izFonda || (!pomocIskoriscena && napredak.pomociOstalo() > 0))
        return Button {
            if izFonda {
                guard napredak.iskoristiPomoc(vrsta) else { return }
                pomocIskoriscena = true
            }
            radnja()
        } label: {
            Text("\(naziv) \(ostalo)").font(.tekst(17, .heavy)).foregroundStyle(aktivno ? Color.tinta : .white.opacity(0.6))
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(aktivno ? Color.zuta : .white.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(!aktivno)
        .foregroundStyle(Color.mastilo)
    }

    private var kraj: some View {
        VStack(alignment: .leading, spacing: 0) {
            RezultatGlava(igra: vrsta.naslov, boja: vrsta == .pro ? .ljubicasta : Color(hex: 0x1B7A5A), veliko: igra.poeni.formatted(.number.locale(.srpski)), uz: "poena",
                          tacno: ishodi.suffix(10).map(\.tacno), zatvori: { zatvori() }) { Color.clear.frame(width: 44, height: 1) }
            VStack(alignment: .leading, spacing: 20) {
                Naslov(tekst: "Kraj igre", velicina: 28)
                BrojeviURedu(stavke: [("\(igra.stigao)", "pitanja"), ("\(igra.tacnih)", "tačnih"), ("\(igra.najboljiKombo)", "najbolji niz")])
                if !sesija.prijavljen {
                    Text("Prijavi se da rezultat ode na rang listu.").font(.tekst(16)).foregroundStyle(Color.sivaTekst)
                }
            }
            .padding(18)
            Spacer()
            Button("Igraj ponovo") { Task { await ucitaj(ponovo: true) } }.buttonStyle(.primarno).padding(.horizontal, 18).padding(.bottom, 12)
        }
        .task { await sacuvaj() }
    }

    private func ucitaj(ponovo: Bool = false) async {
        do {
            if spil == nil || ponovo { spil = Spil(try await PaketPitanja.deljeni.ucitaj(vrsta.fond)) }
            if ponovo { igra = ProKviz(); sacuvano = false; pocetak = Date() }
            if vrsta == .book { igra.porukaZa50 = "Književni majstor!" }
            sledece()
        } catch {
            greska = error.localizedDescription
        }
    }

    /// Ishodi pitanja za težinu (samo PRO; Book je druga tabela).
    @State private var ishodi: [(id: String?, tacno: Bool)] = []

    private func odgovori(_ tacan: Bool) {
        ishodi.append((pitanje?.id, tacan))
        let zivota = igra.zivoti
        if let p = igra.odgovor(tacan: tacan) { javi(p) }
        // Posle zvuka netačnog odgovora (PitanjeKartica) kratak „izgubljen život”.
        if igra.zivoti < zivota { DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { Zvuk.pusti(.zivot, jacina: 0.4) } }
        if !igra.gotovo { sledece() }
    }

    private func sledece() {
        eliminisani = []
        sekundi = ProKviz.sekundi
        pitanje = spil?.sledece()
        kljuc = UUID()
        guard let ostalo = spil?.ostalo, ostalo < Self.dopunaIspod, !dopunaRadi else { return }
        dopunaRadi = true
        Task {
            if let nova = try? await PaketPitanja.deljeni.ucitaj(vrsta.fond) { spil?.dodaj(nova) }
            dopunaRadi = false
        }
    }

    private func javi(_ tekst: String) {
        poruka = tekst
        Task { try? await Task.sleep(for: .seconds(2.5)); if poruka == tekst { poruka = nil } }
    }

    /// Upis u survivor_sessions; samo jednom i samo ako je bar jedno pitanje odgovoreno.
    private func sacuvaj() async {
        guard !sacuvano, igra.stigao > 0 else { return }
        sacuvano = true
        zavrsiPartiju(napredak, sesija, igra: vrsta == .pro ? "pro" : "book", poeni: igra.poeni, tacnih: igra.tacnih, netacnih: igra.netacnih,
                      kategorija: vrsta == .pro ? "Opšte znanje" : "Knjige", prosekMs: prosek(zbirMs, brojMs),
                      odgovori: vrsta == .pro ? Array(ishodi.suffix(100)) : [])
        guard let id = sesija.korisnikId, let token = try? await sesija.vazeciToken() else { return }
        let sekundi = Int(Date().timeIntervalSince(pocetak))
        let red = vrsta == .pro ? igra.red(korisnik: id, sekundi: sekundi) : igra.redBook(korisnik: id, sekundi: sekundi)
        try? await Supabase.deljeni.upisi(vrsta.tabela, red, token: token)
    }
}
