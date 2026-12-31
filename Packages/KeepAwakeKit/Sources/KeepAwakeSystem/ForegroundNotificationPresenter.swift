import Foundation
@preconcurrency import UserNotifications

/// Affiche les notifications même quand une fenêtre de l'app est au premier plan (KA-42).
///
/// Sans délégué, macOS ignore les notifications de l'app active : une session arrêtée pendant que les réglages sont
/// ouverts passerait inaperçue.
public final class ForegroundNotificationPresenter: NSObject, UNUserNotificationCenterDelegate {
    /// Présentation demandée : bannière, centre de notifications et son, comme en arrière-plan.
    static let presentationOptions: UNNotificationPresentationOptions = [.banner, .list, .sound]

    /// Devient le délégué du centre de notifications. À appeler avant la fin du lancement ; le centre ne garde qu'une
    /// référence faible, l'appelant doit conserver l'objet.
    public func install() {
        UNUserNotificationCenter.current().delegate = self
    }

    /// Appelé par le système pour une notification reçue pendant que l'app est au premier plan.
    public func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler(Self.presentationOptions)
    }
}
