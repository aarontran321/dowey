//
//  ZoneMath.swift
//  Dowey
//
//  Pure geometry. No AppKit state, no side effects — everything here is a
//  function of its arguments so it can be unit-tested without a running app.
//

import Foundation
import CoreGraphics

enum ZoneMath {

    /// Radius, in screen points, inside which a release means "maximize"
    /// instead of a directional snap.
    ///
    /// Settable because the user can change it, but written from exactly one
    /// place — `Settings.triggerDistance` — so this file keeps no dependency on
    /// UserDefaults and stays testable on its own.
    static let defaultDeadzoneRadius: CGFloat = 20
    static var deadzoneRadius: CGFloat = defaultDeadzoneRadius

    /// Which set of zones the ring offers. Written from exactly one place —
    /// `Settings.eightZones` — for the same reason as `deadzoneRadius`.
    static var layout: ZoneLayout = .six

    /// Squared-distance comparison keeps the hot path (every mouse-moved
    /// event while armed) free of a sqrt.
    static func isInsideDeadzone(origin: CGPoint, point: CGPoint) -> Bool {
        let dx = point.x - origin.x
        let dy = point.y - origin.y
        return (dx * dx + dy * dy) < (deadzoneRadius * deadzoneRadius)
    }

    /// Standard math angle in degrees: 0° = East, increasing counterclockwise.
    ///
    /// Callers must pass points in `NSEvent.mouseLocation` space (bottom-left
    /// origin, y-up). Mixing in a y-down coordinate system here would mirror
    /// every vertical zone, so no flipping happens anywhere in this file.
    static func angleDegrees(from origin: CGPoint, to point: CGPoint) -> CGFloat {
        let radians = atan2(point.y - origin.y, point.x - origin.x)
        return normalizedDegrees(radians * 180 / .pi)
    }

    /// Folds any angle into [0, 360).
    static func normalizedDegrees(_ degrees: CGFloat) -> CGFloat {
        let wrapped = degrees.truncatingRemainder(dividingBy: 360)
        return wrapped < 0 ? wrapped + 360 : wrapped
    }
}

// MARK: - Zones

/// How many directions the ring offers.
///
/// `six` is Dowey's original layout and the default: the eight-zone table buys
/// Top and Bottom by narrowing everything else, so a user who never flicks
/// vertically would pay for zones they do not want with tolerance on the ones
/// they do. `eight` is opt-in from Settings.
enum ZoneLayout: String, CaseIterable {
    case eight, six

    var displayName: String {
        switch self {
        case .eight: return "Eight zones"
        case .six:   return "Six zones"
        }
    }
}

enum Zone: CaseIterable {
    case right
    case topRight
    case top
    case topLeft
    case left
    case bottomLeft
    case bottom
    case bottomRight

    /// Half-open arc `[start, end)` in normalized math degrees.
    typealias Arc = (start: CGFloat, end: CGFloat)

    /// Every zone of `layout`, with its arc, walking counterclockwise from
    /// Right. This is the single source of truth: the lookup and every ring
    /// design read it, so neither can disagree with the other about where a
    /// zone begins, and a zone absent from a layout simply is not in the list.
    ///
    /// The eight-zone widths are deliberately unequal. A blind flick's accuracy
    /// plateaus around ±20°, so the 90° `left` and `right` hold in the six-zone
    /// table was angle held for no return — 50° still hits without looking, and
    /// the harvested degrees pay for `top` and `bottom`. The diagonals keep 45°
    /// because a diagonal is the hardest direction to estimate, and the vertical
    /// halves take 40° rather than the leftovers because a vertical flick is an
    /// arm movement, not a wrist one. Nothing drops below ±20°.
    ///
    /// `right` wraps across 0° in both tables and is stored past 360 so that
    /// every arc has `end > start`; callers compare against the `+360` alias.
    static func arcs(in layout: ZoneLayout) -> [(zone: Zone, arc: Arc)] {
        switch layout {
        case .eight: return eightArcs
        case .six:   return sixArcs
        }
    }

    // Built once. `forAngle` runs on every mouse-moved event outside the
    // deadzone, and a literal in `arcs(in:)` would allocate a fresh array each
    // time; these are shared, so a lookup allocates nothing.
    private static let eightArcs: [(zone: Zone, arc: Arc)] = [
        (.right,       (335, 385)),
        (.topRight,    (25, 70)),
        (.top,         (70, 110)),
        (.topLeft,     (110, 155)),
        (.left,        (155, 205)),
        (.bottomLeft,  (205, 250)),
        (.bottom,      (250, 290)),
        (.bottomRight, (290, 335)),
    ]

