# Puts xcodegen on this Mac and makes the project. Homebrew builds it from source on Intel Macs, which takes ten minutes.
T="${RUNNER_TEMP:-$(mktemp -d)}"
# On somebody's own Mac nothing gets there by itself: it stops and says what is missing. With their yes to that one thing: YES=xcodegen, YES=metal, or both.
own() { [ -z "${GITHUB_ACTIONS:-}" ] && [[ " ${YES:-} " != *" $1 "* ]]; }
if ! command -v xcodegen > /dev/null; then
  if own xcodegen; then echo "STOPPED: this Mac has no xcodegen. Ask its owner whether to fetch it (a few MB, into a temporary folder, not installed), then run this again with YES=xcodegen"; exit 5; fi
  curl -fsSL -o "$T/xcodegen.zip" https://github.com/yonaskolb/XcodeGen/releases/latest/download/xcodegen.zip && unzip -qo "$T/xcodegen.zip" -d "$T" && PATH="$T/xcodegen/bin:$PATH"
  command -v xcodegen > /dev/null || { [ -n "${GITHUB_ACTIONS:-}" ] && brew install xcodegen; } || { echo "STOPPED: xcodegen could not be fetched"; exit 5; }
fi
bash ci/model.sh || exit 1
# Google's runtime for the model of a free talk has no simulator for Intel Macs: there the app is built without it, also when another Mac builds for them
if [ "${FOR:-$(uname -m)}" = x86_64 ]; then sed -i.bak -e '/^  LiteRTLM:/d' -e 's/ { package: LiteRTLM },//' project.yml; fi
xcodegen --version && xcodegen generate; [ ! -e project.yml.bak ] || mv project.yml.bak project.yml
# some of GitHub's Macs have Xcode without the compiler for the film shader, which is a download of its own
if ! xcrun metal --version > /dev/null 2>&1 && own metal; then echo "STOPPED: this Xcode lacks Apple's Metal toolchain. Ask the owner whether Xcode may fetch it, then run this again with YES=\"xcodegen metal\""; exit 5; fi
xcrun metal --version > /dev/null 2>&1 || { xcodebuild -downloadComponent MetalToolchain > /dev/null 2>&1 || true; xcrun metal --version | head -1; }
