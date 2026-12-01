#!/usr/bin/env bash
set -e

DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )/.." && pwd )"
cd "$DIR"

echo "🔨 Compilazione TopNotch Shuffle (Release)..."
if [ -d "/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk" ] && [ -z "$SDKROOT" ]; then
    export SDKROOT="/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk"
fi
swift build -c release

APP_NAME="TopNotch Shuffle.app"
CONTENTS_DIR="$APP_NAME/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

echo "📦 Creazione bundle macOS..."
rm -rf "$APP_NAME"
mkdir -p "$MACOS_DIR"
mkdir -p "$RESOURCES_DIR"

# Copy binary
cp ".build/release/TopNotchShuffle" "$MACOS_DIR/TopNotchShuffle"
chmod +x "$MACOS_DIR/TopNotchShuffle"

# Copy Info.plist
cp "Resources/Info.plist" "$CONTENTS_DIR/Info.plist"

# Copy Icon
if [ -f "Resources/AppIcon.icns" ]; then
    cp "Resources/AppIcon.icns" "$RESOURCES_DIR/AppIcon.icns"
fi

# Codesign ad-hoc
echo "🔏 Firma del bundle (ad-hoc)..."
codesign --force --deep -s - "$APP_NAME"

echo "✅ '$APP_NAME' creato con successo in: $DIR/$APP_NAME"
echo ""
echo "Per installare l'app nella cartella Applicazioni:"
echo "  cp -R \"$APP_NAME\" /Applications/"
echo ""
echo "Per avviare l'app subito:"
echo "  open \"$APP_NAME\""
