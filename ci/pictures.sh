#!/bin/bash
# A picture of every screen on a simulated iPhone, and of the mockup in Safari.
mkdir -p pictures
APP=$(find build/Build/Products -name NepaliBhasha.app -maxdepth 2 | head -1); [ -n "$APP" ] || exit 0
xcrun simctl status_bar "$UDID" override --time 9:41 --batteryState charged --batteryLevel 100
xcrun simctl install "$UDID" "$APP"
shot() { xcrun simctl terminate "$UDID" com.diwaspoudel.nepalibhasha 2>/dev/null; n=$1; shift; xcrun simctl launch "$UDID" com.diwaspoudel.nepalibhasha "$@" > /dev/null; sleep 3.5; xcrun simctl io "$UDID" screenshot --type=jpeg "pictures/$n.jpg" > /dev/null 2>&1; }
xcrun simctl launch "$UDID" com.diwaspoudel.nepalibhasha > /dev/null; sleep 6
for s in welcome reason check ridge trail practice words people talk hunt hands write diary help; do shot "$s" -screen $s; done
for r in 0 1 2 3 4; do shot "lesson$r" -screen lesson -round $r; done
xcrun simctl ui "$UDID" appearance dark; for s in check trail talk; do shot "dark-$s" -screen $s; done; xcrun simctl ui "$UDID" appearance light
(cd design/mockup && python3 -m http.server 8123 > /dev/null 2>&1 &) ; sleep 1
for s in start why check ridge trail lesson talk win practice hunt hands write diary outside words people; do
  xcrun simctl openurl "$UDID" "http://localhost:8123/index.html?$s#$s"; sleep 4; xcrun simctl io "$UDID" screenshot --type=jpeg "pictures/web-$s.jpg" > /dev/null 2>&1; done
ls pictures | wc -l
