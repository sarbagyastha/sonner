#!/bin/sh
# Renders every image in doc/images. Needs ffmpeg for the animations.
set -e
cd "$(dirname "$0")/.."
rm -rf build/frames
flutter test tool/render_images.dart
for name in demo wait; do
  ffmpeg -loglevel error -y -framerate 50 -i "build/frames/$name/%04d.png" \
    -vf "split[a][b];[a]palettegen=stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle" \
    "doc/images/$name.gif" &
done
wait
