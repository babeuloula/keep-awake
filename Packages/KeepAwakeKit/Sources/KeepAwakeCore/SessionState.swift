import Foundation

/// État observable de la session : source de vérité pour l'icône, la commande et les notifications.
public enum SessionState: Sendable, Equatable {
    /// Veille normale. `lastStopReason` indique pourquoi la session précédente s'est arrêtée,
    /// `nil` si aucune session n'a encore eu lieu.
    case inactive(lastStopReason: StopReason?)
    /// Le Mac est maintenu éveillé.
    case active(ActiveSession)

    /// État initial, avant toute session.
    public static let initial = SessionState.inactive(lastStopReason: nil)

    /// Indique si le Mac est maintenu éveillé.
    public var isActive: Bool {
        if case .active = self { true } else { false }
    }

    /// Session en cours, `nil` en veille normale.
    public var activeSession: ActiveSession? {
        if case .active(let session) = self { session } else { nil }
    }
}

/// Description d'une session active.
public struct ActiveSession: Sendable, Equatable {
    /// Mode demandé au démarrage.
    public let mode: SessionMode
    /// Instant du démarrage.
    public let startedAt: Date
    /// Échéance d'une session minutée, `nil` si elle est illimitée.
    public let endsAt: Date?

    /// Crée une session démarrée à `startedAt` ; l'échéance est déduite du mode.
    public init(mode: SessionMode, startedAt: Date) {
        self.mode = mode
        self.startedAt = startedAt
        self.endsAt = mode.duration.map { startedAt.addingTimeInterval($0.timeInterval) }
    }

    /// Temps restant à l'instant `now`, jamais négatif ; `nil` pour une session illimitée.
    public func remaining(at now: Date) -> Duration? {
        endsAt.map { .seconds(max(0, $0.timeIntervalSince(now))) }
    }

    /// Temps restant arrondi à la minute supérieure, pour l'affichage (« encore 42 min ») :
    /// on n'affiche jamais « 0 min » tant que la session tourne.
    public func remainingMinutes(at now: Date) -> Int? {
        remaining(at: now).map { Int(($0.timeInterval / 60).rounded(.up)) }
    }
}

extension Duration {
    /// Durée en secondes, au format `TimeInterval` de Foundation.
    public var timeInterval: TimeInterval {
        let (seconds, attoseconds) = components
        return TimeInterval(seconds) + TimeInterval(attoseconds) / 1e18
    }
}
