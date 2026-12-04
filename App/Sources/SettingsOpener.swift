import Observation
import SwiftUI

/// Relaie une demande d'ouverture des réglages venant d'AppKit (relance de l'app) vers SwiftUI, seul à
/// pouvoir ouvrir la scène `Settings` (`openSettings`).
@MainActor
@Observable
final class SettingsOpener {
    /// Incrémenté à chaque demande ; observé par une vue toujours affichée (l'icône de la barre des menus).
    private(set) var requestCount = 0

    func requestOpen() {
        requestCount += 1
    }
}

/// Ouvre la fenêtre de réglages au premier plan à chaque demande de `opener`.
struct OpenSettingsOnRequest: ViewModifier {
    let opener: SettingsOpener
    @Environment(\.openSettings) private var openSettings

    func body(content: Content) -> some View {
        content.onChange(of: opener.requestCount) {
            // Une app agent n'est pas au premier plan : sans activation, la fenêtre resterait derrière.
            NSApplication.shared.activate()
            openSettings()
        }
    }
}
