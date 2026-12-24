---
description: 重述需求、評估風險、建立逐步實作計畫。確認後存檔到 .claude/plans/，供 /tdd（strict 專案）與後續 session 接續。
model: opus
---
<!-- 模型路由：規劃用 opus。想更省改 model: sonnet。總表見 README「模型路由」。 -->

# 規劃指令

在撰寫任何程式碼之前建立實作計畫。**由目前的 session 自己規劃**，不再轉派給別的 agent：
規劃要跟使用者來回確認，而且本指令已經指定了模型，轉派只會多付一次讀背景的錢。

要先弄懂既有程式碼（功能在哪、誰會受影響）時，派 `code-finder` agent 去找，只收結論。
互不相干的問題可以同時派 2～3 個。專案沒裝這個 agent 就自己用搜尋找。

需要**選技術**（框架、資料庫、第三方服務）、**設計新子系統**或**改資料模型**，而且 `docs/decisions/`
還沒有答案 → 先問使用者要不要派 `architect` agent 比較方案。它會查當前資料並留下決策紀錄，計畫照它的
結論寫。只有一條路可走時不用問。

## 功能說明

1. **重述需求** - 釐清需要建構的內容
2. **識別風險** - 浮現潛在問題和阻礙
3. **建立步驟計畫** - 將實作拆解為階段
4. **等待確認** - 必須收到使用者批准才繼續

## 使用時機

- 開始新功能
- 進行重大架構變更
- 處理複雜重構
- 多個檔案/元件會受影響
- 需求不明確或模糊

## 運作方式

依序做：

1. **分析請求**並以清晰用語重述需求
2. **拆解為階段**，包含具體可執行的步驟
3. **識別依賴關係**
4. **評估風險**和潛在阻礙
5. **預估複雜度**（高/中/低）
6. **呈現計畫**並等待你的明確確認

## 計畫持久化

使用者**確認計畫後**，寫入 `.claude/plans/<YYYY-MM-DD>-<slug>.md`：

```yaml
---
status: active        # active → done（/verify 全過後更新）
current_phase: 1
files: [會動到的檔案清單]
updated: <日期>
wbs: 2.3              # 對應 WBS 任務編號；沒有 WBS 就省略
---
# <計畫標題>

## Phase 1: 介面/契約
- [ ] 步驟與驗收條件
## Phase 2: 核心邏輯
## Phase 3: 整合
## Phase 4: 收尾
```

- 會新增檔案、類別或對外函式時，計畫裡要有「## 命名表」（名稱、角色、中文說明，規則見全域
  `naming-style.md`），跟計畫一起給使用者確認。確認後才寫的程式照表命名，不臨時改
- 階段數依任務調整，小任務一兩個 phase 就好，不硬湊四個
- 已存在 `status: active` 的計畫時，先提示是否接續，不要疊新計畫
- 確認前**不寫任何檔案**（包含計畫檔本身）
- `.claude/plans/` 裡有 `*-requirements.md`（/grill 的產出）時先讀它，需求以它為準；
  文件裡有「交接指紋」節時，規劃完成後**回報命中幾項**（驗證交接沒漏）
- 有 `.claude/taskmaster-data/wbs.md` 時：計畫對應到哪一列就寫 `wbs:`，並照 `wbs` skill
  把那一列的連結欄補上計畫檔；對不到任何一列 → 問使用者要不要先 `/task-add`

## 並行任務匯出（供 blackcat-dispatch 使用）

計畫中**彼此獨立、檔案不重疊**的任務，經使用者確認後逐一匯出到
`.claude/tasks/<nn>-<slug>.md`，讓 dispatcher 用獨立 worktree 並行執行：

```yaml
---
branch: task/<nn>-<slug>
files: src/auth.py, tests/test_auth.py   # 這個任務允許動的全部檔案
model: opus                              # 可省略，用 dispatch 預設
status: pending
wbs: 2.3                                 # 對應 WBS 任務編號；沒有 WBS 就省略
---
# 任務：<一句話>
## 目標與驗收條件
## 實作提示（必要的背景，讓無上下文的 session 能獨立完成）
## 驗證指令（可執行，只列這個任務的相關測試，不要寫跑全部；Windows 注意事項見下）
## 完成程序（固定段落，逐字放進每個任務檔）
1. 跑上面的驗證指令，通過才繼續。
2. 把工作記錄寫到 `.claude/worklog.d/<slug>.md`（files / did / why / verify）。
3. 把本檔 `status: pending` 改為 `status: done`。
4. git add 動過的檔案並 commit（不 push、不 merge、不切分支）。
5. 最後在 worklog 加一行 `result: <代碼> -- <一句原因>`，代碼四選一：
   DONE（完成且驗證通過）、DONE_WITH_CONCERNS（完成但有地方要審查者注意）、
   NEEDS_CONTEXT（任務檔缺資訊做不下去）、BLOCKED（環境或權限問題）。
   沒能 commit 也要寫這行。
```

「完成程序」是任務**內容**的一部分——不依賴 worklog skill 的自覺觸發,
接力棒斷不得。

**驗證指令的 Windows 注意事項**（實測踩過,寫任務檔時要避開）:
- PowerShell 5.1 的 `Set-Content -Encoding utf8` **會寫 BOM**——建測試資料改用
  `[System.IO.File]::WriteAllText`,或讀檔端用 `utf-8-sig`。
- PowerShell 呼叫原生執行檔會**丟棄空字串參數**——不要用 `cmd ""` 測空輸入,
  改在程式層直接呼叫（如 `main(['add',''])`）。
- 主控台 cp950 顯示中文會亂碼——比對輸出前設 `$env:PYTHONUTF8=1` 或明確以
  UTF-8 讀檔再比。

匯出鐵則：

- **files 不重疊**：任兩個 pending 任務的 files 有交集就不能同時匯出——把有交集的合併成一個任務，或留在計畫裡走一般流程。
- 每個任務要**自足**：執行它的 session 沒有任何對話上下文，背景知識要寫進任務檔。
- 有依賴關係的不要匯出（dispatcher 不解依賴），照 phase 順序在主 session 做。
- 匯出後提示使用者：`blackcat-dispatch --dry-run` 預覽、`blackcat-dispatch` 執行。
  任務檔不用手動 commit：dispatcher 派工前會自動 commit 未提交的任務檔
  （worktree 只看得到已 commit 的檔案）。

## 重要提醒

**關鍵**：使用者明確確認計畫前**不撰寫**任何程式碼。

如需修改，請回覆：
- "修改: [你的變更]"
- "不同方法: [替代方案]"
- "跳過階段 2 先做階段 3"

## 與其他指令的搭配

規劃完成後：
- 有裝 `/tdd` 的專案（strict）用它實作，沒裝就直接做
- 用 `/review-code` 審查完成的實作
