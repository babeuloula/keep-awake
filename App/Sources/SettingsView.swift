import SwiftUI

/// Fenêtre de réglages. Pour l'instant : « À propos » ; les réglages arrivent avec l'Epic 7.
struct SettingsView: View {
    private static let repositoryURL = URL(string: "https://github.com/babeuloula/keep-awake")

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–"
    }

    var body: some View {
        Form {
            Section("About") {
                LabeledContent("Version", value: version)
                if let url = Self.repositoryURL {
                    Link("GitHub repository", destination: url)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 400)
        .fixedSize()
    }
}
