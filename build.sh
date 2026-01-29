#!/usr/bin/env bash
set -euo pipefail

APP_NAME="OpenInHelix"
ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
BUILD_DIR="$ROOT_DIR/dist/${APP_NAME}.app"

rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR/Contents/MacOS" "$BUILD_DIR/Contents/Resources"

swiftc -O -framework Cocoa \
  -o "$BUILD_DIR/Contents/MacOS/$APP_NAME" \
  "$ROOT_DIR/Sources/main.swift"

cp "$ROOT_DIR/App/Info.plist" "$BUILD_DIR/Contents/Info.plist"

echo "Built: $BUILD_DIR"
