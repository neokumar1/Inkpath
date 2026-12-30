#!/bin/bash
# Draws the README's pictures of made-up days again. Needs ffmpeg.
# docs/pictures/window-*.jpg are screenshots of "make try".
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

mkdir "$work/stamp"
scripts/swift.sh run -c release InkpathRender replay "$work/replay"
scripts/swift.sh run -c release InkpathRender looks "$work/looks"
scripts/swift.sh run -c release InkpathRender dark "$work/dark"
scripts/swift.sh run -c release InkpathRender postcards "$work/postcards" eiffel
INKPATH_FRAMES="$work/stamp" INKPATH_WAY=0 INKPATH_TIMES="$(seq -s ' ' 0.3 0.05 6.3)" scripts/swift.sh test --filter frames
# The finished print stays for a while before it starts again.
ffmpeg -loglevel error -y -framerate 20 -i "$work/replay/%03d.png" \
    -vf "scale=900:-1:flags=lanczos,tpad=stop_mode=clone:stop_duration=3,split[a][b];[a]palettegen=max_colors=64:stats_mode=full[p];[b][p]paletteuse=dither=none:diff_mode=rectangle" \
    docs/pictures/replay.gif
ffmpeg -loglevel error -y -framerate 20 -pattern_type glob -i "$work/stamp/*.png" \
    -vf "crop=560:560,tpad=stop_mode=clone:stop_duration=2.5,split[a][b];[a]palettegen=max_colors=96:stats_mode=full[p];[b][p]paletteuse=dither=none:diff_mode=rectangle" \
    docs/pictures/stamp.gif
sips -s format jpeg -s formatOptions 85 -Z 1200 "$work/postcards/eiffel-wide.png" --out docs/pictures/postcard.jpg >/dev/null
for style in ink contour; do
    sips -s format jpeg -s formatOptions 85 -Z 1000 "$work/dark/$style-normal.png" --out "docs/pictures/$style-dark.jpg" >/dev/null
done
for style in ink night contour; do
    sips -s format jpeg -s formatOptions 85 -Z 1000 "$work/looks/$style-normal.png" --out "docs/pictures/$style.jpg" >/dev/null
done
