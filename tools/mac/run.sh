#!/bin/bash
# Tries the model that Apple built into this Mac as the people of Nepali Teacher. One command, on a Mac with macOS 27:
#   bash tools/mac/run.sh
# It installs nothing, fetches nothing, asks for no password and changes no setting. It builds one small program in a temporary folder, asks a hundred and twenty short questions,
# and writes tools/mac/results.json. In that file are the questions, the answers, the times, and the Mac's chip, memory and macOS version. No name, no address, nothing else of this Mac.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
ROUND=3; P=""; for A in "$@"; do case "$A" in 1|2|3) ROUND=$A;; pretend) P=pretend;; esac; done   # 1 is the first round of 27 December; "pretend" tries the way through without a model
[ "$(uname -s)" = Darwin ] || { echo "STOPPED: this runs on a Mac only."; exit 3; }
V=$(sw_vers -productVersion)
[ "${V%%.*}" -ge 27 ] || [ "$P" = pretend ] || { echo "STOPPED: this Mac has macOS $V, and the test needs macOS 27 or later. Nothing was changed."; exit 3; }
# Asked first, because calling a missing compiler would open a window that offers to install it.
xcode-select -p >/dev/null 2>&1 || { echo "STOPPED: this Mac has neither Xcode nor Apple's command line tools, and the test needs one of them. Nothing was installed."; exit 3; }
SDK=$(xcrun --sdk macosx --show-sdk-version 2>/dev/null)
[ -n "$SDK" ] || { echo "STOPPED: xcrun gave no answer about the tools on this Mac. Try once more; if it stays silent, open Xcode once. Nothing was installed."; exit 3; }
[ "${SDK%%.*}" -ge 26 ] 2>/dev/null || { echo "STOPPED: the Xcode or command line tools on this Mac are too old (they know macOS ${SDK:-?}, the test needs 26 or later). Nothing was installed."; exit 3; }
D=$(mktemp -d) || exit 1; trap 'rm -rf "$D"' EXIT
echo "Building one small program (up to a minute)"
xcrun swiftc -O -parse-as-library -swift-version 5 apple.swift -o "$D/apple" 2>"$D/log" || { echo "STOPPED: it didn't build. This is what Xcode says:"; grep -E "error" "$D/log" | head -20; exit 4; }
# While macOS still fetches the model there's nothing to do but wait: a look every two minutes, for four hours at most.
for N in $(seq 1 120); do
  "$D/apple" check $P > "$D/said"; S=$?; [ $S = 5 ] || break
  [ "$N" = 1 ] && echo "macOS is still fetching Apple's model. This waits for it and goes on by itself; Ctrl-C ends it."; sleep 120
done
cat "$D/said"; [ $S = 0 ] || exit 3
FIRST=$("$D/apple" first $P); echo "First word in a fresh process: $FIRST ms (Apple's model may have been asleep)"
C=cases.json; [ "$ROUND" = 1 ] || C=cases-$ROUND.json
"$D/apple" all $C results.json $P || exit 4
AGAIN=$("$D/apple" first $P); echo "First word in another fresh process, right after: $AGAIN ms"
/usr/bin/plutil -replace firstWordInFreshProcessMs -json "[${FIRST:-0},${AGAIN:-0}]" results.json 2>/dev/null || echo "(note these two times by hand: $FIRST, $AGAIN)"
echo "Finished. Send back the file tools/mac/results.json"
