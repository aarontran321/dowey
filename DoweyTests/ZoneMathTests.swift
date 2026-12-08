//
//  ZoneMathTests.swift
//  DoweyTests
//
//  ZoneMath.swift is compiled directly into this bundle (no app host), so the
//  suite runs without launching Dowey or touching any permission.
//

import XCTest
import CoreGraphics

final class ZoneMathTests: XCTestCase {

    // `ZoneMath.layout` is process-wide, so every test states the layout it
    // means rather than inheriting whatever ran before it.
    override func setUp() {
        super.setUp()
        ZoneMath.layout = .eight
    }

    override func tearDown() {
        ZoneMath.layout = .eight
        super.tearDown()
    }

    // MARK: - Boundary angles (§2)

    /// Every boundary is half-open `[start, end)`: the boundary value belongs to
    /// the zone that starts there.
    func testZoneBoundaries() {
        XCTAssertEqual(Zone.forAngle(degrees: 25), .topRight)
        XCTAssertEqual(Zone.forAngle(degrees: 70), .top)
        XCTAssertEqual(Zone.forAngle(degrees: 110), .topLeft)
        XCTAssertEqual(Zone.forAngle(degrees: 155), .left)
        XCTAssertEqual(Zone.forAngle(degrees: 205), .bottomLeft)
        XCTAssertEqual(Zone.forAngle(degrees: 250), .bottom)
        XCTAssertEqual(Zone.forAngle(degrees: 290), .bottomRight)
        XCTAssertEqual(Zone.forAngle(degrees: 335), .right)
    }

    func testJustBelowEachBoundary() {
        let epsilon: CGFloat = 0.001
        XCTAssertEqual(Zone.forAngle(degrees: 25 - epsilon), .right)
        XCTAssertEqual(Zone.forAngle(degrees: 70 - epsilon), .topRight)
        XCTAssertEqual(Zone.forAngle(degrees: 110 - epsilon), .top)
        XCTAssertEqual(Zone.forAngle(degrees: 155 - epsilon), .topLeft)
        XCTAssertEqual(Zone.forAngle(degrees: 205 - epsilon), .left)
        XCTAssertEqual(Zone.forAngle(degrees: 250 - epsilon), .bottomLeft)
        XCTAssertEqual(Zone.forAngle(degrees: 290 - epsilon), .bottom)
        XCTAssertEqual(Zone.forAngle(degrees: 335 - epsilon), .bottomRight)
    }

    func testWraparound() {
        XCTAssertEqual(Zone.forAngle(degrees: 0), .right)
        XCTAssertEqual(Zone.forAngle(degrees: 360), .right)
        XCTAssertEqual(Zone.forAngle(degrees: 359.999), .right)
        XCTAssertEqual(Zone.forAngle(degrees: -25), .right, "-25° is the start of the right zone")
        XCTAssertEqual(Zone.forAngle(degrees: -24.999), .right)
        XCTAssertEqual(Zone.forAngle(degrees: -25.001), .bottomRight)
        XCTAssertEqual(Zone.forAngle(degrees: 720), .right)
        XCTAssertEqual(Zone.forAngle(degrees: -720), .right)
        XCTAssertEqual(Zone.forAngle(degrees: 385), .topRight, "385° normalizes to 25°")
    }

    /// The eight cardinal/diagonal directions a user actually aims at. Each one
    /// must sit in its own zone with room to spare, which is the point of the
    /// unequal arc widths.
    func testTheDirectionsUsersAimAt() {
        XCTAssertEqual(Zone.forAngle(degrees: 0), .right)
        XCTAssertEqual(Zone.forAngle(degrees: 45), .topRight)
        XCTAssertEqual(Zone.forAngle(degrees: 90), .top)
        XCTAssertEqual(Zone.forAngle(degrees: 135), .topLeft)
        XCTAssertEqual(Zone.forAngle(degrees: 180), .left)
        XCTAssertEqual(Zone.forAngle(degrees: 225), .bottomLeft)
        XCTAssertEqual(Zone.forAngle(degrees: 270), .bottom)
        XCTAssertEqual(Zone.forAngle(degrees: 315), .bottomRight)
    }

