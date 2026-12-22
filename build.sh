#!/bin/zsh
set -e
cd "$(dirname "$0")"
A=EdgeGlide.app/Contents
rm -rf EdgeGlide.app   # новый файл, чтобы не портить запущенную копию
mkdir -p $A/MacOS
cat > $A/Info.plist <<'P'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>local.edgeglide</string>
<key>CFBundleName</key><string>EdgeGlide</string>
<key>CFBundleExecutable</key><string>EdgeGlide</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>LSUIElement</key><true/>
</dict></plist>
P
swiftc -O main.swift Tracker.swift Trackpad.swift -o $A/MacOS/EdgeGlide
codesign --force --sign - EdgeGlide.app
