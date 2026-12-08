//
//  GlobeShortcuts.swift
//  Dowey
//
//  Globe + arrow keys. Unlike the gesture, this has to *consume* what it
//  handles: Globe + arrow is Home / End / Page Up / Page Down to every app, so
//  an observe-only monitor would snap the window and scroll the document under
//  it. That takes a CGEventTap, the one place Dowey sits in the keystroke
//  path, so it sits there only while Globe is held. At rest a second tap sees
//  modifier changes and nothing else; typing never reaches Dowey at all.
//

import AppKit
import CoreGraphics

final class GlobeShortcuts {

    private static let globeKeyCode: CGKeyCode = 63

    /// Arrow keys, plus the codes an Apple keyboard sends *instead* of them
    /// while Globe is held: the fn layer is applied in the keyboard driver, so
    /// on a MacBook Globe + ← arrives as Home, never as ←.
    private static let arrowForKeyCode: [Int64: ArrowKey] = [
        126: .up,    116: .up,     // ↑, Page Up
        123: .left,  115: .left,   // ←, Home
        124: .right, 119: .right,  // →, End
        125: .down,  121: .down,   // ↓, Page Down
    ]

    /// Modifiers that make a press someone else's shortcut. Globe + Shift + ←
    /// is "select to start of line" and stays that way.
    private static let otherModifiers: CGEventFlags = [.maskCommand, .maskAlternate, .maskControl, .maskShift]

    /// Always installed: sees modifier changes only, never ordinary typing.
    /// Its one job is to switch `keyTap` on the moment Globe goes down.
    private var trigger: Tap?

    /// Key-down / key-up. Installed with the trigger but *enabled* only while
    /// Globe is held (or a swallowed key is still waiting for its key-up), so
    /// the rest of the time no keystroke on the system passes through Dowey.
    ///
    /// Taps on one event stream run in order, and the trigger enables this
    /// one from inside its own callback, before it returns — so the first
    /// arrow after Globe is always seen. No race with a separate monitor.
    private var keyTap: Tap?

    /// Key codes whose key-down was eaten, so their key-up (and any repeats)
    /// are eaten too — even if Globe is let go first. An app that sees a
    /// key-up with no key-down is at best confused.
    private var swallowed: Set<Int64> = []

    private var globeDown = false

    /// Arrows down right now with Globe and no other modifier, handled or
    /// not, by key code. Two of them at right angles make a corner.
    private var heldArrows: [Int64: Direction] = [:]

    /// Where the window was before the arrow still held pushed it to another
    /// display. If a second arrow makes that press a corner, the corner goes
    /// on the display the window started on.
    private var pushedFrom: CGPoint?

    /// The current window's frame as last outlined in this Globe hold, Cocoa
    /// space. Lets the key tap tell whether there is a display to push to
    /// without asking the app, which could hang and hold up the keystroke.
    private var outlined: CGRect?

    /// The window picked with 🌐 + ⌘ + arrow during this Globe hold. Snaps
    /// act on it rather than asking which window is focused: activation is
    /// asynchronous, and an arrow pressed a moment after the pick could
    /// otherwise reach the window that had focus before it.
    private var selected: AXUIElement?

    /// The app that owns the window picked last, until it has been told the
    /// modifiers are up. Picking focuses an app while ⌘ (and Globe) are still
    /// held; it reads them as down when it activates, and because activation
    /// is asynchronous the release can reach the app that was in front
    /// before. An app that shows ⌘ hints (Claude's ⌘-number chat list, say)
    /// then waits for a ⌘ release that never comes.
    private var pickedPid: pid_t?

    /// An arrow has picked or snapped during this Globe hold. The outline
    /// goes up with its Pick / Move pill as Globe goes down, and the pill
    /// shows only until then. Reset on Globe *down*, not up,
    /// so a snap that lands after the release doesn't bring the pill back.
    private var actedThisHold = false

    /// Called before the keyboard acts — a snap, a pick, or entering Pick —
    /// so the gesture steps aside: Globe is already down, so its guide is on
    /// screen and would otherwise maximize on release.
    var willAct: (() -> Void)?

    /// ⌘ as of the last modifier change. With Globe down it switches between
    /// Pick (held) and Move (let go).
    private var commandDown = false

    /// What the window outline is showing, or nil when there is none.
    private var mode: KeyboardMode?
    private let overlay = KeyboardModeOverlay()

    /// Takes the outline down if Globe's release is ever missed. Runs only
    /// while an outline is up.
    private var releaseWatchdog: Timer?

