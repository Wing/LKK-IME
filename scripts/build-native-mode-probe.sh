#!/bin/bash
# SPDX-License-Identifier: BSD-3-Clause
# Build an isolated experiment only. Never register, launch or install it.
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ "$(xcode-select -p)" == /Library/Developer/CommandLineTools && -d /Applications/Xcode.app/Contents/Developer ]]; then export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer; fi
SOURCE_APP="${1:?Provide a built LKK.app path}"
test -d "$SOURCE_APP/Contents/Resources/Brand"
mkdir -p build
stage=$(mktemp -d "$PWD/build/native-mode-probe.XXXXXX")
app="$stage/LKK Native Mode Probe.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$stage/preview"
xcrun clang -arch arm64 -fblocks -framework Cocoa -framework InputMethodKit upstream/Tests/NativeModeProbe.m -o "$app/Contents/MacOS/NativeModeProbe"
xcrun clang -arch arm64 -fblocks -framework Cocoa -framework CoreText upstream/Tests/BrandAppearanceTest.m -o "$stage/render-icons"
"$stage/render-icons" "$SOURCE_APP/Contents/Resources/Brand" "$stage/preview"
for variant in angel-zh angel-en devil-zh devil-en; do
    sips -s format tiff "$stage/preview/B-$variant.png" --out "$app/Contents/Resources/$variant.tiff" >/dev/null
done
python3 - "$app/Contents/Info.plist" <<'PY'
import pathlib, plistlib, sys
bundle = "io.github.wing.lkkime.NativeModeProbe"
modes, order = {}, []
for appearance in ("angel", "devil"):
    for language in ("zh", "en"):
        mode = bundle + "." + appearance + "." + language
        icon = f"{appearance}-{language}.tiff"
        order.append(mode)
        modes[mode] = {
            "TISInputSourceID": mode,
            "TISIntendedLanguage": "zh-Hant" if language == "zh" else "en",
            "tsInputModeMenuIconFileKey": icon,
            "tsInputModeAlternateMenuIconFileKey": icon,
            "tsInputModePaletteIconFileKey": icon,
            "tsInputModeIsVisibleKey": True,
            "tsInputModeDefaultStateKey": True,
            "tsInputModePrimaryInScriptKey": appearance == "angel",
            "tsInputModeScriptKey": "smTradChinese" if language == "zh" else "smRoman",
        }
record = {
    "CFBundleIdentifier": bundle, "TISInputSourceID": bundle,
    "CFBundleExecutable": "NativeModeProbe", "CFBundleName": "LKK Native Mode Probe",
    "CFBundleDisplayName": "LKK Native Mode Probe", "CFBundlePackageType": "APPL",
    "CFBundleVersion": "1", "CFBundleShortVersionString": "1.0", "LSUIElement": True,
    "InputMethodConnectionName": "LKK_NativeModeProbe_Connection",
    "InputMethodServerControllerClass": "LKKNativeModeProbeController",
    "InputMethodServerDelegateClass": "LKKNativeModeProbeController",
    "TISIntendedLanguage": "zh-Hant", "tsInputMethodCharacterRepertoireKey": ["Hant", "Latn"],
    "tsInputMethodIconFileKey": "angel-zh.tiff",
    "ComponentInputModeDict": {"tsInputModeListKey": modes, "tsVisibleInputModeOrderedArrayKey": order},
}
pathlib.Path(sys.argv[1]).write_bytes(plistlib.dumps(record))
PY
plutil -lint "$app/Contents/Info.plist"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
printf 'Unregistered development probe: %s\n' "$app"
