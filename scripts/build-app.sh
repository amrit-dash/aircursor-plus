#!/usr/bin/env bash
# Builds build/AirCursor Plus.app (universal: Apple silicon + Intel) and signs it.
#
#   scripts/build-app.sh                       # auto-picks a signing identity
#   SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" scripts/build-app.sh
#   ARCHS=arm64 scripts/build-app.sh           # faster, single-arch
#
# Signing matters: macOS ties the Accessibility permission to the app's signature.
# With ad-hoc signing ("-"), every rebuild looks like a new app and you must
# re-grant Accessibility. Any certificate avoids that: Apple Development or
# Developer ID locally, and in CI the self-signed "AirCursor Release Signing"
# certificate (RELEASE_CERT_P12 secret), which gives every release one identity.
set -euo pipefail
cd "$(dirname "$0")/.."

APP_NAME="AirCursor"
CONFIG="${CONFIG:-release}"
ARCHS="${ARCHS:-arm64 x86_64}"
APP="build/AirCursor Plus.app"

arch_flags=()
for a in $ARCHS; do arch_flags+=(--arch "$a"); done

echo "▸ Building ($CONFIG; $ARCHS)"
swift build -c "$CONFIG" "${arch_flags[@]}"
BIN_DIR="$(swift build -c "$CONFIG" "${arch_flags[@]}" --show-bin-path)"

if [[ ! -f Resources/AppIcon.icns ]]; then
  echo "▸ Generating icon"
  swift scripts/make-icon.swift "$PWD"
fi

echo "▸ Assembling $APP"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/$APP_NAME" "$APP/Contents/MacOS/$APP_NAME"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
# Version: VERSION from the release workflow, else the latest release tag, so local builds
# report a real version (the in-app update check compares against it).
VERSION="${VERSION:-$(git describe --tags --abbrev=0 --match 'v[0-9]*' 2>/dev/null | sed 's/^v//' || true)}"
if [[ -n "$VERSION" ]]; then
  /usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$APP/Contents/Info.plist"
fi
if [[ -n "${BUILD_NUMBER:-}" ]]; then
  /usr/libexec/PlistBuddy -c "Set :CFBundleVersion $BUILD_NUMBER" "$APP/Contents/Info.plist"
fi
printf 'APPL????' > "$APP/Contents/PkgInfo"

# Case mode: the Bluetooth helpers that stream motion from AirPods in the closed case (from AirPointer,
# MIT), the orientation code and the tap sound. Built for the host architecture.
echo "▸ Building case helpers"
cp Resources/ClosedCaseOrientation.js Resources/TapClick.wav Resources/LICENSE-cuelume.txt "$APP/Contents/Resources/"
# Optional: Apple's AirPods model is not in this repository. Without it the app draws its own.
if [[ -f Resources/AirPodsPro.usdz ]]; then cp Resources/AirPodsPro.usdz "$APP/Contents/Resources/"; fi
clang -fobjc-arc -Wall -Wextra -Werror -framework Foundation -framework CoreBluetooth -framework IOBluetooth \
  CaseHelpers/CaseSustainedRenewal.m -o "$APP/Contents/Resources/ClosedCaseMotion.bin"
xcrun swiftc -swift-version 5 -O CaseHelpers/ClosedCaseRestore.swift -o "$APP/Contents/Resources/ClosedCaseRestore.bin" \
  -framework Foundation -framework CoreBluetooth -framework IOBluetooth

if [[ -z "${SIGN_IDENTITY:-}" ]]; then
  SIGN_IDENTITY="$(security find-identity -v -p codesigning 2>/dev/null \
    | grep -E '"(Developer ID Application|Apple Development)' | head -1 \
    | sed -E 's/.*"(.*)"/\1/' || true)"
fi
SIGN_IDENTITY="${SIGN_IDENTITY:--}"

echo "▸ Signing with: $SIGN_IDENTITY"
if [[ "$SIGN_IDENTITY" == "-" ]]; then
  for helper in ClosedCaseMotion ClosedCaseRestore; do
    codesign --force --sign - --identifier "local.aircursor-plus.${helper}" "$APP/Contents/Resources/${helper}.bin"
  done
  codesign --force --sign - --entitlements Resources/AirCursor.entitlements "$APP"
  echo "  (ad-hoc: you'll need to re-grant Accessibility after each rebuild)"
else
  # Apple-issued certificates get a secure timestamp. The self-signed release
  # certificate ("AirCursor Release Signing") doesn't need one.
  case "$SIGN_IDENTITY" in
    "Developer ID"*|"Apple Development"*) timestamp=(--timestamp) ;;
    *) timestamp=(--timestamp=none) ;;
  esac
  for helper in ClosedCaseMotion ClosedCaseRestore; do
    codesign --force --options runtime "${timestamp[@]}" --identifier "local.aircursor-plus.${helper}" \
      --sign "$SIGN_IDENTITY" "$APP/Contents/Resources/${helper}.bin"
  done
  codesign --force --options runtime "${timestamp[@]}" \
    --entitlements Resources/AirCursor.entitlements --sign "$SIGN_IDENTITY" "$APP"
fi
codesign --verify --strict --verbose=1 "$APP"

echo "✓ Built $APP"
