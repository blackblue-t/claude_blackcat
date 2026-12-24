# claude_blackcat

**版本：v26.12.3**（版號規則：`v年.月.當月第幾版`，年取西元後兩碼）

個人 Claude Code 設定同步 repo。全域偏好跟人走，工作流跟專案走。**第一次用、或忘記該打哪個指令，先看 [WORKFLOW.md](WORKFLOW.md)（一頁版使用指南）**；這份 README 是完整說明書。

最常用的三個入口：`/next`（不知道現在該做什麼）、`/go <需求>`（做一件事）、`/task-init` → `/task-next`（管一整個專案）。token 用很兇時跑 `blackcat --doctor`。

```
全域（~/.claude/）：settings + statusline + 註記寫法 + 命名規則 + UI 風格庫 + cat 指令 ← 偏好，跟人走
專案（.claude/）  ：1-4 個 skills + 3-5 個 commands         ← 工作流，跟專案走
產出（.claude/）  ：plans/ + sessions/                      ← 記憶，跟專案進 git
```

---

## 安裝

### 全域（每台機器一次）

**Windows**：clone 後直接雙擊 `install.bat`（或在 cmd 執行）。會自動裝 settings + statusline、建立 `cat` 指令並加入 PATH。需要先裝 [Git for Windows](https://git-scm.com/download/win)。

```bat
git clone https://github.com/blackblue-t/claude_blackcat.git
cd claude_blackcat
install.bat
```

**macOS / Linux**：

```bash
git clone https://github.com/blackblue-t/claude_blackcat.git
cd claude_blackcat
bash install.sh     # 建立 blackcat 指令；把 ~/.claude/bin 加進 PATH
```

安裝前會**先清後裝**：把舊版本 repo 裝進 `~/.claude` 的項目（agents、commands、output-styles、rules、hooks、repo 提供的 skills——不論 symlink 或複製的實體目錄）備份到 `~/.claude/backups/<時間戳>/` 後移除。**不會動到**：credentials、projects/、settings.local.json、`.mcp.json`、非本 repo 的 skills（如 ECC 裝的）。全域 CLAUDE.md 只會在尾端加一段帶標記的 import（載入註記寫法），原有內容不動，重跑不重複。安裝腳本輸出全為英文（cmd 對 UTF-8 中文的解析有已知 bug）。

安裝後手動設定：`settings.local.json`（API keys）、`.mcp.json`（每台機器不同）。**不需要安裝 ECC plugin**。

### 專案（在專案目錄一行搞定）

全域裝完後，`cd` 到任何專案目錄：

主指令是 **`blackcat`**，四個環境（cmd / PowerShell / macOS / Linux）打同一個字：

```bat
blackcat --lean       :: 快速迭代工作流
blackcat --strict     :: 正式產品工作流
blackcat --writing    :: 疊加寫作組合（可配任一 preset）
blackcat --rules python  :: 直接指定編碼規範（common 全部 + 指定語言，不經選單）
blackcat --no-rules   :: 跳過規範選單（CI / 腳本用；非互動環境本來就會自動跳過）
blackcat --ui         :: 加裝前端包（風格庫選風格、/ui-style /ui-site /ui-page、截圖驗收）
blackcat --pm         :: （已併入兩個 preset，不用另外裝）
blackcat --doctor     :: 體檢：每個 session 一開始載入多少東西、哪些檔案在變大、每個指令用哪個模型、git 狀態（只讀）
blackcat --models balanced :: 一鍵設定模型：save（最省）／balanced（預設）；不帶參數是逐項挑
blackcat --update     :: 純更新模式：blackcat repo 更新後，刷新專案裡已裝且有變動的項目
blackcat --usage      :: 用量統計：這個專案的 skills/commands/agents 各用過幾次、哪些裝了沒用過（別名 --skill-freq）
blackcat --graphify   :: 加裝 Graphify 知識圖譜（實驗性，實測沒幫助，見下方說明）
blackcat --graphify-remove :: 從專案拆掉 Graphify
bcd --loop            :: 照 WBS 一個任務一個全新 session 連續做（預設最多 5 個，--budget 設每個任務花費上限）
bcd                   :: 並行任務調度（blackcat-dispatch 的短別名；Claude Code 裡用 /dispatch）
blackcat --help       :: 每個選項的說明（英文，Windows 主控台顯示中文會亂碼）
blackcat --list       :: 列出所有可單獨挑選的項目名稱
blackcat --skills django-tdd --agents python-reviewer   :: 手動指定
```

`cat --lean` 是 **cmd 限定**的縮寫（PowerShell 的 `cat` 被內建 Get-Content 別名佔用、macOS/Linux 的 `cat` 是系統指令，都搶不過——`blackcat` 和 `claude` 一樣是沒人佔用的名字，所以到處都通）。

（都是 `install-project.sh` 的捷徑，把當前目錄當目標專案；直接跑 `bash install-project.sh <專案路徑> ...` 效果相同）

| Preset | 適用 | Skills | Commands |
|:--|:--|:--|:--|
| `--lean`（預設） | side project、原型、快速迭代 | ponytail、ponytail-review、worklog、session-etiquette、wbs、package-manager、doc-writing | 入口 /next /go；需求與文件 /grill /grill-ui /grill-doc /spec /doc；計畫 /plan /clean-plan；WBS /task-init /task-add /task-next /task-status /time-log /task-auto；檢查 /verify /review-code /review-deep /lint-rule；收尾 /commit /sync /learn /save-session；其他 /dispatch /session /pm-choose |
| `--strict` | 正式產品、多人協作 | tdd-workflow、verification-loop、worklog、session-etiquette、wbs、package-manager、doc-writing | lean 全部 + /tdd |
| `--writing`（疊加） | 會產出對外文字的專案 | speak-human-tw、humanizer | — |

> lean 和 strict **刻意互斥**：ponytail 的「測試留最小 check」和 tdd-workflow 的「先寫測試、每個分支都要測」觸發條件相同、指令互相矛盾，同裝會讓行為不可預測。要混用請自行 `--skills` 指定。`--writing` 則跟兩者都不衝突（不同場域）。
>
> **切換 preset**：直接在專案裡跑另一個 preset 即可——安裝器會偵測衝突並詢問「Switch to strict? [y/N]」，`y` 就把舊 preset 的 skills 移到 `.claude/backups/preset-switch-<時間戳>/` 再裝新的（留下的舊指令檔如 /tdd 無害，只有被呼叫才作用）。非互動環境只警告不動手。

兩個 preset 都會裝**坑閘門**（`.claude/hooks/pitfall-gate.sh`，PreToolUse hook）：`/learn` 把跟特定檔案有關的教訓寫成 `.claude/learned/*.md`（frontmatter `files:` 填檔案樣式），之後 Claude 要改到那些檔案時，hook 擋下一次並把教訓貼給它看，重試就放行。沒有教訓檔時 hook 讀都不讀 stdin 就結束（約 2ms）。要暫停：環境變數 `PITFALL_GATE=off`。

裝完把專案的 `.claude/` 提交進該專案的 git。

### 模型路由

分工原則：**要動腦的用 Opus，照步驟做的用 Sonnet**。不使用 Fable。

| 路線 | 指令 | `balanced`（預設） | `save`（最省） |
|:--|:--|:--|:--|
| 思考與寫文件 | /grill /grill-doc /spec /doc /task-init /plan | opus | opus |
| 每個任務的審查 | /review-code | opus | sonnet |
| 關鍵任務的審查 | /review-deep | opus | opus |
| 主迴圈（執行） | /go /task-next 等沒寫 model 的 | 不動（全域預設 opus） | sonnet |
| 收尾與查狀態 | /commit /sync /next /verify 等 | sonnet | sonnet |

`blackcat --models save|balanced` 一次設定整個專案。每百萬 token 的價格（輸入／輸出）：opus 4／20、sonnet 2／10 美元。舊專案裡設成 fable 的，任何一次 `blackcat`（含 `--update`）都會自動改成 opus。

`/go` 開頭會判任務等級：**快車道**（小改，不開審查）、**一般**（`/review-code`）、**關鍵**（登入權限、金流、資料遷移、刪資料、對外介面、並行 → `/review-deep`），並用一句話告訴你，你可以改。模型一律寫別名（`opus`、`sonnet`），會自動跟著最新版。

**換模型有隱藏成本**：指令的 `model:` 跟當下 session 的模型不同時，那一輪整段對話要重讀、沒有快取折扣（官方文件的說法）。所以 `/grill`、`/plan`、`/task-init` 這類指令在新 session 或 `/clear` 後跑最省；`/go` 內部的計畫與提交都用主迴圈模型、審查開在獨立 session，不會踩到這個問題。

**初始化精靈**：專案**第一次**安裝時（模型路由指令剛被複製進去），安裝器會自動跑模型設定精靈，逐階段詢問 plan / review / commit / 主迴圈各用哪個模型（Enter 保留預設、可輸入 1-4 或完整模型 ID）。選擇寫進**該專案的**指令副本與 `.claude/settings.json`，所以每個專案可以路由不同。重跑不會再問；想改用 `blackcat --models` 重開精靈。專案自選的模型受更新機制保護：比對時忽略 model 行、更新時保留專案的選擇。

**什麼可以指定模型**（常見誤會：skill 不行）：

| 對象 | 能不能指定 | 怎麼設 |
|:--|:--|:--|
| **Commands**（/plan、/review-code…） | ✅ | 檔案 frontmatter 的 `model:` |
| **Agents**（ui-builder、code-finder…） | ✅ | 同上 |
| **Skills**（tdd-workflow、worklog…） | ❌ **沒有這個欄位** | 跟著當下執行的模型跑 |
| 主迴圈 | ✅ | 專案 `.claude/settings.json` → 沒有就用全域 |

**改單一專案**（最常用）：`blackcat --models` 會列出這個專案所有帶模型的指令與現值，輸入編號挑要改的，其餘 Enter 不動：

```
  Current routing:
    1) /commit       sonnet
    2) /plan         opus
    3) /review-code  opus
    4) main loop     (inherits global setting)
  Change which? (numbers separated by spaces, Enter = keep all): 3
```

也可以直接編輯專案裡的 `.claude/commands/<指令>.md`，改第一行 `model:` 即可——**專案自選的模型受更新機制保護**，`blackcat --update` 會保留不覆蓋。

**改所有未來專案**：改 repo 端的預設值再 `blackcat --update` 同步——`global/settings.json` 的 `"model"`（主迴圈，現為 `opus`）、各 `commands/*.md` 的 frontmatter、各 `agents/*.md` 的 frontmatter。

**臨時換**：session 裡打 `/model` 換整個 session 的主迴圈模型（不影響指令自己的路由）。

執行 → 審查 → 提交靠 **worklog 接力**：執行時 worklog skill 把每個變更（動了哪些檔、做了什麼、驗證結果）追加到專案的 `.claude/worklog.md`；`/review-code` **只讀 worklog + 列出檔案的 git diff**（不掃全專案，省 token），結論寫回 worklog；`verdict: pass` 後 `/commit` 用 Sonnet 只 stage 紀錄過的檔案、寫 commit message、提交並歸檔 worklog。worklog skill 與 `/commit` 已加入 lean/strict 兩個 preset。

> **驗證路由是否生效**：別問模型「你是誰」——session 系統提示詞不隨斜線指令的 `model:` 更新，自報不可靠（實測結論）。要驗就用外部觀測：`/status`、API 用量紀錄，或 dispatcher stdout 的模型回顯（任務層 `model:` 已實測確證生效）。

### 一條龍：`/go`（日常建議入口）

平常只要記 `/go`：不加字就接著做或從 WBS 拿下一個任務；加上需求，它自己判斷是修 bug、小改、一個功能、一批功能，還是只要記進 WBS（`/go 加到 WBS：匯出 PDF`），判斷完先講一句再動手。各種打法見 [WORKFLOW.md](WORKFLOW.md) 第 1 節。單一入口的作法參考 pstack，後面的 WBS 與 agent 分工參考 GUNDAM。

一個功能會走完整條流程，**唯一必停的人工關卡是計畫確認**（業界共識的關卡位置：計畫錯全錯，其他站都可自動）：

```
/go 幫我加上匯出 CSV 功能
  → （需求模糊才問 2-3 題關鍵問題）
  → 計畫呈現 ⏸ 你確認 ← 唯一必停
  → 自動執行（有並行任務走 dispatcher，一般任務直接做，strict 走 TDD）
  → 自動開 headless session 跨 session 審查（不用你開視窗）
  → needs-fix 自動修 + 限縮重審（上限 2 輪）；escalate 停下找你
  → 提交準備完成 → 你看 git log、決定 push
```

`/grill`、`/plan`、`/review-code` 等單站指令保留——要精細控制或補跑某站時用。

**心智模型：「站」和「紀律」是兩種東西。** 站 = 流程走到哪（grill → plan → 執行 → review → commit）；紀律 = 做的時候怎麼做（tdd-workflow、worklog、ponytail、rules），跟著執行走、不是獨立的站。`/tdd` 屬於紀律——不是「拿去 dispatch」，而是 worktree 是專案完整副本、`.claude/` 的 skills 跟著 checkout 過去，**每個並行 session 自己帶著 TDD 紀律做事**（dispatcher 提示詞明確要求遵守專案 skills/rules）。用 /go 之後紀律自動套用，單站指令只在想插手時存在。

### 完整開發流程（v26.7.22 定版）

```
user 提需求（日常直接 /go，以下是它串起來的全圖）
  │
  ▼
/grill（Opus）第一題永遠是範疇分級 scope: demo / mvp / full
  │   拷問深度隨 scope 縮放 → requirements 文件（含交接指紋 3-5 條）
  ▼
/spec（Opus，依 scope）demo 跳過｜mvp 可選 PRD-lite｜full 建議 PRD+BDD
  │   規格先於任務拆解，防範疇蔓延
  ▼
/plan（Opus）架構 + 拆階段；回報指紋命中數
  │   獨立且檔案不重疊的任務 → 匯出 .claude/tasks/（含「完成程序」固定段落）
  │   ⏸ 計畫確認 = /go 全程唯一必停的人工關卡
  ▼
執行（Opus）──兩種形態，/go 自動選：
  │   序列：主 session 直接做（strict 走 TDD 紀律；worklog 記錄每步）
  │   並行：/dispatch 每任務一個 worktree + 分支 + 獨立 session
  │         從 main 出發自動開 integrate/* 整合分支（main 審查前不動）
  │         --windows 開實體終端視窗（標題 bc-<任務>，不搞混、可即時盯）
  │         → /dispatch --merge 合進整合分支（衝突停下協助解）
  ▼
/review-code（Opus，獨立 session——/go 用 headless 自動開）
  │   只讀 worklog(.d) + 列出檔案的 diff，不掃全庫
  │   finding 分級：[fix] 主 session 修（修/審分離）→ 限縮重審，上限 2 輪
  │              [design] 回 /plan｜[requirement] 回 /grill（escalate 必停）
  ▼
/commit（Sonnet）驗 pass 才動：審查修復先在整合分支 commit
  │   → merge --no-ff 回 main → 歸檔 worklog 與完成的計畫/spec（strict 由 /verify 做）
  ▼
user check：git log 確認、push 由你決定 → /dispatch --clean 收 worktree
  └─ 收尾可跑 /learn：把本次教訓蒸餾進 CLAUDE.md（下個 session 不再踩）
     `.claude/` 堆亂了跑 /clean-plan：完成的計畫/任務整包歸檔、爛尾的問你續作或棄置
```

**前端專案**另有三部曲（初始化時選裝或 `blackcat --ui` 隨時加）：

- `/ui-style`：從 **104 種風格庫**（`~/.claude/ui-library/`，全域裝一次）挑風格——看三個方向的配色與版面預覽挑一個、自己挑單一品牌、混搭（配色/字體/元件/版面各取一家）、**貼網址抽風格**（firecrawl 或 Playwright 讀色票字型，不搬 logo 與文案）、或照專案現有樣式反推。再問品牌色（給 hex 生成色階、深色版、WCAG 對比檢查）、icon 集、元件策略、網站類型與動畫等級（L1 安靜／L2 有節奏／L3 沉浸）。產出 `.claude/ui/DESIGN.md`（唯一風格契約）與 `.claude/ui/style.json`。寫完會產一頁**風格樣張** `.claude/ui/preview.html`（色票與對比值、字級、按鈕輸入框卡片徽章、icon、一小段組合示意）並用瀏覽器打開，你看過確認才定案；選方向時也可以先看三個方向的實際畫面。之後改了 DESIGN.md，用 `/ui-style --preview` 重看。
- `/ui-add <網址>`：把喜歡的網站收進自己的風格庫。用 Playwright 開網站，抓配色、字型、字級、按鈕輸入框樣式、圓角、間距、版寬、斷點（抽取腳本在 `ui-library/_tools/extract-style.js`），截 1440 與 390 兩張圖給你確認，再寫成跟庫裡其他風格同格式的 DESIGN.md，存成 `ui-library/my-<代號>/` 並登記到 CATALOG 的「我的收藏」。存在 blackcat repo 裡，commit 並 push 後其他電腦也有。不收 logo、圖片、文案。
- `/ui-site`：IA 契約＋路由 stubs，可選灰框可點原型。
- `/ui-page <路徑>`：單頁深化，委派 ui-builder agent。ui-builder 產出後**截圖驗收**：Playwright MCP 截 390 與 1440 兩個寬度並自己看圖、768/1024 查水平捲軸、讀 console 錯誤；沒有 MCP 就用 Playwright CLI 退路；截不到圖一律回 `DONE_WITH_CONCERNS`，不准當作通過。
- 規範集中在 `ui-style-compliance` skill（寫碼前載入確認、色彩/字體/間距禁令、產出後自檢清單的唯一來源），附三份按需讀的檔：`anti-ai.md`（反 AI 感清單、不准編造價格評論等事實）、`motion.md`（動畫分級、降級與瀏覽器支援度）、`fonts-cjk.md`（繁中字型堆疊、日系風格換繁中字型對照）。

風格庫與 ui-style-compliance 移植自同事的 [claude-GUNDAM-zh-tw](https://github.com/bheadwei/claude-GUNDAM-zh-tw)（MIT），風格檔上游見「參考來源」。風格庫是**參考風格，不是品牌授權**：產出的介面不放對方 logo、品牌名與招牌文案。裝 UI 包時另外抓 [ui-ux-pro-max](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill)（MIT），**只用來查使用體驗**（無障礙、觸控、表單、導覽、圖表），安裝時會在它的說明開頭加一行註記，不讓它拿自己的風格與色盤建議蓋過 DESIGN.md；它不受 `--update` 管，追新版跑 `blackcat --ui-refresh`。舊版會一起抓的 Hallmark 已停用：它的規則會跟選定的品牌風格衝突（例如禁止大寫小標、純白底），檢查腳本對每個非 Hallmark 產出的頁面都報錯，還看不懂中文的假數據；任何一次 `blackcat`（含 `--update`）都會把專案裡的舊副本移到 `.claude/backups/`。

**`/verify` vs `/review-code`**（最容易搞混的一對）：verify 問「**跑得起來嗎**」——跑 build/type/lint/test 看紅綠，機械活、用 sonnet、隨時可跑；review-code 問「**寫得對嗎**」——讀 diff 找工具報不出的錯（邏輯漏洞、安全、爛測試），用 opus、一段工作完成才跑。兩者是**門檻與判斷**的關係：`/review-code` 第 0 步會自己先跑機器檢查，**紅的就停下不審**（建置壞掉的程式碼不值得花貴模型逐行看）。所以你平常不必特地跑 `/verify`，它是給「我只想知道現在有沒有壞」的時刻用的。

**測試跑多少**（規則的唯一來源是 `commands/verify.md`）：

| 時機 | 跑什麼 |
|:--|:--|
| 寫的時候 | 正在改的那一兩個測試檔 |
| 審查前、審查後修正 | 相關測試（含碰到的整合測試） |
| 關鍵任務審查前、合併回 main 前、在 main 上推送前 | 全部 |

- 改到套件、設定、資料庫結構、共用假資料，或找不到相關測試時，直接跑全部；全部一分鐘內跑得完的專案也是。
- **同一份程式碼不會測兩次**：`.claude/hooks/test-state.sh` 記住哪一份程式碼測過是綠的，換 session、提交、合併後只要內容沒變就沿用。紀錄存在本機的 git ref，不會多出檔案，也不會推上去。
- 不設整個專案的覆蓋率門檻，只要求會算錯、會判斷錯的地方有測試。專案自己的 CI 有門檻就照專案的。

### 多 session 分工：`/session`

同一個專案開多個 Claude session 時，用 `.claude/session-board.md` 這份**檔案看板**協調誰負責什麼：

```
/session own 我負責主線開發   :: 宣告主責——其他 session 要動這專案先問過它
/session review               :: 宣告審查站（只審不改，維持修/審分離）
/session who                  :: 看目前誰在做什麼（過期登記會標示）
/session ask-review           :: 叫審查：有訊息工具就指名 reviewer session 跑 /review-code，沒有就 headless 開一次性審查
/session free                 :: 做完了，把自己的登記清掉
```

有 `ListAgents` 的環境（macOS/Linux/WSL2），看板 `who:` 記**真實 session 名稱**（如 `cathay-etl-java-22`），別的 session 才能指名發訊息；原生 Windows 記人取的 label。**「審完要 clear」的真相**：`/clear` 是客戶端指令，模型不能自己按也不能遠端按——headless 一次性審查天然免 clear（每次全新 context、跑完即丟），這也是預設建議；持久 reviewer session 要清得你自己按，按完 hook 會把看板灌回去、不會失憶。

**`/clear` 不會忘**：第一次登記角色時會接一個 SessionStart hook（`/clear` 後也觸發、每 session 只跑一次，不違反零常駐原則）——自動把看板灌回 context，session 記得誰是 owner、誰是 reviewer。身分認領靠 branch 比對或看板上的 `label:` 短代號，判不出來就問你一次；也可手動 `/session`（不帶參數）找回身分。

搭配 `session-etiquette` skill：其他 session 動手改檔案前會先看看板——落在別人 `files:` 範圍內的**先協調才動**（有訊息工具就直接發，沒有就停下來問你），範圍外照做但登記一行，只讀不寫永遠不用問。`/session own` 還會問要不要在 CLAUDE.md 加一行硬接線（skill 觸發是機率性的，CLAUDE.md 每個 session 必載入才擋得住）。

> **平台限制**：Claude Code 的跨 session 訊息（`ListAgents` / `SendMessage`，2.1.224 起）**不支援原生 Windows**，只有 macOS / Linux / WSL2 能用。所以這套以檔案看板為主、訊息為輔——Windows 上照樣運作，只是協調時會停下來問你而不是自動發訊息。
>
> 看板是**告示牌不是鎖**：它讓大家知道現況、避免撞車，但擋不住任何人。要真正的隔離用 `/dispatch`（每個任務獨立 worktree + 分支）。建議把 `session-board.md` 加進 `.gitignore`。

**拷問三兄弟**：`/grill`（從零問出需求）、**`/grill-doc <檔案>`**（拿你現成的需求書/規格來拷問——逐條追問模糊、矛盾、缺口，**每談定一題就直接改進文件裡**，不是最後才生一份新的；能自己查證的先查不問你，未決的進文件末尾的清單）、`/grill-ui`（前端小改的八項檢查卡）。三者同一套訪談機制：一次一題、附建議答案、能自答的不打擾你。

**小改動不裸奔**：/go 快車道遇到前端改動會自動過 `/grill-ui` 檢查卡——共用元件波及、元件狀態（hover/empty/loading…）、RWD 爆版、深色對應、tokens 合規、文案與測試、a11y 八項。機制與 /grill 同源：能從 codebase/DESIGN.md 自答的自己查證，真正的決策才問你（一次一題附建議答案，通常 ≤3 題）。也可手動單跑：`/grill-ui 把價格卡改三欄`。**Pencil** 兩種裝法：桌面 app（[pencil.dev](https://pencil.dev)，開 `.pen` 檔自動接上 Claude Code，畫布上直接拖拉調整）或 **pen CLI**（`npm install -g @pencil.dev/cli`，Node 18+，`pen login` 認證）——CLI 是 headless 的同款引擎，能跑 agent、呼叫 MCP 工具、**匯出 PNG/JPEG/WEBP/PDF**，沒有 GUI 也能走「AI 畫 → 出圖給你看 → 文字回饋修改 → 迭代到確認」的畫布先行流程；`blackcat --ui` 會偵測 pen CLI 並給安裝指引。MCP 接線細節見 [pen CLI 文件](https://docs.pencil.dev/for-developers/pen-cli)。**動線驗證**（Figma prototype 的替代）：/ui-site 可產出灰框 HTML 原型——頁面連結真的可點、彈窗真的會開，瀏覽器直接走完整個流程。

**MCP 快速設定**：`templates/mcp.json.windows.example` / `mcp.json.linux-macos.example` 複製到專案根改名 `.mcp.json`、刪掉不用的、填 key 即可（機器特定，勿 commit；dispatcher 會照 `.worktreeinclude` 把它複製進 worktree）。範本內每個 server 都附一行用途說明：

| Server | 用途 | 需要 key |
|:--|:--|:--|
| github | PR、issue、程式碼搜尋 | 是 |
| playwright | 真瀏覽器：UI 截圖驗收、貼網址抽風格、e2e | 否 |
| context7 | 查函式庫當前版本文件，避免用到舊 API | 選用 |
| brave-search | 網頁搜尋（Brave 官方套件，Node 22+） | 是（有免費額度） |
| firecrawl | 網頁轉乾淨 markdown、抽品牌色票字型 | 是 |
| pencil | `.pen` 畫布設計稿；桌面 app 會自動接，沒出現才手動加，路徑要對照自己電腦 | 否 |
| sequential-thinking | 給模型一個「逐步寫下思考、可回頭修正」的工具。現在的模型有內建延伸思考，效益小 | 否 |
| memory | 本機知識圖譜（實體＋關係存在 JSON 檔），跨 session 記事。跟 CLAUDE.md、/learn、learned/ 重疊 | 否 |

**為什麼是 worktree + headless session 而不是 sub-agent**：sub-agent 的結果回到主 session 的 context，任務一多就塞滿；Claude Code 原生的 worktree sub-agent 雖然檔案也隔離，但生命週期綁在主 session 上，主 session 中斷或 compact 就跟著受影響。headless session 是**完全獨立的行程**——各自的 context、各自的分支，主 session 關掉也照跑，最後才合併。

**派工前自動處理兩件事**：未 commit 的任務檔先在整合分支上 commit（worktree 只看得到已 commit 的檔案）；`.gitignore` 掉的必要檔（預設 `.env .env.local .mcp.json .claude/settings.local.json`）照專案根的 `.worktreeinclude` 複製進每個 worktree，`--clean` 時一起刪。**任務回報碼**：每個任務收尾寫 `result: DONE | DONE_WITH_CONCERNS | NEEDS_CONTEXT | BLOCKED`，`--status` 照碼顯示，`--merge` 跳過 NEEDS_CONTEXT 與 BLOCKED。

**dispatcher 用法**——兩個入口，同一個引擎（`dispatch.sh`）：

- **Claude Code 裡**（推薦）：`/dispatch`。無參數會先 dry-run 給你確認才執行，執行中背景跑並定期回報進度、失敗任務自動摘 log 重點、合併衝突幫你解。參數直通：`/dispatch --max 3`、`/dispatch --merge`。
- **終端機**：短別名 `bcd`（`blackcat-dispatch` 的縮寫，全平台同名）。

```bash
bcd --dry-run       # 預覽會跑哪些任務
bcd                 # 執行全部 pending 任務
bcd --max 3 --save  # 最大同時 session 數，--save 存進 .claude/dispatch.conf
bcd --status        # 看任務/分支狀態
bcd --merge         # 合併完成的任務分支（衝突會停下指路）
bcd --clean         # 移除 worktree、刪已合併分支
```

**併發上限**三個層級：`--max N` 單次生效 → 加 `--save` 寫入專案 `.claude/dispatch.conf`（`MAX_PARALLEL=N`，之後預設沿用）→ 都沒設預設 2。實際執行參數記錄在 `--status` 的 `last run actual values`（設定值與執行值分開顯示）。conf 還可設 `DISPATCH_MODEL`（任務預設模型，個別任務檔 `model:` 可覆蓋）與 `DISPATCH_PERMISSIONS`：

- **`skip`（預設）**= `--dangerously-skip-permissions`，worktree 內全自動。端到端實測的結論：`acceptEdits` 會擋掉驗證指令、`git commit` 和 `.claude/` 寫入，誠實的 agent 全數卡死在 pending、dispatcher 永不返回。真正的安全閘門在流程裡——任務檔案範圍鐵則、review gate、永不 push——不在權限模式。
- `acceptEdits`：只給不信任的場景,並預期任務會卡住,除非專案 permissions 放行驗證指令。

**審查核心改用 Claude Code 內建 `/code-review`**：`/review-code` 只當外殼——先跑機器檢查、從 worklog 決定範圍、呼叫內建審查（第一輪 high、重審 medium），再自己補四項內建不查的：驗證缺口、測試品質、**規格收斂**（對照需求文件找漏做、範圍蔓延、描述失真）、**文件債**（改了介面卻沒更新文件，列為 `[fix]`）。內建審查不存在時退回自審。

**審查修復迴圈**（needs-fix 之後）：審查者給每個 finding 標級——`fix`（不動介面/資料格式/依賴/需求 → **主 session 修**,修的人與審的人分離）、`design`（回 /plan）、`requirement`（回 /grill）；有高層級 finding 整輪不修小的。修完做**限縮重審**（只看 finding + Fix 條目 + 修復 diff）,上限 2 輪,過不了就升級給使用者裁決。修復由 `/commit` 在整合分支上先行提交再合併回 main。

**安全設計**：任務由 /plan 匯出時強制檔案不重疊、內容自足（headless session 沒有對話上下文）；每個 session 只寫自己的 `.claude/worklog.d/<slug>.md`（合併不衝突）；只 commit 不 push 不 merge；失敗的任務留 log 在 `.claude/dispatch-logs/`。

### Graphify（實驗性，預設不建議）

[Graphify](https://github.com/Graphify-Labs/graphify) 把程式碼解析成知識圖譜，再用 hook 提醒 Claude「先查圖、別翻檔案」。理論上能省 token，**實測在一個 Java＋Vue 的專案上沒有幫助**：

| 項目 | 結果 |
|:--|:--|
| hook 提醒「改用圖查詢」 | 583 次，換來 0 次查詢（提醒不擋，Claude 一律照用 grep） |
| 7 題「誰呼叫誰、哪裡寫入」的實際問題 | grep 6 題比較準；graphify 只有 1 題表現較好，那題還列出一條錯的呼叫關係 |
| 速度 | grep 0.2～0.6 秒，graphify 0.8～1 秒 |
| 抓不到的關係 | 前端 → BFF → 後端靠 HTTP 路徑字串串接，圖上斷掉；`.xml`（MyBatis）、`.sql`、`.ftl` 沒有節點 |
| 雜訊 | 10,186 個節點有 30% 來自 `.claude/` 的舊計畫與文件 |
| 成本 | 每次 commit 都重建圖，`graphify-out/` 累積到 411 MB |

所以 blackcat 不再在首次安裝時詢問，只保留明確指定：

- `blackcat --graphify`：裝上（需先 `uv tool install graphifyy`）。只建議用在**超大、單一語言、靠 import 串起來**的程式庫，裝完過一兩週用 `blackcat --usage` 看實際有沒有被查詢。
- `blackcat --graphify-remove`：拆掉。呼叫 graphify 自己的移除指令（只限這個專案，不動全域），移掉 skill、CLAUDE.md 的 graphify 段落、settings.json 的 hook、git 的 post-commit／post-checkout 區段；`graphify-out/` 會先告訴你大小，問過才刪。

### 專案文件：`/doc`

```
/doc 會議 逐字稿.txt 筆記.md     整理成會議紀錄，每條決議標出處
/doc 需求 <子系統>              從會議紀錄寫需求確認書；再跑一次就更新成下一版
/doc 規格 <子系統>              從需求確認書寫規格書，附需求追溯表
/doc 設計 <子系統>              寫系統設計書
/doc word <檔案.md>            只產 Word
```

- 內容寫在 `docs/` 的 md（進 git、看得到差異），Word 由腳本產生：封面、目錄、簽核頁、修訂記錄、頁首文字與 logo、頁碼。全文微軟正黑體，同一層標題字級一致，產完自動檢查。
- 甲乙方、專案名、logo、頁首寫在 `docs/doc-config.json`，換客戶只改這份；單一文件要不同就寫在該檔開頭。
- 找不到來源的內容標【待確認】，不編造。逐字稿原檔放 `docs/meetings/raw/`，不進 git。
- 需要 Python 與 `pip install python-docx`。
- 小專案不用這套：`/grill` → `/spec` 一份就夠，要給客戶看再 `/doc word`。
- 作法參考同事的 project-docs：一份文件只回答一個問題、範本集中一處、需求與情境有編號。他那套只管內部文件，會議紀錄、客戶簽核與 Word 是這裡加的。

### 專案自己的 lint：`/lint-rule`

用來擋「這個專案不准這樣寫」：禁用某個函式、Controller 不准直接 import mapper、同一個狀態常數不准定義兩份。跟語言無關，不用裝任何工具。

```
/lint-rule 正式程式不准用 System.out.println，改用 log
/lint-rule            不帶參數：從過去的 fix 與審查紀錄找出重複犯的錯，列給你挑
/lint-rule list       看有哪些規則、各有幾處違規
```

- **基本組**：新裝的專案內建五條（擋 `.only`、中斷點、不寫規則名就關檢查、空的 catch、金鑰）。舊專案打 `/lint-rule setup` 補上，它也會依語言建議現成 linter：JS／TS 用 ESLint 加 typescript-eslint 推薦組、Python 用 Ruff、Java 用 Error Prone、Go 用 golangci-lint、Rust 用 Clippy、C# 用內建分析器。你同意才裝。
- 規則寫在 `.claude/lint/rules.conf`（進 git），每條寫 `ban:`（不准出現）或 `once:`（全專案只准定義一次）、適用檔案、為什麼、該改用什麼。
- **什麼時候檢查**：Claude 每次改完檔案立刻檢查剛改的那幾行，違規就要它改掉；`/verify`、`/review-code` 再檢查整次變更。只看新寫的行，舊程式不會卡住工作；要看全部跑 `bash .claude/hooks/project-lint.sh --all`。
- 每條規則建立時都要先證明它真的抓得到。單行例外寫 `lint-ok: 規則代號 原因`，要你同意；`/review-code` 會檢查有沒有人偷改規則或加例外。
- **先用更強的擋法**：能改結構或用型別擋的，優先於 lint；專案已有 ESLint、Ruff、Checkstyle 就用現成規則。
- **規則放哪裡**：專案自己的規則放專案裡，跟程式碼一起進 git，不需要另外開 repo。每個新專案都想要的，加到 blackcat 的 `templates/lint/rules.conf`，之後安裝的專案就會帶到（已裝的專案不會被改）。等到好幾個人、好幾個專案共用同一套，而且要用 ESLint 或 ArchUnit 這類需要發佈套件的規則，才值得獨立一個 repo。
- **擋不住的**：兩段商業規則互相矛盾（一邊滿千免運、一邊滿八百），文字比對看不懂意思，要靠測試。

### 同步與連續開發

**同步（`/sync`）**：v26.11.3 以前整套流程沒有任何一步跟遠端同步，多台電腦或多人時必然分岔。現在 `/go` 開工前先 `git fetch`，落後就拉、分岔就把還沒推過的本地提交 rebase 上去，衝突停下來協助解；`/commit` 收尾再同步一次並依 `.claude/blackcat.conf` 的 `PUSH` 處理推送（`ask` 預設問一句、`auto` 直接推、`never` 只提醒）。不用 `--force`，不替你 stash。

**連續開發（`bcd --loop`）**：照 WBS 一次做一個任務，每個任務開一個全新的 headless session 跑 `/task-auto`（選任務 → 計畫 → 實作 → 驗證 → 審查 → 提交 → 更新 WBS），做完寫一行狀態，迴圈再開下一個。context 不累積，所以不會越做越貴。

- 在 `main`／`master` 上執行會自動開 `auto/<時間>` 分支，主分支不動；做完印出合併與丟棄的指令。上次的 `auto/*` 還沒合併時會拒絕再開新的，避免重做。
- 停止條件：`COMPLETE`（做完了）、`BLOCKED`（需求不明、同一個錯修三次還紅、審查沒過；沒做完的變更收進 `git stash`，WBS 標阻塞）、`NEEDS_HUMAN`（關鍵等級的任務要你確認計畫）、到達上限（預設 5，`bcd --loop 10`）、任務說完成卻留下未提交檔案。
- `--budget 3`（或 conf 的 `LOOP_BUDGET_USD`）用 Claude Code 的 `--max-budget-usd` 限制每個任務的花費；`--dry-run` 只預覽。
- 要先有 WBS（`/task-init`）。不 push。工作區不乾淨時拒絕啟動。

### 專案管理（WBS）

```
/task-init   收斂需求（不做什麼、最大風險、回述確認）→ 拆 WBS（里程碑、任務、依賴、預估）
/task-next   選下一個依賴都完成、優先最高的任務 → 標進行中、開始計時 → 交給 /go 或 /plan
             --parallel 找一批互相獨立的任務 → 匯出任務檔 → /dispatch
/task-add    中途冒出的需求加進 WBS（會先比對重複、檢查是否在「不做」清單）
/task-status 進度、預估對實際、照目前速度會不會趕不上目標日；里程碑完成時提議歸檔
/time-log    按日、按任務的實際時間與費用
/pm-choose   選套件管理器（Node：pnpm/bun/npm；Python：uv/poetry/pip）
```

- WBS 存在 `.claude/taskmaster-data/wbs.md`（進 git），格式與更新規則集中在 `wbs` skill。
- **數字由腳本算**：`bash .claude/skills/wbs/scripts/wbs.sh` 印進度、可以開始的任務、可能可並行的任務，並找出編號重複、依賴不存在或互相等待、連結失效、格子太長、整排錯位。加 `--write` 寫回現況區。各指令會自己跑，你也可以手動跑，不花 token。
- **模組欄**：填會動到的資料夾，`/task-next --parallel` 靠它挑出可以同時做的任務。舊的 WBS 沒有這欄也能用。
- **跟現有流程接起來**：`/plan` 的計畫檔與任務檔帶 `wbs: <編號>`；`/commit` 提交後自動把那一列改「完成」；`/go` 有 WBS 時會先對應到某一列，對不到就把要新增的那一列跟計畫一起給你確認。
- **時間紀錄不用打卡**：全域狀態列在專案有 `.claude/taskmaster-data/` 時，每次更新寫一份 `sessions/<session>-<段>.json`；同一個 session 中途換任務會開新的一段，時間不會算錯任務。記的是牆上時間（含你在看的時間）。這個資料夾預設不進 git。
- **套件管理器**：選定後寫 `.claude/package-manager.json`，`package-manager` skill 規定之後所有安裝、執行、測試都照它；多個 lock 檔並存、設定與 lock 檔不符時停下來問，不自己刪。UI 包也會裝這兩樣（截圖驗收要啟動 dev server）。

### 更新機制

裝進專案的檔案**永遠不會被靜默覆蓋**（重跑會顯示 `[keep]`）。當你更新了 blackcat repo（`git pull` 或自己改），已裝的專案這樣同步：

- **每次跑 `blackcat`**（任何 preset）結尾都會做更新檢查：比對專案已裝項目與 repo 版本，列出有差異的（skills / rules / commands / agents / output-styles），互動模式下**詢問要更新哪些**（`a` 全更、Enter 跳過、輸入編號挑選）。
- **`blackcat --update`**：純更新模式——不裝任何新東西，直接刷新所有有差異的項目、不逐項詢問。這是「更新 blackcat repo → 到各專案跑一次」的標準流程。
- 更新會**覆蓋該項目的本地修改**（提示訊息會先警告），所以專案的 `.claude/` 記得先 commit；非互動環境（CI）只列差異不動手。
- rules 逐檔比對：專案只會有你挑過的規範檔，更新只刷新已存在的檔，不會把沒挑的加回來。

---

## 核心工作流

```
研究 → /plan（確認後存檔）→ 實作 → /verify → /save-session
                              │
              lean:  ponytail 階梯（能不寫就不寫）
              strict: /tdd 紅綠重構（每輪只跑正在改的測試）
```

### 各階段做什麼

**`/plan` — 規劃並存檔。** planner 重述需求、評估風險、拆階段（小任務一兩個 phase 就好）。你確認前不寫任何檔案；確認後寫入 `.claude/plans/<日期>-<slug>.md`，frontmatter 記 `status: active`、`current_phase`、`files`。已有 active 計畫時會先問要不要接續，不疊新計畫。

**實作 — preset 決定哲學。**
- lean：`ponytail` skill 常駐，每個決定過一次階梯（需要存在嗎 → 專案裡有了嗎 → stdlib → 平台原生 → 既有依賴 → 一行 → 最後才寫）
- strict：`/tdd` 開始前自動掃 active 計畫、從 `current_phase` 接續；該階段驗收條件就是 RED 測試目標；每完成一階段更新計畫狀態

**`/verify` — 驗證與歸檔。** 依序跑建置 → 型別 → lint → 測試 → console.log 稽核 → git 狀態，產出 PASS/FAIL 報告。PASS 且計畫全階段完成 → 把計畫 `status` 改 `done`。

**`/save-session` — 收工存檔。** 寫入 `.claude/sessions/<日期>-<主題>.md`：做了什麼、確認可用的（附證據）、**失敗的部分和原因（最重要——沒這段，下個 session 會盲目重試失敗過的路）**、決策理由、具體下一步。

### 跨 session 接續

明天開新 session：Claude 掃到 `plans/` 的 active 計畫和 `sessions/` 昨天的記錄，直接從斷點繼續，不用重新解釋做到哪。

---

## Skills 詳解（30 個）

### 常駐哲學（lean preset）

| Skill | 觸發 | 功能 |
|:--|:--|:--|
| **ponytail** | 任何 coding 任務自動生效；`/ponytail lite\|full\|ultra` 調力度 | 強制最懶可行解。七層 YAGNI 決策階梯，停在第一個成立的層級。修 bug 找 root cause 不貼症狀補丁。信任邊界驗證、資安、資料安全永不簡化。出處：[DietrichGebert/ponytail](https://github.com/DietrichGebert/ponytail) v2.x（MIT） |
| **ponytail-review** | 說「review 過度工程」「能刪什麼」或 `/ponytail-review` | 只抓複雜度的 code review：`delete:`（死碼）`stdlib:`（重造輪子）`native:`（平台原生能做）`yagni:`（單實作抽象）`shrink:`（同邏輯更短）。一行一發現，結尾 `net: -N lines possible.`。正確性 bug 不歸它管，用 `/review-code` |

### 寫作組合（`--writing`）

| Skill | 觸發 | 功能 |
|:--|:--|:--|
| **speak-human-tw** | 說「去 AI 味」「說人話」「這段好 AI」「幫我潤稿」，或檢查電子報/社群貼文/銷售頁/客服回信等對外中文 | 繁中去 AI 味改寫：38 種 AI 痕跡偵測 + **中國用語→台灣用語校正**（60+ 組對照）+ 半形轉全形標點。先列編號清單（原句/原因/建議）等你勾選才動筆，不會直接覆寫檔案。分五種內容情境調整力度。出處：[Raymondhou0917/speak-human-tw](https://github.com/Raymondhou0917/speak-human-tw) v1.4.0（MIT），含 6 個 reference 檔（台灣在地化對照表、保護清單、情境力度表等） |
| **humanizer** | 編修**英文**文字時 | 英文去 AI 味：33 種痕跡（inflated symbolism、em dash 濫用、rule of three、AI 詞彙…），源自 Wikipedia「Signs of AI writing」。絕不添加原文沒有的事實。出處：[blader/humanizer](https://github.com/blader/humanizer) v2.9.1（MIT） |

兩者依語言自動分工：中文找 speak-human-tw，英文找 humanizer，不會打架。

### 工作流（兩個 preset 都有）

| Skill | 觸發 | 功能 |
|:--|:--|:--|
| **worklog** | 改檔案時 | 每段改動記在 `.claude/worklog.md`（並行任務寫 `worklog.d/<slug>.md`，最後一行是回報碼），審查只看這個範圍 |
| **session-etiquette** | 動手改檔前 | 看 `/session` 看板，別人負責的檔案先協調 |

### 前端包（`--ui`）與專案管理

| Skill | 觸發 | 功能 |
|:--|:--|:--|
| **ui-style-compliance** | 寫任何前端程式碼、跑 /ui-site /ui-page、呼叫 pencil 前 | 載入 DESIGN.md 並陳述關鍵規範、硬編碼禁令、產出後自檢與斷點規則的唯一來源；附 anti-ai.md、motion.md、effects.md（14 種效果配方、去哪挑動畫元素、參考網站怎麼學）、fonts-cjk.md |
| **unslop** | 「去 AI 感」「美化這個畫面」、貼網址或截圖要改版時 | 改既有畫面：審視 → 確認方向 → 依序修九個層面（作者 Damir Sokolovsky，CC BY 4.0） |
| **package-manager** | 跑任何 npm/pnpm/bun/uv/pip 指令、動 lock 檔前 | 照 `.claude/package-manager.json` 用對應指令，lock 檔衝突停下來問 |
| **doc-writing** | 寫需求書、規格書、會議紀錄、設計書，或新增 `docs/` 檔案前 | 決定寫哪一份、內容放哪、怎麼寫不含糊；四份範本；md 轉 Word 腳本 |
| **wbs** | 寫或改 WBS 前 | WBS 版面、欄位、狀態轉換、現況重算、歸檔規則的唯一來源 |

### 維護用（`--skills writing-extensions` 選裝）

| Skill | 觸發 | 功能 |
|:--|:--|:--|
| **writing-extensions** | 要新增 hook、skill、command、agent 或 CLAUDE.md 規則時 | 決策表：該放哪一層（判斷得出時機的用 hook）、skill description 怎麼寫才會被想起來、怎麼驗證真的生效 |

### 品質紀律（strict preset）

| Skill | 觸發 | 功能 |
|:--|:--|:--|
| **tdd-workflow** | 寫新功能、修 bug、重構時 | 強制先測試後實作，RED→GREEN→REFACTOR，會算錯、會判斷錯的地方每個分支都要測 |
| **verification-loop** | 要求驗證、完成階段時 | 建置+型別+lint+測試+安全的完整驗證迴圈 |
| **strategic-compact** | context 快滿時 | 建議在邏輯段落手動 compact，而非任意時點自動壓縮 |

### 語言 / 框架（依專案 `--skills` 選裝）

| 領域 | Skills |
|:--|:--|
| Python | python-patterns（PEP 8、型別）、python-testing（pytest、fixtures） |
| Django | django-patterns（DRF、ORM）、django-tdd、django-verification |
| Rust | rust-patterns（ownership、traits）、rust-testing |
| 前端 | frontend-patterns（React/Next.js）、frontend-slides（HTML 簡報）、e2e-testing（Playwright） |
| 後端 | backend-patterns（Node/Express）、api-design（REST 設計）、mcp-server-patterns（MCP server 開發） |
| 通用 | coding-standards（TS/JS 規範）、ai-regression-testing（AI 輔助開發的回歸測試） |

---

## Commands 詳解（33 個）

### 核心五個（presets 內含）

| 指令 | 用法 |
|:--|:--|
| `/plan` | 規劃並持久化（見上）。`--adhoc` 建立不綁任務的臨時計畫 |
| `/tdd` | 讀取 active 計畫接續 TDD；無計畫且任務不小（≥2 檔或 ≥1h）會建議先 `/plan` |
| `/verify` | 機器檢查。參數：`quick`（建置+型別）/ `changed`（預設，測試只跑相關的）/ `full`（跑全部測試）/ `pre-pr` / `slow`（找出測試為什麼慢、為什麼一改就壞一堆） |
| `/review-code` | 一般任務的審查（opus）：內建 code-review＋規格收斂、文件債、命名、測試品質；跟 `/ponytail-review` 互補 |
| `/debug` | 修 bug：先重現 → 用證據找原因 → 先寫會失敗的測試 → 改最小的地方 → 用原本的步驟確認 |
| `/doc` | 寫會議紀錄、需求確認書、規格書、設計書並產 Word，見「專案文件」 |
| `/lint-rule` | 把「不准這樣寫」變成會自動擋下來的專案規則，見「專案自己的 lint」 |
| `/review-deep` | 關鍵任務的深度審查（強度升一級，多查「出問題怎麼退回」）；`/go` 判定為關鍵時自動改跑 |
| `/next` | 讀專案狀態，只告訴你下一步該打什麼（不動檔案） |
| `/sync` | 跟遠端同步：開工前拉、收工後推，處理落後、分岔、衝突；`/sync push`、`/sync status` |
| `/save-session` | session 存檔（見上） |

### 流程站（presets 內含，說明見上方各節）

`/go` `/grill` `/grill-ui` `/grill-doc` `/spec` `/clean-plan` `/dispatch` `/commit` `/learn` `/session`

### 前端包（`--ui`）

`/ui-style` `/ui-add` `/ui-site` `/ui-page` `/pm-choose`

### 專案管理（兩個 preset 都有）

| 指令 | 用法 |
|:--|:--|
| `/task-init` | 收斂需求後拆 WBS |
| `/task-add` | 追加任務或里程碑 |
| `/task-next` | 取下一個任務並開始計時；`--parallel` 找一批可並行的 |
| `/task-auto` | 無人值守做一個 WBS 任務，給 `bcd --loop` 呼叫用，不是手動打的 |
| `/task-status` | 進度、預估對實際、目標日風險、歸檔 |
| `/time-log` | 按日、按任務的時間與費用 |
| `/pm-choose` | 選或切換套件管理器 |

### 其他（手動 `--commands` 選裝）

| 指令 | 用法 |
|:--|:--|
| `/e2e` | Playwright 端到端測試 |

---

## Agents（24）與 Output Styles（17）

**Agent（子代理）是什麼**：放在專案 `.claude/agents/` 的說明檔，每個檔定義一個幫手（用途、可用工具、模型）。主 session 把一件事派給它，它在**自己的獨立 context** 做完，只把結論帶回來。適合「過程很長、答案很短」的工作；它自己一樣花 token，所以不是越多越好。用法見 [WORKFLOW.md](WORKFLOW.md) 第 7 節。

兩個 preset 都會裝這七個，流程走到時會自己派：

| Agent | 做什麼 | 模型 | 誰會派它 |
|:--|:--|:--|:--|
| **code-finder** | 找功能在哪、誰呼叫它、改了影響誰；只回檔案:行號 | sonnet | `/plan`，或你直接叫 |
| **check-runner** | 跑建置、型別、lint、測試；只回紅綠和失敗重點 | haiku | `/verify`、`/review-code` |
| **bug-investigator** | 查執行期 bug 的根本原因，附證據；不動手修 | opus | `/debug`、`/go` |
| **conflict-resolver** | 解合併衝突：先讀兩邊的計畫再解，設計取捨交還給你 | opus | `/sync`、`/dispatch --merge`、`/commit` |
| **security-infrastructure-auditor** | 安全稽核，套件漏洞只信掃描工具的輸出 | opus | `/review-deep` |
| **architect** | 比較技術方案、寫決策紀錄到 `docs/decisions/` | opus | `/plan`（要選技術時先問你） |
| **documentation-specialist** | 程式改了之後把 README、docs 對不上的地方改掉 | sonnet | `/commit`（改到指令、環境變數、API 時） |

`blackcat --team` 再加八個，要用時直接叫名字。不預設裝，因為每個 agent 的描述每次開 session 都會載入：

| Agent | 做什麼 | 模型 |
|:--|:--|:--|
| **planner** | 擬計畫草案；適合同時規劃好幾個功能 | opus |
| **build-error-resolver** | 一次修一大串建置或型別錯誤 | opus |
| **code-quality-specialist** | 快速看一個檔案或模組；正式審查用 `/review-code` | sonnet |
| **test-automation-engineer** | 替既有程式碼補測試、修不穩定的測試 | opus |
| **refactor-cleaner** | 在獨立 worktree 清掉沒用到的程式碼 | sonnet |
| **e2e-validation-specialist** | Playwright 端到端測試（裝 `/e2e` 會自動補） | sonnet |
| **deployment-expert** | Docker、CI、上線與回滾步驟；不代你部署 | opus |
| **skill-curator** | 盤點 `.claude/` 裡沒用到、重複、過期的東西 | sonnet |

`--ui` 另外裝 ui-builder。這些 agent（除了 code-finder、check-runner）改寫自 claude-GUNDAM-zh-tw：拿掉它的交接資料夾，改成把結果直接回報給主 session，路徑換成這裡的計畫、worklog 與 WBS。其餘是選裝庫，用 `blackcat --agents <名稱>`，output styles 用 `--output-styles`：

- **選裝 Agents（語言專用，英文）**：docs-lookup、database-reviewer、python-reviewer、typescript-reviewer、rust-reviewer、rust-build-resolver、pytorch-build-resolver、chief-of-staff
- **Output Styles（回覆方式，兩個 preset 都會裝）**：只改 Claude 在對話裡回覆你的寫法，不影響程式碼與文件（那是全域註記寫法管的）。`terse` 趕工用，只給結果和下一步，不解釋過程；`plain-language` 先用白話講結論與影響，再列技術細節，術語第一次出現附一句白話。在 Claude Code 打 `/output-style` 選，或在專案 `.claude/settings.json` 寫 `"outputStyle": "plain-language"` 固定下來。不選就是預設回覆方式
- **Output Styles（文件模板）**：01-prd-product-spec、02-bdd-scenario-spec、03-architecture-design-doc、04-ddd-aggregate-spec、05-api-contract-spec、06-tdd-unit-spec、07-code-review-checklist、08-security-checklist、09-database-schema-spec、10-backend-python-impl、11-frontend-component-bdd、12-integration-contract-suite、13-data-contract-evolution、14-ci-quality-gates、15-Vision-output（適合要產出規格文件的場合）

**維護這個 repo**：新增或刪除 skill、command、agent、output style、風格後跑 `bash scripts/check-counts.sh`，它會檢查 README 的計數、安裝器 preset 名單是否都存在、有沒有項目 README 沒提到、風格庫目錄是否一致、安裝腳本是否純 ASCII。

---

## 全域層細節

**註記寫法**（`global/notes-style.md`）：規定 Claude 寫程式碼註解、commit message、worklog、PR 說明、專案文件時不用 emoji 與裝飾符號、結論先寫、不寫套話、寫具體的檔名與數字。做成全域規則而不是 skill：skill 靠模型判斷要不要觸發，實測會漏（tdd-workflow 曾在 /tdd 跑 19 次時觸發 0 次），而註記規矩必須每次都生效，所以透過全域 CLAUDE.md import 載入，每個 session、每個專案都套用。要調整寫法直接改這個檔案，重跑 `install.bat` 生效。

**命名規則**（`global/naming-style.md`）：跟註記寫法一樣經全域 CLAUDE.md import 載入，每個專案都生效。重點：新增檔案、類別、對外函式前先列「命名表」（名稱、角色、中文說明）給你看；類別用名詞、函式用動詞＋對象、真假值用 is/has 開頭；角色後綴對照（Parser、Runner、Benchmark、Uploader、Client、Repository…）；禁用 process、handle、manage、data、Util、Helper 這類含糊字和自創縮寫；名稱最多 4 個單字；改名時一次改完所有引用並保持 .bat 的 CRLF；第一次提到名稱附中文。流程上的控制點：`/plan` 計畫要附命名表跟計畫一起確認，`/review-code` 會檢查命名是否照規則、名稱和實際行為是否一致，`/go` 快車道回報也附命名表。專案已有自己的命名慣例時照專案的。

**Statusline**：多行彩色（模型 │ context │ 目錄+branch │ 時長 │ 花費 + rate limit 進度條）——把「現在燒多快」常駐在眼前，才會記得省。需要 `jq`，install.sh 會檢查。專案有 `.claude/taskmaster-data/` 時順便寫時間紀錄（見「專案管理」）。

**UI 風格庫**（`~/.claude/ui-library/`）：104 種設計系統（每種一份 DESIGN.md＋SOURCE.json 記來源與授權），`CATALOG.md` 是繁中目錄。全域一份，`/ui-style` 只把選中的組進專案。

**Hooks**：v26.7.3 起全域**零 hooks**；專案層只有 preset 附的坑閘門（有教訓檔才有作用）、專案 lint（有規則才有作用）與 `/session` 登記時加的看板 hook。agent-monitor 移至 project-template（`--taskmaster` 時隨專案安裝）；舊版 25+ 個 ECC hooks 已於 v26.7.1 移除。回滾看 git history。

**Rules**：24 個編碼規範文件（common 9 + python/typescript/rust 各 5）。Claude Code 會自己載入專案的 `.claude/rules/`：沒有 `paths:` 的檔案每個 session 都載入，有 `paths:` 的只在碰到符合的檔案時才載入（三個語言組合都有設，例如 Python 規範只在讀寫 `.py` 時出現）。所以安裝器只複製你挑的檔案，**不再往 CLAUDE.md 寫 `@import`**——v26.11.3 以前會寫，等於同一份規範載入兩次，而且沒挑的 common 規範也被載入；任何一次 `blackcat`（含 `--update`）會自動移除舊的 import 區塊，並把當初沒挑的 common 檔搬到 `.claude/backups/`。common 規範每個 session 都佔位，按需要挑，不要全裝。

裝法有兩種：跑 `blackcat --lean`（或任何 preset）結尾會出現**互動選單**，先問要不要裝（Enter = 不裝），要裝的話列出語言組合與 9 條 common 規範各附一句說明，輸入編號挑選（common 直接 Enter = 全裝、`n` = 不裝）；或用 `--rules python` 直接指定跳過選單。選單只在互動終端機出現，CI / 管線自動靜默跳過，也可用 `--no-rules` 強制關閉：

```
Add coding rules? [y/N] y
Language sets (a set imports all 5 of its files):
  1) python       Python set: style/testing/patterns/hooks/security
  2) rust         Rust set: style/testing/patterns/hooks/security
  3) typescript   TypeScript/JS set: style/testing/patterns/hooks/security
Select sets (numbers separated by spaces, Enter for none): 1
Common rules (language-agnostic):
  1) agents.md                when/how to design subagents and delegate work
  2) coding-style.md          naming, function size, immutability defaults
  3) development-workflow.md  plan -> implement -> verify working loop
  4) git-workflow.md          branching, commit messages, PR conventions
  5) hooks.md                 auto-run formatters/linters via PostToolUse hooks
  6) patterns.md              preferred design patterns and anti-patterns
  7) performance.md           measure-before-optimize guidelines
  8) security.md              secrets, input validation, dependency hygiene
  9) testing.md               test structure and coverage expectations
Select common rules (Enter for all, n for none, numbers to pick): 2 9
```

**環境變數**：

| 變數 | 值 | 用途 |
|:--|:--|:--|
| `MAX_THINKING_TOKENS` | 10000 | 延伸思考 token 上限 |
| `CLAUDE_AUTOCOMPACT_PCT_OVERRIDE` | 50 | 自動壓縮觸發閾值 |

---

## 參考來源

設計過程中參考過的專案（含直接收錄的 MIT 授權內容）：

- [cursor/plugins 的 pstack](https://github.com/cursor/plugins/tree/main/pstack)（MIT © 2026 Lauren Tan，poteto；/lint-rule、/review-deep、/debug、bug-investigator 的作法參考自此，內容重寫）
- [mattpocock/skills](https://github.com/mattpocock/skills)
- [DietrichGebert/ponytail](https://github.com/DietrichGebert/ponytail)（MIT，已收錄）
- [bheadwei/claude-GUNDAM-zh-tw](https://github.com/bheadwei/claude-GUNDAM-zh-tw)（MIT © 2024 Claude Code Universal Template，授權全文見 `THIRD_PARTY_NOTICES.md`；ui-style-compliance、風格庫目錄、ui-builder 截圖驗收、角色 agent、WBS 格式、套件管理器規則、output styles、擴充決策表移植自此，已改寫為本 repo 路徑）
- UI 風格庫上游（皆 MIT，授權原文在 `ui-library/_licenses/`，每個風格的來源在 `SOURCE.json`）：[VoltAgent/awesome-design-md](https://github.com/VoltAgent/awesome-design-md)、awesome-design-md-jp、oh-my-design；`self-extracted` 標記的 11 種由 GUNDAM 作者自行整理
- [unslop](https://heydamir.design/unslop)（CC BY 4.0，作者 Damir Sokolovsky；經 GUNDAM 修改後再改寫，修改處標在 `skills/unslop/SKILL.md`）
- [ultraworkers/claw-code](https://github.com/ultraworkers/claw-code)
- [nutlope/hallmark](https://github.com/nutlope/hallmark)（MIT，v26.10.3 起停用）
- [nextlevelbuilder/ui-ux-pro-max-skill](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill)（MIT，`--ui` 時抓進專案，只查使用體驗）
- [Raymondhou0917/speak-human-tw](https://github.com/Raymondhou0917/speak-human-tw)（MIT，已收錄）
- [blader/humanizer](https://github.com/blader/humanizer)（MIT，已收錄）
- [affaan-m/everything-claude-code](https://github.com/affaan-m/everything-claude-code)
- [Graphify-Labs/graphify](https://github.com/Graphify-Labs/graphify)（實驗性選配，預設不建議）
- [pencil.dev](https://pencil.dev)（選配整合）

---

## 版本歷史

| 版本 | 日期 | 內容 |
|:--|:--|:--|
| **v26.12.7** | 2026-12-24 | **任務切法**：WBS 照功能切不照技術層切、一次審查看不完就拆、會一起驗收的小項合成一個、共用的基礎可以獨立並排最前；預估改成含確認與驗收的經過時間；`/task-init`、`/task-add` 都照 `wbs` skill 的同一份規則 |
| **v26.12.6** | 2026-12-24 | **測試分層**：小改只跑相關測試，全部測試留到合併或推送前跑一次，同一份程式碼測過就不重跑（`test-state.sh`）；拿掉 80% 覆蓋率要求，改成依風險決定寫不寫；`/verify slow` 找出慢的、重複的、一改就壞的測試。**lint 基本組**：新專案內建五條通用規則，`/lint-rule setup` 依語言建議現成 linter |
| **v26.12.5** | 2026-12-22 | **入口只剩 `/go`**：不加字接著做或拿下一個 WBS 任務；加需求自己分成修 bug、小改、一個功能、一批功能、只記進 WBS。新功能會連同 WBS 那一列一起給你確認，不再漏記。WORKFLOW.md 開頭改成一個入口 |
| **v26.12.4** | 2026-12-22 | **Agent**：移植 claude-GUNDAM-zh-tw 的角色 agent 並改成中文與本 repo 的路徑；七個隨 preset 安裝並接進指令，八個用 `blackcat --team` 加裝；舊的英文版 code-reviewer、doc-updater、e2e-runner、security-reviewer、tdd-guide 由新的取代，舊專案自動換掉（舊檔在 backups）。**修 bug**：新增 `/debug`，bug-investigator 加上對半切、可推翻的假設、證實機制（參考 pstack 與 GUNDAM）。**WBS**：進度與下一個任務改由 `wbs.sh` 計算並檢查格式；新增「模組」欄、任務名稱寫法。**前端**：同步反 AI 感新規則（字重最多 600、動手前先確認方向）、新增效果庫 `effects.md` 與 `unslop` skill |
| **v26.12.3** | 2026-12-22 | **模型**：全面不用 Fable，思考與審查用 opus、收尾用 sonnet；拿掉 `max` 設定；舊專案自動改。**文件**：新增 `/doc` 與 doc-writing skill（四份範本、寫作規則、md 轉 Word）；/spec 場景加編號，並先讀 `docs/` 的規格書 |
| **v26.12.2** | 2026-12-22 | **指令盤點**：WBS 指令、/spec、/verify 併入兩個 preset，`--update` 會自動補缺的（不想要的寫進 `.claude/blackcat.conf` 的 `SKIP="..."`）；移除 /merge、/hub-delegate、/suggest-mode、/build-fix 與舊的 `--taskmaster`（它的 hook 會推薦不存在的 /task-review），舊專案自動移到 backups；check-counts 會檢查指令裡提到的每個指令都存在而且裝得到。**專案 lint**：新增 /lint-rule 與 project-lint hook。**參考 pstack**：/review-deep 的 finding 要用跑的證明並找出安全所依賴的事實、bug-investigator 修兩次沒好先驗證共同假設；四個只給人打的指令不再佔 context |
| **v26.12.1** | 2026-12-22 | **Agent**：preset 開始附三個（code-finder、check-runner、bug-investigator），並接進 /plan、/verify、/review-code、/go、/task-auto；修掉 /plan、/tdd、/e2e、/hub-delegate、/suggest-mode 指向沒安裝或不存在的 agent；`--doctor` 列出 agent 用的模型；check-counts 會檢查指令派的 agent 存不存在；WORKFLOW.md 加 agent 用法 |
| **v26.11.4** | 2026-11-16 | 專案體檢後的一批修正。**花費**：/review-code 預設改 opus＋medium，新增 /review-deep（fable）只給關鍵任務，/go 判三級；`blackcat --models save\|balanced\|max` 一鍵設定；`blackcat --doctor` 體檢。**同步**：新增 /sync，/go 開工前拉、/commit 收尾問推送（`PUSH=ask\|auto\|never`）。**連續開發**：`bcd --loop` 一個任務一個全新 session，/task-auto。**記憶**：rules 不再 @import（原本載入兩次、沒挑的也載入），自動移轉；看板 hook 上限 40 行、session 存檔 60 行留 10 份、worklog 與教訓加上限。**使用**：新增 /next；WORKFLOW.md 重寫成一頁版指南 |
| **v26.11.3** | 2026-11-16 | 模型路由改用別名 `fable`：原本寫死的 `claude-fable-5` 是第一代，比現行版本貴而且不會跟著升級；任何一次 `blackcat`（含 `--update`）會把專案裡的舊值改成別名，其他自選的模型不動 |
| **v26.11.2** | 2026-11-09 | 修 `scripts/check-counts.sh` 從未進版控（`.gitignore` 早期的 `scripts/` 規則擋掉，環境重開就消失）：規則改成只擋根目錄的 ECC 資料夾，腳本重建並加一項檢查「README 指到的檔案不能被 gitignore」 |
| **v26.11.1** | 2026-11-09 | Graphify 降為實驗性：不再於首次安裝時詢問（實測 583 次提醒 0 次查詢、grep 較準、graphify-out 411 MB）；新增 `blackcat --graphify-remove` 從專案乾淨拆掉（skill、CLAUDE.md 段落、hook、git hook，graphify-out 問過才刪） |
| **v26.10.6** | 2026-10-29 | 新增全域命名規則 `naming-style.md`（命名表先確認、詞性、角色後綴、禁用字、改名程序、回報附中文），install.bat 自動加進全域 CLAUDE.md；/plan 附命名表、/review-code 檢查命名、/go 快車道回報附命名表 |
| **v26.10.5** | 2026-10-29 | 新增 `/ui-add <網址>`：把喜歡的網站收進風格庫（Playwright 抽取腳本、截圖確認、寫成 `ui-library/my-<代號>/`、登記 CATALOG「我的收藏」）；`install.bat` 記下 repo 路徑到 `~/.claude/blackcat-repo`；`_sources.json` 授權路徑改正 |
| **v26.10.4** | 2026-10-29 | /ui-style 寫完設定後產風格樣張 `.claude/ui/preview.html` 並用瀏覽器打開，確認才定案；看預覽選方向時可先看三個方向的實際畫面；新增 `/ui-style --preview` 只重產樣張 |
| **v26.10.3** | 2026-10-27 | 停用 Hallmark（跟品牌風格衝突、檢查腳本誤報），舊副本自動移到 backups；ui-ux-pro-max 限定只查使用體驗（安裝時加註記）；ui-style-compliance 自檢加三條不分風格的機械檢查（transition: all、動畫改寬高位置、100vw）與 focus-visible、ux 查詢 |
| **v26.10.2** | 2026-10-27 | `blackcat --help` 說明每個選項；修 `blackcat --list` 在 shim 下報 unknown option；修 ui-ux-pro-max 抓錯 skill（上游改成多 skill repo 後抓到 banner-design，已裝錯的專案跑 `blackcat --ui` 會自動備份並重抓），並把它的搜尋腳本路徑改成專案路徑；terse／plain-language 改為隨 preset 安裝 |
| **v26.10.1** | 2026-10-27 | 對照 GUNDAM v5.5 補強：dispatcher 修兩個 bug（未 commit 的任務檔自動 commit、`.worktreeinclude` 複製 .env 等忽略檔）；任務回報碼；/review-code 核心改用內建 /code-review，加規格收斂與文件債檢查；坑閘門 hook＋learned/；UI 搬入 104 種風格庫（全域）、ui-style-compliance、截圖驗收、/ui-style 改風格庫選擇＋貼網址抽風格；新增 `--pm` 專案管理包（WBS、/task-add、自動分段時間紀錄、/pm-choose）；output styles terse／plain-language；writing-extensions 決策表；scripts/check-counts.sh；MCP 範本加 brave-search、firecrawl、pencil 並附用途說明 |
| **v26.9.1** | 2026-09-30 | 新增全域註記寫法規則（不用 emoji、結論先寫、不寫套話、寫具體內容），經全域 CLAUDE.md 帶標記 import 載入，所有專案生效 |
| **v26.8.3** | 2026-08-08 | 看板 who: 改記真實 session 名稱（有 ListAgents 時）；新增 /session ask-review：有訊息工具指名 reviewer 跑審、否則 headless 一次性審查（天然免 clear）；明確記載 /clear 無法由模型或遠端執行 |
| **v26.8.2** | 2026-08-08 | 修 /clear 失憶：登記角色時自動接 SessionStart hook 把看板灌回 context（clear 後也觸發）；看板加 label 短代號、`/session` 不帶參數找回身分（branch 比對，判不出問一次） |
| **v26.8.1** | 2026-08-08 | 多 session 分工：`/session own\|review\|who\|free` 檔案看板 + `session-etiquette` skill（改別人負責的檔案前先協調）；以檔案為主因跨 session 訊息不支援原生 Windows |
| **v26.7.38** | 2026-08-07 | 切清 `/verify` 與 `/review-code` 的邊界：verify 定位為純機器檢查（改 sonnet、拿掉計畫歸檔兼差），review-code 第 0 步先跑機器檢查當門檻、紅了不審不燒貴模型 |
| **v26.7.37** | 2026-08-07 | 模型精靈改為列出**所有**帶 `model:` 的指令現值供挑選（原本只管 3 個）；修 sed 誤改檔案內範例 model 行的 bug；README 說明 skill 無模型欄位 |
| **v26.7.36** | 2026-08-07 | 新增 `/grill-doc <檔案>`：對既有文件逐條拷問並**邊談邊就地改寫**（一題一改、能自查的不問人、未決入清單、只改文件不碰程式碼、未受版控先問過才動） |
| **v26.7.35** | 2026-08-07 | 整理指令定名 `/clean-plan`（`/plans`、`/tidy` 兩個舊名皆自動遷移），職責擴及整個 `.claude/` 工作區（含孤兒 worklog） |
| **v26.7.33** | 2026-08-07 | 修 skill 不觸發的根因：verification-loop 與 tdd-workflow 的 description 重寫為明確觸發條件（MUST BE USED + 時機/反例），speak-human-tw 擴及技術文件與 README；--usage 補偵測「經 Bash 使用」的 skill（修 graphify 的假陰性）並分離內建項目 |
| **v26.7.32** | 2026-08-07 | --usage 分離 Claude Code 內建 commands/agents/skills、加判讀指引 |
| **v26.7.31** | 2026-08-07 | 新增 `blackcat --usage`（--skill-freq）：掃 Claude Code session transcripts 統計 skills/commands/agents 使用次數、列出裝了沒用過的——零常駐成本的回溯分析，供裁汰決策 |
| **v26.7.30** | 2026-08-07 | 新增 /grill-ui（grill 的前端分支：八項檢查卡 + 同源訪談機制，/go 快車道自動走）；`--ui-refresh` 重抓外部 skills（hallmark/ui-ux-pro-max 追新版，舊版備份） |
| **v26.7.29** | 2026-07-30 | 實戰修正四項：/go 快車道（trivial 小改跳過 grill/plan/跨 session 審查）；測試品質規則（禁 UI 文案斷言、禁湊覆蓋率，review 會抓）；元件/icon 統一（DESIGN.md 指定唯一 icon 集、複用優先）；UI pack 加裝 ui-ux-pro-max（UX 知識庫層，DESIGN.md 契約優先） |
| **v26.7.28** | 2026-07-29 | 新增 `/plans` 計畫整理：done 整包歸檔（計畫+requirements+spec 同 slug 一起搬）、爛尾計畫逐個問續作/棄置、絕不刪檔；/verify /commit 歸檔改整包制；任務檔歸檔到 tasks/archive/ |
| **v26.7.27** | 2026-07-29 | 文件整理：設計說明改為只講設計理由，來源標註集中到「參考來源」一節（含 claw-code、Hallmark、Graphify、pencil）；WORKFLOW.md 開頭改為六條設計原則 |
| **v26.7.26** | 2026-07-29 | 定前端檔案落點約定：`.pen` 設計稿放 `design/`（進 git、與碼同步），DESIGN.md/IA.md 留 `.claude/ui/`（流程契約），灰框原型即棄 |
| **v26.7.25** | 2026-07-29 | 接上 pen CLI（@pencil.dev/cli，headless 畫布引擎）：--ui 偵測與安裝指引、/ui-page 新增 CLI 出圖迭代路線（無 GUI 也能畫布先行）、MCP 範本註記更新 |
| **v26.7.24** | 2026-07-29 | UI 補動線層：/ui-site 可產灰框 HTML 可點擊原型（Figma prototype 替代，連結真可點、彈窗真會開）；pencil 畫布先行流程寫進 ui-site/ui-page（AI 畫、人調、碼隨稿走） |
| **v26.7.23** | 2026-07-29 | UI pack 整合 Hallmark（去 AI 味設計 skill，裝 --ui 時自動 clone 進專案）；/ui-style 改品牌色優先（hex → 色階/語意 tokens/深色版/WCAG 檢查）；ui-page 與 ui-builder 接 slop-test 檢查關 |
| **v26.7.22** | 2026-07-29 | 吸收 GUNDAM 精華五項：/grill 範疇分級（demo/mvp/full）、/spec 文件先行（PRD/BDD）、/learn 持續學習、/verify 與 /commit 計畫歸檔、.mcp.json 分平台範本；dispatcher `--windows` 實體視窗模式（標題 bc-<任務>）；UI 前端三部曲選裝（--ui + 首裝詢問，pencil MCP 配套）；README 工作流全圖定版 |
| **v26.7.21** | 2026-07-29 | preset 切換偵測：在專案上跑另一個 preset 會偵測互斥 skills、詢問後移到 backups 再裝新的（修 lean/strict 並存的矛盾風險） |
| **v26.7.20** | 2026-07-28 | dispatcher 任務提示詞明確要求遵守專案 skills/rules（strict 專案的並行 session 明確走 TDD）；README 補「站 vs 紀律」心智模型 |
| **v26.7.19** | 2026-07-28 | 新增 `/go` 一條龍：計畫確認為唯一人工關卡，之後自動執行、headless 跨 session 審查、修復迴圈（≤2 輪）、提交準備；單站指令保留供精細控制 |
| **v26.7.18** | 2026-07-28 | 依端到端實測修正：dispatcher 權限預設改 skip（acceptEdits 實測卡死）、dry-run 真唯讀、--status 增列實際執行值；新增審查修復迴圈（finding 分級 fix/design/requirement、主 session 修、限縮重審、2 輪上限）；任務模板加完成程序與 Windows 注意事項；/merge 薄包裝；grill 交接指紋 |
| **v26.7.17** | 2026-07-27 | 修並行路線收尾：dispatch 從 main 出發自動開 `integrate/*` 整合分支（main 審查前保持乾淨）；/commit 增加並行模式——驗 pass 後把整合分支 merge --no-ff 回 main |
| **v26.7.16** | 2026-07-27 | 調度改雙入口：新增 `/dispatch` slash command（Claude Code 內用，dry-run 確認、背景執行定期回報、衝突協助）與終端短別名 `bcd`；/dispatch 進 preset |
| **v26.7.15** | 2026-07-27 | 完整流程落地：新增 /grill（Fable 需求拷問）、/plan 並行任務匯出、`blackcat-dispatch`（worktree 隔離 + headless 並行執行，`--max` 控併發、merge/clean/status 子模式）；worklog.d 並行紀錄機制 |
| **v26.7.14** | 2026-07-27 | Graphify 改三層完整接線：skill + graph-first（CLAUDE.md 指示與 PreToolUse hook，自動省 token 的來源）+ git hook 自動增量重建；README 說明只裝 skill 沒效果的原因 |
| **v26.7.13** | 2026-07-27 | 整合 Graphify（選配省 token）：`--graphify` 編排其官方安裝器、首裝互動流程詢問一次；其 skill 歸 graphify CLI 管、不受本 repo 清理/更新機制影響 |
| **v26.7.12** | 2026-07-27 | 專案初始化模型精靈：首裝自動探測 Fable 5 可用性（不可用降回 opus）並逐階段詢問 plan/review/commit/主迴圈模型；`--models` 重開精靈；更新機制忽略並保留專案自選 model |
| **v26.7.11** | 2026-07-27 | 模型路由：/plan 與 /review-code 用 Fable 5、主迴圈 Opus、/commit（新指令）用 Sonnet；新增 worklog skill 讓執行紀錄接力給審查（review 只看 worklog 範圍不掃全庫）；兩者進 lean/strict preset |
| **v26.7.10** | 2026-07-27 | 新增更新機制：每次 `blackcat` 結尾比對已裝項目與 repo 版本、互動詢問要更新哪些；`blackcat --update` 純更新模式一次刷新全部差異 |
| **v26.7.9** | 2026-07-27 | 規範改互動選裝：`blackcat` 安裝結尾跳出規範選單（語言組合 + 9 條 common 各附一句說明，可逐條挑）；新增 `--no-rules`；非互動環境自動跳過 |
| **v26.7.8** | 2026-07-27 | rules 正式接線：新增 `--rules` 選項（複製進專案 `.claude/rules/` + CLAUDE.md 帶標記 `@import` 區塊，冪等）；修正 rules/README.md 過時安裝說明（參考 claw-code 的 rules 自動載入設計，改用 Claude Code 原生 memory import 實現） |
| **v26.7.7** | 2026-07-27 | 修 Windows shim 執行失敗：非 login 啟動的 Git Bash 沒有 /usr/bin，安裝腳本開頭改用純 builtin 自補 PATH |
| **v26.7.6** | 2026-07-27 | 安裝改為「先清後裝」：舊版裝入 `~/.claude` 的管理項目（含 copy 模式的實體目錄）備份後移除，非本 repo 內容不動；install.sh / install-project.sh 全面英文化（避免 cmd 的 UTF-8 解析 bug） |
| **v26.7.5** | 2026-07-27 | 修復 install.bat 中文字元導致 cmd 解析錯位（改純 ASCII，PATH 才能正確寫入）；Windows 增設 `blackcat.cmd` 供 PowerShell 使用（`cat` 被 Get-Content 別名佔用） |
| **v26.7.4** | 2026-07-27 | 修復 Windows 安裝：install.bat 與 cat.cmd 明確使用 Git Bash 完整路徑（避免抓到 System32 的 WSL bash 而報「沒有已安裝的發佈」） |
| **v26.7.3** | 2026-07-27 | 一鍵化：新增 `install.bat`（Windows 雙擊安裝 + 自動加 PATH）與 `cat`/`blackcat` 專案安裝指令；全域縮到只剩 settings + statusline（零 hooks）；rules 移為根目錄參考庫 |
| **v26.7.2** | 2026-07-27 | 新增寫作組合：speak-human-tw v1.4.0 + humanizer v2.9.1、`--writing` 疊加選項；README 全面改寫並導入版號制 |
| **v26.7.1** | 2026-07-27 | 大重構：工作流全域→專案級、install-project.sh 與 lean/strict presets、引入 ponytail、計畫持久化 + /save-session（融合 bheadwei GUNDAM）、移除全部 ECC hooks（settings.json 313→40 行）、WORKFLOW.md |
| v1 | 2026-07 之前 | ECC + GUNDAM 整包疊加時期 |
