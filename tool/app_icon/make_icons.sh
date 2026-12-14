#!/usr/bin/env bash
# Builds every Ghar AI app icon from the vector logo, ghar_ai/c_letter.svg.
#
#   ./tool/app_icon/make_icons.sh
#
# macOS with Google Chrome: Chrome draws the SVG (with transparency, which
# sips cannot), sips resizes. Override the browser with CHROME=/path.
set -euo pipefail
cd "$(dirname "$0")/../.."
CHROME="${CHROME:-/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}"
SRC="tool/app_icon/ghar_ai/c_letter.svg"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# The variants, as SVGs cut from the one source:
#   square      the whole artwork, full bleed (Play, iOS, the in-app logo)
#   rounded     the same in a rounded square, circle in a circle (Android 7)
#   foreground  the mark alone, for Android 8+: its violet is a separate layer
#   mono        the mark alone in one colour, for Android 13+ themed icons
# An adaptive icon is only sure to show a 66 dp circle of its 108 dp. The
# mark reaches 370 from the centre of the 1024 artwork, so the two layers are
# drawn on a 1230 canvas: 1230 x 66 / 108 / 2 = 376.
python3 - "$SRC" "$TMP" <<'PY'
import re, sys
src, out = sys.argv[1:]
svg = open(src).read()
background = '<rect width="1024" height="1024" fill="url(#g)"/>'
assert svg.count(background) == 1, 'the source lost its background rect'
def write(name, text): open(f'{out}/{name}.svg', 'w').write(text)
write('square', svg)
write('rounded', svg.replace('<svg ', '<svg style="clip-path:inset(0 round 225px)" ', 1))
write('circle', svg.replace('<svg ', '<svg style="clip-path:circle(512px)" ', 1))
mark = svg.replace(background, '').replace('viewBox="0 0 1024 1024"', 'viewBox="-103 -103 1230 1230"')
write('foreground', mark)
write('mono', mark.replace('url(#a)', '#fff'))
PY
for name in square rounded circle foreground mono; do
  "$CHROME" --headless --disable-gpu --hide-scrollbars --force-device-scale-factor=1 \
    --default-background-color=00000000 --window-size=1024,1024 \
    --screenshot="$TMP/$name.png" "file://$TMP/$name.svg" >/dev/null 2>&1
done

# variant, size, out
make() { sips -z "$2" "$2" "$TMP/$1.png" --out "$3" >/dev/null; }

RES="android/app/src/main/res"
# Adaptive layers: 108 dp per density. The background is
# drawable/ic_launcher_background.xml, the artwork's gradient.
for pair in mdpi:108 hdpi:162 xhdpi:216 xxhdpi:324 xxxhdpi:432; do
  d="${pair%%:*}"; px="${pair##*:}"
  make foreground "$px" "$RES/mipmap-$d/ic_launcher_foreground.png"
  make mono "$px" "$RES/mipmap-$d/ic_launcher_monochrome.png"
done
# Android 7 and older: plain 48 dp icons, shaped here.
for pair in mdpi:48 hdpi:72 xhdpi:96 xxhdpi:144 xxxhdpi:192; do
  d="${pair%%:*}"; px="${pair##*:}"
  make rounded "$px" "$RES/mipmap-$d/ic_launcher.png"
  make circle "$px" "$RES/mipmap-$d/ic_launcher_round.png"
done

# Through JPEG and back, at full quality, to drop the alpha channel: the App
# Store rejects an icon that has one, even a fully opaque one.
sips -s format jpeg -s formatOptions 100 "$TMP/square.png" --out "$TMP/square.jpg" >/dev/null
sips -s format png "$TMP/square.jpg" --out "$TMP/opaque.png" >/dev/null
IOS="ios/Runner/Assets.xcassets/AppIcon.appiconset"
for pair in 20x20@1x:20 20x20@2x:40 20x20@3x:60 29x29@1x:29 29x29@2x:58 \
            29x29@3x:87 40x40@1x:40 40x40@2x:80 40x40@3x:120 60x60@2x:120 \
            60x60@3x:180 76x76@1x:76 76x76@2x:152 83.5x83.5@2x:167 1024x1024@1x:1024; do
  make opaque "${pair##*:}" "$IOS/Icon-App-${pair%%:*}.png"
done

# The About sheet's logo (lib/widgets/about_bottom_sheet.dart).
mkdir -p assets/brand
make square 512 "assets/brand/ghar_ai_logo.png"
# For the Play listing (512) and to upload as the backend's app_logo_url (1024).
make square 512 "tool/app_icon/ghar_ai_icon_512.png"
make square 1024 "tool/app_icon/ghar_ai_logo_1024.png"
echo "Icons written."
