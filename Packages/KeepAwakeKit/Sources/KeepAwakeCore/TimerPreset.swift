import Foundation

/// Minuteurs proposés dans le menu « Activer pendant » (spec §2).
public enum TimerPreset: Sendable, Equatable, CaseIterable, Identifiable {
    /// 15 minutes.
    case fifteenMinutes
    /// 30 minutes.
    case thirtyMinutes
    /// 1 heure.
    case oneHour
    /// 2 heures.
    case twoHours
    /// 4 heures.
    case fourHours

    /// Identifiant stable, pour les listes SwiftUI.
    public var id: Self { self }

    /// Durée du minuteur.
    public var duration: Duration {
        switch self {
        case .fifteenMinutes: .seconds(15 * 60)
        case .thirtyMinutes: .seconds(30 * 60)
        case .oneHour: .seconds(60 * 60)
        case .twoHours: .seconds(2 * 60 * 60)
        case .fourHours: .seconds(4 * 60 * 60)
        }
    }

    /// Mode de session correspondant.
    public var mode: SessionMode {
        .timed(duration)
    }
}
