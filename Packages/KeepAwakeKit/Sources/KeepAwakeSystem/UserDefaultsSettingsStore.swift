import Foundation
import KeepAwakeCore

/// Réglages persistés dans `UserDefaults` (clés de la spec §6).
public struct UserDefaultsSettingsStore: SettingsStore, @unchecked Sendable {
    /// Clés de stockage.
    enum Key {
        static let launchAtLogin = "launchAtLogin"
        static let lowBatteryGuardEnabled = "lowBatteryGuardEnabled"
        static let lowBatteryThreshold = "lowBatteryThreshold"
        static let lockGuardEnabled = "lockGuardEnabled"
        static let notificationsEnabled = "notificationsEnabled"
        static let onboardingDone = "onboardingDone"
        static let hideMenuBarIconWhenInactive = "hideMenuBarIconWhenInactive"
    }

    // `UserDefaults` est thread-safe (documenté par Apple) mais pas marqué `Sendable`.
    private let defaults: UserDefaults

    /// Crée le stockage sur `defaults` (injectable pour les tests).
    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// Réglages enregistrés ; une clé absente prend sa valeur par défaut.
    public func load() -> UserSettings {
        let fallback = UserSettings.defaults
        return UserSettings(
            launchAtLogin: bool(Key.launchAtLogin, fallback.launchAtLogin),
            lowBatteryGuardEnabled: bool(Key.lowBatteryGuardEnabled, fallback.lowBatteryGuardEnabled),
            lowBatteryThreshold: defaults.object(forKey: Key.lowBatteryThreshold) as? Int
                ?? fallback.lowBatteryThreshold,
            lockGuardEnabled: bool(Key.lockGuardEnabled, fallback.lockGuardEnabled),
            notificationsEnabled: bool(Key.notificationsEnabled, fallback.notificationsEnabled),
            onboardingDone: bool(Key.onboardingDone, fallback.onboardingDone),
            hideMenuBarIconWhenInactive: bool(Key.hideMenuBarIconWhenInactive, fallback.hideMenuBarIconWhenInactive)
        )
    }

    /// Enregistre tous les réglages.
    public func save(_ settings: UserSettings) {
        defaults.set(settings.launchAtLogin, forKey: Key.launchAtLogin)
        defaults.set(settings.lowBatteryGuardEnabled, forKey: Key.lowBatteryGuardEnabled)
        defaults.set(settings.lowBatteryThreshold, forKey: Key.lowBatteryThreshold)
        defaults.set(settings.lockGuardEnabled, forKey: Key.lockGuardEnabled)
        defaults.set(settings.notificationsEnabled, forKey: Key.notificationsEnabled)
        defaults.set(settings.onboardingDone, forKey: Key.onboardingDone)
        defaults.set(settings.hideMenuBarIconWhenInactive, forKey: Key.hideMenuBarIconWhenInactive)
    }

    private func bool(_ key: String, _ fallback: Bool) -> Bool {
        defaults.object(forKey: key) as? Bool ?? fallback
    }
}
