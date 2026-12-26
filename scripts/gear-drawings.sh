#!/bin/zsh
# Writes the gear drawings into the asset catalog (025 plan §14 D2), from the
# originals in design/elements/025-new-look/illustrations/, which stay as they
# are. Run by hand after an original changes, never by the build:
#
#   scripts/gear-drawings.sh
#
# Three imagesets per drawing: small, medium and large. Medium has no original
# of its own: it is large with lines of 1.5, as the prototype's squares have.
# Each is its original with four texts replaced, so nothing rests on Xcode resolving `currentColor` or a CSS
# variable: the lines are black, and the shape behind a lens, which hides the
# lines under it, is white. A line drawn at part strength names its color
# again, because iOS draws it at full strength where the color is inherited.
# `GearDrawingView` turns black and white into the theme's colors.
# `GearDrawingAssetTests` holds the result to the originals.

set -euo pipefail

cd "${0:A:h}/.."
ORIGINALS=design/elements/025-new-look/illustrations
GEAR=Trove/Assets.xcassets/Gear

mkdir -p "$GEAR"
cat > "$GEAR/Contents.json" <<'JSON'
{
  "info" : {
    "author" : "xcode",
    "version" : 1
  },
  "properties" : {
    "provides-namespace" : true
  }
}
JSON

for size in small medium large; do
  for original in "$ORIGINALS/${size/medium/large}"/*.svg; do
    name="${original:t:r}-$size"
    mkdir -p "$GEAR/$name.imageset"
    line='stroke-width="1.05"'
    [[ $size == medium ]] && line='stroke-width="1.5"'
    sed -e "s/stroke-width=\"1.05\"/$line/" \
        -e 's/ color="#000"//' \
        -e 's/currentColor/#000/g' \
        -e 's/style="fill: var(--tile, #F3E6D0)"/fill="#fff"/' \
        -e 's/stroke-opacity=/stroke="#000" stroke-opacity=/g' \
        "$original" > "$GEAR/$name.imageset/$name.svg"
    cat > "$GEAR/$name.imageset/Contents.json" <<JSON
{
  "images" : [
    {
      "filename" : "$name.svg",
      "idiom" : "universal"
    }
  ],
  "info" : {
    "author" : "xcode",
    "version" : 1
  },
  "properties" : {
    "preserves-vector-representation" : true,
    "template-rendering-intent" : "original"
  }
}
JSON
  done
done
