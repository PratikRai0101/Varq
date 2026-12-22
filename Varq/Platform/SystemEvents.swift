import SwiftUI

#if os(macOS)
import AppKit
#else
import UIKit
#endif

/// Moments the library reacts to, under one name on both platforms.
enum SystemEvent {
    #if os(macOS)
    static let leftApp = NSApplication.didResignActiveNotification
    static let returnedToApp = NSApplication.didBecomeActiveNotification
    static let windowCameForward = NSWindow.didBecomeKeyNotification
    #else
    // An iPad app also resigns when Control Center or the Face ID prompt covers it, which isn't leaving.
    static let leftApp = UIApplication.didEnterBackgroundNotification
    static let returnedToApp = UIApplication.willEnterForegroundNotification
    static let windowCameForward = UIApplication.didBecomeActiveNotification
    #endif
}

extension View {
    func onEscapeKey(perform action: @escaping () -> Void) -> some View {
        #if os(macOS)
        onExitCommand(perform: action)
        #else
        onKeyPress(.escape) {
            action()
            return .handled
        }
        #endif
    }

    func onDeleteKey(perform action: @escaping () -> Void) -> some View {
        #if os(macOS)
        onDeleteCommand(perform: action)
        #else
        onKeyPress(.delete) {
            action()
            return .handled
        }
        #endif
    }

    func onArrowKeys(perform action: @escaping (ShelfGrid.Move) -> Void) -> some View {
        #if os(macOS)
        onMoveCommand { direction in
            switch direction {
            case .left: action(.left)
            case .right: action(.right)
            case .up: action(.up)
            case .down: action(.down)
            @unknown default: break
            }
        }
        #else
        onKeyPress(keys: [.leftArrow, .rightArrow, .upArrow, .downArrow]) { press in
            switch press.key {
            case .leftArrow: action(.left)
            case .rightArrow: action(.right)
            case .upArrow: action(.up)
            default: action(.down)
            }
            return .handled
        }
        #endif
    }
}
