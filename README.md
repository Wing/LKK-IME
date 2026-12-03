# LKK-IME

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="Resources/Brand/app-devil.svg">
  <img src="Resources/Brand/app-angel.svg" alt="LKK input method logo" width="128" height="128">
</picture>

LKK 是一款源自 Yahoo! KeyKey 的開源繁體中文輸入法。出於對經典輸入法的懷念，本專案希望透過移植與維護，讓熟悉 Yahoo! KeyKey 的使用者能夠在現代 macOS 上延續原有的使用體驗。

LKK is an open-source Traditional Chinese input method derived from Yahoo! KeyKey. Inspired by nostalgia for the classic input method, this project aims to preserve its original user experience and keep it running on modern macOS.

原始碼基礎 / Upstream: [YahooArchive/KeyKey](https://github.com/YahooArchive/KeyKey) 1.1.2528. [Porting scope](docs/UPSTREAM.md).

## 功能 / Features

- 原版智慧注音、傳統注音、倉頡及速成 / Original Smart Mandarin, Traditional Mandarin, Cangjie and Simplex.
- 原版組字、候選視窗、標點、快捷鍵與偏好設定 / Original composition, candidate panels, punctuation, shortcuts and preferences.
- Apple Silicon 原生建置 / Native ARM64 build.
- 本機詞庫、個人化學習與匯入前備份 / Local vocabulary, personalization and recovery export before import.
- 候選字配色主題及天使／惡魔 Logo / Candidate color themes and angel/devil branding.
- 本機 Emoji 候選、中文搜尋、分類與最近使用 / Local Emoji suggestions, Chinese search, categories and recents.
- 進階設定、快速短語、符號收藏、快捷鍵、個別 App 外觀及本機統計 / Advanced settings, snippets, symbol favorites, configurable shortcuts, per-app appearance and local statistics.
- 選用的 Shift 中英切換、暫時英文、智慧間距、注音容錯、成對標點及隱私模式 / Optional Shift mode switching, temporary English, smart spacing, phonetic fallback, paired punctuation and privacy mode.
- Emoji 膚色偏好、色彩主題編輯、設定遷移、一點通本機工具 / Emoji skin-tone preference, custom theme editing, settings migration and local One-Key utilities.
- 不使用已停止的 Yahoo 線上服務或遙測 / No retired Yahoo online services or telemetry.

## 建置 / Build

需要 Apple Silicon Mac、macOS 26 或更新版本、完整 Xcode 與 Python 3。首次建置會下載並核對公開詞庫資料。執行：

Requires an Apple Silicon Mac, macOS 26 or later, Xcode and Python 3. The first build downloads and verifies public vocabulary data.

```sh
bash scripts/build.sh
```

建置程序保留原版 Xcode 目標，產生替代詞庫並執行測試，最後在 `build/artifacts/` 輸出開發版 ZIP、PKG 及 SHA-256 校驗值。

The script builds the original Xcode targets, generates the replacement SQLite database, tests the original input contexts, and creates an ad-hoc-signed development ZIP, PKG, and SHA-256 checksums in `build/artifacts/`.

## 軟體更新 / Software updates

偏好設定的「軟體更新」從 GitHub 取得版本資訊，並在你按下下載更新後驗證安裝檔 SHA-256。下載期間可關閉偏好設定視窗；只有通過 macOS 安裝信任檢查且簽章團隊與目前安裝版本一致的安裝檔才會自動開啟安裝器。開發版會提示並開啟發布頁，並不自動安裝。

The Software Update pane checks GitHub for release information and verifies SHA-256. Downloads continue when preferences are closed. Automatic opening requires macOS install trust and a Developer ID Installer belonging to the same signing team as the installed app. Development builds instead direct users to the releases page.

## 使用說明 / User guide

- [繁體中文](docs/USER-GUIDE-zh-TW.md) · [English](docs/USER-GUIDE.md)
- [隱私政策 / Privacy](docs/PRIVACY.md) · [安全回報 / Security](SECURITY.md)
- [後續規劃 / Roadmap](docs/ROADMAP.md) · [發行程序 / Release process](docs/RELEASE.md)

## 狀態 / Status

目前為開發測試版本，尚未完成 Apple 公證。原始商業詞庫未包含於本專案，因此候選詞排序與繁簡轉換結果可能有所不同。注音是主要維護模式；倉頡與簡易通過基礎自動化測試，歡迎熟悉的使用者提供回饋。

This is a development build, not a notarized public installer. The original proprietary language model is not redistributed; ranking and phrase conversion may differ. Bopomofo is the primary maintained mode; Cangjie and Simplex receive basic automated checks and welcome community feedback.

## 授權 / License

BSD-3-Clause. See [LICENSE](LICENSE) and [third-party notices](docs/THIRD-PARTY-NOTICES.md). LKK is an independent project, not affiliated with or endorsed by Yahoo.
