#!/bin/bash
# Draws the README's pictures of made-up days again. Needs ffmpeg.
# docs/pictures/window-gallery.jpg is a screenshot of "make try".
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

scripts/swift.sh run -c release InkpathRender replay "$work/replay"
scripts/swift.sh run -c release InkpathRender looks "$work/looks"
# The finished print stays for a while before it starts again.
ffmpeg -loglevel error -y -framerate 20 -i "$work/replay/%03d.png" \
    -vf "scale=900:-1:flags=lanczos,tpad=stop_mode=clone:stop_duration=3,split[a][b];[a]palettegen=max_colors=64:stats_mode=full[p];[b][p]paletteuse=dither=none:diff_mode=rectangle" \
    docs/pictures/replay.gif
for style in ink night contour; do
    sips -s format jpeg -s formatOptions 85 -Z 1000 "$work/looks/$style-normal.png" --out "docs/pictures/$style.jpg" >/dev/null
done