    /// No zone may be so narrow that a flick cannot land in it. ±20° is the
    /// floor the arc table was designed around.
    func testNoZoneIsNarrowerThanFortyDegrees() {
        for (zone, arc) in Zone.arcs(in: .eight) {
            let width = arc.end - arc.start
            XCTAssertGreaterThanOrEqual(width, 40, "\(zone.displayName) is only \(width)° wide")
        }
    }

    func testNormalizedDegrees() {
        XCTAssertEqual(ZoneMath.normalizedDegrees(0), 0, accuracy: 0.0001)
        XCTAssertEqual(ZoneMath.normalizedDegrees(360), 0, accuracy: 0.0001)
        XCTAssertEqual(ZoneMath.normalizedDegrees(-90), 270, accuracy: 0.0001)
        XCTAssertEqual(ZoneMath.normalizedDegrees(450), 90, accuracy: 0.0001)
        XCTAssertEqual(ZoneMath.normalizedDegrees(-450), 270, accuracy: 0.0001)
    }

    // MARK: - Angle from points (y-up, bottom-left origin)

    func testAngleFromPointsUsesYUpConvention() {
        let origin = CGPoint(x: 100, y: 100)
        XCTAssertEqual(ZoneMath.angleDegrees(from: origin, to: CGPoint(x: 200, y: 100)), 0, accuracy: 0.0001)
        XCTAssertEqual(ZoneMath.angleDegrees(from: origin, to: CGPoint(x: 100, y: 200)), 90, accuracy: 0.0001)
        XCTAssertEqual(ZoneMath.angleDegrees(from: origin, to: CGPoint(x: 0, y: 100)), 180, accuracy: 0.0001)
        XCTAssertEqual(ZoneMath.angleDegrees(from: origin, to: CGPoint(x: 100, y: 0)), 270, accuracy: 0.0001)
    }

    /// Moving up must select an upper zone — the regression test for accidentally
    /// mixing in a y-down (CGEvent-style) coordinate system.
    func testUpwardMovementSelectsTopZones() {
        let origin = CGPoint(x: 500, y: 500)
        XCTAssertEqual(Zone.forDirection(origin: origin, point: CGPoint(x: 560, y: 590)), .topRight)
        XCTAssertEqual(Zone.forDirection(origin: origin, point: CGPoint(x: 440, y: 590)), .topLeft)
        XCTAssertEqual(Zone.forDirection(origin: origin, point: CGPoint(x: 440, y: 410)), .bottomLeft)
        XCTAssertEqual(Zone.forDirection(origin: origin, point: CGPoint(x: 560, y: 410)), .bottomRight)
        XCTAssertEqual(Zone.forDirection(origin: origin, point: CGPoint(x: 500, y: 590)), .top)
        XCTAssertEqual(Zone.forDirection(origin: origin, point: CGPoint(x: 500, y: 410)), .bottom)
    }

    /// With six zones the exact diagonals sat *on* boundaries and resolved by
    /// the half-open rule, which meant a perfect 135° flick snapped Left. The
    /// eight-zone table centers each diagonal in its own 45° arc instead, so
    /// the surprising case is gone. Pinned so it cannot come back.
    func testExactDiagonalsLandInTheirOwnCorners() {
        let origin = CGPoint(x: 500, y: 500)
        XCTAssertEqual(Zone.forDirection(origin: origin, point: CGPoint(x: 560, y: 560)), .topRight,    "45°")
        XCTAssertEqual(Zone.forDirection(origin: origin, point: CGPoint(x: 440, y: 560)), .topLeft,     "135°")
        XCTAssertEqual(Zone.forDirection(origin: origin, point: CGPoint(x: 440, y: 440)), .bottomLeft,  "225°")
        XCTAssertEqual(Zone.forDirection(origin: origin, point: CGPoint(x: 560, y: 440)), .bottomRight, "315°")
    }

