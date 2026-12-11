#!/bin/sh
# Build do OldChat J2ME (.jar + .jad) usando JDK 8 + stubs MIDP (sem WTK).
# Pre-requisito: javac do JDK 8 (o pacote do Temurin 8 pode ser extraido do
# cache do Homebrew; ver JAVAC8 abaixo). Uso: sh build.sh
set -e
cd "$(dirname "$0")"
JAVAC8="${JAVAC8:-/tmp/ocjdk8/Library/Java/JavaVirtualMachines/temurin-8.jdk/Contents/Home/bin/javac}"
JAR8="${JAR8:-$(dirname "$JAVAC8")/jar}"
rm -rf build; mkdir -p build/stubs build/classes
find stubs -name "*.java" > build/sources.txt
"$JAVAC8" -source 6 -target 6 -nowarn -d build/stubs @build/sources.txt
"$JAVAC8" -source 6 -target 6 -nowarn -cp build/stubs -d build/classes OldChatMidlet.java ChatCanvas.java
printf 'Manifest-Version: 1.0\nMIDlet-Name: Old.Chat\nMIDlet-Version: 1.0.0\nMIDlet-Vendor: Old.Chat\nMIDlet-1: Old.Chat,,OldChatMidlet\nMicroEdition-Profile: MIDP-2.0\nMicroEdition-Configuration: CLDC-1.1\n' > build/MANIFEST.MF
"$JAR8" cfm OldChat.jar build/MANIFEST.MF -C build/classes .
SIZE=$(wc -c < OldChat.jar | tr -d ' ')
printf 'MIDlet-Name: Old.Chat\nMIDlet-Version: 1.0.0\nMIDlet-Vendor: Old.Chat\nMIDlet-1: Old.Chat,,OldChatMidlet\nMIDlet-Jar-URL: OldChat.jar\nMIDlet-Jar-Size: %s\nMicroEdition-Profile: MIDP-2.0\nMicroEdition-Configuration: CLDC-1.1\n' "$SIZE" > OldChat.jad
echo "OK: OldChat.jar ($(wc -c < OldChat.jar | tr -d ' ') bytes) + OldChat.jad"
