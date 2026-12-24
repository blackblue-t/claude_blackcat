---
description: 機器檢查：跑建置、型別、lint、測試，回報紅綠。純執行指令看結果，不讀程式碼、不做判斷。想要「有沒有壞掉」的答案就跑這個。
model: sonnet
---
<!-- 模型路由：跑指令看輸出是機械活，sonnet 就夠。判斷性的審查交給
     /review-code（opus）。 -->

# 機器檢查（/verify）

**跟 `/review-code` 的分工**（兩者常被搞混）：

| | `/verify`（本指令） | `/review-code` |
|:--|:--|:--|
| 做什麼 | **跑指令**：build / type / lint / test | **讀程式碼**：diff 逐行看 |
| 找什麼 | 工具會報的錯（編譯失敗、測試紅） | 工具報不出的錯（邏輯漏洞、安全、爛測試） |
| 答案 | PASS / FAIL | verdict: pass / needs-fix + findings |
| 模型 | sonnet（便宜） | opus（較貴） |
| 何時 | 隨時想確認沒壞掉 | 一段工作完成、要提交之前 |

一句話：**verify 問「跑得起來嗎」，review-code 問「寫得對嗎」。**
`/review-code` 會先自己跑一次本指令的檢查當作門檻——建置都紅了不值得
花錢審查。

## 說明

專案有 `check-runner` agent（`.claude/agents/check-runner.md`）時，第 1～4 項派它跑，只收紅綠與
失敗重點，測試輸出不會塞進目前的對話；第 5、6 項自己做。沒有就全部自己跑。

依以下確切順序執行驗證：

### 1. 建置檢查
- 執行專案的建置指令
- 如失敗則報告錯誤並停止

### 2. 型別檢查
- 執行 TypeScript/型別檢查器
- 報告所有錯誤含檔案:行號

### 3. Lint 檢查
- 執行 linter
- 報告警告和錯誤

### 4. 測試
- 範圍照下面「測試跑多少」。先查有沒有跑過，沒跑過才跑，綠了就記下來
- 報告通過/失敗數量；沒跑全部就寫明「只跑相關的」
- 覆蓋率不報，使用者要才跑，而且只看這次改到的檔

### 4.5 專案規則
- 有 `.claude/hooks/project-lint.sh` 就跑 `bash .claude/hooks/project-lint.sh`（只看這次改動的行）
- 結束碼 2＝有違規，算 FAIL，照它的 `fix:` 列出來

### 5. Console.log 稽核
- 搜尋原始碼中的 console.log
- 報告位置

### 6. Git 狀態
- 顯示未提交的變更
- 顯示自上次 commit 以來修改的檔案

## 輸出

產出簡潔的驗證報告：

```
VERIFICATION: [PASS/FAIL]

Build:    [OK/FAIL]
Types:    [OK/X errors]
Lint:     [OK/X issues]
Tests:    [X/Y passed]（相關 / 全部 / 沿用上次）
Rules:    [OK/X violations]
Secrets:  [OK/X found]
Logs:     [OK/X console.logs]

Ready for PR: [YES/NO]
```

如有任何關鍵問題，列出並附修復建議。

## 邊界

- **只跑指令、只回報結果**——不改程式碼、不修測試、不做程式碼判斷。
  發現問題就列出來，修不修由使用者或後續流程決定。
- 計畫歸檔不是本指令的事（那是 `/commit` 與 `/clean-plan` 的職責）。

## 參數

$ARGUMENTS 可以是：
- `quick` - 僅建置 + 型別
- `changed` - 所有檢查，測試只跑相關的（預設）
- `full` - 所有檢查，跑全部測試
- `pre-commit` - 同 `changed`
- `pre-pr` - `full` 加安全掃描
- `slow` - 不做檢查，找出測試為什麼慢、為什麼一改就壞一堆（見最後一節）

## 測試跑多少（唯一來源，其他指令都照這裡）

