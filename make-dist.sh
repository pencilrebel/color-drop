#!/bin/bash
# Builds a release ColorDrop.app and packages it (plus the "how to open" note)
# into dist/ColorDrop.zip for a GitHub release. Uses ditto so the app's code
# signature survives zipping.
set -euo pipefail
cd "$(dirname "$0")"

./build-app.sh release

STAGE="dist/Color Drop"
rm -rf dist
mkdir -p "$STAGE"
cp -R ColorDrop.app "$STAGE/"
cp "How to open Color Drop.txt" "$STAGE/"

( cd dist && ditto -c -k --sequesterRsrc --keepParent "Color Drop" "ColorDrop.zip" )
echo "Done -> dist/ColorDrop.zip"
