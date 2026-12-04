import SwiftUI

/// Point d'entrée de l'app agent : une icône dans la barre des menus, sans icône dans le Dock
/// (`LSUIElement`).
@main
struct KeepAwakeApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        MenuBarExtra {
            Text(model.isActive ? "Awake" : "Normal sleep")
            Divider()
            Button(model.isActive ? "Turn Off" : "Turn On") {
                model.setActive(!model.isActive)
            }
            Divider()
            Button("Quit KeepAwake") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        } label: {
            Image(systemName: model.isActive ? "cup.and.saucer.fill" : "cup.and.saucer")
                .accessibilityLabel(model.isActive ? Text("KeepAwake: awake") : Text("KeepAwake: normal sleep"))
        }
        .menuBarExtraStyle(.menu)
    }
}
