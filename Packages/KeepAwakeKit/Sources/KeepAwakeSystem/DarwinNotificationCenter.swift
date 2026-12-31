import Foundation
import KeepAwakeCore
import notify

/// Notifications Darwin (`notify(3)`) : messages sans données entre processus, autorisés dans le sandbox
/// de l'extension et ne demandant aucun App Group ni signature Developer ID.
public enum DarwinNotificationCenter {
    /// Publie la notification `name` à tous les processus abonnés.
    public static func post(_ name: String) {
        notify_post(name)
    }

    /// Publie la demande de la commande à l'agent de l'utilisateur `userID`.
    public static func post(_ request: ControlRequest, userID: uid_t) {
        post(request.notificationName(userID: userID))
    }
}

/// Abonnement à une notification Darwin. L'abonnement prend fin quand l'objet est libéré.
public final class DarwinNotificationObserver: Sendable {
    private let token: Int32

    /// S'abonne à `name` ; `handler` est appelé sur `queue` à chaque publication.
    ///
    /// - Returns: `nil` si le système refuse l'abonnement.
    public init?(name: String, queue: DispatchQueue = .main, handler: @escaping @Sendable () -> Void) {
        var token: Int32 = 0
        let status = notify_register_dispatch(name, &token, queue) { _ in handler() }
        guard status == NOTIFY_STATUS_OK else { return nil }
        self.token = token
    }

    /// S'abonne à la demande `request` envoyée par la commande de l'utilisateur `userID` (l'utilisateur courant par
    /// défaut).
    public convenience init?(
        request: ControlRequest,
        userID: uid_t = getuid(),
        queue: DispatchQueue = .main,
        handler: @escaping @Sendable () -> Void
    ) {
        self.init(name: request.notificationName(userID: userID), queue: queue, handler: handler)
    }

    deinit {
        notify_cancel(token)
    }
}
