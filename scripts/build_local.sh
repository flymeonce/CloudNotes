#!/bin/zsh
# Build, ad-hoc sign, and stage a locally runnable 云中札记.app.
#
# This is the zero-Apple-Developer-account path used for local development on
# macOS 15+. The app uses /Users/Shared/YunzhongZaji (see README: Storage modes).
# For a Developer ID / App Store build, configure normal Xcode signing and
# switch ShixuStorageMode to appGroup first.

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

CONFIGURATION="${1:-Release}"
DERIVED="$ROOT/.derived"
APP="$DERIVED/Build/Products/$CONFIGURATION/云中札记.app"
DIST="$ROOT/dist"

if ! command -v xcodegen >/dev/null 2>&1; then
  echo "xcodegen is required (brew install xcodegen)." >&2
  exit 1
fi

xcodegen generate >/dev/null

# In automation environments where the compiler's macro plugin server is
# itself sandboxed, -disable-sandbox prevents a nested sandbox failure. It only
# affects compiler plugin isolation, not the built app's sandbox.
BUILD_TMP="$(mktemp -d "${TMPDIR:-/tmp}/shixu-build.XXXXXX")"
trap 'rm -rf "$BUILD_TMP"' EXIT
TMPDIR="$BUILD_TMP/" xcodebuild \
  -project Shixu.xcodeproj \
  -scheme Shixu \
  -configuration "$CONFIGURATION" \
  -derivedDataPath "$DERIVED" \
  -destination 'platform=macOS,arch=arm64' \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  'OTHER_SWIFT_FLAGS=$(inherited) -disable-sandbox' \
build -quiet

WIDGET="$(find "$APP/Contents/PlugIns" -maxdepth 1 -name '*.appex' -print -quit 2>/dev/null || true)"
if [[ ! -d "$APP" || ! -d "$WIDGET" ]]; then
  echo "Build finished without the expected app or widget extension." >&2
  exit 1
fi

# Sign inside-out with ad-hoc signatures and the two narrow entitlement sets.
codesign --force --sign - "$APP/Contents/Frameworks/ShixuCore.framework"
codesign --force --sign - "$WIDGET/Contents/Frameworks/ShixuCore.framework"
codesign --force --sign - --entitlements "$ROOT/ShixuWidget/ShixuWidget.entitlements" "$WIDGET"
codesign --force --sign - --entitlements "$ROOT/Shixu/Shixu.entitlements" "$APP"
codesign --verify --deep --strict "$APP"

mkdir -p "$DIST"
case "$DIST/云中札记.app" in
  "$ROOT"/dist/云中札记.app) ;;
  *) echo "Refusing to stage into an unexpected path." >&2; exit 1 ;;
esac
rm -rf "$DIST/云中札记.app"
ditto "$APP" "$DIST/云中札记.app"

LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Versions/A/Frameworks/LaunchServices.framework/Versions/A/Support/lsregister"
if [[ -x "$LSREGISTER" ]]; then
  # A stale Debug copy with the same bundle id makes PlugInKit drop the widget.
  for stale in \
    "$DERIVED/Build/Products/Debug/云中札记.app" \
    "$DERIVED/Build/Products/Release/云中札记.app"; do
    "$LSREGISTER" -u "$stale" >/dev/null 2>&1 || true
  done
  "$LSREGISTER" -f "$DIST/云中札记.app" >/dev/null 2>&1 || true
fi

# Make sure WidgetKit's host is aware of the freshly built extension.
STAGED_WIDGET="$(find "$DIST/云中札记.app/Contents/PlugIns" -maxdepth 1 -name '*.appex' -print -quit 2>/dev/null || true)"
pluginkit -a "$STAGED_WIDGET" >/dev/null 2>&1 || true
pluginkit -e use -i com.shixu.todo.widget >/dev/null 2>&1 || true

echo "Built and signed: $DIST/云中札记.app"
echo "Open it once, then add 「云中札记 · 今天」 from the macOS widget gallery."
