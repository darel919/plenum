#!/bin/bash
# Copyright (C) 2026 darel919. All rights reserved.
# SPDX-License-Identifier: AGPL-3.0-only
# Builds the release binary and wraps it in a menu-bar .app bundle (LSUIElement).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PACKAGE="$ROOT/macos"
APP="$PACKAGE/build/EarFun Studio Control.app"

swift build -c release --package-path "$PACKAGE"
BIN_DIR="$(swift build -c release --package-path "$PACKAGE" --show-bin-path)"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp "$BIN_DIR/EarFunStudioControl" "$APP/Contents/MacOS/EarFunStudioControl"
cp "$PACKAGE/Support/Info.plist" "$APP/Contents/Info.plist"
codesign --force --sign - "$APP"
echo "Built $APP"
