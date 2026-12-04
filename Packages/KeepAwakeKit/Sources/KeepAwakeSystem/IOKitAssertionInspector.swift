import Foundation
import IOKit.pwr_mgt

/// Lit les assertions de gestion d'énergie actives sur le système, tous processus confondus.
///
/// Permet à l'extension de la commande de déduire l'état réel sans état partagé : si l'app agent
/// a planté, ses assertions ont disparu et la commande repasse à « off » au prochain rechargement.
public struct IOKitAssertionInspector: Sendable {
    /// Clé du nom d'assertion (`kIOPMAssertionNameKey`, macro `CFSTR` non importée en Swift).
    static let nameKey = "AssertName"
    /// Clé du type d'assertion (`kIOPMAssertionTypeKey`).
    static let typeKey = "AssertType"
    /// Clé de la raison lisible (`kIOPMAssertionHumanReadableReasonKey`).
    static let reasonKey = "HumanReadableReason"

    /// Crée un inspecteur.
    public init() {}

    /// Raison lisible de l'assertion nommée `name`, `nil` si elle n'existe pas ou si la lecture est refusée.
    public func humanReadableReason(ofAssertionNamed name: String) -> String? {
        assertions()?.first { $0[Self.nameKey] as? String == name }?[Self.reasonKey] as? String
    }

    /// Indique si un processus détient une assertion nommée `name` d'un des types attendus.
    ///
    /// - Returns: `nil` si le système refuse la lecture (par exemple à cause du sandbox).
    public func hasAssertion(
        named name: String,
        ofAnyType types: [String] = IOKitSleepPreventer.assertionTypes
    ) -> Bool? {
        guard let assertions = assertions() else { return nil }
        return assertions.contains { assertion in
            assertion[Self.nameKey] as? String == name
                && (assertion[Self.typeKey] as? String).map(types.contains) == true
        }
    }

    /// Toutes les assertions du système, `nil` si la lecture est refusée.
    private func assertions() -> [[String: Any]]? {
        var unmanaged: Unmanaged<CFDictionary>?
        guard IOPMCopyAssertionsByProcess(&unmanaged) == kIOReturnSuccess,
            let byProcess = unmanaged?.takeRetainedValue() as? [AnyHashable: [[String: Any]]]
        else {
            return nil
        }
        return Array(byProcess.values.joined())
    }
}
