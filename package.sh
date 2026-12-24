#!/bin/sh
# Builds a universal ClickWarden.app and zips it into dist/.
set -e
cd "$(dirname "$0")"
rm -rf dist
app=dist/ClickWarden.app
mkdir -p "$app/Contents/MacOS"
for arch in arm64 x86_64; do
  swiftc -O -target $arch-apple-macos13.0 clickwarden.swift -o dist/clickwarden-$arch
done
lipo -create dist/clickwarden-arm64 dist/clickwarden-x86_64 -output "$app/Contents/MacOS/ClickWarden"
rm dist/clickwarden-arm64 dist/clickwarden-x86_64
version=$("$app/Contents/MacOS/ClickWarden" --version)
cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>io.github.daichunghy.clickwarden</string>
<key>CFBundleName</key><string>ClickWarden</string>
<key>CFBundleExecutable</key><string>ClickWarden</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$version</string>
<key>CFBundleVersion</key><string>$version</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
codesign --force --sign - "$app"
ditto -c -k --keepParent "$app" "dist/ClickWarden-$version.zip"
shasum -a 256 "dist/ClickWarden-$version.zip"
