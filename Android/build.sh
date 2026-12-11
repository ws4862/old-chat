#!/bin/sh
# Build do Old.Chat.apk (manual, sem Gradle): javac + d8 + aapt2 + zipalign + apksigner.
# Requer Android SDK (platform 34 + build-tools 34) e JDK 17+.
set -e
cd "$(dirname "$0")"

SDK=/opt/homebrew/share/android-commandlinetools
[ -f "$SDK/platforms/android-34/android.jar" ] || SDK="${ANDROID_HOME:?SDK nao encontrado}"
PLATFORM="$SDK/platforms/android-34"
BT="$SDK/build-tools/34.0.0"
JAVAC=/opt/homebrew/opt/openjdk@17/bin/javac
[ -x "$JAVAC" ] || JAVAC=javac
export JAVA_HOME=/opt/homebrew/opt/openjdk@17
[ -d "$JAVA_HOME" ] || unset JAVA_HOME

rm -rf build
mkdir -p build/classes build/dex

echo "== javac (Android 4.0+ / API 14) =="
# compile against android.jar; codigo so usa APIs da API 14
$JAVAC -encoding UTF-8 -source 8 -target 8 -nowarn \
    -cp "$PLATFORM/android.jar" -d build/classes $(find src -name '*.java')

echo "== d8 (classes.dex, min-api 14) =="
jar cf build/classes.jar -C build/classes .
"$BT/d8" --min-api 14 --lib "$PLATFORM/android.jar" --output build/dex build/classes.jar

echo "== aapt2 link =="
"$BT/aapt2" link -o build/unsigned.apk \
    -I "$PLATFORM/android.jar" \
    --manifest AndroidManifest.xml \
    --min-sdk-version 14 --target-sdk-version 34

echo "== adiciona classes.dex + zipalign =="
(cd build/dex && zip -q ../unsigned.apk classes.dex)
"$BT/zipalign" -f 4 build/unsigned.apk build/aligned.apk

echo "== assinatura debug (debug.keystore local) =="
KS=debug.keystore
if [ ! -f "$KS" ]; then
  keytool -genkeypair -keystore "$KS" -storepass android -keypass android \
    -alias androiddebugkey -keyalg RSA -keysize 2048 -validity 10000 \
    -dname "CN=Old.Chat Debug,O=Old.Chat,C=BR" >/dev/null 2>&1
fi
"$BT/apksigner" sign --ks "$KS" --ks-pass pass:android --key-pass pass:android \
    --out Old.Chat.apk build/aligned.apk
"$BT/apksigner" verify Old.Chat.apk

echo "OK: Old.Chat.apk ($(wc -c < Old.Chat.apk | tr -d ' ') bytes, min Android 4.0/API 14)"
