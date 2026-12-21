import Foundation
import Testing
@testable import Varq

struct AppEnvironmentTests {
    @Test func testRunsNeverUseTheRealLibraryOrPreferences() throws {
        #expect(AppEnvironment.isRunningTests)
        let directory = try #require(AppEnvironment.applicationSupportDirectory)
        #expect(directory.path.hasPrefix(FileManager.default.temporaryDirectory.path))
        #expect(AppEnvironment.defaults !== UserDefaults.standard)
    }
}