    private static let sixArcs: [(zone: Zone, arc: Arc)] = [
        (.right,       (315, 405)),
        (.topRight,    (45, 90)),
        (.topLeft,     (90, 135)),
        (.left,        (135, 225)),
        (.bottomLeft,  (225, 270)),
        (.bottomRight, (270, 315)),
    ]

    /// The live table, for the layout the user has chosen.
    static var activeArcs: [(zone: Zone, arc: Arc)] { arcs(in: ZoneMath.layout) }

    static var active: [Zone] { activeArcs.map(\.zone) }

    var displayName: String {
        switch self {
        case .right:       return "Right"
        case .topRight:    return "Top-Right"
        case .top:         return "Top"
        case .topLeft:     return "Top-Left"
        case .left:        return "Left"
        case .bottomLeft:  return "Bottom-Left"
        case .bottom:      return "Bottom"
        case .bottomRight: return "Bottom-Right"
        }
    }

    /// Maps an angle (any representation — it is normalized first) to a zone.
    ///
    /// The `+360` alias is what lets the wrapping `right` arc be tested by the
    /// same comparison as every other zone.
    static func forAngle(degrees: CGFloat) -> Zone {
        let angle = ZoneMath.normalizedDegrees(degrees)

        for (zone, arc) in activeArcs {
            if (angle >= arc.start && angle < arc.end)
                || (angle + 360 >= arc.start && angle + 360 < arc.end) {
                return zone
            }
        }

        // Unreachable for a normalized angle; `right` is the documented wrap zone.
        return .right
    }

    static func forDirection(origin: CGPoint, point: CGPoint) -> Zone {
        forAngle(degrees: ZoneMath.angleDegrees(from: origin, to: point))
    }

    /// Destination rect in the same (bottom-left origin) space as `visibleFrame`.
    func rect(in visibleFrame: CGRect) -> CGRect {
        let halfWidth = visibleFrame.width / 2
        let halfHeight = visibleFrame.height / 2
        let midX = visibleFrame.minX + halfWidth
        let midY = visibleFrame.minY + halfHeight

        switch self {
        case .right:
            return CGRect(x: midX, y: visibleFrame.minY, width: halfWidth, height: visibleFrame.height)
        case .left:
            return CGRect(x: visibleFrame.minX, y: visibleFrame.minY, width: halfWidth, height: visibleFrame.height)
        case .top:
            return CGRect(x: visibleFrame.minX, y: midY, width: visibleFrame.width, height: halfHeight)
        case .bottom:
            return CGRect(x: visibleFrame.minX, y: visibleFrame.minY, width: visibleFrame.width, height: halfHeight)
        case .topRight:
            return CGRect(x: midX, y: midY, width: halfWidth, height: halfHeight)
        case .topLeft:
            return CGRect(x: visibleFrame.minX, y: midY, width: halfWidth, height: halfHeight)
        case .bottomLeft:
            return CGRect(x: visibleFrame.minX, y: visibleFrame.minY, width: halfWidth, height: halfHeight)
        case .bottomRight:
            return CGRect(x: midX, y: visibleFrame.minY, width: halfWidth, height: halfHeight)
        }
    }
}

// MARK: - Snap target

/// What a committed gesture resolves to. Maximize is deliberately just another
/// target rect, not a separate code path in WindowEngine.
enum SnapTarget: Equatable {
    case zone(Zone)
    case maximize

    func rect(in visibleFrame: CGRect) -> CGRect {
        switch self {
        case .zone(let zone): return zone.rect(in: visibleFrame)
        case .maximize:       return visibleFrame
        }
    }

    var displayName: String {
        switch self {
        case .zone(let zone): return zone.displayName
        case .maximize:       return "Maximize"
        }
    }
}

// MARK: - Corners from two arrows

/// One arrow key's direction, with no AppKit or settings attached.
enum Direction: CaseIterable {
    case up, down, left, right

    var isVertical: Bool { self == .up || self == .down }

    /// The corner two held arrows name, or nil when they do not make one
    /// (the same key twice, or ← with →).
    static func corner(_ a: Direction, _ b: Direction) -> Zone? {
        guard a.isVertical != b.isVertical else { return nil }
        let vertical = a.isVertical ? a : b
        let horizontal = a.isVertical ? b : a
        switch (vertical, horizontal) {
        case (.up, .left):    return .topLeft
        case (.up, .right):   return .topRight
        case (.down, .left):  return .bottomLeft
        case (.down, .right): return .bottomRight
        default:              return nil
        }
    }
}

