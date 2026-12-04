import KeepAwakeCore
import WidgetKit

/// Recharge la commande du Centre de contrôle via WidgetKit.
public struct WidgetControlReloader: ControlReloader {
    /// Crée le rechargeur.
    public init() {}

    /// Demande au système de relire la valeur de la commande (son `ControlValueProvider`).
    public func reloadControl() {
        ControlCenter.shared.reloadControls(ofKind: AppIdentifiers.controlKind)
    }
}

/// Transmet les demandes de la commande à l'app agent par notification Darwin (ADR 0002).
public struct DarwinControlRequestSender: ControlRequestSender {
    /// Crée l'émetteur.
    public init() {}

    /// Publie la notification Darwin de la demande.
    public func send(_ request: ControlRequest) {
        DarwinNotificationCenter.post(request)
    }
}
