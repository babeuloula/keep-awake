import KeepAwakeCore

/// Espace de noms des adaptateurs macOS de KeepAwake.
///
/// Les implémentations des ports du cœur (assertions IOKit, alimentation, verrouillage…)
/// arrivent avec les tickets de l'Epic 3.
public enum KeepAwakeSystem {
    /// Nom des assertions posées par l'app, repris du cœur.
    public static let assertionName = AppIdentifiers.assertionName
}
