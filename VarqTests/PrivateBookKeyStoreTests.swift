import CryptoKit
import Foundation
import LocalAuthentication
import Testing
@testable import Varq

struct PrivateBookKeyStoreTests {
    @Test func storesRetrievesAndRemovesAPerBookKey() throws {
        let keychain = FakeKeychainItemAccess()
        let store = PrivateBookKeyStore(keychain: keychain)
        let bookID = UUID()
        let key = SymmetricKey(size: .bits256)

        try store.store(key, for: bookID)
        let retrievedKey = try store.key(for: bookID, authenticationPrompt: "Unlock private shelf")
        try store.removeKey(for: bookID)

        #expect(retrievedKey.withUnsafeBytes { Data($0) } == key.withUnsafeBytes { Data($0) })
        #expect(keychain.lastPrompt == "Unlock private shelf")
        #expect(keychain.dataByAccount[bookID.uuidString] == nil)
    }

    @Test func storesAKeyInTheSystemKeychain() throws {
        let store = PrivateBookKeyStore()
        let bookID = UUID()
        defer { try? store.removeKey(for: bookID) }

        try store.store(SymmetricKey(size: .bits256), for: bookID)
    }

    #if os(macOS)
    @Test func onlyACopyWithoutTheEntitlementUsesTheLoginKeychain() {
        #expect(PrivateBookKeychain.available(isEntitled: true) is SystemKeychainItemAccess)
        #expect(PrivateBookKeychain.available(isEntitled: false) is LoginKeychainItemAccess)
    }

    @Test func loginKeychainAsksBeforeEachRead() throws {
        var prompts: [String] = []
        let store = PrivateBookKeyStore(keychain: LoginKeychainItemAccess { prompts.append($0) })
        let bookID = UUID()
        let key = SymmetricKey(size: .bits256)
        defer { try? store.removeKey(for: bookID) }

        try store.store(SymmetricKey(size: .bits256), for: bookID)
        try store.store(key, for: bookID)
        #expect(prompts.isEmpty)

        #expect(try store.key(for: bookID, authenticationPrompt: "open this private book") == key)
        #expect(try store.key(for: bookID, authenticationPrompt: "remove protection") == key)
        #expect(prompts == ["open this private book", "remove protection"])

        try store.removeKey(for: bookID)
        #expect(throws: PrivateBookKeyStoreError.keychainStatus(errSecItemNotFound)) {
            try store.key(for: bookID, authenticationPrompt: "open this private book")
        }
    }

    @Test func loginKeychainKeepsTheKeyWhenTheOwnerIsNotConfirmed() throws {
        let store = PrivateBookKeyStore(keychain: LoginKeychainItemAccess { _ in
            throw PrivateBookKeyStoreError.authenticationCancelled
        })
        let bookID = UUID()
        defer { try? store.removeKey(for: bookID) }

        try store.store(SymmetricKey(size: .bits256), for: bookID)

        #expect(throws: PrivateBookKeyStoreError.authenticationCancelled) {
            try store.key(for: bookID, authenticationPrompt: "open this private book")
        }
    }

    @Test func anEntitledCopyCanReadAndRemoveADownloadsKey() throws {
        let download = PrivateBookKeyStore(keychain: LoginKeychainItemAccess { _ in })
        let entitled = PrivateBookKeyStore(keychain: SystemKeychainItemAccess())
        let bookID = UUID()
        let key = SymmetricKey(size: .bits256)
        defer { try? download.removeKey(for: bookID) }

        try download.store(key, for: bookID)

        #expect(try entitled.key(for: bookID, authenticationPrompt: "open this private book") == key)
        try entitled.removeKey(for: bookID)
        #expect(throws: PrivateBookKeyStoreError.keychainStatus(errSecItemNotFound)) {
            try download.key(for: bookID, authenticationPrompt: "open this private book")
        }
    }

    @Test func cancelingTheOwnerCheckReadsAsCanceled() {
        for code in [LAError.userCancel, .appCancel, .systemCancel] {
            let error = LoginKeychainItemAccess.keyStoreError(for: LAError(code)) as? PrivateBookKeyStoreError
            #expect(error == .authenticationCancelled)
        }
        let failed = LoginKeychainItemAccess.keyStoreError(for: LAError(.authenticationFailed)) as? PrivateBookKeyStoreError
        #expect(failed == .keychainStatus(errSecAuthFailed))
    }
    #endif
}

private final class FakeKeychainItemAccess: KeychainItemAccessing {
    var dataByAccount: [String: Data] = [:]
    var lastPrompt: String?

    func storeKeyData(_ data: Data, account: String) throws { dataByAccount[account] = data }
    func keyData(account: String, authenticationPrompt: String) throws -> Data {
        lastPrompt = authenticationPrompt
        guard let data = dataByAccount[account] else { throw PrivateBookKeyStoreError.keychainStatus(-1) }
        return data
    }
    func removeKeyData(account: String) throws { dataByAccount[account] = nil }
}
