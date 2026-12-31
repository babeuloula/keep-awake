import AppKit
import KeepAwakeCore

/// Détecte et lance l'app agent via AppKit.
public struct WorkspaceAgentLauncher: AgentLauncher {
    /// Erreurs de lancement.
    public enum LaunchError: Error, Equatable {
        /// La demande n'a pas pu être convertie en URL.
        case invalidURL
    }

    private let bundleIdentifier: String

    /// Crée le lanceur de l'app identifiée par `bundleIdentifier`.
    public init(bundleIdentifier: String = AppIdentifiers.appBundle) {
        self.bundleIdentifier = bundleIdentifier
    }

    /// Indique si l'app agent est lancée.
    public func isAgentRunning() -> Bool {
        !agentProcessIdentifiers().isEmpty
    }

    /// Processus de l'app agent de l'utilisateur courant : l'agent d'un autre compte ouvert sur le même Mac ne
    /// compte pas (ADR 0010).
    public func agentProcessIdentifiers() -> Set<pid_t> {
        let running = NSRunningApplication.runningApplications(withBundleIdentifier: bundleIdentifier)
        return Set(
            running.map(\.processIdentifier).filter { Self.belongsToUser(getuid(), owner: ProcessOwner.userID(of: $0)) }
        )
    }

    /// Un propriétaire illisible (`nil`, par exemple à cause du sandbox de l'extension) n'écarte pas le processus :
    /// la commande continue de fonctionner comme avant.
    static func belongsToUser(_ userID: uid_t, owner: uid_t?) -> Bool {
        owner == nil || owner == userID
    }

    /// Ouvre l'URL de la demande : LaunchServices lance l'agent, qui applique la demande au démarrage.
    public func launchAgent(with request: ControlRequest) async throws {
        guard let url = request.url else { throw LaunchError.invalidURL }
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = false
        _ = try await NSWorkspace.shared.open(url, configuration: configuration)
    }
}
