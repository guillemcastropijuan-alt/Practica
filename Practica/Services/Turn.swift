import SwiftUI
import UIKit

/// La app va en vertical; las pantallas de tocar también dejan poner el iPhone en horizontal
@MainActor
enum Turn {
    private static var open: Set<String> = []
    static var mask: UIInterfaceOrientationMask { open.isEmpty ? .portrait : .allButUpsideDown }

    static func allow(_ screen: String) {
        open.insert(screen)
        refresh()
    }

    static func end(_ screen: String) {
        open.remove(screen)
        // Un momento, por si se abre otra pantalla de tocar justo después
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            MainActor.assumeIsolated {
                guard open.isEmpty else { return }
                refresh()
                ask(.portrait)
            }
        }
    }

    /// Gira la pantalla aunque el iPhone tenga el giro bloqueado
    static func to(landscape: Bool) { ask(landscape ? .landscapeRight : .portrait) }

    private static var scene: UIWindowScene? {
        UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
    }

    private static func refresh() {
        var top = scene?.keyWindow?.rootViewController
        while let controller = top {
            controller.setNeedsUpdateOfSupportedInterfaceOrientations()
            top = controller.presentedViewController
        }
    }

    private static func ask(_ mask: UIInterfaceOrientationMask) {
        scene?.requestGeometryUpdate(.iOS(interfaceOrientations: mask)) { error in
            NSLog("PRACTICA girar: %@", error.localizedDescription)
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        Turn.mask
    }
}
