import Foundation

/// Garde-fou : observe une source d'événements injectée et demande l'arrêt de la session le cas échéant
/// (spec §3.3). Ajouter un garde-fou = ajouter une implémentation, sans toucher à la session.
public protocol SessionGuard: Sendable {
    /// Flux des raisons d'arrêter la session, émises au fil des événements observés.
    func stopReasons() -> AsyncStream<StopReason>

    /// Raison d'arrêter immédiatement une session qui démarre, `nil` si rien ne s'y oppose.
    func stopReasonAtSessionStart() -> StopReason?
}

/// Applique les garde-fous à la session : chaque raison émise arrête la session active.
public actor SessionGuardian {
    private let session: KeepAwakeSession
    private let guards: [any SessionGuard]
    private var tasks: [Task<Void, Never>] = []

    /// Crée le gardien des garde-fous `guards` pour `session`.
    public init(session: KeepAwakeSession, guards: [any SessionGuard]) {
        self.session = session
        self.guards = guards
    }

    /// Commence à observer les garde-fous et les démarrages de session.
    public func start() async {
        guard tasks.isEmpty else { return }
        for sessionGuard in guards {
            let reasons = sessionGuard.stopReasons()
            tasks.append(
                Task { [session] in
                    for await reason in reasons {
                        await session.stop(reason)
                    }
                })
        }
        let states = await session.stateUpdates()
        tasks.append(
            Task { [session, guards] in
                var wasActive = false
                for await state in states {
                    defer { wasActive = state.isActive }
                    guard state.isActive, !wasActive else { continue }
                    if let reason = guards.lazy.compactMap({ $0.stopReasonAtSessionStart() }).first {
                        await session.stop(reason)
                    }
                }
            })
    }

    /// Arrête l'observation.
    public func stop() {
        tasks.forEach { $0.cancel() }
        tasks.removeAll()
    }
}
