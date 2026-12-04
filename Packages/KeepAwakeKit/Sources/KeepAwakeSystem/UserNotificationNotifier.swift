import Foundation
import KeepAwakeCore
import OSLog
@preconcurrency import UserNotifications

/// Notifications locales via `UNUserNotificationCenter`. Aucun réseau.
public struct UserNotificationNotifier: Notifier {
    private let logger = Logger(subsystem: AppIdentifiers.appBundle, category: "Notifications")

    /// Crée le notificateur.
    public init() {}

    /// Demande l'autorisation si l'utilisateur n'a encore jamais répondu.
    public func requestAuthorizationIfNeeded() async {
        let center = UNUserNotificationCenter.current()
        guard await center.notificationSettings().authorizationStatus == .notDetermined else { return }
        do {
            _ = try await center.requestAuthorization(options: [.alert, .sound])
        } catch {
            logger.error("Autorisation de notification impossible : \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Envoie la notification de fin de session. Sans autorisation, le système l'ignore : l'app continue.
    public func notifySessionStopped(reason: StopReason) async {
        guard let body = NotificationText.body(for: reason) else { return }
        let content = UNMutableNotificationContent()
        content.title = NotificationText.title
        content.body = body
        let request = UNNotificationRequest(identifier: "session-stopped", content: content, trigger: nil)
        do {
            try await UNUserNotificationCenter.current().add(request)
        } catch {
            logger.info("Notification non envoyée : \(error.localizedDescription, privacy: .public)")
        }
    }
}

/// Textes des notifications, traduits par le catalogue de `KeepAwakeSystem`.
enum NotificationText {
    static var title: String {
        String(localized: "KeepAwake", bundle: .module, comment: "Titre des notifications.")
    }

    /// Texte de la notification pour `reason`, `nil` si cet arrêt n'est pas notifié.
    static func body(for reason: StopReason) -> String? {
        switch reason {
        case .timerExpired:
            String(
                localized: "The timer has ended. Your Mac can sleep again.",
                bundle: .module,
                comment: "Notification : fin du minuteur."
            )
        case .lowBattery:
            String(
                localized: "Battery is low: your Mac can sleep again.",
                bundle: .module,
                comment: "Notification : le garde-fou batterie a coupé la session."
            )
        case .sessionLocked:
            String(
                localized: "Session locked: your Mac can sleep again.",
                bundle: .module,
                comment: "Notification : le garde-fou verrouillage a coupé la session."
            )
        case .user, .appTerminating:
            nil
        }
    }
}
