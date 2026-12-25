# Puts AI4Bharat's Nepali listening model where the app is built from. It's 138 MB, over GitHub's limit for a file, so it isn't
# in the repository. One fixed version, and nothing is built with a file that differs from it by a byte.
set -euo pipefail
cd "$(dirname "$0")/.."; F=App/Resources/Listening/nepali.onnx; SUM=d0ebb2298f49af137296169a9b2e7511e0aae62a780649a941ec7e10d2071513
good() { [ -e "$1" ] && echo "$SUM  $1" | shasum -a 256 -c - > /dev/null 2>&1; }
good $F || curl -fsSL --retry 4 --retry-all-errors -o $F "https://huggingface.co/OpenVoiceOS/ai4bharat-indicconformer-ne-onnx/resolve/5b29dcf7cf27dfc6dbd2e5d2f72583cb9001ddb6/model.int8.onnx"
good $F || { rm -f $F; echo "::error::the listening model isn't the one expected"; exit 1; }
echo "Listening model in place, $(du -h $F | cut -f1)"
