import SwiftUI

/// Dugme za izlaz, isto kao u sobama; pita samo kad je partija u toku.
private struct IzlazIgre: ViewModifier {
    let uToku: Bool
    var gde: Alignment = .topLeading
    @Environment(\.dismiss) private var zatvori
    @State private var izlazi = false
    func body(content: Content) -> some View {
        content
            .overlay(alignment: gde) { KrugDugme(ikonica: "xmark", opis: "Izađi") { if uToku { izlazi = true } else { zatvori() } }.background(.white, in: Circle()).environment(\.colorScheme, .light).padding(.leading, 8) }
            .overlay { if izlazi { Dijalog(naslov: "Izlaziš iz igre?", tekst: "Partija se ne čuva.", potvrda: "Izađi", odustani: "Ostani", opasno: true) { zatvori() } zatvori: { izlazi = false } } }
            .toolbar(.hidden, for: .navigationBar).toolbar(.hidden, for: .tabBar).bezSvajpaNazad().statusBarHidden()
            .onAppear { UIApplication.shared.isIdleTimerDisabled = true }.onDisappear { UIApplication.shared.isIdleTimerDisabled = false; Muzika.stani() }
    }
}

// MARK: Zabranjene reči

/// Radio studio: mikrofon, svetlo „u programu” i ploče na zidu.
private struct Studio: View {
    let gori: Bool
    var body: some View {
        Canvas { g, v in
            let c = Crtac(g: g), w = v.width, h = v.height
            c.kv(0, 0, w, h, 0, 0x5B2A4E)
            for i in 0..<Int(w / 34) + 1 { for j in 0..<Int(h * 0.72 / 34) + 1 where (i + j) % 2 == 0 { let x = Double(i) * 34, y = Double(j) * 34; c.obl([(x + 3, y + 31), (x + 17, y + 3), (x + 31, y + 31)], 0x6B345C) } }
            for (x, y, f) in [(w * 0.1, h * 0.8, UInt32(0xF4B90A)), (w * 0.93, h * 0.77, 0x2FA7DE)] { c.kr(x, y, 44, 0x20162A); c.kr(x, y, 34, 0x32223E); c.kr(x, y, 15, f); c.kr(x, y, 3, 0x20162A) }
            c.kv(0, h * 0.88, w, h * 0.12, 0, 0x8C4A2E); c.kv(0, h * 0.88, w, 7, 0, 0xB4683F)
            let x = w / 2, y = h * 0.845
            c.kv(x - 4, y, 8, 60, 3, 0x20162A); c.kv(x - 42, h * 0.88 + 12, 84, 12, 6, 0x20162A); c.kv(x - 27, y - 66, 54, 84, 27, 0xC9CED8); c.kv(x - 27, y - 24, 54, 9, 0, gori ? 0xFF4B2E : 0x5A6272); for i in 0..<3 { c.kv(x - 17, y - 52 + Double(i) * 9, 34, 4, 2, 0x8D95A5) }
        }
        .ignoresSafeArea().accessibilityHidden(true)
    }
}

struct ZabranjeneReciView: View {
    private enum Korak { case predaja, igra, pregled, kraj }
    private static let rundi = 3
    @State private var korak = Korak.predaja
    @State private var tim = 0
    @State private var odigrano = 0
    @State private var poeni = [0, 0]
    @State private var runda = RundaReci([])
    @State private var spil: [[String]] = []
    @State private var rok = Date()
    @State private var ups = 0
    private static let imena = ["Žuti", "Plavi"], boje: [UInt32] = [0xF4B90A, 0x8FCBFF]

    var body: some View {
        VStack(spacing: 16) {
            HStack(spacing: 10) {
                ForEach(0..<2, id: \.self) { t in Text("\(Self.imena[t]) \(poeni[t])").font(.naslov(20)).foregroundStyle(Color.tinta).padding(.horizontal, 14).frame(height: 40).background(Color(hex: Self.boje[t]).opacity(t == tim || korak == .kraj ? 1 : 0.55), in: RoundedRectangle(cornerRadius: 11)) }
            }
            .frame(maxWidth: .infinity).frame(height: 44).padding(.leading, 40)
            switch korak {
            case .predaja: predaja
            case .igra: igra
            case .pregled: pregled
            case .kraj: kraj
            }
        }
        .foregroundStyle(.white).padding(.horizontal, 18).frame(maxWidth: .infinity, maxHeight: .infinity).background(Studio(gori: korak == .igra)).modifier(IzlazIgre(uToku: korak != .kraj && odigrano + runda.ishodi.count > 0))
        .onAppear {
            Muzika.pusti("zabranjene", jacina: 0.22); mesaj()
            #if DEBUG
            if let k = UserDefaults.standard.string(forKey: "korak"), k != "predaja" { kreni(); if k != "igra" { for i in 0..<7 { runda.dalje(i != 2 && i != 5) }; zavrsi() }; if k == "kraj" { poeni = [14, 11]; korak = .kraj } }
            #endif
        }
    }
    private func mesaj() { var r = Slucajno(seme: .random(in: 0...UInt32.max)); spil = r.promesaj(DrustvoReci.sve.tabu) }

