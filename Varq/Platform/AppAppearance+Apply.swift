#if os(macOS)
import AppKit
#else
import SwiftUI
import UIKit
#endif

@MainActor
extension AppAppearance {
    static func apply(_ appearance: AppAppearance) {
        #if os(macOS)
        NSApp.appearance = switch appearance {
        case .light, .eink: NSAppearance(named: .aqua)
        case .indigo, .black, .monochrome: NSAppearance(named: .darkAqua)
        case .system: nil
        }
        #else
        let style: UIUserInterfaceStyle = switch appearance {
        case .light, .eink: .light
        case .indigo, .black, .monochrome: .dark
        case .system: .unspecified
        }
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            scene.windows.forEach { $0.overrideUserInterfaceStyle = style }
        }
        #endif
    }
}

#if os(iOS)
extension View {
    /// Each new window starts with the system's appearance, so the chosen one is put on as it opens.
    func followsChosenAppearance() -> some View {
        onReceive(NotificationCenter.default.publisher(for: UIWindow.didBecomeKeyNotification)) { _ in
            AppAppearance.apply(UserDefaultsAppSettingsStore().load().appearance)
        }
    }
}
#endif
