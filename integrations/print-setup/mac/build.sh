#!/bin/bash
set -eu
dir=$(cd "$(dirname "$0")" && pwd)
app="$1/FindEZ Print Setup.app"
mkdir -p "$app/Contents/MacOS"
clang -arch arm64 -arch x86_64 -mmacosx-version-min=13.0 -fobjc-arc -Wno-deprecated-declarations -framework Cocoa -framework ApplicationServices -lcups "$dir/main.m" -o "$app/Contents/MacOS/PrintSetup"
cp "$dir/Info.plist" "$app/Contents/Info.plist"
codesign --force --options runtime --timestamp --sign "Developer ID Application: Vinod Rex (Y68YH9U95S)" "$app"
ditto -c -k --sequesterRsrc --keepParent "$app" "$1/FindEZ-Print-Setup-mac.zip"
