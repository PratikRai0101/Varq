import CoreGraphics
import Foundation
#if os(macOS)
import AppKit
#else
import UIKit
#endif

/// Every column is a page of its own to write on, so writing moves with its text when one page becomes two.
extension EpubWebRenderer: InkPageProviding {
    var inkFrames: [CGRect] {
        let layout = pagination.layout
        guard currentLocator != nil, layout.columnWidth > 0, view.bounds.height > 0 else { return [] }
        return (0..<layout.columnsPerPage).map { column in
            CGRect(x: layout.margin + Double(column) * layout.columnStride, y: 0, width: layout.columnWidth, height: view.bounds.height)
        }
    }

    func placesOnScreen() async -> [PagePlace] {
        guard let spineIndex = currentLocator?.spineIndex else { return [] }
        let columns = pagination.layout.columnsPerPage
        let first = pagination.pageIndex * columns
        let result = try? await evaluate(script: """
        (() => {
            const left = document.body.getBoundingClientRect().left, stride = \(pagination.layout.columnStride);
            const wanted = \(first), starts = [], range = document.createRange();
            const column = rect => Math.floor((rect.left - left + 1) / stride);
            const walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
            let offset = 0;
            while (walker.nextNode() && starts.length <= \(columns)) {
                const node = walker.currentNode, length = node.data.length;
                if (node.data.trim()) {
                    range.selectNodeContents(node);
                    const rects = [...range.getClientRects()].filter(rect => rect.width > 0);
                    const last = Math.max(...rects.map(column));
                    const rectAt = index => {
                        range.setStart(node, index);
                        range.setEnd(node, index + 1);
                        const rect = range.getClientRects()[0];
                        return rect && rect.width ? rect : null;
                    };
                    // Spaces that aren't drawn have no place of their own.
                    const drawnAfter = index => {
                        while (index < length && !rectAt(index)) index++;
                        return index;
                    };
                    while (starts.length <= \(columns) && last >= wanted + starts.length) {
                        // Halving finds the letter in a few steps, even in a chapter that is one long paragraph.
                        let low = 0, high = length;
                        while (low < high) {
                            const middle = (low + high) >> 1, drawn = drawnAfter(middle);
                            if (drawn === length || column(rectAt(drawn)) >= wanted + starts.length) high = middle; else low = middle + 1;
                        }
                        low = drawnAfter(low);
                        if (low === length) break;
                        starts.push(offset + low);
                    }
                }
                offset += length;
            }
            while (starts.length <= \(columns)) starts.push(starts.length ? -1 : offset);
            return JSON.stringify(starts);
        })();
        """)
        guard let result, let starts = try? decode([Int].self, from: result), starts.count == columns + 1 else { return [] }
        return (0..<columns).map { column in
            let start = first + column == 0 ? 0 : starts[column]
            // The empty half after a chapter's last page has no text, so it counts as the place after all of it.
            guard start >= 0 else { return PagePlace(spineIndex: spineIndex, start: .max - 1) }
            let isEmptyNext = starts[column + 1] < 0 && column + 1 < columns
            return PagePlace(spineIndex: spineIndex, start: start, end: starts[column + 1] < 0 ? (isEmptyNext ? .max - 1 : .max) : starts[column + 1])
        }
    }
}
