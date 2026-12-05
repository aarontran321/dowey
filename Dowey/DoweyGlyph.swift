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
    /// holding a screen whose left half floats above it in blue, drawn to
    /// Apple's 824-in-1024 icon grid.
    static func drawAppIcon(side: CGFloat) {
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        let space = CGColorSpaceCreateDeviceRGB()

        let canvas = CGRect(x: 0, y: 0, width: side, height: side)
        let shape = canvas.insetBy(dx: side * 0.0977, dy: side * 0.0977)
        let cornerRadius = side * 0.1811
        let squircle = CGPath(roundedRect: shape, cornerWidth: cornerRadius,
                              cornerHeight: cornerRadius, transform: nil)

        // Shadow under the plate, the way macOS icons sit on the Dock.
        context.saveGState()
        context.setShadow(offset: CGSize(width: 0, height: -side * 0.012), blur: side * 0.03,
                          color: NSColor.black.withAlphaComponent(0.28).cgColor)
        context.addPath(squircle)
        context.setFillColor(NSColor.black.cgColor)
        context.fillPath()
        context.restoreGState()

        // Plate: near-black, a touch lighter at the top.
        context.saveGState()
        context.addPath(squircle)
        context.clip()
        let plateTop = NSColor(srgbRed: 0.20, green: 0.21, blue: 0.24, alpha: 1).cgColor
        let plateBottom = NSColor(srgbRed: 0.09, green: 0.10, blue: 0.11, alpha: 1).cgColor
        if let gradient = CGGradient(colorsSpace: space, colors: [plateTop, plateBottom] as CFArray, locations: [0, 1]) {
            context.drawLinearGradient(gradient, start: CGPoint(x: shape.midX, y: shape.maxY),
                                       end: CGPoint(x: shape.midX, y: shape.minY), options: [])
        }
        context.restoreGState()

        context.saveGState()
        context.addPath(squircle)
        context.setLineWidth(side * 0.004)
        context.setStrokeColor(NSColor.white.withAlphaComponent(0.16).cgColor)
        context.strokePath()
        context.restoreGState()

        // The screen: a glass panel with a menu bar and a faint seam down the
        // middle where the halves meet.
        let screen = CGRect(x: side * 0.235, y: side * 0.285, width: side * 0.56, height: side * 0.39)
        let screenRadius = side * 0.035
        let screenPath = CGPath(roundedRect: screen, cornerWidth: screenRadius,
                                cornerHeight: screenRadius, transform: nil)

        context.saveGState()
        context.addPath(screenPath)
        context.setFillColor(NSColor.white.withAlphaComponent(0.07).cgColor)
        context.fillPath()
        context.addPath(screenPath)
        context.clip()
        context.setFillColor(NSColor.white.withAlphaComponent(0.12).cgColor)
        context.fill(CGRect(x: screen.minX, y: screen.maxY - side * 0.034, width: screen.width, height: side * 0.034))
        context.restoreGState()

        context.saveGState()
        context.addPath(screenPath)
        context.setLineWidth(side * 0.012)
        context.setStrokeColor(NSColor.white.withAlphaComponent(0.82).cgColor)
        context.strokePath()
        context.setLineWidth(side * 0.004)
        context.setStrokeColor(NSColor.white.withAlphaComponent(0.22).cgColor)
        context.setLineDash(phase: 0, lengths: [side * 0.012, side * 0.014])
        context.move(to: CGPoint(x: screen.midX, y: screen.minY + side * 0.03))
        context.addLine(to: CGPoint(x: screen.midX, y: screen.maxY - side * 0.06))
        context.strokePath()
        context.restoreGState()

        // The left half, lifted off the screen: up and to the left, casting a
        // soft shadow back onto it.
        let inset = side * 0.022
        let half = CGRect(x: screen.minX + inset, y: screen.minY + inset,
                          width: screen.width / 2 - inset * 1.5,
                          height: screen.height - side * 0.034 - inset * 2)
            .offsetBy(dx: -side * 0.05, dy: side * 0.06)
        let halfRadius = side * 0.03
        let halfPath = CGPath(roundedRect: half, cornerWidth: halfRadius, cornerHeight: halfRadius, transform: nil)

        context.saveGState()
        context.setShadow(offset: CGSize(width: side * 0.018, height: -side * 0.03), blur: side * 0.045,
                          color: NSColor.black.withAlphaComponent(0.6).cgColor)
        context.addPath(halfPath)
        context.setFillColor(NSColor.black.cgColor)
        context.fillPath()
        context.restoreGState()

        context.saveGState()
        context.addPath(halfPath)
        context.clip()
        let blueTop = NSColor(srgbRed: 0.35, green: 0.62, blue: 1.00, alpha: 1).cgColor
        let blueBottom = NSColor(srgbRed: 0.10, green: 0.38, blue: 0.92, alpha: 1).cgColor
        if let gradient = CGGradient(colorsSpace: space, colors: [blueTop, blueBottom] as CFArray, locations: [0, 1]) {
            context.drawLinearGradient(gradient, start: CGPoint(x: half.midX, y: half.maxY),
                                       end: CGPoint(x: half.midX, y: half.minY), options: [])
        }
        context.restoreGState()

        context.saveGState()
        context.addPath(halfPath)
        context.setLineWidth(side * 0.006)
        context.setStrokeColor(NSColor.white.withAlphaComponent(0.55).cgColor)
        context.strokePath()
        context.restoreGState()
    }
}
