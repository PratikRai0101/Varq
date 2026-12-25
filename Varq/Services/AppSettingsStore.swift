import Foundation

/// Persistent preferences shared by the library, reader, and settings screen.
struct AppSettings: Equatable, Sendable {
    var appearance: AppAppearance
    var showsReadingProgress: Bool
    var showsPrivateBookBadges: Bool
    /// Minutes in the background before private books lock again.
    var privateShelfLockMinutes: Int
    var defaultReadingAppearance: ReadingAppearance

    init(
        appearance: AppAppearance = .system,
        showsReadingProgress: Bool = true,
        showsPrivateBookBadges: Bool = true,
        privateShelfLockMinutes: Int = 5,
        defaultReadingAppearance: ReadingAppearance = ReadingAppearance()
    ) {
        self.appearance = appearance
        self.showsReadingProgress = showsReadingProgress
        self.showsPrivateBookBadges = showsPrivateBookBadges
        self.privateShelfLockMinutes = privateShelfLockMinutes
        self.defaultReadingAppearance = defaultReadingAppearance
    }
}

enum AppAppearance: String, CaseIterable, Sendable {
    case system
    case light
    case indigo = "dark"
    case black
    case monochrome
    case eink

    var displayName: String {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .indigo: "Blue hour"
        case .black: "Black"
        case .monochrome: "Monochrome"
        case .eink: "E-ink"
        }
    }

    /// The look of dark mode under this appearance. The others fall back to Blue hour.
    var darkStyle: VarqDarkTheme {
        switch self {
        case .black: .black
        case .monochrome: .monochrome
        case .system, .light, .indigo, .eink: .indigo
        }
    }
}

@MainActor
protocol AppSettingsStoring {
    func load() -> AppSettings
    func save(_ settings: AppSettings)
    func reset()
}

@MainActor
final class UserDefaultsAppSettingsStore: AppSettingsStoring {
    private let defaults: UserDefaults

    init(defaults: UserDefaults = AppEnvironment.defaults) {
        self.defaults = defaults
    }

    func load() -> AppSettings {
        AppSettings(
            appearance: stringValue(forKey: AppSettingsKey.appearance, default: .system),
            showsReadingProgress: boolValue(forKey: AppSettingsKey.showsReadingProgress, default: true),
            showsPrivateBookBadges: boolValue(forKey: AppSettingsKey.showsPrivateBookBadges, default: true),
            privateShelfLockMinutes: defaults.object(forKey: AppSettingsKey.privateShelfLockMinutes) as? Int ?? 5,
            defaultReadingAppearance: ReadingAppearance(
                pageTone: stringValue(forKey: AppSettingsKey.defaultPageTone, default: .sepia),
                comicReadingDirection: stringValue(forKey: AppSettingsKey.defaultComicReadingDirection, default: .leftToRight),
                comicPageLayout: stringValue(forKey: AppSettingsKey.defaultComicPageLayout, default: .singlePage),
                comicPageFit: stringValue(forKey: AppSettingsKey.defaultComicPageFit, default: .fitHeight),
                comicCoverOnItsOwn: boolValue(forKey: AppSettingsKey.defaultComicCoverOnItsOwn, default: true),
                pdfPageFit: stringValue(forKey: AppSettingsKey.defaultPDFPageFit, default: .fitPage),
                epubPageLayout: stringValue(forKey: AppSettingsKey.defaultEpubPageLayout, default: .twoPageSpread),
                fontFamily: stringValue(forKey: AppSettingsKey.defaultFontFamily, default: .newYork),
                fontSize: doubleValue(forKey: AppSettingsKey.defaultFontSize, default: ReadingAppearance.defaultFontSize),
                lineHeight: doubleValue(forKey: AppSettingsKey.defaultLineHeight, default: ReadingAppearance.defaultLineHeight),
                horizontalMargin: doubleValue(forKey: AppSettingsKey.defaultHorizontalMargin, default: ReadingAppearance.defaultHorizontalMargin)
            )
        )
    }

