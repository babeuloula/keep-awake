import KeepAwakePresentation
import SwiftUI

/// Fenêtre de bienvenue (spec §4, §14) : principe, lancement à la connexion, ajout de la commande.
struct WelcomeView: View {
    @Bindable var model: OnboardingModel
    /// Ferme la fenêtre une fois la bienvenue validée.
    let onFinish: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Welcome to KeepAwake", systemImage: "cup.and.saucer.fill")
                .font(.title2.bold())

            Text("KeepAwake keeps your Mac and display awake while a long task runs, without administrator rights.")

            Text("Its menu bar icon only shows while KeepAwake is on. Open the app again to show its settings.")
                .font(.callout)
                .foregroundStyle(.secondary)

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
                    onFinish()
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 460)
        .fixedSize()
    }
}
