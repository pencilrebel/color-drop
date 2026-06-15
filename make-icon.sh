#!/bin/bash
# Builds img/AppIcon.icns — the pencil centered on a solid WHITE square — for the
# app bundle icon (Finder, permission dialogs, Screen Recording list). The menu
# bar icon is separate (a white template image) and is not affected.
set -euo pipefail
cd "$(dirname "$0")"

SRC="img/pencil.png"
MASTER="img/AppIcon-1024.png"
ICONSET="img/AppIcon.iconset"
ICNS="img/AppIcon.icns"

# 1. Master art. By default we keep whatever is already in $MASTER (it may be
#    hand-edited). Pass --from-pencil to (re)generate it from img/pencil.png.
if [ "${1:-}" = "--from-pencil" ] || [ ! -f "$MASTER" ]; then
python3 - "$SRC" "$MASTER" <<'PY'
import sys
from PIL import Image

src, out = sys.argv[1], sys.argv[2]
S = 1024
pencil = Image.open(src).convert("RGBA")

# Scale the pencil to ~78% of the canvas height, keep aspect.
target_h = int(S * 0.78)
scale = target_h / pencil.height
new = pencil.resize((max(1, int(pencil.width * scale)), target_h), Image.LANCZOS)

canvas = Image.new("RGBA", (S, S), (255, 255, 255, 255))  # solid white
x = (S - new.width) // 2
y = (S - new.height) // 2
canvas.alpha_composite(new, (x, y))
canvas.convert("RGB").save(out)
print("wrote", out)
PY
else
    echo "Using existing $MASTER (pass --from-pencil to regenerate it)."
fi

# 2. Generate the iconset at all required sizes.
rm -rf "$ICONSET"; mkdir -p "$ICONSET"
for size in 16 32 128 256 512; do
    sips -z $size $size "$MASTER" --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
    d=$((size * 2))
    sips -z $d $d "$MASTER" --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
done

# 3. Pack into .icns.
iconutil -c icns "$ICONSET" -o "$ICNS"
rm -rf "$ICONSET"
echo "Done -> $ICNS"
