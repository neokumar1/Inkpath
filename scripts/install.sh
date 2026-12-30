#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

osascript -e 'if application id "io.github.neokumar1.Inkpath" is running then tell application id "io.github.neokumar1.Inkpath" to quit' >/dev/null 2>&1 || true
for _ in 1 2 3 4 5 6 7 8 9 10; do pgrep -xq Inkpath || break; sleep 0.3; done
rm -rf /Applications/Inkpath.app
ditto build/Inkpath.app /Applications/Inkpath.app
# Now and then macOS is still busy with the old one.
open /Applications/Inkpath.app 2>/dev/null || { sleep 1; open /Applications/Inkpath.app; }
echo "Installed. Inkpath is in your Applications folder and menu bar."
