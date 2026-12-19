# Release process / 發行程序

The public source tree contains no signing keys, certificates with private
keys, Apple credentials or developer-account secrets.

1. Build and run the isolated tests with `bash scripts/build.sh`.
2. With a personal Apple Developer Program account, generate Developer ID
   Application and Developer ID Installer identities in Keychain.
3. Create a local notarytool Keychain profile. Run `bash scripts/release.sh`
   with `LKK_APPLICATION_IDENTITY`, `LKK_INSTALLER_IDENTITY`, and
   `LKK_NOTARY_PROFILE` set to the local identity and profile names.
   The script signs nested code and app with hardened runtime and secure
   timestamps, signs the installer, submits to Apple, staples and verifies.
   It does not publish files or credentials.
4. Test the signed installer on a clean system and through an existing
   installation. Confirm input source registration and user data preservation.
   Verify uninstall with retained data and reinstall in the clean environment; verify staged updates do not leave older auxiliary processes running. Verify One-Key keyboard focus, cancellation and commit across native and
   web-based editors; confirm Shift mode switching and ordinary shortcuts.
   Complete the [security, privacy and performance acceptance](RELEASE-QUALITY.md), verify all license texts in the
   distribution, and reconcile the user guides, changelog and release notes.
5. Publish the verified package, release notes and SHA-256; update
   `version.json` only after the matching release asset is available.

The existing manifest intentionally identifies the latest downloadable
release, not the development version. Do not advertise a new manifest
until the matching immutable asset is published.

## Promote a tested build

Use short-lived feature branches and a reviewed main branch. Tag the exact
candidate commit. If main advances during testing, use a release branch only
when fixes must be isolated. Every changed package needs a new, increasing
numeric version and tag. Reserve odd and even patch numbers equally.

The signed build defaults to Beta origin. Set LKK_DISTRIBUTION=stable for
a direct Stable build. The origin is stored in the signed Preferences helper.
Publish the notarized package once as a GitHub pre-release under vX.Y.Z with
asset name LKK-IME-arm64.pkg. Point version-beta.json on main to its version
and SHA-256. Stable clients continue to read version.json.

After acceptance, mark that release as final and copy its exact version and
SHA-256 into version.json. Keep the original asset and tag. Never rebuild
or replace the package during promotion. Verify both feeds and the downloaded
digest. A Beta client already on the promoted version needs no reinstall.
Switching to Stable while ahead waits for a higher Stable version.
