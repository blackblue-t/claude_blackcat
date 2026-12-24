---
description: 把「不准這樣寫」變成會自動擋下來的檢查。使用者說「以後不要再這樣寫」「這個不能用」「又犯一樣的錯」「幫我加 lint」時用。會先判斷該用型別、現成 linter 還是專案規則，並證明規則真的抓得到。不帶參數時從過去的修正找出常犯的錯。
---
<!-- 不設 model:：要讀程式碼判斷，繼承主迴圈模型。
     作法參考 poteto 的 pstack（correct 這個 skill，MIT）。 -->

# 建立專案規則（/lint-rule）

用法：`/lint-rule Controller 不准直接查資料庫`、`/lint-rule`（自己找常犯的錯）、`/lint-rule list`、
`/lint-rule setup`（裝基本組，見最後一節）。

寫在文件裡的規則，Claude 可能漏看；會讓檢查變紅的規則，漏不掉。所以能擋的就不要只寫字。

## 步驟 1：找出要擋什麼

- **有帶描述**：找出 1～3 個真實的違規寫法和正確寫法（用 `code-finder` 找現有程式碼）。找不到正確寫法
  就先問使用者「應該改用什麼」，沒有替代做法的禁令只會讓人繞路。
- **沒帶描述**：看 `git log --oneline -50` 裡的 fix 與 revert、`.claude/worklog-archive/` 的審查
  findings、`.claude/learned/`、CLAUDE.md 的教訓。**同一種錯出現兩次以上**才列入，最多列 5 種給
  使用者挑，每種附證據（commit 或檔案）。
- `list`：列出現有規則、各自目前的違規數（`--rule <代號>`），一次都沒擋到的提議刪掉。結束。

## 步驟 2：選最強的擋法（由上往下，第一個做得到的就用）

| 順位 | 擋法 | 適合 | 例子 |
|:--|:--|:--|:--|
| 1 | 改結構，讓錯的寫不出來 | 有一個正確入口、其他都是舊路 | 刪掉舊函式、改成 private、常數只留一份 |
| 2 | 型別或編譯器 | 值的種類弄混、漏處理某種狀態 | enum 取代字串、必填參數、TypeScript strict |
| 3 | 專案已經在用的 linter | 有現成規則可以打開 | ESLint `no-restricted-imports`、Ruff、Checkstyle、ArchUnit |
| 4 | 專案規則 `.claude/lint/rules.conf` | 看文字就認得出來、上面都不適合 | 禁某個函式、某層不准 import 某層、同一常數不准定義兩次 |
| 5 | 測試 | 要跑起來才知道對不對 | 金額計算、權限、兩條規則的先後順序 |
| 6 | 寫進文件 | 只能靠判斷 | 命名好不好懂、什麼時候該拆檔 |

1～3 會動到正式程式碼或專案設定：說明要改什麼，使用者同意才改；改動大就走 `/go`。

**「邏輯衝突」哪些擋得住**，要跟使用者講實話：

| 衝突 | 怎麼擋 |
|:--|:--|
| 同一個常數、狀態、路徑定義兩份 | 第 4 順位的 `once:` |
| 繞過該走的層（畫面直接查資料庫） | 第 4 順位的 `ban:`＋`files:`，或 ArchUnit |
| 用了已經淘汰的寫法 | `ban:` |
| 兩段商業規則互相矛盾（一邊滿千免運、一邊滿八百） | lint 看不懂意思。寫測試把正確答案固定下來，並把數字收到一個地方 |

## 步驟 3：寫規則（第 4 順位）

格式照 `.claude/lint/rules.conf` 開頭的說明。`fix:` 要寫出**具體的檔名或函式名**。`files:` 寫窄一點，
誤擋一次就會讓人想關掉它。檔案或 hook 不存在 → 請使用者跑 `blackcat --update` 補裝。

## 步驟 4：證明它抓得到（不能省）

1. 用真實的違規寫法試：`bash .claude/hooks/project-lint.sh --rule <代號>`。現有程式碼已經沒有違規時，
   在 `git worktree` 或暫存檔放一段舊的錯誤寫法來試，試完刪掉。**抓不到就是規則沒用，重寫。**
2. 看它有沒有誤抓正確的寫法。有就縮小範圍。
3. 現有違規有幾處？只會擋新寫的行，舊的不會卡住工作。問使用者要不要順便清掉，或加進 WBS。

## 步驟 5：收尾

- 這條規則如果原本寫在 CLAUDE.md 或 `.claude/learned/`，**刪掉那段文字**，不要兩邊都留。
- 回報：規則代號、選了第幾順位和為什麼不選更前面的、證明的輸出、現有違規數。

## `setup`：基本組

兩層一起用，不重複：**現成 linter** 抓語言本身的錯，**專案規則**抓這個專案的規矩。

1. 看專案用什麼語言、已經裝了什麼。已有 linter 就用它的設定，只補缺的；不換工具。
2. 照表提議，使用者同意才裝（會動到專案設定）。套件管理器照 `package-manager` skill：

   | 語言 | 基本組 | 管誰能引用誰 |
   |:--|:--|:--|
   | JavaScript／TypeScript | ESLint 的 `js.configs.recommended`＋`tseslint.configs.recommended`；React 加 `eslint-plugin-react-hooks`；Next.js 用 `eslint-config-next`；TypeScript 開 `strict` | dependency-cruiser |
   | Python | Ruff，`select = ["E", "F", "UP", "B", "SIM", "I"]`；排版交給 `ruff format`，並忽略 `E501` | import-linter |
   | Java | Error Prone 預設規則 | ArchUnit |
   | Go | golangci-lint 預設規則 | 內建的 `internal/` 資料夾 |
   | Rust | `cargo clippy --all-targets -- -D warnings` | 拆 crate |
   | C# | .NET 內建分析器，`AnalysisLevel` 設 `latest-recommended` | ArchUnitNET |

   從官方推薦組開始，不要一次全開；排版交給格式化工具，不要用 lint 管。「管誰能引用誰」等真的亂了再裝。
3. **舊程式一裝就幾百個錯**：先只跑不改，回報各規則有幾個。能自動修的分開提交；其餘用工具的「先記下現有的、
   只擋新的」功能（ESLint `--suppress-all`、golangci-lint `--new-from-merge-base`、Ruff `--add-noqa`），
   或先關掉那條規則。不要混進功能的提交。
4. 專案規則：`.claude/lint/rules.conf` 沒有 `[no-only-test]`、`[no-debug-stop]`、`[no-blind-suppress]`、
   `[no-empty-catch]`、`[no-secret]` 的，照步驟 3、4 的方式補上（擋 `.only`、中斷點、不寫規則名就關檢查、
   空的 catch、金鑰）。新裝的專案已經內建。
5. 確認 `/verify` 的 lint 會跑到它：寫進 `package.json` 的 `scripts` 或專案慣用的地方。
