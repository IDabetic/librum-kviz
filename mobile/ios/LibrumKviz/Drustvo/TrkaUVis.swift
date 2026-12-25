import SwiftUI

/// Tempo jedne trke: koliko traje i koliko računar napreduje u sekundi.
protocol TrkaTempo { static var sekundi: Double { get }; static var tempo: Double { get } }
enum SkejterTempo: TrkaTempo { static let sekundi = 90.0, tempo = 1.7 }
enum NeboderTempo: TrkaTempo { static let sekundi = 90.0, tempo = 0.3 }
typealias SkejterTrka = TrkaUVis<SkejterTempo>
typealias NeboderTrka = TrkaUVis<NeboderTempo>

/// Trka u visinu: svako igra na svom telefonu sa istim semenom, a vidi se dokle je ko stigao.
struct TrkaUVis<T: TrkaTempo>: DrustvenaIgra {
    struct Javno: Codable, Equatable { var seme: UInt32; var visine: [Int: Int]; var poeni: [Int: Int]; var rok: Date?; var pocetak: Date; var gotovo: Bool; var faza: String }
    struct Tajno: Codable, Equatable {}
    let seme: UInt32, pocetak: Date
    private(set) var visine: [Int: Int], poeni: [Int: Int]
    private(set) var rok: Date?
    private(set) var gotovo = false
    let faza = "trka"
    private enum CodingKeys: String, CodingKey { case seme, pocetak, visine, poeni, rok, gotovo }

    init(mesta: [Int], seme: UInt32, sada: Date) {
        self.seme = seme; pocetak = sada.addingTimeInterval(4)
        visine = Dictionary(uniqueKeysWithValues: mesta.map { ($0, 0) }); poeni = visine
        rok = pocetak.addingTimeInterval(T.sekundi)
    }
    /// niz = [visina, poeni]. shortcut: visinu javlja telefon igrača; gornja granica po sekundi hvata samo grubu prevaru.
    mutating func primi(_ p: PotezDrustva, od mesto: Int, sada: Date) {
        guard !gotovo, let n = p.niz, n.count == 2, let v = visine[mesto], n[0] >= v, Double(n[0]) <= max(0, sada.timeIntervalSince(pocetak) + 3) * T.tempo * 9, n[1] >= 0 else { return }
        visine[mesto] = n[0]; poeni[mesto] = n[1]
    }
    mutating func istek(sada: Date) { gotovo = true; rok = nil }
    func javno() -> Javno { Javno(seme: seme, visine: visine, poeni: poeni, rok: rok, pocetak: pocetak, gotovo: gotovo, faza: faza) }
    func tajno(_ mesto: Int) -> Tajno? { nil }
    func bot(_ mesto: Int, _ r: inout Slucajno) -> PotezDrustva? {
        guard !gotovo else { return nil }
        let t = Date().timeIntervalSince(pocetak); guard t > 0 else { return nil }
        let v = visine[mesto]! + 1 + Int(r.sledeci() * T.tempo * 4)
        return Double(v) < t * T.tempo * (1 + Double(mesto % 4) * 0.2) ? PotezDrustva(niz: [v, v * 13]) : nil
    }
}

/// Lica ostalih uz desnu ivicu, sa strelicom i razlikom kad su van ekrana.
struct TrkaLica: View {
    let ostali: [(ime: String, avatar: String?, visina: Int)]
    let moja: Int
    let y: (Int) -> Double
    let dno: Double
    let sirina: Double

    var body: some View {
        ForEach(Array(ostali.enumerated()), id: \.offset) { _, o in
            let y = y(o.visina), van = y < 130 || y > dno - 40
            HStack(spacing: 4) {
                AvatarSlika(avatar: o.avatar, velicina: 30).padding(2).background(.white, in: Circle())
                if van { Image(systemName: y < 130 ? "arrow.up" : "arrow.down").font(.system(size: 12, weight: .black)); Text("\(abs(o.visina - moja))").font(.naslov(14)) }
            }
            .foregroundStyle(.white).padding(.trailing, van ? 8 : 0).background(Color.tinta.opacity(van ? 0.7 : 0), in: RoundedRectangle(cornerRadius: 17))
            .position(x: sirina - 40, y: min(max(y, 130), dno - 40)).animation(.easeOut(duration: 1), value: o.visina)
        }
    }
}

/// Okvir trke: odbrojavanje na startu, mesto i vreme, pa poredak na kraju.
struct TrkaOkvir<T: TrkaTempo, Igra: View>: View {
    let soba: SobaDrustva<TrkaUVis<T>>
    let moja: Int
    let krenuo: Bool
    /// Rodni nastavak je u reči: „12. polica”, „12. sprat”.
    let jedinica: String
    @ViewBuilder let igra: Igra
    private var j: TrkaUVis<T>.Javno { soba.javno! }
    private func visina(_ m: Int) -> Int { m == soba.mojeMesto ? max(j.visine[m] ?? 0, moja) : j.visine[m] ?? 0 }
    private var red: [Int] { soba.svaMesta.sorted { (visina($0), j.poeni[$0] ?? 0) > (visina($1), j.poeni[$1] ?? 0) } }

    var body: some View {
        ZStack(alignment: .top) {
            igra
            HStack { Text("\((red.firstIndex(of: soba.mojeMesto) ?? 0) + 1). mesto").font(.naslov(22)); Spacer(); if let r = j.rok { Odbrojavanje(rok: r) } }
                .foregroundStyle(.white).padding(.horizontal, 14).frame(height: 40).background(.black.opacity(0.32), in: RoundedRectangle(cornerRadius: 11)).padding(.horizontal, 12).padding(.top, 54)
            if !krenuo {
                TimelineView(.periodic(from: .now, by: 0.2)) { v in
                    let s = Int(j.pocetak.timeIntervalSince(v.date).rounded(.up))
                    Text(s > 0 ? "\(s)" : "Kreni!").font(.naslov(130)).foregroundStyle(Color.tinta).minimumScaleFactor(0.5).lineLimit(1).frame(maxHeight: .infinity)
                }.allowsHitTesting(false)
            }
            if j.gotovo { kraj }
        }
    }

    private var kraj: some View {
        VStack(alignment: .leading, spacing: 14) {
            Spacer()
            AvatarSlika(avatar: soba.avatar(red[0]), velicina: 130)
            Text(red[0] == soba.mojeMesto ? "Najviši si!" : "\(soba.ime(red[0])) je na vrhu").font(.naslov(48)).tracking(-1.9).fixedSize(horizontal: false, vertical: true)
            ForEach(Array(red.enumerated()), id: \.element) { i, m in
                HStack(spacing: 12) { Text("\(i + 1)").font(.naslov(22)).frame(width: 26); AvatarSlika(avatar: soba.avatar(m), velicina: 42); Text(soba.ime(m)).font(.tekst(18, .bold)); Spacer(); Text("\(visina(m)). \(jedinica)").font(.tekst(17, .bold)).monospacedDigit() }
            }
            Spacer()
            if soba.domacin { Button("Igramo ponovo") { soba.zapocni() }.buttonStyle(.primarno) }
        }
        .foregroundStyle(Color.tinta).padding(22).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading).background(Color.zuta.ignoresSafeArea()).environment(\.colorScheme, .light)
        .onAppear { Muzika.stani(); Zvuk.pusti(.pobeda, jacina: 0.5) }
    }
}