    /// Watches a snapped window that hasn't reached its new frame yet, for
    /// at most a few tenths of a second. See `outlineWhenLanded`.
    private var landingTimer: Timer?

    /// Globe went down (true) or up (false). While this tap is running it is
    /// the gesture's trigger too, so a modifier change on the system wakes
    /// Dowey once rather than once per listener. Delivered on a later
    /// main-queue turn: the tap returns at once and no modifier waits on the
    /// guide being drawn.
    var globeChanged: ((Bool) -> Void)?

    var isRunning: Bool { trigger != nil && keyTap != nil }

    // MARK: - Lifecycle

    /// Fails quietly without Accessibility; call again once it is granted.
    func start() {
        guard !isRunning else { return }
        stop()

        let context = Unmanaged.passUnretained(self).toOpaque()
        guard let trigger = Tap(mask: CGEventMask(1 << CGEventType.flagsChanged.rawValue),
                                callback: globeTriggerCallback, context: context),
              let keyTap = Tap(mask: CGEventMask(1 << CGEventType.keyDown.rawValue)
                                   | CGEventMask(1 << CGEventType.keyUp.rawValue),
                               callback: globeShortcutsCallback, context: context) else {
            NSLog("Dowey: could not install the keyboard shortcut tap — Accessibility not granted?")
            return
        }

        self.trigger = trigger
        self.keyTap = keyTap
        // Globe may already be down if this runs mid-press.
        globeDown = CGEventSource.keyState(.combinedSessionState, key: Self.globeKeyCode)
        trigger.setEnabled(true)
        updateKeyTap()
    }

    func stop() {
        trigger?.invalidate()
        keyTap?.invalidate()
        trigger = nil
        keyTap = nil
        swallowed.removeAll()
        heldArrows.removeAll()
        pushedFrom = nil
        outlined = nil
        selected = nil
        pickedPid = nil
        landingTimer?.invalidate()
        landingTimer = nil
        globeDown = false
        endKeyboardMode()
    }

    private func updateKeyTap() {
        keyTap?.setEnabled(globeDown || !swallowed.isEmpty)
    }

    // MARK: - Events

    fileprivate func handleTrigger(_ type: CGEventType, _ event: CGEvent) {
        switch type {
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            trigger?.setEnabled(true)
        case .flagsChanged:
            let command = event.flags.contains(.maskCommand)
            if command != commandDown {
                commandDown = command
                if !command { resyncPickedApp() }
                if globeDown {
                    DispatchQueue.main.async { [weak self] in self?.commandChanged(command) }
                }
            }
            guard event.getIntegerValueField(.keyboardEventKeycode) == Int64(Self.globeKeyCode) else { return }
            // Down iff the fn flag survives the event.
            // Forwarded even when it repeats what was last seen: a release the
            // system swallowed must not make the next press look like a repeat.
            // The gesture ignores a down while armed and an up while idle.
            let isDown = event.flags.contains(.maskSecondaryFn)
            globeDown = isDown
            if let globeChanged {
                DispatchQueue.main.async { globeChanged(isDown) }
            }
            // Each Globe hold starts fresh: held arrows whose key-up was
            // missed, and the window picked last time, belong to the last one.
            heldArrows.removeAll()
            pushedFrom = nil
            outlined = nil
            selected = nil
            if isDown { actedThisHold = false }
            if !isDown { resyncPickedApp() }
            updateKeyTap()
            DispatchQueue.main.async { [weak self] in
                // Globe pressed with ⌘ already down goes straight into Pick;
                // otherwise the focused window is outlined in Move with its
                // pill, as a reminder until the first arrow. No `willAct`:
                // nothing has happened yet, and Globe alone still belongs to
                // the gesture.
                if isDown, command { self?.commandChanged(true) }
                if isDown, !command { self?.presentOnCurrentWindow(.move) }
                if !isDown { self?.endKeyboardMode() }
            }
        default:
            break
        }
    }

