import Foundation

/// Raison de la fin d'une session.
public enum StopReason: Sendable, Equatable, Hashable, CaseIterable {
    /// L'utilisateur a désactivé la session (menu ou commande).
    case user
    /// Le minuteur est arrivé à échéance.
    case timerExpired
    /// Le garde-fou batterie faible a coupé la session.
    case lowBattery
    /// Le garde-fou verrouillage a coupé la session.
    case sessionLocked
    /// L'app se ferme.
    case appTerminating

    /// Indique si l'arrêt mérite une notification : seuls les arrêts que l'utilisateur n'a pas
    /// déclenchés lui-même sont signalés (spec §3.4).
    public var isNotifiable: Bool {
        switch self {
        case .timerExpired, .lowBattery, .sessionLocked: true
        case .user, .appTerminating: false
        }
    }
}
