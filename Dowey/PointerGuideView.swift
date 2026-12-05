//
//  PointerGuideView.swift
//  Dowey
//
//  The screen map shown at the pointer while 🌐 is held: the outline of a
//  miniature display, with the part the window will fill lit in the tint.
//
//  Every metric and color comes from a `Style` snapshot, so the same view
//  class draws the real map and the live preview in Settings. Nothing
//  rasterizes: the map is a few shape layers whose paths are built once per
//  style, and a zone change only shows one tile and hides another.
//

import AppKit
import CoreGraphics
import QuartzCore

/// Shared chrome for both overlays (guide + destination preview): borderless,
/// transparent, click-through, above normal windows, never activates Dowey.
final class OverlayWindow: NSWindow {

    init(level: NSWindow.Level, contentView: NSView) {
        super.init(contentRect: contentView.bounds,
                   styleMask: [.borderless],
                   backing: .buffered,
                   defer: true)

        self.level = level
        self.contentView = contentView
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        ignoresMouseEvents = true
        isReleasedWhenClosed = false
        // Suppresses the window-server fade on order-in/order-out; the overlay
        // must appear and vanish on the exact frame the gesture changes.
        animationBehavior = .none
        // `.stationary` keeps the overlay from sliding during a Space swipe,
        // `.fullScreenAuxiliary` lets it draw over a fullscreen app, and
        // `.transient` hides it in Mission Control so a gesture interrupted by
        // the Mission Control/Show-All-Windows swipe doesn't leave the guide
        // floating on top of the window thumbnails.
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary, .transient]
    }

    // Borderless windows already refuse key status; stated explicitly so the
    // menu-bar-only app can never be pulled into the foreground by an overlay.
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

// MARK: - View

final class PointerGuideView: NSView {

    private enum Metrics {
        /// Room for the outline's stroke and antialiasing bleed.
        static let padding: CGFloat = 8
        /// 16:10, the shape of most Mac displays.
        static let aspect: CGFloat = 0.625
        static let outlineWidth: CGFloat = 2
    }

    /// The map's own size, before padding.
    private static func mapSize(for style: Style) -> CGSize {
        let width = (style.guideSize * 2.4).rounded()
        return CGSize(width: width, height: (width * Metrics.aspect).rounded())
    }

    static func preferredSize(for style: Style) -> NSSize {
        let map = mapSize(for: style)
        return NSSize(width: map.width + Metrics.padding * 2, height: map.height + Metrics.padding * 2)
    }

    private var style: Style
    private let outline = CAShapeLayer()
    /// One tile per zone of the live layout, plus the whole screen for
    /// maximize. Exactly one is ever shown, so overlapping halves and quarters
    /// never composite over each other.
    private var tiles: [(target: SnapTarget, layer: CAShapeLayer)] = []

    /// `nil` means the maximize target is selected: the whole screen is lit.
    var activeZone: Zone? {
        didSet {
            guard oldValue != activeZone else { return }
            applyHighlight()
        }
    }

    override var isFlipped: Bool { false } // y-up, matching ZoneMath's angles
    override var isOpaque: Bool { false }

