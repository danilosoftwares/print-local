#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")"

APP="Print Local.app"
MODE="${1:-native}"
HOST="$(uname -m)"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
mkdir -p Resources

compile() {
  local arch="$1"
  local output="$2"
  shift 2
  swiftc -swift-version 5 -O -target "${arch}-apple-macosx14.0" "$@" -o "$output"
}

compile "$HOST" /tmp/render-print-icon \
  -parse-as-library \
  Sources/L10n.swift \
  Sources/MarkIcon.swift \
  tools/RenderIcons.swift \
  -framework AppKit \
  -framework ImageIO \
  -framework UniformTypeIdentifiers
/tmp/render-print-icon Resources

app_sources=(
  Sources/L10n.swift
  Sources/MarkIcon.swift
  Sources/Models.swift
  Sources/Renderer.swift
  Sources/Hotkey.swift
  Sources/Capture.swift
  Sources/Toolbar.swift
  Sources/Canvas.swift
  Sources/main.swift
)
app_frameworks=(
  -framework AppKit
  -framework ScreenCaptureKit
  -framework Carbon
  -framework CoreText
  -framework ImageIO
  -framework UniformTypeIdentifiers
)

if [[ "$MODE" == "universal" ]]; then
  compile arm64 /tmp/PrintLocal-arm64 "${app_sources[@]}" "${app_frameworks[@]}"
  compile x86_64 /tmp/PrintLocal-x86_64 "${app_sources[@]}" "${app_frameworks[@]}"
  lipo -create /tmp/PrintLocal-arm64 /tmp/PrintLocal-x86_64 -output "$APP/Contents/MacOS/PrintLocal"
  lipo -info "$APP/Contents/MacOS/PrintLocal"
else
  compile "$HOST" "$APP/Contents/MacOS/PrintLocal" "${app_sources[@]}" "${app_frameworks[@]}"
fi

cp Info.plist "$APP/Contents/Info.plist"
printf 'APPL????' > "$APP/Contents/PkgInfo"

if [[ -n "${VERSION:-}" ]]; then
  /usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$APP/Contents/Info.plist"
fi
if [[ -n "${BUILD:-}" ]]; then
  /usr/libexec/PlistBuddy -c "Set :CFBundleVersion $BUILD" "$APP/Contents/Info.plist"
fi

if [[ -f Resources/AppIcon.icns ]]; then
  cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
fi

for lang in en es pt-BR zh-Hant; do
  mkdir -p "$APP/Contents/Resources/${lang}.lproj"
  cp "Resources/${lang}.lproj/InfoPlist.strings" "$APP/Contents/Resources/${lang}.lproj/InfoPlist.strings"
done

xattr -cr "$APP" || true
codesign --force --deep --sign - "$APP"
echo "OK: $(pwd)/$APP"
