//
//  Settings.swift
//  Dowey
//
//  One store, one source of truth. Everything the user can customize lives
//  here and is written to UserDefaults the moment it changes.
//
//  There is no "Apply" or "Save" anywhere in Dowey by design — the setter is the
//  commit. The settings window observes the store directly; the overlays read a
//  snapshot of it when a gesture begins, which is the only moment they can act
//  on one.
//

import AppKit
import Combine
import ServiceManagement

// MARK: - Snapshot

/// An immutable read of the store, in the units AppKit wants. The overlays take
/// one of these instead of the store itself so nothing in the drawing code has
/// to know about UserDefaults, SwiftUI or Combine.
struct Style: Equatable {
    var tint: NSColor
    /// Half the width of the screen map drawn at the pointer.
    var guideSize: CGFloat
    /// Corner radius of the screen map.
    var guideCorners: CGFloat
    var showGuide: Bool
    var showPreview: Bool
    var previewOpacity: CGFloat
    var previewCornerRadius: CGFloat
    var previewUsesTint: Bool
    var triggerDistance: CGFloat
    /// Carried in the snapshot so a layout change invalidates the drawn map
    /// the same way any other style change does.
    var zoneLayout: ZoneLayout

    static let `default` = Style(tint: .controlAccentColor,
                                 guideSize: 52,
                                 guideCorners: 7,
                                 showGuide: true,
                                 showPreview: true,
                                 previewOpacity: 0.82,
                                 previewCornerRadius: 10,
                                 previewUsesTint: false,
                                 triggerDistance: ZoneMath.defaultDeadzoneRadius,
                                 zoneLayout: .six)
}

// MARK: - Tint

/// The swatch row, in the order macOS uses in Style settings. `system`
/// tracks whatever accent color the user has picked system-wide.
enum Tint: String, CaseIterable, Identifiable {
    case system, blue, purple, pink, red, orange, yellow, green, graphite

    var id: String { rawValue }

    var color: NSColor {
        switch self {
        case .system:   return .controlAccentColor
        case .blue:     return .systemBlue
        case .purple:   return .systemPurple
        case .pink:     return .systemPink
        case .red:      return .systemRed
        case .orange:   return .systemOrange
        case .yellow:   return .systemYellow
        case .green:    return .systemGreen
        case .graphite: return NSColor(srgbRed: 0.55, green: 0.56, blue: 0.58, alpha: 1)
        }
    }

    var name: String {
        switch self {
        case .system:   return "Accent Color"
        case .graphite: return "Graphite"
        default:        return rawValue.capitalized
        }
    }
}

// MARK: - Globe shortcuts

/// The four keys that can be paired with Globe.
enum ArrowKey: String, CaseIterable, Identifiable {
    case up, left, right, down

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .up:    return "↑"
        case .left:  return "←"
        case .right: return "→"
        case .down:  return "↓"
        }
    }

    var name: String { rawValue.capitalized + " Arrow" }

    /// What the key does out of the box. Down only ever moves a window to a
    /// display below; with none there, Globe + Down keeps meaning Page Down.
    var defaultAction: ShortcutAction {
        switch self {
        case .up:    return .maximize
        case .left:  return .left
        case .right: return .right
        case .down:  return .nextDisplay
        }
    }
}

/// What a Globe + arrow press does. `none` hands the key back to the app, so
/// an unassigned arrow behaves exactly as it would without Dowey. `nextDisplay`
/// does the same whenever there is no display that way.
enum ShortcutAction: String, CaseIterable, Identifiable {
    case none, maximize, left, right, top, bottom, topLeft, topRight, bottomLeft, bottomRight, nextDisplay

    var id: String { rawValue }

    var target: SnapTarget? {
        switch self {
        case .none, .nextDisplay: return nil
        case .maximize:    return .maximize
        case .left:        return .zone(.left)
        case .right:       return .zone(.right)
        case .top:         return .zone(.top)
        case .bottom:      return .zone(.bottom)
        case .topLeft:     return .zone(.topLeft)
        case .topRight:    return .zone(.topRight)
        case .bottomLeft:  return .zone(.bottomLeft)
        case .bottomRight: return .zone(.bottomRight)
        }
    }

