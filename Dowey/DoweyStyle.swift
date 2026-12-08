//
//  DoweyStyle.swift
//  Dowey
//
//  The few pieces the settings window shares: its glass, its rows and its color
//  dots. Switches, sliders, menus and buttons are the system's own, so they look
//  and move like the rest of the Mac without any drawing code here.
//

import SwiftUI

// MARK: - Glass

extension View {
    /// Liquid Glass where the system has it, the frosted material before that.
    /// Only for the layer that floats over the preview: never glass on glass.
    ///
    /// Clear rather than regular: regular turns nearly solid at the panel's
    /// size. The smoke tint keeps white text readable where the preview's
    /// windows pass behind it.
    @ViewBuilder func glass<S: Shape>(in shape: S) -> some View {
        if #available(macOS 26, *) {
            glassEffect(.clear.tint(.black.opacity(0.3)), in: shape)
        } else {
            background(.regularMaterial, in: shape)
                .overlay(shape.stroke(.white.opacity(0.14), lineWidth: 1))
                .shadow(color: .black.opacity(0.3), radius: 14, y: 6)
        }
    }

    /// Off and visibly so, for rows that depend on a switch above them.
    func dimmed(_ isOff: Bool) -> some View {
        disabled(isOff).opacity(isOff ? 0.45 : 1)
    }
}

// MARK: - Rows

/// A titled block of rows on a faint fill.
struct SettingsGroup<Content: View>: View {
    private let title: String
    private let footnote: String?
    private let content: Content

    init(_ title: String, footnote: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.footnote = footnote
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.secondary)
                .padding(.leading, 12)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) { content }
                .padding(.horizontal, 12)
                .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            if let footnote {
                Text(footnote)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 12)
            }
        }
    }
}

struct RowDivider: View {
    var body: some View {
        Rectangle().fill(.white.opacity(0.08)).frame(height: 1)
    }
}

/// Title on the left, control on the right.
struct SettingsRow<Trailing: View>: View {
    static var height: CGFloat { 38 }

    private let title: String
    private let trailing: Trailing

    init(_ title: String, @ViewBuilder trailing: () -> Trailing) {
        self.title = title
        self.trailing = trailing()
    }

    var body: some View {
        HStack(spacing: 8) {
            Text(title).font(.system(size: 13))
            Spacer(minLength: 4)
            trailing
        }
        .frame(minHeight: Self.height)
    }
}

struct SwitchRow: View {
    private let title: String
    @Binding private var isOn: Bool

    init(_ title: String, isOn: Binding<Bool>) {
        self.title = title
        _isOn = isOn
    }

    var body: some View {
        SettingsRow(title) {
            Toggle(title, isOn: $isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
        }
    }
}

/// No end labels: the live preview already shows which way is bigger.
struct SliderRow: View {
    private let title: String
    @Binding private var value: Double
    private let range: ClosedRange<Double>

    init(_ title: String, value: Binding<Double>, in range: ClosedRange<Double>) {
        self.title = title
        _value = value
        self.range = range
    }

    var body: some View {
        SettingsRow(title) {
            Slider(value: $value, in: range) { Text(title) }
                .labelsHidden()
                .controlSize(.small)
                .frame(width: 140)
        }
    }
}

// MARK: - Button

/// A neutral capsule. The stock bordered button takes the tint, which made
/// every minor action look like a link, and nearly vanishes over the glass.
struct QuietButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Label(configuration: configuration)
    }

    private struct Label: View {
        let configuration: ButtonStyleConfiguration
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            configuration.label
                .font(.system(size: 12, weight: .medium))
                .padding(.horizontal, 12)
                .frame(height: 26)
                .background(.white.opacity(configuration.isPressed ? 0.22 : 0.12), in: Capsule())
                .contentShape(Capsule())
                .opacity(isEnabled ? 1 : 0.4)
        }
    }
}

extension ButtonStyle where Self == QuietButtonStyle {
    static var quiet: QuietButtonStyle { QuietButtonStyle() }
}

// MARK: - Color dots

/// Selection is a ring in the dot's own color with a gap, so the chosen color
/// is marked by itself rather than by a grey outline.
struct ColorSwatch: View {
    let fill: AnyShapeStyle
    let ringColor: Color
    let name: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Circle()
                .fill(fill)
                .frame(width: 16, height: 16)
                .padding(4)
                .overlay {
                    if isSelected { Circle().strokeBorder(ringColor, lineWidth: 2) }
                }
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .help(name)
        .accessibilityLabel(name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// A spectrum dot that opens the system color panel. When a custom color is in
/// use the ring around it shows that color.
struct CustomColorSwatch: View {
    let current: NSColor
    let isSelected: Bool
    let onChange: (NSColor) -> Void

    @StateObject private var bridge = ColorPanelBridge()

    var body: some View {
        ColorSwatch(fill: AnyShapeStyle(AngularGradient(colors: [.red, .yellow, .green, .cyan, .blue, .purple, .red],
                                                        center: .center)),
                    ringColor: Color(nsColor: current),
                    name: "Custom Color",
                    isSelected: isSelected) { bridge.open(with: current, onChange: onChange) }
    }
}

/// `NSColorPanel` reports through target/action, which a SwiftUI view cannot
/// be; this object stands in for it while the panel is open.
final class ColorPanelBridge: NSObject, ObservableObject {
    private var onChange: ((NSColor) -> Void)?

    func open(with color: NSColor, onChange: @escaping (NSColor) -> Void) {
        self.onChange = onChange
        let panel = NSColorPanel.shared
        panel.showsAlpha = false
        panel.setTarget(self)
        panel.setAction(#selector(colorChanged(_:)))
        panel.color = color
        panel.orderFront(nil)
    }

    @objc private func colorChanged(_ sender: NSColorPanel) {
        onChange?(sender.color)
    }
}