    // MARK: - Deadzone

    func testDeadzone() {
        let origin = CGPoint(x: 10, y: 10)
        XCTAssertTrue(ZoneMath.isInsideDeadzone(origin: origin, point: origin))
        XCTAssertTrue(ZoneMath.isInsideDeadzone(origin: origin, point: CGPoint(x: 29, y: 10)))
        XCTAssertFalse(ZoneMath.isInsideDeadzone(origin: origin, point: CGPoint(x: 30, y: 10)),
                       "exactly 20pt away is outside the deadzone")
        XCTAssertFalse(ZoneMath.isInsideDeadzone(origin: origin, point: CGPoint(x: 10, y: 40)))
        // 3-4-5 triangle: 25pt away.
        XCTAssertFalse(ZoneMath.isInsideDeadzone(origin: origin, point: CGPoint(x: 25, y: 30)))
        // 12-16 triangle: 20pt away exactly.
        XCTAssertFalse(ZoneMath.isInsideDeadzone(origin: origin, point: CGPoint(x: 22, y: 26)))
    }

    // MARK: - Destination rects (§2/§3)

    /// A 1000x800 visible frame offset to +100/+50, i.e. a secondary screen with
    /// a menu bar and Dock carved out, to catch any hardcoded origin assumption.
    private let visible = CGRect(x: 100, y: 50, width: 1000, height: 800)

    func testHalfAndQuarterRects() {
        XCTAssertEqual(Zone.left.rect(in: visible), CGRect(x: 100, y: 50, width: 500, height: 800))
        XCTAssertEqual(Zone.right.rect(in: visible), CGRect(x: 600, y: 50, width: 500, height: 800))
        XCTAssertEqual(Zone.top.rect(in: visible), CGRect(x: 100, y: 450, width: 1000, height: 400))
        XCTAssertEqual(Zone.bottom.rect(in: visible), CGRect(x: 100, y: 50, width: 1000, height: 400))
        XCTAssertEqual(Zone.topLeft.rect(in: visible), CGRect(x: 100, y: 450, width: 500, height: 400))
        XCTAssertEqual(Zone.topRight.rect(in: visible), CGRect(x: 600, y: 450, width: 500, height: 400))
        XCTAssertEqual(Zone.bottomLeft.rect(in: visible), CGRect(x: 100, y: 50, width: 500, height: 400))
        XCTAssertEqual(Zone.bottomRight.rect(in: visible), CGRect(x: 600, y: 50, width: 500, height: 400))
    }

    func testMaximizeFillsVisibleFrame() {
        XCTAssertEqual(SnapTarget.maximize.rect(in: visible), visible)
    }

    func testZonesTileTheScreenWithoutOverlap() {
        let sideHalves = [Zone.left, .right].map { $0.rect(in: visible) }
        XCTAssertEqual(sideHalves[0].union(sideHalves[1]), visible)
        XCTAssertTrue(sideHalves[0].intersection(sideHalves[1]).isEmpty)

        let stackedHalves = [Zone.top, .bottom].map { $0.rect(in: visible) }
        XCTAssertEqual(stackedHalves[0].union(stackedHalves[1]), visible)
        XCTAssertTrue(stackedHalves[0].intersection(stackedHalves[1]).isEmpty)

        let quarters = [Zone.topLeft, .topRight, .bottomLeft, .bottomRight].map { $0.rect(in: visible) }
        XCTAssertEqual(quarters.reduce(CGRect.null) { $0.union($1) }, visible)
        for (index, rect) in quarters.enumerated() {
            for other in quarters[(index + 1)...] {
                XCTAssertTrue(rect.intersection(other).isEmpty)
            }
        }
    }

    func testEveryZoneStaysWithinVisibleFrame() {
        for zone in Zone.allCases {
            XCTAssertTrue(visible.contains(zone.rect(in: visible)), "\(zone.displayName) escaped the visible frame")
        }
    }

