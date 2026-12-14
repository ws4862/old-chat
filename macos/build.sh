#!/bin/bash
set -e

echo "Building macOS app bundle (arm64, windowed onedir)..."
rm -rf build dist

if ! python3 -c "import PyInstaller" 2>/dev/null; then
    echo "Installing PyInstaller..."
    pip install pyinstaller
fi

python3 -m PyInstaller \
    --name "OldChat" \
    --windowed \
    --onedir \
    --add-data "data:data" \
    --osx-bundle-identifier "com.felipecarvalho.oldchat" \
    server.py

echo "App bundle created at dist/OldChat.app"
ls -la dist/ 2>/dev/null
