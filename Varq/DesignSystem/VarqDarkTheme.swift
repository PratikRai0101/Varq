import SwiftUI

enum VarqDarkTheme: Sendable {
    case indigo
    case black
    case monochrome
}

private struct VarqDarkThemeKey: EnvironmentKey {
    static let defaultValue: VarqDarkTheme = .indigo
}

extension EnvironmentValues {
    var varqDarkTheme: VarqDarkTheme {
        get { self[VarqDarkThemeKey.self] }
        set { self[VarqDarkThemeKey.self] = newValue }
    }
}
