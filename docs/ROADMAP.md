# Roadmap / 開發方向

LKK preserves the original KeyKey interaction while keeping typing local.
Feature proposals must not silently alter normal typing or transmit input.

## Release gates / 正式發布

- Verify the Developer ID Application and Installer identities, notarization,
  trusted update delivery, clean install, upgrade, restart and data preservation.
- Publish the immutable package and matching SHA-256 manifest together.
- Document the tested application matrix and known input-mode limitations.

## Candidate quality / 候選詞品質

Evaluate ranking against a reproducible, synthetic Traditional Chinese corpus.
Phrase-derived context estimates supplement the original engine's local
personalization; a measured licensed corpus may improve quality later.

0.3 adds cache eviction correctness, opt-in phonetic fallback, optional English
switching/spacing, privacy controls, skin-tone preference, local utilities, theme
exchange, settings migration, and monthly aggregate review. Next: measured
ranking quality, broader client compatibility, grid picker, dynamic mode icon
through supported macOS mechanisms, and more complete typing-session tests.

## Emoji (development implementation)

Two complementary modes: contextual emoji candidates alongside normal words,
and a user-invoked searchable/category picker in One-Key. Use pinned Unicode
emoji and CLDR Traditional Chinese annotations, handle variation selectors,
ZWJ sequences and skin-tone variants, and filter or annotate unsupported
sequences according to the macOS rendering capability. Rank normal text first
by default; explicit repeated emoji choices may affect local ranking.
All data and recents remain local. The initial implementation uses paginated
native candidate lists for keyword and category selection; a graphical grid
is a potential later extension.

## Long-term ideas / 長期構想

- Refine candidate themes, shortcuts, symbol favorites and local quick phrases
  through user feedback.
- Optional local prediction model only if measurable benefit outweighs memory,
  latency and power costs.
- Opt-in AI assistant (BYOK or local model), separate from typing. Only
  explicitly selected text is sent when invoked; credentials stay in Keychain.
  No background capture or upload. No implementation is currently included.
