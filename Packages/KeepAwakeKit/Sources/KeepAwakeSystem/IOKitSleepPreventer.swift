import Foundation
import IOKit.pwr_mgt
import KeepAwakeCore
import Synchronization

/// Empêche la veille avec deux assertions IOKit publiques, sans droits administrateur.
///
/// Équivalent de `caffeinate -di` : une assertion contre la veille de l'écran et une contre la veille
/// système dues à l'inactivité. Si le processus meurt, le noyau relâche les assertions : le Mac ne peut
/// pas rester bloqué éveillé par erreur.
public final class IOKitSleepPreventer: SleepPreventer {
    /// Types d'assertion posés. Les constantes C (`kIOPMAssertionType…`) sont des macros `CFSTR`
    /// non importées en Swift, d'où les littéraux.
    public static let assertionTypes = ["PreventUserIdleDisplaySleep", "PreventUserIdleSystemSleep"]

    /// Raison affichée par `pmset -g assertions`, dans la langue de l'utilisateur.
    public static var defaultReason: String {
        String(
            localized: "Keeping your Mac and display awake at your request.",
            bundle: .module,
            comment: "Raison des assertions IOKit, visible avec pmset -g assertions."
        )
    }

    private let name: String
    private let reason: String
    private let assertionIDs = Mutex<[IOPMAssertionID]>([])

    /// Crée un bloqueur dont les assertions porteront le nom et la raison donnés
    /// (visibles avec `pmset -g assertions`).
    public init(name: String = AppIdentifiers.assertionName, reason: String = IOKitSleepPreventer.defaultReason) {
        self.name = name
        self.reason = reason
    }

    deinit {
        release()
    }

    /// Indique si les assertions sont posées.
    public var isActive: Bool {
        assertionIDs.withLock { !$0.isEmpty }
    }

    /// Pose les deux assertions. Idempotent.
    public func activate() throws {
        try assertionIDs.withLock { ids in
            guard ids.isEmpty else { return }
            var created: [IOPMAssertionID] = []
            for type in Self.assertionTypes {
                var id = IOPMAssertionID(0)
                // La raison est déjà localisée : pas de bundle de localisation à fournir à powerd.
                let result = IOPMAssertionCreateWithDescription(
                    type as CFString,
                    name as CFString,
                    nil,
                    reason as CFString,
                    nil,
                    0,
                    nil,
                    &id
                )
                guard result == kIOReturnSuccess else {
                    // On ne laisse jamais une seule des deux assertions posée.
                    created.forEach { IOPMAssertionRelease($0) }
                    throw SleepPreventerError.assertionCreationFailed(type: type, code: result)
                }
                created.append(id)
            }
            ids = created
        }
    }

    /// Relâche les assertions posées.
    public func release() {
        assertionIDs.withLock { ids in
            ids.forEach { IOPMAssertionRelease($0) }
            ids.removeAll()
        }
    }
}

/// Erreurs de pose des assertions IOKit.
public enum SleepPreventerError: Error, Equatable {
    /// IOKit a refusé de créer l'assertion du type donné.
    case assertionCreationFailed(type: String, code: IOReturn)
}