    // MARK: - Arc table (§4 draws straight off this)

    /// Both layouts must tile the circle exactly: no gap a flick could fall
    /// into, no overlap where two zones would claim the same angle.
    func testEveryLayoutTilesTheCircleWithoutGapOrOverlap() {
        for layout in ZoneLayout.allCases {
            let table = Zone.arcs(in: layout)
            var total: CGFloat = 0
            for (zone, arc) in table {
                XCTAssertGreaterThan(arc.end, arc.start,
                                     "\(zone.displayName) arc must be forward-ordered in \(layout)")
                total += arc.end - arc.start
            }
            XCTAssertEqual(total, 360, accuracy: 0.0001, "\(layout) does not cover the circle")

            // Each arc must start where the previous one ended, modulo the wrap.
            for index in 1..<table.count {
                XCTAssertEqual(table[index].arc.end.truncatingRemainder(dividingBy: 360),
                               ZoneMath.normalizedDegrees(table[(index + 1) % table.count].arc.start),
                               accuracy: 0.0001,
                               "\(layout) has a seam after \(table[index].zone.displayName)")
            }
        }
    }

    func testEveryDegreeMapsToAZoneWhoseArcContainsIt() {
        let table = Dictionary(uniqueKeysWithValues: Zone.activeArcs.map { ($0.zone, $0.arc) })
        for degree in stride(from: CGFloat(0), to: 360, by: 0.5) {
            let zone = Zone.forAngle(degrees: degree)
            guard let arc = table[zone] else {
                return XCTFail("\(degree)° mapped to \(zone.displayName), which is not in the layout")
            }
            // `right` wraps, so compare against both the raw angle and its
            // +360 alias.
            let inRange = (degree >= arc.start && degree < arc.end)
                || (degree + 360 >= arc.start && degree + 360 < arc.end)
            XCTAssertTrue(inRange, "\(degree)° mapped to \(zone.displayName), whose arc is \(arc)")
        }
    }

    // MARK: - Six-zone layout

    /// The original table, and the default layout ("Eight zones" switched off).
    func testSixZoneLayoutRestoresTheOriginalBoundaries() {
        ZoneMath.layout = .six

        XCTAssertEqual(Zone.active.count, 6)
        XCTAssertFalse(Zone.active.contains(.top))
        XCTAssertFalse(Zone.active.contains(.bottom))

        XCTAssertEqual(Zone.forAngle(degrees: 0), .right)
        XCTAssertEqual(Zone.forAngle(degrees: 45), .topRight)
        XCTAssertEqual(Zone.forAngle(degrees: 90), .topLeft, "90° is a boundary, not Top")
        XCTAssertEqual(Zone.forAngle(degrees: 135), .left)
        XCTAssertEqual(Zone.forAngle(degrees: 270), .bottomRight)
        XCTAssertEqual(Zone.forAngle(degrees: 315), .right)
        XCTAssertEqual(Zone.forAngle(degrees: -45), .right)
    }

    /// A straight-up flick has nowhere vertical to go in the six-zone layout,
    /// so it must resolve to a quarter rather than to nothing.
    func testStraightUpAndDownStillResolveInSixZoneLayout() {
        ZoneMath.layout = .six
        let origin = CGPoint(x: 500, y: 500)
        XCTAssertEqual(Zone.forDirection(origin: origin, point: CGPoint(x: 500, y: 600)), .topLeft)
        XCTAssertEqual(Zone.forDirection(origin: origin, point: CGPoint(x: 500, y: 400)), .bottomRight)
    }

    func testEveryDegreeMapsToAZoneInBothLayouts() {
        for layout in ZoneLayout.allCases {
            ZoneMath.layout = layout
            let expected = Set(Zone.arcs(in: layout).map(\.zone))
            for degree in stride(from: CGFloat(0), to: 360, by: 0.5) {
                XCTAssertTrue(expected.contains(Zone.forAngle(degrees: degree)),
                              "\(degree)° escaped the \(layout) layout")
            }
        }
    }

