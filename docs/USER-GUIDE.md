# LKK User Guide

## Install

LKK supports Apple Silicon and macOS 26 or later. Signed, notarized installers
will be available on [GitHub Releases](https://github.com/Wing/LKK-IME/releases).
Development builds are not yet notarized. After installation, add LKK in
System Settings → Keyboard → Text Input → Edit. If the input source is not
visible after the initial installation, sign out and back in.

## Uninstall

Open Preferences → More Settings → Data & Privacy → Uninstall LKK. The
assistant offers settings export and vocabulary backup before confirmation.
After explicit administrator authorization, it disables the current account's
LKK input source, stops the input method, removes the system-installed bundle
and package receipt, and cleans the current account's LKK-specific caches and
update-check record. Personal vocabulary, learning, settings, favorites,
statistics and existing backups are retained for reinstall. Other accounts,
other input sources, downloaded files, manually created development backups,
and macOS-managed diagnostic records are not removed.

For non-standard installation locations, back up data, remove LKK from System
Settings → Keyboard → Text Input → Edit, close the phrase editor and preferences,
then move the matching LKK.app to Trash in Finder (typically `/Library/Input Methods`
or `~/Library/Input Methods`). Sign out and back in if necessary. Do not remove
other input methods or personal vocabulary directories.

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
General → Advanced Features also offers a private local backup folder,
on-demand backup, and restore of a selected export.

More Settings → Data & Privacy → Backup and Mac Migration adds a checked
`.lkkbackup` archive containing settings, vocabulary, learning data and favorites.
Restore settings and merge vocabulary as separately confirmed actions; the latter
creates a recovery backup before merging. Automatic backups are off by default.
Choose daily, weekly or every 30 days and retain 3, 5, 10, 20 or 30 automatic
archives. Backups run locally in the background while LKK is running; privacy
mode pauses them. Manual and recovery backups are never pruned by this policy.
You may explicitly copy a backup to another Mac or choose iCloud Drive as the
export destination; the system may sync that file. LKK does not upload on its
own, synchronize the live SQLite database, or implement continuous cloud sync.
Archives do not include aggregate typing statistics or recent Emoji history.

## Appearance and statistics

General preferences offer candidate styles, color presets and custom colors.
The logo can follow the system or use either wing consistently. Click the
logo in About to replay the animation. Reduce Motion disables animation.
The macOS input source uses a fixed purple wing icon.

Word Count is opt-in from the input menu. It stores aggregate character counts
locally and refreshes while About is visible.

## Emoji and advanced features

In Smart Phonetic, complete a keyword and open its candidate list. Matching
Emoji appear alongside the original text candidates; normal text is never
automatically replaced. Repeated explicit Emoji selections improve local
ranking. Suggestions can be disabled.

One-Key offers Emoji search (type a Chinese or English keyword and press
Enter after committing the query), categories, recent selections, and local
quick phrases. Emoji results use a ten-item grid with arrow navigation, Page Up/Down, number keys, Enter, mouse selection and an independent star button for explicit favorites. Recent, frequent and favorite categories are local. Unicode Emoji 18.0 and CLDR 49 data are bundled, and only
sequences that shape to a supported Apple Color Emoji glyph are offered.
Search text is not stored.

General → Advanced Features includes editable local snippets, custom and
favorite symbols, background and font choices, configurable menu shortcuts,
per-app layout/appearance/Emoji overrides, backups, and seven-day character
count trends. Per-app profiles do not change the global input mode.

## 0.3: optional smart typing and local tools

General → Smart Typing offers independent opt-in Shift toggling (when no
composition or candidate panel is active), temporary English (`Control + Command + /`
by default, returns on space, Enter or Escape), smart boundary spacing,
paired punctuation on clients supporting marked text (the pair wraps the next
composed phrase; Escape or Backspace cancels an empty pair), phonetic fallback, and privacy mode.
The current mode is shown in the input menu, separate menu-bar indicator and a transient A/中 notification;
the system input source icon remains fixed. Smart spacing never rewrites existing
text, only operates at tracked adjacent Chinese/English letter boundaries, skips
common code editors and terminals, supports per-app disabling and a temporary
bypass (Control + Command + semicolon by default). Digits are not forced to have
spaces. Privacy mode pauses new learning, phrase creation, Emoji history and
word counts. Use General → Privacy Mode to enable it directly. Existing data is not deleted.

Set the preferred Emoji skin tone, customize three candidate colors with a live
sample preview, import/export contrast-checked themes and migrate primary native
and advanced settings (a combined backup archive is also available). Quick phrase variables
expand when selected. Theme presets and live candidate font preview are available in the theme editor.

Quick phrases can also use the format `[category | alias] phrase`. For example,
save `[Development | cli] 命令列介面 CLI` and search for `cli` in One-Key →
Search Quick Phrases. Exact aliases appear first. Leave either label empty to
use the other one. To preserve a literal phrase starting with `[` or a
backslash, prefix it with a backslash in the editor. Restore tagged phrases
with LKK 0.5.1 or later.

One-Key adds a local calculator (`128*1.05`), units (`10 km mi`), temperature (`32 f c`), Unicode (`U+1F49C`)
and reference currency conversions (`100 USD TWD`). Explicitly update the fixed
TWD reference table in Advanced Features first. [Frankfurter](https://frankfurter.dev/)
rates are dated references, not live trading or bank quotes. Converted amounts
and queries stay offline. For actual Bank of Taiwan quotes use its [official
site](https://rate.bot.com.tw/xrt/).

Open One-Key, select a tool with an arrow or number key, enter the expression,
press Return, and select the result to insert it into the original input field.
Escape cancels the entire tool. Symbols uses a focused category and symbol selector; choose with arrow keys, numbers or the mouse. Quick Phrases opens its editor when empty, otherwise displays the configured phrases. In Emoji search, tap Shift to switch between Chinese composition and literal English after completing the current composition; Backspace edits the query. The focused panel has been tested for arrow, Return and Backspace isolation and result insertion in TextEdit and an offline WebKit editor. Some hosts may still receive modifier-state notifications. Feedback from other applications is welcome.

### Quick phrase variables

Open the quick phrase editor under More Settings → Tools. For example, add
`Meeting date: {date}`. Choose the phrase in One-Key to expand the current local
date. The editor offers a variable picker and live local preview.

| Variable | Meaning |
| --- | --- |
| `{date}` | Date |
| `{time}` | Time |
| `{datetime}` | Date and time |
| `{year}` | Year |
| `{month}` / `{day}` | Month / day number |
| `{weekday}` | Weekday (Traditional Chinese) |
| `{tomorrow}` / `{yesterday}` | Tomorrow / yesterday |
| `{date_slash}` / `{date_zh}` | Slash-separated / Chinese date |

Search quick phrases in One-Key using Chinese or English keywords; tap Shift to
switch the query mode. Search and variable expansion remain local.

Annual review uses locally collected monthly totals from 0.3 onward, only when
Word Count is enabled. Optional logo animation and thousand-character milestone
messages respect Reduce Motion.

## Updates and support

Tap and release Shift to toggle LKK's internal English mode when enabled;
if an app does not forward modifier events, use LKK's menu or the system's
own input-source toggle. No global keyboard monitor is required. Caps
Lock remains managed by macOS. LKK's separate status item follows the selected
mode and displays a compact, brand-colored `中` or `A` badge while LKK is selected; the separate system input-source wing is not duplicated.
To use the combined wing and mode capsule (B), first move the native input-source item to the hidden menu-bar area using macOS controls, then select the integrated icon from the mode badge menu. Its wing and colors follow the Angel/Devil setting. Select the companion badge (A) from the same menu to revert. LKK does not redecorate or hide the system item itself.
If macOS places the status item in the hidden menu-bar section, expand it and Command-drag the LKK item into the visible area.
Opening Currency Conversion refreshes the fixed TWD reference table if the
cache is older than two hours. The request contains no input or amount.

Stable is the default. Beta also checks `version-beta.json` and offers the higher version. Choose the channel in Software Update, which refreshes automatically when changed. A missing Beta feed falls back to Stable. Switching channels never installs an older version.

Software Update checks the GitHub release manifest. A package must pass
the checksum, macOS trust and signing-team checks before it opens automatically.
Report ordinary bugs via [GitHub Issues](https://github.com/Wing/LKK-IME/issues)
without sharing private text, dictionaries or logs. See the [privacy policy](PRIVACY.md)
and [security reporting policy](../SECURITY.md).

See the [changelog](../CHANGELOG.md) and [release notes](RELEASE-NOTES.md) for version history.
