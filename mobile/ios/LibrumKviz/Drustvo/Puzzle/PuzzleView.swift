import SwiftUI

/// Zid galerije: tapet, lajsna i svetlo iznad rama.
private struct Galerija: View {
    var body: some View {
        Canvas { g, v in
            let c = Crtac(g: g), w = v.width, h = v.height
            c.kv(0, 0, w, h, 0, 0x1F6B5C)
            for i in 0..<Int(w / 40) + 1 { for j in 0..<Int(h * 0.84 / 40) + 1 { let x = Double(i) * 40 + (j % 2 == 0 ? 0 : 20), y = Double(j) * 40; c.obl([(x, y + 9), (x + 7, y + 20), (x, y + 31), (x - 7, y + 20)], 0x277A69) } }
            c.kv(0, h * 0.84, w, 8, 0, 0xF2E4C4); c.kv(0, h * 0.84 + 8, w, h * 0.09, 0, 0x174F44); c.kv(0, h * 0.92, w, h * 0.08, 0, 0x9A5B34); for i in 0..<5 { c.obl([(w * (Double(i) * 0.25), h * 0.92), (w * (Double(i) * 0.25) + 3, h * 0.92), (w * (Double(i) * 0.36 - 0.2), h), (w * (Double(i) * 0.36 - 0.2) - 5, h)], 0x7E4826) }
        }
        .ignoresSafeArea().accessibilityHidden(true)
    }
}

struct PuzzleView: View {
    let soba: SobaDrustva<Puzzle>
    @State private var tabla: [Int] = []
    @State private var izabran: Int?
    @State private var komadi: [UIImage] = []
    @State private var nema = false
    @State private var odgovor: Int?
    private var j: Puzzle.Javno { soba.javno! }

    var body: some View {
        VStack(spacing: 12) {
            HStack { Spacer(); if let r = j.rok { Odbrojavanje(rok: r) }; Spacer() }.frame(height: 44)
            if j.korak == .kraj { opis.padding(.horizontal, 18); KrajReci(soba: soba, naslov: "Oko sokolovo!", poeni: j.poeni) } else {
                LicaReci(soba: soba, poeni: j.korak == .trka ? j.napredak : j.poeni, gotovi: j.korak == .trka ? j.napredak.filter { $0.value == Puzzle.komada }.map(\.key) : j.odgovorili)
                Spacer(minLength: 0)
                ram
                Spacer(minLength: 0)
                dno.padding(.horizontal, 16).padding(.bottom, 10)
            }
        }
        .foregroundStyle(.white).frame(maxWidth: .infinity, maxHeight: .infinity).background(Galerija())
        .task(id: j.slika) { await ucitaj() }
        .onAppear { tabla = j.korak == .pitanje ? Array(0..<Puzzle.komada) : j.tabla }
        .onChange(of: j.tabla) { _, t in if j.korak == .zajedno { let pre = Puzzle.nameseno(tabla); withAnimation(.snappy) { tabla = t }; if Puzzle.nameseno(t) > pre { Zvuk.pusti(.slovoDa, jacina: 0.3) }; izabran = nil } }
        .onChange(of: j.faza) { _, _ in izabran = nil; odgovor = nil; if j.korak == .pitanje { withAnimation(.snappy) { tabla = Array(0..<Puzzle.komada) }; Zvuk.pusti(.osvojeno, jacina: 0.4) } else if j.korak == .trka { tabla = j.tabla; Zvuk.pusti(.noviKrug, jacina: 0.4) } }
    }

    private func ucitaj() async {
        nema = false; komadi = []
        guard let u = URL(string: j.slika), let s = await SlikeUnapred.deljene.slika(u)?.cgImage else { nema = true; return }
        // Izrez 4:5 iz sredine slike, pa na dvadeset kvadrata.
        let k = min(Double(s.width) / Double(Puzzle.kolona), Double(s.height) / Double(Puzzle.redova)), x = (Double(s.width) - k * Double(Puzzle.kolona)) / 2, y = (Double(s.height) - k * Double(Puzzle.redova)) / 2
        komadi = (0..<Puzzle.komada).compactMap { i in s.cropping(to: CGRect(x: x + Double(i % Puzzle.kolona) * k, y: y + Double(i / Puzzle.kolona) * k, width: k, height: k)).map { UIImage(cgImage: $0) } }
    }

