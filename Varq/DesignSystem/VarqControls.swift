import SwiftUI

/// The keyboard focus ring: ink, set off from the control by a gap.
struct VarqFocusRing: ViewModifier {
    @Environment(\.varqPalette) private var palette
    let isFocused: Bool
    let radius: CGFloat

    func body(content: Content) -> some View {
        let lineWidth = palette.isIncreasedContrast ? VarqStroke.strongFocus : VarqStroke.focus
        content.overlay {
            if isFocused {
                RoundedRectangle(cornerRadius: radius + VarqStroke.focusGap)
                    .strokeBorder(palette.ink, lineWidth: lineWidth)
                    .padding(-(VarqStroke.focusGap + lineWidth))
                    .allowsHitTesting(false)
            }
        }
    }
}

extension View {
    func varqFocusRing(_ isFocused: Bool, radius: CGFloat = VarqRadius.control) -> some View {
        modifier(VarqFocusRing(isFocused: isFocused, radius: radius))
    }
}

/// The primary action: the only button that carries the sun.
struct VarqSunButtonStyle: ButtonStyle {
    enum Size {
        case large, small
    }

    var size = Size.large

    func makeBody(configuration: Configuration) -> some View {
        Content(configuration: configuration, size: size)
    }

    private struct Content: View {
        @Environment(\.varqPalette) private var palette
        @Environment(\.isEnabled) private var isEnabled
        @Environment(\.isFocused) private var isFocused
        @State private var isHovered = false
        let configuration: Configuration
        let size: Size

        var body: some View {
            configuration.label
                .font(size == .large ? VarqTypography.leadStrong : VarqTypography.controlStrong)
                .lineLimit(1)
                .foregroundStyle(isEnabled ? palette.onSun : palette.inkTertiary)
                .padding(.horizontal, size == .large ? VarqSpacing.roomy : VarqSpacing.medium)
                .frame(height: size == .large ? VarqControlSize.sunLarge : VarqControlSize.sunSmall)
                .background(isEnabled ? palette.sun : palette.field, in: Capsule())
                .overlay {
                    Capsule().fill(configuration.isPressed ? palette.pressed : isHovered && isEnabled ? palette.hover : .clear)
                    if palette.isIncreasedContrast { Capsule().strokeBorder(palette.ink) }
                }
                .varqFocusRing(isFocused, radius: VarqControlSize.sunLarge / 2)
                .contentShape(Capsule().inset(by: -VarqControlSize.touchOutset))
                .onHover { isHovered = $0 }
        }
    }
}

/// Text that acts: "Contents", "Use password". No box until it's touched.
struct VarqGhostButtonStyle: ButtonStyle {
    var isDanger = false
    var font = VarqTypography.leadMedium

    func makeBody(configuration: Configuration) -> some View {
        Content(configuration: configuration, isDanger: isDanger, font: font)
    }

    private struct Content: View {
        @Environment(\.varqPalette) private var palette
        @Environment(\.isFocused) private var isFocused
        @Environment(\.isEnabled) private var isEnabled
        @State private var isHovered = false
        let configuration: Configuration
        let isDanger: Bool
        let font: Font

        var body: some View {
            configuration.label
                .font(font)
                .foregroundStyle(isEnabled ? (isDanger ? palette.danger : palette.ink) : palette.inkTertiary)
                .padding(.horizontal, VarqSpacing.small)
                .padding(.vertical, VarqSpacing.snug)
                .background(
                    configuration.isPressed ? palette.pressed : isHovered && isEnabled ? palette.hover : .clear,
                    in: RoundedRectangle(cornerRadius: VarqRadius.control)
                )
                .varqFocusRing(isFocused)
                .contentShape(Rectangle().inset(by: -VarqControlSize.touchOutset))
                .onHover { isHovered = $0 }
                // The label lines up with the text around it; only the hover shape hangs outside.
                .padding(.horizontal, -VarqSpacing.small)
        }
    }
}

extension EnvironmentValues {
    /// The reader's tools are taller than the library's on iPad.
    @Entry var varqBarButtonHeight = VarqControlSize.bar
}

/// Toolbar buttons in the library bar and the reader.
struct VarqBarButtonStyle: ButtonStyle {
    var isOn = false
    var isFilled = false

    func makeBody(configuration: Configuration) -> some View {
        Content(configuration: configuration, isOn: isOn, isFilled: isFilled)
    }

