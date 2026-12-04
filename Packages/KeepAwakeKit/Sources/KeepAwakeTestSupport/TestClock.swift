import Foundation
import KeepAwakeCore
import Synchronization

/// Horloge pilotable pour les tests : le temps n'avance que via ``advance(by:)``.
public final class TestClock: WallClock {
    private struct Sleeper {
        let deadline: Date
        let continuation: CheckedContinuation<Void, any Error>
    }

    private struct State {
        var now: Date
        var sleepers: [UUID: Sleeper] = [:]
    }

    private let state: Mutex<State>

    /// Crée une horloge arrêtée à `now`.
    public init(now: Date = Date(timeIntervalSinceReferenceDate: 0)) {
        state = Mutex(State(now: now))
    }

    /// Instant courant de l'horloge.
    public func now() -> Date {
        state.withLock { $0.now }
    }

    /// Nombre de tâches en attente d'une échéance.
    public var pendingSleepersCount: Int {
        state.withLock { $0.sleepers.count }
    }

    /// Attend que l'horloge atteigne `deadline` (immédiat si elle est déjà dépassée).
    public func sleep(until deadline: Date) async throws {
        let id = UUID()
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
                let resumeNow: Bool = state.withLock { state in
                    if Task.isCancelled || deadline <= state.now { return true }
                    state.sleepers[id] = Sleeper(deadline: deadline, continuation: continuation)
                    return false
                }
                if resumeNow {
                    if Task.isCancelled {
                        continuation.resume(throwing: CancellationError())
                    } else {
                        continuation.resume()
                    }
                }
            }
        } onCancel: {
            let sleeper = state.withLock { $0.sleepers.removeValue(forKey: id) }
            sleeper?.continuation.resume(throwing: CancellationError())
        }
    }

    /// Avance l'horloge et réveille les tâches dont l'échéance est atteinte.
    public func advance(by duration: Duration) {
        let due: [Sleeper] = state.withLock { state in
            state.now = state.now.addingTimeInterval(duration.timeInterval)
            let now = state.now
            let dueIDs = state.sleepers.filter { $0.value.deadline <= now }.map(\.key)
            return dueIDs.compactMap { state.sleepers.removeValue(forKey: $0) }
        }
        due.forEach { $0.continuation.resume() }
    }

    /// Fait sauter l'heure murale **sans** réveiller les tâches en attente : simule une mise en veille du Mac
    /// ou un changement d'heure, pendant lesquels un minuteur peut ne pas se déclencher.
    public func jump(by duration: Duration) {
        state.withLock { $0.now = $0.now.addingTimeInterval(duration.timeInterval) }
    }

    /// Attend qu'au moins `count` tâches soient en attente sur l'horloge, pour synchroniser un test
    /// avec une tâche de fond avant d'avancer le temps.
    public func waitForSleepers(count: Int = 1) async {
        while pendingSleepersCount < count {
            await Task.yield()
        }
    }
}
