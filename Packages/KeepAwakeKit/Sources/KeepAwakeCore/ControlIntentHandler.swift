import Foundation

/// Ce que la commande a fait d'une demande de l'utilisateur.
public enum ControlIntentOutcome: Equatable, Sendable {
    /// Demande transmise à l'agent déjà lancé.
    case sentToAgent
    /// Agent lancé avec la demande.
    case launchedAgent
    /// Rien à faire : désactiver alors que l'agent ne tourne pas (aucun blocage ne peut être actif).
    case nothingToDo
}

/// Logique de l'intent de la commande « Rester éveillé », isolée de l'extension pour être testée (ADR 0006).
public struct ControlIntentHandler: Sendable {
    private let sender: any ControlRequestSender
    private let launcher: any AgentLauncher

    /// Crée le gestionnaire.
    public init(sender: any ControlRequestSender, launcher: any AgentLauncher) {
        self.sender = sender
        self.launcher = launcher
    }

    /// Traite la valeur choisie dans la commande ; `duration` est celle de sa configuration (KA-36).
    ///
    /// - Throws: l'erreur de lancement de l'agent : l'intent échoue et la commande reste à « off ».
    @discardableResult
    public func handle(isOn: Bool, duration: ControlDuration = .indefinite) async throws -> ControlIntentOutcome {
        let request = ControlRequest(isOn: isOn, duration: duration)
        if launcher.isAgentRunning() {
            sender.send(request)
            return .sentToAgent
        }
        guard case .activate = request else { return .nothingToDo }
        try await launcher.launchAgent(with: request)
        return .launchedAgent
    }
}
