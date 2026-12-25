import SwiftUI

/// Animacija pri pokretanju: ista boja kao sistemski početni ekran, pa knjige izrone na policu, likovi provire iza nje
/// i sve se utopi u aplikaciju (~1,6 s).
struct PocetakView: View {
    let gotovo: () -> Void
    @State private var korak = 0
    @Environment(\.accessibilityReduceMotion) private var manjeKretanja

    var body: some View {
        ZStack {
            Color("PocetakBoja").ignoresSafeArea()
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: -22) { Text("Librum"); Text("igre") }.font(.system(size: 88, weight: .heavy)).tracking(-4).foregroundStyle(Color.tinta)
                    .padding(.horizontal, 20).padding(.top, 24)
                    .opacity(korak >= 1 ? 1 : 0).offset(y: korak >= 1 ? 0 : 24)
                Spacer()
                HStack(alignment: .bottom, spacing: -14) {
                    ForEach(Array([Maskota.mimi, .bloop, .zig].enumerated()), id: \.offset) { i, m in
                        MaskotaSlika(maskota: m, velicina: 146)
                            .offset(y: korak >= 1 ? 0 : 170)
                            .animation(.spring(duration: 0.5, bounce: 0.3).delay(0.25 + Double(i) * 0.09), value: korak >= 1)
                    }
                }
                .frame(maxWidth: .infinity).clipped().padding(.bottom, -44).zIndex(-1)
                if korak >= 1 { RedKnjiga(visina: 0.8) } else { Color.clear.frame(height: 1) }
            }
            .padding(.bottom, 40)
        }
        .opacity(korak >= 2 ? 0 : 1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Librum igre")
        .task {
            if manjeKretanja { korak = 1; try? await Task.sleep(for: .milliseconds(500)); gotovo(); return }
            try? await Task.sleep(for: .milliseconds(60))
            withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) { korak = 1 }
            try? await Task.sleep(for: .milliseconds(1250))
            withAnimation(.easeIn(duration: 0.3)) { korak = 2 }
            try? await Task.sleep(for: .milliseconds(300))
            gotovo()
        }
    }
}
