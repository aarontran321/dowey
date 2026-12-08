//
//  GuideGeometry.swift
//  Dowey
//
//  The screen map's shapes, as plain CoreGraphics. Kept apart from the view so
//  the test bundle can check every size, corner setting and layout without
//  AppKit: whatever the sliders say, the lit tile has to stay inside the
//  outline, and the outline inside the view.
//

import CoreGraphics

enum GuideGeometry {

    /// Room around the map for the outline's stroke, its shadow and
    /// antialiasing bleed.
    static let padding: CGFloat = 8
    /// 16:10, the shape of most Mac displays.
    static let aspect: CGFloat = 0.625
    static let outlineWidth: CGFloat = 2
    /// Blur of the dark edge under the outline. Must stay inside `padding`.
    static let outlineShadowRadius: CGFloat = 1.5
    /// Distance from the map's edge to a lit tile: the outline's width plus a
    /// half-point gap, so the tile never touches the line.
    static let tileInset: CGFloat = 2.5
    /// A tile's own corners, as a share of the map's: softer than the
    /// outline, so the lit part reads as a piece of the screen.
    static let tileCornerShare: CGFloat = 0.6

    /// The map's own size, before padding. `guideSize` is half its width
    /// in the old ring's units, kept so existing settings carry over.
    static func mapSize(guideSize: CGFloat) -> CGSize {
        let width = (max(guideSize, 1) * 2.4).rounded()
        return CGSize(width: width, height: (width * aspect).rounded())
    }

    static func viewSize(guideSize: CGFloat) -> CGSize {
        let map = mapSize(guideSize: guideSize)
        return CGSize(width: map.width + padding * 2, height: map.height + padding * 2)
    }

    /// The miniature display, centered in `bounds`.
    static func screen(in bounds: CGRect, guideSize: CGFloat) -> CGRect {
        let size = mapSize(guideSize: guideSize)
        return CGRect(x: bounds.midX - size.width / 2, y: bounds.midY - size.height / 2,
                      width: size.width, height: size.height)
    }

    /// The largest radius a rounded rect of this size can take. `CGPath`
    /// requires `2 * radius <= side`; past that the shape stops being the one
    /// asked for.
    static func fittingRadius(_ radius: CGFloat, in rect: CGRect) -> CGFloat {
        let limit = max(min(rect.width, rect.height) / 2, 0)
        return min(max(radius, 0), limit)
    }

    /// The outline's centerline: the screen inset by half the stroke, with the
    /// user's corner radius capped to fit. At the smallest size and the
    /// roundest corners the map becomes a stadium, never something stranger.
    static func outline(screen: CGRect, corners: CGFloat) -> (rect: CGRect, radius: CGFloat) {
        let rect = screen.insetBy(dx: outlineWidth / 2, dy: outlineWidth / 2)
        return (rect, fittingRadius(corners, in: rect))
    }

    static func outlinePath(screen: CGRect, corners: CGFloat) -> CGPath {
        let (rect, radius) = outline(screen: screen, corners: corners)
        return CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
    }

    /// Everything a lit tile may cover: inside the outline's inner edge by the
    /// tile gap, with corners concentric with the outline's so the gap is even
    /// all the way round the curve.
    static func interior(screen: CGRect, corners: CGFloat) -> (rect: CGRect, radius: CGFloat) {
        let outline = outline(screen: screen, corners: corners)
        let rect = screen.insetBy(dx: tileInset, dy: tileInset)
        let concentric = outline.radius - (tileInset - outlineWidth / 2)
        return (rect, fittingRadius(concentric, in: rect))
    }

    static func interiorPath(screen: CGRect, corners: CGFloat) -> CGPath {
        let (rect, radius) = interior(screen: screen, corners: corners)
        return CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
    }

    /// The lit shape for a target rect (a zone of `screen`, or all of it).
    ///
    /// Its inner corners take the softer tile radius; its outer corners are
    /// cut by the interior, so a corner tile follows the outline's curve
    /// instead of poking through it however small the map or round the corners.
    static func tilePath(for target: CGRect, screen: CGRect, corners: CGFloat) -> CGPath {
        let tile = target.insetBy(dx: tileInset, dy: tileInset)
        let radius = fittingRadius(corners * tileCornerShare, in: tile)
        let rounded = CGPath(roundedRect: tile, cornerWidth: radius, cornerHeight: radius, transform: nil)
        return rounded.intersection(interiorPath(screen: screen, corners: corners))
    }
}
