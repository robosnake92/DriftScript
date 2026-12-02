#!/usr/bin/env bash
# Usage: tools/contact_sheet.sh <output.png> <input.png>...
# Tiles the inputs into one labelled sheet with ImageMagick.
set -euo pipefail
if [ "$#" -lt 2 ]; then
	echo "usage: $0 <output.png> <input.png>..." >&2
	exit 2
fi
out="$1"
shift
mkdir -p "$(dirname "$out")"
magick montage -label '%t' "$@" -tile 3x -geometry 640x360+6+6 -background '#222' \
	-fill white -pointsize 16 "$out"
