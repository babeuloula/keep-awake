import KeepAwakeCore
import ServiceManagement

/// Lancement à l'ouverture de session via `SMAppService.mainApp` (sans helper ni droits admin).
public struct SMAppServiceLoginItemManager: LoginItemManager {
    /// Crée le gestionnaire.
    public init() {}

    /// État relu auprès du système à chaque appel : reflète un retrait fait dans Réglages Système.
    public var status: LoginItemStatus {
        Self.status(from: SMAppService.mainApp.status)
    }

    /// Enregistre ou retire l'app des éléments de connexion.
    public func setEnabled(_ enabled: Bool) throws {
        if enabled {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    }

    /// Traduit l'état de `ServiceManagement`.
    static func status(from status: SMAppService.Status) -> LoginItemStatus {
        switch status {
        case .enabled: .enabled
        case .requiresApproval: .requiresApproval
        case .notRegistered, .notFound: .disabled
        @unknown default: .disabled
        }
    }
}
