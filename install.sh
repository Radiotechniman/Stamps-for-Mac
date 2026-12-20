#!/bin/zsh
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="Stamps"
TARGET_DIR="/Applications"

echo "========================================="
echo "  Stamps for Mac — Installer"
echo "  Made by Radiotechniman • 2026 • NL"
echo "========================================="
echo ""

if ! command -v swift >/dev/null 2>&1; then
  echo "Error: Swift toolchain not found."
  echo "Please install Xcode Command Line Tools first:"
  echo "  xcode-select --install"
  exit 1
fi

"$REPO_DIR/scripts/bundle_app.sh"

if [[ ! -w "$TARGET_DIR" ]]; then
  TARGET_DIR="$HOME/Applications"
  mkdir -p "$TARGET_DIR"
  echo "Installing to $TARGET_DIR/$APP_NAME.app (user Applications folder)..."
else
  echo "Installing to $TARGET_DIR/$APP_NAME.app..."
fi

pkill -x "$APP_NAME" >/dev/null 2>&1 || true
rm -rf "$TARGET_DIR/$APP_NAME.app"
ditto "$REPO_DIR/build/$APP_NAME.app" "$TARGET_DIR/$APP_NAME.app"

echo ""
echo "✓ $APP_NAME installed at: $TARGET_DIR/$APP_NAME.app"
echo "Launching $APP_NAME..."
open "$TARGET_DIR/$APP_NAME.app"
