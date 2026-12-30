#!/bin/bash
# Compiles and runs the XCTest suite without an Xcode project.
# Extra arguments go to xctest, e.g. -XCTest LaunchpadPlusTests.ActivationSettingsTests
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT

TARGET="$(uname -m)-apple-macosx15.0"
PLATFORM="$(xcrun --sdk macosx --show-sdk-platform-path)"
BUNDLE="$STAGE/LaunchpadPlusTests.xctest"
mkdir -p "$BUNDLE/Contents/MacOS"

sources=()
while IFS= read -r -d '' source; do
    sources+=("$source")
done < <(find "$ROOT/Launchpad" -name '*.swift' ! -name 'LaunchpadApp.swift' -print0 | sort -z)

# 1. App code as a testable library (everything except the @main entry point)
xcrun --sdk macosx swiftc -Onone -whole-module-optimization -num-threads 4 -enable-testing -parse-as-library -swift-version 6 \
    -target "$TARGET" -module-name LaunchpadPlus \
    -emit-library -emit-module -emit-module-path "$STAGE/LaunchpadPlus.swiftmodule" \
    -Xlinker -install_name -Xlinker "$STAGE/libLaunchpadPlus.dylib" \
    -lsqlite3 "${sources[@]}" -o "$STAGE/libLaunchpadPlus.dylib"

# 2. Test bundle
xcrun --sdk macosx swiftc -Onone -whole-module-optimization -num-threads 4 -parse-as-library -swift-version 6 \
    -target "$TARGET" -module-name LaunchpadPlusTests \
    -I "$STAGE" -L "$STAGE" -lLaunchpadPlus \
    -F "$PLATFORM/Developer/Library/Frameworks" \
    -I "$PLATFORM/Developer/usr/lib" -L "$PLATFORM/Developer/usr/lib" \
    -framework XCTest \
    -emit-library -Xlinker -bundle \
    "$ROOT"/Tests/*.swift -o "$BUNDLE/Contents/MacOS/LaunchpadPlusTests"

cat > "$BUNDLE/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleExecutable</key><string>LaunchpadPlusTests</string>
	<key>CFBundleIdentifier</key><string>waikiki.program.LaunchpadTests</string>
	<key>CFBundlePackageType</key><string>BNDL</string>
</dict>
</plist>
PLIST

# 3. Run. UserDefaults go to xctest's own domain, not the app's, and the throwaway home
#    keeps layout exports out of ~/Documents. Tests share both that domain and singletons,
#    so they run in one process; don't run this script twice at the same time.
mkdir -p "$STAGE/home/Documents"
CFFIXED_USER_HOME="$STAGE/home" xcrun xctest "$@" "$BUNDLE"
