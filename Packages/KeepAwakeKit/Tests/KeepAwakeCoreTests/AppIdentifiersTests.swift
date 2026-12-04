import Testing

@testable import KeepAwakeCore

@Suite("AppIdentifiers")
struct AppIdentifiersTests {
    @Test("L'extension est imbriquée dans l'identifiant de l'app")
    func extensionIsNestedInAppBundle() {
        #expect(AppIdentifiers.controlExtensionBundle.hasPrefix(AppIdentifiers.appBundle + "."))
    }

    @Test("Le genre de la commande appartient à l'extension")
    func controlKindBelongsToExtension() {
        #expect(AppIdentifiers.controlKind.hasPrefix(AppIdentifiers.controlExtensionBundle))
    }
}
