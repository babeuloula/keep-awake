import Testing
import UserNotifications

@testable import KeepAwakeSystem

@Suite("ForegroundNotificationPresenter")
struct ForegroundNotificationPresenterTests {
    @Test("Au premier plan, la notification s'affiche avec un son")
    func presentationOptions() {
        #expect(ForegroundNotificationPresenter.presentationOptions == [.banner, .list, .sound])
    }

    /// Le système n'appelle le délégué que s'il expose ce sélecteur : une signature légèrement différente
    /// compilerait, mais la notification resterait invisible.
    @Test("Répond à l'appel du système pour une notification reçue au premier plan")
    func implementsSystemCallback() {
        let selector = #selector(
            UNUserNotificationCenterDelegate.userNotificationCenter(_:willPresent:withCompletionHandler:)
        )
        #expect(ForegroundNotificationPresenter().responds(to: selector))
    }
}
