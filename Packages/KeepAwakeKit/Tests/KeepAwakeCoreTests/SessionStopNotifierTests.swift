import Foundation
import KeepAwakeTestSupport
import Testing

@testable import KeepAwakeCore

@Suite("SessionStopNotifier")
struct SessionStopNotifierTests {
    private let notifier = FakeNotifier()
    private let clock = TestClock()

    private func makeSession(settings: UserSettings = .defaults) async -> (KeepAwakeSession, SessionStopNotifier) {
        let session = KeepAwakeSession(sleepPreventer: FakeSleepPreventer(), clock: clock)
        let stopNotifier = SessionStopNotifier(
            session: session,
            notifier: notifier,
            settingsStore: InMemorySettingsStore(settings)
        )
        await stopNotifier.start()
        return (session, stopNotifier)
    }

    /// Laisse le notificateur traiter les états publiés.
    private func drain() async throws {
        try await Task.sleep(for: .milliseconds(30))
    }

    @Test(
        "Arrêts notifiés : minuteur, batterie, verrouillage",
        arguments: [StopReason.timerExpired, .lowBattery, .sessionLocked])
    func notifiableStops(reason: StopReason) async throws {
        let (session, _) = await makeSession()
        try await session.start(.indefinite)
        await session.stop(reason)
        try await drain()
        #expect(notifier.notifiedReasons == [reason])
    }

    @Test("Arrêt manuel ou fermeture : aucune notification", arguments: [StopReason.user, .appTerminating])
    func silentStops(reason: StopReason) async throws {
        let (session, _) = await makeSession()
        try await session.start(.indefinite)
        await session.stop(reason)
        try await drain()
        #expect(notifier.notifiedReasons.isEmpty)
    }

    @Test("Fin réelle d'un minuteur : notifiée")
    func realTimerExpiry() async throws {
        let (session, _) = await makeSession()
        try await session.start(.timed(.seconds(60)))
        await clock.waitForSleepers()
        clock.advance(by: .seconds(60))
        while notifier.notifiedReasons.isEmpty { await Task.yield() }
        #expect(notifier.notifiedReasons == [.timerExpired])
    }

    @Test("Notifications désactivées : ni autorisation ni notification")
    func disabled() async throws {
        let (session, _) = await makeSession(settings: UserSettings(notificationsEnabled: false))
        try await session.start(.timed(.seconds(60)))
        await session.stop(.lowBattery)
        try await drain()
        #expect(notifier.authorizationRequestCount == 0)
        #expect(notifier.notifiedReasons.isEmpty)
    }

    @Test("Pas d'autorisation demandée au lancement, seulement au premier besoin")
    func authorizationOnFirstNeed() async throws {
        let (session, _) = await makeSession(settings: UserSettings(lowBatteryGuardEnabled: false))
        try await drain()
        #expect(notifier.authorizationRequestCount == 0)

        try await session.start(.indefinite)  // ne peut pas s'arrêter seule : pas encore besoin
        try await drain()
        #expect(notifier.authorizationRequestCount == 0)

        try await session.start(.timed(.seconds(900)))
        try await drain()
        #expect(notifier.authorizationRequestCount == 1)
    }

    @Test(
        "Une session peut notifier si elle est minutée ou si un garde-fou est activé",
        arguments: [
            (SessionMode.timed(.seconds(60)), UserSettings(lowBatteryGuardEnabled: false), true),
            (.indefinite, UserSettings(lowBatteryGuardEnabled: true), true),
            (.indefinite, UserSettings(lowBatteryGuardEnabled: false, lockGuardEnabled: true), true),
            (.indefinite, UserSettings(lowBatteryGuardEnabled: false, lockGuardEnabled: false), false),
        ]
    )
    func mayNotify(mode: SessionMode, settings: UserSettings, expected: Bool) {
        #expect(SessionStopNotifier.mayNotify(mode: mode, settings: settings) == expected)
    }
}
