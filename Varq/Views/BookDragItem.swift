import CoreTransferable
import Foundation
import UniformTypeIdentifiers

/// Books being dragged from the shelf to a collection.
struct BookDragItem: Codable, Transferable {
    let bookIDs: [UUID]

    static var transferRepresentation: some TransferRepresentation {
        CodableRepresentation(contentType: .json)
    }
}