    private struct Content: View {
        @Environment(\.varqPalette) private var palette
        @Environment(\.isFocused) private var isFocused
        @Environment(\.isEnabled) private var isEnabled
        @Environment(\.varqBarButtonHeight) private var height
        @State private var isHovered = false
        let configuration: Configuration
        let isOn: Bool
        let isFilled: Bool

        var body: some View {
            configuration.label
                .font(VarqTypography.controlMedium)
                .lineLimit(1)
                .foregroundStyle(isEnabled ? palette.ink : palette.inkTertiary)
                .padding(.horizontal, VarqSpacing.small)
                .frame(minWidth: height, minHeight: height, maxHeight: height)
                .background(
                    configuration.isPressed ? palette.pressed : isOn ? palette.selection : isHovered && isEnabled ? palette.hover : .clear,
                    in: RoundedRectangle(cornerRadius: VarqRadius.control)
                )
                .background(isFilled ? palette.field : .clear, in: RoundedRectangle(cornerRadius: VarqRadius.control))
                .overlay {
                    if palette.isIncreasedContrast, isOn || isFilled {
                        RoundedRectangle(cornerRadius: VarqRadius.control).strokeBorder(palette.ink)
                    }
                }
                .varqFocusRing(isFocused)
                .contentShape(Rectangle().inset(by: -VarqControlSize.touchOutset))
                .onHover { isHovered = $0 }
        }
    }
}

/// A small action beside the content it acts on, outlined rather than filled.
struct VarqOutlineButtonStyle: ButtonStyle {
    var isDanger = false

    func makeBody(configuration: Configuration) -> some View {
        Content(configuration: configuration, isDanger: isDanger)
    }

    private struct Content: View {
        @Environment(\.varqPalette) private var palette
        @Environment(\.isEnabled) private var isEnabled
        @Environment(\.isFocused) private var isFocused
        @State private var isHovered = false
        let configuration: Configuration
        let isDanger: Bool

        var body: some View {
            configuration.label
                .font(VarqTypography.controlMedium)
                .lineLimit(1)
                .foregroundStyle(isEnabled ? (isDanger ? palette.danger : palette.ink) : palette.inkTertiary)
                .padding(.horizontal, VarqSpacing.cozy)
                .frame(height: VarqControlSize.bar)
                .background(
                    configuration.isPressed ? palette.pressed : isHovered && isEnabled ? palette.hover : .clear,
                    in: RoundedRectangle(cornerRadius: VarqRadius.control)
                )
                .background(palette.land, in: RoundedRectangle(cornerRadius: VarqRadius.control))
                .overlay { RoundedRectangle(cornerRadius: VarqRadius.control).strokeBorder(palette.rule) }
                .varqFocusRing(isFocused)
                .contentShape(Rectangle().inset(by: -VarqControlSize.touchOutset))
                .onHover { isHovered = $0 }
        }
    }
}

/// Buttons along the bottom of sheets.
struct VarqSheetButtonStyle: ButtonStyle {
    enum Role {
        case secondary, primary, destructive
    }

    var role = Role.secondary

    func makeBody(configuration: Configuration) -> some View {
        Content(configuration: configuration, role: role)
    }

    private struct Content: View {
        @Environment(\.varqPalette) private var palette
        @Environment(\.isEnabled) private var isEnabled
        @Environment(\.isFocused) private var isFocused
        let configuration: Configuration
        let role: Role

        var body: some View {
            configuration.label
                .font(VarqTypography.controlMedium)
                .lineLimit(1)
                .foregroundStyle(ink)
                .padding(.horizontal, VarqSpacing.medium)
                .frame(height: VarqSheetLayout.buttonHeight)
                .background(fill, in: RoundedRectangle(cornerRadius: VarqRadius.small))
                .overlay {
                    if configuration.isPressed { RoundedRectangle(cornerRadius: VarqRadius.small).fill(palette.pressed) }
                    if palette.isIncreasedContrast { RoundedRectangle(cornerRadius: VarqRadius.small).strokeBorder(palette.ink) }
                }
                .varqFocusRing(isFocused, radius: VarqRadius.small)
                .contentShape(Rectangle())
        }

        private var ink: Color {
            guard isEnabled else { return palette.inkTertiary }
            return switch role {
            case .secondary: palette.ink
            case .primary: palette.onSun
            case .destructive: .varqOnDestructive
            }
        }

        private var fill: Color {
            guard isEnabled else { return palette.field }
            return switch role {
            case .secondary: palette.selection
            case .primary: palette.sun
            case .destructive: .varqDestructive
            }
        }
    }
}

