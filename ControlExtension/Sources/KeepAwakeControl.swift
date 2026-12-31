import AppIntents
import KeepAwakeCore
import KeepAwakeSystem
import OSLog
import SwiftUI
import WidgetKit

/// Commande « Rester éveillé » du Centre de contrôle.
///
/// L'extension ne vit que quelques instants : elle ne détient pas les assertions. Elle transmet la demande à l'app
/// agent (en la lançant au besoin) et lit l'état réel dans les assertions du système (ADR 0002, 0006). Activé =
/// session active, quel que soit son mode (spec §4).
///
/// La commande est configurable (KA-36) : sa durée se choisit dans « Modifier les commandes » (illimitée par
/// défaut). Un interrupteur macOS ne peut pas ouvrir de menu au clic ; on peut en revanche ajouter plusieurs
/// commandes, chacune avec sa durée (ADR 0008).
struct KeepAwakeControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        AppIntentControlConfiguration(
            kind: AppIdentifiers.controlKind,
            provider: KeepAwakeValueProvider()
        ) { value in
            ControlWidgetToggle(
                "Stay Awake",
                isOn: value.isOn,
                action: SetKeepAwakeIntent(duration: value.duration)
            ) { isOn in
                Label {
                    Text(value.duration.localizedName)
                } icon: {
                    Image(systemName: isOn ? "cup.and.saucer.fill" : "cup.and.saucer")
                }
            }
        }
        .displayName("Stay Awake")
        .description("Prevents your Mac and display from sleeping.")
        // Propose de choisir la durée dès l'ajout de la commande, sinon la configuration passe inaperçue.
        .promptsForUserConfiguration()
    }
}

/// Valeur affichée par la commande : état réel et durée configurée.
struct KeepAwakeControlValue {
    let isOn: Bool
    let duration: ControlDurationOption
}

/// Fournit l'état de la commande : actif si l'agent de l'utilisateur détient une assertion « KeepAwake ». Celles des
/// autres comptes ouverts sur le Mac sont ignorées (ADR 0010).
struct KeepAwakeValueProvider: AppIntentControlValueProvider {
    func previewValue(configuration: KeepAwakeControlConfiguration) -> KeepAwakeControlValue {
        KeepAwakeControlValue(isOn: false, duration: configuration.duration)
    }

    func currentValue(configuration: KeepAwakeControlConfiguration) async throws -> KeepAwakeControlValue {
        let isActive = IOKitAssertionInspector().hasAssertion(
            named: AppIdentifiers.assertionName,
            inProcesses: WorkspaceAgentLauncher().agentProcessIdentifiers()
        )
        ControlLog.logger.info("Lecture de l'état : \(String(describing: isActive), privacy: .public)")
        return KeepAwakeControlValue(isOn: isActive ?? false, duration: configuration.duration)
    }
}

/// Configuration de la commande, réglée par l'utilisateur dans « Modifier les commandes ».
struct KeepAwakeControlConfiguration: ControlConfigurationIntent {
    static let title: LocalizedStringResource = "Stay Awake"

    @Parameter(title: "Duration", default: .indefinite)
    var duration: ControlDurationOption
}

/// Durées proposées dans la configuration de la commande (miroir de `ControlDuration`, qui ne peut pas dépendre
/// d'App Intents dans le cœur).
enum ControlDurationOption: String, AppEnum {
    case indefinite
    case fifteenMinutes
    case thirtyMinutes
    case oneHour
    case twoHours
    case fourHours

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Duration"

    static let caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .indefinite: "Indefinitely",
        .fifteenMinutes: "15 minutes",
        .thirtyMinutes: "30 minutes",
        .oneHour: "1 hour",
        .twoHours: "2 hours",
        .fourHours: "4 hours",
    ]

    /// Nom affiché sous la commande.
    var localizedName: LocalizedStringResource {
        Self.caseDisplayRepresentations[self]?.title ?? "Indefinitely"
    }

    /// Durée du cœur correspondante.
    var coreDuration: ControlDuration {
        switch self {
        case .indefinite: .indefinite
        case .fifteenMinutes: .fifteenMinutes
        case .thirtyMinutes: .thirtyMinutes
        case .oneHour: .oneHour
        case .twoHours: .twoHours
        case .fourHours: .fourHours
        }
    }
}

/// Demande d'activation ou de désactivation venant de la commande.
struct SetKeepAwakeIntent: SetValueIntent {
    static let title: LocalizedStringResource = "Stay Awake"

    @Parameter(title: "Enabled")
    var value: Bool

    @Parameter(title: "Duration", default: .indefinite)
    var duration: ControlDurationOption

    init() {}

    init(duration: ControlDurationOption) {
        self.duration = duration
    }

    /// On = session de la durée configurée, off = arrêt par l'utilisateur. La décision est dans le cœur
    /// (`ControlIntentHandler`) ; une erreur de lancement de l'agent laisse la commande à « off ».
    func perform() async throws -> some IntentResult {
        let handler = ControlIntentHandler(sender: DarwinControlRequestSender(), launcher: WorkspaceAgentLauncher())
        let outcome = try await handler.handle(isOn: value, duration: duration.coreDuration)
        ControlLog.logger.info(
            "perform(\(value, privacy: .public), \(duration.rawValue, privacy: .public)) : \(String(describing: outcome), privacy: .public)"
        )
        return .result()
    }
}

/// Journal de l'extension, utile pour suivre la commande avec `log stream`.
enum ControlLog {
    static let logger = Logger(subsystem: AppIdentifiers.controlExtensionBundle, category: "Control")
}
