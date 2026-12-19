#!/bin/bash
# Build a local notarized release after the maintainer has obtained credentials.
# Never publishes or changes the public version manifest.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${LKK_APPLICATION_IDENTITY:?Set the Developer ID Application identity in Keychain}"
: "${LKK_INSTALLER_IDENTITY:?Set the Developer ID Installer identity in Keychain}"
: "${LKK_NOTARY_PROFILE:?Set the local notarytool Keychain profile}"
case "$LKK_APPLICATION_IDENTITY" in 'Developer ID Application: '*) ;; *) exit 2 ;; esac
case "$LKK_INSTALLER_IDENTITY" in 'Developer ID Installer: '*) ;; *) exit 2 ;; esac

bash scripts/build.sh
stage=$(mktemp -d "${TMPDIR:-/tmp}/lkk-release.XXXXXX")
ditto -x -k build/artifacts/LKK-IME-arm64.zip "$stage"
app="$stage/LKK.app"
test -d "$app/Contents/MacOS"
distribution=${LKK_DISTRIBUTION:-beta}
case "$distribution" in beta|stable) ;; *) exit 2 ;; esac
/usr/libexec/PlistBuddy -c "Add :LKKDistribution string $distribution" "$app/Contents/SharedSupport/Preferences.app/Contents/Info.plist"
while IFS= read -r -d '' child; do
    codesign --force --options runtime --timestamp --sign "$LKK_APPLICATION_IDENTITY" "$child"
done < <(find "$app/Contents" -depth -type d \( -name '*.app' -o -name '*.bundle' -o -name '*.framework' \) -print0)
codesign --force --options runtime --timestamp --sign "$LKK_APPLICATION_IDENTITY" "$app"
codesign --verify --deep --strict "$app"
version=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$app/Contents/Info.plist")
pkg="$stage/LKK-IME-arm64.pkg"
pkgbuild --component "$app" --install-location '/Library/Input Methods' --identifier io.github.wing.lkkime.pkg --version "$version" --sign "$LKK_INSTALLER_IDENTITY" --timestamp "$pkg"
xcrun notarytool submit "$pkg" --keychain-profile "$LKK_NOTARY_PROFILE" --wait
xcrun stapler staple "$pkg"
xcrun stapler validate "$pkg"
pkgutil --check-signature "$pkg"
spctl --assess --type install --verbose "$pkg"
out="build/artifacts/notarized-$version"
mkdir -p "$out"
test ! -e "$out/LKK-IME-arm64.pkg"
cp "$pkg" "$out/LKK-IME-arm64.pkg"
(cd "$out" && shasum -a 256 LKK-IME-arm64.pkg > LKK-IME-arm64.pkg.sha256)
echo "Verified notarized package: $out/LKK-IME-arm64.pkg"