| 時機 | 跑什麼 |
|:--|:--|
| 寫程式的每一輪（含 TDD 的紅與綠） | 只跑正在改的那一兩個測試檔 |
| 做完、審查前、審查後修正 | 相關測試 |
| 平行任務的 worktree 裡 | 相關測試，全部測試留到合併後 |
| 關鍵任務審查前 | 全部 |
| **合併回主分支前；直接在主分支上做的，推送前** | **全部** |

**改用全部測試**的情況：改到套件或 lock 檔、建置或測試設定、環境變數、資料庫結構或 migration、很多測試共用的
假資料；或找不出哪些測試相關。專案的全部測試**一分鐘內跑得完，就直接跑全部**，不用挑。

**「相關」不等於「單元測試」**：改到 API、資料庫存取、外部服務，要包含碰到它的整合測試。

### 步驟

1. `bash .claude/hooks/test-state.sh check changed`（要全部就用 `full`）。印 `fresh` → 這份程式碼已經綠過，
   **不重跑**，報告寫「沿用上次」。沒有這支腳本就略過 1、4。
2. `bash .claude/hooks/test-state.sh files` 列出這次改到的檔，挑對應的測試：

   | 工具 | 只跑相關的 |
   |:--|:--|
   | Vitest | `vitest related <改到的檔> --run` |
   | Jest | `jest --findRelatedTests <改到的檔>` |
   | pytest | 專案已裝 pytest-testmon 用 `pytest --testmon`；沒裝就跑對應的測試檔，加上 `grep` 到有 import 被改模組的測試檔 |
   | Go | `go test ./...`，沒受影響的套件會用快取 |
   | Rust | `cargo test -p <改到的 crate>` |
   | Maven／Gradle | `mvn test -Dtest=<類別>`／`gradle test --tests <類別>`；多模組加 `-pl <模組> -am` 或指定模組 |
   | .NET | `dotnet test --filter <類別>` |
   | Nx／Turborepo | `nx affected -t test`／`turbo run test --affected` |

   寫法以專案裝的版本為準。改到的檔**一個測試都對不到** → 不能當作通過，照上面跑全部，並在報告說這裡沒有測試。
3. 看結束碼，紅的就停。不為了變綠去跳過或刪測試。
4. 綠了才記：`bash .claude/hooks/test-state.sh mark changed`（跑全部的用 `full`）。

全部測試紅了，而相關測試是綠的：先在主分支跑那幾個，本來就紅的回報使用者，不算這次的錯；這次弄壞的照
`debug.md` 修，修完只重跑紅的那幾個和相關的，最後再跑一次全部。

## `slow`：測試太慢，或改一點壞一堆

只找原因、列清單，**不刪不改**。使用者挑了才動手，走 `/go`。

1. **量時間**：跑一次全部，記總秒數和最慢的 20 個（pytest `--durations=20`、Vitest／Jest 看各檔時間、
   Gradle／Maven 看報告）。輸出導到暫存檔再摘要。
2. **找原因**，每項附檔案與秒數：

   | 現象 | 怎麼找 | 建議 |
   |:--|:--|:--|
   | 慢的測試太多 | 開瀏覽器、連真的資料庫、`sleep` 或固定等待 | 邏輯抽出來用單元測試，只留關鍵流程；固定等待改成等條件 |
   | 重複 | 好幾個測試驗同一個行為 | 留最貼近行為的那個 |
   | 綁在細節上 | 斷言畫面文字、整頁快照、內部呼叫次數 | 改驗結果 |
   | 什麼都沒驗到 | 全是假物件、只測 getter 或常數 | 刪 |
   | 程式綁太緊 | 被最多檔案 import 的前 5 個檔，改它就牽動多少測試 | 拆小，再用 `/lint-rule` 限制誰能引用誰 |
3. 列成一張表：測試或檔案、問題、建議（刪／改寫／拆）、預計省多少時間。每個建議刪的都要寫**哪個測試還會
   擋住同樣的錯**；沒有就不能建議刪。
4. 問使用者要做哪幾項。
