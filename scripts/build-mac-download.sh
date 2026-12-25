#!/bin/zsh
# Builds the universal Mac download: build/download/Varq.dmg
#
#   scripts/build-mac-download.sh ["Apple Development: Name (ID)"]
#
# Pass the same signing identity for every release. The login keychain ties a private book's key
# to it, so a different one makes macOS ask before Varq can read keys it stored earlier.
# See docs/adr/0016-keep-download-keys-in-the-login-keychain.md.
set -euo pipefail
cd "${0:A:h}/.."

identity="${1:-Apple Development}"
out="$PWD/build/download"
rm -rf "$out"
mkdir -p "$out/disk"

xcodebuild -scheme Varq -configuration Release -destination 'generic/platform=macOS' \
  -derivedDataPath "$out/derived" -quiet \
  ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO \
  DEPLOYMENT_POSTPROCESSING=YES CODE_SIGNING_ALLOWED=NO build

app="$out/disk/Varq.app"
ditto "$out/derived/Build/Products/Release/Varq.app" "$app"
[[ ! -e "$app/Contents/embedded.provisionprofile" ]]
for framework in "$app"/Contents/Frameworks/*(N); do
  codesign --force --options runtime --timestamp --sign "$identity" "$framework"
done
codesign --force --options runtime --timestamp \
  --entitlements Varq/Varq-Download.entitlements --sign "$identity" "$app"
codesign --verify --deep --strict "$app"

# macOS closes an app that has this entitlement without a provisioning profile.
if codesign -d --entitlements - --xml "$app" 2>/dev/null | grep -q keychain-access-groups; then
  echo "The download must not have the keychain-access-groups entitlement." >&2
  exit 1
fi

ln -s /Applications "$out/disk/Applications"
hdiutil create -quiet -volname Varq -srcfolder "$out/disk" -format UDZO -ov "$out/Varq.dmg"
codesign --timestamp --sign "$identity" "$out/Varq.dmg"
hdiutil verify -quiet "$out/Varq.dmg"
lipo -archs "$app/Contents/MacOS/Varq"
shasum -a 256 "$out/Varq.dmg"
