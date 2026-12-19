# 發布說明 / Release notes

## 繁體中文 — 0.5.5 開發版

LKK 延續 Yahoo! KeyKey 的經典組字、選字與標點操作，在 Apple Silicon 上提供原生輸入法及選用的現代功能。

- 改善「公式推導」、「重設密碼」首選詞，以及 UTF8 等字詞後的智慧間距。
- 智慧標點在長句分段送出時保留右括號。
- 軟體更新預設為正式版，可選擇加入 Beta 測試。
- 好打注音、傳統注音、倉頡與簡易；本機詞庫與學習。
- 智慧輸入、Emoji、快速短語、一點通工具、隱私模式。
- Emoji 網格選擇器、最近使用、常用及收藏；更新至 Unicode Emoji 18.0 與 CLDR 49，仍以系統字型實際支援為準。
- 緊湊 Emoji 網格、本機自動備份與保留份數、跨 Mac 完整備份格式、快速短語搜尋與日期變數、主題預設與字體預覽。
- 快速短語支援本機分類與縮寫，可用 `cli` 等縮寫找出並插入中英混合短語。
- 解除安裝精靈提供備份提示，移除程式與專屬快取並保留個人資料。已通過合成檔案測試；正式的移除／重新安裝驗收仍待獨立環境驗證。
- 天使／惡魔外觀、候選窗主題、設定及詞庫備份。
- 符號表統一使用一點通焦點選擇器；快速短語清單為空時直接開啟編輯器，已有短語則提供選單。
- 中英狀態徽章採品牌配色與字形置中，隨天使／惡魔外觀更新。可從徽章選單選用一體式羽翼膠囊；請先將 macOS 原生輸入法圖示移至選單列隱藏區，以免重複。LKK 不會自動更改系統選單列設定。

一點通已通過原生 TextEdit 與離線 WebKit 編輯器的計算、方向鍵、Enter、取消及焦點恢復測試；其他 App（包括 Teams）仍需實際使用驗證。尚未完成 Developer ID 簽署、公證及乾淨環境驗收，不是正式公開安裝版本。原始商業詞庫未包含，排序可能不同；倉頡與簡易需要社群實際驗證。部分 App 的修飾鍵轉送行為可能不同。

參閱[使用說明](USER-GUIDE-zh-TW.md)及[變更紀錄](../CHANGELOG.md)。

## English — 0.5.5 development build

LKK preserves classic KeyKey composition, candidate selection and punctuation on Apple Silicon, with optional modern input features.

- Improve technical phrase ranking and optional spacing after Latin terms ending in digits.
- Keep closing punctuation after the entire composition during long input.
- Software Update defaults to Stable with optional Beta checks.
- Smart Mandarin, Traditional Mandarin, Cangjie and Simplex; local vocabulary and learning.
- Smart input, Emoji, snippets, One-Key tools and privacy mode.
- Emoji grid, recents, frequently used items and favorites; pinned Emoji 18.0 / CLDR 49 with system glyph checks.
- Compact grid, opt-in scheduled local backups and retention, portable Mac migration archives, quick phrase search and date variables, theme presets and live font preview.
- Local quick phrase categories and aliases let you retrieve mixed-language snippets such as `cli`.
- Guided uninstall with backup prompts and personal-data preservation; isolated file tests passed, actual uninstall/reinstall acceptance remains pending in a separate environment.
- Angel/devil appearance, candidate themes, settings and vocabulary backups.
- Use the focused One-Key selector for symbols; open the phrase editor when the quick phrase list is empty, otherwise show the configured phrases.
- Center mode glyphs by ink bounds and synchronize the companion badge with brand appearance. Opt into the combined wing capsule after hiding the native input-source item via macOS menu-bar controls. LKK does not change system menu-bar settings.

One-Key passed calculation, arrow/Return isolation, cancellation and focus restoration tests in TextEdit and an offline WebKit editor. Other applications, including Teams, require real-world validation. Developer ID signing, notarization and clean-system acceptance remain pending. This is not a public production installer. The proprietary vocabulary is not included; ranking may differ. Cangjie and Simplex need community testing. Modifier-key delivery varies by application.

See the [user guide](USER-GUIDE.md) and [changelog](../CHANGELOG.md).
