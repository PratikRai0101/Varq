import CryptoKit
import Foundation
import LocalAuthentication
import Testing
@testable import Varq

@MainActor
struct PrivateShelfViewModelTests {
    @Test func unlocksWithANewGateEachTimeAndForgetsKeysWhenLocked() async {
        var gateCount = 0
        let shelf = PrivateShelfViewModel(makeGate: {
            gateCount += 1
            return BiometricGateService(authenticationContext: StubAuthenticationContext())
        }, lockDelay: { 300 })
        let bookID = UUID()

        await shelf.unlock()
        #expect(shelf.isUnlocked)
        shelf.keyCache[bookID] = SymmetricKey(size: .bits256)
        shelf.lock()
        #expect(!shelf.isUnlocked)
        #expect(shelf.keyCache[bookID] == nil)
        await shelf.unlock()
        #expect(gateCount == 2)
    }

    @Test func cancellingStaysLockedWithoutAnError() async {
        let shelf = PrivateShelfViewModel(makeGate: {
            BiometricGateService(authenticationContext: StubAuthenticationContext(error: LAError(.userCancel)))
        }, lockDelay: { 300 })
        await shelf.unlock()
        #expect(!shelf.isUnlocked)
        #expect(shelf.errorMessage == nil)
    }

    @Test func failuresExplainThemselves() async {
        let shelf = PrivateShelfViewModel(makeGate: {
            BiometricGateService(authenticationContext: StubAuthenticationContext(error: BiometricGateError.unavailable))
        }, lockDelay: { 300 })
        await shelf.unlock()
        #expect(!shelf.isUnlocked)
        #expect(shelf.errorMessage != nil)
    }

    @Test func locksOnlyAfterLongEnoughInTheBackground() async {
        let shelf = PrivateShelfViewModel(
            makeGate: { BiometricGateService(authenticationContext: StubAuthenticationContext()) },
            lockDelay: { 300 }
        )
        let start = Date(timeIntervalSince1970: 1_000)
        await shelf.unlock()
        shelf.applicationDidResignActive(at: start)
        shelf.applicationDidBecomeActive(at: start.addingTimeInterval(299))
        #expect(shelf.isUnlocked)
        shelf.applicationDidResignActive(at: start)
        shelf.applicationDidBecomeActive(at: start.addingTimeInterval(300))
        #expect(!shelf.isUnlocked)
    }
}

@MainActor
private final class StubAuthenticationContext: BiometricAuthenticationContext {
    private let error: (any Error)?
    init(error: (any Error)? = nil) { self.error = error }
    func canEvaluateBiometrics() throws {}
    func evaluateBiometrics(localizedReason: String) async throws {
        if let error { throw error }
    }
}
