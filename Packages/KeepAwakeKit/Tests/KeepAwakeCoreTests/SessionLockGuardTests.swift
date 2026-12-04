import Foundation
import KeepAwakeTestSupport
import Testing

@testable import KeepAwakeCore

@Suite("SessionLockGuard")
struct SessionLockGuardTests {
    private let preventer = FakeSleepPreventer()
    private let lockMonitor = FakeSessionLockMonitor()

    private func makeGuardedSession(lockGuardEnabled: Bool) async -> KeepAwakeSession {
        let settings = InMemorySettingsStore(UserSettings(lockGuardEnabled: lockGuardEnabled))
        let session = KeepAwakeSession(sleepPreventer: preventer, clock: TestClock())
        let guardian = SessionGuardian(
            session: session,
            guards: [SessionLockGuard(monitor: lockMonitor, settingsStore: settings)]
        )
        await guardian.start()
        while lockMonitor.subscriberCount == 0 { await Task.yield() }
        return session
    }

    @Test("Garde-fou activé : le verrouillage coupe la session avec sessionLocked")
    func lockStopsSession() async throws {
        let session = await makeGuardedSession(lockGuardEnabled: true)
        var updates = await session.stateUpdates().makeAsyncIterator()
        _ = await updates.next()
        try await session.start(.timed(.seconds(3600)))
        _ = await updates.next()

        lockMonitor.simulateLock()
        #expect(await updates.next() == .inactive(lastStopReason: .sessionLocked))
        #expect(!preventer.isActive)
    }

    @Test("Garde-fou désactivé (par défaut) : le verrouillage ne coupe rien")
    func disabledByDefault() async throws {
        #expect(!UserSettings.defaults.lockGuardEnabled)
        let session = await makeGuardedSession(lockGuardEnabled: false)
        try await session.start(.indefinite)
        lockMonitor.simulateLock()
        try await Task.sleep(for: .milliseconds(20))
        #expect(await session.state.isActive)
    }

    @Test("Après coupure, aucun événement ne relance la session")
    func unlockDoesNotRestart() async throws {
        let session = await makeGuardedSession(lockGuardEnabled: true)
        var updates = await session.stateUpdates().makeAsyncIterator()
        _ = await updates.next()
        try await session.start(.indefinite)
        _ = await updates.next()
        lockMonitor.simulateLock()
        _ = await updates.next()
        lockMonitor.simulateLock()
        try await Task.sleep(for: .milliseconds(20))
        #expect(await session.state == .inactive(lastStopReason: .sessionLocked))
        #expect(preventer.calls == [.activate, .release])
    }

    @Test("Le garde-fou ne bloque jamais un démarrage")
    func noStartCheck() {
        let guardUnderTest = SessionLockGuard(monitor: lockMonitor, settingsStore: InMemorySettingsStore())
        #expect(guardUnderTest.stopReasonAtSessionStart() == nil)
    }
}
