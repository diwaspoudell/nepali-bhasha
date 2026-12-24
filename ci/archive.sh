# Builds the version for real iPhones, with no account and no keys. The signature here is a stand-in that carries the
# app's entitlements; exporting it for TestFlight signs it again.    ci/archive.sh <where to put it> <build number>
set -euo pipefail
command -v xcodegen > /dev/null || brew install xcodegen
xcodegen generate
xcodebuild archive -project NepaliBhasha.xcodeproj -scheme NepaliBhasha -configuration Release -destination 'generic/platform=iOS' -archivePath "$1" \
  CURRENT_PROJECT_VERSION="$2" CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- AD_HOC_CODE_SIGNING_ALLOWED=YES > archive.log 2>&1 || { grep -E 'error' archive.log | sort -u | head -40; exit 1; }
A="$1/Products/Applications/NepaliBhasha.app"
codesign -d --entitlements - "$A" 2> /dev/null | grep -q group.com.diwaspoudel.nepalibhasha || { echo "the app group is missing"; exit 1; }
[ -e "$A/PlugIns/NepaliWidgets.appex/PrivacyInfo.xcprivacy" ] && [ -e "$A/PrivacyInfo.xcprivacy" ] || { echo "a privacy manifest is missing"; exit 1; }
echo "Archived build $2, $(du -sh "$A" | cut -f1)"