    /// Returns nil to swallow the event.
    fileprivate func handle(_ type: CGEventType, _ event: CGEvent) -> CGEvent? {
        switch type {
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            // The system switches a slow tap off; put it back the way it
            // should be rather than unconditionally on.
            updateKeyTap()
            return event

        case .keyUp:
            let code = event.getIntegerValueField(.keyboardEventKeycode)
            heldArrows.removeValue(forKey: code)
            guard swallowed.remove(code) != nil else { return event }
            updateKeyTap()
            return nil

        case .keyDown:
            let code = event.getIntegerValueField(.keyboardEventKeycode)
            if swallowed.contains(code) { return nil } // auto-repeat of a handled press

            guard let arrow = Self.arrowForKeyCode[code],
                  // Arrow events carry the fn flag whether or not Globe is
                  // held, so the flag proves nothing — ask the hardware.
                  CGEventSource.keyState(.combinedSessionState, key: Self.globeKeyCode) else {
                return event
            }
            let settings = Settings.shared
            let modifiers = event.flags.intersection(Self.otherModifiers)

            // 🌐 + ⌘ + arrow: focus the next window that way.
            if modifiers == .maskCommand {
                guard settings.windowSelection else { return event }
                swallowed.insert(code)
                // Off the tap's callback, like a snap: the window list and
                // the AX lookups would hold every keystroke on the system.
                DispatchQueue.main.async { [weak self] in self?.select(toward: arrow.direction) }
                return nil
            }
            guard modifiers.isEmpty else { return event }

            // A second arrow at right angles to one already held: the corner
            // between them. Works in either order, and whether or not the
            // first arrow had anything assigned.
            let partner = heldArrows.first { $0.key != code && Direction.corner($0.value, arrow.direction) != nil }
            heldArrows[code] = arrow.direction
            if settings.cornerChords, let partner,
               let corner = Direction.corner(partner.value, arrow.direction) {
                swallowed.insert(code)
                DispatchQueue.main.async { [weak self] in self?.snap(to: .zone(corner)) }
                return nil
            }

            pushedFrom = nil

            let action = settings.shortcut(for: arrow)
            if action == .nextDisplay {
                guard let outlined,
                      DisplayHop.nextDisplay(window: outlined, toward: arrow.direction, screens: Self.screens()) != nil
                else { return event }
                swallowed.insert(code)
                DispatchQueue.main.async { [weak self] in self?.pushToNextDisplay(arrow.direction) }
                return nil
            }
            guard let target = action.target else { return event }
            swallowed.insert(code)
            // Off the tap's callback: the AX calls can take up to a second on
            // a hung app, and every keystroke on the system waits for this
            // function to return.
            DispatchQueue.main.async { [weak self] in self?.snap(to: target, pushing: arrow.direction) }
            return nil

        default:
            return event
        }
    }

    /// `direction` is the single arrow pressed, if that's what this is. When
    /// the window is already at `target`, it moves on to the next display
    /// that way instead (see `DisplayHop`). Corners never do.
    private func snap(to target: SnapTarget, pushing direction: Direction? = nil) {
        willAct?()
        actedThisHold = true
        // The window's own screen, not the cursor's: a keyboard shortcut has
        // no pointer in it, and the window changes displays only when pushed.
        // Looked up once and handed to the engine, which would otherwise ask
        // the app for its focused window a second time.
        let window = selected ?? WindowEngine.focusedWindow()
        let frame = window.flatMap(WindowEngine.frame(of:)).map(WindowEngine.cocoaToAccessibility)
        var target = target
        var anchor = frame.map { CGPoint(x: $0.midX, y: $0.midY) } ?? NSEvent.mouseLocation
        if direction == nil, let pushedFrom { anchor = pushedFrom }
        // Skipped outright on a single display, which is most Macs most of the time.
        if let direction, let frame, NSScreen.screens.count > 1 {
            let screens = Self.screens()
            if let hop = DisplayHop.destination(window: frame, target: target, toward: direction, screens: screens) {
                pushedFrom = anchor
                target = hop.target
                let destination = screens[hop.screen].frame
                anchor = CGPoint(x: destination.midX, y: destination.midY)
            }
        }
        place(window, at: target, on: anchor)
    }

    /// The Next Display action: no second press needed. The window's frame is
    /// read again, since the outline can trail a window that is still moving.
    private func pushToNextDisplay(_ direction: Direction) {
        guard let window = selected ?? WindowEngine.focusedWindow(),
              let frame = WindowEngine.frame(of: window).map(WindowEngine.cocoaToAccessibility) else { return }
        let screens = Self.screens()
        guard let hop = DisplayHop.nextDisplay(window: frame, toward: direction, screens: screens) else { return }
        willAct?()
        actedThisHold = true
        pushedFrom = CGPoint(x: frame.midX, y: frame.midY)
        let destination = screens[hop.screen].frame
        place(window, at: hop.target, on: CGPoint(x: destination.midX, y: destination.midY))
    }

    private static func screens() -> [DisplayHop.Screen] {
        NSScreen.screens.map { DisplayHop.Screen(frame: $0.frame, visibleFrame: $0.visibleFrame) }
    }