    var name: String {
        switch self {
        case .none:     return "Nothing"
        case .nextDisplay: return "Next Display"
        case .left:     return "Left Half"
        case .right:    return "Right Half"
        case .top:      return "Top Half"
        case .bottom:   return "Bottom Half"
        default:        return target?.displayName ?? rawValue
        }
    }
}

// MARK: - Store

final class Settings: ObservableObject {

    static let shared = Settings()

    private let defaults: UserDefaults

    private enum Key {
        /// Before 1.6.5 there were several ring designs, each with a tuning
        /// value of its own; Screen Map's was its corner radius, and it is
        /// read back as `guideCorners` so a map someone tuned keeps its look.
        static let legacyDesignDetails = "ringDetails"
        static let guideCorners = "guideCorners"
        static let tint = "tint"
        /// Stored under its pre-1.6.5 name, so a size chosen for the ring carries over.
        static let guideSize = "ringRadius"
        static let showGuide = "showRing"
        static let showPreview = "showPreview"
        static let previewOpacity = "previewOpacity"
        static let previewCornerRadius = "previewCornerRadius"
        static let previewUsesTint = "previewUsesTint"
        static let triggerDistance = "triggerDistance"
        static let eightZones = "eightZones"
        /// Pre-1.5 name for the same switch, stored inverted. Read once on
        /// launch so a choice made under the old name survives the rename.
        static let legacySixZones = "sixZones"
        static let globeShortcuts = "globeShortcuts"
        static let cornerChords = "cornerChords"
        static let windowSelection = "windowSelection"
        static let checkForUpdates = "checkForUpdates"
        /// Assigned actions, keyed by `ArrowKey.rawValue`. Only keys the user
        /// has changed are stored; the rest read their default.
        static let shortcutActions = "shortcutActions"
        static let hasSeenWelcome = "hasSeenWelcome"
    }

    /// Slider bounds, kept next to the store so the settings window and any
    /// clamping on load read the same numbers.
    enum Range {
        static let guideSize: ClosedRange<Double> = 32...84
        static let guideCorners: ClosedRange<Double> = 0...16
        static let previewOpacity: ClosedRange<Double> = 0.1...1
        static let previewCornerRadius: ClosedRange<Double> = 0...28
        static let triggerDistance: ClosedRange<Double> = 8...48
    }

    // MARK: Stored settings

    /// Either a `Tint` raw value or an `#RRGGBB` string from the custom well.
    @Published var tint: String { didSet { commit(tint, Key.tint) } }

    @Published var guideSize: Double { didSet { commit(guideSize, Key.guideSize) } }
    @Published var guideCorners: Double { didSet { commit(guideCorners, Key.guideCorners) } }
    @Published var showGuide: Bool { didSet { commit(showGuide, Key.showGuide) } }
    @Published var showPreview: Bool { didSet { commit(showPreview, Key.showPreview) } }
    @Published var previewOpacity: Double { didSet { commit(previewOpacity, Key.previewOpacity) } }
    @Published var previewCornerRadius: Double { didSet { commit(previewCornerRadius, Key.previewCornerRadius) } }
    @Published var previewUsesTint: Bool { didSet { commit(previewUsesTint, Key.previewUsesTint) } }

    /// Add Top and Bottom to the default six zones. Pushed into ZoneMath
    /// for the same reason as `triggerDistance`: the geometry layer stays free
    /// of UserDefaults.
    @Published var eightZones: Bool {
        didSet {
            ZoneMath.layout = eightZones ? .eight : .six
            commit(eightZones, Key.eightZones)
        }
    }

    @Published var triggerDistance: Double {
        didSet {
            // The gesture state machine reads the threshold straight from
            // ZoneMath, so the store pushes it there rather than having the
            // pure-geometry layer reach back into UserDefaults.
            ZoneMath.deadzoneRadius = CGFloat(triggerDistance)
            commit(triggerDistance, Key.triggerDistance)
        }
    }

    /// Globe + arrow keys snap the focused window. Watched by the AppDelegate,
    /// which installs or removes the event tap to match.
    @Published var globeShortcutsEnabled: Bool { didSet { commit(globeShortcutsEnabled, Key.globeShortcuts) } }

