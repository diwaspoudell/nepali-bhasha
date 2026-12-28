# Puts what the listening needs where the app is built from: AI4Bharat's Nepali model, 138 MB and over GitHub's limit for a file, and ONNX
# Runtime for iPhones, out of Microsoft's own NuGet package, because their Swift package went offline in November 2026.
# Don't move ONNX Runtime past 1.28.0 without looking: 1.30.0 and 1.32.0 for iPhones hold code that talks to a server, and this app says that
# speech stays on the phone. The check at the end stops a build that has any.
# One fixed version of each, and nothing is built with a file that differs from it by a byte.
set -euo pipefail
cd "$(dirname "$0")/.."
get() { # where to, its hash, from where
  good() { [ -e "$1" ] && echo "$2  $1" | shasum -a 256 -c - > /dev/null 2>&1; }
  good "$1" "$2" || curl -fsSL --retry 4 --retry-all-errors -o "$1" "$3"
  good "$1" "$2" || { rm -f "$1"; echo "::error::$1 isn't the file expected"; exit 1; }
}
get App/Resources/Listening/nepali.onnx d0ebb2298f49af137296169a9b2e7511e0aae62a780649a941ec7e10d2071513 \
  https://huggingface.co/OpenVoiceOS/ai4bharat-indicconformer-ne-onnx/resolve/5b29dcf7cf27dfc6dbd2e5d2f72583cb9001ddb6/model.int8.onnx
# Our own small model that says it in Nepali, 220 MB: in pieces on the branch "models" of this repository, because of the same limit.
M=https://raw.githubusercontent.com/diwaspoudell/nepali-bhasha/0e9baf8eb7eeea984e265a2b5c01c67e25ed3816
mkdir -p App/Resources/Saying
whole() { # its name, its hash, how many pieces
  W=App/Resources/Saying/$1; good() { [ -e "$1" ] && echo "$2  $1" | shasum -a 256 -c - > /dev/null 2>&1; }
  good "$W" "$2" && return; rm -f "$W"; for I in $(seq 0 $(($3 - 1))); do curl -fsSL --retry 4 --retry-all-errors "$M/$1.$I" >> "$W"; done
  good "$W" "$2" || { rm -f "$W"; echo "::error::$W isn't the file expected"; exit 1; }
}
whole listen.onnx 4ef78f5b521a2edfe8f73b3c83557615b97572ab72d371da18f74461ddecb75a 2
whole say.onnx 2a0315ea3d2220f1484c75d91ce4b878da705fd0c4c351c6920716e82def2c12 3
if [ ! -e Frameworks/1.28.0 ]; then
  T=$(mktemp -d); mkdir -p Frameworks
  get "$T/ort.zip" 769d1d3ea8ab6cd69f737c9dd4d4462aa4ad0ccfa106eaf506efc40d7bead5db https://api.nuget.org/v3-flatcontainer/microsoft.ml.onnxruntime/1.28.0/microsoft.ml.onnxruntime.1.28.0.nupkg
  unzip -qo "$T/ort.zip" runtimes/ios/native/onnxruntime.xcframework.zip -d "$T"; unzip -qo "$T/runtimes/ios/native/onnxruntime.xcframework.zip" -d Frameworks; touch Frameworks/1.28.0
fi
for F in Frameworks/onnxruntime.xcframework/ios-*/onnxruntime.framework/onnxruntime; do
  # The names go into a file first. Straight into grep -q, a match ends nm early, and pipefail then turns "found" into "not found".
  N=$(mktemp); nm "$F" > "$N" 2> /dev/null || true
  [ "$(wc -l < "$N")" -gt 10000 ] || { echo "::error::can't read what is in $F"; exit 1; }
  ! grep -E 'NSURLSession|NSURLConnection|nw_path_monitor|nw_connection|CFNetwork|_getaddrinfo$' "$N" || { echo "::error::this ONNX Runtime can use the network"; exit 1; }
  rm "$N"
done
echo "Listening in place: $(du -h App/Resources/Listening/nepali.onnx | cut -f1) of model, $(du -sh Frameworks | cut -f1) of runtime for every kind of phone and Mac"
