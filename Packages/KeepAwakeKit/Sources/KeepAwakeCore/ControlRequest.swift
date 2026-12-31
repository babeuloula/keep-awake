import Foundation

/// Durée choisie dans la configuration d'une commande du Centre de contrôle (KA-36).
public enum ControlDuration: String, CaseIterable, Sendable {
    /// Session illimitée (valeur par défaut).
    case indefinite
    /// 15 minutes.
    case fifteenMinutes = "15m"
    /// 30 minutes.
    case thirtyMinutes = "30m"
    /// 1 heure.
    case oneHour = "1h"
    /// 2 heures.
    case twoHours = "2h"
    /// 4 heures.
    case fourHours = "4h"

    /// Mode de session correspondant.
    public var mode: SessionMode {
        preset?.mode ?? .indefinite
    }

    /// Minuteur correspondant, `nil` pour une session illimitée.
    public var preset: TimerPreset? {
        switch self {
        case .indefinite: nil
        case .fifteenMinutes: .fifteenMinutes
        case .thirtyMinutes: .thirtyMinutes
        case .oneHour: .oneHour
        case .twoHours: .twoHours
        case .fourHours: .fourHours
        }
    }
}

/// Demande transmise par la commande du Centre de contrôle à l'app agent.
///
/// Les notifications Darwin ne transportent aucune donnée : chaque demande (et chaque durée) a son propre nom de
/// notification, ce qui évite d'avoir besoin d'un App Group (ADR 0002, 0006).
public enum ControlRequest: Hashable, Sendable, CaseIterable {
    /// Démarrer une session de la durée donnée.
    case activate(ControlDuration)
    /// Arrêter la session en cours.
    case deactivate

    /// Toutes les demandes possibles (l'agent s'abonne à chacune).
    public static var allCases: [ControlRequest] {
        ControlDuration.allCases.map(ControlRequest.activate) + [.deactivate]
    }

    /// Crée la demande qui correspond à la valeur choisie dans la commande.
    public init(isOn: Bool, duration: ControlDuration = .indefinite) {
        self = isOn ? .activate(duration) : .deactivate
    }

    /// Reconnaît une demande dans une URL `keepawake://activate[?duration=1h]` ou `keepawake://deactivate`.
    public init?(url: URL) {
        guard url.scheme == AppIdentifiers.urlScheme else { return nil }
        switch url.host() {
        case "deactivate":
            self = .deactivate
        case "activate":
            let value = URLComponents(url: url, resolvingAgainstBaseURL: false)?
                .queryItems?.first { $0.name == "duration" }?.value
            guard let duration = value.map(ControlDuration.init(rawValue:)) ?? .indefinite else { return nil }
            self = .activate(duration)
        default:
            return nil
        }
    }

    /// Identifiant de la demande : `activate`, `activate.1h`, `deactivate`.
    public var identifier: String {
        switch self {
        case .activate(.indefinite): "activate"
        case .activate(let duration): "activate.\(duration.rawValue)"
        case .deactivate: "deactivate"
        }
    }

    /// URL qui lance l'app agent avec cette demande (quand elle ne tourne pas encore).
    public var url: URL? {
        var components = URLComponents()
        components.scheme = AppIdentifiers.urlScheme
        switch self {
        case .activate(let duration):
            components.host = "activate"
            if duration != .indefinite {
                components.queryItems = [URLQueryItem(name: "duration", value: duration.rawValue)]
            }
        case .deactivate:
            components.host = "deactivate"
        }
        return components.url
    }

    /// Nom de la notification Darwin qui porte la demande de l'utilisateur `userID`.
    ///
    /// Les notifications Darwin sont communes à tous les utilisateurs du Mac : sans l'identifiant, la commande d'un
    /// compte piloterait aussi l'agent d'un autre compte ouvert (ADR 0010).
    public func notificationName(userID: UInt32) -> String {
        "\(AppIdentifiers.appBundle).request.\(userID).\(identifier)"
    }
}