    // MARK: - Corners from two arrows

    func testTwoArrowsMakeEachCornerInEitherOrder() {
        let cases: [(Direction, Direction, Zone)] = [
            (.up, .left, .topLeft), (.up, .right, .topRight),
            (.down, .left, .bottomLeft), (.down, .right, .bottomRight),
        ]
        for (a, b, corner) in cases {
            XCTAssertEqual(Direction.corner(a, b), corner)
            XCTAssertEqual(Direction.corner(b, a), corner)
        }
    }

    func testOpposingOrRepeatedArrowsMakeNoCorner() {
        XCTAssertNil(Direction.corner(.left, .right))
        XCTAssertNil(Direction.corner(.up, .down))
        XCTAssertNil(Direction.corner(.up, .up))
    }

    // MARK: - Window navigation

    // A 2×2 grid of quarter windows on a 1000×800 screen, in y-down space.
    private let topLeft = CGRect(x: 0, y: 0, width: 500, height: 400)
    private let topRight = CGRect(x: 500, y: 0, width: 500, height: 400)
    private let bottomLeft = CGRect(x: 0, y: 400, width: 500, height: 400)
    private let bottomRight = CGRect(x: 500, y: 400, width: 500, height: 400)

    func testArrowStaysOnTheRowOrColumn() {
        let grid = [topRight, bottomRight, bottomLeft]
        XCTAssertEqual(WindowNavigation.ranked(from: topLeft, toward: .right, among: grid).first, 0)
        XCTAssertEqual(WindowNavigation.ranked(from: topLeft, toward: .down, among: grid).first, 2)
    }

    func testUpMeansSmallerY() {
        let ranked = WindowNavigation.ranked(from: bottomLeft, toward: .up, among: [topLeft, bottomRight])
        XCTAssertEqual(ranked, [0])
    }

    func testNothingBehindOrFarOffAxis() {
        XCTAssertEqual(WindowNavigation.ranked(from: topRight, toward: .right, among: [topLeft, bottomLeft]), [])
        // Straight below, a hair to the right: not "right".
        let below = CGRect(x: 10, y: 600, width: 500, height: 400)
        XCTAssertEqual(WindowNavigation.ranked(from: topLeft, toward: .right, among: [below]), [])
    }

    func testStackedWindowIsNeverAPick() {
        XCTAssertEqual(WindowNavigation.ranked(from: topLeft, toward: .left, among: [topLeft]), [])
    }

    func testNearestWinsAndTiesGoToTheFrontWindow() {
        let near = CGRect(x: 500, y: 0, width: 300, height: 400)
        let far = CGRect(x: 900, y: 0, width: 300, height: 400)
        XCTAssertEqual(WindowNavigation.ranked(from: topLeft, toward: .right, among: [far, near]), [1, 0])
        XCTAssertEqual(WindowNavigation.ranked(from: topLeft, toward: .right, among: [near, near]), [0, 1])
    }

    // MARK: - Moving to the next display

    // Two 1000×800 displays side by side, Cocoa space, with a 25-point menu
    // bar on each. A third sits above the left one.
    private let leftScreen = DisplayHop.Screen(frame: CGRect(x: 0, y: 0, width: 1000, height: 800),
                                               visibleFrame: CGRect(x: 0, y: 0, width: 1000, height: 775))
    private let rightScreen = DisplayHop.Screen(frame: CGRect(x: 1000, y: 0, width: 1000, height: 800),
                                                visibleFrame: CGRect(x: 1000, y: 0, width: 1000, height: 775))
    private let upperScreen = DisplayHop.Screen(frame: CGRect(x: 0, y: 800, width: 1000, height: 800),
                                                visibleFrame: CGRect(x: 0, y: 800, width: 1000, height: 775))

