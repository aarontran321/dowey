//
//  SettingsView.swift
//  Dowey
//
//  The Look tab is everything you see while 🌐 is held, in two even columns:
//  the live preview on the left and the knobs on the right. Setup that is not
//  about the look (login, updates, permissions) lives on the General tab.
//
//  There is no Save button and no Apply button. Every control is bound straight
//  to the store, the store persists on write, and the preview is the real guide —
//  so the change you see is the change the gesture will use.
//

import SwiftUI

struct SettingsView: View {

    enum Metrics {
        /// Half of this is the narrowest a column gets: enough for the widest
        /// row, the color swatches, beside its label.
        static let minWindowWidth: CGFloat = 880
    }

    @ObservedObject var settings: Settings
    @ObservedObject var navigation: SettingsNavigation
    @State private var permissions = PermissionStatus.current()

    var body: some View {
        Group {
            switch navigation.tab {
            case .look:      look
            case .shortcuts: ShortcutsView(settings: settings)
            case .general:   GeneralView(settings: settings, permissions: permissions)
            }
        }
        .tint(Color(nsColor: settings.tintColor))
        .environment(\.doweyTint, Color(nsColor: settings.tintColor))
        // Event-driven, never polled: returning from System Settings reactivates
        // Dowey, which is exactly when the answer can have changed.
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            permissions = .current()
        }
    }

    /// Two even columns: what it looks like on the left, the knobs on the
    /// right. Each column paints its own material, so the two backgrounds
    /// always meet exactly at the divider, at any window width.
    private var look: some View {
        HStack(spacing: 0) {
            stage
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background { VisualEffect(material: .contentBackground).ignoresSafeArea() }
            Divider().ignoresSafeArea()
            form
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background { ControlsCanvas().ignoresSafeArea() }
        }
    }

    // MARK: - Left: the preview

    private var stage: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SectionHeader("Preview")
                GesturePreview(style: settings.style)
                    .aspectRatio(1.6, contentMode: .fit)
                    .frame(minHeight: GesturePreviewView.preferredHeight)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(DoweyPalette.hairline, lineWidth: 1)
                    }
                    .shadow(color: DoweyPalette.panelShadow, radius: 10, y: 4)
                PanelFootnote("Move the pointer over the preview to try it. This is exactly what holding 🌐 draws.")

                Panel {
                    Toggle("Show the map at the pointer", isOn: $settings.showGuide)
                        .toggleStyle(.dowey)
                }
                .padding(.top, 20)
                PanelFootnote("Off, only the destination is outlined.")
            }
            .padding(24)
        }
    }

    // MARK: - Right: the knobs

    private var form: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SectionHeader("Screen map")
                Panel {
                    ControlRow(title: "Color") { swatches }
                    PanelDivider()
                    SliderRow(title: "Size", value: $settings.guideSize, range: Settings.Range.guideSize)
                    PanelDivider()
                    SliderRow(title: "Corners", value: $settings.guideCorners, range: Settings.Range.guideCorners)
                }
                .disabled(!settings.showGuide)

                SectionHeader("Destination").padding(.top, 28)
                Panel {
                    Toggle("Highlight the destination", isOn: $settings.showPreview)
                        .toggleStyle(.dowey)
                    PanelDivider()
                    Group {
                        Toggle("Use the map color", isOn: $settings.previewUsesTint)
                            .toggleStyle(.dowey)
                        PanelDivider()
                        MoreOptions {
                            PanelDivider()
                            SliderRow(title: "Opacity", value: $settings.previewOpacity,
                                      range: Settings.Range.previewOpacity)
                            PanelDivider()
                            SliderRow(title: "Corners", value: $settings.previewCornerRadius,
                                      range: Settings.Range.previewCornerRadius)
                        }
                    }
                    .disabled(!settings.showPreview)
                }

                SectionHeader("Gesture").padding(.top, 28)
                Panel {
                    Toggle("Eight zones", isOn: $settings.eightZones)
                        .toggleStyle(.dowey)
                    PanelDivider()
                    SliderRow(title: "Trigger distance", value: $settings.triggerDistance,
                              range: Settings.Range.triggerDistance)
                }

                HStack {
                    Button("Restore Defaults") { settings.resetToDefaults() }
                        .buttonStyle(DoweyButtonStyle())
                        .disabled(settings.isDefault)
                    Spacer()
                }
                .padding(.top, 24)
                .padding(.horizontal, 4)
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 24)
        }
    }

    // MARK: - Pieces

    private var swatches: some View {
        HStack(spacing: 0) {
            ForEach(Tint.allCases) { tint in
                let color = Color(nsColor: tint.color)
                DoweySwatch(fill: AnyShapeStyle(color), ringColor: color,
                            isSelected: settings.selectedTint == tint)
                    .onTapGesture { settings.setTint(tint) }
                    .help(tint.name)
                    .accessibilityAddTraits(.isButton)
                    .accessibilityLabel(tint.name)
            }

            Rectangle()
                .fill(DoweyPalette.hairline)
                .frame(width: 1, height: 18)
                .padding(.horizontal, 6)

            CustomColorSwatch(current: settings.tintColor,
                              isSelected: settings.selectedTint == nil,
                              onChange: { settings.setCustomTint($0) })
                .help("Custom Color")
        }
    }
}

