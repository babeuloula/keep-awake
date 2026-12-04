import KeepAwakeCore
import ServiceManagement
import Testing

@testable import KeepAwakeSystem

@Suite("SMAppServiceLoginItemManager")
struct SMAppServiceLoginItemManagerTests {
    @Test(
        "Traduction des états de ServiceManagement",
        arguments: [
            (SMAppService.Status.enabled, LoginItemStatus.enabled),
            (.requiresApproval, .requiresApproval),
            (.notRegistered, .disabled),
            (.notFound, .disabled),
        ]
    )
    func statusMapping(status: SMAppService.Status, expected: LoginItemStatus) {
        #expect(SMAppServiceLoginItemManager.status(from: status) == expected)
    }
}
