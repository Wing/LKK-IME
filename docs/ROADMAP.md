# Roadmap / 開發方向

LKK preserves the original KeyKey interaction while keeping typing local.
Feature proposals must not silently alter normal typing or transmit input.

## Release gates / 正式發布

- Verify the Developer ID Application and Installer identities, notarization,
  trusted update delivery, clean install, upgrade, restart and data preservation.
- Publish the immutable package and matching SHA-256 manifest together.
- Document the tested application matrix and known input-mode limitations.
- Complete [security and performance acceptance](RELEASE-QUALITY.md) on the final signed build.

## Candidate quality / 候選詞品質

Evaluate ranking against a reproducible, synthetic Traditional Chinese corpus.
Phrase-derived context estimates supplement the original engine's local
personalization; a measured licensed corpus may improve quality later.
See the [development baseline](QUALITY-BASELINE.md) for the initial regression floor.

0.3 adds cache eviction correctness, opt-in phonetic fallback, optional English
switching/spacing, privacy controls, skin-tone preference, local utilities, theme
exchange, settings migration, and monthly aggregate review. Next: measured
ranking quality, broader client compatibility, grid refinement, native dynamic mode icon
through supported macOS mechanisms, and more complete typing-session tests.

## Emoji (development implementation)

Two complementary modes: contextual emoji candidates alongside normal words,
and a user-invoked searchable/category picker in One-Key. Use pinned Unicode
emoji and CLDR Traditional Chinese annotations, handle variation selectors,
ZWJ sequences and skin-tone variants, and filter or annotate unsupported
sequences according to the macOS rendering capability. Rank normal text first
by default; explicit repeated emoji choices may affect local ranking.
All data, favorites and recents remain local. The picker uses a paginated grid
for Emoji results and the existing focused One-Key interaction. See the
[catalog update process](EMOJI-DATA.md).

## Native menu icon / 原生選單圖示

The current B capsule is a separate dynamic status item; it does not replace
the system-managed input-source icon. An experimental native mode design may
use the public InputMethodKit mode dictionary and per-mode icon metadata.
See [native icon research](NATIVE-MODE-ICON.md). Keep the existing behavior
until an isolated prototype passes compatibility and mode-transition tests.

## Long-term ideas / 長期構想

- Refine candidate themes, shortcuts, symbol favorites and local quick phrases
  through user feedback.
- Local scheduled backup and portable migration share a checked snapshot format.
  Continuous opt-in iCloud synchronization is a separate proposal: conflict
  resolution, authenticated/encrypted transfer, explicit consent and privacy
  review are required. First evaluate explicit encrypted export of a portable
  snapshot, with separate vocabulary and settings choices and a recovery
  credential kept separately from the archive. A future opt-in sync prototype
  should sync only authenticated, versioned snapshots, preserve conflicting
  versions for review, and exercise offline edits, interrupted transfers,
  rollback and recovery before automatic sync ships. Keep live SQLite and
  learning caches outside the sync path.
- Optional local prediction model only if measurable benefit outweighs memory,
  latency and power costs.
- Opt-in AI assistant (BYOK or local model), separate from typing. Only
  explicitly selected text is sent when invoked; credentials stay in Keychain.
  No background capture or upload. No implementation is currently included.
