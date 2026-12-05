#if DEBUG
    import Foundation
    import KeepAwakeCore
    import KeepAwakeTestSupport
    import Testing

    @testable import KeepAwakePresentation

    @MainActor
    @Suite("Menu développeur")
    struct DeveloperMenuTests {
        private let clock = TestClock()
        private let session: KeepAwakeSession
        private let model: AppModel

        init() {
            session = KeepAwakeSession(sleepPreventer: FakeSleepPreventer(), clock: clock)
            model = AppModel(session: session, clock: clock, controlReloader: FakeControlReloader())
        }

        @Test("Minuteur de 10 secondes")
        func shortTimer() async {
            await model.debugStartShortTimer()
            #expect(await session.state.activeSession?.mode == .timed(.seconds(10)))
        }

        @Test("Simulation d'un arrêt par garde-fou", arguments: [StopReason.lowBattery, .sessionLocked])
        func simulateStop(reason: StopReason) async {
            await model.turnOn()
            await model.debugSimulateStop(reason)
            #expect(await session.state == .inactive(lastStopReason: reason))
        }
    }
#endif
