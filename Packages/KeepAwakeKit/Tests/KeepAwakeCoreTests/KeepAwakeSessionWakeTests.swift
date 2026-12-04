import Foundation
import KeepAwakeTestSupport
import Testing

@testable import KeepAwakeCore

@Suite("KeepAwakeSession — réveil")
struct KeepAwakeSessionWakeTests {
    private let preventer = FakeSleepPreventer()
    private let clock = TestClock(now: Date(timeIntervalSinceReferenceDate: 1_000))
    private let wakeMonitor = FakeWakeMonitor()

    private func makeObservedSession() async -> KeepAwakeSession {
        let session = KeepAwakeSession(sleepPreventer: preventer, clock: clock)
        await session.observeWakes(from: wakeMonitor)
        return session
    }

    @Test("Réveil après l'échéance : la session s'arrête avec timerExpired")
    func wakeAfterDeadline() async throws {
        let session = await makeObservedSession()
        var updates = await session.stateUpdates().makeAsyncIterator()
        _ = await updates.next()
        try await session.start(.timed(.seconds(900)))
        _ = await updates.next()

        clock.jump(by: .seconds(3600))
        #expect(await session.state.isActive)

        wakeMonitor.simulateWake()
        #expect(await updates.next() == .inactive(lastStopReason: .timerExpired))
        #expect(preventer.calls == [.activate, .release])
    }

    @Test("Réveil avant l'échéance : la session continue")
    func wakeBeforeDeadline() async throws {
        let session = await makeObservedSession()
        try await session.start(.timed(.seconds(900)))
        clock.jump(by: .seconds(300))

        wakeMonitor.simulateWake()
        await session.stopIfExpired()  // passe derrière le traitement du réveil
        #expect(await session.state.isActive)
    }

    @Test("Réveil pendant une session illimitée ou en veille normale : aucun effet")
    func wakeWithoutTimer() async throws {
        let session = await makeObservedSession()
        await session.stopIfExpired()
        #expect(await session.state == .initial)

        try await session.start(.indefinite)
        clock.jump(by: .seconds(86_400))
        await session.stopIfExpired()
        #expect(await session.state.isActive)
    }
}
