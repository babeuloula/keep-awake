import Foundation
import KeepAwakeCore
import Observation

/// Modèle de la fenêtre de bienvenue (spec §4) : affichée au premier lancement, puis à la demande depuis les
/// réglages, elle propose le lancement à la connexion et explique comment ajouter la commande.
@MainActor
@Observable
public final class OnboardingModel {
    /// Choix de l'utilisateur pour le lancement à la connexion : proposé activé au premier lancement, puis reflet
    /// de l'état du système (``prepare()``).
    public var launchAtLogin = true

    @ObservationIgnored private let store: any SettingsStore
    @ObservationIgnored private let loginItems: any LoginItemManager

    /// Crée le modèle.
    public init(store: any SettingsStore, loginItems: any LoginItemManager) {
        self.store = store
        self.loginItems = loginItems
        prepare()
    }

    /// Vrai tant que la fenêtre n'a jamais été validée.
    public var shouldShowAtLaunch: Bool {
        !store.load().onboardingDone
    }

    /// À appeler avant chaque affichage. Une fois la bienvenue validée, la case reprend l'état du système : la
    /// rouvrir ne doit pas réactiver une option que l'utilisateur a désactivée (KA-38).
    public func prepare() {
        launchAtLogin = shouldShowAtLaunch || isLoginItemEnabled
    }

    /// Valide la fenêtre : applique le choix du lancement à la connexion s'il a changé et ne l'affiche plus au
    /// lancement. Un refus du système n'empêche pas de terminer (le réglage reste modifiable ensuite).
    public func finish() {
        if launchAtLogin != isLoginItemEnabled {
            try? loginItems.setEnabled(launchAtLogin)
        }
        var settings = store.load()
        settings.onboardingDone = true
        settings.launchAtLogin = isLoginItemEnabled
        store.save(settings)
    }

    /// Vrai aussi quand l'élément attend l'approbation de l'utilisateur, comme dans les réglages.
    private var isLoginItemEnabled: Bool {
        loginItems.status != .disabled
    }
}
