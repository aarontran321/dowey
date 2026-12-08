//
//  GesturePreviewView.swift
//  Dowey
//
//  The live preview that fills the settings window: a miniature desktop with the
//  real pointer guide drawn over it at actual size. The window's glass floats
//  on top of it.
//
//  It is not a mock-up. The guide is a `PointerGuideView`, the destination tile is a
//  `PreviewOverlayView`, and the direction under the pointer is resolved by
//  `ZoneMath` — the same three pieces the gesture itself uses. Anything that
//  looks right here looks right on screen.
//

import AppKit
import QuartzCore

final class GesturePreviewView: NSView {

    private let stage = NSView()
    /// The desktop's color is the real one: the system blurs whatever is behind
    /// the window, wallpaper included. Reading the wallpaper's file instead
    /// would make macOS ask for folder access whenever it lives in Downloads,
    /// Desktop or Documents.
    private let backdrop = NSVisualEffectView()
    private let menuBar = CALayer()
    /// Two stand-in app windows. They exist so the destination tile has
    /// something to cover: without them, "Opacity" would have no visible effect.
    private let stubWindows = [CALayer(), CALayer()]
    private var destination: PreviewOverlayView
    private var hud: PointerGuideView

    private var style: Style
    private var target = GesturePreviewView.restingTarget
    private var trackingArea: NSTrackingArea?

    /// The part of the view the mini desktop does not use: its menu bar sits
    /// under the window's titlebar, and the settings panel floats over the
    /// trailing edge. The backdrop still runs underneath both.
    private let menuBarHeight: CGFloat
    private let trailingInset: CGFloat

    /// What is shown while the pointer is elsewhere. Not maximize: that covers
    /// the whole desktop and leaves nothing to judge the settings against.
    private static let restingTarget = SnapTarget.zone(.left)

    /// A destination to show instead, while a shortcut is being pointed at.
    var demoTarget: SnapTarget? {
        didSet { if demoTarget != oldValue { showTarget(demoTarget ?? Self.restingTarget) } }
    }

    init(style: Style, menuBarHeight: CGFloat, trailingInset: CGFloat) {
        self.style = style
        self.menuBarHeight = menuBarHeight
        self.trailingInset = trailingInset
        self.destination = PreviewOverlayView(style: style)
        self.hud = PointerGuideView(style: style)
        super.init(frame: .zero)

        wantsLayer = true

        backdrop.material = .hudWindow
        backdrop.blendingMode = .behindWindow
        backdrop.state = .active // keeps its color while another app is in front
        addSubview(backdrop)

        stage.wantsLayer = true
        stage.layer?.masksToBounds = true
        for stub in stubWindows {
            stub.cornerRadius = 10
            stub.borderWidth = 1
            stage.layer?.addSublayer(stub)
        }
        stage.layer?.addSublayer(menuBar)
        addSubview(stage)

        stage.addSubview(destination)
        stage.addSubview(hud)

        applyStageColors()
        showTarget(target)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override var isFlipped: Bool { false } // y-up, matching ZoneMath's angles

    // MARK: - Style

    func apply(_ style: Style) {
        self.style = style
        hud.apply(style)
        destination.apply(style)
        // A guide that just changed size has a new frame, and the tile it points
        // at may have changed with the trigger distance.
        needsLayout = true
        layoutSubtreeIfNeeded()
        updateDestination()
    }

    /// One set of colors: the settings window is always dark.
    private func applyStageColors() {
        // Over a white document the material alone turns pale grey, and the
        // guide is white-on-dark.
        stage.layer?.backgroundColor = CGColor(gray: 0, alpha: 0.4)
        menuBar.backgroundColor = CGColor(gray: 1, alpha: 0.10)
        for stub in stubWindows {
            stub.backgroundColor = CGColor(gray: 1, alpha: 0.14)
            stub.borderColor = CGColor(gray: 1, alpha: 0.18)
        }
    }

    // MARK: - Layout

    override func layout() {
        super.layout()

        backdrop.frame = bounds
        stage.frame = bounds
        let desktop = visibleFrame

        // The windows are placed against the uncovered desktop, but the second
        // one reaches under the panel so the glass has an edge to refract.
        let stubSize = CGSize(width: desktop.width * 0.62, height: desktop.height * 0.52)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        menuBar.frame = CGRect(x: 0, y: desktop.maxY, width: stage.bounds.width, height: menuBarHeight)
        stubWindows[0].frame = CGRect(x: desktop.width * 0.14, y: desktop.maxY - stubSize.height - desktop.height * 0.12,
                                      width: stubSize.width, height: stubSize.height)
        stubWindows[1].frame = CGRect(x: desktop.width * 0.68, y: desktop.height * 0.14,
                                      width: stubSize.width, height: stubSize.height)
        CATransaction.commit()

        let size = PointerGuideView.preferredSize(for: style)
        hud.frame = NSRect(x: (desktop.midX - size.width / 2).rounded(),
                           y: (desktop.midY - size.height / 2).rounded(),
                           width: size.width, height: size.height)

        updateDestination()
    }

    /// The desktop left uncovered: the preview's stand-in for `visibleFrame`.
    private var visibleFrame: CGRect {
        CGRect(x: 0, y: 0,
               width: max(bounds.width - trailingInset, 1),
               height: max(bounds.height - menuBarHeight, 1))
    }

    private func updateDestination() {
        let rect = target.rect(in: visibleFrame)

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        destination.frame = rect
        destination.isHidden = !style.showPreview
        hud.isHidden = !style.showGuide
        CATransaction.commit()
    }

    // MARK: - Pointer

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let trackingArea { removeTrackingArea(trackingArea) }
        // Only the uncovered desktop: over the panel the pointer is busy with
        // a control, not aiming.
        let area = NSTrackingArea(rect: visibleFrame,
                                  options: [.mouseMoved, .mouseEnteredAndExited, .activeInActiveApp],
                                  owner: self,
                                  userInfo: nil)
        addTrackingArea(area)
        trackingArea = area
    }

    override func mouseEntered(with event: NSEvent) {
        mouseMoved(with: event) // entering already tells us a direction
    }

    override func mouseExited(with event: NSEvent) {
        showTarget(demoTarget ?? Self.restingTarget)
    }

    /// Same two decisions the state machine makes, against the same helpers:
    /// inside the trigger distance means maximize, outside means a direction.
    override func mouseMoved(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        let origin = CGPoint(x: visibleFrame.midX, y: visibleFrame.midY)

        if ZoneMath.isInsideDeadzone(origin: origin, point: point) {
            showTarget(.maximize)
        } else {
            showTarget(.zone(Zone.forDirection(origin: origin, point: point)))
        }
    }

    private func showTarget(_ new: SnapTarget) {
        target = new
        if case .zone(let zone) = new { hud.activeZone = zone } else { hud.activeZone = nil }
        updateDestination()
    }
}
