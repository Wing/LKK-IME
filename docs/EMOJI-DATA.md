# Emoji catalog update / Emoji 資料更新

The app uses bundled Unicode Emoji sequences and CLDR Traditional Chinese
names and annotations. No runtime catalog downloads are performed. The pinned
source lock is `Resources/emoji-sources.json` and the builder validates SHA-256,
the declared Unicode version, unique fully qualified sequences and license text.

## Maintainer workflow

1. Check the stable [Unicode releases](https://unicode.org/releases/) and [CLDR releases](https://cldr.unicode.org/index/downloads). Do not use a draft or a moving branch.
2. Create a reviewable candidate lock, for example:

   ```sh
   mkdir -p build
   python3 scripts/prepare-emoji-update.py --emoji-version 18.0 --cldr-release 49 --output build/emoji-sources-candidate.json
   ```

3. Review the official URLs, version, checksums, counts and Unicode license. The script fails if the license differs from the distributed text. Review the candidate and update the tracked lock only after acceptance.
4. Build with `bash scripts/build.sh`. Verify known Chinese/English keywords, skin tones, flags, ZWJ sequences, new additions, missing glyph behavior, and favorite/recents preservation. Check cold and warm lookup timing and update the guides and third-party notices.
5. Distribute the new catalog within a normal signed application release. Runtime glyph filtering remains authoritative: a catalog sequence may be newer than the installed Apple Color Emoji font.

The update workflow never sends user selections, text, history or favorites to Unicode or CLDR.
