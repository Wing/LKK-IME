# LKK-IME

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="Resources/Brand/app-devil.svg">
  <img src="Resources/Brand/app-angel.svg" alt="LKK input method logo" width="128" height="128">
</picture>

[繁體中文](#繁體中文) · [English](#english)

## 繁體中文

LKK 是源自 Yahoo! KeyKey 的開源繁體中文輸入法。出於對經典輸入法的懷念，本專案希望在現代 macOS 上延續原有的操作體驗，並以選用功能補上這些年錯過的進化。

### 功能

- 保留好打注音、傳統注音、倉頡、簡易及原版組字、選字、翻頁、標點操作。
- Apple Silicon 原生建置、本機詞庫與個人化學習、詞庫與設定遷移。
- 選用的中英切換、智慧間距、注音容錯、成對標點及隱私模式。
- Emoji 中文候選、網格選擇器、搜尋、分類、最近使用、常用、收藏及膚色偏好。
- 一點通：快速短語、符號、計算、單位及匯率換算、Unicode 字元。
- 天使／惡魔 Logo、候選窗主題、即時預覽、個別 App 設定、本機統計。

### 安裝與使用

目前是開發測試版本，尚未完成 Developer ID 簽署及 Apple 公證。正式安裝程式將於驗證後提供於 [Releases](https://github.com/Wing/LKK-IME/releases)。安裝後，於「系統設定 → 鍵盤 → 文字輸入 → 編輯」加入 LKK。

- [完整使用說明](docs/USER-GUIDE-zh-TW.md)
- [版本變更紀錄](CHANGELOG.md) · [發布說明](docs/RELEASE-NOTES.md)
- [隱私政策](docs/PRIVACY.md) · [安全回報](SECURITY.md)
- [後續規劃](docs/ROADMAP.md) · [發布程序](docs/RELEASE.md)

### 從原始碼建置

需要 Apple Silicon Mac、macOS 26 或更新版本、完整 Xcode 與 Python 3。首次建置下載並核對公開詞庫及 Emoji 資料。

```sh
bash scripts/build.sh
```

建置保留原版 Xcode 目標，產生替代資料庫並執行測試；開發版 ZIP、PKG 及 SHA-256 校驗值位於 `build/artifacts/`。

### 狀態與隱私

日常輸入、學習、短語及統計以本機處理，不使用已停用的 Yahoo 服務或遙測。軟體更新使用 GitHub；匯率工具使用參考匯率，不傳送金額或輸入文字。原始商業詞庫未包含，候選詞排序及繁簡轉換可能不同。注音為主要維護模式；倉頡與簡易通過基礎自動化測試，歡迎透過 [Issues](https://github.com/Wing/LKK-IME/issues) 回報或貢獻，請勿上傳私人輸入內容或詞庫。

### 授權與來源

本專案採 BSD-3-Clause，保留原始著作權及第三方授權。原始碼基於 [YahooArchive/KeyKey](https://github.com/YahooArchive/KeyKey) 1.1.2528。詳見[移植範圍](docs/UPSTREAM.md)、[授權全文](LICENSE)、[第三方聲明](docs/THIRD-PARTY-NOTICES.md)及[授權文件](Licenses/)。LKK 為獨立專案，非 Yahoo 官方產品。

---

## English

LKK is an open-source Traditional Chinese input method derived from Yahoo! KeyKey. Inspired by nostalgia for the classic input method, it preserves the original interaction on modern macOS while offering optional improvements.

### Features

- Original Smart Mandarin, Traditional Mandarin, Cangjie and Simplex, including composition, candidate navigation and punctuation.
- Native Apple Silicon build, local vocabulary and learning, vocabulary and settings migration.
- Optional Chinese/English switching, smart spacing, phonetic fallback, paired punctuation and privacy mode.
- Emoji suggestions, grid picker, search, categories, recents, frequent items, favorites and skin-tone preference.
- One-Key utilities: snippets, symbols, calculations, unit and currency conversions, Unicode characters.
- Angel/devil branding, candidate themes and previews, per-app preferences and local statistics.

### Installation and usage

Development builds are not yet Developer ID signed or notarized. The verified installer will be available on [Releases](https://github.com/Wing/LKK-IME/releases). After installation, add LKK in System Settings → Keyboard → Text Input → Edit.

- [User guide](docs/USER-GUIDE.md)
- [Changelog](CHANGELOG.md) · [Release notes](docs/RELEASE-NOTES.md)
- [Privacy policy](docs/PRIVACY.md) · [Security reporting](SECURITY.md)
- [Roadmap](docs/ROADMAP.md) · [Release process](docs/RELEASE.md)

### Build from source

Requires an Apple Silicon Mac, macOS 26 or later, Xcode and Python 3. The first build downloads and verifies public vocabulary and Emoji data.

```sh
bash scripts/build.sh
```

The build preserves the original Xcode targets, generates a replacement database, runs tests, and creates development ZIP and PKG artifacts and SHA-256 checksums in `build/artifacts/`.

### Status and privacy

Input, learning, snippets and statistics are processed locally. No retired Yahoo services or telemetry are used. Software updates use GitHub; currency conversion uses reference rates without sending amounts or input text. The original proprietary model is not redistributed; ranking and conversion may differ. Bopomofo is the primary maintained mode; Cangjie and Simplex receive basic automated checks. Feedback and contributions are welcome through [Issues](https://github.com/Wing/LKK-IME/issues). Do not upload private input or vocabulary.

### License and attribution

BSD-3-Clause, with original copyrights and third-party terms retained. Based on [YahooArchive/KeyKey](https://github.com/YahooArchive/KeyKey) 1.1.2528. See the [porting scope](docs/UPSTREAM.md), [license](LICENSE), [third-party notices](docs/THIRD-PARTY-NOTICES.md) and [license texts](Licenses/). LKK is an independent project, not affiliated with or endorsed by Yahoo.
