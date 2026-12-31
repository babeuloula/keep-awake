import Foundation
import KeepAwakeTestSupport
import Testing

@testable import KeepAwakeCore

@Suite("LowBatteryGuard")
struct LowBatteryGuardTests {
    private let preventer = FakeSleepPreventer()
    private let clock = TestClock()
    private let settings = InMemorySettingsStore()

    private func makeGuardedSession(
        _ monitor: FakePowerSourceMonitor
    ) async -> (KeepAwakeSession, AsyncStream<SessionState>.Iterator) {
        let session = KeepAwakeSession(sleepPreventer: preventer, clock: clock)
        let guardian = SessionGuardian(
            session: session,
            guards: [LowBatteryGuard(monitor: monitor, settingsStore: settings)]
        )
        await guardian.start()
        while monitor.subscriberCount == 0 { await Task.yield() }
        var updates = await session.stateUpdates().makeAsyncIterator()
        _ = await updates.next()
        return (session, updates)
    }

    @Test(
        "Décision : seulement sur batterie, strictement sous le seuil",
        arguments: [
            (PowerSourceState.battery(level: 9), true),
            (.battery(level: 10), false),
            (.battery(level: 50), false),
            (.acPower(batteryLevel: 2), false),
            (.noBattery, false),
        ]
    )
    func decision(state: PowerSourceState, expected: Bool) {
        #expect(LowBatteryGuard.shouldStop(state, threshold: 10) == expected)
    }

    @Test("Mac sans batterie : garde-fou indisponible")
    func availability() {
        #expect(!LowBatteryGuard.isAvailable(for: .noBattery))
        #expect(LowBatteryGuard.isAvailable(for: .battery(level: 80)))
        #expect(LowBatteryGuard.isAvailable(for: .acPower(batteryLevel: 80)))
    }

    @Test("Décharge sous le seuil : la session est coupée avec lowBattery")
    func dischargeStopsSession() async throws {
        let monitor = FakePowerSourceMonitor.onBatteryHalf()
        var (session, updates) = await makeGuardedSession(monitor)
        try await session.start(.indefinite)
        _ = await updates.next()

        monitor.simulateDischarge(from: 12, to: 9)
        #expect(await updates.next() == .inactive(lastStopReason: .lowBattery))
        #expect(!preventer.isActive)
    }

    @Test("Sur secteur, même batterie faible : jamais de coupure")
    func neverOnAC() async throws {
        let monitor = FakePowerSourceMonitor.onAC()
        let (session, _) = await makeGuardedSession(monitor)
        try await session.start(.indefinite)
        monitor.simulate(.acPower(batteryLevel: 3))
        monitor.simulate(.acPower(batteryLevel: 2))
        try await Task.sleep(for: .milliseconds(20))
        #expect(await session.state.isActive)
    }

    @Test("Passage secteur → batterie déjà sous le seuil : coupure immédiate")
    func unplugBelowThreshold() async throws {
        let monitor = FakePowerSourceMonitor(.acPower(batteryLevel: 5))
        var (session, updates) = await makeGuardedSession(monitor)
        try await session.start(.indefinite)
        _ = await updates.next()

        monitor.simulate(.battery(level: 5))
        #expect(await updates.next() == .inactive(lastStopReason: .lowBattery))
    }

    @Test("Démarrer sur batterie déjà sous le seuil : coupure tout de suite")
    func startBelowThreshold() async throws {
        let monitor = FakePowerSourceMonitor(.battery(level: 4))
        var (session, updates) = await makeGuardedSession(monitor)
        try await session.start(.indefinite)
        _ = await updates.next()
        #expect(await updates.next() == .inactive(lastStopReason: .lowBattery))
    }

    @Test("Seuil réglé à 30 % : coupure à 29 %")
    func customThreshold() async throws {
        settings.save(UserSettings(lowBatteryThreshold: 30))
        let monitor = FakePowerSourceMonitor.onBatteryHalf()
        var (session, updates) = await makeGuardedSession(monitor)
        try await session.start(.indefinite)
        _ = await updates.next()

        monitor.simulate(.battery(level: 30))
        monitor.simulate(.battery(level: 29))
        #expect(await updates.next() == .inactive(lastStopReason: .lowBattery))
    }

    @Test("Garde-fou désactivé : aucune coupure")
    func disabled() async throws {
        settings.save(UserSettings(lowBatteryGuardEnabled: false))
        let monitor = FakePowerSourceMonitor(.battery(level: 3))
        let (session, _) = await makeGuardedSession(monitor)
        try await session.start(.indefinite)
        monitor.simulate(.battery(level: 2))
        try await Task.sleep(for: .milliseconds(20))
        #expect(await session.state.isActive)
    }

    @Test("Réévaluer sans session active ne change rien")
    func reevaluateWithoutSession() async {
        let session = KeepAwakeSession(sleepPreventer: preventer, clock: clock)
        let guardian = SessionGuardian(
            session: session,
            guards: [LowBatteryGuard(monitor: FakePowerSourceMonitor(.battery(level: 3)), settingsStore: settings)]
        )
        await guardian.reevaluate()
        #expect(await session.state == .initial)
        #expect(preventer.calls.isEmpty)
    }
}
