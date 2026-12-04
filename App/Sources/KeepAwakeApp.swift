import KeepAwakeCore
import SwiftUI

/// Point d'entrée de l'app agent : une icône dans la barre des menus, sans icône dans le Dock
/// (`LSUIElement`).
@main
struct KeepAwakeApp: App {
    var body: some Scene {
        MenuBarExtra("KeepAwake", systemImage: "cup.and.saucer") {
            Button("Quit KeepAwake") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }
        .menuBarExtraStyle(.menu)
    }
}