// MARK: - Window navigation

/// Which window an arrow points at, from the one that has focus.
///
/// Rects are in window-server space — top-left origin, y grows downward —
/// because that is what both `CGWindowListCopyWindowInfo` and the
/// Accessibility API hand back, so nothing is flipped on the way in. In this
/// space `up` means a smaller y.
enum WindowNavigation {

    /// Indices into `candidates`, best first, of the windows lying `direction`
    /// of `current`. Judged by center: a window counts if its center is past
    /// `current`'s along the arrow and no more than twice as far off to the
    /// side as it is ahead (a ~63° cone each way), so → from a top-left window
    /// finds the top-right one before the bottom-right one. Off-axis distance
    /// costs double, which keeps the pick on the row or column you are in.
    /// Windows centered on `current` (stacked exactly behind it) never count.
    static func ranked(from current: CGRect,
                       toward direction: Direction,
                       among candidates: [CGRect]) -> [Int] {
        let scored: [(index: Int, score: CGFloat)] = candidates.enumerated().compactMap { index, rect in
            score(of: rect, from: current, toward: direction).map { (index, $0) }
        }

        // Ties go to the earlier candidate: callers pass windows front to
        // back, so of two equally placed windows the one you can see wins.
        return scored.sorted { ($0.score, $0.index) < ($1.score, $1.index) }.map(\.index)
    }

    /// How far `rect` is from `current` going `direction`, lower is nearer,
    /// or nil when it doesn't lie that way. The one rule behind `ranked`.
    @inline(__always)
    static func score(of rect: CGRect, from current: CGRect, toward direction: Direction) -> CGFloat? {
        let dx = rect.midX - current.midX
        let dy = rect.midY - current.midY
        let ahead: CGFloat
        let aside: CGFloat
        switch direction {
        case .right: ahead = dx;  aside = abs(dy)
        case .left:  ahead = -dx; aside = abs(dy)
        case .down:  ahead = dy;  aside = abs(dx)
        case .up:    ahead = -dy; aside = abs(dx)
        }
        guard ahead > 1, aside <= ahead * 2 else { return nil }
        return ahead + aside * 2
    }
}

// MARK: - Moving to the next display

extension Zone {
    /// The same zone seen from across the edge an arrow pushes through: going
    /// left, a left half lands as the neighbor's right half, so the window
    /// keeps hugging the edge it crossed. Zones on neither side of that edge
    /// stay as they are.
    func mirrored(across direction: Direction) -> Zone {
        if direction.isVertical {
            switch self {
            case .top:         return .bottom
            case .bottom:      return .top
            case .topLeft:     return .bottomLeft
            case .bottomLeft:  return .topLeft
            case .topRight:    return .bottomRight
            case .bottomRight: return .topRight
            default:           return self
            }
        }
        switch self {
        case .left:        return .right
        case .right:       return .left
        case .topLeft:     return .topRight
        case .topRight:    return .topLeft
        case .bottomLeft:  return .bottomRight
        case .bottomRight: return .bottomLeft
        default:           return self
        }
    }
}

extension SnapTarget {
    func mirrored(across direction: Direction) -> SnapTarget {
        guard case .zone(let zone) = self else { return self }
        return .zone(zone.mirrored(across: direction))
    }
}

/// 🌐 + arrow on a window that is already where that arrow puts it pushes the
/// window onto the next display that way. Pressing it again keeps walking:
/// ← on a left half lands on the right half of the display to the left, the
/// next ← takes it to that display's left half, and the one after that on to
/// the next display.
///
/// Everything here is Cocoa space (bottom-left origin, y-up), the same as
/// `NSScreen.frame` and `visibleFrame`.
enum DisplayHop {

    /// How far each edge may be from the zone and still count as "already
    /// there". Generous, because apps with a minimum size or resize steps
    /// (terminals, some editors) never land on a zone exactly.
    static let tolerance: CGFloat = 20

    struct Screen {
        let frame: CGRect
        let visibleFrame: CGRect
    }

