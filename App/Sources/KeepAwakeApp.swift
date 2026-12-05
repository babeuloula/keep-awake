import SwiftUI

/// Point d'entrée de l'app agent : une icône dans la barre des menus, sans icône dans le Dock
/// (`LSUIElement`).
@main
struct KeepAwakeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra {
            MenuContent(model: appDelegate.environment.model, settingsOpener: appDelegate.settingsOpener)
        } label: {
            MenuBarLabel(model: appDelegate.environment.model)
                .modifier(OpenSettingsOnRequest(opener: appDelegate.settingsOpener))
                .modifier(ShowWelcomeAtLaunch(model: appDelegate.environment.onboardingModel))
        }
        .menuBarExtraStyle(.menu)

        Window("Welcome to KeepAwake", id: WelcomeWindow.id) {
            WelcomeView(model: appDelegate.environment.onboardingModel)
        }
        .windowResizability(.contentSize)
        .defaultLaunchBehavior(.suppressed)

        Settings {
            SettingsView(model: appDelegate.environment.settingsModel)
        }
    }
}
