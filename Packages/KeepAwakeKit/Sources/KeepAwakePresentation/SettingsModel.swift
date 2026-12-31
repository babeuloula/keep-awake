import Foundation
import KeepAwakeCore
import Observation

/// Modèle de la fenêtre de réglages : lit et écrit les réglages via les ports du cœur.
@MainActor
@Observable
public final class SettingsModel {
    /// Réglages affichés, enregistrés à chaque modification.
    public private(set) var settings: UserSettings
    /// État du lancement à l'ouverture de session, relu auprès du système.
    public private(set) var loginItemStatus: LoginItemStatus
    /// Faux sur un Mac sans batterie : le garde-fou batterie est alors indiqué comme indisponible.
    public private(set) var isLowBatteryGuardAvailable: Bool
    /// Vrai si le dernier changement du lancement à la connexion a été refusé par le système.
    public private(set) var loginItemChangeFailed = false

    @ObservationIgnored private let store: any SettingsStore
    @ObservationIgnored private let loginItems: any LoginItemManager
    @ObservationIgnored private let powerSource: any PowerSourceMonitor
    @ObservationIgnored private let notifier: any Notifier
    @ObservationIgnored private let onLowBatteryGuardChanged: @MainActor () async -> Void

    /// Crée le modèle. `onLowBatteryGuardChanged` est appelé après chaque réglage du garde-fou batterie, pour
    /// l'appliquer tout de suite à la session en cours (KA-43).
    public init(
        store: any SettingsStore,
        loginItems: any LoginItemManager,
        powerSource: any PowerSourceMonitor,
        notifier: any Notifier,
        onLowBatteryGuardChanged: @escaping @MainActor () async -> Void = {}
    ) {
        self.store = store
        self.loginItems = loginItems
        self.powerSource = powerSource
        self.notifier = notifier
        self.onLowBatteryGuardChanged = onLowBatteryGuardChanged
        settings = store.load()
        loginItemStatus = loginItems.status
        isLowBatteryGuardAvailable = LowBatteryGuard.isAvailable(for: powerSource.currentState())
    }

    /// Relit l'état du système (à l'ouverture de la fenêtre) : un retrait fait dans Réglages Système → Éléments
    /// de connexion est ainsi reflété.
    public func refresh() {
        settings = store.load()
        loginItemStatus = loginItems.status
        isLowBatteryGuardAvailable = LowBatteryGuard.isAvailable(for: powerSource.currentState())
        if settings.launchAtLogin != (loginItemStatus != .disabled) {
            update { $0.launchAtLogin = loginItemStatus != .disabled }
        }
    }

    // MARK: - Réglages

    /// Lancement à l'ouverture de session (actif aussi quand il attend l'approbation de l'utilisateur).
    public var launchAtLogin: Bool {
        loginItemStatus != .disabled
    }

    /// Active ou désactive le lancement à l'ouverture de session.
    public func setLaunchAtLogin(_ enabled: Bool) {
        do {
            try loginItems.setEnabled(enabled)
            loginItemChangeFailed = false
        } catch {
            loginItemChangeFailed = true
        }
        loginItemStatus = loginItems.status
        update { $0.launchAtLogin = loginItemStatus != .disabled }
    }

    /// Active ou désactive le garde-fou batterie.
    public func setLowBatteryGuardEnabled(_ enabled: Bool) async {
        update { $0.lowBatteryGuardEnabled = enabled }
        // Avant la demande d'autorisation, qui attend la réponse de l'utilisateur.
        await onLowBatteryGuardChanged()
        await requestNotificationAuthorizationIfGuardEnabled(enabled)
    }

    /// Règle le seuil du garde-fou batterie (ramené dans 5…50 %).
    public func setLowBatteryThreshold(_ threshold: Int) async {
        update { $0.lowBatteryThreshold = threshold }
        await onLowBatteryGuardChanged()
    }

    /// Active ou désactive le garde-fou verrouillage.
    public func setLockGuardEnabled(_ enabled: Bool) async {
        update { $0.lockGuardEnabled = enabled }
        await requestNotificationAuthorizationIfGuardEnabled(enabled)
    }

    /// Masque ou non l'icône de la barre des menus quand KeepAwake est désactivé.
    public func setHideMenuBarIconWhenInactive(_ hide: Bool) {
        update { $0.hideMenuBarIconWhenInactive = hide }
    }

    /// Active ou désactive les notifications.
    public func setNotificationsEnabled(_ enabled: Bool) {
        update { $0.notificationsEnabled = enabled }
    }

    /// Le premier garde-fou activé est un « premier besoin » de notification (spec §3.4).
    private func requestNotificationAuthorizationIfGuardEnabled(_ enabled: Bool) async {
        guard enabled, settings.notificationsEnabled else { return }
        await notifier.requestAuthorizationIfNeeded()
    }

    /// Part des réglages enregistrés (et non de la copie affichée) : la fenêtre de bienvenue peut en avoir
    /// modifié d'autres entre-temps.
    private func update(_ change: (inout UserSettings) -> Void) {
        var newSettings = store.load()
        change(&newSettings)
        settings = newSettings
        store.save(newSettings)
    }
}
