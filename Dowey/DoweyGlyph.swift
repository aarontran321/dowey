//
//  DoweyGlyph.swift
//  Dowey
//
//  Dowey's mark: a screen with its left half lifted off it. It is the same
//  picture the pointer guide draws while 🌐 is held — the destination raised
//  out of the screen — so the menu bar button and the app icon are the
//  product's own feedback rather than a separate illustration.
//
//  Self-contained on purpose: `Tools/GenerateAppIcon.swift` compiles this file
//  directly to render the asset catalog, so the icon art has one definition and
//  no build-time dependency on the rest of the app.
//

import AppKit

enum DoweyGlyph {

    /// Menu bar button. A template image, so macOS inverts it for dark menu bars
    /// and dims it while the menu is open — the same treatment Apple's own
    /// status items get.
    static func statusItem(size: CGFloat = 16) -> NSImage {
        let image = NSImage(size: NSSize(width: size, height: size), flipped: false) { _ in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            let line = size * 0.09
            let screen = CGRect(x: size * 0.20, y: size * 0.12, width: size * 0.76, height: size * 0.58)
            let screenRadius = size * 0.12

            context.setStrokeColor(NSColor.black.cgColor)
            context.setLineWidth(line)
            context.addPath(CGPath(roundedRect: screen.insetBy(dx: line / 2, dy: line / 2),
                                   cornerWidth: screenRadius, cornerHeight: screenRadius, transform: nil))
            context.strokePath()

            // The left half, raised up and to the left so it overlaps the
            // screen's edge, with a cut of clear space around it so the two
            // shapes never merge at 16 pt.
            let half = CGRect(x: size * 0.12, y: size * 0.30, width: size * 0.36, height: size * 0.52)
            let halfRadius = size * 0.07
            let cut = line * 1.0

            context.setBlendMode(.clear)
            context.addPath(CGPath(roundedRect: half.insetBy(dx: -cut, dy: -cut),
                                   cornerWidth: halfRadius + cut, cornerHeight: halfRadius + cut, transform: nil))
            context.fillPath()
            context.setBlendMode(.normal)
            context.setFillColor(NSColor.black.cgColor)
            context.addPath(CGPath(roundedRect: half, cornerWidth: halfRadius, cornerHeight: halfRadius, transform: nil))
            context.fillPath()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "Dowey"
        return image
    }

    /// App icon artwork for a square canvas of `side` points: a dark squircle
    /// holding a screen whose left half is lifted off it in blue, drawn to
    /// Apple's 824-in-1024 icon grid.
    ///
    /// Flat: three solid colors, with no gradients, shadows or highlights. The
    /// half is set apart from the screen by a cut of the plate's own color, the
    /// same device the menu bar glyph uses.
    static func drawAppIcon(side: CGFloat) {
        guard let context = NSGraphicsContext.current?.cgContext else { return }

        // Laid out on the 1024 grid, y-up.
        let unit = side / 1024
        func rounded(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, radius: CGFloat) -> CGPath {
            CGPath(roundedRect: CGRect(x: x * unit, y: y * unit, width: width * unit, height: height * unit),
                   cornerWidth: radius * unit, cornerHeight: radius * unit, transform: nil)
        }

        let plate = NSColor(srgbRed: 0.137, green: 0.137, blue: 0.149, alpha: 1).cgColor
        let blue = NSColor(srgbRed: 0.184, green: 0.482, blue: 1, alpha: 1).cgColor

        context.setFillColor(plate)
        context.addPath(rounded(100, 100, 824, 824, radius: 186))
        context.fillPath()

        // The screen.
        context.setStrokeColor(NSColor.white.cgColor)
        context.setLineWidth(22 * unit)
        context.addPath(rounded(262, 298, 548, 382, radius: 40))
        context.strokePath()

        // The left half, up and to the left, with its cut around it.
        context.setFillColor(plate)
        context.addPath(rounded(196, 398, 290, 352, radius: 44))
        context.fillPath()
        context.setFillColor(blue)
        context.addPath(rounded(218, 420, 246, 308, radius: 30))
        context.fillPath()
    }
}