    func testPushingPastTheEdgeLandsOnTheNeighborsFacingHalf() {
        let leftHalfOfRight = Zone.left.rect(in: rightScreen.visibleFrame)
        let hop = DisplayHop.destination(window: leftHalfOfRight, target: .zone(.left), toward: .left,
                                         screens: [leftScreen, rightScreen])
        XCTAssertEqual(hop?.screen, 0)
        XCTAssertEqual(hop?.target, .zone(.right))
    }

    func testAWindowNotThereYetJustSnaps() {
        let rightHalf = Zone.right.rect(in: rightScreen.visibleFrame)
        XCTAssertNil(DisplayHop.destination(window: rightHalf, target: .zone(.left), toward: .left,
                                            screens: [leftScreen, rightScreen]))
    }

    func testNoDisplayThatWayMeansNoHop() {
        let rightHalf = Zone.right.rect(in: rightScreen.visibleFrame)
        XCTAssertNil(DisplayHop.destination(window: rightHalf, target: .zone(.right), toward: .right,
                                            screens: [leftScreen, rightScreen]))
        let single = Zone.left.rect(in: leftScreen.visibleFrame)
        XCTAssertNil(DisplayHop.destination(window: single, target: .zone(.left), toward: .left,
                                            screens: [leftScreen]))
    }

    func testUpMeansTheDisplayAboveAndMaximizeStaysMaximize() {
        let hop = DisplayHop.destination(window: leftScreen.visibleFrame, target: .maximize, toward: .up,
                                         screens: [leftScreen, rightScreen, upperScreen])
        XCTAssertEqual(hop?.screen, 2)
        XCTAssertEqual(hop?.target, .maximize)
    }

    func testAWindowThatCouldNotFitTheZoneExactlyStillHops() {
        // A terminal a few points short of the half, from its resize steps.
        var nearly = Zone.left.rect(in: rightScreen.visibleFrame)
        nearly.size.width -= 7
        nearly.origin.y += 9
        nearly.size.height -= 9
        XCTAssertEqual(DisplayHop.destination(window: nearly, target: .zone(.left), toward: .left,
                                              screens: [leftScreen, rightScreen])?.screen, 0)
    }

    func testEveryDirectionReachesItsNeighborAndOnlyIts() {
        func screen(_ x: CGFloat, _ y: CGFloat) -> DisplayHop.Screen {
            let frame = CGRect(x: x, y: y, width: 1000, height: 800)
            return DisplayHop.Screen(frame: frame, visibleFrame: frame)
        }
        let middle = screen(0, 0)
        let around: [(Direction, DisplayHop.Screen)] = [
            (.left, screen(-1000, 0)), (.right, screen(1000, 0)), (.up, screen(0, 800)), (.down, screen(0, -800)),
        ]
        let all = [middle] + around.map(\.1)
        for (index, (direction, only)) in around.enumerated() {
            XCTAssertEqual(DisplayHop.nextDisplay(window: middle.frame, toward: direction, screens: all)?.screen, index + 1)
            for other in Direction.allCases {
                let hop = DisplayHop.destination(window: middle.frame, target: .maximize, toward: other,
                                                 screens: [middle, only])
                XCTAssertEqual(hop?.screen, other == direction ? 1 : nil, "\(other) with a display \(direction)")
            }
        }
    }

    /// Flush left under an ultrawide, whose center is far off to the right.
    func testAWideDisplayAboveIsAboveAndNotToTheRight() {
        let laptop = CGRect(x: 0, y: 0, width: 1512, height: 982)
        let wide = CGRect(x: 0, y: 982, width: 5120, height: 1440)
        let screens = [laptop, wide].map { DisplayHop.Screen(frame: $0, visibleFrame: $0) }
        XCTAssertEqual(DisplayHop.destination(window: laptop, target: .maximize, toward: .up, screens: screens)?.screen, 1)
        XCTAssertNil(DisplayHop.destination(window: Zone.right.rect(in: laptop), target: .zone(.right),
                                            toward: .right, screens: screens))
        XCTAssertEqual(DisplayHop.nextDisplay(window: wide, toward: .down, screens: screens)?.screen, 0)
    }

