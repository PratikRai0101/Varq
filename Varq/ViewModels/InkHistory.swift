import Foundation
import Observation

/// Undo and redo for one canvas, in a form the bar can watch.
@MainActor
@Observable
final class InkHistory {
    @ObservationIgnored weak var manager: UndoManager? {
        didSet { update() }
    }
    private(set) var canUndo = false
    private(set) var canRedo = false

    func undo() {
        manager?.undo()
        update()
    }

    func redo() {
        manager?.redo()
        update()
    }

    func clear() {
        manager?.removeAllActions()
        update()
    }

    func update() {
        canUndo = manager?.canUndo ?? false
        canRedo = manager?.canRedo ?? false
    }
}