    init(style: Style) {
        self.style = style
        super.init(frame: NSRect(origin: .zero, size: PointerGuideView.preferredSize(for: style)))
        wantsLayer = true
        layerContentsRedrawPolicy = .never
        rebuild()
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    /// Resizes to fit and redraws. Cheap enough — a handful of shape layers, no
    /// rasterization — to call on every tick of a slider drag.
    func apply(_ style: Style) {
        guard style != self.style else { return }
        self.style = style
        setFrameSize(PointerGuideView.preferredSize(for: style))
        rebuild()
    }

    /// The miniature display, centered exactly, in the same y-up space as
    /// `Zone.rect`.
    private var screen: CGRect {
        let size = PointerGuideView.mapSize(for: style)
        return CGRect(x: (bounds.width - size.width) / 2, y: (bounds.height - size.height) / 2,
                      width: size.width, height: size.height)
    }

    private func rebuild() {
        layer?.sublayers?.forEach { $0.removeFromSuperlayer() }
        tiles.removeAll()
        guard let root = layer else { return }

        let screen = self.screen
        let corners = style.guideCorners
        let tileCorners = max(0, corners * 0.6)

        let targets: [SnapTarget] = Zone.active.map { .zone($0) } + [.maximize]
        for target in targets {
            let tile = CAShapeLayer()
            tile.frame = bounds
            tile.path = CGPath(roundedRect: target.rect(in: screen).insetBy(dx: 2.5, dy: 2.5),
                               cornerWidth: tileCorners, cornerHeight: tileCorners, transform: nil)
            tile.strokeColor = nil
            root.addSublayer(tile)
            tiles.append((target, tile))
        }

        // Drawn last so the lit tile never covers the edge of the screen.
        outline.frame = bounds
        outline.path = CGPath(roundedRect: screen.insetBy(dx: Metrics.outlineWidth / 2, dy: Metrics.outlineWidth / 2),
                              cornerWidth: corners, cornerHeight: corners, transform: nil)
        outline.fillColor = nil
        outline.lineWidth = Metrics.outlineWidth
        root.addSublayer(outline)

        applyHighlight()
        viewDidChangeBackingProperties()
    }

    private func applyHighlight() {
        // Implicit animations would fade every change over ~0.25 s, which
        // both lags the highlight and keeps the compositor working after it.
        CATransaction.begin()
        CATransaction.setDisableActions(true)

        let lit: SnapTarget = activeZone.map { .zone($0) } ?? .maximize
        let fill = resolved(style.tint.withAlphaComponent(0.6))
        for (target, tile) in tiles {
            tile.isHidden = target != lit
            tile.fillColor = fill
        }
        // A soft dark edge under the light line keeps the map readable on a
        // white document as well as a dark one.
        outline.strokeColor = resolved(NSColor.white.withAlphaComponent(0.6))
        outline.shadowColor = NSColor.black.cgColor
        outline.shadowOpacity = 0.35
        outline.shadowRadius = 1.5
        outline.shadowOffset = .zero

        CATransaction.commit()
    }

    /// Layers hold resolved colors, so dynamic colors such as `controlAccentColor`
    /// must be flattened against the current appearance rather than stored raw.
    private func resolved(_ color: NSColor) -> CGColor {
        var result = color.cgColor
        effectiveAppearance.performAsCurrentDrawingAppearance { result = color.cgColor }
        return result
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        applyHighlight()
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        let scale = window?.backingScaleFactor ?? 2
        outline.contentsScale = scale
        for (_, tile) in tiles { tile.contentsScale = scale }
    }
}

// MARK: - Controller

final class PointerGuideController {

    private var window: OverlayWindow?
    private var view: PointerGuideView?

    /// Built on first use so an app that has been idle since launch owns no
    /// window-server resources at all.
    private func makeWindowIfNeeded(_ style: Style) -> (OverlayWindow, PointerGuideView) {
        if let window, let view { return (window, view) }

        let view = PointerGuideView(style: style)
        let window = OverlayWindow(level: NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 1),
                                   contentView: view)
        self.window = window
        self.view = view
        return (window, view)
    }

    /// Centers the map on the gesture origin, not on the live cursor:
    /// directions are measured from where 🌐 went down.
    ///
    /// `style` is read by the caller once per gesture: a settings change
    /// mid-hold cannot resize the map out from under the user.
    func show(at origin: CGPoint, style: Style) {
        guard style.showGuide else { return }

        let (window, view) = makeWindowIfNeeded(style)
        view.apply(style)
        view.activeZone = nil

        let size = PointerGuideView.preferredSize(for: style)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        window.setFrame(NSRect(x: origin.x - size.width / 2,
                               y: origin.y - size.height / 2,
                               width: size.width,
                               height: size.height),
                        display: false)
        CATransaction.commit()
        window.orderFrontRegardless()
    }

    func update(activeZone: Zone?) {
        view?.activeZone = activeZone
    }

    func hide() {
        window?.orderOut(nil)
        view?.activeZone = nil
    }
}
