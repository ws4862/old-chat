#!/bin/bash
set -e
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(dirname "$SCRIPT_DIR")"
SRC="$SCRIPT_DIR/src/main.swift"
BUILD="$SCRIPT_DIR/build"
APP="$SCRIPT_DIR/dist/OldChat.app"
rm -rf "$BUILD" "$SCRIPT_DIR/dist"
mkdir -p "$BUILD" "$APP/Contents/MacOS" "$APP/Contents/Resources"
SDK="$(xcrun --sdk macosx --show-sdk-path 2>/dev/null || true)"
echo "Compilando arm64..."
swiftc -O ${SDK:+-sdk "$SDK"} -target arm64-apple-macosx13.0 -o "$BUILD/OldChat-arm64" "$SRC"
echo "Compilando x86_64 (Intel)..."
swiftc -O ${SDK:+-sdk "$SDK"} -target x86_64-apple-macosx13.0 -o "$BUILD/OldChat-x86_64" "$SRC"
echo "Unindo em binario universal..."
lipo -create "$BUILD/OldChat-arm64" "$BUILD/OldChat-x86_64" -output "$APP/Contents/MacOS/OldChat"
chmod +x "$APP/Contents/MacOS/OldChat"
cp "$SCRIPT_DIR/src/Info.plist" "$APP/Contents/Info.plist"
printf 'APPL????' > "$APP/Contents/PkgInfo"
# Icone a partir do logo.svg (best effort)
LOGO="$ROOT/logo.svg"
if [ -f "$LOGO" ]; then
  ICONSET="$BUILD/AppIcon.iconset"
  mkdir -p "$ICONSET" "$BUILD/thumb"
  if sips -z 1024 1024 "$LOGO" --out "$ICONSET/icon_512x512@2x.png" >/dev/null 2>&1; then
    sips -z 512 512 "$ICONSET/icon_512x512@2x.png" --out "$ICONSET/icon_512x512.png" >/dev/null 2>&1 || true
    sips -z 256 256 "$ICONSET/icon_512x512@2x.png" --out "$ICONSET/icon_256x256.png" >/dev/null 2>&1 || true
    sips -z 256 256 "$ICONSET/icon_512x512@2x.png" --out "$ICONSET/icon_128x128@2x.png" >/dev/null 2>&1 || true
    sips -z 128 128 "$ICONSET/icon_512x512@2x.png" --out "$ICONSET/icon_128x128.png" >/dev/null 2>&1 || true
    sips -z 64 64 "$ICONSET/icon_512x512@2x.png" --out "$ICONSET/icon_32x32@2x.png" >/dev/null 2>&1 || true
    sips -z 32 32 "$ICONSET/icon_512x512@2x.png" --out "$ICONSET/icon_32x32.png" >/dev/null 2>&1 || true
    sips -z 32 32 "$ICONSET/icon_512x512@2x.png" --out "$ICONSET/icon_16x16@2x.png" >/dev/null 2>&1 || true
    sips -z 16 16 "$ICONSET/icon_512x512@2x.png" --out "$ICONSET/icon_16x16.png" >/dev/null 2>&1 || true
    if iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns" 2>/dev/null; then
      /usr/libexec/PlistBuddy -c "Delete :CFBundleIconFile" "$APP/Contents/Info.plist" 2>/dev/null || true
      /usr/libexec/PlistBuddy -c "Add :CFBundleIconFile string AppIcon.icns" "$APP/Contents/Info.plist" 2>/dev/null || true
      echo "Icone gerado."
    else
      echo "Aviso: nao deu para gerar o .icns (seguindo sem icone custom)."
    fi
  else
    echo "Aviso: sips nao rasterizou o logo.svg (seguindo sem icone custom)."
  fi
fi
xattr -cr "$APP" 2>/dev/null || true
find "$APP" -name ".DS_Store" -delete 2>/dev/null || true
codesign --force --deep --sign - "$APP"
xattr -dr com.apple.quarantine "$APP" 2>/dev/null || true
echo "OK: $APP"
file "$APP/Contents/MacOS/OldChat"
lipo -info "$APP/Contents/MacOS/OldChat"
