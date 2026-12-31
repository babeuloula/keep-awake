import KeepAwakePresentation
import SwiftUI

/// Point d'entrée de l'app agent : une icône dans la barre des menus, sans icône dans le Dock
/// (`LSUIElement`). Les fenêtres (réglages, bienvenue) sont gérées par `WindowPresenter`.
@main
struct KeepAwakeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra(isInserted: isIconInserted) {
            MenuContent(model: appDelegate.environment.model) { appDelegate.windows.show(.settings) }
        } label: {
            MenuBarLabel(model: appDelegate.environment.model)
        }
        .menuBarExtraStyle(.menu)
    }

    /// Icône affichée selon l'état de la session et le réglage « masquer quand désactivé » (KA-34), ou après un échec
    /// d'activation (KA-47).
    private var isIconInserted: Binding<Bool> {
        let environment = appDelegate.environment
        return Binding(
            get: {
                environment.model.isMenuBarIconVisible(
                    hideWhenInactive: environment.settingsModel.settings.hideMenuBarIconWhenInactive
                )
            },
            set: { _ in }
        )
    }
}
