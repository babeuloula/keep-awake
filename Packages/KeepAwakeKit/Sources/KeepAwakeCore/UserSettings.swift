import Foundation

/// Réglages de l'utilisateur (spec §6).
///
/// Nommé `UserSettings` plutôt que `Settings` pour éviter la collision avec la scène `Settings`
/// de SwiftUI dans l'app (ADR 0004).
public struct UserSettings: Sendable, Equatable {
    /// Bornes du seuil de batterie faible, en pourcentage.
    public static let lowBatteryThresholdRange = 5...50

    /// Lancement à l'ouverture de session (reflète l'état de `SMAppService`).
    public var launchAtLogin: Bool
    /// Garde-fou batterie faible activé.
    public var lowBatteryGuardEnabled: Bool
    /// Seuil du garde-fou batterie, en pourcentage, toujours compris dans ``lowBatteryThresholdRange``.
    public var lowBatteryThreshold: Int {
        didSet { lowBatteryThreshold = Self.clampedThreshold(lowBatteryThreshold) }
    }
    /// Garde-fou verrouillage activé (désactivé par défaut, décision §16).
    public var lockGuardEnabled: Bool
    /// Notifications de fin de session activées.
    public var notificationsEnabled: Bool
    /// Écran de premier lancement déjà vu.
    public var onboardingDone: Bool
    /// Masquer l'icône de la barre des menus quand aucune session n'est active (activé par défaut, KA-34).
    public var hideMenuBarIconWhenInactive: Bool

    /// Crée des réglages ; le seuil est ramené dans ``lowBatteryThresholdRange``.
    public init(
        launchAtLogin: Bool = false,
        lowBatteryGuardEnabled: Bool = true,
        lowBatteryThreshold: Int = 10,
        lockGuardEnabled: Bool = false,
        notificationsEnabled: Bool = true,
        onboardingDone: Bool = false,
        hideMenuBarIconWhenInactive: Bool = true
    ) {
        self.launchAtLogin = launchAtLogin
        self.lowBatteryGuardEnabled = lowBatteryGuardEnabled
        self.lowBatteryThreshold = Self.clampedThreshold(lowBatteryThreshold)
        self.lockGuardEnabled = lockGuardEnabled
        self.notificationsEnabled = notificationsEnabled
        self.onboardingDone = onboardingDone
        self.hideMenuBarIconWhenInactive = hideMenuBarIconWhenInactive
    }

    /// Réglages par défaut.
    public static let defaults = UserSettings()

    private static func clampedThreshold(_ value: Int) -> Int {
        min(max(value, lowBatteryThresholdRange.lowerBound), lowBatteryThresholdRange.upperBound)
    }
}
