#!/bin/sh
#
# Installs the latest Dowey release, or replaces the copy already there.
#
#   curl -fsSL https://raw.githubusercontent.com/aarontran321/dowey/main/install.sh | sh
#
# Dowey is signed but not notarized. curl does not quarantine what it downloads,
# so the app opens without the Gatekeeper prompt a browser download gets. In
# place of that check, this refuses anything not signed by Dowey's developer.
#
# DOWEY_DIR installs somewhere other than /Applications.

set -eu

die() { echo "Dowey: $*" >&2; exit 1; }

# In a function called on the last line, so a partial download runs nothing.
main() {
    url="https://github.com/aarontran321/dowey/releases/latest/download/Dowey.zip"
    signer='=identifier "com.aaron.dowey" and anchor apple generic and certificate leaf[subject.OU] = "U93G326S9Q"'
    dir="${DOWEY_DIR:-/Applications}"
    app="$dir/Dowey.app"

    [ "$(uname -s)" = Darwin ] || die "this is a Mac app"
    [ "$(sw_vers -productVersion | cut -d. -f1)" -ge 13 ] || die "needs macOS 13 or later"

    # Beside the destination, so putting the app in place is a rename.
    work="$(mktemp -d "$dir/.dowey-install.XXXXXX" 2>/dev/null)" \
        || die "can't write to $dir; use an administrator account"
    trap 'rm -rf "$work"' EXIT
    trap 'exit 1' HUP INT TERM

    echo "Downloading Dowey..."
    curl -fsSL "$url" -o "$work/Dowey.zip" || die "the download failed"
    ditto -x -k "$work/Dowey.zip" "$work/new" || die "couldn't unpack the download"
    codesign --verify --deep --strict -R "$signer" "$work/new/Dowey.app" 2>/dev/null \
        || die "the download isn't signed by Dowey's developer; nothing was installed"

    # Only the copy being replaced, and only once the new one has checked out.
    running="^$app/Contents/MacOS/Dowey"
    if pkill -f "$running"; then
        tries=0
        while pgrep -f "$running" >/dev/null; do
            tries=$((tries + 1))
            [ "$tries" -le 50 ] || die "quit Dowey and run this again"
            sleep 0.1
        done
    fi

    if [ -e "$app" ]; then
        mv "$app" "$work/old.app" || die "couldn't replace $app"
    fi
    if ! mv "$work/new/Dowey.app" "$app"; then
        [ ! -e "$work/old.app" ] || mv "$work/old.app" "$app"
        die "couldn't install to $dir"
    fi

    open "$app" || die "installed to $app, but it didn't open"
    echo "Dowey is installed and open. Next, free the Globe key and allow two permissions:"
    echo "https://github.com/aarontran321/dowey#get-started"
}

main "$@"
