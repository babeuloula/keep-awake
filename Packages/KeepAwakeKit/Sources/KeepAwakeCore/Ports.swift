import Foundation

/// Port de l'horloge : heure murale et attente jusqu'à une échéance.
///
/// Injecté dans le cœur pour qu'aucun calcul ne dépende de `Date()` en direct (ADR 0004 pour le nom).
public protocol WallClock: Sendable {
    /// Instant présent.
    func now() -> Date

    /// Suspend la tâche jusqu'à `deadline`.
    ///
    /// - Throws: `CancellationError` si la tâche est annulée avant l'échéance.
    func sleep(until deadline: Date) async throws
}

/// État de l'alimentation du Mac.
public enum PowerSourceState: Sendable, Equatable {
    /// Mac sans batterie (iMac, Mac mini…) : le garde-fou batterie est indisponible.
    case noBattery
    /// Sur secteur, avec le niveau de batterie en pourcentage.
    case acPower(batteryLevel: Int)
    /// Sur batterie, avec son niveau en pourcentage.
    case battery(level: Int)
}

/// Port qui observe la source d'alimentation et le niveau de batterie.
public protocol PowerSourceMonitor: Sendable {
    /// État actuel de l'alimentation.
    func currentState() -> PowerSourceState

    /// Flux des changements d'état de l'alimentation.
    func stateUpdates() -> AsyncStream<PowerSourceState>
}

/// Port qui signale le verrouillage de la session utilisateur (changement rapide d'utilisateur compris).
public protocol SessionLockMonitor: Sendable {
    /// Flux émis à chaque verrouillage.
    func lockEvents() -> AsyncStream<Void>
}

/// Port qui signale le réveil du Mac après une mise en veille.
public protocol WakeMonitor: Sendable {
    /// Flux émis à chaque réveil.
    func wakeEvents() -> AsyncStream<Void>
}

/// Port qui prévient l'utilisateur qu'une session s'est arrêtée sans action de sa part.
public protocol Notifier: Sendable {
    /// Demande l'autorisation d'envoyer des notifications si elle n'a jamais été demandée.
    /// Un refus n'empêche pas l'app de fonctionner.
    func requestAuthorizationIfNeeded() async

    /// Envoie la notification correspondant à `reason`.
    func notifySessionStopped(reason: StopReason) async
}

/// Port de persistance des réglages.
public protocol SettingsStore: Sendable {
    /// Réglages enregistrés, ou valeurs par défaut.
    func load() -> UserSettings

    /// Enregistre les réglages.
    func save(_ settings: UserSettings)
}

/// Port qui demande au Centre de contrôle de relire l'état de la commande.
public protocol ControlReloader: Sendable {
    /// Recharge la commande « Rester éveillé ».
    func reloadControl()
}

/// Port qui transmet une demande de la commande à l'app agent en cours d'exécution.
public protocol ControlRequestSender: Sendable {
    /// Envoie la demande.
    func send(_ request: ControlRequest)
}

/// Port qui sait si l'app agent tourne et peut la lancer avec une demande.
public protocol AgentLauncher: Sendable {
    /// Indique si l'app agent est lancée (remplace le heartbeat de la spec, ADR 0006).
    func isAgentRunning() -> Bool

    /// Lance l'app agent en lui transmettant `request` (URL `keepawake://…`).
    ///
    /// - Throws: si le système refuse de lancer l'app.
    func launchAgent(with request: ControlRequest) async throws
}

/// État de l'élément de connexion de l'app.
public enum LoginItemStatus: Sendable, Equatable {
    /// L'app se lance à l'ouverture de session.
    case enabled
    /// Enregistrée, mais l'utilisateur doit l'autoriser dans Réglages Système → Éléments de connexion.
    case requiresApproval
    /// L'app ne se lance pas à l'ouverture de session (jamais activé, ou retiré par l'utilisateur).
    case disabled
}

/// Port du lancement à l'ouverture de session.
public protocol LoginItemManager: Sendable {
    /// État actuel, relu auprès du système (l'utilisateur peut le changer dans Réglages Système).
    var status: LoginItemStatus { get }

    /// Active ou désactive le lancement à l'ouverture de session.
    func setEnabled(_ enabled: Bool) throws
}
