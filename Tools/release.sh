#!/usr/bin/env bash
#
# Cuts a Dowey release in one command.
#
#   Tools/release.sh                      # patch bump: 1.4.1 -> 1.4.2
#   Tools/release.sh minor "new thing"    # 1.4.2 -> 1.5.0, "new thing" opens the description
#   Tools/release.sh 2.0.0 "big change"   # explicit version
#
# Day to day, just commit to main and add a line under "## [Unreleased]" in
# CHANGELOG.md. Run this when you want people to get what has piled up.
#
# What it does: checks the tree and that CI passed on this commit, runs the
# tests, sets MARKETING_VERSION, turns [Unreleased] into the dated version
# heading, builds and signs Release from scratch, checks the signature and
# hardening of what was built, zips it into dist/ with a SHA-256 checksum,
# keeps the dSYM for crash reports, points the Homebrew cask at the new zip,
# commits, tags, pushes, publishes the GitHub release, and installs the new
# build into /Applications.

set -euo pipefail

cd "$(dirname "$0")/.."

TEAM="${DOWEY_TEAM:-U93G326S9Q}"
REPO="aarontran321/dowey"
PBXPROJ="Dowey.xcodeproj/project.pbxproj"
CASK="Casks/dowey.rb"
BUMP="${1:-patch}"
SUMMARY="${2:-}"

die() { echo "release: $*" >&2; exit 1; }

# --- Preconditions ---------------------------------------------------------

[[ "$(git branch --show-current)" == "main" ]] || die "not on main"
[[ -z "$(git status --porcelain)" ]] || die "working tree is not clean; commit first"
git fetch -q origin main
[[ "$(git rev-parse HEAD)" == "$(git rev-parse origin/main)" || \
   "$(git merge-base HEAD origin/main)" == "$(git rev-parse origin/main)" ]] \
    || die "origin/main has commits you do not; pull first"
gh auth status >/dev/null 2>&1 || die "gh is not signed in"

# Only ship a commit GitHub has built and tested on a clean machine.
HEAD_SHA="$(git rev-parse HEAD)"
[[ "$HEAD_SHA" == "$(git rev-parse origin/main)" ]] || die "push main first so CI can run on it"
CI="$(gh run list -R "$REPO" --workflow CI --commit "$HEAD_SHA" --json status,conclusion \
      --jq 'map(select(.status == "completed")) | .[0].conclusion // "none"')"
[[ "$CI" == "success" ]] || die "CI has not passed on $HEAD_SHA (latest: $CI); wait for it or fix it"

CURRENT="$(grep -m1 'MARKETING_VERSION = ' "$PBXPROJ" | sed -E 's/.*= ([0-9.]+);/\1/')"
IFS=. read -r MAJ MIN PAT <<<"$CURRENT"
case "$BUMP" in
    patch) VERSION="$MAJ.$MIN.$((PAT + 1))" ;;
    minor) VERSION="$MAJ.$((MIN + 1)).0" ;;
    major) VERSION="$((MAJ + 1)).0.0" ;;
    [0-9]*.[0-9]*.[0-9]*) VERSION="$BUMP" ;;
    *) die "first argument must be patch, minor, major or X.Y.Z" ;;
esac
TAG="v$VERSION"
git rev-parse -q --verify "refs/tags/$TAG" >/dev/null && die "$TAG already exists"

NOTES_BODY="$(awk '/^## \[Unreleased\]/{f=1;next} /^## \[/{f=0} f' CHANGELOG.md | sed '/./,$!d')"
[[ -n "${NOTES_BODY//[[:space:]]/}" ]] || die "CHANGELOG.md has nothing under ## [Unreleased]"

# The title is the version and nothing else. A one-line summary, if given,
# opens the description instead.
TITLE="Dowey $VERSION"

echo "Releasing $CURRENT -> $VERSION"

# --- Test, bump, build -----------------------------------------------------

xcodebuild -project Dowey.xcodeproj -scheme Dowey -configuration Debug \
    -derivedDataPath build/test CODE_SIGNING_ALLOWED=NO test -quiet \
    || die "tests failed"

sed -i '' "s/MARKETING_VERSION = $CURRENT;/MARKETING_VERSION = $VERSION;/" "$PBXPROJ"
sed -i '' "s/^## \[Unreleased\]\$/## [$VERSION] — $(date +%Y-%m-%d)/" CHANGELOG.md

# From scratch every time, so nothing left over from an earlier build ships.
rm -rf build/release
xcodebuild -project Dowey.xcodeproj -scheme Dowey -configuration Release \
    -derivedDataPath build/release DEVELOPMENT_TEAM="$TEAM" -quiet \
    || { git checkout -- "$PBXPROJ" CHANGELOG.md; die "release build failed"; }

