#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
work="${BUILD_ROOT:-$PWD/.build/local}"
dest="${1:-$PWD/dist}"
app="$dest/Gõ Việt.app"
if [[ -e "$app" ]]; then
    echo "Đã có $app. Vui lòng chọn thư mục đích mới." >&2
    exit 1
fi
mkdir -p "$work" "$dest"
export CLANG_MODULE_CACHE_PATH="$work/module-cache"
export SWIFTPM_MODULECACHE_OVERRIDE="$CLANG_MODULE_CACHE_PATH"
flags=(--scratch-path "$work/swift" --cache-path "$work/cache" --security-path "$work/security" --config-path "$work/config")
swift test "${flags[@]}"
swift build --configuration release "${flags[@]}"
bin="$(swift build --configuration release "${flags[@]}" --show-bin-path)"
swift Scripts/MakeIcon.swift "$work/GoViet.iconset"
iconutil --convert icns "$work/GoViet.iconset" --output "$work/GoViet.icns"
plutil -lint Info.plist
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
install -m 755 "$bin/GoViet" "$app/Contents/MacOS/GoViet"
install -m 644 Info.plist "$app/Contents/Info.plist"
install -m 644 "$work/GoViet.icns" "$app/Contents/Resources/GoViet.icns"
codesign --force --sign "${SIGN_IDENTITY:--}" --timestamp=none "$app"
codesign --verify --strict --verbose=2 "$app"
echo "Đã tạo $app"
