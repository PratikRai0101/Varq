import Foundation

/// Where the app keeps its library and preferences.
///
/// Unit tests run inside the app, so without this a test run would open, migrate and
/// recover the person's own library.
nonisolated enum AppEnvironment {
    static let isRunningTests = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
        || ProcessInfo.processInfo.environment["XCTestSessionIdentifier"] != nil

    /// Debug builds opened with `-VarqSample books`, `empty` or `many` show made-up books,
    /// for trying out and photographing screens.
    static let sampleLibrary: String? = {
        #if DEBUG
        return UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)["VarqSample"] as? String
        #else
        return nil
        #endif
    }()

    /// Nothing is kept, and the person's own library is never opened.
    static let isTemporary = isRunningTests || sampleLibrary != nil

    static let applicationSupportDirectory: URL? = {
        guard isTemporary else {
            return FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
        }
        return FileManager.default.temporaryDirectory
            .appendingPathComponent("VarqTemporary-\(ProcessInfo.processInfo.processIdentifier)", isDirectory: true)
    }()

    // UserDefaults is documented as thread-safe but is not marked Sendable.
    nonisolated(unsafe) static let defaults: UserDefaults = {
        guard isTemporary else { return .standard }
        let suiteName = "dev.pratikrai.Varq.Temporary"
        guard let defaults = UserDefaults(suiteName: suiteName) else { return .standard }
        defaults.removePersistentDomain(forName: suiteName)
        return defaults
    }()
}
