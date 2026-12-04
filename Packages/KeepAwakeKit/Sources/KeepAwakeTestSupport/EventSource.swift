import Synchronization

/// Diffuse des valeurs à tous les abonnés d'un `AsyncStream` : base commune des faux moniteurs.
public final class EventSource<Element: Sendable>: Sendable {
    private let continuations = Mutex<[Int: AsyncStream<Element>.Continuation]>([:])
    private let nextID = Atomic<Int>(0)

    /// Crée une source sans abonné.
    public init() {}

    /// Nombre d'abonnés actifs.
    public var subscriberCount: Int {
        continuations.withLock { $0.count }
    }

    /// Crée un nouveau flux abonné à la source.
    public func stream() -> AsyncStream<Element> {
        let (stream, continuation) = AsyncStream<Element>.makeStream()
        let id = nextID.wrappingAdd(1, ordering: .relaxed).oldValue
        continuations.withLock { $0[id] = continuation }
        continuation.onTermination = { [weak self] _ in
            _ = self?.continuations.withLock { $0.removeValue(forKey: id) }
        }
        return stream
    }

    /// Envoie `value` à tous les abonnés.
    public func send(_ value: Element) {
        continuations.withLock { $0.values }.forEach { $0.yield(value) }
    }
}
