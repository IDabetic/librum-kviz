import AVFoundation

/// Muzika iza igre: jedna numera svira, a sledeća se pretapa preko nje.
/// Numera je `mobile/zvuci/muzika_<ime>.m4a`; ime koje nema fajl ne prekida ono što već svira.
@MainActor
enum Muzika {
    /// Svetovi skejtera redom kojim se penje.
    static let skejter = ["skejter_biblioteka", "skejter_krovovi", "skejter_oblaci", "skejter_noc", "skejter_svemir"]
    private static var svira: (ime: String, plejer: AVAudioPlayer)?

    static func pusti(_ ime: String, jacina: Float = 0.35) {
        guard Napredak.deljeni.s.zvuk, svira?.ime != ime else { return }
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-bezZvuka") { return }
        #endif
        guard let u = ["m4a", "mp3"].lazy.compactMap({ Bundle.main.url(forResource: "muzika_\(ime)", withExtension: $0, subdirectory: "zvuci") }).first,
              let p = try? AVAudioPlayer(contentsOf: u) else { return }
        stani()
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        // Igrač koji već sluša svoju muziku ne dobija našu preko nje.
        guard !AVAudioSession.sharedInstance().secondaryAudioShouldBeSilencedHint else { return }
        p.numberOfLoops = -1; p.volume = 0; p.play(); p.setVolume(jacina, fadeDuration: 1.2)
        svira = (ime, p)
    }

    static func stani() {
        guard let p = svira?.plejer else { return }
        svira = nil
        p.setVolume(0, fadeDuration: 0.8)
        Task { try? await Task.sleep(for: .seconds(0.9)); p.stop() }
    }
    static func pauza(_ da: Bool) { if da { svira?.plejer.pause() } else { svira?.plejer.play() } }
}
