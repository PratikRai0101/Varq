#if os(macOS)
import Foundation
import LocalAuthentication
import Security

/// Keeps private-book keys in the login keychain, for the Mac download.
///
/// macOS only lets an app attach Touch ID to a keychain item when a provisioning profile vouches for it,
/// and the download has none. Varq asks for Touch ID or the password itself before it reads a key.
/// See docs/adr/0016-keep-download-keys-in-the-login-keychain.md.
final class LoginKeychainItemAccess: KeychainItemAccessing {
    private let authenticate: (String) throws -> Void

    init(authenticate: @escaping (String) throws -> Void = LoginKeychainItemAccess.confirmOwner) {
        self.authenticate = authenticate
    }

    func storeKeyData(_ data: Data, account: String) throws {
        try removeKeyData(account: account)
        var query = itemQuery(account: account)
        query[kSecAttrLabel] = "Varq private book"
        query[kSecValueData] = data
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else { throw PrivateBookKeyStoreError.keychainStatus(status) }
    }

    func keyData(account: String, authenticationPrompt: String) throws -> Data {
        try authenticate(authenticationPrompt)
        var query = itemQuery(account: account)
        query[kSecReturnData] = true
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status != errSecUserCanceled else { throw PrivateBookKeyStoreError.authenticationCancelled }
        guard status == errSecSuccess, let data = result as? Data else {
            throw PrivateBookKeyStoreError.keychainStatus(status)
        }
        return data
    }

    func removeKeyData(account: String) throws {
        let status = SecItemDelete(itemQuery(account: account) as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw PrivateBookKeyStoreError.keychainStatus(status)
        }
    }

    private func itemQuery(account: String) -> [CFString: Any] {
        [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: SystemKeychainItemAccess.serviceIdentifier,
            kSecAttrAccount: account,
            kSecUseDataProtectionKeychain: false
        ]
    }

    /// Waits for the system's Touch ID or password panel, as reading a protected keychain item does.
    /// The panel belongs to another process, so it stays usable while Varq waits.
    private static func confirmOwner(prompt: String) throws {
        let context = LAContext()
        var unavailable: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &unavailable) else {
            throw unavailable ?? PrivateBookKeyStoreError.keychainStatus(errSecAuthFailed)
        }
        let answer = OwnerAnswer()
        let answered = DispatchSemaphore(value: 0)
        context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: prompt) { success, error in
            answer.result = success ? .success(()) : .failure(error ?? PrivateBookKeyStoreError.keychainStatus(errSecAuthFailed))
            answered.signal()
        }
        answered.wait()
        do {
            try answer.result.get()
        } catch {
            throw keyStoreError(for: error)
        }
    }

    static func keyStoreError(for error: any Error) -> any Error {
        switch (error as? LAError)?.code {
        case .userCancel, .appCancel, .systemCancel: PrivateBookKeyStoreError.authenticationCancelled
        case .authenticationFailed: PrivateBookKeyStoreError.keychainStatus(errSecAuthFailed)
        default: error
        }
    }
}

/// Written once by the reply and read only after its semaphore is signaled.
private nonisolated final class OwnerAnswer: @unchecked Sendable {
    var result: Result<Void, any Error> = .failure(PrivateBookKeyStoreError.keychainStatus(errSecAuthFailed))
}
#endif
