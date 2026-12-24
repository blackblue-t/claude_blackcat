---
description: 審查 worklog 記錄的變更範圍（不掃全專案）：逐行審查交給內建 /code-review，另外補查測試品質、規格收斂、文件債，結論寫回 worklog，通過後交給 /commit。
model: opus
---
<!-- 模型路由：一般任務的審查用 opus。每個任務都會跑一次審查，所以這裡是最大的重複花費，
     不預設最貴的模型。關鍵任務（認證、金流、資料遷移…）改跑 /review-deep（強度升一級）。
     總表見 README「模型路由」。 -->

# 程式碼審查（worklog 範圍）

審查範圍**只來自紀錄，不掃全專案**——這是刻意設計：執行階段
（worklog skill）已把動過的檔案與意圖記在 `.claude/worklog.md`，
審查只需要「紀錄 + 這些檔案的 diff」。

本指令是外殼：決定範圍、跑門檻、分級、把 verdict 寫回 worklog 讓
`/commit` 判斷能不能提交。逐行審查交給 Claude Code 內建的 `/code-review`。

**跟 `/verify` 的分工**：verify 問「跑得起來嗎」（跑指令看紅綠），
本指令問「寫得對嗎」（讀 diff 找工具報不出的錯）。所以下面第 0 步
先把 verify 的檢查當門檻跑一次。

## 流程

### 0. 機器檢查門檻（先跑，紅了就別審）

照 `verify.md` 的 `changed` 跑（從 `/review-deep` 來的用 `full`）：測試先查紀錄，這份程式碼已經綠過就不重跑。有 `check-runner` agent 就派它跑，
只收結果；它回報的結束碼（exit）不是 0 就算紅。專案規則也算在內：
`bash .claude/hooks/project-lint.sh`（有這個檔才跑）。

- **紅的** → 停下，回報失敗內容，**不進入審查**——建置壞掉的程式碼
  不值得花貴模型逐行看，先修好再回來。
- **綠的** → 記下結果（審查結論裡要附），進入下一步。

### 1. 決定審查範圍

- 讀 `.claude/worklog.md`，取**上次審查（或提交）之後**的所有條目，
  彙整其 `files:` 清單。
- **並行任務的紀錄**在 `.claude/worklog.d/*.md`（blackcat-dispatch 的
  worktree session 各寫一份，合併後一起出現）——全部讀進來，範圍照樣
  以各檔的 `files:` 彙整。dispatch 合併後的審查基準用
  `git diff <合併前的 base>...HEAD`。
- worklog 不存在或沒有新條目時退回 git 範圍：`git status` +
  `git diff`（含 staged 與未 staged）的變更檔案。兩者都空就回報
  「沒有可審查的變更」並結束。
- `$ARGUMENTS` 有給路徑時，把範圍再縮小到該路徑之下。

### 2. 逐行審查：交給內建 /code-review

用 Skill 工具呼叫 Claude Code 內建的 `code-review`，審查目標設成第 1 步
決定的範圍：

- 序列路線（變更還沒提交）：不帶目標，審目前的 diff。
- 並行路線（已合進整合分支）：目標設成整合分支（branch target），
  基準是合併前的起點。
- `$ARGUMENTS` 給了路徑：目標設成那個路徑。
- 明確指定 effort：第 1 輪 `medium`，限縮重審 `low`（由 `/review-deep` 進來時各升一級：
  `high`／`medium`）。不指定的話它會沿用使用者上次打的等級，結果不可預期。等級越高開的
  審查子代理越多，花費是倍數成長，所以一般任務不用 `high`。
- **不要加 `--fix`**：修的人和審的人要分開，修復由主 session 做。
  也不要加 `--comment`。

內建審查負責正確性、安全、重複程式碼與可簡化之處。它的 findings 帶到
第 3 步分級。

內建 `code-review` 不存在（Claude Code 版本太舊）時，退回自己逐檔審：
讀 worklog 的 did/why 了解意圖，看 `git diff <file>`，檢查正確性、安全、
與周邊程式碼的一致性。

### 2.5 內建審查不管的，自己補查

- **驗證缺口**：worklog 標了 `verify: 未驗證` 的條目，指出該補什麼驗證。
- **測試品質**：拿 UI 文案當斷言（改文字就紅）、快照全包、為覆蓋率湊數
  的測試、跟既有測試重複的。標 `[fix]`，要求改用 role / data-testid 與行為斷言，或刪掉湊數的。
