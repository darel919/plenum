#!/bin/bash
# Copyright (C) 2026 darel919. All rights reserved.
# SPDX-License-Identifier: AGPL-3.0-only
# Builds the release binary and wraps it in a regular .app bundle with a Dock icon. The version comes from VERSION,
# and the commit and build time are written into Info.plist. The release archive, its SHA-256 and the release tag
# are written to apps/macos/build/.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PACKAGE="$ROOT/apps/macos"
BUILD="$PACKAGE/build"
APP="$BUILD/Plenum.app"
PLIST="$APP/Contents/Info.plist"

VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION")"
COMMIT="$(git -C "$ROOT" rev-parse --short=8 HEAD)"
BUILD_DATE="$(date -u +%Y%m%d)"
TAG="v$VERSION-$BUILD_DATE-$COMMIT"
ARCHIVE="Plenum-$TAG.zip"

swift build -c release --package-path "$PACKAGE"
BIN_DIR="$(swift build -c release --package-path "$PACKAGE" --show-bin-path)"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp "$BIN_DIR/Plenum" "$APP/Contents/MacOS/Plenum"
cp "$PACKAGE/Support/Info.plist" "$PLIST"
mkdir -p "$APP/Contents/Library/LaunchAgents"
cp "$PACKAGE/Support/com.darel919.plenum.agent.plist" "$APP/Contents/Library/LaunchAgents/"
/usr/libexec/PlistBuddy \
    -c "Set :CFBundleShortVersionString $VERSION" \
    -c "Set :CFBundleVersion $BUILD_DATE" \
    -c "Add :PlenumCommit string $COMMIT" \
    "$PLIST"
codesign --force --sign - "$APP"

rm -f "$BUILD"/Plenum-*.zip "$BUILD"/Plenum-*.zip.sha256
ditto -c -k --keepParent "$APP" "$BUILD/$ARCHIVE"
(cd "$BUILD" && shasum -a 256 "$ARCHIVE" > "$ARCHIVE.sha256")
echo "$TAG" > "$BUILD/release-tag.txt"
echo "Built $APP ($TAG)"
