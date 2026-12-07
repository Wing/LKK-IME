#!/bin/bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
SOURCE="$ROOT/Resources/Brand"
APP="$1"
WORK=$(mktemp -d "${TMPDIR:-/tmp}/lkk-brand.XXXXXX")

render() {
  sips -s format png "$SOURCE/$1.svg" --out "$WORK/$1.png" >/dev/null
}

make_icns() {
  local name="$1" output="$2" scale logical px suffix
  local set="$WORK/$name.iconset"
  mkdir -p "$set"
  for logical in 16 32 128 256 512; do
    for scale in 1 2; do
      px=$((logical * scale))
      suffix=""; [[ "$scale" == 1 ]] || suffix="@2x"
      sips -z "$px" "$px" "$WORK/$name.png" --out "$set/icon_${logical}x${logical}${suffix}.png" >/dev/null
    done
  done
  iconutil -c icns "$set" -o "$output"
}

for name in app-angel app-devil phrase-angel phrase-devil menu-system; do render "$name"; done
RES="$APP/Contents/Resources"
PREF="$APP/Contents/SharedSupport/Preferences.app/Contents/Resources"
PHRASE="$APP/Contents/SharedSupport/PhraseEditor.app/Contents/Resources"
for directory in "$RES" "$PREF" "$PHRASE"; do
  test -d "$directory"
done
make_icns app-angel "$RES/LKK.icns"
make_icns menu-system "$RES/LKKMenu-015.icns"
cp "$RES/LKKMenu-015.icns" "$RES/LKK16.icns"
cp "$RES/LKKMenu-015.icns" "$RES/LKK32.icns"
cp "$RES/LKK.icns" "$PREF/LKK.icns"
make_icns phrase-angel "$PHRASE/PhraseEditor.icns"
for directory in "$RES" "$PREF"; do
  cp "$WORK/app-angel.png" "$directory/LKKBrandAngel.png"
  cp "$WORK/app-devil.png" "$directory/LKKBrandDevil.png"
done
cp "$WORK/phrase-angel.png" "$PHRASE/LKKBrandAngel.png"
cp "$WORK/phrase-devil.png" "$PHRASE/LKKBrandDevil.png"
mkdir -p "$RES/Brand"
cp "$SOURCE/"*.svg "$RES/Brand/"
for name in menu-angel menu-devil; do
  # Render approved wing paths in white, without changing the source artwork.
  sed 's/#000000/#FFFFFF/g' "$SOURCE/$name.svg" > "$WORK/$name.svg"
  sips -s format png "$WORK/$name.svg" --out "$RES/Brand/$name.png" >/dev/null
done
# The legacy NIB image is a static fallback; the About controller loads its
# approved local vector animation only while displaying the About window.
sips -s format jpeg "$WORK/app-angel.png" --out "$RES/About.jpg" >/dev/null
printf 'PASS: generated final App, input-source and phrase-editor icon assets\n'
