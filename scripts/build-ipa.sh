#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

version=${1:-}
if [[ ! "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "Usage: $0 <version> (e.g. 1.0.0)" >&2
  exit 2
fi

# Always package with the public identifier, even if Local.xcconfig overrides it.
bundle_id=$(awk '$1 == "PRODUCT_BUNDLE_IDENTIFIER" { print $3; exit }' Pooping.xcconfig)
[[ -n "$bundle_id" ]]
work=$(mktemp -d "${TMPDIR:-/tmp}/pooping-ipa.XXXXXXXX")
trap 'rm -rf "$work"' EXIT

xcodebuild -quiet -project Shitting.xcodeproj -scheme Pooping \
  -configuration Release -sdk iphoneos -destination 'generic/platform=iOS' \
  -derivedDataPath "$work/DerivedData" \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO \
  PRODUCT_BUNDLE_IDENTIFIER="$bundle_id" MARKETING_VERSION="$version" build

mkdir "$work/Payload"
app="$work/Payload/Pooping.app"
ditto --norsrc "$work/DerivedData/Build/Products/Release-iphoneos/Pooping.app" "$app"
info="$app/Info.plist"
[[ "$(plutil -extract CFBundleIdentifier raw "$info")" == "$bundle_id" ]]
[[ "$(plutil -extract CFBundleShortVersionString raw "$info")" == "$version" ]]
[[ "$(plutil -extract CFBundleSupportedPlatforms.0 raw "$info")" == iPhoneOS ]]
[[ -x "$app/Pooping" && ! -e "$app/embedded.mobileprovision" && ! -e "$app/_CodeSignature" ]]
xcrun lipo "$app/Pooping" -verify_arch arm64

ditto -c -k --norsrc --keepParent "$work/Payload" "$work/Pooping.ipa"
unzip -tq "$work/Pooping.ipa"
mkdir -p build
mv "$work/Pooping.ipa" build/Pooping.ipa
cd build
shasum -a 256 Pooping.ipa > Pooping.ipa.sha256
shasum -a 256 -c Pooping.ipa.sha256
