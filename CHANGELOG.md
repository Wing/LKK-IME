# Changelog

Development history based on committed application metadata. Intermediate local trial builds without a distinct source revision are not separate releases. No milestone below implies notarized public distribution.

## 0.5.5 — Unreleased

- Extend local context coverage and exercise 500 frequency-ranked public dictionary readings.
- Preserve optional Chinese spacing after Latin tokens ending in digits, including UTF8.
- Skip unused date variables during snippet expansion.

## 0.5.4 — Unreleased

- Keep paired punctuation around long compositions across buffer flushes.

## 0.5.3 — Unreleased

- Identify installed builds separately from update channels, refresh on channel changes and reject conflicting checksums for the same version.

## 0.5.2 — Unreleased

- Add opt-in Beta checks alongside Stable with separate caches and shared installer verification.

## 0.5.1 — Unreleased

- Add local categories and aliases to quick phrases, with exact alias matches listed first.
- Add bounded context preferences for selected Traditional Chinese collocations.
- Expand the synthetic candidate quality baseline to cover homophones, longer context and proper names.

## 0.5.0 — Unreleased

- Compact the Emoji grid while retaining labeled tiles, navigation and favorites.
- Add opt-in local scheduled backups with retention, a checked portable settings/vocabulary archive, and explicit migration between Macs.
- Add bilingual quick phrase search, more date variables, candidate theme presets and live font preview.
- Add a synthetic candidate prediction baseline and isolated backup integrity, snapshot and retention tests.

## 0.4.1 — Unreleased

- Add a guided uninstall action with optional settings and vocabulary backups, confirmation and administrator authorization. Preserve personal data by default and remove only explicitly scoped program files, caches and package receipt.
- Add isolated tests for cache cleanup, user-data preservation and symlink refusal.

## 0.4.0 — Unreleased

- Show Emoji results in a keyboard-accessible grid with names, numeric selection and explicit favorite toggles. Add recent, frequent and favorite categories.
- Pin Unicode Emoji 18.0 and CLDR 49, retain system glyph checks, and document a checksum-reviewed catalog update workflow.
- Document release privacy, resource and native input-source icon acceptance criteria.

## 0.3.9 — Unreleased

- Render Chinese and English mode glyphs using actual ink bounds for optical centering; synchronize the companion badge with angel/devil appearance.
- Add an opt-in unified wing and mode capsule for menu bars where the native input-source item is hidden. Preserve the native system item and offer a matching companion badge as the default fallback.

## 0.3.8 — Unreleased

- Use the focused One-Key selector for symbol categories and individual symbols, including keyboard and mouse selection.
- Open the quick phrase editor when the list is empty; retain selection and variable expansion when phrases exist.

## 0.3.7 — 2026-12-06

- Correct AppKit Backspace mapping for One-Key and support local Shift switching between Chinese and literal English in Emoji search.
- Release focused-tool keyboard ownership after completion, cancellation or missing key-up; reset temporary key state. Escape cancels the full tool even with pending Chinese composition.
- Replace the duplicate wing and bracket text with a compact, system-adaptive rounded mode badge. Preserve the native input-source icon.

## 0.3.6 — 2026-12-06

- Prevent stale IMK contexts and legacy candidate views from competing with One-Key's focused panel.
- Keep the separate menu-bar mode indicator visible while LKK is selected and label both Chinese and English modes.

## 0.3.5 — 2026-12-05

- Rework One-Key tool interaction around a focused AppKit panel, without global keyboard monitoring. Native and offline WebKit editor regression tests verify result insertion and isolation of arrow and Return events.
- Separate Chinese and English documentation; expand release and license information.

## 0.3.4 — 2026-12-04

- Refine One-Key key event handling, Shift switching and tool typography.
- Expose supported phrase variables and local preview.
- Known limitation: some web-based inputs may still receive navigation or Return events.

## 0.3.3 — 2026-12-03

- Improve mode switching, preferences navigation, privacy controls, tool prompts and layout.
- Add mode/appearance indicator and automatic reference-rate refresh.

## 0.3.1 — 2026-12-03

- Use marked text for paired punctuation instead of rewriting committed client text.

## 0.3.0 — 2026-12-03

- Add optional phonetic fallback, smart spacing, paired punctuation, English mode and privacy mode.
- Add Emoji skin-tone preferences, phrase variables, calculation, unit, temperature, currency and Unicode tools.
- Add settings migration, theme editing, preview and import/export, monthly typing totals and milestone animation.

## 0.2.0 — 2026-12-02

- Add local Emoji suggestions, search, categories and recents.
- Expand vocabulary backup, per-app preferences, snippets, symbols, shortcuts, themes and statistics.

## 0.1.7 — 2026-12-02

- Adopt independent LKK branding, angel/devil appearance, and dark-mode presentation.
- Refine vocabulary migration, candidate options, help, privacy and release packaging.
- Prepare Developer ID signing and notarization workflow.

## 0.1.1 — 2026-11-26

- Restore software updates using GitHub metadata and verified downloads.
- Remove retired Yahoo services and legacy network functionality.

## 0.1.0 — 2026-11-26

- Port the original KeyKey architecture to native ARM64.
- Preserve input modules and replace proprietary vocabulary and conversion data with redistributable sources.
