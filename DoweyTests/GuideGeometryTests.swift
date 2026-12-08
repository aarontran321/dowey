//
//  GuideGeometryTests.swift
//  DoweyTests
//
//  The screen map's shapes across the whole range of the Size and Corners
//  sliders. The lit tile must never cross the outline — the bug this guards
//  against was a small, round map whose corner tile poked out past the curve.
//

import XCTest
import CoreGraphics

final class GuideGeometryTests: XCTestCase {

    // The ends of the sliders in Settings.Range, plus the default and a few
    // between. Kept literal: the test bundle compiles without Settings.swift.
    private let sizes: [CGFloat] = [32, 33, 40, 52, 64, 84]
    private let cornerSettings: [CGFloat] = [0, 2, 4, 7, 10, 13, 16]

    override func tearDown() {
        ZoneMath.layout = .eight
        super.tearDown()
    }

    private func screen(_ size: CGFloat) -> CGRect {
        let bounds = CGRect(origin: .zero, size: GuideGeometry.viewSize(guideSize: size))
        return GuideGeometry.screen(in: bounds, guideSize: size)
    }

    /// The inner edge of the outline's stroke: what a lit tile may not cross.
    private func innerEdge(screen: CGRect, corners: CGFloat) -> CGPath {
        let outline = GuideGeometry.outline(screen: screen, corners: corners)
        let inset = GuideGeometry.outlineWidth / 2
        let rect = outline.rect.insetBy(dx: inset, dy: inset)
        let radius = max(outline.radius - inset, 0)
        return CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
    }

    private func targets(_ layout: ZoneLayout) -> [SnapTarget] {
        ZoneMath.layout = layout
        return Zone.active.map { .zone($0) } + [.maximize]
    }

    // MARK: - Containment

    /// Every lit tile, for every size, corner setting and layout, stays inside
    /// the outline's inner edge. Sampled densely where it can go wrong: the
    /// four corners, out to past the largest radius.
    func testTilesNeverCrossTheOutline() {
        let step: CGFloat = 0.25
        for layout in [ZoneLayout.eight, .six] {
            for size in sizes {
                let screen = screen(size)
                for corners in cornerSettings {
                    let edge = innerEdge(screen: screen, corners: corners)
                    let reach = corners + GuideGeometry.tileInset + 2
                    for target in targets(layout) {
                        let tile = GuideGeometry.tilePath(for: target.rect(in: screen), screen: screen, corners: corners)
                        var escaped: CGPoint?
                        for (cx, dx) in [(screen.minX, 1 as CGFloat), (screen.maxX, -1)] {
                            for (cy, dy) in [(screen.minY, 1 as CGFloat), (screen.maxY, -1)] {
                                var i: CGFloat = 0
                                while i <= reach, escaped == nil {
                                    var j: CGFloat = 0
                                    while j <= reach {
                                        let p = CGPoint(x: cx + dx * i, y: cy + dy * j)
                                        if tile.contains(p), !edge.contains(p) { escaped = p; break }
                                        j += step
                                    }
                                    i += step
                                }
                            }
                        }
                        XCTAssertNil(escaped, "\(layout) size \(size) corners \(corners) \(target): tile crosses the outline at \(escaped.map { "\($0)" } ?? "")")
                    }
                }
            }
        }
    }

    /// Away from the corners the tile keeps its gap from every edge.
    func testTileBoundsStayInsideTheInterior() {
        for layout in [ZoneLayout.eight, .six] {
            for size in sizes {
                let screen = screen(size)
                for corners in cornerSettings {
                    let interior = GuideGeometry.interior(screen: screen, corners: corners).rect
                    for target in targets(layout) {
                        let box = GuideGeometry.tilePath(for: target.rect(in: screen), screen: screen, corners: corners).boundingBox
                        XCTAssertTrue(interior.insetBy(dx: -0.01, dy: -0.01).contains(box),
                                      "\(layout) size \(size) corners \(corners) \(target): \(box) outside \(interior)")
                    }
                }
            }
        }
    }

    /// The lit tile is clipped, never lost: at the smallest map and roundest
    /// corners a quarter still spans at least 95% of its share of the screen
    /// each way, and never more.
    func testTilesKeepTheirShape() {
        for layout in [ZoneLayout.eight, .six] {
            for size in sizes {
                let screen = screen(size)
                for corners in cornerSettings {
                    for target in targets(layout) {
                        let zone = target.rect(in: screen).insetBy(dx: GuideGeometry.tileInset, dy: GuideGeometry.tileInset)
                        let box = GuideGeometry.tilePath(for: target.rect(in: screen), screen: screen, corners: corners).boundingBox
                        let label = "\(layout) size \(size) corners \(corners) \(target)"
                        XCTAssertGreaterThanOrEqual(box.width, zone.width * 0.95, label)
                        XCTAssertGreaterThanOrEqual(box.height, zone.height * 0.95, label)
                        XCTAssertLessThanOrEqual(box.width, zone.width + 0.01, label)
                        XCTAssertLessThanOrEqual(box.height, zone.height + 0.01, label)
                    }
                }
            }
        }
    }

    // MARK: - Outline

    func testOutlineRadiusFitsTheMap() {
        for size in sizes {
            let screen = screen(size)
            for corners in cornerSettings + [40, 200, -5] {
                let outline = GuideGeometry.outline(screen: screen, corners: corners)
                XCTAssertGreaterThanOrEqual(outline.radius, 0)
                XCTAssertLessThanOrEqual(outline.radius * 2, min(outline.rect.width, outline.rect.height) + 0.001)
            }
        }
    }

    /// The stroke and the dark edge under it fit in the view's padding, so
    /// the overlay window never cuts off the glow at any size.
    func testOutlineAndShadowFitInTheView() {
        let reach = GuideGeometry.outlineWidth / 2 + GuideGeometry.outlineShadowRadius * 2
        XCTAssertLessThanOrEqual(reach, GuideGeometry.padding)
        for size in sizes {
            let bounds = CGRect(origin: .zero, size: GuideGeometry.viewSize(guideSize: size))
            let screen = GuideGeometry.screen(in: bounds, guideSize: size)
            XCTAssertTrue(bounds.contains(screen.insetBy(dx: -reach, dy: -reach)), "size \(size)")
        }
    }

    /// The map grows and shrinks with the slider and stays 16:10.
    func testMapSizeTracksTheSlider() {
        var last: CGFloat = 0
        for size in stride(from: CGFloat(32), through: 84, by: 1) {
            let map = GuideGeometry.mapSize(guideSize: size)
            XCTAssertGreaterThanOrEqual(map.width, last)
            XCTAssertEqual(map.height / map.width, GuideGeometry.aspect, accuracy: 0.02)
            last = map.width
        }
    }

    func testRadiusFitting() {
        let rect = CGRect(x: 0, y: 0, width: 30, height: 10)
        XCTAssertEqual(GuideGeometry.fittingRadius(3, in: rect), 3)
        XCTAssertEqual(GuideGeometry.fittingRadius(9, in: rect), 5)
        XCTAssertEqual(GuideGeometry.fittingRadius(-1, in: rect), 0)
    }
}
