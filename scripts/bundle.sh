#!/bin/bash
# Builds build/Inkpath.app.
#   TRY=1   a copy to work on, "build/Inkpath Try.app", with settings of its own
set -euo pipefail
cd "$(dirname "$0")/.."

[[ $(uname -m) == arm64 ]] || { echo "Inkpath is for Apple silicon Macs." >&2; exit 1; }
scripts/swift.sh build -c release --product Inkpath
products=$(scripts/swift.sh build -c release --show-bin-path)

app=build/Inkpath${TRY:+ Try}.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Support/Info.plist "$app/Contents/Info.plist"
[[ -z ${TRY:-} ]] || plutil -replace CFBundleIdentifier -string io.github.neokumar1.Inkpath.debug "$app/Contents/Info.plist"
# Assets.car has the icon's dark, clear and tinted looks. See scripts/icon.sh.
cp Support/Assets.car Support/Inkpath.icns LICENSE "$app/Contents/Resources/"
cp "$products/Inkpath" "$app/Contents/MacOS/Inkpath"
codesign --force --options runtime --timestamp=none --sign - "$app"
codesign --verify --strict "$app"
echo "Built $app"
