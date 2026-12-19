# 第三方著作權及授權 / Third-party notices

LKK-IME ports the original Yahoo! KeyKey 1.1.2528 macOS architecture; it is not an official Yahoo product.

| Component | Source | License |
| --- | --- | --- |
| Yahoo! KeyKey (macOS loader, UI, preferences, phrase editor, modules) | [YahooArchive/KeyKey](https://github.com/YahooArchive/KeyKey), commit `81e05f070c070af65cac21e8da28ca4ff2d58905` | BSD-3-Clause, original per-file notices |
| OpenVanilla, Formosa, PlainVanilla, Manjusri, Graphene and related code | Same source release | MIT and BSD-style per-file notices, original copyrights retained |
| Traditional Bopomofo extended table | `upstream/DataTables/bpmf-ext.cin` | Public domain as declared in its header |
| Original Cangjie 3 / Simplex, punctuation and correction tables | Yahoo! KeyKey source release, original CIN provenance retained | BSD-3-Clause release; Cangjie/Simplex based on opendesktop.org.tw tables, merged and extended by yylin and b6s |
| Replacement language model | [McBopomofo](https://github.com/openvanilla/McBopomofo), pinned by `Resources/data-sources.json` | MIT plus libtabe BSD attribution |
| Character and phrase conversion dictionaries | [OpenCC](https://github.com/BYVoid/OpenCC), `ver.1.1.9` (`556ed22496d650bd0b13b6c163be9814637970ae`) | Apache-2.0 |
| Emoji sequences and Traditional Chinese annotations | [Unicode Emoji 18.0](https://www.unicode.org/Public/18.0.0/emoji/) and [CLDR 49](https://github.com/unicode-org/cldr/tree/release-49), pinned by `Resources/emoji-sources.json` | Unicode-3.0 |
| SQLite, zlib, InputMethodKit, Foundation, AppKit, CoreText, WebKit and other macOS frameworks | macOS SDK | System dependencies; not redistributed |
| Apple Color Emoji and system symbols | macOS | System-rendered assets; not redistributed |
| Frankfurter v2 reference exchange rates | [Frankfurter](https://frankfurter.dev/) | External reference-data service; no service code redistributed |

## License texts / 授權全文

The project license is [BSD-3-Clause](../LICENSE) (Copyright © 2026 LKK contributors; Copyright © 2012 Yahoo! Inc.). Individual components retain their own licensing terms; this license does not replace those terms.

| License text | Covered material |
| --- | --- |
| [Yahoo BSD-3-Clause](../Licenses/Yahoo-BSD-3-Clause.txt) | Original KeyKey release |
| [Upstream MIT and BSD notices](../Licenses/Upstream-MIT-and-BSD.txt) | OpenVanilla and other original components |
| [Original copying notice](../upstream/COPYING) | Original contributor attribution and per-file notices |
| [McBopomofo MIT](../Licenses/McBopomofo-MIT.txt) | Replacement language model sources |
| [libtabe](../Licenses/libtabe-COPYING.txt) | Vocabulary attribution |
| [OpenCC Apache-2.0](../Licenses/OpenCC-Apache-2.0.txt) | Character and phrase conversion |
| [Unicode License v3](../Licenses/Unicode-3.0.txt) | Emoji and CLDR data |

LKK 保留上游著作權及各第三方授權全文。上述授權僅適用於相應元件；Apple 系統元件及線上匯率服務並未隨程式重新散布。發行安裝包同時包含授權及來源聲明。原商業資料庫與 Yahoo 商標不包含於 LKK。

The source and binary distribution include the original BSD-3-Clause notice, consolidated source copyright and license notices, McBopomofo MIT, libtabe COPYING, and OpenCC Apache-2.0 in `Licenses/`. The original `upstream/COPYING` and file headers remain authoritative for individual source files.

The McBopomofo-derived model is generated using the original Formosa encoder; its published frequency and reading data is pinned and verified, with no original Yahoo or Sinica corpus. The model includes unigrams and conservative context edges inferred from attested phrase splits, not measured corpus bigram frequencies. The small, editor-curated collocation list in `Resources/local-context-pairs.json` is original LKK project data under BSD-3-Clause. Its readings are cross-checked with the pinned model sources. The associated-phrase table is derived from the same public vocabulary. The original punctuation table is retained without layout changes.

OpenCC text dictionaries are vendored unchanged in `data/opencc/`; the build converts them to the original CIN and C array formats. Those generated outputs carry a modification notice and are not the original KeyKey or Perl-derived conversion tables.

Excluded: Yahoo branding images, old compiled binaries, CEROD/SEE, Apple DotMacKit, old installer/updater, retired tracker and signed-module keys, the old language model and corpus, and the Yahoo/Wikipedia-derived phrase-conversion table.
