#!/bin/zsh
# Runs the parser tests, then builds build/Timer.app.
set -e
cd "${0:A:h}"
app=build/Timer.app
mkdir -p $app/Contents/MacOS
swiftc Sources/Duration.swift Tests/main.swift -o build/tests
build/tests
swiftc -O -parse-as-library -target "$(uname -m)-apple-macosx26.0" Sources/*.swift -o $app/Contents/MacOS/Timer
cat > $app/Contents/Info.plist <<'P'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Timer</string>
<key>CFBundleIdentifier</key><string>local.timer</string>
<key>CFBundleName</key><string>Timer</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSMinimumSystemVersion</key><string>26.0</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
P
codesign --force --sign - $app
echo "Built $PWD/$app"