// MARK: - General tab

/// App setup rather than styling: startup, updates, permissions. One
/// narrow centered column, like the Shortcuts tab.
private struct GeneralView: View {

    @ObservedObject var settings: Settings
    let permissions: PermissionStatus

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SectionHeader("Startup")
                Panel {
                    Toggle("Open at Login", isOn: Binding(get: { settings.opensAtLogin },
                                                          set: { settings.opensAtLogin = $0 }))
                        .toggleStyle(.dowey)
                }

                SectionHeader("Updates").padding(.top, 28)
                Panel {
                    Toggle("Check for updates", isOn: $settings.checkForUpdates)
                        .toggleStyle(.dowey)
                    PanelDivider()
                    UpdateRow(updater: .shared)
                }

                SectionHeader("Permissions").padding(.top, 28)
                Panel {
                    permissionRow("Accessibility", granted: permissions.accessibility,
                                  url: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")
                    PanelDivider()
                    permissionRow("Input Monitoring", granted: permissions.inputMonitoring,
                                  url: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent")
                }
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 24)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .background {
            ZStack {
                VisualEffect(material: .contentBackground)
                ControlsCanvas(material: nil)
            }
            .ignoresSafeArea()
        }
    }

    private func permissionRow(_ title: String, granted: Bool, url: String) -> some View {
        ControlRow(title: title) {
            HStack(spacing: 10) {
                Text(granted ? "Granted" : "Not granted")
                    .font(.system(size: 12))
                    .foregroundStyle(granted ? Color.secondary : Color(nsColor: .systemOrange))
                if !granted {
                    Button("Open…") { open(url) }
                        .buttonStyle(DoweyButtonStyle(prominent: true))
                }
            }
        }
    }

    private func open(_ urlString: String) {
        guard let url = URL(string: urlString) else { return }
        NSWorkspace.shared.open(url)
    }
}

// MARK: - Updates

/// The installed version and whatever the Updater has to say about it, with
/// the one action that fits: check, install, or fall back to the release page.
private struct UpdateRow: View {
    @ObservedObject var updater: Updater

    var body: some View {
        ControlRow(title: "Dowey \(updater.currentVersion)") {
            HStack(spacing: 10) {
                status
                action
            }
        }
    }

    @ViewBuilder private var status: some View {
        switch updater.state {
        case .idle:
            EmptyView()
        case .checking:
            busy("Checking…")
        case .upToDate:
            note("Up to date")
        case .available(let release):
            note("\(release.version) is available")
        case .installing(let release):
            busy("Installing \(release.version)…")
        case .failed(let message, _):
            Text(message)
                .font(.system(size: 12))
                .foregroundStyle(Color(nsColor: .systemOrange))
        }
    }

    @ViewBuilder private var action: some View {
        switch updater.state {
        case .available:
            Button("Install") { updater.install() }
                .buttonStyle(DoweyButtonStyle(prominent: true))
        case .failed(_, let release?):
            Button("Open Release Page") { updater.openReleasePage(release) }
                .buttonStyle(DoweyButtonStyle())
        case .checking, .installing:
            EmptyView()
        default:
            Button("Check Now") { updater.checkNow() }
                .buttonStyle(DoweyButtonStyle())
        }
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12))
            .foregroundStyle(.secondary)
    }

    private func busy(_ text: String) -> some View {
        HStack(spacing: 6) {
            ProgressView().controlSize(.small)
            note(text)
        }
    }
}

// MARK: - Shortcuts tab

/// Globe + arrow bindings. One narrow column centered in the window: four rows
/// do not need the width the Look page uses.
private struct ShortcutsView: View {

    @ObservedObject var settings: Settings

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SectionHeader("Keyboard")
                Panel {
                    Toggle("Snap windows with 🌐 + arrow keys", isOn: $settings.globeShortcutsEnabled)
                        .toggleStyle(.dowey)
                }
                PanelFootnote("Keys set to Nothing reach the app as usual.")

                SectionHeader("Shortcuts").padding(.top, 28)
                Panel {
                    ForEach(Array(ArrowKey.allCases.enumerated()), id: \.element) { index, key in
                        if index > 0 { PanelDivider() }
                        row(for: key)
                    }
                }
                .disabled(!settings.globeShortcutsEnabled)
                .opacity(settings.globeShortcutsEnabled ? 1 : 0.45)

                SectionHeader("Advanced").padding(.top, 28)
                Group {
                    Panel {
                        Toggle("Two arrows for corners", isOn: $settings.cornerChords)
                            .toggleStyle(.dowey)
                    }
                    PanelFootnote("🌐 + ↑ + → is top-right, 🌐 + ↓ + ← is bottom-left, and so on.")

                    Panel {
                        Toggle("Pick windows with 🌐 + ⌘ + arrow keys", isOn: $settings.windowSelection)
                            .toggleStyle(.dowey)
                    }
                    .padding(.top, 12)
                    PanelFootnote("A dashed outline means you are picking. Let go of ⌘ and it turns solid: arrows now move the window.")
                }
                .disabled(!settings.globeShortcutsEnabled)
                .opacity(settings.globeShortcutsEnabled ? 1 : 0.45)

