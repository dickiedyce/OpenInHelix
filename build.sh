#!/usr/bin/env bash
set -euo pipefail

APP_NAME="OpenInHelix"
ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
BUILD_DIR="$ROOT_DIR/dist/${APP_NAME}.app"

rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR/Contents/MacOS" "$BUILD_DIR/Contents/Resources"

# Build icon from SVG
ICONSET="$ROOT_DIR/App/AppIcon.iconset"
rm -rf "$ICONSET"
mkdir -p "$ICONSET"
for size in 16 32 128 256 512; do
  rsvg-convert -w $size -h $size "$ROOT_DIR/App/icon.svg" -o "$ICONSET/icon_${size}x${size}.png"
  rsvg-convert -w $((size*2)) -h $((size*2)) "$ROOT_DIR/App/icon.svg" -o "$ICONSET/icon_${size}x${size}@2x.png"
done
iconutil -c icns "$ICONSET" -o "$ROOT_DIR/App/AppIcon.icns"

swiftc -O -framework Cocoa \
  -o "$BUILD_DIR/Contents/MacOS/$APP_NAME" \
  "$ROOT_DIR/Sources/main.swift"

cp "$ROOT_DIR/App/Info.plist" "$BUILD_DIR/Contents/Info.plist"
cp "$ROOT_DIR/App/AppIcon.icns" "$BUILD_DIR/Contents/Resources/AppIcon.icns"

echo "Built: $BUILD_DIR"
