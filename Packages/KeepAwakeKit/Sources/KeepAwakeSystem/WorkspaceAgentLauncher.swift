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
        !NSRunningApplication.runningApplications(withBundleIdentifier: bundleIdentifier).isEmpty
    }

    /// Ouvre l'URL de la demande : LaunchServices lance l'agent, qui applique la demande au démarrage.
    public func launchAgent(with request: ControlRequest) async throws {
        guard let url = request.url else { throw LaunchError.invalidURL }
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = false
        _ = try await NSWorkspace.shared.open(url, configuration: configuration)
    }
}
