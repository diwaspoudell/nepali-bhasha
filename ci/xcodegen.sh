# Puts xcodegen on this Mac and makes the project. Homebrew builds it from source on Intel Macs, which takes ten minutes.
T="${RUNNER_TEMP:-$(mktemp -d)}"
if ! command -v xcodegen > /dev/null; then
  curl -fsSL -o "$T/xcodegen.zip" https://github.com/yonaskolb/XcodeGen/releases/latest/download/xcodegen.zip && unzip -qo "$T/xcodegen.zip" -d "$T" && PATH="$T/xcodegen/bin:$PATH"
  command -v xcodegen > /dev/null || brew install xcodegen
fi
bash ci/model.sh || exit 1
# Google's runtime for the model of a free talk has no simulator for Intel Macs: there the app is built without it, also when another Mac builds for them
if [ "${FOR:-$(uname -m)}" = x86_64 ]; then sed -i.bak -e '/^  LiteRTLM:/d' -e 's/ { package: LiteRTLM },//' project.yml; fi
xcodegen --version && xcodegen generate; [ ! -e project.yml.bak ] || mv project.yml.bak project.yml
# some of GitHub's Macs have Xcode without the compiler for the film shader, which is a download of its own
xcrun metal --version > /dev/null 2>&1 || { xcodebuild -downloadComponent MetalToolchain > /dev/null 2>&1 || true; xcrun metal --version | head -1; }
