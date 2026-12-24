# Lets the app play itself on simulators and prints contact sheets as base64 into the log.
# ci/pictures.sh <path to the app>
[ -d "$1" ] || { echo "no app"; exit 0; }
APP=$(cd "$1" && pwd); cd "$(dirname "$0")/.."; mkdir -p pictures; python3 -m venv .venv > /dev/null && .venv/bin/pip -q install pillow
RUNTIME=$(xcrun simctl list runtimes -j | python3 -c "import json,sys;print([r['identifier'] for r in json.load(sys.stdin)['runtimes'] if r['isAvailable'] and 'iOS-26' in r['identifier']][-1])")
play() { # name, phone type, then settings for the app
  local N=$1 T=$2 D=$PWD/pictures/$1; shift 2; mkdir -p "$D"; local U; U=$(xcrun simctl create "nb-$N" "$T" "$RUNTIME") || return
  xcrun simctl boot "$U"; xcrun simctl bootstatus "$U" > /dev/null; xcrun simctl ui "$U" content_size "${SIZE:-large}"; xcrun simctl status_bar "$U" override --time 21:41
  xcrun simctl install "$U" "$APP"; env $(printf 'SIMCTL_CHILD_%s ' "$@") SIMCTL_CHILD_SHOTS="$D" xcrun simctl launch "$U" com.diwaspoudel.nepalibhasha > /dev/null
  local END=$((SECONDS + ${LONG:-200})); while [ $SECONDS -lt $END ] && [ ! -e "$D/finished" ]; do
    for W in "$D"/want-*; do [ -e "$W" ] || continue; xcrun simctl io "$U" screenshot --type=jpeg "$D/$(basename "$W" | cut -c6-).jpg" > /dev/null 2>&1; rm -f "$W"; done; sleep 0.1
  done
  [ -e "$D/finished" ] && echo "PLAYED $N" || { echo "NOT FINISHED $N"; ls -t ~/Library/Logs/DiagnosticReports/NepaliBhasha* 2>/dev/null | head -1 | xargs head -c 3000; }; xcrun simctl shutdown "$U"
}
play taxi "iPhone 17" BOT=quick SCENE=taxi HOME_FIRST=1 & play dinner "iPhone 17" BOT=some SCENE=dinner & wait
play slow "iPhone SE (3rd generation)" BOT=slow SCENE=taxi & play seat "iPhone 17" BOT=some SCENE=seat MOST=14 & wait
.venv/bin/python - <<'P'
import base64, glob, os
from PIL import Image, ImageDraw
for d in sorted(glob.glob("pictures/*/")):
    n = d.split("/")[1]; fs = sorted(glob.glob(d + "*.jpg"))[:40]
    for part in range(0, len(fs), 10):
        a = [Image.open(f).convert("RGB") for f in fs[part:part + 10]]; w = 330; h = int(w * a[0].height / a[0].width); s = Image.new("RGB", (5 * (w + 6), (len(a) + 4) // 5 * (h + 20)), "#555"); p = ImageDraw.Draw(s)
        for i, im in enumerate(a): x, y = i % 5 * (w + 6), i // 5 * (h + 20); s.paste(im.resize((w, h), Image.LANCZOS), (x, y + 14)); p.text((x + 4, y + 1), os.path.basename(fs[part + i]), fill="white")
        f = f"pictures/{n}-{part // 10}.jpg"; s.save(f, quality=72); print("SHEET-BEGIN", f"{n}-{part // 10}")
        b = base64.b64encode(open(f, "rb").read()).decode(); print("\n".join("B64 " + b[i:i + 180] for i in range(0, len(b), 180))); print("SHEET-END")
P
