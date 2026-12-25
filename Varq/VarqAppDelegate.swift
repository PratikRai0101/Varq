#if os(macOS)
import AppKit
import SwiftUI

final class VarqAppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // The windows draw their own title bars, which leaves no place for a row of tabs.
        NSWindow.allowsAutomaticWindowTabbing = false
        let settings = UserDefaultsAppSettingsStore().load()
        AppAppearance.apply(settings.appearance)
    }
}
#endif