    /// Two displays over one: the window goes to the one it is under.
    func testOfTwoDisplaysAboveTheOneInLineWins() {
        let base = CGRect(x: 0, y: 0, width: 2000, height: 800)
        let frames = [base, CGRect(x: 0, y: 800, width: 1000, height: 800), CGRect(x: 1000, y: 800, width: 1000, height: 800)]
        let screens = frames.map { DisplayHop.Screen(frame: $0, visibleFrame: $0) }
        XCTAssertEqual(DisplayHop.nextDisplay(window: Zone.left.rect(in: base), toward: .up, screens: screens)?.screen, 1)
        XCTAssertEqual(DisplayHop.nextDisplay(window: Zone.right.rect(in: base), toward: .up, screens: screens)?.screen, 2)
    }

    func testNextDisplayKeepsTheWindowsPlace() {
        let screens = [leftScreen, upperScreen]
        for zone in Zone.allCases {
            let hop = DisplayHop.nextDisplay(window: zone.rect(in: upperScreen.visibleFrame), toward: .down, screens: screens)
            XCTAssertEqual(hop?.screen, 0)
            XCTAssertEqual(hop?.target, .zone(zone))
        }
        let loose = CGRect(x: 200, y: 1000, width: 300, height: 300)
        XCTAssertEqual(DisplayHop.nextDisplay(window: loose, toward: .down, screens: screens)?.target, .maximize)
        // Nothing below: the key is left to the app as Page Down.
        XCTAssertNil(DisplayHop.nextDisplay(window: leftScreen.visibleFrame, toward: .down, screens: screens))
        XCTAssertNil(DisplayHop.nextDisplay(window: loose, toward: .down, screens: [upperScreen]))
    }

    func testMirroringFlipsOnlyAcrossTheCrossedEdge() {
        XCTAssertEqual(Zone.topLeft.mirrored(across: .left), .topRight)
        XCTAssertEqual(Zone.topLeft.mirrored(across: .up), .bottomLeft)
        XCTAssertEqual(Zone.top.mirrored(across: .right), .top)
        XCTAssertEqual(Zone.left.mirrored(across: .down), .left)
        for zone in Zone.allCases {
            for direction in Direction.allCases {
                XCTAssertEqual(zone.mirrored(across: direction).mirrored(across: direction), zone)
            }
        }
    }

    // MARK: - Which display a point is on

    /// A laptop with a taller external display to its right, tops not aligned.
    private let laptop = CGRect(x: 0, y: 0, width: 1512, height: 982)
    private let external = CGRect(x: 1512, y: -200, width: 2560, height: 1440)

    func testScreenLookupInside() {
        let frames = [laptop, external]
        XCTAssertEqual(ScreenLookup.index(of: CGPoint(x: 700, y: 500), in: frames), 0)
        XCTAssertEqual(ScreenLookup.index(of: CGPoint(x: 2000, y: 1000), in: frames), 1)
    }

    /// `NSEvent.mouseLocation` reports y == maxY with the pointer pushed into
    /// the menu bar. That is still this display, not the other one.
    func testScreenLookupTopAndRightEdges() {
        let frames = [external, laptop] // key-window display listed first
        XCTAssertEqual(ScreenLookup.index(of: CGPoint(x: 700, y: laptop.maxY), in: frames), 1)
        XCTAssertEqual(ScreenLookup.index(of: CGPoint(x: external.maxX, y: 300), in: frames), 0)
    }

    /// A window centered in the gap above the shorter display goes to the
    /// display it is nearest.
    func testScreenLookupBetweenDisplays() {
        let frames = [laptop, external]
        XCTAssertEqual(ScreenLookup.index(of: CGPoint(x: 1300, y: 1100), in: frames), 0)
        XCTAssertEqual(ScreenLookup.index(of: CGPoint(x: 1600, y: 1300), in: frames), 1)
    }

    func testScreenLookupNoDisplays() {
        XCTAssertNil(ScreenLookup.index(of: .zero, in: []))
    }
}
