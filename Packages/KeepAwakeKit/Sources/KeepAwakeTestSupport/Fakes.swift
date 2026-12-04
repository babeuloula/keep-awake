import Foundation
import KeepAwakeCore
import Synchronization

/// Faux bloqueur de veille qui enregistre les appels reçus.
public final class FakeSleepPreventer: SleepPreventer {
    /// Appel reçu par le faux.
    public enum Call: Equatable, Sendable {
        /// `activate()`.
        case activate
        /// `release()`.
        case release
    }

    private struct State {
        var calls: [Call] = []
        var isActive = false
        var activationError: (any Error)?
    }

    private let state = Mutex(State())

    /// Crée un faux bloqueur inactif.
    public init() {}

    /// Appels reçus, dans l'ordre.
    public var calls: [Call] {
        state.withLock { $0.calls }
    }

    /// Erreur à renvoyer au prochain `activate()`, pour simuler un refus d'IOKit.
    public func failNextActivation(with error: any Error) {
        state.withLock { $0.activationError = error }
    }

    /// Indique si le blocage est actif.
    public var isActive: Bool {
        state.withLock { $0.isActive }
    }

    /// Enregistre l'appel et active le blocage, sauf erreur programmée.
    public func activate() throws {
        try state.withLock { state in
            state.calls.append(.activate)
            if let error = state.activationError {
                state.activationError = nil
                throw error
            }
            state.isActive = true
        }
    }

    /// Enregistre l'appel et relâche le blocage.
    public func release() {
        state.withLock { state in
            state.calls.append(.release)
            state.isActive = false
        }
    }
}

/// Fausse source d'alimentation, avec des scénarios nommés.
public final class FakePowerSourceMonitor: PowerSourceMonitor {
    private let current: Mutex<PowerSourceState>
    private let source = EventSource<PowerSourceState>()

    /// Crée une source d'alimentation dans l'état donné.
    public init(_ state: PowerSourceState) {
        current = Mutex(state)
    }

    /// Mac portable sur secteur, batterie pleine.
    public static func onAC() -> FakePowerSourceMonitor { .init(.acPower(batteryLevel: 100)) }
    /// Mac portable sur batterie à 50 %.
    public static func onBatteryHalf() -> FakePowerSourceMonitor { .init(.battery(level: 50)) }
    /// Mac sans batterie (iMac, Mac mini).
    public static func noBattery() -> FakePowerSourceMonitor { .init(.noBattery) }

    /// État actuel.
    public func currentState() -> PowerSourceState {
        current.withLock { $0 }
    }

    /// Flux des changements.
    public func stateUpdates() -> AsyncStream<PowerSourceState> {
        source.stream()
    }

    /// Change l'état et le publie aux abonnés.
    public func simulate(_ state: PowerSourceState) {
        current.withLock { $0 = state }
        source.send(state)
    }

    /// Fait descendre la batterie (sur batterie) jusqu'à `level`, palier par palier.
    public func simulateDischarge(from start: Int, to level: Int) {
        for value in stride(from: start, through: level, by: -1) {
            simulate(.battery(level: value))
        }
    }

    /// Nombre d'abonnés au flux.
    public var subscriberCount: Int { source.subscriberCount }
}

/// Faux moniteur de verrouillage.
public final class FakeSessionLockMonitor: SessionLockMonitor {
    private let source = EventSource<Void>()

    /// Crée un moniteur sans événement.
    public init() {}

    /// Flux des verrouillages.
    public func lockEvents() -> AsyncStream<Void> { source.stream() }

    /// Simule un verrouillage de session.
    public func simulateLock() { source.send(()) }

    /// Nombre d'abonnés au flux.
    public var subscriberCount: Int { source.subscriberCount }
}

/// Faux moniteur de réveil.
public final class FakeWakeMonitor: WakeMonitor {
    private let source = EventSource<Void>()

    /// Crée un moniteur sans événement.
    public init() {}

    /// Flux des réveils.
    public func wakeEvents() -> AsyncStream<Void> { source.stream() }

    /// Simule un réveil du Mac.
    public func simulateWake() { source.send(()) }

    /// Nombre d'abonnés au flux.
    public var subscriberCount: Int { source.subscriberCount }
}

/// Faux notificateur qui enregistre les notifications envoyées.
public final class FakeNotifier: Notifier {
    private let sent = Mutex<[StopReason]>([])
    private let authorizationRequests = Mutex(0)