/// One of a few choices listed under each other.
struct VarqRadioButton: View {
    @Environment(\.varqPalette) private var palette
    let title: String
    let isOn: Bool
    let select: () -> Void

    var body: some View {
        Button(action: select) {
            HStack(spacing: VarqSpacing.compact) {
                Circle()
                    .strokeBorder(isOn || palette.isIncreasedContrast ? palette.ink : palette.inkTertiary)
                    .frame(width: VarqControlSize.radio, height: VarqControlSize.radio)
                    .overlay {
                        if isOn { Circle().fill(palette.ink).frame(width: VarqControlSize.radioDot, height: VarqControlSize.radioDot) }
                    }
                Text(title).font(VarqTypography.control).lineLimit(1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// A single-line text field on a sheet.
struct VarqFieldStyle: ViewModifier {
    @Environment(\.varqPalette) private var palette
    @FocusState private var isFocused: Bool

    func body(content: Content) -> some View {
        content
            .textFieldStyle(.plain)
            .font(VarqTypography.control)
            .focused($isFocused)
            .padding(.horizontal, VarqSpacing.compact)
            .frame(height: VarqSheetLayout.fieldHeight)
            .background(palette.field, in: RoundedRectangle(cornerRadius: VarqRadius.small))
            .overlay {
                RoundedRectangle(cornerRadius: VarqRadius.small)
                    .strokeBorder(isFocused || palette.isIncreasedContrast ? palette.ink : palette.rule)
            }
    }
}

extension View {
    func varqField() -> some View { modifier(VarqFieldStyle()) }

    /// Sheets sit on the raised colour with a title, content and a row of buttons.
    func varqSheet(width: CGFloat = VarqSheetLayout.width) -> some View {
        modifier(VarqSheetModifier(width: width))
    }

    /// A hairline that stays the same strength on every ground.
    func varqDivider(_ edge: VerticalEdge) -> some View {
        modifier(VarqDividerModifier(edge: edge))
    }
}

private struct VarqDividerModifier: ViewModifier {
    @Environment(\.varqPalette) private var palette
    let edge: VerticalEdge

    func body(content: Content) -> some View {
        content.overlay(alignment: edge == .top ? .top : .bottom) {
            palette.rule.frame(height: VarqSpacing.hairline)
        }
    }
}

private struct VarqSheetModifier: ViewModifier {
    @Environment(\.varqPalette) private var palette
    let width: CGFloat

    func body(content: Content) -> some View {
        content
            .padding(VarqSpacing.roomy)
            .frame(width: width)
            .background(palette.raised)
            .presentationBackground(palette.raised)
            #if os(iOS)
            .presentationSizing(.fitted)
            #endif
    }
}

/// Two to four choices in one track, with the chosen one raised.
struct VarqSegmentedPicker<Value: Hashable>: View {
    @Environment(\.varqPalette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let title: String
    @Binding var selection: Value
    let options: [(value: Value, label: String)]
    var track: Color?
    var selected: Color?
    /// Sets each label in a font of its own, for choosing a typeface.
    var font: ((Value) -> Font)?
    /// Room beside each label when the picker is only as wide as its labels.
    var labelPadding: CGFloat = 0

    var body: some View {
        HStack(spacing: VarqSpacing.micro) {
            ForEach(options, id: \.value) { option in
                Button {
                    withAnimation(reduceMotion ? nil : VarqMotion.direct) { selection = option.value }
                } label: {
                    Text(option.label)
                        .font(font?(option.value) ?? (option.value == selection ? VarqTypography.captionStrong : VarqTypography.captionMedium))
                        .lineLimit(1)
                        .padding(.horizontal, labelPadding)
                        .frame(maxWidth: .infinity, minHeight: VarqControlSize.segment)
                        .background {
                            if option.value == selection {
                                RoundedRectangle(cornerRadius: VarqRadius.small)
                                    .fill(selected ?? palette.raised)
                                    .shadow(color: .varqCardShadow.opacity(VarqOpacity.segmentShadow), radius: VarqSpacing.hairline, y: VarqSpacing.hairline)
                                if palette.isIncreasedContrast {
                                    RoundedRectangle(cornerRadius: VarqRadius.small).strokeBorder(palette.ink)
                                }
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(option.value == selection ? .isSelected : [])
            }
        }
        .padding(VarqSpacing.micro)
        .background(track ?? palette.field, in: RoundedRectangle(cornerRadius: VarqRadius.control))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(title)
    }
}
