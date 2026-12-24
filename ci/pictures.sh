# Lets the app play itself on simulators and prints contact sheets as base64 into the log.
# UDID=<a running simulator> ci/pictures.sh <path to the app>    QUICK=1 leaves out the small phone
[ -d "$1" ] || { echo "no app"; exit 0; }
APP=$(cd "$1" && pwd); cd "$(dirname "$0")/.."; mkdir -p pictures; python3 -m venv .venv > /dev/null && .venv/bin/pip -q install pillow
ID=com.diwaspoudel.nepalibhasha
play() { # phone, name, then settings for the app
  local U=$1 N=$2 D=$PWD/pictures/$2; shift 2; mkdir -p "$D"; local FROM=$SECONDS
  xcrun simctl uninstall "$U" $ID; xcrun simctl install "$U" "$APP"
  env $(printf 'SIMCTL_CHILD_%s ' "$@") SIMCTL_CHILD_SHOTS="$D" xcrun simctl launch "$U" $ID > /dev/null
  local END=$((SECONDS + ${LONG:-170})); while [ $SECONDS -lt $END ] && [ ! -e "$D/finished" ]; do
    for W in "$D"/want-*; do [ -e "$W" ] || continue; xcrun simctl io "$U" screenshot --type=jpeg "$D/$(basename "$W" | cut -c6-).jpg" > /dev/null 2>&1; rm -f "$W"; done; sleep 0.1
  done
  [ -e "$D/finished" ] && echo "PLAYED $N in $((SECONDS - FROM))" || { echo "NOT FINISHED $N"; ls -t ~/Library/Logs/DiagnosticReports/NepaliBhasha* 2>/dev/null | head -1 | xargs head -c 3000; }
  local OUT; OUT=$(.venv/bin/python ci/sheets.py "$D"); until mkdir pictures/lock 2> /dev/null; do sleep 1; done; echo "$OUT"; rmdir pictures/lock
}
RUNTIME=$(xcrun simctl list runtimes -j | python3 -c "import json,sys;print([r['identifier'] for r in json.load(sys.stdin)['runtimes'] if r['isAvailable'] and 'iOS-26' in r['identifier']][-1])")
small() { local U; U=$(xcrun simctl create small "iPhone SE (3rd generation)" "$RUNTIME") || return; xcrun simctl boot "$U"; xcrun simctl bootstatus "$U" > /dev/null; play "$U" slow BOT=slow SCENE=taxi; }
xcrun simctl status_bar "$UDID" override --time 21:41
{ play "$UDID" taxi BOT=quick SCENE=taxi HOME_FIRST=1; play "$UDID" dinner BOT=some SCENE=dinner; play "$UDID" seat BOT=some SCENE=seat MOST=14; } & [ -n "$QUICK" ] || small & wait
