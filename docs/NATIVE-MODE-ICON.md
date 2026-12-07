# Native input-source icon research

The existing integrated B status capsule is dynamic and uses public AppKit APIs.
macOS manages a separate registered input-source item, whose icon is currently
fixed in LKK's bundle metadata. Moving the latter into the hidden menu-bar area
is a user choice; LKK does not modify the system-wide menu arrangement.

Public [InputMethodKit state setting](https://developer.apple.com/documentation/inputmethodkit/imkstatesetting)
and [mode dictionary](https://developer.apple.com/documentation/inputmethodkit/imkstatesetting/modes(_:)) APIs support input method modes.
[Mozc's macOS metadata](https://github.com/google/mozc/blob/master/src/mac/Info.plist)
illustrates registered modes with separate source IDs and menu icon files.
Neither source proves that arbitrary dynamic rectangular icons or automatic
light/dark re-selection will work on LKK's supported macOS versions.

## Prototype gate

- Use an isolated test bundle ID and explicit authorization before input-source registration. Do not change the working LKK installation or use private APIs.
- Establish whether a mode-specific rectangular icon is accepted and whether the documented mode API updates the menu item without restarting the client.
- Verify four language/appearance combinations and cleanly restore the original input source. Check mode discovery, enable/select, switching among LKK and ABC, and restart behavior.
- Ensure transitions preserve composition, candidate selection, Shift shortcuts, automatic input-source selection, committed text and spacing state. Verify both native and web editors.
- If unsupported, keep B and A as available alternatives. No global menu-bar setting changes or signed-bundle mutations.

Build the isolated four-mode metadata probe using
`bash scripts/build-native-mode-probe.sh /path/to/built/LKK.app`. It creates a
separate development bundle under `build/`, with four rectangular TIFF mode
icons and a no-conversion controller returning the public mode dictionary.
The script does not register, launch or install the probe. The probe is not
included in the release package.

Status: documentation, public API research and unregistered build prototype complete; runtime registration and behavior remain unvalidated.
On the development Mac, read-only TIS enumeration identifies LKK as
`TISTypeKeyboardInputMethodWithoutModes`, while the built-in Traditional Chinese
source has a mode-enabled parent and separate `TISTypeKeyboardInputMode` rows.
This confirms the architectural distinction, not native dynamic icon behavior.
