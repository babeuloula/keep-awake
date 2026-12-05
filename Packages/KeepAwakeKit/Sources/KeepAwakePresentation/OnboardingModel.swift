import Foundation
import KeepAwakeCore
import Observation

/// Modèle de la fenêtre de bienvenue (spec §4) : affichée une seule fois, elle propose le lancement à la
/// connexion et explique comment ajouter la commande.
@MainActor
@Observable
public final class OnboardingModel {
    /// Choix de l'utilisateur pour le lancement à la connexion, proposé activé.
    public var launchAtLogin = true

    @ObservationIgnored private let store: any SettingsStore
    @ObservationIgnored private let loginItems: any LoginItemManager

    /// Crée le modèle.
    public init(store: any SettingsStore, loginItems: any LoginItemManager) {
        self.store = store
        self.loginItems = loginItems
    }

    /// Vrai tant que la fenêtre n'a jamais été validée.
    public var shouldShowAtLaunch: Bool {
        !store.load().onboardingDone
    }

    /// Valide la fenêtre : applique le choix du lancement à la connexion et ne l'affiche plus au lancement.
    /// Un refus du système n'empêche pas de terminer (le réglage reste modifiable ensuite).
    public func finish() {
        if launchAtLogin {
            try? loginItems.setEnabled(true)
        }
        var settings = store.load()
        settings.onboardingDone = true
        settings.launchAtLogin = loginItems.status != .disabled
        store.save(settings)
    }
}
