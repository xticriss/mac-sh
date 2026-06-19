#!/bin/bash
# Silent Hill 1 — macOS (Apple Silicon) port: clone upstream, apply the macOS
# patches, build, and package dist/Silent Hill.app.
#
# Usage:  ./build_mac.sh "/path/to/Silent Hill (USA)"
#   where that directory contains "Silent Hill (USA).bin" and ".cue".
# Or set SH_GAMEDATA to the same path.
#
# Prereqs: xcode-select --install; brew install sdl2 openal-soft cmake ninja git
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
GAMEDATA_SRC="${1:-${SH_GAMEDATA:-}}"

# Pinned upstream commits the patches in patches/ were generated against.
DECOMP_URL="https://github.com/SlickAmogus/silent-hill-decomp.git"
DECOMP_COMMIT="76ec528"
PSYCROSS_URL="https://github.com/SlickAmogus/PsyCross.git"
PSYCROSS_COMMIT="8f52706"

DECOMP="$ROOT/silent-hill-decomp"
PSYCROSS="$ROOT/pc_port_PsyCross_fork"

fetch_repo() {  # url commit dir
    local url="$1" commit="$2" dir="$3"
    if [ ! -d "$dir/.git" ]; then
        echo "=== Cloning $(basename "$dir") ==="
        git clone "$url" "$dir"
    fi
    git -C "$dir" fetch --depth 1 origin "$commit" 2>/dev/null || git -C "$dir" fetch origin
    git -C "$dir" checkout -q "$commit"
}

echo "=== Fetch upstream (pinned commits) ==="
fetch_repo "$DECOMP_URL"   "$DECOMP_COMMIT"   "$DECOMP"
fetch_repo "$PSYCROSS_URL" "$PSYCROSS_COMMIT" "$PSYCROSS"

echo "=== Apply macOS patches ==="
git -C "$DECOMP"   apply --3way "$ROOT/patches/decomp-macos.patch"   || echo "  (decomp patch already applied?)"
git -C "$PSYCROSS" apply --3way "$ROOT/patches/psycross-macos.patch" || echo "  (psycross patch already applied?)"

echo "=== Configure + build (arm64, clang) ==="
OPENAL="$(brew --prefix openal-soft)"
BUILD="$DECOMP/pc_port/build"
mkdir -p "$BUILD"
PKG_CONFIG_PATH="$OPENAL/lib/pkgconfig" cmake -S "$DECOMP/pc_port" -B "$BUILD" -G Ninja \
    -DPSYCROSS_DIR="$PSYCROSS" \
    -DSH_VERSION=USA \
    -DOPENAL_INCLUDE_DIR="$OPENAL/include" \
    -DOPENAL_LIBRARY="$OPENAL/lib/libopenal.dylib"
ninja -C "$BUILD"

echo "=== Package dist/Silent Hill.app ==="
APP="$ROOT/dist/Silent Hill.app"
rm -rf "$ROOT/dist"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/gamedata"
cp "$BUILD/SilentHillPC" "$APP/Contents/MacOS/SilentHillPC"
cp "$BUILD/config.cfg"   "$APP/Contents/Resources/config.cfg"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>Silent Hill</string>
    <key>CFBundleDisplayName</key><string>Silent Hill</string>
    <key>CFBundleIdentifier</key><string>com.decomp.silenthill</string>
    <key>CFBundleVersion</key><string>1.0</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleExecutable</key><string>SilentHillPC</string>
    <key>NSHighResolutionCapable</key><true/>
    <key>LSMinimumSystemVersion</key><string>11.0</string>
</dict>
</plist>
PLIST

if [ -n "$GAMEDATA_SRC" ] && [ -d "$GAMEDATA_SRC" ]; then
    ln -sf "$GAMEDATA_SRC"/*.bin "$APP/Contents/Resources/gamedata/" 2>/dev/null || true
    ln -sf "$GAMEDATA_SRC"/*.cue "$APP/Contents/Resources/gamedata/" 2>/dev/null || true
    echo "  linked game data from: $GAMEDATA_SRC"
else
    echo "  NOTE: no game data path given. Put 'Silent Hill (USA).bin' + '.cue' in:"
    echo "        $APP/Contents/Resources/gamedata/"
fi

codesign --force --sign - "$APP"
echo
echo "=== Done. Launch with: open \"$APP\" ==="
