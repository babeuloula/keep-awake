import AppKit
import SwiftUI

/// Fenêtres de l'app agent (`LSUIElement`), gérées par AppKit.
///
/// - Sans icône dans le Dock, macOS n'active pas l'app quand une fenêtre s'ouvre : elle apparaîtrait derrière les
///   autres, parfois sur un autre écran ou bureau. Tant qu'une fenêtre est ouverte, l'app passe donc en app
///   « normale » (icône dans le Dock, ⌘⇥) et redevient un agent à la fermeture de la dernière (KA-37).
/// - Les fenêtres ne dépendent d'aucune vue SwiftUI affichée : elles restent ouvrables quand l'icône de la barre
///   des menus est masquée (KA-34).
@MainActor
final class WindowPresenter: NSObject, NSWindowDelegate {
    /// Fenêtres de l'app.
    enum Kind {
        case settings
        case welcome
    }

    private let environment: AppEnvironment
    private var windows: [Kind: NSWindow] = [:]

    init(environment: AppEnvironment) {
        self.environment = environment
    }

    /// Ouvre (ou ramène) la fenêtre au premier plan, sur l'écran et le bureau actifs.
    func show(_ kind: Kind) {
        let window = windows[kind] ?? makeWindow(kind)
        windows[kind] = window
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate()
        if !window.isVisible {
            if kind == .welcome {
                environment.onboardingModel.prepare()
            }
            window.center()
        }
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
    }

    /// Ferme la fenêtre si elle est ouverte.
    func close(_ kind: Kind) {
        windows[kind]?.close()
    }

    func windowWillClose(_ notification: Notification) {
        guard let closing = notification.object as? NSWindow else { return }
        let othersVisible = windows.values.contains { $0 !== closing && $0.isVisible }
        if !othersVisible {
            NSApplication.shared.setActivationPolicy(.accessory)
        }
    }

    private func makeWindow(_ kind: Kind) -> NSWindow {
        let window = NSWindow(contentViewController: NSHostingController(rootView: content(for: kind)))
        window.styleMask = [.titled, .closable]
        window.title = title(for: kind)
        window.isReleasedWhenClosed = false
        window.collectionBehavior.insert(.moveToActiveSpace)
        window.delegate = self
        return window
    }

    private func content(for kind: Kind) -> AnyView {
        switch kind {
        case .settings:
            AnyView(SettingsView(model: environment.settingsModel) { [weak self] in self?.show(.welcome) })
        case .welcome:
            AnyView(
                WelcomeView(model: environment.onboardingModel) { [weak self] in
                    // Les réglages, peut-être ouverts à côté, affichent aussi le lancement à la connexion.
                    self?.environment.settingsModel.refresh()
                    self?.close(.welcome)
                })
        }
    }

    private func title(for kind: Kind) -> String {
        switch kind {
        case .settings: String(localized: "KeepAwake Settings", comment: "Titre de la fenêtre de réglages.")
        case .welcome: String(localized: "Welcome to KeepAwake", comment: "Titre de la fenêtre de bienvenue.")
        }
    }
}
