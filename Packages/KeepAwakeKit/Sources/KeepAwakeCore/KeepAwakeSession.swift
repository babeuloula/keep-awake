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
///
/// Une session minutée s'arrête d'elle-même à l'échéance avec ``StopReason/timerExpired`` (spec §3.2).
/// Remplacer ou arrêter la session annule le minuteur en cours. Au réveil du Mac, une échéance dépassée
/// pendant la veille arrête la session immédiatement (``observeWakes(from:)``).
public actor KeepAwakeSession {
    private let sleepPreventer: any SleepPreventer
    private let clock: any WallClock
    private var subscribers: [UUID: AsyncStream<SessionState>.Continuation] = [:]
    private var timerTask: Task<Void, Never>?
    private var wakeObservation: Task<Void, Never>?
    /// Incrémenté à chaque démarrage : un minuteur d'une session remplacée ne peut pas arrêter la suivante.
    private var generation = 0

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
        let session = ActiveSession(mode: mode, startedAt: clock.now())
        update(.active(session))
        scheduleTimer(for: session)
    }

    /// Arrête la session en cours. Sans effet si aucune session n'est active.
    public func stop(_ reason: StopReason) {
        guard state.isActive else { return }
        cancelTimer()
        sleepPreventer.release()
        update(.inactive(lastStopReason: reason))
    }

    /// Vérifie l'échéance à chaque réveil signalé par `monitor`.
    ///
    /// Pendant une veille manuelle (menu Pomme, capot fermé), le minuteur peut ne pas se déclencher à l'heure
    /// (horloge continue ou changement d'heure) : on contrôle l'heure murale au réveil (spec §3.2).
    public func observeWakes(from monitor: any WakeMonitor) {
        wakeObservation?.cancel()
        let wakes = monitor.wakeEvents()
        wakeObservation = Task {
            for await _ in wakes {
                self.stopIfExpired()
            }
        }
    }

    /// Arrête la session avec ``StopReason/timerExpired`` si son échéance est atteinte.
    public func stopIfExpired() {
        guard let endsAt = state.activeSession?.endsAt, endsAt <= clock.now() else { return }
        stop(.timerExpired)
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

    private func scheduleTimer(for session: ActiveSession) {
        cancelTimer()
        generation += 1
        guard let endsAt = session.endsAt else { return }
        let expectedGeneration = generation
        timerTask = Task { [clock] in
            do {
                try await clock.sleep(until: endsAt)
            } catch {
                return  // Annulé : la session a été remplacée ou arrêtée.
            }
            self.timerExpired(generation: expectedGeneration)
        }
    }

    private func cancelTimer() {
        timerTask?.cancel()
        timerTask = nil
    }

    private func timerExpired(generation expectedGeneration: Int) {
        guard expectedGeneration == generation else { return }
        stop(.timerExpired)
    }

    private func update(_ newState: SessionState) {
        state = newState
        subscribers.values.forEach { $0.yield(newState) }
    }

    private func removeSubscriber(_ id: UUID) {
        subscribers.removeValue(forKey: id)
    }
}
