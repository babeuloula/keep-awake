import Foundation
import KeepAwakeCore
import KeepAwakeTestSupport
import Testing

@Suite("TestClock")
struct TestClockTests {
    @Test("Le temps n'avance que sur demande")
    func advance() {
        let start = Date(timeIntervalSinceReferenceDate: 100)
        let clock = TestClock(now: start)
        #expect(clock.now() == start)
        clock.advance(by: .seconds(30))
        #expect(clock.now() == start.addingTimeInterval(30))
    }

    @Test("Une attente se termine exactement à l'échéance")
    func sleepResumesAtDeadline() async throws {
        let clock = TestClock()
        let deadline = clock.now().addingTimeInterval(60)
        let task = Task { try await clock.sleep(until: deadline) }
        await clock.waitForSleepers()

        clock.advance(by: .seconds(59))
        #expect(clock.pendingSleepersCount == 1)
        clock.advance(by: .seconds(1))
        try await task.value
        #expect(clock.pendingSleepersCount == 0)
    }

    @Test("Une échéance passée rend la main immédiatement")
    func pastDeadline() async throws {
        let clock = TestClock()
        try await clock.sleep(until: clock.now().addingTimeInterval(-1))
    }

    @Test("Annuler la tâche interrompt l'attente")
    func cancellation() async {
        let clock = TestClock()
        let task = Task { try await clock.sleep(until: clock.now().addingTimeInterval(60)) }
        await clock.waitForSleepers()
        task.cancel()
        await #expect(throws: CancellationError.self) { try await task.value }
        #expect(clock.pendingSleepersCount == 0)
    }
}

@Suite("Fakes")
struct FakesTests {
    struct Refused: Error {}

    @Test("FakeSleepPreventer enregistre les appels et peut refuser une activation")
    func fakeSleepPreventer() throws {
        let preventer = FakeSleepPreventer()
        preventer.failNextActivation(with: Refused())
        #expect(throws: Refused.self) { try preventer.activate() }
        #expect(!preventer.isActive)
        try preventer.activate()
        #expect(preventer.isActive)
        preventer.release()
        #expect(preventer.calls == [.activate, .activate, .release])
    }

    @Test("FakePowerSourceMonitor publie les scénarios aux abonnés")
    func fakePowerSource() async {
        let monitor = FakePowerSourceMonitor.onAC()
        #expect(FakePowerSourceMonitor.noBattery().currentState() == .noBattery)
        #expect(FakePowerSourceMonitor.onBatteryHalf().currentState() == .battery(level: 50))
        var iterator = monitor.stateUpdates().makeAsyncIterator()
        monitor.simulateDischarge(from: 11, to: 9)
        #expect(await iterator.next() == .battery(level: 11))
        #expect(await iterator.next() == .battery(level: 10))
        #expect(await iterator.next() == .battery(level: 9))
        #expect(monitor.currentState() == .battery(level: 9))
    }

    @Test("Les moniteurs de verrouillage et de réveil diffusent à tous les abonnés")
    func lockAndWake() async {
        let lock = FakeSessionLockMonitor()
        let wake = FakeWakeMonitor()
        var lockA = lock.lockEvents().makeAsyncIterator()
        var lockB = lock.lockEvents().makeAsyncIterator()
        var wakes = wake.wakeEvents().makeAsyncIterator()
        #expect(lock.subscriberCount == 2)
        lock.simulateLock()
        wake.simulateWake()
        #expect(await lockA.next() != nil)
        #expect(await lockB.next() != nil)
        #expect(await wakes.next() != nil)
        #expect(wake.subscriberCount == 1)
    }

    @Test("FakeNotifier et InMemorySettingsStore enregistrent ce qu'ils reçoivent")
    func notifierAndStore() async {
        let notifier = FakeNotifier()
        await notifier.notifySessionStopped(reason: .timerExpired)
        #expect(notifier.notifiedReasons == [.timerExpired])

        let store = InMemorySettingsStore()
        #expect(store.load() == .defaults)
        store.save(UserSettings(lockGuardEnabled: true))
        #expect(store.load().lockGuardEnabled)
    }
}
