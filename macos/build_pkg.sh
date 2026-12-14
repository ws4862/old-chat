#!/bin/bash
set -e
# Build .pkg from .app bundle
APP="dist/OldChat.app"
PKGROOT="/tmp/pkgroot"
rm -rf "$PKGROOT"
mkdir -p "$PKGROOT/Applications"
cp -R "$APP" "$PKGROOT/Applications/"
pkgbuild --root "$PKGROOT" --identifier com.felipecarvalho.oldchat --version 1.1 --install-location / macos/OldChat.pkg
echo "Created macos/OldChat.pkg"
