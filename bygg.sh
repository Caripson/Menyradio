#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")"
mkdir -p build
staging=$(mktemp -d build/.menyradio.XXXXXXXX)
trap 'rm -r "$staging"' EXIT

app="$staging/Menyradio.app"
executable="$app/Contents/MacOS/Menyradio"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Resources/Info.plist "$app/Contents/"
cp Resources/Kanaler.plist Resources/Menyradio.icns LICENSE "$app/Contents/Resources/"

xcrun --sdk macosx clang -arch x86_64 -mmacosx-version-min=10.12 \
    -O2 -fobjc-arc Sources/Menyradio.m -framework Cocoa -framework AVFoundation \
    -o "$staging/x86_64"
xcrun --sdk macosx clang -arch arm64 -mmacosx-version-min=11.0 \
    -O2 -fobjc-arc Sources/Menyradio.m -framework Cocoa -framework AVFoundation \
    -o "$staging/arm64"

xcrun lipo -create "$staging/x86_64" "$staging/arm64" -output "$executable"
case $(xcrun lipo -archs "$executable") in
    'x86_64 arm64'|'arm64 x86_64') ;;
    *) echo "Bygget saknar kod för Intel eller Apple Silicon." >&2; exit 1 ;;
esac
/usr/bin/codesign --force --sign - "$app"
/usr/bin/codesign --verify --strict "$app"

if [[ -e build/Menyradio.app || -L build/Menyradio.app ]]; then
    mv build/Menyradio.app "$staging/previous.app"
fi
mv "$app" build/
echo "Bygget är klart: build/Menyradio.app"
