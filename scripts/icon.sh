#!/bin/bash
# Makes Support/Inkpath.icns from Sources/InkpathRender/Icon.swift.
set -euo pipefail
cd "$(dirname "$0")/.."
rm -rf build/Inkpath.iconset
scripts/swift.sh run -c release InkpathRender icon build/Inkpath.iconset
iconutil --convert icns --output Support/Inkpath.icns build/Inkpath.iconset
echo "Made Support/Inkpath.icns"
