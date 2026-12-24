---
description: 依 worklog 提交已通過審查的變更並歸檔 worklog。輕量收尾工作，用 sonnet 就夠。
model: sonnet
---
<!-- 模型路由：提交是機械收尾，用 sonnet。總表見 README「模型路由」。 -->

# 提交（worklog 收尾）

前提：`/review-code` 已留下 `verdict: pass`。這個指令做機械收尾——
staging、commit message、合併回主分支（並行路線）、歸檔——不做審查。

兩種情境，先判斷再走對應流程：

- **一般路線**：主 session 直接實作，變更還在 working tree 未提交
  → 走完整流程（步驟 1-5），若在分支上最後做步驟 6。
- **並行路線**（blackcat-dispatch）：工作**已經**在任務分支 commit 並
  合進整合分支（`integrate/*` 或 feature 分支）。若 working tree 乾淨
  → 跳過步驟 2-4，直接步驟 6 **合併回 main**。若有**審查修復**
  （worklog 有 `## Fix:` 條目、tree 不乾淨）→ 先做步驟 5.5 把修復
  commit 在整合分支上，再走步驟 6。

## 流程

1. **檢查前提**：讀 `.claude/worklog.md` 與 `.claude/worklog.d/*.md`，
   最新一條 `## Review` 必須是 `verdict: pass` 且在它之後沒有新的變更
   條目。不符合就停下，提示先跑 `/review-code`（needs-fix 未修完也算
   不符合）。
1.5 **文件對不對得上**：這次的變更有改到 API 路由、環境變數、安裝或啟動指令、設定檔名、目錄結構，
   而且 `README.md` 或 `docs/` 沒有一起改 → 派 `documentation-specialist` agent 同步（把改到的檔案
   清單給它），它改的檔案一起 stage。沒改到這些就跳過，不要每次都派。
2. **Staging**：只 stage worklog 各條目 `files:` 列出的檔案（用
   `git add <file>...`，不用 `git add -A`）。`git status` 若顯示範圍外
   的變更，列出來提醒但不動它們。
3. **Commit message**：依 worklog 條目彙整，遵循該專案既有的 commit
   風格（先看 `git log --oneline -5`）；預設 Conventional Commits
   （`feat:`/`fix:`/`refactor:`…），主旨一句話，body 列要點。
4. **提交並確認**：`git commit` 後用 `git log -1 --stat` 確認內容。
   推送留到步驟 7。
5. **歸檔 worklog**：把 `.claude/worklog.md` 與 `.claude/worklog.d/*.md`
   （並行任務的紀錄，如果有）合併移到
   `.claude/worklog-archive/<YYYY-MM-DD>-<短描述>.md`（目錄不存在就建），
   讓下一輪工作從乾淨的 worklog 開始。歸檔前在檔尾追加：

   ```markdown
   ## Commit
   - hash: <short hash>
   - message: <主旨>
   ```

   同時檢查 `.claude/plans/`：本次工作對應的計畫若所有階段已完成，把
   `status` 改為 `done` 並**整包**（計畫 + 同 slug 的 requirements/spec）
   移到 `.claude/plans/archive/`；本次已合併的並行任務檔移到
   `.claude/tasks/archive/`（strict 專案通常由 /verify 先做掉計畫部分，
   這裡是 lean 專案的補位）。

   **WBS 同步**（有 `.claude/taskmaster-data/wbs.md` 時）：本次歸檔的計畫與任務檔裡有
   `wbs:` 的，照 `wbs` skill 把那幾列改 `完成 MM-DD`、連結改指 archive 路徑，再跑
   `bash .claude/skills/wbs/scripts/wbs.sh --write`；
   `.current-task` 是其中一個編號或 `parallel` 且那批都完成了就清空它。計畫還沒全部完成的
   不改狀態。

5.5 **提交審查修復**（並行路線、有 `## Fix:` 條目時）：只 stage Fix
   條目 `files:` 列出的檔案，在整合分支上 commit（訊息如
   `fix: review round N fixes`）——修復歷史留在整合分支，main 拿到
   完整的一包。

6. **合併回主分支**（在整合分支或 feature 分支上時）：
   - 確認主分支名（`main` 或 `master`，看 `git branch`）。
   - **全部測試關卡**：主分支有這個分支沒有的提交，就先把它合進來。再照 `verify.md` 跑 `full`；
     `bash .claude/hooks/test-state.sh check full` 印 `fresh` 就不用跑。**紅的不合併**，照 `verify.md` 處理。
   - `git switch <主分支>` → `git merge --no-ff <整合分支>`
     （--no-ff 保留「這批工作是一個整體」的歷史）。
   - 合併訊息引用計畫標題。衝突理論上不會有（整合分支從主分支出發），
     真遇到就派 `conflict-resolver` agent，它解不了的才請使用者裁決。
   - 並行路線提醒跑 `/dispatch --clean` 收掉 worktree 與任務分支。

7. **同步與推送**（有遠端時）：照 `sync.md` 做。
   - 先 `git fetch`：遠端有新提交就照 `sync.md` 步驟 2 拉下來（本地提交還沒推過用
     rebase），衝突照 `sync.md`「衝突時」處理。
   - **要推之前**先過同一個全部測試關卡（`check full`，`stale` 才跑）。步驟 6 剛跑過而程式碼沒變的會直接是
     `fresh`。紅的不推。只改文件或樣式文案的提交不用跑。
   - 再看 `.claude/blackcat.conf` 的 `PUSH`：`ask`（預設）問一句「要推上遠端嗎？」；
     `auto` 直接推；`never` 只提醒有幾個提交還沒推。
   - 不用 `--force`。
   - 沒有遠端，或這次不推：不跑全部，把 `check full` 印的「幾個檔還沒跑過全部測試」告訴使用者一句。