- **規格收斂**：`docs/` 的規格書或 `.claude/plans/` 有本次工作的 spec、requirements 時，
  拿實作逐條對照，抓三種問題：
  - 漏做：規格寫了、實作沒有
  - 範圍蔓延：實作了規格沒寫的功能
  - 描述失真：規格和實作講的是兩回事
  前兩種標 `[fix]` 或 `[design]`；描述失真看哪邊對，實作錯標 `[fix]`，
  規格寫錯標 `[requirement]`。**不要自己改規格文件**，那是使用者的決定。
- **命名**：範圍內新增或改名的檔案、類別、函式，照全域 `naming-style.md` 檢查——類別是
  不是名詞、函式是不是動詞開頭、有沒有用到禁用字、名稱和實際行為對不對得上（名叫
  `getX` 卻會寫資料庫、名叫 `parse` 卻還上傳）。計畫有「命名表」時對照它。標 `[fix]`，
  附建議的新名稱和中文說明；改名會動到對外介面時改標 `[design]`。
- **繞過規則**：這次的 diff 有沒有改 `.claude/lint/rules.conf`、新增 `lint-ok:`、關掉 linter 規則
  或跳過測試。使用者沒同意過的標 `[fix]`，要求還原。
- **重複的錯**：finding 跟以前修過的是同一種（worklog 歸檔或 `.claude/learned/` 有）→ 在結論加一行
  「建議 `/lint-rule <一句話>`」，讓它下次自動被擋。
- **文件債**：範圍內改到對外介面（API 路由、controller、OpenAPI／proto、
  資料庫 schema 與 migration、套件公開的 export、CLI 參數），但對應的
  文件（README、`docs/`、API 文件、CHANGELOG）在這次範圍內沒有一起改
  → 標 `[fix]`，寫明哪個介面變了、哪份文件該更新。程式改了文件沒跟上，
  比沒寫文件更糟，因為讀的人會被誤導。

### 3. 每個 finding 標分級（判斷權在審查者，用清單不用感覺）

- **`fix`**：可直接修。必須**同時**滿足：不改公開介面/函式簽名/API 格式、
  不改資料格式或 schema、不新增依賴或檔案（測試檔除外）、不違背
  requirements 文件寫明的行為。
- **`design`**：上面任一條不滿足，但需求本身沒問題 → 回 `/plan` 調架構。
- **`requirement`**：問題出在需求矛盾或漏洞 → 回 `/grill` 補需求。

**只要有一個 `design`/`requirement` 級 finding，整輪不進入直接修流程**
——先解決高層級問題（它可能讓小修白做）。

### 4. 結論寫回 worklog

把審查結論**追加**到 `.claude/worklog.md`：

```markdown
## Review (round N)
- verdict: pass          # 或 needs-fix / escalate
- checks: build/type/lint 綠；test 相關 32 過   # 第 0 步的結果，寫明相關／全部／沿用
- scope: <審查了哪些檔案>
- findings:
  - [fix] <檔案:行> <問題與建議>       # pass 且無發現時寫 none
  - [design] <...>
```

### 5. 收尾（依 verdict）

- **pass** → 提醒使用者跑 `/commit` 完成提交。
- **needs-fix**（全部是 `fix` 級）→ 列出待修項，指示：**由主 session
  （執行模型）修**，不是本 session——修的人與審的人分離。主 session
  每修一項在 worklog 追加 `## Fix:` 條目（含 files/did/verify）。
- **escalate**（含 `design`/`requirement` 級）→ 指路回 `/plan` 或
  `/grill`，本輪不修任何東西。

### 6. 限縮重審（第 2 輪起）

worklog 裡已有 `## Review (round N)` 和對應 `## Fix:` 條目時，本次是
限縮重審：

- **只看**上一輪每個 finding + 對應的 Fix 條目 + 修復檔案的 diff +
  驗證結果——確認真的修了、沒修出新問題。上輪已 pass 的部分不重看。
- 修復的 diff 要親自看，不是聽 Fix 條目說修好了就信。
- **上限 2 輪**：同一個 finding 第 2 輪還過不了，或累計已審 2 輪，
  寫 `verdict: escalate` 停下來交使用者裁決，不准第 3 輪自動循環。
