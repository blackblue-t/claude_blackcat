---
description: 在 Claude Code 內操作並行任務調度：預覽、執行、盯進度、合併、清理。包裝 blackcat-dispatch 終端指令。
model: sonnet
---
<!-- 模型路由：調度是機械操作（跑指令、盯狀態、報結果），sonnet 就夠。
     真正花腦的執行發生在各 worktree 的 headless session 裡。 -->

# 並行任務調度（/dispatch）

把 `/plan` 匯出的 `.claude/tasks/*.md` 交給 `blackcat-dispatch` 並行執行。
你（Claude）負責跑指令、盯進度、把結果整理給使用者。

## 先搞懂：合併有兩層（別誤判順序）

```
第 1 層  /dispatch --merge   任務分支 → 整合分支 integrate/*（main 完全不動）
第 2 層  /commit             整合分支 → main（僅在 /review-code pass 之後）
```

從 main/master 出發的真跑會**自動建立整合分支並切換 HEAD**（dry-run 不會，
只提示）。所以**相對於 main，順序是 review → merge**——`--merge` 合的只是
中繼站。跟使用者說明狀態時務必講清楚這兩層。

參數直通：`$ARGUMENTS` 原樣傳給 `blackcat-dispatch`
（例：`/dispatch --dry-run`、`/dispatch --max 3`、`/dispatch --merge`、
`/dispatch --status`、`/dispatch --clean`、`/dispatch --windows`）。

`--windows`（或 conf 設 `DISPATCH_WINDOW=1`）：每個任務開一個**實體
終端視窗**，標題 `bc-<任務slug>`，使用者可即時盯各 session 不會搞混；
成功自動關窗、失敗留窗待查。用了視窗模式就不必再定期報 log 進度——
使用者自己看得到，你只需在全部結束後整理結果。

## 流程

1. **前置檢查**：
   - `command -v blackcat-dispatch`——找不到就請使用者重跑全域安裝
     （blackcat repo 的 `install.bat` / `install.sh`），不要自己找路徑硬跑。
   - **權限模式**：看 `.claude/dispatch.conf` 的 `DISPATCH_PERMISSIONS`
     （沒設 = 預設 `skip`，可全自動）。若是 `acceptEdits`，警告使用者：
     headless session 將無法執行驗證指令與 git commit（實測會讓任務
     全部卡死在 pending），除非專案 permissions 有放行——請確認或改 conf。
   - 無參數（= 要執行任務）時先跑一次 `blackcat-dispatch --dry-run`
     給使用者看會啟動哪些任務、預設併發數，**確認後才真正執行**。
2. **執行**：`blackcat-dispatch $ARGUMENTS`。
   - 執行模式（無參數或只有 --max）耗時較長：用背景執行，期間每
     30-60 秒跑 `blackcat-dispatch --status` 回報一次進度，不要傻等。
   - **進度判讀紀律**（實測教訓）：執行中的觀察只能當線索、不能當結論
     ——log 在結束前是不完整的緩衝、`git status` 會抓到 agent 的暫存檔。
     實際執行參數以**啟動時的 stdout** 與 `--status` 的
     `last run actual values` 為準。等 session 結束讀完整 log 再下判斷。
   - `--dry-run` / `--status` / `--merge` / `--clean` 都很快，直接前景跑。
3. **報告**：
   - 執行完成：整理每個任務 done/FAIL；FAIL 的把
     `.claude/dispatch-logs/<slug>.log` 的關鍵錯誤摘出來（不要整份貼）。
   - 各任務只跑自己的相關測試，全部測試在 `/commit` 合併回主分支前跑一次，不要每個任務各跑一次。
   - 合併完成：提醒「開**新** session 跑 /review-code，然後 /commit」。
     不要在本 session 直接接著 review——跨 session 審查是流程的刻意設計。
   - 合併衝突：dispatcher 會停下。派 `conflict-resolver` agent 解（它會先讀兩個任務檔，知道各自要做
     什麼）；它回 `DONE` 就看過它的決定、commit，再跑 `/dispatch --merge` 續行。回 `BLOCKED` 就
     把取捨拿給使用者選。

## worktree 裡有什麼

- 任務檔：派工前 dispatcher 會把未 commit 的任務檔 commit 到基底分支
  （從 main 出發時是整合分支，main 不動），worktree 才讀得到。
- gitignored 檔案（`.env`、`.mcp.json`）：照專案根目錄的 `.worktreeinclude`
  複製進每個 worktree；沒有這個檔就複製 `.env`、`.env.local`、`.mcp.json`、
  `.claude/settings.local.json`。這些檔案常含 API key，`--clean` 會連同
  worktree 一起刪掉，別留著被遺棄的 worktree。

## 邊界

- 不改任務檔內容（那是 /plan 的產出）；任務不對就回去改計畫重新匯出。
- 不代替使用者做「要不要執行」的決定；dry-run 確認是必經步驟。
- 不 push、不動 worktree 內部——一切透過 blackcat-dispatch 操作。

## 連續模式：`bcd --loop`

跟上面的並行派工是兩回事：並行是「同時做好幾個互不相干的任務檔」，連續是「照 WBS 一個接
一個做」。使用者說「讓它自己一直做」「跑整個里程碑」時用這個。

```bash
blackcat-dispatch --loop --dry-run       # 預覽
blackcat-dispatch --loop                 # 最多 5 個任務
blackcat-dispatch --loop 10 --budget 3   # 最多 10 個，每個任務約 3 美元上限
```

- 每個任務一個全新的 headless session 跑 `/task-auto`，做完寫狀態到
  `.claude/dispatch-logs/loop-status`，不是 `DONE` 就停。
- 在主分支上會自動開 `auto/<時間>` 分支。跑完把結果摘要給使用者：做完幾個、停在哪、
  新的 commit 清單，以及它印出的合併或丟棄指令。**不要替使用者合併或刪分支。**
- 停在 `BLOCKED`／`NEEDS_HUMAN` 時，讀 WBS 的風險表和最後一份 log 的結尾，說明原因。
- 啟動前先確認工作區乾淨、已經 `/sync`。背景執行，定期回報進度。

