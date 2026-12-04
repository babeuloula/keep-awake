import AppKit

/// Délégué AppKit : démarrage des dépendances et arrêt propre de la session à la fermeture.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let environment = AppEnvironment()

    func applicationDidFinishLaunching(_ notification: Notification) {
        Task { await environment.start() }
    }

    /// Diffère la fermeture le temps d'arrêter la session (`.appTerminating`) et de recharger la commande,
    /// quel que soit le chemin de sortie (menu, déconnexion, `brew upgrade`).
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        Task {
            await environment.model.prepareForTermination()
            sender.reply(toApplicationShouldTerminate: true)
        }
        return .terminateLater
    }
}
