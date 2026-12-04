import KeepAwakePresentation
import SwiftUI

/// Identifiant de la fenêtre de bienvenue.
enum WelcomeWindow {
    static let id = "welcome"
}

/// Fenêtre de bienvenue (spec §4, §14) : principe, lancement à la connexion, ajout de la commande.
struct WelcomeView: View {
    @Bindable var model: OnboardingModel
    @Environment(\.dismissWindow) private var dismissWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Welcome to KeepAwake", systemImage: "cup.and.saucer.fill")
                .font(.title2.bold())

            Text("KeepAwake keeps your Mac and display awake while a long task runs, without administrator rights.")

            GroupBox("Add the control") {
                VStack(alignment: .leading, spacing: 6) {
                    Text("1. Open Control Center and choose Edit Controls.")
                    Text("2. Search for KeepAwake and add “Stay Awake”.")
                    Text("3. You can also pin it to the menu bar.")
                    Text("Not listed? Right-click the desktop, choose Edit Widgets…, then try again.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(4)
            }

            Toggle("Launch at login", isOn: $model.launchAtLogin)

            HStack {
                Spacer()
                Button("Get Started") {
                    model.finish()
                    dismissWindow(id: WelcomeWindow.id)
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 460)
        .fixedSize()
    }
}

/// Ouvre la fenêtre de bienvenue au premier lancement.
struct ShowWelcomeAtLaunch: ViewModifier {
    let model: OnboardingModel
    @Environment(\.openWindow) private var openWindow

    func body(content: Content) -> some View {
        content.task {
            guard model.shouldShowAtLaunch else { return }
            NSApplication.shared.activate()
            openWindow(id: WelcomeWindow.id)
        }
    }
}
