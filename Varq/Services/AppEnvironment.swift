import Foundation

/// Where the app keeps its library and preferences.
///
/// Unit tests run inside the app, so without this a test run would open, migrate and
/// recover the person's own library.
nonisolated enum AppEnvironment {
    static let isRunningTests = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
        || ProcessInfo.processInfo.environment["XCTestSessionIdentifier"] != nil

    static let applicationSupportDirectory: URL? = {
        guard isRunningTests else {
            return FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
        }
        return FileManager.default.temporaryDirectory
            .appendingPathComponent("VarqTestHost-\(ProcessInfo.processInfo.processIdentifier)", isDirectory: true)
    }()

    // UserDefaults is documented as thread-safe but is not marked Sendable.
    nonisolated(unsafe) static let defaults: UserDefaults = {
        guard isRunningTests else { return .standard }
        let suiteName = "dev.pratikrai.Varq.TestHost"
        guard let defaults = UserDefaults(suiteName: suiteName) else { return .standard }
        defaults.removePersistentDomain(forName: suiteName)
        return defaults
    }()
}
