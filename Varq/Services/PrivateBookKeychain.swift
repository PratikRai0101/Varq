import Foundation
import Security

/// Picks the strongest keychain this copy of Varq is allowed to use.
enum PrivateBookKeychain {
    static func available() -> any KeychainItemAccessing {
        #if os(macOS)
        available(isEntitled: hasKeychainEntitlement)
        #else
        SystemKeychainItemAccess()
        #endif
    }

    #if os(macOS)
    static func available(isEntitled: Bool) -> any KeychainItemAccessing {
        isEntitled ? SystemKeychainItemAccess() : LoginKeychainItemAccess()
    }

    /// The download is signed without this entitlement. Every other build has it.
    static let hasKeychainEntitlement: Bool = {
        guard let task = SecTaskCreateFromSelf(nil) else { return true }
        return SecTaskCopyValueForEntitlement(task, "keychain-access-groups" as CFString, nil) != nil
    }()
    #endif
}
