# Lets the app play itself on simulators and prints contact sheets as base64 into the log.
# UDID=<a running simulator> ci/pictures.sh <path to the app>    PLAY=talk, real, scenes, scenes-quick, scenes-fluent, scenes-large, scenes-small, pages or motion
[ -d "$1" ] || { echo "no app"; exit 0; }
APP=$(cd "$1" && pwd); cd "$(dirname "$0")/.."; mkdir -p pictures; python3 -m venv .venv > /dev/null && .venv/bin/pip -q install pillow
ID=com.diwaspoudel.nepalibhasha; ZERO=$SECONDS
sim() { perl -e 'alarm shift; exec @ARGV' "$1" xcrun simctl "${@:2}"; } # gives up after some seconds
say() { echo "[$((SECONDS - ZERO))] $*"; }
play() { # phone, name, then settings for the app
  local U=$1 N=$2 D=$PWD/pictures/$2; shift 2; mkdir -p "$D"; local FROM=$SECONDS
  say "$N: installing"; sim 40 uninstall "$U" $ID; sim 150 install "$U" "$APP" || { say "$N: not installed, once more"; sleep 20; sim 240 install "$U" "$APP"; } || { echo "NOT FINISHED $N: not installed"; return; }
  if [ -n "${BRING:-}" ]; then local T; T="$(sim 20 get_app_container "$U" $ID data)/Library/Application Support/Talk"; mkdir -p "$T"; cp -c "$BRING"/* "$T/" && ls -l "$T" || say "$N: nothing brought"; fi # what the app would fetch itself
  env $(printf 'SIMCTL_CHILD_%s ' "$@") SIMCTL_CHILD_SHOTS="$D" perl -e 'alarm 120; exec @ARGV' xcrun simctl launch "$U" $ID || say "$N: not launched"; say "$N: playing"
  local SEEN=0 END=$((SECONDS + ${LONG:-850})); while [ $SECONDS -lt $END ] && [ ! -e "$D/finished" ]; do
    for W in "$D"/want-*; do [ -e "$W" ] || continue; local P; P=$(basename "$W" | cut -c6-)
      [ -z "$BLIND" ] && sim 15 io "$U" screenshot --type=jpeg ${SCREEN:-} "$D/$P.jpg" > shot.log 2>&1 || { [ -n "$BLIND" ] || { BLIND=1; say "no pictures from outside, so the app draws its own: $(tail -3 shot.log)"; }; mv "$D/mine-$P.jpg" "$D/$P.jpg" || say "$N: no picture of $P"; }
      rm -f "$D/mine-$P.jpg" "$W"; done
    [ -e "$D/kill" ] && { rm "$D/kill"; say "$N: closed in the middle, and opened again"; sim 20 terminate "$U" $ID; sleep 2; env $(printf 'SIMCTL_CHILD_%s ' "$@" PART=after) SIMCTL_CHILD_SHOTS="$D" perl -e 'alarm 120; exec @ARGV' xcrun simctl launch "$U" $ID; }
    [ -s "$D/away" ] && { local AWAY; AWAY=$(cat "$D/away"); rm "$D/away"; say "$N: another app in front for a while"; sim 30 launch "$U" com.apple.Preferences > /dev/null; sleep $AWAY; sim 30 launch "$U" $ID > /dev/null; say "$N: back"; } # as somebody does in the middle of a talk
    [ "$N" = real ] && { local M; M=$(ls "$D"/note-* 2> /dev/null | wc -l); [ "$M" -gt "$SEEN" ] && { ls -tr "$D"/note-* | tail -$((M - SEEN)) | while read -r F; do say "$(head -c 700 "$F")"; done; SEEN=$M; }; } # a long run tells as it goes
    sleep 0.1
  done
  [ -e "$D/finished" ] || sample NepaliBhasha 3 -file "$D/sample.txt" > /dev/null 2>&1 && head -90 "$D/sample.txt" 2> /dev/null | cut -c1-200 # where it hangs, if it does
  [ -e "$D/finished" ] && echo "PLAYED $N in $((SECONDS - FROM))" || { echo "NOT FINISHED $N"; ls -t ~/Library/Logs/DiagnosticReports/NepaliBhasha* 2>/dev/null | head -1 | xargs head -c 3000; }
  cat "$D"/note-* 2> /dev/null && echo
  local OUT; OUT=$(.venv/bin/python ci/sheets.py "$D"); until mkdir pictures/lock 2> /dev/null; do sleep 1; done; echo "$OUT"; rmdir pictures/lock
}
RUNTIME=$(xcrun simctl list runtimes -j | python3 -c "import json,sys;print([r['identifier'] for r in json.load(sys.stdin)['runtimes'] if r['isAvailable'] and 'iOS' in r['identifier']][-1])")
# another iPhone than the one the tests ran on
phone() { local U; U=$(xcrun simctl create "$1" "$2" "$RUNTIME") || return 1; sim 60 boot "$U" 1>&2; sim 300 bootstatus "$U" > /dev/null; sleep 20; sim 20 status_bar "$U" override --time 21:41; echo "$U"; }
# motion: the first minute of the first visit at its real pace, filmed
moving() { local U=$1 N=$2 D=$PWD/pictures/$2; mkdir -p "$D"; sim 40 uninstall "$U" $ID; sim 90 install "$U" "$APP"
  xcrun simctl io "$U" recordVideo --force "pictures/$N.mov" > /dev/null 2>&1 & local V=$!; sleep 3
  SIMCTL_CHILD_BOT=quick SIMCTL_CHILD_LIVE=1 SIMCTL_CHILD_SCENE=visit perl -e 'alarm 60; exec @ARGV' xcrun simctl launch "$U" $ID; sleep 80; kill -INT $V; wait $V
  swift ci/frames.swift "pictures/$N.mov" "$D" 62 4 20 || say "$N: no frames"; .venv/bin/python ci/sheets.py "$D"; }
sim 20 status_bar "$UDID" override --time 21:41
case ${PLAY:-scenes} in
  talk) LONG=120 play "$UDID" talk BOT=quick SCENE=talk; LONG=120 play "$UDID" talk-fluent BOT=fluent SCENE=talk;;
  left) LONG=200 play "$UDID" left BOT=quick SCENE=left;;
  scenes) LONG=100 play "$UDID" talk BOT=quick SCENE=talk; LONG=200 play "$UDID" left BOT=quick SCENE=left;; # left comes last, because the other app stays in front of whatever comes after it
  scenes-quick) LONG=420 play "$UDID" quick BOT=quick SCENE=visit SCENES=3;;
  scenes-fluent) LONG=300 play "$UDID" fluent BOT=fluent SCENE=visit SCENES=2 MOST=24;;
  scenes-small) xcrun simctl shutdown "$UDID"; S=$(phone small "iPhone SE (3rd generation)") && { LONG=100 play "$S" small-talk BOT=quick SCENE=talk; LONG=420 play "$S" small-slow BOT=slow SCENE=visit SCENES=2; LONG=300 play "$S" small-muted BOT=muted SCENE=visit SCENES=2 MOST=16; xcrun simctl shutdown "$S"; };;
  scenes-large) xcrun simctl shutdown "$UDID"; L=$(phone large "iPhone 17 Pro Max") && { for T in 1 2 3; do sim 60 ui "$L" content_size accessibility-large; [ "$(sim 60 ui "$L" content_size)" = accessibility-large ] && break; sleep 5; done; echo "text size: $(sim 60 ui "$L" content_size)"; LONG=100 play "$L" large-talk BOT=quick SCENE=talk; LONG=420 play "$L" large-text BOT=some SCENE=visit SCENES=2 MOST=26; sim 60 ui "$L" content_size large; LONG=200 play "$L" large-child BOT=some SCENE=child SCENES=1 MOST=14; LONG=120 play "$L" large-pages BOT=quick SCENE=pages; xcrun simctl shutdown "$L"; };;
  pages) LONG=120 play "$UDID" pages BOT=quick SCENE=pages;;
  real) LONG=3300 BRING=${BRING:-} play "$UDID" real BOT=fluent SCENE=real PART=${PART:-};;
  motion) moving "$UDID" motion;;
esac
sleep 3 # the last lines of the log get lost without it
