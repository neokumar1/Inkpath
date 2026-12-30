#!/bin/bash
# Builds build/Inkpath.app.   CONFIG=debug builds faster and keeps settings of its own.
set -euo pipefail
cd "$(dirname "$0")/.."

[[ $(uname -m) == arm64 ]] || { echo "Inkpath is for Apple silicon Macs." >&2; exit 1; }
config=${CONFIG:-release}
scripts/swift.sh build -c "$config" --product Inkpath
products=$(scripts/swift.sh build -c "$config" --show-bin-path)

app=build/Inkpath.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Support/Info.plist "$app/Contents/Info.plist"
[[ $config != debug ]] || plutil -replace CFBundleIdentifier -string io.github.neokumar1.Inkpath.debug "$app/Contents/Info.plist"
cp Support/Inkpath.icns LICENSE "$app/Contents/Resources/"
cp "$products/Inkpath" "$app/Contents/MacOS/Inkpath"
codesign --force --options runtime --timestamp=none --sign - "$app"
codesign --verify --strict "$app"
echo "Built $app"
