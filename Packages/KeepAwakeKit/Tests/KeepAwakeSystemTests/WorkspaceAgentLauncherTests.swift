import Darwin
import Testing

@testable import KeepAwakeSystem

@Suite("WorkspaceAgentLauncher")
struct WorkspaceAgentLauncherTests {
    @Test("Une app inexistante n'est pas considérée comme lancée")
    func unknownAppIsNotRunning() {
        #expect(!WorkspaceAgentLauncher(bundleIdentifier: "fr.babeuloula.keepawake.tests.absent").isAgentRunning())
    }

    @Test("Propriétaire d'un processus : l'utilisateur courant, root, ou inconnu")
    func processOwner() {
        #expect(ProcessOwner.userID(of: getpid()) == getuid())
        #expect(ProcessOwner.userID(of: 1) == 0)
        #expect(ProcessOwner.userID(of: -1) == nil)
    }

    @Test("Un processus d'un autre utilisateur est écarté, un propriétaire illisible est conservé")
    func otherUsersAreExcluded() {
        #expect(WorkspaceAgentLauncher.belongsToUser(getuid(), owner: getuid()))
        #expect(!WorkspaceAgentLauncher.belongsToUser(getuid(), owner: getuid() + 1))
        #expect(WorkspaceAgentLauncher.belongsToUser(getuid(), owner: nil))
    }
}