                HStack {
                    Button("Restore Defaults") { settings.resetShortcuts() }
                        .buttonStyle(DoweyButtonStyle())
                        .disabled(settings.shortcutsAreDefault)
                    Spacer()
                }
                .padding(.top, 24)
                .padding(.horizontal, 4)
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 24)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .background {
            ZStack {
                VisualEffect(material: .contentBackground)
                ControlsCanvas(material: nil)
            }
            .ignoresSafeArea()
        }
    }

    private func row(for key: ArrowKey) -> some View {
        HStack(spacing: 12) {
            HStack(spacing: 5) {
                KeyCap("🌐")
                Text("+").font(.system(size: 11)).foregroundStyle(.tertiary)
                KeyCap(key.symbol)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Globe plus \(key.name)")

            Spacer(minLength: 8)

            Picker("Globe plus \(key.name)",
                   selection: Binding(get: { settings.shortcut(for: key) },
                                      set: { settings.setShortcut($0, for: key) })) {
                ForEach(ShortcutAction.allCases) { action in
                    Label {
                        Text(action.name)
                    } icon: {
                        Image(nsImage: action.thumbnail)
                    }
                    .tag(action)
                    if action == .none || action == .maximize || action == .bottom || action == .bottomRight {
                        Divider()
                    }
                }
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .fixedSize()
        }
        .frame(minHeight: 48)
    }
}

extension ShortcutAction {

    /// A miniature screen with the destination filled in, so the menu shows
    /// where the window goes rather than only naming it. Drawn from the same
    /// `SnapTarget.rect` the snap uses, so it cannot disagree with the result.
    /// Template, so menus tint it for light and dark.
    var thumbnail: NSImage { Self.thumbnails[self]! }

    private static let thumbnails: [ShortcutAction: NSImage] = Dictionary(
        uniqueKeysWithValues: allCases.map { ($0, $0.drawThumbnail()) })

    private func drawThumbnail() -> NSImage {
        let image = NSImage(size: NSSize(width: 24, height: 16), flipped: false) { bounds in
            let screen = bounds.insetBy(dx: 1.5, dy: 1.5)
            NSColor.black.set()

            // Two displays, the window on the second.
            if self == .nextDisplay {
                let (near, far) = screen.divided(atDistance: screen.width / 2, from: .minXEdge)
                let first = NSBezierPath(roundedRect: near.insetBy(dx: 1, dy: 2), xRadius: 1.5, yRadius: 1.5)
                first.lineWidth = 1
                first.stroke()
                let second = NSBezierPath(roundedRect: far.insetBy(dx: 0.5, dy: 1.5), xRadius: 2, yRadius: 2)
                second.fill()
                return true
            }

            let outline = NSBezierPath(roundedRect: screen, xRadius: 2.5, yRadius: 2.5)
            outline.lineWidth = 1
            outline.stroke()

            if let target {
                let rect = target.rect(in: screen.insetBy(dx: 2, dy: 2))
                NSBezierPath(roundedRect: rect.insetBy(dx: 0.5, dy: 0.5), xRadius: 1, yRadius: 1).fill()
            }
            return true
        }
        image.isTemplate = true
        return image
    }
}

private struct KeyCap: View {
    let label: String

    init(_ label: String) { self.label = label }

    var body: some View {
        Text(label)
            .font(.system(size: 12, weight: .medium))
            .frame(minWidth: 26, minHeight: 24)
            .background {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(DoweyPalette.fieldFill)
                    .shadow(color: DoweyPalette.panelShadow, radius: 1, y: 1)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .strokeBorder(LinearGradient(colors: [DoweyPalette.panelEdgeTop, DoweyPalette.hairline],
                                                 startPoint: .top, endPoint: .bottom), lineWidth: 1)
            }
    }
}

// MARK: - Live preview

/// Hosts the real `GesturePreviewView` — the same AppKit view classes the
/// gesture draws with — inside the window.
private struct GesturePreview: NSViewRepresentable {

    let style: Style

    func makeNSView(context: Context) -> GesturePreviewView {
        GesturePreviewView(style: style)
    }

    func updateNSView(_ view: GesturePreviewView, context: Context) {
        view.apply(style)
    }
}

// MARK: - Controls canvas

/// The controls column's background: the window material, deepened to a dark
/// grey so the panels have something to sit on.
private struct ControlsCanvas: View {
    var material: NSVisualEffectView.Material? = .sidebar

    var body: some View {
        ZStack {
            if let material { VisualEffect(material: material) }
            DoweyPalette.canvas
        }
    }
}

// MARK: - Material

/// The window is one plain container; each column brings its own material, the
/// way a sidebar and its content pane do everywhere else on the system.
struct VisualEffect: NSViewRepresentable {
    let material: NSVisualEffectView.Material

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = .behindWindow
        view.state = .active
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {
        view.material = material
    }
}
