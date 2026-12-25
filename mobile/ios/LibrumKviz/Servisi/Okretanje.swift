import UIKit

/// iPhone je uspravan svuda, osim na ekranu koji sam dozvoli položen prikaz (Jamb).
@MainActor
enum Okretanje {
    static private(set) var dozvoljeno = false

    static func dozvoli(_ da: Bool) {
        dozvoljeno = da
        prozor?.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()
        if !da { okreni(polozeno: false) }
    }
    /// Radi i kad je na telefonu zaključano okretanje.
    static func okreni(polozeno: Bool) {
        scena?.requestGeometryUpdate(.iOS(interfaceOrientations: polozeno ? .landscapeRight : .portrait))
    }
    private static var scena: UIWindowScene? { UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first }
    private static var prozor: UIWindow? { scena?.keyWindow }
}
