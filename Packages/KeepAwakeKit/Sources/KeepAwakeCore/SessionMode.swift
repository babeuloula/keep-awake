import Foundation

/// Mode d'une session de maintien en éveil.
public enum SessionMode: Sendable, Equatable, Hashable {
    /// Sans limite de durée : la session dure jusqu'à un arrêt explicite ou un garde-fou.
    case indefinite
    /// Limitée à la durée donnée, puis arrêtée avec ``StopReason/timerExpired``.
    case timed(Duration)

    /// Durée de la session, `nil` si elle est illimitée.
    public var duration: Duration? {
        switch self {
        case .indefinite: nil
        case .timed(let duration): duration
        }
    }
}
