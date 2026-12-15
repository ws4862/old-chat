#!/bin/bash
set -e
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP="$SCRIPT_DIR/dist/OldChat.app"
PKGROOT="/tmp/oldchat-pkgroot"
rm -rf "$PKGROOT"
mkdir -p "$PKGROOT/Applications"
cp -R "$APP" "$PKGROOT/Applications/"
xattr -cr "$PKGROOT/Applications/OldChat.app" 2>/dev/null || true
find "$PKGROOT" -name "._*" -delete 2>/dev/null || true
find "$PKGROOT" -name ".DS_Store" -delete 2>/dev/null || true
codesign --force --deep --sign - "$PKGROOT/Applications/OldChat.app"
pkgbuild --root "$PKGROOT" --identifier com.felipecarvalho.oldchat --version 1.2 --install-location / "$SCRIPT_DIR/OldChat.pkg"
echo "OK: $SCRIPT_DIR/OldChat.pkg"
ls -lh "$SCRIPT_DIR/OldChat.pkg"
