import Synchronization

/// Diffuse des valeurs à tous les abonnés d'un `AsyncStream`, depuis un rappel système.
final class StreamBroadcaster<Element: Sendable>: Sendable {
    private let continuations = Mutex<[Int: AsyncStream<Element>.Continuation]>([:])
    private let nextID = Atomic<Int>(0)

    /// Crée un nouveau flux abonné ; l'abonnement prend fin quand le flux est abandonné.
    func stream() -> AsyncStream<Element> {
        let (stream, continuation) = AsyncStream<Element>.makeStream()
        let id = nextID.wrappingAdd(1, ordering: .relaxed).oldValue
        continuations.withLock { $0[id] = continuation }
        continuation.onTermination = { [weak self] _ in
            _ = self?.continuations.withLock { $0.removeValue(forKey: id) }
        }
        return stream
    }

    /// Envoie `value` à tous les abonnés.
    func send(_ value: Element) {
        continuations.withLock { $0.values }.forEach { $0.yield(value) }
    }
}
