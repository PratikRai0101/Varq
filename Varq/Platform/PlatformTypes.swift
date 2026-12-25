import SwiftUI

#if os(macOS)
import AppKit

typealias PlatformView = NSView
typealias PlatformImage = NSImage
typealias PlatformColor = NSColor
typealias PlatformFont = NSFont
typealias PlatformEdgeInsets = NSEdgeInsets
#else
import UIKit

typealias PlatformView = UIView
typealias PlatformImage = UIImage
typealias PlatformColor = UIColor
typealias PlatformFont = UIFont
typealias PlatformEdgeInsets = UIEdgeInsets
#endif

extension Image {
    init(platformImage: PlatformImage) {
        #if os(macOS)
        self.init(nsImage: platformImage)
        #else
        self.init(uiImage: platformImage)
        #endif
    }
}

extension PlatformImage {
    static func image(from cgImage: CGImage) -> PlatformImage {
        #if os(macOS)
        NSImage(cgImage: cgImage, size: .zero)
        #else
        UIImage(cgImage: cgImage)
        #endif
    }

    static func canRead(_ data: Data) -> Bool { PlatformImage(data: data) != nil }

    var pixels: CGImage? {
        #if os(macOS)
        cgImage(forProposedRect: nil, context: nil, hints: nil)
        #else
        cgImage
        #endif
    }

    var png: Data? {
        #if os(macOS)
        tiffRepresentation.flatMap(NSBitmapImageRep.init(data:))?.representation(using: .png, properties: [:])
        #else
        pngData()
        #endif
    }
}

extension NSValue {
    static func value(of point: CGPoint) -> NSValue {
        #if os(macOS)
        NSValue(point: point)
        #else
        NSValue(cgPoint: point)
        #endif
    }
}

enum VarqDevice {
    #if os(macOS)
    static let isTouch = false
    static let name = "Mac"
    static let menuGesture = "Right-click"
    #else
    static let isTouch = true
    static let name = "iPad"
    static let menuGesture = "Touch and hold"
    #endif

    /// A measurement or a word that differs between a pointer and a finger.
    nonisolated static func pick<Value>(mac: Value, pad: Value) -> Value {
        #if os(macOS)
        mac
        #else
        pad
        #endif
    }
}
