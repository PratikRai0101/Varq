import SwiftUI

/// Help with the text, made on this device.
struct ReaderAssistantPanel: View {
    @Environment(\.varqPalette) private var palette
    @Environment(\.varqTextScale) private var textScale
    let model: ReaderViewModel
    let screen: ReaderScreen

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Assistant").font(VarqTypography.rowStrong.font(textScale))
                    + Text(" · on this \(VarqDevice.name)").font(VarqTypography.row.font(textScale)).foregroundStyle(palette.inkSecondary)
                Spacer()
                Button { screen.toggleAssistant() } label: { Image(systemName: "xmark").font(VarqTypography.microStrong) }
                    .buttonStyle(VarqBarButtonStyle())
                    .accessibilityLabel("Hide assistant")
                    .help("Hide assistant")
            }
            .accessibilityAddTraits(.isHeader)
            .padding(EdgeInsets(top: VarqSpacing.cozy, leading: VarqSpacing.regular, bottom: VarqSpacing.cozy, trailing: VarqSpacing.compact))

            if textScale.isLarge {
                // The buttons alone can fill the panel, so they scroll with the answer.
                ScrollView {
                    VStack(spacing: 0) {
                        kindButtons
                        paddedResult
                    }
                }
            } else {
                kindButtons
                ScrollView { paddedResult }.scrollBounceBehavior(.basedOnSize)
            }

            Text("Made with Apple Intelligence on this \(VarqDevice.name). Nothing left the device.")
                .font(VarqTypography.caption)
                .lineSpacing(VarqTypography.quoteLineSpacing)
                .foregroundStyle(palette.inkSecondary)
                .padding(VarqSpacing.regular)
                .frame(maxWidth: .infinity, alignment: .leading)
                .varqDivider(.top)
        }
        .frame(width: textScale.column(screen.isSidebarShown ? VarqReaderLayout.rightPanelNarrowWidth : VarqReaderLayout.rightPanelWidth))
        .frame(maxHeight: .infinity)
        .background(palette.raised)
        .overlay(alignment: .leading) { palette.rule.frame(width: VarqSpacing.hairline) }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Assistant")
    }

    private var paddedResult: some View {
        result.frame(maxWidth: .infinity, alignment: .leading).padding(VarqSpacing.regular)
    }

    private var kindButtons: some View {
        LazyVGrid(columns: textScale.isLarge ? [GridItem()] : [GridItem(spacing: VarqSpacing.compact), GridItem()], spacing: VarqSpacing.compact) {
            ForEach(kinds, id: \.self) { kind in
                Button(kind.buttonTitle) { Task { await model.requestReadingAid(kind) } }
                    .buttonStyle(AssistantKindStyle(isOn: kind == currentKind))
                    .disabled(model.isGeneratingReadingAid || (kind.needsSelection && model.selection == nil))
            }
        }
        .padding(.horizontal, VarqSpacing.regular)
        .padding(.bottom, VarqSpacing.regular)
        .varqDivider(.bottom)
    }

    private var kinds: [ReadingAidKind] {
        (model.supportsTextHighlights ? [.explain, .simplify, .summarize, .discussionQuestions] : [])
            + (model.supportsVisiblePageExplanation ? [.visiblePageExplanation] : [])
            + (model.supportsChapterRecap ? [.chapterRecap] : [])
    }

    private var currentKind: ReadingAidKind? { model.readingAidInProgress ?? model.generatedReadingAid?.kind }

    @ViewBuilder
    private var result: some View {
        if let reason = model.intelligenceUnavailableReason {
            message(reason.message)
        } else if let kind = model.readingAidInProgress {
            VStack(alignment: .leading, spacing: VarqSpacing.cozy) {
                HStack(spacing: VarqSpacing.compact) {
                    ProgressView().controlSize(.small)
                    Text("Working on it…").font(VarqTypography.control).foregroundStyle(palette.inkSecondary)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(kind.resultTitle), working on it")
            }
        } else if let aid = model.generatedReadingAid {
            aidResult(aid)
        } else if let text = model.assistantMessage {
            message(text)
        } else {
            message(model.supportsTextHighlights
                ? "Select some text to have it explained, simplified or summed up. Or ask about the whole page."
                : "Ask for an explanation of the words on this page.")
        }
    }

    private func aidResult(_ aid: GeneratedReadingAidResult) -> some View {
        VStack(alignment: .leading, spacing: VarqSpacing.medium) {
            if let quote = aid.noteAnchor.selectedText {
                Text(quote)
                    .font(VarqTypography.sourceQuote)
                    .lineSpacing(VarqTypography.quoteLineSpacing)
                    .foregroundStyle(palette.inkSecondary)
                    .lineLimit(6)
                    .padding(.leading, VarqSpacing.cozy)
                    .overlay(alignment: .leading) { HighlightColorTag.saffron.varqColor.frame(width: VarqReaderLayout.noteRule) }
            }
            VStack(alignment: .leading, spacing: VarqSpacing.snug) {
                Text(aid.kind.resultTitle).font(VarqTypography.controlStrong).accessibilityAddTraits(.isHeader)
                Text(aid.plainText).font(VarqTypography.row).lineSpacing(VarqTypography.bodyLineSpacing).textSelection(.enabled)
            }
            HStack(spacing: VarqSpacing.compact) {
                if model.supportsTextHighlights {
                    Button("Save as note", action: model.saveGeneratedReadingAidAsNote).buttonStyle(VarqOutlineButtonStyle())
                }
                Button("Copy") { model.copy(aid.plainText) }.buttonStyle(VarqOutlineButtonStyle())
            }
        }
    }

    private func message(_ text: String) -> some View {
        Text(text).font(VarqTypography.row).lineSpacing(VarqTypography.bodyLineSpacing).foregroundStyle(palette.inkSecondary)
    }
}

private extension ReadingAidKind {
    var needsSelection: Bool {
        switch self {
        case .explain, .simplify, .summarize, .discussionQuestions: true
        case .chapterRecap, .visiblePageExplanation: false
        }
    }

    var buttonTitle: String {
        switch self {
        case .explain: "Explain selection"
        case .simplify: "Simplify"
        case .summarize: "Summarize"
        case .discussionQuestions: "Discussion questions"
        case .visiblePageExplanation: "Explain this page"
        case .chapterRecap: "Recap this chapter"
        }
    }

    var resultTitle: String {
        switch self {
        case .explain: "What it means"
        case .simplify: "In simpler words"
        case .summarize: "Summary"
        case .discussionQuestions: "Questions to discuss"
        case .visiblePageExplanation: "On this page"
        case .chapterRecap: "This chapter so far"
        }
    }
}

/// Unlike the plain style, it keeps the running request at full strength while the others are off.
private struct AssistantKindStyle: ButtonStyle {
    @Environment(\.varqPalette) private var palette
    @Environment(\.isEnabled) private var isEnabled
    let isOn: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(VarqTypography.captionMedium)
            .lineLimit(1)
            .frame(maxWidth: .infinity)
            .scaledFrame(minHeight: VarqReaderLayout.assistantButtonHeight)
            .foregroundStyle(isOn ? palette.land : isEnabled ? palette.ink : palette.inkTertiary)
            .background(configuration.isPressed ? palette.pressed : .clear, in: RoundedRectangle(cornerRadius: VarqRadius.control))
            .background(isOn ? palette.ink : isEnabled ? palette.land : .clear, in: RoundedRectangle(cornerRadius: VarqRadius.control))
            .overlay { if !isOn { RoundedRectangle(cornerRadius: VarqRadius.control).strokeBorder(palette.rule) } }
            .contentShape(Rectangle())
            .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
