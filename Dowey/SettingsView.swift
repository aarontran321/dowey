//
//  SettingsView.swift
//  Dowey
//
//  The live preview fills the window, and everything you can change floats over
//  it as glass: a panel of settings on the right, the tabs along the bottom.
//
//  There is no Save button and no Apply button. Every control is bound straight
//  to the store, the store persists on write, and the preview is the real guide —
//  so the change you see is the change the gesture will use.
//

import SwiftUI

struct SettingsView: View {

    enum Metrics {
        static let panelWidth: CGFloat = 312
        static let panelInset: CGFloat = 12
        /// The unified titlebar's height. The preview's menu bar and the
        /// panel's title sit beside the window buttons in this band, which
        /// also drags the window, so no control may live in it.
        static let titlebarHeight: CGFloat = 52
    }

    @ObservedObject var settings: Settings
    @State private var tab: SettingsTab = .look
    @State private var demo: SnapTarget?
    @State private var permissions = PermissionStatus.current()

    var body: some View {
        GesturePreview(style: settings.style, demo: demo)
            .accessibilityHidden(true)
            .overlay(alignment: .bottom) {
                TabBar(tab: $tab)
                    .padding(.bottom, 20)
                    // Centered on the desktop the panel leaves uncovered.
                    .padding(.trailing, Metrics.panelWidth + Metrics.panelInset)
            }
            .overlay(alignment: .top) {
                if settings.showsWelcome {
                    WelcomeNote(dismiss: settings.dismissWelcome)
                        .padding(.top, Metrics.titlebarHeight + Metrics.panelInset)
                        .padding(.trailing, Metrics.panelWidth + Metrics.panelInset)
                }
            }
            .overlay(alignment: .trailing) {
                panel.padding(Metrics.panelInset)
            }
            .ignoresSafeArea()
            .tint(Color(nsColor: settings.tintColor))
            .onChange(of: tab) { _ in demo = nil }
            // Event-driven, never polled: returning from System Settings reactivates
            // Dowey, which is exactly when the answer can have changed.
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                permissions = .current()
            }
    }

    private var panel: some View {
        VStack(spacing: 0) {
            Text(tab.title)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
                .frame(height: Metrics.titlebarHeight - Metrics.panelInset)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    switch tab {
                    case .look:      LookPage(settings: settings)
                    case .shortcuts: ShortcutsPage(settings: settings, demo: $demo)
                    case .general:   GeneralPage(settings: settings, permissions: permissions)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 14)
            }
            // A new page starts at its top, not where the last one was scrolled.
            .id(tab)
        }
        .frame(width: Metrics.panelWidth)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .glass(in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

enum SettingsTab: CaseIterable {
    case look, shortcuts, general

    var title: String {
        switch self {
        case .look:      return "Look"
        case .shortcuts: return "Shortcuts"
        case .general:   return "General"
        }
    }

    var symbolName: String {
        switch self {
        case .look:      return "rectangle.lefthalf.inset.filled"
        case .shortcuts: return "globe"
        case .general:   return "gearshape"
        }
    }
}

private struct TabBar: View {
    @Binding var tab: SettingsTab

    var body: some View {
        HStack(spacing: 2) {
            ForEach(SettingsTab.allCases, id: \.self) { item in
                Button { tab = item } label: {
                    Label(item.title, systemImage: item.symbolName)
                        .font(.system(size: 13, weight: .medium))
                        .padding(.horizontal, 14)
                        .frame(height: 36)
                        .background(.white.opacity(tab == item ? 0.16 : 0), in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(tab == item ? .isSelected : [])
            }
        }
        .padding(4)
        .glass(in: Capsule())
        .fixedSize()
    }
}

// MARK: - Welcome

/// Shown once, to someone who has just installed Dowey and has no Dock icon to
/// look for once this window closes.
private struct WelcomeNote: View {
    let dismiss: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(nsImage: DoweyGlyph.statusItem(size: 26))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("Dowey lives in your menu bar")
                    .font(.system(size: 13, weight: .semibold))
                Text("Hold 🌐 and flick the mouse to snap.")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
            Button(action: dismiss) {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 24, height: 24)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Dismiss")
        }
        .padding(.leading, 16)
        .padding(.trailing, 10)
        .padding(.vertical, 12)
        .fixedSize()
        .glass(in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

// MARK: - Look

/// Everything you see while 🌐 is held.
private struct LookPage: View {
    @ObservedObject var settings: Settings

    var body: some View {
        SettingsGroup("Screen map") {
            SwitchRow("Show the map at the pointer", isOn: $settings.showGuide)
            Group {
                RowDivider()
                swatches
                RowDivider()
                SliderRow("Size", value: $settings.guideSize, in: Settings.Range.guideSize)
                RowDivider()
                SliderRow("Corners", value: $settings.guideCorners, in: Settings.Range.guideCorners)
            }
            .dimmed(!settings.showGuide)
        }

        SettingsGroup("Destination") {
            SwitchRow("Highlight the destination", isOn: $settings.showPreview)
            Group {
                RowDivider()
                SwitchRow("Use the map color", isOn: $settings.previewUsesTint)
                RowDivider()
                SliderRow("Opacity", value: $settings.previewOpacity, in: Settings.Range.previewOpacity)
                RowDivider()
                SliderRow("Corners", value: $settings.previewCornerRadius, in: Settings.Range.previewCornerRadius)
            }
            .dimmed(!settings.showPreview)
        }

        SettingsGroup("Gesture") {
            SwitchRow("Eight zones", isOn: $settings.eightZones)
            RowDivider()
            SliderRow("Trigger distance", value: $settings.triggerDistance, in: Settings.Range.triggerDistance)
        }

        Button("Restore Defaults") { settings.resetToDefaults() }
            .buttonStyle(.quiet)
            .disabled(settings.isDefault)
    }

    private var swatches: some View {
        HStack(spacing: 0) {
            ForEach(Tint.allCases) { tint in
                let color = Color(nsColor: tint.color)
                ColorSwatch(fill: AnyShapeStyle(color), ringColor: color, name: tint.name,
                            isSelected: settings.selectedTint == tint) { settings.setTint(tint) }
                Spacer(minLength: 0)
            }
            CustomColorSwatch(current: settings.tintColor,
                              isSelected: settings.selectedTint == nil,
                              onChange: { settings.setCustomTint($0) })
        }
        .frame(minHeight: SettingsRow<EmptyView>.height)
    }
}

// MARK: - Shortcuts

/// Globe + arrow bindings. Pointing at one plays it on the preview.
private struct ShortcutsPage: View {
    @ObservedObject var settings: Settings
    @Binding var demo: SnapTarget?

    var body: some View {
        SettingsGroup("Keyboard", footnote: "Keys set to Nothing reach the app as usual.") {
            SwitchRow("Snap with 🌐 + arrow keys", isOn: $settings.globeShortcutsEnabled)
            Group {
                ForEach(ArrowKey.allCases, id: \.self) { key in
                    RowDivider()
                    row(for: key)
                }
            }
            .dimmed(!settings.globeShortcutsEnabled)
        }

        Group {
            SettingsGroup("Corners", footnote: "🌐 + ↑ + → is top-right, 🌐 + ↓ + ← is bottom-left, and so on.") {
                SwitchRow("Two arrows for corners", isOn: $settings.cornerChords)
            }
            SettingsGroup("Picking windows", footnote: "A dashed outline means you are picking. Let go of ⌘ and it turns solid: arrows now move the window.") {
                SwitchRow("Pick with 🌐 + ⌘ + arrow keys", isOn: $settings.windowSelection)
            }
        }
        .dimmed(!settings.globeShortcutsEnabled)

        Button("Restore Defaults") { settings.resetShortcuts() }
            .buttonStyle(.quiet)
            .disabled(settings.shortcutsAreDefault)
    }

    private func row(for key: ArrowKey) -> some View {
        HStack(spacing: 5) {
            Group {
                KeyCap("🌐")
                KeyCap(key.symbol)
            }
            .accessibilityHidden(true)

            Spacer(minLength: 8)

            Picker("Globe plus \(key.name)",
                   selection: Binding(get: { settings.shortcut(for: key) },
                                      set: { settings.setShortcut($0, for: key); demo = $0.target })) {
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
        .frame(minHeight: SettingsRow<EmptyView>.height)
        .contentShape(Rectangle())
        .onHover { demo = $0 ? settings.shortcut(for: key).target : nil }
    }
}

extension ShortcutAction {

    /// A miniature screen with the destination filled in, so the menu shows
    /// where the window goes rather than only naming it. Drawn from the same
    /// `SnapTarget.rect` the snap uses, so it cannot disagree with the result.
    /// White rather than a template: the window is always dark, and the pop-up
    /// button draws templates black.
    var thumbnail: NSImage { Self.thumbnails[self]! }

    private static let thumbnails: [ShortcutAction: NSImage] = Dictionary(
        uniqueKeysWithValues: allCases.map { ($0, $0.drawThumbnail()) })

    private func drawThumbnail() -> NSImage {
        let image = NSImage(size: NSSize(width: 24, height: 16), flipped: false) { bounds in
            let screen = bounds.insetBy(dx: 1.5, dy: 1.5)
            NSColor.white.set()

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
            .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
    }
}

// MARK: - General

/// App setup rather than styling: startup, updates, permissions.
private struct GeneralPage: View {
    @ObservedObject var settings: Settings
    let permissions: PermissionStatus

    var body: some View {
        SettingsGroup("Startup") {
            SwitchRow("Open at Login", isOn: Binding(get: { settings.opensAtLogin },
                                                     set: { settings.opensAtLogin = $0 }))
        }

        SettingsGroup("Updates") {
            SwitchRow("Check for updates", isOn: $settings.checkForUpdates)
            RowDivider()
            UpdateRow(updater: .shared)
        }

        SettingsGroup("Permissions") {
            permissionRow("Accessibility", granted: permissions.accessibility,
                          url: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")
            RowDivider()
            permissionRow("Input Monitoring", granted: permissions.inputMonitoring,
                          url: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent")
        }
    }

    private func permissionRow(_ title: String, granted: Bool, url: String) -> some View {
        SettingsRow(title) {
            Text(granted ? "Granted" : "Not granted")
                .font(.system(size: 12))
                .foregroundStyle(granted ? Color.secondary : Color(nsColor: .systemOrange))
            if !granted {
                Button("Open…") { open(url) }
                    .buttonStyle(.borderedProminent)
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
        SettingsRow("Dowey \(updater.currentVersion)") {
            status
            action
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
                .buttonStyle(.borderedProminent)
        case .failed(_, let release?):
            Button("Open Release Page") { updater.openReleasePage(release) }
        case .checking, .installing:
            EmptyView()
        default:
            Button("Check Now") { updater.checkNow() }
                .buttonStyle(.quiet)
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

// MARK: - Live preview

/// Hosts the real `GesturePreviewView` — the same AppKit view classes the
/// gesture draws with — inside the window.
private struct GesturePreview: NSViewRepresentable {

    let style: Style
    let demo: SnapTarget?

    func makeNSView(context: Context) -> GesturePreviewView {
        GesturePreviewView(style: style,
                           menuBarHeight: SettingsView.Metrics.titlebarHeight,
                           trailingInset: SettingsView.Metrics.panelWidth + SettingsView.Metrics.panelInset)
    }

    func updateNSView(_ view: GesturePreviewView, context: Context) {
        view.apply(style)
        view.demoTarget = demo
    }
}