    /// Two arrows held together (🌐 + ↑ + →) snap to the corner between them.
    @Published var cornerChords: Bool { didSet { commit(cornerChords, Key.cornerChords) } }

    /// 🌐 + ⌘ + arrow focuses the nearest window that way, so the next
    /// 🌐 + arrow moves it — picking a window without the mouse.
    @Published var windowSelection: Bool { didSet { commit(windowSelection, Key.windowSelection) } }

    /// Lets the Updater ask GitHub for a newer release. Its only network use.
    @Published var checkForUpdates: Bool { didSet { commit(checkForUpdates, Key.checkForUpdates) } }

    @Published private var shortcutActions: [String: String] { didSet { commit(shortcutActions, Key.shortcutActions) } }

    func shortcut(for key: ArrowKey) -> ShortcutAction {
        shortcutActions[key.rawValue].flatMap(ShortcutAction.init(rawValue:)) ?? key.defaultAction
    }

    func setShortcut(_ action: ShortcutAction, for key: ArrowKey) {
        shortcutActions[key.rawValue] = action.rawValue
    }

    var shortcutsAreDefault: Bool {
        globeShortcutsEnabled && cornerChords && windowSelection
            && ArrowKey.allCases.allSatisfy { shortcut(for: $0) == $0.defaultAction }
    }

    /// Separate from `resetToDefaults`, which belongs to the appearance tab and
    /// should not quietly rebind keys.
    func resetShortcuts() {
        globeShortcutsEnabled = true
        cornerChords = true
        windowSelection = true
        shortcutActions = [:]
    }

    // MARK: Welcome

    /// True from the very first launch until the welcome note is dismissed. It
    /// outlasts a quit on purpose: macOS may relaunch Dowey when a permission is
    /// granted, before the note has been read.
    @Published private(set) var showsWelcome: Bool

    func dismissWelcome() {
        guard showsWelcome else { return }
        showsWelcome = false
        commit(true, Key.hasSeenWelcome)
    }

    // MARK: Init

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        // Anything already saved means Dowey was used before there was a
        // welcome, and an update should not introduce itself.
        if defaults.object(forKey: Key.hasSeenWelcome) == nil {
            let saved = Bundle.main.bundleIdentifier.flatMap { defaults.persistentDomain(forName: $0) } ?? [:]
            defaults.set(!saved.isEmpty, forKey: Key.hasSeenWelcome)
        }
        showsWelcome = !defaults.bool(forKey: Key.hasSeenWelcome)

        let d = Style.default
        tint = defaults.string(forKey: Key.tint) ?? Tint.system.rawValue
        guideSize = Settings.read(defaults, Key.guideSize, Double(d.guideSize), Range.guideSize)
        if defaults.object(forKey: Key.guideCorners) == nil,
           let legacy = (defaults.dictionary(forKey: Key.legacyDesignDetails) as? [String: Double])?["map"] {
            guideCorners = min(max(legacy, Range.guideCorners.lowerBound), Range.guideCorners.upperBound)
        } else {
            guideCorners = Settings.read(defaults, Key.guideCorners, Double(d.guideCorners), Range.guideCorners)
        }
        previewOpacity = Settings.read(defaults, Key.previewOpacity, Double(d.previewOpacity), Range.previewOpacity)
        previewCornerRadius = Settings.read(defaults, Key.previewCornerRadius, Double(d.previewCornerRadius), Range.previewCornerRadius)
        triggerDistance = Settings.read(defaults, Key.triggerDistance, Double(d.triggerDistance), Range.triggerDistance)
        showGuide = defaults.object(forKey: Key.showGuide) as? Bool ?? d.showGuide
        showPreview = defaults.object(forKey: Key.showPreview) as? Bool ?? d.showPreview
        previewUsesTint = defaults.object(forKey: Key.previewUsesTint) as? Bool ?? d.previewUsesTint
        if let stored = defaults.object(forKey: Key.eightZones) as? Bool {
            eightZones = stored
        } else if let legacySix = defaults.object(forKey: Key.legacySixZones) as? Bool {
            eightZones = !legacySix
        } else {
            eightZones = (d.zoneLayout == .eight)
        }
        globeShortcutsEnabled = defaults.object(forKey: Key.globeShortcuts) as? Bool ?? true
        cornerChords = defaults.object(forKey: Key.cornerChords) as? Bool ?? true
        windowSelection = defaults.object(forKey: Key.windowSelection) as? Bool ?? true
        checkForUpdates = defaults.object(forKey: Key.checkForUpdates) as? Bool ?? true
        shortcutActions = defaults.dictionary(forKey: Key.shortcutActions) as? [String: String] ?? [:]

