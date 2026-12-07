# Privacy / 隱私政策

LKK-IME is designed as a local input method. It does not upload typed text,
personal dictionaries, learning data, usage statistics, or diagnostics.
Typing and candidate selection work offline. Word counting is optional and
stores aggregate character totals locally.

LKK-IME 以本機運作為原則，不上傳輸入內容、個人詞庫、學習資料、使用統計或診斷資料。
輸入與選字不需要網路。字數統計可自行啟用，只在本機保存字元數量。

The optional update checker requests the release manifest and, after explicit
confirmation, an installer from GitHub. The network provider may observe
ordinary connection metadata such as IP address. The help and report links
open a browser only when selected. No report is automatically sent.

選用的軟體更新功能會向 GitHub 取得版本資訊，使用者主動下載時才取得安裝檔。
網路服務商可能取得一般連線資訊（例如 IP 位址）。輔助說明及問題回報只在使用者
主動操作時開啟瀏覽器，不會自動提交回報。

Personal phrases and learned preferences remain in the local user account.
Export files and automatic recovery copies contain personal data; keep them
private, and never attach them to public issues.

自訂詞與個人化學習資料保存在本機帳號。匯出檔及匯入前的復原備份可能包含個人資料，
請妥善保管，不要附加到公開 Issue。

Emoji lookup uses the bundled local catalog. The app stores only the selected
Emoji, selection count and last-use time for ranking and recents; search
queries and surrounding text are not recorded. Explicit Emoji favorites stay local and may be included in settings exports. User-defined snippets, favorite
symbols, shortcut settings and explicitly chosen application bundle identifiers
also stay on this Mac.

Emoji 查詢使用本機資料；個人化排序僅保存選取的 Emoji、次數及最後使用時間，
不保存搜尋文字或前後文。手動收藏的 Emoji 亦只留在本機，並可隨設定匯出。快速短語、符號收藏、快捷鍵及使用者明確選擇的
應用程式識別名稱均留在本機。

Privacy mode pauses new candidate learning, explicit phrase creation, Emoji
history and aggregate counting. Annual review stores monthly totals only.
The currency tool downloads a fixed TWD reference table from
Frankfurter when explicitly opened if the cache is older than two hours, or manually refreshed; individual queries, amounts, and
surrounding text are never sent. Settings exports can include personal snippets
and app identifiers; keep them private.

隱私模式暫停學習、造詞、Emoji 紀錄與統計；年度回顧只記錄每月總數。
匯率工具僅在使用者開啟工具且快取超過兩小時，或手動更新時從 Frankfurter 下載固定 TWD 參考匯率表，
不傳送金額、查詢或輸入文字。設定匯出可能含個人短語及 App 識別名稱，請妥善保管。

AI features are not included. Any future network-backed feature requires an
explicit privacy review.

Automatic local archives are opt-in and paused by privacy mode. They contain
portable settings and a vocabulary/learning export, not typed text logs, aggregate
statistics or Emoji recents. Files are owner-readable/writable only when created;
the archive digest detects corruption but is not encryption or authentication.
Manual export can target a location chosen by the user, including iCloud Drive.
The operating system or selected service may synchronize that file; LKK does not
perform continuous cloud synchronization or send user data itself.

自動備份預設關閉，隱私模式暫停自動備份。備份包含個人詞庫、學習資料及可攜設定，
不含輸入文字紀錄、字數統計及 Emoji 最近使用紀錄。檔案建立時僅限帳號本人讀寫，
校驗值用來偵測損壞，並非加密。手動匯出可由使用者選擇 iCloud Drive 等位置，
系統或該服務可能同步檔案；LKK 不會自行上傳或持續同步。
