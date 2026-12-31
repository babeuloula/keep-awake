import AppKit
import KeepAwakeSystem

/// Délégué AppKit : démarrage des dépendances, fenêtres et arrêt propre de la session à la fermeture.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let environment = AppEnvironment()
    private(set) lazy var windows = WindowPresenter(environment: environment)
    private let notificationPresenter = ForegroundNotificationPresenter()

    /// Une seule instance : si l'app tourne déjà (lancement manuel du binaire, deux copies), on passe la main
    /// à l'instance existante, qui affiche ses réglages.
    func applicationWillFinishLaunching(_ notification: Notification) {
        let current = NSRunningApplication.current
        let others = NSRunningApplication.runningApplications(withBundleIdentifier: Bundle.main.bundleIdentifier ?? "")
            .filter { $0 != current }
        guard let existing = others.first, let url = existing.bundleURL else {
            notificationPresenter.install()
            return
        }
        NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
        NSApplication.shared.terminate(nil)
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        Task { await environment.start() }
        if environment.onboardingModel.shouldShowAtLaunch {
            windows.show(.welcome)
        }
    }

    /// Relancer l'app déjà ouverte (Finder, Spotlight, `open`) ouvre ses réglages : c'est le moyen de la retrouver,
    /// en particulier quand son icône est masquée dans la barre des menus.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        windows.show(.settings)
        return false
    }

    /// URL `keepawake://…` : la commande a lancé l'app pour lui transmettre une demande (ADR 0006).
    func application(_ application: NSApplication, open urls: [URL]) {
        urls.forEach(environment.handle)
    }

    /// Diffère la fermeture le temps d'arrêter la session (`.appTerminating`) et de recharger la commande,
    /// quel que soit le chemin de sortie (menu, déconnexion, `brew upgrade`).
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard environment.isStarted else { return .terminateNow }
        Task {
            await environment.model.prepareForTermination()
            sender.reply(toApplicationShouldTerminate: true)
        }
        return .terminateLater
    }
}