    func save(_ settings: AppSettings) {
        defaults.set(settings.appearance.rawValue, forKey: AppSettingsKey.appearance)
        defaults.set(settings.showsReadingProgress, forKey: AppSettingsKey.showsReadingProgress)
        defaults.set(settings.showsPrivateBookBadges, forKey: AppSettingsKey.showsPrivateBookBadges)
        defaults.set(settings.privateShelfLockMinutes, forKey: AppSettingsKey.privateShelfLockMinutes)

        let readingAppearance = settings.defaultReadingAppearance
        defaults.set(readingAppearance.pageTone.rawValue, forKey: AppSettingsKey.defaultPageTone)
        defaults.set(readingAppearance.comicReadingDirection.rawValue, forKey: AppSettingsKey.defaultComicReadingDirection)
        defaults.set(readingAppearance.comicPageLayout.rawValue, forKey: AppSettingsKey.defaultComicPageLayout)
        defaults.set(readingAppearance.comicPageFit.rawValue, forKey: AppSettingsKey.defaultComicPageFit)
        defaults.set(readingAppearance.comicCoverOnItsOwn, forKey: AppSettingsKey.defaultComicCoverOnItsOwn)
        defaults.set(readingAppearance.pdfPageFit.rawValue, forKey: AppSettingsKey.defaultPDFPageFit)
        defaults.set(readingAppearance.epubPageLayout.rawValue, forKey: AppSettingsKey.defaultEpubPageLayout)
        defaults.set(readingAppearance.fontFamily.rawValue, forKey: AppSettingsKey.defaultFontFamily)
        defaults.set(readingAppearance.fontSize, forKey: AppSettingsKey.defaultFontSize)
        defaults.set(readingAppearance.lineHeight, forKey: AppSettingsKey.defaultLineHeight)
        defaults.set(readingAppearance.horizontalMargin, forKey: AppSettingsKey.defaultHorizontalMargin)
    }

    func reset() {
        AppSettingsKey.all.forEach(defaults.removeObject(forKey:))
    }

    private func stringValue<Value: RawRepresentable>(
        forKey key: String,
        default defaultValue: Value
    ) -> Value where Value.RawValue == String {
        guard let rawValue = defaults.string(forKey: key),
              let value = Value(rawValue: rawValue) else {
            return defaultValue
        }
        return value
    }

    private func boolValue(forKey key: String, default defaultValue: Bool) -> Bool {
        guard let value = defaults.object(forKey: key) as? Bool else {
            return defaultValue
        }
        return value
    }

    private func doubleValue(forKey key: String, default defaultValue: Double) -> Double {
        guard let value = defaults.object(forKey: key) as? Double else {
            return defaultValue
        }
        return value
    }
}

enum AppSettingsKey {
    static let appearance = "appAppearanceOverride"
    static let showsReadingProgress = "showsReadingProgress"
    static let showsPrivateBookBadges = "showsPrivateBookBadges"
    static let privateShelfLockMinutes = "privateShelfLockMinutes"
    static let defaultPageTone = "defaultReaderPageTone"
    static let defaultComicReadingDirection = "defaultComicReadingDirection"
    static let defaultComicPageLayout = "defaultComicPageLayout"
    static let defaultComicPageFit = "defaultComicPageFit"
    static let defaultComicCoverOnItsOwn = "defaultComicCoverOnItsOwn"
    static let defaultPDFPageFit = "defaultPDFPageFit"
    static let defaultEpubPageLayout = "defaultEpubPageLayout"
    static let defaultFontFamily = "defaultReaderFontFamily"
    static let defaultFontSize = "defaultReaderFontSize"
    static let defaultLineHeight = "defaultReaderLineHeight"
    static let defaultHorizontalMargin = "defaultReaderHorizontalMargin"

    static let all = [
        appearance,
        showsReadingProgress,
        showsPrivateBookBadges,
        privateShelfLockMinutes,
        defaultPageTone,
        defaultComicReadingDirection,
        defaultComicPageLayout,
        defaultComicPageFit,
        defaultComicCoverOnItsOwn,
        defaultPDFPageFit,
        defaultEpubPageLayout,
        defaultFontFamily,
        defaultFontSize,
        defaultLineHeight,
        defaultHorizontalMargin,
    ]
}
