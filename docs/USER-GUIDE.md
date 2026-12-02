# LKK User Guide

## Install

LKK supports Apple Silicon and macOS 26 or later. Signed, notarized installers
will be available on [GitHub Releases](https://github.com/Wing/LKK-IME/releases).
Development builds are not yet notarized. After installation, add LKK in
System Settings → Keyboard → Text Input → Edit. If the input source is not
visible after the initial installation, sign out and back in.

## Typing

Choose Smart Phonetic, Traditional Phonetic, Cangjie or Simplex from the input
source menu. Composition, candidate selection, paging and punctuation retain
the original interaction. Bopomofo is the primary tested mode.

| Action | Default shortcut |
|---|---|
| One-Key | Backtick (configurable) |
| Switch input mode | Control + backslash (configurable) |
| Full-width alphanumerics | Shift + Command + Space |
| Traditional to simplified Chinese | Control + Command + G |
| Symbols | Control + Command + period |

One-Key opens local tools including the symbol panel and user-defined plain
text snippets. Retired web dictionary and search services are not available.
The symbol panel includes punctuation, mathematics, arrows, currency and
units, shapes and marks, and user-defined text.

## Personal vocabulary

Open Preferences → Phrase Management for import, export and the phrase
editor. Import an existing MJSR text export from KeyKey or LKK. Encrypted
legacy learning caches are not decoded; valid plain phrases are imported.
Readable cache entries are merged without replacing current preferences,
and a local recovery export is made before import. Keep these files private.
The original proprietary database is not supported for direct import.

## Appearance and statistics

General preferences offer candidate styles, color presets and custom colors.
The logo can follow the system or use either wing consistently. Click the
logo in About to replay the animation. Reduce Motion disables animation.
The macOS input source uses a fixed purple wing icon.

Word Count is opt-in from the input menu. It stores aggregate character counts
locally and refreshes while About is visible.

## Updates and support

Software Update checks the GitHub release manifest. A package must pass
the checksum, macOS trust and signing-team checks before it opens automatically.
Report ordinary bugs via [GitHub Issues](https://github.com/Wing/LKK-IME/issues)
without sharing private text, dictionaries or logs. See the [privacy policy](PRIVACY.md)
and [security reporting policy](../SECURITY.md).
