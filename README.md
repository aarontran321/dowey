<div align="center">

<img src="docs/icon.png" width="128" alt="Dowey app icon">

# Dowey

**Snap any Mac window with the 🌐 key.**<br>
Hold 🌐, flick the mouse where the window should go, let go.

<a href="#get-started"><img src="docs/download.svg" width="250" alt="Download Dowey for Mac"></a>

Free and open source · macOS 13 or later · Apple silicon and Intel

[Get started](#get-started) · [How it works](#how-it-works) · [Troubleshooting](#troubleshooting) · [Privacy](#security-and-privacy) · [All releases](https://github.com/aarontran321/dowey/releases)

</div>

## Get started

Three steps, about two minutes. Dowey won't work until all three are done.

1. **Install.** Paste this into Terminal. It puts Dowey in **Applications** and opens it:

   ```bash
   curl -fsSL https://raw.githubusercontent.com/aarontran321/dowey/main/install.sh | sh
   ```

   Prefer a download or Homebrew? See [other ways to install](#other-ways-to-install).

2. **Free the 🌐 Globe key.** Go to **System Settings → Keyboard**, find **"Press 🌐 key to"** and set it to **Do Nothing**.
   Skip this and macOS does its own 🌐 action, like opening the emoji picker, every time you snap.

3. **Allow two permissions.** Dowey asks on first launch. Turn it on under **System Settings → Privacy & Security** for both:
   - **Accessibility**, to move windows
   - **Input Monitoring**, to see the 🌐 key

   Not sure they took? Click the Dowey icon in the menu bar → **Settings… → General**, which shows whether each one is granted.

**Try it:** hold 🌐, flick the mouse left, let go. The front window snaps to the left half.

You need a keyboard with a 🌐 or fn key that macOS can see. Every MacBook has one; for others, see [Troubleshooting](#troubleshooting).

### Other ways to install

[Download Dowey](https://github.com/aarontran321/dowey/releases/latest/download/Dowey.zip), unzip it and drag **Dowey** into **Applications**. Or use [Homebrew](https://brew.sh):

```bash
brew tap aarontran321/dowey https://github.com/aarontran321/dowey
brew install --cask aarontran321/dowey/dowey
```

Dowey is signed but not notarized, so macOS blocks the first launch of a copy installed either way. Run this once in Terminal:

```bash
xattr -dr com.apple.quarantine /Applications/Dowey.app && open /Applications/Dowey.app
```

Or open it, click **Done**, then go to **System Settings → Privacy & Security** and click **Open Anyway**.

## How it works

<p align="center">
  <img src="docs/demo.gif" width="800" alt="Holding the Globe key and flicking the mouse snaps windows to the left half, to two corners and then to the full screen">
</p>

- **One flick** snaps a window to a half, a quarter or the full screen.
- **Keyboard only, if you prefer.** 🌐 + arrows snap, and 🌐 + ⌘ + arrow picks which window to move.
- **Out of the way.** It lives in the menu bar, uses about 12 MB of memory, and 0% CPU while idle.
- **Private.** No analytics or telemetry. The only thing it contacts is GitHub, for updates.

### With the mouse

1. **Hold 🌐.** A small map of your screen appears at the pointer.
2. **Move the mouse** toward where the window should go. That part of the map lights up, and the destination is outlined on screen.
3. **Let go of 🌐.** The front window snaps there.

| Flick | Window goes to |
|---|---|
| Left / Right | Left or right half |
| Diagonals | That quarter of the screen |
| Up / Down | Top or bottom half (turn on **Eight zones** in Settings) |
| Don't move | Fills the screen |

Press **Esc** while holding 🌐 to cancel. The window snaps on whichever screen the pointer is on.

### With the keyboard

| Keys | What it does |
|---|---|
| 🌐 + ↑ | Fill the screen |
| 🌐 + ← / → | Left or right half |
| 🌐 + two arrows | A corner, e.g. ↑ + → for top-right |
| 🌐 + the same arrow again | Push the window onto the next display that way: left, right or above |
| 🌐 + ↓ | Move the window to the display below. With no display below, it stays Page Down |
| 🌐 + ⌘ + arrow | Bring the nearest window that way to the front |

To move a window without touching the mouse:

1. Hold 🌐 and ⌘. The window you're on gets a **dashed outline labelled Pick**. Press arrows to jump to the window you want.
2. Let go of ⌘ and keep holding 🌐. The outline turns **solid and says Move**.
3. Press an arrow (or two) to snap it. The outline follows the window. Let go of 🌐 when you're done.

Dashed means you're choosing a window. Solid means you're moving it. Every arrow can be reassigned in **Settings → Shortcuts**.

## Settings

Click the Dowey icon in the menu bar → **Settings…**. Changes apply immediately, so there's nothing to save.

- **Look.** The screen map's color, size and corners, how the destination is highlighted, and how far you have to move before a direction counts. A live preview shows exactly what the gesture will draw.
- **Shortcuts.** Turn the keyboard shortcuts on or off, reassign each arrow, and switch the corner and window-picking shortcuts.
- **General.** Open at Login, updates and permissions.

## Updates

When a new version is out, the menu bar menu and **Settings → General** offer to install it. Dowey downloads it, checks it, and relaunches. It checks GitHub at most every six hours, and only when you open Dowey or its menu. Turn off **Check for updates** to stop that.

## Troubleshooting

| Problem | Fix |
|---|---|
| macOS won't open Dowey, saying it can't verify the app | This happens with a browser download or Homebrew. Run the `xattr` command in [other ways to install](#other-ways-to-install) once, or use **Open Anyway**. |
| The emoji picker, dictation or an input switch appears when you press 🌐 | Set **"Press 🌐 key to"** to **Do Nothing** ([step 2](#get-started)). |
| Holding 🌐 does nothing | Check both permissions under **Settings… → General**. If they're on and it still doesn't respond, choose **Quit Dowey** from the Dowey menu bar icon and open it again. |
| The map appears but the window doesn't move | Check Accessibility. Some apps limit how their windows can be resized, so those windows may not fill a zone exactly. |
| Nothing happens on an external keyboard | Dowey needs a 🌐 or fn key that macOS can see. Apple keyboards and MacBook keyboards work. On many third-party keyboards, fn is handled inside the keyboard and never reaches macOS. |
| Permissions were lost after moving or rebuilding Dowey | Keep Dowey in **Applications** and run that copy. If it still isn't working, remove Dowey from both permission lists with **−** and add it again. |

## Security and privacy

Dowey needs Accessibility and Input Monitoring, which are powerful permissions, so here is exactly what it does with them.

- **Keystrokes.** At rest Dowey sees modifier keys (⌘, ⇧, ⌥, ⌃, 🌐) going up and down and nothing else. Only while 🌐 is held does it see other keys, and then only to act on the arrow keys. It never records, stores or sends what you type.
- **Windows.** Accessibility is used to read the position and size of windows and to move them. Dowey doesn't read window contents.
- **Network.** The update check is the only network request Dowey makes: one call to the GitHub releases API, plus the download when you choose to install. There is no analytics, telemetry or crash reporting.
- **Installing.** Dowey is signed but not notarized by Apple. The [install script](install.sh) avoids the macOS first-launch check because `curl` downloads aren't quarantined. It checks that the app is signed by Dowey's developer instead, and installs nothing if it isn't.
- **Updates.** An update is installed only if it is Dowey, is the version the release claims, and is signed by the same developer as the copy you're running. A tampered download is refused.
- **Your data.** Settings are kept in Dowey's own preferences on your Mac and nowhere else.
- **Builds.** Releases use the hardened runtime and can't be attached to by a debugger. Every change is built and tested by [CI](https://github.com/aarontran321/dowey/actions/workflows/ci.yml), and a release can only be cut from a commit that passed it.

To check a download is the one that was published, compare its checksum with the `.sha256` file on the same release:

```bash
shasum -a 256 ~/Downloads/Dowey*.zip
```

To report a security problem, see [SECURITY.md](SECURITY.md).

## Uninstall

1. If **Open at Login** is on, turn it off in **Settings… → General**, then choose **Quit Dowey** from the Dowey menu bar icon.
2. Delete **Dowey** from **Applications**, or run `brew uninstall --cask dowey` if you installed it with Homebrew.
3. Optionally, remove its settings and permissions:

   ```bash
   defaults delete com.aaron.dowey; rm -rf ~/Library/Caches/com.aaron.dowey
   ```

   Then remove Dowey from **Accessibility** and **Input Monitoring** in **System Settings → Privacy & Security**.

## Performance

Measured on Dowey 1.6.4 (M1 Pro, macOS 26.6), launched fresh with Settings not opened, which is how Dowey spends nearly all of its time.

| | Measured |
|---|---|
| Memory (physical footprint) | **12.1 MB** |
| CPU while idle | **0%**: 0 instructions in two 60-second windows |
| Wakeups while idle | **0** per minute |

<details>
<summary>How it's measured, and how to check it yourself</summary>


- **Memory** is the physical footprint from `vmmap --summary`, the same number as Activity Monitor's Memory column. Opening Settings loads SwiftUI and added about 26 MB when last measured (1.3.0), most of which stays until Dowey quits.
- **CPU, instructions and wakeups** are the change in `proc_pid_rusage` (`RUSAGE_INFO_V4`) counters across 60 seconds with nobody touching the keyboard or mouse. Three runs gave 0, 0 and 271,105 instructions (0.7 ms of CPU, 2 wakeups). The non-zero run had a few modifier key presses in it, since Dowey wakes only when ⌘, ⇧, ⌥, ⌃ or 🌐 changes.

Why it's zero: nothing runs on a timer while idle. With the keyboard shortcuts on, one event tap listens for modifier keys only, and the tap that sees ordinary keystrokes is switched on only while 🌐 is held. The mouse listener exists only during a gesture. Past measurements of individual changes, such as 54% fewer wakeups during a gesture (0.1.0) and 55% less CPU per modifier key press (1.6.2), are in [CHANGELOG.md](CHANGELOG.md).

To check it yourself, quit and reopen Dowey, then run:

```bash
vmmap --summary $(pgrep -x Dowey) | grep "Physical footprint:"
```

In Activity Monitor, Dowey's **% CPU** should read 0.0 whenever you aren't using it.

</details>

## Build from source

```bash
xcodebuild -project Dowey.xcodeproj -scheme Dowey -configuration Release -derivedDataPath build DEVELOPMENT_TEAM=YOUR_TEAM_ID
cp -R build/Build/Products/Release/Dowey.app /Applications/
```

Sign with your own team and always run the copy in Applications, so macOS keeps the permissions between builds. Run the tests with:

```bash
xcodebuild -project Dowey.xcodeproj -scheme Dowey test
```

CI runs the same tests and a hardened Release build on every push and pull request. Releases are cut with `Tools/release.sh`, and changes are listed in [CHANGELOG.md](CHANGELOG.md).

## License

GNU General Public License v3.0. See [LICENSE](LICENSE).

[![CI](https://github.com/aarontran321/dowey/actions/workflows/ci.yml/badge.svg)](https://github.com/aarontran321/dowey/actions/workflows/ci.yml)
[![Latest release](https://img.shields.io/github/v/release/aarontran321/dowey)](https://github.com/aarontran321/dowey/releases/latest)