    /// Where `window` should go instead of `target` when `direction` was
    /// pressed, or nil to snap as usual: the window isn't at `target` yet, or
    /// there is no display that way.
    static func destination(window: CGRect,
                            target: SnapTarget,
                            toward direction: Direction,
                            screens: [Screen]) -> (screen: Int, target: SnapTarget)? {
        // Cheapest test first: with one display there is nowhere to go.
        guard screens.count > 1 else { return nil }
        let center = CGPoint(x: window.midX, y: window.midY)
        guard let here = screens.firstIndex(where: { $0.frame.contains(center) }),
              window.isWithin(tolerance, of: target.rect(in: screens[here].visibleFrame)) else { return nil }

        guard let next = neighbor(of: here, toward: direction, near: center, screens: screens) else { return nil }
        return (next, target.mirrored(across: direction))
    }

    /// Where the Next Display action sends `window`: straight to the display
    /// that way, in the same place it has here (a left half stays a left
    /// half). A window in no particular place fills the screen. Nil when there
    /// is no display that way.
    static func nextDisplay(window: CGRect,
                            toward direction: Direction,
                            screens: [Screen]) -> (screen: Int, target: SnapTarget)? {
        guard screens.count > 1 else { return nil }
        let center = CGPoint(x: window.midX, y: window.midY)
        guard let here = ScreenLookup.index(of: center, in: screens.map(\.frame)),
              let next = neighbor(of: here, toward: direction, near: center, screens: screens) else { return nil }
        let visible = screens[here].visibleFrame
        let zone = Zone.allCases.first { window.isWithin(tolerance, of: $0.rect(in: visible)) }
        return (next, zone.map(SnapTarget.zone) ?? .maximize)
    }

    /// The display past `here`'s edge in `direction`, or nil. Judged by edges,
    /// not centers: a wide monitor above a laptop is above it however far its
    /// center sits to one side, and never also "to the right". One sharing
    /// part of that edge's span beats one only diagonally that way, then the
    /// smaller gap wins, then the one most in line with `point`.
    private static func neighbor(of here: Int,
                                 toward direction: Direction,
                                 near point: CGPoint,
                                 screens: [Screen]) -> Int? {
        let from = screens[here].frame
        var best: (index: Int, score: (Int, CGFloat, CGFloat))?
        for index in screens.indices where index != here {
            let frame = screens[index].frame
            let gap: CGFloat
            switch direction {
            case .left:  gap = from.minX - frame.maxX
            case .right: gap = frame.minX - from.maxX
            case .up:    gap = frame.minY - from.maxY
            case .down:  gap = from.minY - frame.maxY
            }
            guard gap > -1 else { continue } // a point of slack for rounding
            let overlap: CGFloat, aside: CGFloat
            if direction.isVertical {
                overlap = min(from.maxX, frame.maxX) - max(from.minX, frame.minX)
                aside = max(frame.minX - point.x, 0, point.x - frame.maxX)
            } else {
                overlap = min(from.maxY, frame.maxY) - max(from.minY, frame.minY)
                aside = max(frame.minY - point.y, 0, point.y - frame.maxY)
            }
            let score = (overlap > 0 ? 0 : 1, gap, aside)
            if let best, best.score <= score { continue }
            best = (index, score)
        }
        return best?.index
    }
}

private extension CGRect {
    func isWithin(_ tolerance: CGFloat, of other: CGRect) -> Bool {
        abs(minX - other.minX) <= tolerance && abs(maxX - other.maxX) <= tolerance
            && abs(minY - other.minY) <= tolerance && abs(maxY - other.maxY) <= tolerance
    }
}

// MARK: - Which display a point is on

/// The display a point belongs to, for a gesture or a shortcut to act on.
///
/// `CGRect.contains` leaves out a rect's top and right edges, and
/// `NSEvent.mouseLocation` reports exactly the top edge while the pointer is
/// pushed against the menu bar; a window's center can also sit in the gap
/// between two displays of different sizes. Neither may fall through to
/// "whichever display has the key window", which on a second monitor is the
/// wrong one. Cocoa space, like `NSScreen.frame`.
enum ScreenLookup {

    /// Index into `frames` of the display holding `point`: inside one, else
    /// on an edge of one, else the nearest. Nil only when `frames` is empty.
    static func index(of point: CGPoint, in frames: [CGRect]) -> Int? {
        if let inside = frames.firstIndex(where: { $0.contains(point) }) { return inside }
        var best: (index: Int, distance: CGFloat)?
        for (index, frame) in frames.enumerated() {
            let dx = max(frame.minX - point.x, 0, point.x - frame.maxX)
            let dy = max(frame.minY - point.y, 0, point.y - frame.maxY)
            let distance = dx * dx + dy * dy
            if distance < (best?.distance ?? .infinity) { best = (index, distance) }
        }
        return best?.index
    }
}