PRODUCTS="build/release/Build/Products/Release"
APP="$PRODUCTS/Dowey.app"
undo() { git checkout -- "$PBXPROJ" CHANGELOG.md; die "$*"; }

BUILT="$(defaults read "$PWD/$APP/Contents/Info" CFBundleShortVersionString)"
[[ "$BUILT" == "$VERSION" ]] || undo "built app reports $BUILT, expected $VERSION"

# What every user's copy relies on. The auto-updater refuses anything that
# fails the same requirement, so a release that slips here strands people.
codesign --verify --deep --strict "$APP" || undo "signature does not verify"
SIGNING="$(codesign -dvv "$APP" 2>&1)"
grep -q "^TeamIdentifier=$TEAM\$" <<<"$SIGNING" || undo "not signed by team $TEAM"
grep -qE '^CodeDirectory .*flags=0x[0-9a-f]+\([^)]*runtime' <<<"$SIGNING" \
    || undo "hardened runtime is off"
# get-task-allow lets any process of the same user attach a debugger, which
# for an app holding Accessibility access is a way to borrow that access.
if codesign -d --entitlements - --xml "$APP" 2>/dev/null | grep -q 'get-task-allow'; then
    undo "build carries the get-task-allow debugging entitlement"
fi

mkdir -p dist
ZIP="dist/Dowey-$VERSION.zip"
SUM="$ZIP.sha256"
NOTES="dist/release-notes-$VERSION.md"
rm -f "$ZIP" "$SUM"
ditto -c -k --keepParent "$APP" "$ZIP"
(cd dist && shasum -a 256 "$(basename "$ZIP")") > "$SUM"

# Check the zip people download, not just the app it was made from.
CHECK="$(mktemp -d)"
ditto -x -k "$ZIP" "$CHECK"
codesign --verify --deep --strict "$CHECK/Dowey.app" || { rm -rf "$CHECK"; undo "zipped app does not verify"; }
rm -rf "$CHECK"

# The same zip under a name that never changes, so install.sh and the README's
# link (releases/latest/download/Dowey.zip) always get the newest version.
# The updater and the cask use the versioned one.
LATEST="dist/Dowey.zip"
cp -f "$ZIP" "$LATEST"

SHA="$(cut -d' ' -f1 "$SUM")"
sed -i '' -E "s/^  version \".*\"/  version \"$VERSION\"/; s/^  sha256 \".*\"/  sha256 \"$SHA\"/" "$CASK"
grep -q "version \"$VERSION\"" "$CASK" && grep -q "sha256 \"$SHA\"" "$CASK" \
    || { git checkout -- "$CASK"; undo "could not update $CASK"; }

# Symbols for reading crash reports from this exact build. Kept locally only.
ditto -c -k --keepParent "$PRODUCTS/Dowey.app.dSYM" "dist/Dowey-$VERSION.dSYM.zip"
if [[ -n "$SUMMARY" ]]; then
    printf '%s\n\n%s\n' "$SUMMARY" "$NOTES_BODY" > "$NOTES"
else
    printf '%s\n' "$NOTES_BODY" > "$NOTES"
fi

# --- Commit, tag, publish --------------------------------------------------

MSG="chore: release $VERSION"
git add "$PBXPROJ" CHANGELOG.md "$CASK"
git commit -q -m "$MSG"

# Releases carry no co-author or tool attribution. Checked on the commit as
# written, so nothing a hook or template added can slip through.
if git log -1 --format='%an%n%ae%n%cn%n%ce%n%B' | grep -qiE 'claude|anthropic|co-authored-by|generated with'; then
    git reset -q --soft HEAD~1
    die "release commit carries attribution; left unstaged for you to inspect"
fi
if grep -qiE 'claude|anthropic|co-authored-by' "$NOTES"; then
    die "release notes carry attribution"
fi

git tag -a "$TAG" -m "$TITLE"
git push -q origin main
git push -q origin "$TAG"
gh release create "$TAG" "$ZIP" "$SUM" "$LATEST" -R "$REPO" -t "$TITLE" -F "$NOTES"

# --- Install locally -------------------------------------------------------

pkill -x Dowey 2>/dev/null || true
sleep 1
rm -rf /Applications/Dowey.app
cp -R "$APP" /Applications/
open /Applications/Dowey.app || { sleep 1; open /Applications/Dowey.app; }

echo "Released $TITLE: https://github.com/$REPO/releases/tag/$TAG"
