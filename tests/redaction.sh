#!/bin/bash
# Proves that covered, blurred and cropped pixels are gone from every template.
# Needs a running Wayland session: a window covers the screen for about 15 s.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
mkdir "$work/out"
cp "$here/redaction/shell.qml" "$work/shell.qml"
ln -s "$(dirname "$here")" "$work/repo"

# The secret is pure green: one block, and thin lines for pixelate and blur.
magick -size 1920x1080 xc:'#404048' "$work/plain.png"
magick "$work/plain.png" -fill '#00ff00' -draw 'rectangle 1000,480 1500,700' "$work/solid.png"
magick "$work/plain.png" \
  -fill '#ff00ff' -draw 'rectangle 1000,480 1500,700' -fill '#00ff00' \
  -draw "$(for x in $(seq 1000 12 1488); do printf 'rectangle %d,480 %d,700 ' "$x" $((x + 5)); done)" "$work/lines.png"

timeout 55 quickshell -p "$work" --no-color >"$work/log" 2>&1 || true

failed=0 count=0
for file in "$work"/out/*.png; do
  name=$(basename "$file" .png) count=$((count + 1))
  green=$(magick "$file" -alpha off -fuzz 12% -fill black +opaque '#00ff00' -fill white -opaque '#00ff00' -colorspace gray -format '%[fx:round(mean*w*h)]' info:)
  if [[ $name == open-* ]]; then
    (( green > 500 )) || { echo "FAIL $name: the mark should be visible here"; failed=1; }
  elif (( green > 0 )); then
    echo "FAIL $name: $green pixels of the mark survived"; failed=1
  fi
done
(( count == 45 )) || { echo "FAIL rendered $count of 45 pictures"; tail -5 "$work/log"; failed=1; }
(( failed )) || echo "ok   $count pictures, no covered pixel survived"
exit $failed
