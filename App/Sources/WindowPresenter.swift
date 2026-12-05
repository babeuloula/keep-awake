import AppKit

/// Présentation des fenêtres d'une app agent (`LSUIElement`).
///
/// Sans icône dans le Dock, macOS n'active pas l'app quand une fenêtre s'ouvre : elle apparaît derrière les autres,
/// parfois sur un autre écran ou un autre bureau. Tant qu'une fenêtre (réglages, bienvenue) est ouverte, l'app
/// passe donc en app « normale » (icône dans le Dock, ⌘⇥) et revient en agent à la fermeture de la dernière.
@MainActor
enum WindowPresenter {
    /// Active l'app et amène ses fenêtres au premier plan, sur le bureau actif.
    static func bringToFront() {
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate()
        // La fenêtre SwiftUI n'existe qu'au tour suivant de la boucle quand elle vient d'être demandée.
        DispatchQueue.main.async {
            for window in appWindows() {
                window.collectionBehavior.insert(.moveToActiveSpace)
                window.makeKeyAndOrderFront(nil)
                window.orderFrontRegardless()
            }
        }
    }

    /// À appeler quand une fenêtre se ferme : sans autre fenêtre ouverte, l'app redevient un agent sans icône.
    static func windowWillClose(_ closing: NSWindow) {
        guard isAppWindow(closing) else { return }
        let others = appWindows().filter { $0 !== closing }
        if others.isEmpty {
            NSApplication.shared.setActivationPolicy(.accessory)
        }
    }

    /// Fenêtres « document » de l'app (réglages, bienvenue), hors fenêtre de l'icône de la barre des menus.
    private static func appWindows() -> [NSWindow] {
        NSApplication.shared.windows.filter { isAppWindow($0) && $0.isVisible }
    }

    private static func isAppWindow(_ window: NSWindow) -> Bool {
        window.styleMask.contains(.titled) && window.level == .normal
    }
}
