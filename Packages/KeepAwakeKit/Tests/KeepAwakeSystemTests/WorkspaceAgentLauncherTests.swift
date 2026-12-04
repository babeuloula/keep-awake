import Testing

@testable import KeepAwakeSystem

@Suite("WorkspaceAgentLauncher")
struct WorkspaceAgentLauncherTests {
    @Test("Une app inexistante n'est pas considérée comme lancée")
    func unknownAppIsNotRunning() {
        #expect(!WorkspaceAgentLauncher(bundleIdentifier: "fr.babeuloula.keepawake.tests.absent").isAgentRunning())
    }
}
