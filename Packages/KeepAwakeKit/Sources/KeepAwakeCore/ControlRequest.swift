import Foundation

/// Demande transmise par la commande du Centre de contrôle à l'app agent.
///
/// La demande ne transporte aucune donnée : chaque cas a son propre nom de notification Darwin,
/// ce qui évite d'avoir besoin d'un App Group (voir ADR 0002).
public enum ControlRequest: String, CaseIterable, Sendable {
    /// Activer une session illimitée.
    case activate
    /// Arrêter la session en cours.
    case deactivate

    /// Crée la demande qui correspond à la valeur choisie dans la commande.
    public init(isOn: Bool) {
        self = isOn ? .activate : .deactivate
    }

    /// Reconnaît une demande dans une URL `keepawake://activate` ou `keepawake://deactivate`.
    public init?(url: URL) {
        guard url.scheme == AppIdentifiers.urlScheme, let host = url.host(), let request = Self(rawValue: host) else {
            return nil
        }
        self = request
    }

    /// URL qui lance l'app agent avec cette demande (quand elle ne tourne pas encore).
    public var url: URL? {
        URL(string: "\(AppIdentifiers.urlScheme)://\(rawValue)")
    }

    /// Nom de la notification Darwin qui porte la demande.
    public var notificationName: String {
        "\(AppIdentifiers.appBundle).request.\(rawValue)"
    }
}
