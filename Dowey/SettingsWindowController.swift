//
//  SettingsWindowController.swift
//  Dowey
//
//  The window around SettingsView: always dark, with a transparent titlebar so
//  the preview runs edge to edge. Built on demand and torn down again on close, so an app that
//  is not being configured owns no window and none of SwiftUI's machinery.
//  Dowey is in the Dock and the app switcher only while this window is open.
//

import AppKit
import SwiftUI

final class SettingsWindowController: NSWindowController, NSWindowDelegate {

    static let shared = SettingsWindowController()

    private static let defaultContentSize = NSSize(width: 900, height: 640)

    private init() {
        super.init(window: nil)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    /// `.regular` is what puts Dowey in the Dock and ⌘-Tab, so a buried window
    /// can be found again. It comes before the activate so that Dowey's menus
    /// are in the menu bar when it becomes frontmost. The activate is needed
    /// because a menu bar app is never frontmost on its own.
    func show() {
        if NSApp.mainMenu == nil { NSApp.mainMenu = Self.makeMainMenu() }
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        if window == nil { window = makeWindow() }
        if window?.isMiniaturized == true { window?.deminiaturize(nil) }
        window?.makeKeyAndOrderFront(nil)
        Updater.shared.checkIfDue()
    }

    /// Closing frees the window and the whole SwiftUI hierarchy under it.
    ///
    /// This recovers a few MB, not the ~27 MB that opening Settings costs.
    /// Most of that is SwiftUI initializing itself, which stays up for the life
    /// of the process, and freed pages the allocator keeps rather than returns.
    /// `malloc_zone_pressure_relief` was measured here and made no difference,
    /// so it is deliberately absent. What this does buy is correct ownership:
    /// no retained view hierarchy, tracking area or store observer belonging to
    /// a window the user has dismissed.
    ///
    /// The release is deferred one turn of the run loop so the window is not
    /// deallocated mid-close. If Settings was reopened in that turn, the window
    /// is in use again and both it and the Dock icon stay.
    func windowWillClose(_ notification: Notification) {
        Settings.shared.dismissWelcome()
        DispatchQueue.main.async { [weak self] in
            guard let self, self.window?.isVisible != true else { return }
            self.window?.delegate = nil
            self.window = nil
            NSApp.setActivationPolicy(.accessory)
        }
    }

    /// The menus macOS shows while Dowey is in the Dock, and what makes ⌘W, ⌘M,
    /// ⌘H and ⌘Q work. Built the first time Settings opens.
    private static func makeMainMenu() -> NSMenu {
        let app = NSMenu(title: "Dowey")
        app.addItem(withTitle: "About Dowey", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        app.addItem(.separator())
        app.addItem(withTitle: "Hide Dowey", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        let hideOthers = app.addItem(withTitle: "Hide Others", action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "h")
        hideOthers.keyEquivalentModifierMask = [.command, .option]
        app.addItem(withTitle: "Show All", action: #selector(NSApplication.unhideAllApplications(_:)), keyEquivalent: "")
        app.addItem(.separator())
        app.addItem(withTitle: "Quit Dowey", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")

        let window = NSMenu(title: "Window")
        window.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        window.addItem(withTitle: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        window.addItem(withTitle: "Zoom", action: #selector(NSWindow.performZoom(_:)), keyEquivalent: "")

        let main = NSMenu()
        for menu in [app, window] {
            let item = NSMenuItem(title: menu.title, action: nil, keyEquivalent: "")
            item.submenu = menu
            main.addItem(item)
        }
        return main
    }

    private func makeWindow() -> NSWindow {
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: Self.defaultContentSize),
                              styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                              backing: .buffered,
                              defer: false)
        window.title = "Dowey"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        // Dark in both system themes: the guide is white-on-dark, and the glass
        // is tuned to the dark desktop behind it.
        window.appearance = NSAppearance(named: .darkAqua)
        // Empty on purpose. A unified toolbar is what gives the window the
        // taller titlebar and the rounder corners the glass is fitted to.
        window.toolbar = NSToolbar(identifier: "DoweySettings")
        window.toolbarStyle = .unified
        window.titlebarSeparatorStyle = .none
        // The preview's backdrop blurs what is behind the window, so the window
        // must not paint anything of its own underneath it.
        window.isOpaque = false
        window.backgroundColor = .clear
        // Off, so a drag that just misses a slider does not move the window.
        // The titlebar still drags it.
        window.isMovableByWindowBackground = false
        // The live preview tracks the pointer, and mouse-moved events are only
        // delivered to a window that asks for them.
        window.acceptsMouseMovedEvents = true
        window.contentMinSize = NSSize(width: 780, height: 480)
        // ARC owns the window now that the controller drops it on close; the
        // AppKit-era auto-release on close would free it a second time.
        window.isReleasedWhenClosed = false

        let host = NSHostingView(rootView: SettingsView(settings: .shared))
        // Without this the hosting view publishes its SwiftUI content size as
        // constraints on the window, and the window obeys them: the form's
        // natural height once grew the window taller than a laptop screen. The
        // window owns its size; the panel scrolls.
        host.sizingOptions = []

        window.contentView = host

        window.center()
        // Restores the size and position from the last visit, which is what
        // makes tearing the window down invisible to the user.
        // Renamed whenever the layout changes size, so a frame saved for the old
        // one is not restored around the new.
        window.setFrameAutosaveName("DoweySettingsGlass")
        // A frame saved by a build that let the hosting view dictate the size
        // can be taller than the display; AppKit restores it verbatim, so an
        // upgrade would inherit an unusable window. Trimming such a frame to
        // fit would leave it filling the screen edge to edge, so a frame that
        // does not fit is discarded for the default size instead.
        if let screen = window.screen ?? NSScreen.main,
           !screen.visibleFrame.contains(window.frame) {
            window.setContentSize(Self.defaultContentSize)
            window.center()
        }
        window.delegate = self

        return window
    }
}
