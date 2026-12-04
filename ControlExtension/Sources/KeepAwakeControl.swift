import AppIntents
import KeepAwakeCore
import KeepAwakeSystem
import OSLog
import SwiftUI
import WidgetKit

/// Commande « Rester éveillé » du Centre de contrôle.
///
/// L'extension ne vit que quelques instants : elle ne détient pas les assertions. Elle transmet la
/// demande à l'app agent (en la lançant au besoin) et lit l'état réel dans les assertions du système
/// (ADR 0002, 0006). Activé = session active, quel que soit son mode (spec §4).
struct KeepAwakeControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: AppIdentifiers.controlKind, provider: KeepAwakeValueProvider()) { isOn in
            ControlWidgetToggle("Stay Awake", isOn: isOn, action: SetKeepAwakeIntent()) { isOn in
                Label(isOn ? "On" : "Off", systemImage: isOn ? "cup.and.saucer.fill" : "cup.and.saucer")
            }
        }
        .displayName("Stay Awake")
        .description("Prevents your Mac and display from sleeping.")
    }
}

/// Fournit l'état de la commande : actif si une assertion « KeepAwake » existe sur le système.
struct KeepAwakeValueProvider: ControlValueProvider {
    var previewValue: Bool { false }

    func currentValue() async throws -> Bool {
        let isActive = IOKitAssertionInspector().hasAssertion(named: AppIdentifiers.assertionName)
        ControlLog.logger.info("Lecture de l'état : \(String(describing: isActive), privacy: .public)")
        return isActive ?? false
    }
}

/// Demande d'activation ou de désactivation venant de la commande.
struct SetKeepAwakeIntent: SetValueIntent {
    static let title: LocalizedStringResource = "Stay Awake"

    @Parameter(title: "Enabled")
    var value: Bool

    /// On = session illimitée, off = arrêt par l'utilisateur. La décision est dans le cœur
    /// (`ControlIntentHandler`) ; une erreur de lancement de l'agent laisse la commande à « off ».
    func perform() async throws -> some IntentResult {
        let handler = ControlIntentHandler(sender: DarwinControlRequestSender(), launcher: WorkspaceAgentLauncher())
        let outcome = try await handler.handle(isOn: value)
        ControlLog.logger.info(
            "perform(\(value, privacy: .public)) dans \(Bundle.main.bundleIdentifier ?? "?", privacy: .public) : \(String(describing: outcome), privacy: .public)"
        )
        return .result()
    }
}

/// Journal de l'extension, utile pour suivre la faisabilité avec `log stream`.
enum ControlLog {
    static let logger = Logger(subsystem: AppIdentifiers.controlExtensionBundle, category: "Control")
}