        ZoneMath.deadzoneRadius = CGFloat(triggerDistance)
        ZoneMath.layout = eightZones ? .eight : .six
    }

    /// Missing keys fall back to the default; out-of-range ones are clamped, so
    /// a hand-edited plist can never produce a guide that cannot be drawn.
    private static func read(_ defaults: UserDefaults, _ key: String,
                             _ fallback: Double, _ range: ClosedRange<Double>) -> Double {
        guard defaults.object(forKey: key) != nil else { return fallback }
        return min(max(defaults.double(forKey: key), range.lowerBound), range.upperBound)
    }

    private func commit(_ value: Any, _ key: String) {
        defaults.set(value, forKey: key)
    }

    // MARK: Derived

    var style: Style {
        Style(tint: tintColor,
                   guideSize: CGFloat(guideSize),
                   guideCorners: CGFloat(guideCorners),
                   showGuide: showGuide,
                   showPreview: showPreview,
                   previewOpacity: CGFloat(previewOpacity),
                   previewCornerRadius: CGFloat(previewCornerRadius),
                   previewUsesTint: previewUsesTint,
                   triggerDistance: CGFloat(triggerDistance),
                   zoneLayout: eightZones ? .eight : .six)
    }

    /// `nil` when the stored tint is a custom hex rather than one of the swatches.
    var selectedTint: Tint? { Tint(rawValue: tint) }

    var tintColor: NSColor {
        if let preset = selectedTint { return preset.color }
        return NSColor(hex: tint) ?? Tint.system.color
    }

    func setTint(_ preset: Tint) { tint = preset.rawValue }
    func setCustomTint(_ color: NSColor) { tint = color.hexString }

    func resetToDefaults() {
        let d = Style.default
        tint = Tint.system.rawValue
        guideSize = Double(d.guideSize)
        guideCorners = Double(d.guideCorners)
        showGuide = d.showGuide
        showPreview = d.showPreview
        previewOpacity = Double(d.previewOpacity)
        previewCornerRadius = Double(d.previewCornerRadius)
        previewUsesTint = d.previewUsesTint
        triggerDistance = Double(d.triggerDistance)
        eightZones = (d.zoneLayout == .eight)
    }

    var isDefault: Bool { style == .default && selectedTint == .system }

    // MARK: Login item

    /// Not persisted by Dowey — `SMAppService` owns this state, so it is read
    /// back from the system rather than mirrored into UserDefaults.
    var opensAtLogin: Bool {
        get { SMAppService.mainApp.status == .enabled }
        set {
            objectWillChange.send()
            do {
                if newValue {
                    try SMAppService.mainApp.register()
                } else {
                    try SMAppService.mainApp.unregister()
                }
            } catch {
                NSLog("Dowey: could not \(newValue ? "enable" : "disable") open at login — \(error.localizedDescription)")
            }
        }
    }
}

// MARK: - Hex

extension NSColor {

    /// `#RRGGBB`. Returns nil for anything else, which sends the caller back to
    /// the system accent color.
    convenience init?(hex: String) {
        var text = hex.trimmingCharacters(in: .whitespaces)
        if text.hasPrefix("#") { text.removeFirst() }
        guard text.count == 6, let value = UInt32(text, radix: 16) else { return nil }
        self.init(srgbRed: CGFloat((value >> 16) & 0xFF) / 255,
                  green: CGFloat((value >> 8) & 0xFF) / 255,
                  blue: CGFloat(value & 0xFF) / 255,
                  alpha: 1)
    }

    var hexString: String {
        guard let rgb = usingColorSpace(.sRGB) else { return "#007AFF" }
        return String(format: "#%02X%02X%02X",
                      Int((rgb.redComponent * 255).rounded()),
                      Int((rgb.greenComponent * 255).rounded()),
                      Int((rgb.blueComponent * 255).rounded()))
    }
}
