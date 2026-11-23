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