    /// Snaps `window` to `target` on the display holding `anchor`, then
    /// outlines it there.
    private func place(_ window: AXUIElement?, at target: SnapTarget, on anchor: CGPoint) {
        WindowEngine.snap(target, at: anchor, window: window) { [weak self] result in
            switch result {
            case .success(let frame):
                if let window {
                    self?.outlineWhenLanded(window, toward: frame)
                } else {
                    self?.present(.move, cocoaFrame: frame)
                }
            case .failure(let error):
                NSLog("Dowey: shortcut to \(target.displayName) failed — \(error.description)")
            }
        }
    }
}

// MARK: - Picking a window

extension GlobeShortcuts {

    /// How many of the best-placed windows to try before giving up. A listed
    /// window with no AX twin (a helper app's backdrop, say) is skipped, but
    /// each try is an AX round trip, so the search stops somewhere.
    private static let selectionAttempts = 6

    /// Focuses the nearest window `direction` of the current one — the one
    /// picked last in this hold, else the focused window, else the pointer —
    /// and outlines it. Beeps when there is nothing that way.
    fileprivate func select(toward direction: Direction) {
        willAct?()
        actedThisHold = true
        let current: CGRect
        if let window = selected ?? WindowEngine.focusedWindow(), let frame = WindowEngine.frame(of: window) {
            current = frame
        } else {
            current = WindowEngine.cocoaToAccessibility(CGRect(origin: NSEvent.mouseLocation, size: .zero))
        }

        let listed = WindowEngine.listedWindows()
        let ranked = WindowNavigation.ranked(from: current, toward: direction, among: listed.map(\.frame))
        for index in ranked.prefix(Self.selectionAttempts) {
            guard let window = WindowEngine.element(for: listed[index]) else { continue }
            WindowEngine.focus(window)
            selected = window
            var pid: pid_t = 0
            if AXUIElementGetPid(window, &pid) == .success { pickedPid = pid }
            present(.pick, cocoaFrame: WindowEngine.cocoaToAccessibility(listed[index].frame))
            return
        }
        NSSound.beep()
    }

    // MARK: Pick and Move

    /// ⌘ went down or up while Globe is held. Down shows Pick on the window
    /// that would be picked from; up turns whatever is outlined into Move.
    fileprivate func commandChanged(_ down: Bool) {
        guard globeDown, Settings.shared.windowSelection else { return }
        if down {
            willAct?()
            presentOnCurrentWindow(.pick)
        } else if mode == .pick {
            presentOnCurrentWindow(.move)
        }
    }

    private func presentOnCurrentWindow(_ mode: KeyboardMode) {
        guard let window = selected ?? WindowEngine.focusedWindow(),
              let frame = WindowEngine.frame(of: window) else {
            self.mode = mode
            return
        }
        present(mode, cocoaFrame: WindowEngine.cocoaToAccessibility(frame))
    }

    /// Outlines `cocoaFrame` in `mode`'s style. If Globe is already up — a
    /// snap that landed after the release — it shows briefly and fades.
    fileprivate func present(_ mode: KeyboardMode, cocoaFrame: CGRect) {
        self.mode = mode
        outlined = cocoaFrame
        overlay.show(mode, on: cocoaFrame, showsLabel: !actedThisHold, briefly: !globeDown)
        guard globeDown, releaseWatchdog == nil else { return }
        let watchdog = Timer(timeInterval: 0.2, repeats: true) { [weak self] _ in
            if !CGEventSource.keyState(.combinedSessionState, key: GlobeShortcuts.globeKeyCode) {
                self?.endKeyboardMode()
            }
        }
        watchdog.tolerance = 0.05
        RunLoop.main.add(watchdog, forMode: .common)
        releaseWatchdog = watchdog
    }

