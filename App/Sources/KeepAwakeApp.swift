import SwiftUI

/// Point d'entrée de l'app agent : une icône dans la barre des menus, sans icône dans le Dock
/// (`LSUIElement`).
@main
struct KeepAwakeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra {
            MenuContent(model: appDelegate.environment.model)
        } label: {
            MenuBarLabel(model: appDelegate.environment.model)
                .modifier(OpenSettingsOnRequest(opener: appDelegate.settingsOpener))
        }
        .menuBarExtraStyle(.menu)

        Settings {
            SettingsView(model: appDelegate.environment.settingsModel)
        }
    }
}
