# Lets the app play itself on simulators and prints contact sheets as base64 into the log.
# UDID=<a running simulator> ci/pictures.sh <path to the app>    PLAY=taxi, dinner, pages, new, small or motion
[ -d "$1" ] || { echo "no app"; exit 0; }
APP=$(cd "$1" && pwd); cd "$(dirname "$0")/.."; mkdir -p pictures; python3 -m venv .venv > /dev/null && .venv/bin/pip -q install pillow
ID=com.diwaspoudel.nepalibhasha; ZERO=$SECONDS
sim() { perl -e 'alarm shift; exec @ARGV' "$1" xcrun simctl "${@:2}"; } # gives up after some seconds
say() { echo "[$((SECONDS - ZERO))] $*"; }
play() { # phone, name, then settings for the app
  local U=$1 N=$2 D=$PWD/pictures/$2; shift 2; mkdir -p "$D"; local FROM=$SECONDS
  say "$N: installing"; sim 40 uninstall "$U" $ID; sim 150 install "$U" "$APP" || { say "$N: not installed, once more"; sleep 20; sim 240 install "$U" "$APP"; } || { echo "NOT FINISHED $N: not installed"; return; }
  env $(printf 'SIMCTL_CHILD_%s ' "$@") SIMCTL_CHILD_SHOTS="$D" perl -e 'alarm 120; exec @ARGV' xcrun simctl launch "$U" $ID || say "$N: not launched"; say "$N: playing"
  local END=$((SECONDS + ${LONG:-850})); while [ $SECONDS -lt $END ] && [ ! -e "$D/finished" ]; do
    for W in "$D"/want-*; do [ -e "$W" ] || continue; local P; P=$(basename "$W" | cut -c6-)
      [ -z "$BLIND" ] && sim 15 io "$U" screenshot --type=jpeg ${SCREEN:-} "$D/$P.jpg" > shot.log 2>&1 || { [ -n "$BLIND" ] || { BLIND=1; say "no pictures from outside, so the app draws its own: $(tail -3 shot.log)"; }; mv "$D/mine-$P.jpg" "$D/$P.jpg" || say "$N: no picture of $P"; }
      rm -f "$D/mine-$P.jpg" "$W"; done; sleep 0.1
  done
  [ -e "$D/finished" ] || sample NepaliBhasha 3 -file "$D/sample.txt" > /dev/null 2>&1 && head -90 "$D/sample.txt" 2> /dev/null | cut -c1-200 # where it hangs, if it does
  [ -e "$D/finished" ] && echo "PLAYED $N in $((SECONDS - FROM))" || { echo "NOT FINISHED $N"; ls -t ~/Library/Logs/DiagnosticReports/NepaliBhasha* 2>/dev/null | head -1 | xargs head -c 3000; }
  local OUT; OUT=$(.venv/bin/python ci/sheets.py "$D"); until mkdir pictures/lock 2> /dev/null; do sleep 1; done; echo "$OUT"; rmdir pictures/lock
}
RUNTIME=$(xcrun simctl list runtimes -j | python3 -c "import json,sys;print([r['identifier'] for r in json.load(sys.stdin)['runtimes'] if r['isAvailable'] and 'iOS' in r['identifier']][-1])")
small() { local U; xcrun simctl shutdown "$UDID"; U=$(xcrun simctl create small "iPhone SE (3rd generation)" "$RUNTIME") || return; sim 60 boot "$U"; sim 300 bootstatus "$U" > /dev/null; sleep 25; say "small phone ready"; play "$U" slow BOT=slow SCENE=taxi; home small "$U"; }
# the home screen after leaving the app, to see its name under the icon
home() { local D=pictures/home-$1; mkdir -p "$D"; sim 40 launch "$2" com.apple.springboard; sleep 6; sim 40 io "$2" screenshot --type=jpeg "$D/01-icon.jpg" || say "no home screen"; .venv/bin/python ci/sheets.py "$D"; }
# motion: the first minute of a dinner at its real pace, filmed
moving() { local U=$1 N=$2 D=$PWD/pictures/$2; mkdir -p "$D"; sim 40 uninstall "$U" $ID; sim 90 install "$U" "$APP"
  xcrun simctl io "$U" recordVideo --force "pictures/$N.mov" > /dev/null 2>&1 & local V=$!; sleep 3
  SIMCTL_CHILD_BOT=some SIMCTL_CHILD_LIVE=1 SIMCTL_CHILD_SCENE=$3 perl -e 'alarm 60; exec @ARGV' xcrun simctl launch "$U" $ID; sleep 80; kill -INT $V; wait $V
  swift ci/frames.swift "pictures/$N.mov" "$D" "$4" 4 20 || say "$N: no frames"; .venv/bin/python ci/sheets.py "$D"; }
sim 20 status_bar "$UDID" override --time 21:41
case ${PLAY:-taxi} in
  taxi) play "$UDID" taxi BOT=quick SCENE=taxi;;
  pages) LONG=300 play "$UDID" pages BOT=quick SCENE=pages; sim 20 ui "$UDID" content_size accessibility-large; LONG=300 play "$UDID" pages-large BOT=quick SCENE=pages; play "$UDID" seat-large BOT=some SCENE=seat MOST=8;;
  new) LONG=240 play "$UDID" new BOT=quick SCENE=new; sim 20 ui "$UDID" content_size accessibility-large; LONG=240 play "$UDID" new-large BOT=quick SCENE=new;;
  dinner) play "$UDID" dinner-own BOT=some SCENE=dinner NAMES=own; play "$UDID" dinner-mine BOT=quick SCENE=dinner NAMES=mine; play "$UDID" seat BOT=some SCENE=seat MOST=8;;
  small) sim 150 install "$UDID" "$APP"; sim 60 launch "$UDID" $ID; sleep 12; home large "$UDID"; small;;
  motion) moving "$UDID" motion-dinner dinner 62; moving "$UDID" motion-taxi taxi 62; play "$UDID" dinner-picked BOT=quick SCENE=dinner NAMES=another;;
esac
sleep 3 # the last lines of the log get lost without it
