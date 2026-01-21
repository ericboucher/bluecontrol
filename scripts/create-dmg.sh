#!/bin/bash

# BlueControl DMG Creator
# Usage: ./scripts/create-dmg.sh [path-to-app]

set -e

APP_NAME="BlueControl"
VERSION="1.0.0"
DMG_NAME="${APP_NAME}-${VERSION}"
DMG_DIR="dist"
DMG_PATH="${DMG_DIR}/${DMG_NAME}.dmg"
VOLUME_NAME="${APP_NAME}"

# Get app path from argument or use default build location
if [ -n "$1" ]; then
    APP_PATH="$1"
else
    # Try common build locations
    if [ -d "build/Build/Products/Release/${APP_NAME}.app" ]; then
        APP_PATH="build/Build/Products/Release/${APP_NAME}.app"
    elif [ -d "~/Library/Developer/Xcode/DerivedData/${APP_NAME}*/Build/Products/Release/${APP_NAME}.app" ]; then
        APP_PATH=$(ls -d ~/Library/Developer/Xcode/DerivedData/${APP_NAME}*/Build/Products/Release/${APP_NAME}.app 2>/dev/null | head -1)
    else
        echo "❌ Error: Could not find ${APP_NAME}.app"
        echo ""
        echo "Usage: $0 [path-to-app]"
        echo ""
        echo "Example:"
        echo "  $0 /path/to/${APP_NAME}.app"
        echo ""
        echo "Or build first with:"
        echo "  xcodebuild -scheme ${APP_NAME} -configuration Release"
        exit 1
    fi
fi

# Verify app exists
if [ ! -d "$APP_PATH" ]; then
    echo "❌ Error: App not found at: $APP_PATH"
    exit 1
fi

echo "📦 Creating DMG for ${APP_NAME}..."
echo "   App: $APP_PATH"

# Create dist directory
mkdir -p "$DMG_DIR"

# Remove old DMG if exists
rm -f "$DMG_PATH"

# Create temporary directory for DMG contents
TEMP_DIR=$(mktemp -d)
echo "   Temp: $TEMP_DIR"

# Copy app to temp directory
cp -R "$APP_PATH" "$TEMP_DIR/"

# Create Applications symlink
ln -s /Applications "$TEMP_DIR/Applications"

# Create DMG
echo "   Creating DMG..."
hdiutil create -volname "$VOLUME_NAME" \
    -srcfolder "$TEMP_DIR" \
    -ov -format UDZO \
    "$DMG_PATH"

# Clean up
rm -rf "$TEMP_DIR"

# Get file size
SIZE=$(du -h "$DMG_PATH" | cut -f1)

echo ""
echo "✅ DMG created successfully!"
echo "   📍 Location: $DMG_PATH"
echo "   📦 Size: $SIZE"
echo ""
echo "Next steps:"
echo "  1. Test the DMG by opening it"
echo "  2. For distribution, consider code signing and notarization"
echo ""
