import SwiftUI

/// Page number, zoom and page size in a PDF's bar.
struct ReaderPDFTools: View {
    private static let customSize = "Custom size"
    let model: ReaderViewModel

    var body: some View {
        PDFPageField(model: model)
        ReaderToolSeparator()
        PDFZoomControl(model: model)
        Menu {
            Picker("Page size", selection: Binding(
                get: { model.isZoomedByHand ? nil : model.readingAppearance.pdfPageFit },
                set: { fit in if let fit { Task { await model.setPDFPageFit(fit) } } }
            )) {
                ForEach(PDFPageFit.allCases, id: \.self) { Text($0.displayName).tag(Optional($0)) }
            }
            .pickerStyle(.inline)
        } label: {
            // As wide as the longest label, so the zoom buttons stay under the pointer.
            label(Self.customSize).hidden().overlay(alignment: .leading) {
                label(model.isZoomedByHand ? Self.customSize : model.readingAppearance.pdfPageFit.displayName)
            }
        }
        .menuStyle(.button)
        .menuIndicator(.hidden)
        .buttonStyle(VarqBarButtonStyle())
        .help("Page size")
        ReaderToolSeparator()
    }

    private func label(_ title: String) -> some View {
        HStack(spacing: VarqSpacing.snug) {
            Text(title)
            Image(systemName: "chevron.down").font(VarqTypography.microStrong)
        }
    }
}

private struct PDFPageField: View {
    @Environment(\.varqPalette) private var palette
    @FocusState private var isFocused: Bool
    @State private var text = ""
    let model: ReaderViewModel

    var body: some View {
        HStack(spacing: VarqSpacing.compact) {
            TextField("Page", text: $text, prompt: Text(shownPage))
                .textFieldStyle(.plain)
                .font(VarqTypography.controlMedium)
                .monospacedDigit()
                .multilineTextAlignment(.center)
                .focused($isFocused)
                .scaledFrame(width: VarqReaderLayout.pageFieldWidth, height: VarqControlSize.segment)
                .background(palette.raised, in: RoundedRectangle(cornerRadius: VarqRadius.small))
                .overlay {
                    RoundedRectangle(cornerRadius: VarqRadius.small)
                        .strokeBorder(isFocused ? palette.ink : palette.rule, lineWidth: isFocused ? VarqStroke.focus : VarqSpacing.hairline)
                }
                .onSubmit {
                    let number = Int(text.trimmingCharacters(in: .whitespaces))
                    isFocused = false
                    guard let number else { return showPage() }
                    Task {
                        await model.goToPage(number)
                        showPage()
                    }
                }
                .onEscapeKey {
                    showPage()
                    isFocused = false
                }
                .accessibilityLabel("Page number")
                .help("Go to page (⌥⌘G)")
            Text("of \(model.pagePosition?.pageCount ?? 0)")
                .font(VarqTypography.control)
                .monospacedDigit()
                .foregroundStyle(palette.inkSecondary)
        }
        .onChange(of: model.pagePosition, initial: true) { if !isFocused { showPage() } }
        .onChange(of: model.pageFieldRequests) { isFocused = true }
        // Typing replaces the number; it stays visible as the prompt until then.
        .onChange(of: isFocused) { isFocused ? text = "" : showPage() }
    }

    private var shownPage: String { model.pagePosition.map { "\($0.firstPage)" } ?? "" }

    private func showPage() { text = shownPage }
}

private struct PDFZoomControl: View {
    @Environment(\.varqPalette) private var palette
    let model: ReaderViewModel

    var body: some View {
        HStack(spacing: 0) {
            step("Zoom out", "minus", up: false, isEnabled: model.zoom > PageZoom.range.lowerBound)
            Button("\(Int((model.zoom * 100).rounded()))%") { model.setZoom(1) }
                .font(VarqTypography.controlMedium)
                .monospacedDigit()
                .scaledFrame(width: VarqReaderLayout.zoomValueWidth)
                .help("Actual size")
                .accessibilityLabel("Zoom \(Int((model.zoom * 100).rounded())) percent")
                .accessibilityHint("Shows the page at its actual size")
            step("Zoom in", "plus", up: true, isEnabled: model.zoom < PageZoom.range.upperBound)
        }
        .buttonStyle(.plain)
        .scaledFrame(height: VarqControlSize.segment)
        .overlay { RoundedRectangle(cornerRadius: VarqRadius.small).strokeBorder(palette.rule) }
    }

    private func step(_ title: String, _ symbol: String, up: Bool, isEnabled: Bool) -> some View {
        Button { model.stepZoom(up: up) } label: {
            Image(systemName: symbol)
                .font(VarqTypography.microStrong)
                .scaledFrame(width: VarqControlSize.segment, height: VarqControlSize.segment)
                .contentShape(Rectangle())
        }
        .disabled(!isEnabled)
        .accessibilityLabel(title)
        .help(title)
    }
}
