import Foundation
import KeepAwakeCore

/// Horloge réelle : heure système et attente avec `Task.sleep`.
public struct SystemWallClock: WallClock {
    /// Crée l'horloge système.
    public init() {}

    /// Heure système.
    public func now() -> Date {
        Date()
    }

    /// Attend jusqu'à `deadline` (horloge continue : le temps de veille du Mac est compté ; l'échéance murale
    /// est de toute façon revérifiée au réveil).
    public func sleep(until deadline: Date) async throws {
        let interval = deadline.timeIntervalSinceNow
        guard interval > 0 else {
            try Task.checkCancellation()
            return
        }
        try await Task.sleep(for: .seconds(interval))
    }
}