    /// Nombre de demandes d'autorisation.
    public var authorizationRequestCount: Int {
        authorizationRequests.withLock { $0 }
    }

    /// Enregistre la demande d'autorisation.
    public func requestAuthorizationIfNeeded() async {
        authorizationRequests.withLock { $0 += 1 }
    }

    /// Crée un notificateur vide.
    public init() {}

    /// Raisons notifiées, dans l'ordre.
    public var notifiedReasons: [StopReason] {
        sent.withLock { $0 }
    }

    /// Enregistre la notification.
    public func notifySessionStopped(reason: StopReason) async {
        sent.withLock { $0.append(reason) }
    }
}

/// Stockage des réglages en mémoire.
public final class InMemorySettingsStore: SettingsStore {
    private let settings: Mutex<UserSettings>

    /// Crée un stockage contenant `settings`.
    public init(_ settings: UserSettings = .defaults) {
        self.settings = Mutex(settings)
    }

    /// Réglages enregistrés.
    public func load() -> UserSettings {
        settings.withLock { $0 }
    }

    /// Remplace les réglages enregistrés.
    public func save(_ newSettings: UserSettings) {
        settings.withLock { $0 = newSettings }
    }
}

/// Faux rechargeur de la commande qui compte les rechargements.
public final class FakeControlReloader: ControlReloader {
    private let count = Mutex(0)

    /// Crée un rechargeur sans appel.
    public init() {}

    /// Nombre de rechargements demandés.
    public var reloadCount: Int {
        count.withLock { $0 }
    }

    /// Enregistre le rechargement.
    public func reloadControl() {
        count.withLock { $0 += 1 }
    }
}

/// Faux émetteur de demandes qui enregistre les demandes envoyées.
public final class FakeControlRequestSender: ControlRequestSender {
    private let requests = Mutex<[ControlRequest]>([])

    /// Crée un émetteur vide.
    public init() {}

    /// Demandes envoyées, dans l'ordre.
    public var sentRequests: [ControlRequest] {
        requests.withLock { $0 }
    }

    /// Enregistre la demande.
    public func send(_ request: ControlRequest) {
        requests.withLock { $0.append(request) }
    }
}

/// Faux lanceur d'agent : l'agent est lancé ou non, et le lancement peut échouer.
public final class FakeAgentLauncher: AgentLauncher {
    private struct State {
        var isRunning: Bool
        var launchError: (any Error)?
        var launches: [ControlRequest] = []
    }

    private let state: Mutex<State>

    /// Crée un lanceur dont l'agent tourne (`isRunning`) ou non ; `launchError` fait échouer le lancement.
    public init(isRunning: Bool, launchError: (any Error)? = nil) {
        state = Mutex(State(isRunning: isRunning, launchError: launchError))
    }

    /// Demandes avec lesquelles l'agent a été lancé.
    public var launches: [ControlRequest] {
        state.withLock { $0.launches }
    }

    /// Indique si l'agent tourne.
    public func isAgentRunning() -> Bool {
        state.withLock { $0.isRunning }
    }

    /// Enregistre le lancement, ou lève l'erreur programmée.
    public func launchAgent(with request: ControlRequest) async throws {
        try state.withLock { state in
            if let error = state.launchError { throw error }
            state.launches.append(request)
            state.isRunning = true
        }
    }
}

/// Faux élément de connexion : état modifiable, refus simulable.
public final class FakeLoginItemManager: LoginItemManager {
    private struct State {
        var status: LoginItemStatus
        var error: (any Error)?
    }

    private let state: Mutex<State>

    /// Crée un élément de connexion dans l'état `status` ; `error` fait échouer les changements.
    public init(status: LoginItemStatus = .disabled, error: (any Error)? = nil) {
        state = Mutex(State(status: status, error: error))
    }

    /// État courant.
    public var status: LoginItemStatus {
        state.withLock { $0.status }
    }

    /// Simule un changement fait par l'utilisateur dans Réglages Système.
    public func simulateSystemChange(to status: LoginItemStatus) {
        state.withLock { $0.status = status }
    }

    /// Change l'état, ou lève l'erreur programmée.
    public func setEnabled(_ enabled: Bool) throws {
        try state.withLock { state in
            if let error = state.error { throw error }
            state.status = enabled ? .enabled : .disabled
        }
    }
}