    private var predaja: some View {
        VStack(spacing: 14) {
            Spacer()
            Text("\(Self.imena[tim]) tim").font(.naslov(60)).tracking(-2.6).foregroundStyle(Color(hex: Self.boje[tim]))
            Text("Jedan uzima telefon i objašnjava, tim pogađa. Zabranjene reči se ne smeju izgovoriti. Protivnik gleda preko ramena.").font(.tekst(18, .semibold)).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            Button("Kreni") { kreni() }.buttonStyle(.zuto).padding(.top, 8)
            Spacer(); Spacer()
        }
    }
    private func kreni() { if spil.count < 25 { mesaj() }; runda = RundaReci(spil); rok = Date().addingTimeInterval(60); korak = .igra; Zvuk.pusti(.noviKrug, jacina: 0.5) }
    private func zavrsi() {
        guard korak == .igra else { return }
        poeni[tim] += runda.pogodjeno; spil = runda.reci; korak = .pregled; Zvuk.pusti(.isteklo, jacina: 0.45)
    }

    private var igra: some View {
        VStack(spacing: 14) {
            Odbrojavanje(rok: rok)
            if let t = runda.trenutna {
                VStack(spacing: 0) {
                    Text(t[0].uppercased()).font(.naslov(44)).tracking(-1.2).lineLimit(1).minimumScaleFactor(0.4).padding(.horizontal, 12).frame(maxWidth: .infinity).frame(height: 88).background(Color(hex: Self.boje[tim]))
                    VStack(spacing: 6) { ForEach(t.dropFirst(), id: \.self) { z in HStack(spacing: 10) { Image(systemName: "nosign").font(.system(size: 18, weight: .black)).foregroundStyle(Color(hex: 0xB3261A)).accessibilityHidden(true); Text(z).font(.tekst(23, .bold)); Spacer() }.frame(height: 38) } }.padding(.horizontal, 24).padding(.vertical, 12)
                }
                .foregroundStyle(Color.tinta).background(Color(hex: 0xFFF6E3)).clipShape(RoundedRectangle(cornerRadius: 24)).id(runda.ishodi.count).transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading)).combined(with: .opacity)).modifier(Drmanje(korak: CGFloat(ups)))
            }
            HStack(spacing: 12) {
                dugme("xmark", 0xE2573A, "Izgovorena je zabranjena reč") { withAnimation(.default) { ups += 1 }; if poeni[tim] + runda.pogodjeno > 0 { poeni[tim] -= 1 }; Zvuk.pusti(.netacno, jacina: 0.6); dalje(false) }
                dugme("arrow.right", 0xFFF6E3, "Preskoči") { Zvuk.pusti(.slovoDa, jacina: 0.3); dalje(false) }
                dugme("checkmark", 0x7BD0A4, "Pogođeno") { Zvuk.pusti(.tacno, jacina: 0.5); dalje(true) }
            }
            Spacer(minLength: 0)
        }
        .task { try? await Task.sleep(for: .seconds(60)); if !Task.isCancelled { zavrsi() } }
    }
    private func dalje(_ t: Bool) { withAnimation(.snappy(duration: 0.25)) { runda.dalje(t) }; if runda.trenutna == nil { zavrsi() } }
    private func dugme(_ i: String, _ b: UInt32, _ opis: String, _ r: @escaping () -> Void) -> some View {
        Button(action: r) { Image(systemName: i).font(.system(size: 30, weight: .black)).foregroundStyle(Color.tinta).frame(maxWidth: .infinity).frame(height: 76).background(Color(hex: b), in: RoundedRectangle(cornerRadius: 20)) }.buttonStyle(BezPrigusenja()).accessibilityLabel(opis)
    }

    private var pregled: some View {
        VStack(spacing: 12) {
            Text("Pogođeno: \(runda.pogodjeno)").font(.naslov(42)).tracking(-1.6)
            ScrollView { VStack(spacing: 0) { ForEach(runda.ishodi) { i in HStack { Text(i.rec).font(.tekst(19, .bold)); Spacer(); Image(systemName: i.tacno ? "checkmark" : "xmark").font(.system(size: 17, weight: .black)).foregroundStyle(Color(hex: i.tacno ? 0x166A48 : 0xB3261A)) }.frame(minHeight: 46).accessibilityElement(children: .ignore).accessibilityLabel("\(i.rec), \(i.tacno ? "pogođeno" : "nije")") } }.foregroundStyle(Color.tinta).padding(.horizontal, 16).padding(.vertical, 6).background(Color(hex: 0xFFF6E3), in: RoundedRectangle(cornerRadius: 20)) }.scrollIndicators(.hidden)
            Button(odigrano + 1 == Self.rundi * 2 ? "Kraj, čija je pobeda?" : "Dalje igraju \(tim == 0 ? "plavi" : "žuti")") { odigrano += 1; if odigrano == Self.rundi * 2 { korak = .kraj; Zvuk.pusti(.pobeda, jacina: 0.5) } else { tim = 1 - tim; korak = .predaja } }.buttonStyle(.zuto).padding(.bottom, 10)
        }
    }
    private var kraj: some View {
        VStack(spacing: 14) {
            Spacer()
            Text(poeni[0] == poeni[1] ? "Nerešeno!" : "\(Self.imena[poeni[0] > poeni[1] ? 0 : 1]) pobeđuju!").font(.naslov(56)).tracking(-2.4).multilineTextAlignment(.center)
            Text("\(poeni[0]) : \(poeni[1])").font(.naslov(80)).monospacedDigit()
            Button("Igramo ponovo") { poeni = [0, 0]; odigrano = 0; tim = 0; runda = RundaReci([]); mesaj(); korak = .predaja }.buttonStyle(.zuto)
            Spacer(); Spacer()
        }
    }
}
