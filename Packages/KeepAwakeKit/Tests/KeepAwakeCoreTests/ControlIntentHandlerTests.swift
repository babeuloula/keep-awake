import KeepAwakeTestSupport
import Testing

@testable import KeepAwakeCore

@Suite("ControlIntentHandler")
struct ControlIntentHandlerTests {
    struct LaunchRefused: Error {}

    private let sender = FakeControlRequestSender()

    @Test("Agent lancé : la demande lui est transmise", arguments: [true, false])
    func agentRunning(isOn: Bool) async throws {
        let launcher = FakeAgentLauncher(isRunning: true)
        let outcome = try await ControlIntentHandler(sender: sender, launcher: launcher).handle(isOn: isOn)
        #expect(outcome == .sentToAgent)
        #expect(sender.sentRequests == [ControlRequest(isOn: isOn)])
        #expect(launcher.launches.isEmpty)
    }

    @Test("Agent arrêté, activer : l'agent est lancé avec la demande")
    func launchOnActivate() async throws {
        let launcher = FakeAgentLauncher(isRunning: false)
        let outcome = try await ControlIntentHandler(sender: sender, launcher: launcher).handle(isOn: true)
        #expect(outcome == .launchedAgent)
        #expect(launcher.launches == [.activate(.indefinite)])
        #expect(sender.sentRequests.isEmpty)
    }

    @Test("La durée de la configuration est transmise, à l'agent lancé comme au lancement")
    func durationIsForwarded() async throws {
        let running = FakeAgentLauncher(isRunning: true)
        try await ControlIntentHandler(sender: sender, launcher: running).handle(isOn: true, duration: .twoHours)
        #expect(sender.sentRequests == [.activate(.twoHours)])

        let stopped = FakeAgentLauncher(isRunning: false)
        try await ControlIntentHandler(sender: sender, launcher: stopped).handle(isOn: true, duration: .oneHour)
        #expect(stopped.launches == [.activate(.oneHour)])
    }

    @Test("Agent arrêté, désactiver : rien à faire")
    func deactivateWithoutAgent() async throws {
        let launcher = FakeAgentLauncher(isRunning: false)
        let outcome = try await ControlIntentHandler(sender: sender, launcher: launcher).handle(isOn: false)
        #expect(outcome == .nothingToDo)
        #expect(launcher.launches.isEmpty)
        #expect(sender.sentRequests.isEmpty)
    }

    @Test("Lancement refusé : l'erreur remonte pour que la commande reste à « off »")
    func launchFailure() async {
        let launcher = FakeAgentLauncher(isRunning: false, launchError: LaunchRefused())
        await #expect(throws: LaunchRefused.self) {
            try await ControlIntentHandler(sender: sender, launcher: launcher).handle(isOn: true)
        }
        #expect(sender.sentRequests.isEmpty)
    }
}