    /// Moves the outline to `window` once the window is really there.
    ///
    /// Most apps apply a new frame before the AX call returns, so the first
    /// read already matches and the outline moves on the same turn. Chromium
    /// and Electron apps apply it a few frames later; until then the outline
    /// stays on the window where it still is, and follows the moment it
    /// lands. An app that won't take the requested size (a minimum height,
    /// resize steps) is outlined where it settled instead.
    fileprivate func outlineWhenLanded(_ window: AXUIElement, toward destination: CGRect) {
        landingTimer?.invalidate()
        landingTimer = nil

        // AX space to Cocoa: the flip is its own inverse.
        let current = { WindowEngine.frame(of: window).map(WindowEngine.cocoaToAccessibility) }
        if let now = current(), now.isClose(to: destination) {
            present(.move, cocoaFrame: now)
            return
        }

        let start = CACurrentMediaTime()
        var last: CGRect?
        var unchanged = 0
        let timer = Timer(timeInterval: 1.0 / 60, repeats: true) { [weak self] timer in
            let now = current()
            let elapsed = CACurrentMediaTime() - start
            if let now, now == last { unchanged += 1 } else { unchanged = 0 }
            last = now
            let landed = now?.isClose(to: destination) ?? false
            // Still for ~50 ms, after giving a slow app time to start moving.
            let settled = unchanged >= 3 && elapsed > 0.12
            guard landed || settled || elapsed > 0.4 else { return }
            timer.invalidate()
            guard let self else { return }
            self.landingTimer = nil
            self.present(.move, cocoaFrame: now ?? destination)
        }
        timer.tolerance = 0.004
        RunLoop.main.add(timer, forMode: .common)
        landingTimer = timer
    }

    /// Sends the picked app one modifier change carrying the keyboard's real
    /// state, so a ⌘ (or Globe) it saw go down is seen to come back up. A
    /// beat late, so it lands after the activation the pick started.
    fileprivate func resyncPickedApp() {
        guard let pid = pickedPid else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
            guard let self, self.pickedPid == pid else { return }
            let flags = CGEventSource.flagsState(.combinedSessionState)
            // ⌘ pressed again in the meantime: its own release will follow.
            guard !flags.contains(.maskCommand) else { return }
            if !flags.contains(.maskSecondaryFn) { self.pickedPid = nil }
            guard let event = CGEvent(keyboardEventSource: nil, virtualKey: 55, keyDown: false) else { return }
            event.type = .flagsChanged
            event.flags = flags
            event.postToPid(pid)
        }
    }

    fileprivate func endKeyboardMode() {
        releaseWatchdog?.invalidate()
        releaseWatchdog = nil
        mode = nil
        overlay.hide()
    }
}

private extension CGRect {
    /// Within a couple of points: apps round frames to whole points.
    func isClose(to other: CGRect) -> Bool {
        abs(minX - other.minX) < 2 && abs(minY - other.minY) < 2
            && abs(width - other.width) < 2 && abs(height - other.height) < 2
    }
}

private extension ArrowKey {
    var direction: Direction {
        switch self {
        case .up:    return .up
        case .down:  return .down
        case .left:  return .left
        case .right: return .right
        }
    }
}

/// One session event tap and its run-loop source, created disabled.
private final class Tap {

    private let port: CFMachPort
    private let source: CFRunLoopSource

    init?(mask: CGEventMask, callback: CGEventTapCallBack, context: UnsafeMutableRawPointer) {
        guard let port = CGEvent.tapCreate(tap: .cgSessionEventTap,
                                           place: .headInsertEventTap,
                                           options: .defaultTap,
                                           eventsOfInterest: mask,
                                           callback: callback,
                                           userInfo: context) else { return nil }
        CGEvent.tapEnable(tap: port, enable: false)
        self.port = port
        source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, port, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
    }

    /// Asks the tap itself rather than a cached flag, so a tap the system
    /// switched off behind our back is noticed and put right.
    func setEnabled(_ on: Bool) {
        guard CGEvent.tapIsEnabled(tap: port) != on else { return }
        CGEvent.tapEnable(tap: port, enable: on)
    }

    func invalidate() {
        CGEvent.tapEnable(tap: port, enable: false)
        CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        CFMachPortInvalidate(port)
    }
}

private func globeTriggerCallback(proxy: CGEventTapProxy,
                                  type: CGEventType,
                                  event: CGEvent,
                                  userInfo: UnsafeMutableRawPointer?) -> Unmanaged<CGEvent>? {
    if let userInfo {
        Unmanaged<GlobeShortcuts>.fromOpaque(userInfo).takeUnretainedValue().handleTrigger(type, event)
    }
    // Never consumes: modifier changes always reach their apps.
    return Unmanaged.passUnretained(event)
}

private func globeShortcutsCallback(proxy: CGEventTapProxy,
                                    type: CGEventType,
                                    event: CGEvent,
                                    userInfo: UnsafeMutableRawPointer?) -> Unmanaged<CGEvent>? {
    guard let userInfo else { return Unmanaged.passUnretained(event) }
    let shortcuts = Unmanaged<GlobeShortcuts>.fromOpaque(userInfo).takeUnretainedValue()
    return shortcuts.handle(type, event).map { Unmanaged.passUnretained($0) }
}
