import AppKit

/// Délégué AppKit : démarrage des dépendances et arrêt propre de la session à la fermeture.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let environment = AppEnvironment()
    let settingsOpener = SettingsOpener()

    /// Une seule instance : si l'app tourne déjà (lancement manuel du binaire, deux copies), on passe la main
    /// à l'instance existante en lui demandant d'afficher ses réglages.
    func applicationWillFinishLaunching(_ notification: Notification) {
        let current = NSRunningApplication.current
        let others = NSRunningApplication.runningApplications(withBundleIdentifier: Bundle.main.bundleIdentifier ?? "")
            .filter { $0 != current }
        guard let existing = others.first, let url = existing.bundleURL else { return }
        NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
        NSApplication.shared.terminate(nil)
    }

    /// Relancer l'app déjà ouverte (Finder, Spotlight, `open`) ouvre ses réglages : sans icône dans le Dock,
    /// c'est le seul retour visible.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        settingsOpener.requestOpen()
        return false
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        Task { await environment.start() }
        NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification,
            object: nil,
            queue: .main
        ) { notification in
            guard let window = notification.object as? NSWindow else { return }
            MainActor.assumeIsolated { WindowPresenter.windowWillClose(window) }
        }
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
