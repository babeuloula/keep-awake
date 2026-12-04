import Foundation

/// Machine à états de la session : source de vérité unique (spec §3.1).
///
/// ```text
/// inactive ──start(mode)──▶ active(mode)
/// active   ──stop(reason)──▶ inactive
/// active   ──start(autre mode)──▶ active(autre mode)   // remplace, ne cumule pas
/// ```
///
/// Le blocage de la veille (``SleepPreventer``) est activé à l'entrée dans l'état actif et relâché à la
/// sortie, une seule fois chacun : remplacer une session ne le touche pas.
public actor KeepAwakeSession {
    private let sleepPreventer: any SleepPreventer
    private let clock: any WallClock
    private var subscribers: [UUID: AsyncStream<SessionState>.Continuation] = [:]

    /// État courant.
    public private(set) var state: SessionState = .initial

    /// Crée une session inactive.
    public init(sleepPreventer: any SleepPreventer, clock: any WallClock) {
        self.sleepPreventer = sleepPreventer
        self.clock = clock
    }

    /// Démarre une session, ou remplace la session en cours par une nouvelle dans le mode donné.
    ///
    /// - Throws: l'erreur du ``SleepPreventer`` si le blocage ne peut pas être activé ; l'état reste alors
    ///   inactif.
    public func start(_ mode: SessionMode) throws {
        if !state.isActive {
            try sleepPreventer.activate()
        }
        update(.active(ActiveSession(mode: mode, startedAt: clock.now())))
    }

    /// Arrête la session en cours. Sans effet si aucune session n'est active.
    public func stop(_ reason: StopReason) {
        guard state.isActive else { return }
        sleepPreventer.release()
        update(.inactive(lastStopReason: reason))
    }

    /// Flux des états : émet l'état courant tout de suite, puis chaque changement.
    public func stateUpdates() -> AsyncStream<SessionState> {
        let (stream, continuation) = AsyncStream<SessionState>.makeStream()
        let id = UUID()
        subscribers[id] = continuation
        continuation.onTermination = { [weak self] _ in
            Task { await self?.removeSubscriber(id) }
        }
        continuation.yield(state)
        return stream
    }

    private func update(_ newState: SessionState) {
        state = newState
        subscribers.values.forEach { $0.yield(newState) }
    }

    private func removeSubscriber(_ id: UUID) {
        subscribers.removeValue(forKey: id)
    }
}
