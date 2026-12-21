import Foundation
import LocalAuthentication
import Observation

/// Whether private books may be seen. Shared by every window, so locking one locks them all.
@MainActor
@Observable
final class PrivateShelfViewModel {
    static let authenticationReason = "show your private books"

    static let methodName = BiometricGateService.hasTouchID ? "Touch ID" : "your password"
    static let unlockTitle = "Show with \(methodName)"

    let keyCache: PrivateBookKeyCache
    private let makeGate: @MainActor () -> BiometricGateService
    private let lockDelay: @MainActor () -> TimeInterval
    private var lockTask: Task<Void, Never>?
    private var leftAt: Date?

    private(set) var isUnlocked = false
    private(set) var isAuthenticating = false
    private(set) var errorMessage: String?

    init(
        keyCache: PrivateBookKeyCache? = nil,
        makeGate: @escaping @MainActor () -> BiometricGateService = { BiometricGateService() },
        lockDelay: @escaping @MainActor () -> TimeInterval = {
            TimeInterval(UserDefaultsAppSettingsStore().load().privateShelfLockMinutes * 60)
        }
    ) {
        self.keyCache = keyCache ?? PrivateBookKeyCache()
        self.makeGate = makeGate
        self.lockDelay = lockDelay
    }

    func unlock() async {
        guard !isUnlocked, !isAuthenticating else { return }
        isAuthenticating = true
        errorMessage = nil
        defer { isAuthenticating = false }
        do {
            // A context that has already succeeded would answer again without asking, so each unlock gets a new one.
            try await makeGate().authenticate(localizedReason: Self.authenticationReason)
            isUnlocked = true
        } catch let error as LAError where [.userCancel, .appCancel, .systemCancel].contains(error.code) {
            // Cancelling is a choice. The shelf simply stays locked.
        } catch {
            errorMessage = "Varq couldn't unlock your private books. \(error.localizedDescription)"
        }
    }

    func clearError() { errorMessage = nil }

    func lock() {
        lockTask?.cancel()
        lockTask = nil
        isUnlocked = false
        keyCache.removeAll()
    }

    func applicationDidResignActive(at date: Date = .now) {
        // The Touch ID prompt itself takes focus from the app.
        guard isUnlocked, !isAuthenticating else { return }
        leftAt = date
        let delay = lockDelay()
        lockTask?.cancel()
        lockTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(delay))
            guard !Task.isCancelled else { return }
            self?.lock()
        }
    }

    func applicationDidBecomeActive(at date: Date = .now) {
        lockTask?.cancel()
        lockTask = nil
        // Sleeping timers don't count while the Mac is asleep, so check the clock as well.
        if isUnlocked, let leftAt, date.timeIntervalSince(leftAt) >= lockDelay() { lock() }
        leftAt = nil
    }
}
