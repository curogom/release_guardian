#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

source_icon=assets/branding/guardian-icon.svg
magick -background none -density 192 "$source_icon" -resize 64x64 -strip PNG24:web/favicon.png
for size in 192 512; do
  magick -background none -density 192 "$source_icon" -resize "${size}x${size}" -strip "PNG24:web/icons/Icon-${size}.png"
  magick -background none -density 192 "$source_icon" -resize "${size}x${size}" -strip "PNG24:web/icons/Icon-maskable-${size}.png"
done
app_icon=macos/Runner/Assets.xcassets/AppIcon.appiconset
for size in 16 32 64 128 256 512 1024; do
  magick -background none -density 192 "$source_icon" -resize "${size}x${size}" -strip "PNG24:$app_icon/app_icon_${size}.png"
done

mobile_source="$(mktemp -d)"
trap 'rm -f "$mobile_source/icon.svg" "$mobile_source/icon.png"; rmdir "$mobile_source"' EXIT
sed '1s/width="512" height="512"/width="1024" height="1024"/' "$source_icon" > "$mobile_source/icon.svg"
sips -s format png "$mobile_source/icon.svg" --out "$mobile_source/icon.png" >/dev/null
ios_icons=ios/Runner/Assets.xcassets/AppIcon.appiconset
python3 - "$ios_icons/Contents.json" <<'PY' |
from pathlib import Path
import json
import sys

for image in json.loads(Path(sys.argv[1]).read_text())["images"]:
    points = float(image["size"].split("x")[0])
    scale = int(image["scale"].removesuffix("x"))
    print(image["filename"], round(points * scale))
PY
while read -r filename size; do
  magick "$mobile_source/icon.png" -resize "${size}x${size}" -strip "PNG24:$ios_icons/$filename"
done

ios_launch=ios/Runner/Assets.xcassets/LaunchImage.imageset
magick "$mobile_source/icon.png" -resize 80x80 -strip "PNG24:$ios_launch/LaunchImage.png"
for scale in 2 3; do
  size=$((80 * scale))
  magick "$mobile_source/icon.png" -resize "${size}x${size}" -strip "PNG24:$ios_launch/LaunchImage@${scale}x.png"
done

android_res=android/app/src/main/res
for spec in mdpi:48 hdpi:72 xhdpi:96 xxhdpi:144 xxxhdpi:192; do
  density="${spec%:*}"
  size="${spec#*:}"
  icon="$android_res/mipmap-$density/ic_launcher"
  magick "$mobile_source/icon.png" -resize "${size}x${size}" -strip "PNG24:$icon.png"
  magick "$icon.png" \( -size "${size}x${size}" xc:none -fill white \
    -draw "circle $((size / 2)),$((size / 2)) $((size / 2)),0" \) \
    -alpha off -compose CopyOpacity -composite -strip "PNG32:${icon}_round.png"
done

mkdir -p "$android_res/drawable-nodpi"
magick -background '#102333' "$mobile_source/icon.png" -resize 284x284 \
  -gravity center -extent 432x432 -strip "PNG24:$android_res/drawable-nodpi/ic_launcher_foreground.png"
