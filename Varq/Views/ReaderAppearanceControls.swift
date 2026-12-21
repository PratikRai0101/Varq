import SwiftUI

struct ReaderAppearanceControls: View {
    let appearance: ReadingAppearance
    let setPageTone: (ReaderPageTone) -> Void
    let setFontFamily: (ReadingFontFamily) -> Void
    let setFontSize: (Double) -> Void
    let setLineSpacing: (ReadingLineSpacing) -> Void
    let setHorizontalMargin: (Double) -> Void

    var body: some View {
        Menu("Appearance", systemImage: "textformat") {
            Picker("Page tone", selection: pageTone) {
                ForEach(ReaderPageTone.displayOrder, id: \.self) { pageTone in
                    Text(pageTone.displayName).tag(pageTone)
                }
            }

            Picker("Font", selection: fontFamily) {
                ForEach(ReadingFontFamily.allCases, id: \.self) { fontFamily in
                    Text(fontFamily.displayName).tag(fontFamily)
                }
            }

            Stepper("Font size: \(Int(appearance.fontSize)) pt", value: fontSize, in: fontSizeRange, step: ReadingAppearance.fontSizeStep)

            Picker("Line spacing", selection: lineSpacing) {
                ForEach(ReadingLineSpacing.allCases, id: \.self) { spacing in
                    Text(spacing.displayName).tag(spacing)
                }
            }

            Stepper("Margins: \(Int(appearance.horizontalMargin)) pt", value: horizontalMargin, in: horizontalMarginRange, step: ReadingAppearance.horizontalMarginStep)
        }
    }

    private var pageTone: Binding<ReaderPageTone> {
        Binding(get: { appearance.pageTone }, set: setPageTone)
    }

    private var fontFamily: Binding<ReadingFontFamily> {
        Binding(get: { appearance.fontFamily }, set: setFontFamily)
    }

    private var fontSize: Binding<Double> {
        Binding(get: { appearance.fontSize }, set: setFontSize)
    }

    private var lineSpacing: Binding<ReadingLineSpacing> {
        Binding(get: { appearance.lineSpacing }, set: setLineSpacing)
    }

    private var horizontalMargin: Binding<Double> {
        Binding(get: { appearance.horizontalMargin }, set: setHorizontalMargin)
    }

    private var fontSizeRange: ClosedRange<Double> {
        ReadingAppearance.minimumFontSize...ReadingAppearance.maximumFontSize
    }

    private var horizontalMarginRange: ClosedRange<Double> {
        ReadingAppearance.minimumHorizontalMargin...ReadingAppearance.maximumHorizontalMargin
    }
}
