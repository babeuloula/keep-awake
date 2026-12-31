import Foundation
import KeepAwakeCore

/// Ligne d'état du menu, indépendante de la langue : l'app la traduit avec son catalogue de chaînes.
public enum MenuStatus: Equatable, Sendable {
    /// « Veille normale ».
    case normalSleep
    /// « Éveillé — illimité ».
    case awakeIndefinitely
    /// « Éveillé — encore N minutes ».
    case awakeRemaining(minutes: Int)

    /// Ligne d'état pour `state` à l'instant `now`.
    public init(state: SessionState, now: Date) {
        guard let session = state.activeSession else {
            self = .normalSleep
            return
        }
        if let minutes = session.remainingMinutes(at: now) {
            self = .awakeRemaining(minutes: minutes)
        } else {
            self = .awakeIndefinitely
        }
    }
}

extension MenuStatus {
    /// Temps restant affiché à côté de l'icône (KA-35), `nil` hors session minutée.
    public var menuBarRemaining: Duration? {
        guard case .awakeRemaining(let minutes) = self else { return nil }
        return .seconds(minutes * 60)
    }
}

/// Visibilité de l'icône de la barre des menus (KA-34).
public enum MenuBarVisibility {
    /// L'icône est visible pendant une session, ou en permanence si l'utilisateur ne veut pas la masquer. Elle l'est
    /// aussi après un échec d'activation : son menu est le seul endroit qui l'explique (KA-47).
    public static func isIconVisible(state: SessionState, hideWhenInactive: Bool, activationFailed: Bool) -> Bool {
        state.isActive || !hideWhenInactive || activationFailed
    }
}

/// Icône de la barre des menus (SF Symbols, rendus en mode template par `MenuBarExtra`).
public enum MenuBarIcon: String, Equatable, Sendable {
    /// Tasse vide : veille normale.
    case inactive = "cup.and.saucer"
    /// Tasse pleine : Mac maintenu éveillé.
    case active = "cup.and.saucer.fill"

    /// Icône correspondant à `state`.
    public init(state: SessionState) {
        self = state.isActive ? .active : .inactive
    }

    /// Nom du symbole SF Symbols.
    public var systemImageName: String { rawValue }
}