    private var ram: some View {
        GeometryReader { g in
            let c = g.size.width / Double(Puzzle.kolona), slozeno = j.korak == .pitanje
            ZStack(alignment: .topLeading) {
                Color(hex: 0x3A2A1C)
                if komadi.count == Puzzle.komada, tabla.count == Puzzle.komada {
                    ForEach(0..<Puzzle.komada, id: \.self) { komad in
                        let mesto = tabla.firstIndex(of: komad)!, namesten = mesto == komad
                        Image(uiImage: komadi[komad]).resizable().frame(width: c, height: c)
                            .overlay { if !slozeno { RoundedRectangle(cornerRadius: 3).strokeBorder(izabran == mesto ? Color.zuta : namesten ? .clear : Color(hex: 0x3A2A1C), lineWidth: izabran == mesto ? 5 : 1.5) } }
                            .zIndex(izabran == mesto ? 1 : 0).offset(x: Double(mesto % Puzzle.kolona) * c, y: Double(mesto / Puzzle.kolona) * c)
                            .accessibilityElement().accessibilityLabel("Komad na mestu \(mesto + 1)\(namesten ? ", namešten" : "")").accessibilityAddTraits(.isButton).accessibilityAction { dodir(mesto) }
                    }
                } else if nema {
                    VStack(spacing: 10) { Text("Slika ne stiže. Proveri internet.").font(.tekst(17, .bold)).multilineTextAlignment(.center); Button("Probaj ponovo") { Task { await ucitaj() } }.buttonStyle(.zuto) }.padding(20).frame(maxWidth: .infinity, maxHeight: .infinity)
                } else { ProgressView().tint(.white).frame(maxWidth: .infinity, maxHeight: .infinity) }
            }
            .contentShape(Rectangle())
            // Komad se prevuče na drugo mesto, ili se dodirnu dva komada.
            .gesture(DragGesture(minimumDistance: 0).onEnded { d in
                guard komadi.count == Puzzle.komada else { return }
                let polje = { (p: CGPoint) -> Int? in let x = Int(floor(p.x / c)), y = Int(floor(p.y / c)); return (0..<Puzzle.kolona).contains(x) && (0..<Puzzle.redova).contains(y) ? y * Puzzle.kolona + x : nil }
                guard let a = polje(d.startLocation), let b = polje(d.location) else { return }
                if a == b { dodir(a) } else { zameni(a, b) }
            }, isEnabled: !slozeno)
        }
        .aspectRatio(Double(Puzzle.kolona) / Double(Puzzle.redova), contentMode: .fit)
        .padding(7).background(Color(hex: 0xC98A1B)).padding(9).background(Color(hex: 0xF4B90A), in: RoundedRectangle(cornerRadius: 5)).padding(.horizontal, 14)
    }
    private func dodir(_ m: Int) {
        guard tabla[m] != m else { izabran = nil; return }
        if let i = izabran, i != m { zameni(i, m) } else { izabran = izabran == m ? nil : m; Zvuk.pusti(.slovoDa, jacina: 0.15) }
    }
    private func zameni(_ a: Int, _ b: Int) {
        izabran = nil
        var t = tabla; let pre = Puzzle.nameseno(t)
        guard Puzzle.zameni(&t, a, b) else { return }
        withAnimation(.snappy(duration: 0.22)) { tabla = t }
        if Puzzle.nameseno(t) > pre { Zvuk.pusti(.slovoDa, jacina: 0.4) }
        soba.posalji(PotezDrustva(niz: j.korak == .zajedno ? [a, b] : t), faza: j.faza)
    }

    @ViewBuilder private var dno: some View {
        switch j.korak {
        case .pitanje:
            VStack(spacing: 8) {
                Text("Ko je naslikao „\(j.naziv)”?").font(.naslov(21)).tracking(-0.5).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.7)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible())], spacing: 8) {
                    ForEach(j.ponude.indices, id: \.self) { i in
                        Button { odgovor = i; Zvuk.pusti(.slovoDa, jacina: 0.3); soba.posalji(PotezDrustva(broj: i), faza: j.faza) } label: { Text(j.ponude[i]).font(.tekst(17, .bold)).lineLimit(2).minimumScaleFactor(0.7).foregroundStyle(Color.tinta).padding(.horizontal, 6).frame(maxWidth: .infinity).frame(height: 54).background(odgovor == i ? Color.zuta : Color(hex: 0xFFF6E3), in: RoundedRectangle(cornerRadius: 13)) }.buttonStyle(BezPrigusenja()).disabled(odgovor != nil || j.odgovorili.contains(soba.mojeMesto))
                    }
                }
            }
        case .trka: Text(Puzzle.nameseno(tabla) == Puzzle.komada ? "Složeno! Čekaju se ostali." : "Sada svako svoju, ko pre").font(.naslov(21)).tracking(-0.5).frame(height: 44)
        default: Text("Svi slažu istu sliku").font(.naslov(21)).tracking(-0.5).frame(height: 44)
        }
    }
    private var opis: some View { Text(j.prosla.filter { !$0.isEmpty }.joined(separator: ", ")).font(.tekst(16, .semibold)).multilineTextAlignment(.center) }
}
