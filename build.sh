#!/bin/bash
# Builds Launchpad Plus.app into the project root.
#
# Optional environment variables:
#   ARCHS          Architectures to build, e.g. "arm64 x86_64" (default: this Mac's)
#   SIGN_IDENTITY  Code signing identity (default: "-", ad-hoc)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="Launchpad Plus"
EXECUTABLE="LaunchpadPlus" # also the module name; must match Info.plist
MIN_MACOS="15.0"
ARCHS="${ARCHS:-$(uname -m)}"
SIGN_IDENTITY="${SIGN_IDENTITY:--}"
SOURCE_DIR="${SCRIPT_DIR}/Launchpad"
APP_BUNDLE="${SCRIPT_DIR}/${APP_NAME}.app"
STAGE_DIR="$(mktemp -d)"
STAGE_APP="${STAGE_DIR}/${APP_NAME}.app"
CONTENTS_DIR="${STAGE_APP}/Contents"
MACOS_DIR="${CONTENTS_DIR}/MacOS"
RESOURCES_DIR="${CONTENTS_DIR}/Resources"

trap 'rm -rf "${STAGE_DIR}"' EXIT

echo "Building ${APP_NAME}.app (${ARCHS})..."

mkdir -p "${MACOS_DIR}" "${RESOURCES_DIR}"

# 1. Compile SwiftUI macOS binary, one slice per architecture
sources=()
while IFS= read -r -d '' source; do
    sources+=("${source}")
done < <(find "${SOURCE_DIR}" -name '*.swift' -print0 | sort -z)

slices=()
pids=()
for arch in ${ARCHS}; do
    slice="${STAGE_DIR}/${EXECUTABLE}-${arch}"
    xcrun --sdk macosx swiftc \
        -O \
        -whole-module-optimization \
        -parse-as-library \
        -swift-version 6 \
        -module-name "${EXECUTABLE}" \
        -target "${arch}-apple-macosx${MIN_MACOS}" \
        -framework SwiftUI \
        -framework AppKit \
        -framework ServiceManagement \
        -lsqlite3 \
        "${sources[@]}" \
        -o "${slice}" &
    pids+=($!)
    slices+=("${slice}")
done
for pid in "${pids[@]}"; do wait "${pid}"; done
lipo -create "${slices[@]}" -output "${MACOS_DIR}/${EXECUTABLE}"

# 2. Compile the light/dark AppIcon (AppIcon.icns + Assets.car) from the Icon Composer artwork
xcrun actool "${SOURCE_DIR}/AppIcon.icon" \
    --compile "${RESOURCES_DIR}" \
    --app-icon AppIcon \
    --include-all-app-icons \
    --platform macosx \
    --target-device mac \
    --minimum-deployment-target "${MIN_MACOS}" \
    --output-partial-info-plist "${STAGE_DIR}/icon.plist" \
    --output-format human-readable-text --errors --warnings >/dev/null

# 3. Copy Info.plist and localizations
cp "${SCRIPT_DIR}/Resources/Info.plist" "${CONTENTS_DIR}/Info.plist"
for lproj in "${SOURCE_DIR}"/*.lproj; do
    ditto --norsrc "${lproj}" "${RESOURCES_DIR}/$(basename "${lproj}")"
done

# 4. Strip extended attributes and sign in clean staging dir (avoids external-drive xattr issues)
xattr -cr "${STAGE_APP}"
sign_args=(--force --options runtime --sign "${SIGN_IDENTITY}")
if [[ "${SIGN_IDENTITY}" != "-" ]]; then
    sign_args+=(--timestamp) # required for notarization
fi
codesign "${sign_args[@]}" "${STAGE_APP}"
codesign --verify --deep --strict "${STAGE_APP}"

# 5. Copy signed bundle into project directory
rm -rf "${APP_BUNDLE}"
ditto --norsrc "${STAGE_APP}" "${APP_BUNDLE}"

echo "Built successfully: ${APP_BUNDLE}"
