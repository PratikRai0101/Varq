import CryptoKit
import Foundation

/// Keys for private books opened since the last lock, shared by every reader so one book asks for Touch ID once.
@MainActor
final class PrivateBookKeyCache {
    private var keys: [UUID: SymmetricKey] = [:]

    subscript(bookID: UUID) -> SymmetricKey? {
        get { keys[bookID] }
        set { keys[bookID] = newValue }
    }

    func removeAll() { keys.removeAll() }
}
