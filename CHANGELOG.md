# Changelog

All notable changes to Dowey are documented here. Versions follow
[Semantic Versioning](https://semver.org): `MAJOR.MINOR.PATCH`. From 1.0.0 on,
the public shape — the gesture, the zone layouts, and the names and meanings
of the settings — is stable: a breaking change to any of them takes a major
bump.

## [Unreleased]

### Added
- **Install with one command.** Paste the `curl` line from the README into
  Terminal and Dowey is installed and opened, without the macOS block a browser
  download gets. The script refuses a download that isn't signed by Dowey's
  developer.

## [1.6.7] — 2026-12-08

### Added
- **A welcome on first launch.** Settings opens by itself the first time, with a
  short note on where Dowey lives and how to snap a window. Updating from an
  earlier version doesn't show it.

### Changed
- **A new Settings window in Liquid Glass.** The live preview now fills the
  window, with the settings and tabs floating over it as glass. Every Look
  setting fits without scrolling. The window is dark and takes its color from
  whatever is behind it, your wallpaper included. Before
  macOS 26 the same layout uses the standard frosted material.
- **Pointing at a shortcut shows where it sends the window**, on the preview.
- **Dowey is in the Dock and ⌘-Tab while Settings is open**, so you can get back
  to the window if it ends up behind others. Closing it makes Dowey menu bar
  only again.
- **A smaller app.** Settings uses the system's own switches and sliders instead
  of hand-drawn ones.

## [1.6.6] — 2026-12-08

### Added
- **🌐 + ↓ moves a window to the display below.** ↑ could already push a
  window to a display above, but nothing brought it back. The window keeps its
  place (a left half stays a left half). With no display below, 🌐 + ↓ is still
  Page Down. It's a new action, **Next Display**, that any arrow can use.

### Changed
- **A flat app icon.** Same picture, now three solid colors with no gradients,
  shadows or highlights.

### Fixed
- **The next display is judged by edges, not centers.** A wide monitor above a
  laptop could count as being to its right or left.
- **A corner lands on the display you started on** even if the first of its two
  arrows had already pushed the window to another one.
- **Snapping with the pointer against the menu bar uses that display**, rather
  than whichever one has the active window.
- **The lit part of the screen map stays inside its outline** at small sizes
  with round corners.
- **No more gap down the middle of the Look tab.** The desktop showed through a
  thin line between the two columns.

## [1.6.5] — 2026-12-05

### Changed
- **The ring is gone: Dowey shows a screen map.** Holding 🌐 now shows a
  small outline of your screen at the pointer, with the part the window will
  fill lit in your color. It's the only design: Segments, Halo, Dots and the
  ring's Thickness setting are removed. Color, size, trigger distance, the
  destination settings and Screen Map's corner radius carry over.
- **A new logo.** The app icon and menu bar icon are now a screen with its
  left half lifted off.
- **A simpler Look tab.** The Ring tab is now **Look**: one centered column
  with the live preview on top, like Shortcuts and General, and it fits a
  much narrower window.

### Added
- **Push a window onto the next display.** Press 🌐 + an arrow on a window
  that is already there, like 🌐 + ← on a left half, and it moves to the
  display that way, landing on the half that faces the edge it crossed. Keep
  pressing to walk it across: the next ← takes it to that display's left half,
  and the one after on to the next display. With one display nothing changes.

### Security
- **Release builds can no longer be attached to by a debugger.** Earlier
  builds carried the `get-task-allow` entitlement, which let another program
  running as you attach to Dowey and act with its Accessibility access.
- **Releases are checked before they ship.** A release is now built from
  scratch, only from a commit that passed CI, and refused unless it is signed
  by the right team, uses the hardened runtime and carries no debugging
  entitlement. Each release also publishes a SHA-256 checksum of its zip.

### Performance
- **The update check no longer leaves memory behind.** It now uses its own
  short-lived connection and hands freed memory back to the system when it
  finishes. After a check, Dowey sits at about 11.1 MB instead of 11.8 MB,
  with no more occasional readings of 13 MB.

## [1.6.4] — 2026-11-30

### Changed
- **The outline shows as soon as 🌐 goes down.** The focused window gets its
  outline and a small, quieter **Move** label (or **Pick** with ⌘) the moment
  🌐 is pressed. The label fades after the first arrow; the outline stays
  until 🌐 is let go.
- **The outline keeps pace with the window.** It moves in the same instant the
  window does instead of gliding after it, and in Chrome and Electron apps,
  which move their windows a beat late, it waits for the window to land.

### Fixed
- **No more stuck ⌘ hints after picking a window.** The app you pick now sees
  ⌘ come back up, so apps that show ⌘ shortcuts (like a ⌘-number list) don't
  keep showing them.

## [1.6.3] — 2026-11-21

### Changed
- **Picking a window is now 🌐 + ⌘ + arrow** instead of 🌐 + ⌥ + arrow.
- **You can always tell Pick from Move.** Holding 🌐 + ⌘ gives the window a
  thin dashed outline and a small **Pick** label, as soon as ⌘ goes down. Let
  go of ⌘ and the outline turns solid with a **Move** label. Snaps from the keyboard
  move the outline with the window instead of flashing the ring at the
  pointer, and letting go of 🌐 clears it.

## [1.6.2] — 2026-11-21

### Performance
- **Half the work per modifier key.** The gesture and the keyboard shortcuts
  now share one listener for modifier keys instead of each having their own,
  so pressing ⌘, ⇧ or ⌥ anywhere on the Mac wakes Dowey once instead of
  twice. Measured over 200 presses: about 55% less CPU and almost no extra
  wakeups. Modifier presses also never wait on the ring being drawn.

## [1.6.1] — 2026-11-21

### Changed
- **A calmer Settings window.** Sliders take one line each. Thickness,
  destination opacity and corners sit behind **More options**. The design
  gallery is a 2 × 2 grid with **Show at the pointer** above it, Eight zones
  moved to Gesture, and the explanatory captions are gone.
- The first tab is now **Ring**. Open at Login, updates and permissions moved
  to a new **General** tab.
- The tab highlight now always matches the page shown, even when a tab is
  chosen from the keyboard or with VoiceOver.

### Removed
- The **Wedges** and **Blade** ring designs. Segments, Halo, Dots and Screen
  Map remain, and anyone who had Wedges or Blade selected is moved to
  Segments.

## [1.6.0] — 2026-11-21

### Added
- **Corners from the keyboard.** Hold 🌐 with two arrows, ↑ + → for top-right,
  ↓ + ← for bottom-left and so on, in either order.
- **Pick a window without the mouse.** 🌐 + ⌥ + arrow brings the nearest
  window in that direction to the front and outlines it. Keep holding 🌐 and
  press an arrow to snap it, or ⌥ + arrow again to hop to the next one.
- Both live under Settings → Shortcuts → Advanced, on by default.

## [1.5.0] — 2026-11-21

### Added
- **Dowey updates itself.** When a newer release is out, the menu bar menu
  offers **Update to Dowey X.Y.Z** and Settings shows an **Install** button.
  Dowey downloads the release, checks it is Dowey, is the version it claims
  and is signed by the same developer as the running copy, swaps it in and
  relaunches. Because Dowey downloads it rather than a browser, the update
  opens without the Gatekeeper prompt. Anything that fails a check is refused
  and nothing on disk changes.
- **Check for updates** in Settings → General, on by default. Checks happen at
  launch, when the menu opens and when Settings opens, at most every six
  hours — never on a timer. It is the only network request Dowey makes, and
  turning it off stops it. **Check Now** runs one on demand.

### Changed
- The version number moved from the bottom of Settings into the update row.

### Performance
- **Typing no longer passes through Dowey.** The Globe + arrow shortcut tap
  was in the path of every keystroke on the system; it is now switched on only
  while Globe is held. At rest a modifier-only tap watches for Globe and
  nothing else.
- Zone lookup, which runs on every mouse move during a gesture, no longer
  allocates: the zone tables are built once. 2.4x faster per lookup.
- The gesture reads its style once at key-down instead of on every zone change.
- The gesture's timers carry tolerance so their wakeups can coalesce, and the
  Globe-release watchdog keeps running during menu tracking.

## [1.4.3] — 2026-11-13

### Changed
- **Settings has its own look.** The stock grouped form is gone. Controls sit
  on darker panels with a lit top edge and a soft shadow, section titles are
  small capitals to match the left column, and the sliders, switches, color
  swatches and buttons are Dowey's own, drawn in the ring color. They keep
  that color when the window is in the background instead of greying out.
  The custom color is a spectrum swatch that opens the color panel.
- The Shortcuts tab uses the same panels and key caps.
- The settings window no longer moves when you drag on its background; drag
  it by the titlebar or the tabs.

## [1.4.2] — 2026-11-12

### Fixed
- **Scrolling in Settings ran content under the tabs.** The titlebar was fully
  transparent, so the preview and the controls slid straight behind the
  General and Shortcuts tabs and the window title. The tab strip now has its
  own material: content scrolls under it and stops at its edge.

## [1.4.1] — 2026-11-12

### Changed
- **Six zones is the default again.** A fresh install starts on the original
  ring — left and right halves at 90°, quarters at 45°. The Settings switch is
  now **Eight zones** and turns on Top and Bottom; it replaces "Six zones
  only", which meant the same thing inverted. A choice made under the old
  switch is carried over, so anyone who had picked a layout keeps it. Anyone
  who never touched the switch moves from eight zones to six.

## [1.4.0] — 2026-09-26

### Added
- **Globe + arrow shortcuts.** Hold Globe and press ↑ to maximize, ← or → for
  the left or right half. The window stays on the screen it is already on.
  The keys are consumed before the frontmost app sees them, so Globe + arrow
  no longer also scrolls, jumps to Home/End or pages the document under the
  window. Modified presses (Globe + Shift + ←, and so on) still reach the app.
- **A Shortcuts tab in Settings.** The window now has General and Shortcuts
  tabs. Shortcuts has an on/off switch and a picker per arrow: Nothing,
  Maximize, any half or any quarter. Down is set to Nothing by default. An
  arrow set to Nothing is passed through untouched. Every choice in the menu
  carries a miniature screen with its destination filled in, drawn from the
  same rect the snap uses.
- **The ring shows the shortcut.** Pressing a Globe + arrow shortcut lights
  that direction on the ring — or the center, for Maximize — for 0.7 s, so the
  keyboard and the gesture read as one thing.

### Changed
- Dowey now installs one CGEventTap for key-down and key-up while the
  shortcuts are on. It is the only place Dowey sits in the keystroke path, and
  the callback hands every snap off to the next run-loop turn so typing is
  never held up by an Accessibility call. Turning the shortcuts off removes it.

## [1.3.3] — 2026-09-23

### Fixed
- **The gesture did nothing to a window in macOS full screen.** A full-screen
  window owns its own Space, and its position and size are not settable while
  it is there — the snap was issued, the Accessibility API accepted nothing,
  and the window sat where it was. Dowey now asks the window to leave full
  screen, waits for the Space switch and the restore animation to settle (by
  watching the window's own frame, not by guessing a delay), and places it
  then. The destination is computed after the exit as well, so the window
  lands in the desktop's visible frame rather than in the full-screen one.
  Apps that take the request and stay full screen are given up on after 1.5 s
  and logged.

## [1.3.2] — 2026-09-23

### Fixed
- **The settings window could open taller than the screen.** `NSHostingView`
  publishes its SwiftUI content size as constraints on the window, and the
  window obeyed them: the form's natural height is over 1000 pt, which grew the
  window to 1630 pt of content against a laptop's 882 pt of usable height. The
  window now owns its own size and both columns scroll. A saved frame that
  does not fit the display is discarded for the default size rather than
  trimmed, so upgrading from the broken build does not leave you with a window
  stretched edge to edge.

## [1.3.1] — 2026-09-23

### Changed
- The settings window and its SwiftUI hierarchy are released when you close it,
  rather than kept for the life of the process. Recovers about 5 MB and, more
  to the point, stops a dismissed window from owning a tracking area and a
  store observer.

### Fixed
- The measured-performance section was wrong about memory. It quoted 41.5 MB of
  `ri_resident_size`, which counts framework pages shared with every other app;
  the number that is actually charged to Dowey is its physical footprint, and
  that is **10.5 MB** with Settings unopened. The section now states which
  metric it uses, and the per-gesture costs are re-measured on the eight-zone
  ring — the old "2.27 ms per sweep" figure predated it.

## [1.3.0] — 2026-09-23

### Added
- **Six zones only.** A switch in Settings drops Top and Bottom and restores
  the original table — halves at 90°, quarters at 45°. The eight-zone layout
  buys its two extra zones by narrowing everything else; this is the way out
  for anyone who never flicks vertically. The ring, the lookup and every design
  read one table, so nothing can disagree about where a zone begins.

### Changed
- The settings window is two even columns again. The left holds the preview,
  the gallery and the new zone switch; the right holds the controls. Gallery
  thumbnails grew from 68 to 104 pt, and inspector rows stack their label above
  the control.

### Fixed
- Install instructions said to right-click → Open, which macOS 15 removed for
  unnotarized apps. The README now documents the `xattr` one-liner and the
  System Settings route, and says plainly that Dowey is not notarized and why.

## [1.2.0] — 2026-09-23

### Added
- **Top and Bottom zones.** The ring now has eight directions: a flick straight
  up snaps to the top half of the screen, straight down to the bottom half.

### Changed
- The arc table was re-cut to pay for them. Left and Right drop from 90° to
  50° — accuracy on a blind flick plateaus around ±20°, so the rest was angle
  held for no return — the quarters give up 5° each to 45°, and Top and Bottom
  take 40°. No zone is narrower than ±20°.
- Exact diagonals now land in their own corner zone. They used to sit *on* a
  boundary and resolve by the half-open rule, so a perfect 135° flick snapped
  Left; every direction a user aims at is now centered in its zone.
- Segment gap is clamped to a quarter of each arc, so the widest setting stays
  proportional across zones of different widths instead of gnawing the narrow
  ones down to stubs.
- Dot size is capped against the ring radius, so eight dots cannot collide on
  a small ring.

### Upgrading

Every zone from 1.1.0 still exists, under the same name, snapping to the same
rect. What changed is how much slop each one tolerates: Left and Right accept
±25° rather than ±45°. A flick you used to throw 30° above horizontal landed
on Right and now lands on Top-Right. If your aim is casual, expect a day of
recalibration — the ring shows the new boundaries while you hold the key.

## [1.1.0] — 2026-09-22

### Added
- Six ring designs, picked from a gallery beside the live preview: **Segments**
  (the original), **Wedges**, **Dots**, **Blade**, **Screen Map** and **Halo**.
  Each carries one parameter of its own — segment gap, fill, dot size, width,
  map corners, glow — remembered per design, so switching away and back does
  not reset how it was tuned.
- Gallery thumbnails are real `RadialHUDView`s at a miniature scale, so a
  design cannot advertise itself as something other than what it draws.

### Changed
- The settings window is two columns and 980 pt wide: preview and design
  gallery on the left in sidebar material, the selected design's controls on
  the right. The form no longer reads like a phone screen.
- "Show the ring" is now "Show at the pointer", because not every design is a
  ring.

### Fixed
- The transparent titlebar strip no longer shows through: SwiftUI insets for
  the titlebar safe area, so the column materials are painted behind the
  layout and told to ignore it.

## [1.0.0] — 2026-09-22

First stable release. Dowey is configurable now: the gesture from 0.1.0 is
unchanged, but every number behind it is yours to set.

### Added
- Settings window: one grouped form in System Settings' shape, on a vibrant
  background, opened from the menu bar (⌘,) or by launching Dowey again.
  Nothing to save — every control commits in its setter and the next gesture
  reads it.
- Customizable ring color (nine swatches, a custom color well, or the
  system accent), size, and thickness.
- Customizable destination highlight: opacity, corner radius, ring-color
  tint, and an off switch. The ring itself can be turned off too.
- Customizable trigger distance, which is both the deadzone and the size of
  the center maximize target.
- Live preview at the top of the window, built from the real `RadialHUDView`,
  `PreviewOverlayView` and `ZoneMath`: move the pointer across it and it
  arms, picks zones and highlights destinations exactly as the gesture does.
  The ring is shown at actual size.
- Open at Login (`SMAppService`), and permission status rows that re-read
  whenever Dowey becomes active.
- Restore Defaults.
- An app icon and a matching menu bar button — the same circle the gesture
  puts under the cursor — both drawn by `DoweyGlyph.swift`, with the asset
  catalog generated from that same code by `Tools/GenerateAppIcon.swift`.

### Changed
- The menu bar menu is now Settings… and Quit. Per-permission status and
  "Recheck Permissions" moved into the Settings window, which shows live
  status instead.
- `RadialHUDView` and `PreviewOverlayView` take a `Style` snapshot rather
  than hardcoded metrics; the overlays read one when a gesture begins.
- `ZoneMath.deadzoneRadius` is settable, written only by the settings store.

## [0.1.0] — 2026-09-22

Initial tagged release.

### Added
- Core window snapper: hold Globe (🌐/fn), flick the mouse in a direction,
  release to snap the frontmost window into one of six zones (halves +
  quarters), or release without moving to maximize.
- Radial HUD centered on the gesture origin, with a lit segment for the
  active zone and a lit center circle for the maximize target.
- Full-screen destination preview, outlining and tinting where the window
  will land before you release.
- Escape cancels the gesture with no window changes.
- Menu-bar-only presence (no Dock icon), with per-permission status,
  Recheck Permissions, and Quit.

### Performance
- Both overlays moved to Core Animation layer properties instead of
  `draw(_:)`, cutting active-gesture CPU and wakeups (~54% fewer wakeups,
  ~36% less resident memory).
- Idles at effectively 0% CPU: the only always-on listener is a single
  `flagsChanged` monitor for the Globe key.

### Fixed
- The gesture no longer gets stranded when Mission Control's "Show All
  Windows" swipe (4-finger swipe up) steals the Globe key's release event.
  The overlay windows are now hidden during Mission Control
  (`.transient` collection behavior), and a hardware-state watchdog polls
  the Globe key directly so the gesture always tears down even if no
  release event is ever delivered.
