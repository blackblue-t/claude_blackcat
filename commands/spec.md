---
description: 文件先行：依 scope 產出 PRD（mvp）或 PRD + BDD 規格（full），規格先於任務拆解、防範疇蔓延。demo 級不需要本指令。
model: opus
---
<!-- 模型路由：規格是規劃層工作，用 opus。想更省改 model: sonnet。 -->

# 規格產出（/spec）

在 `/grill`（需求）和 `/plan`（任務拆解）之間的可選一站——**規格先於
任務拆解**：先白紙黑字寫下要做什麼,拆解時才不會偷渡需求外的東西。
只分兩級（mvp / full）是刻意的:文件份量應該跟出錯代價成正比,
demo 級連規格都不需要。

## 流程

0. 寫法照 `doc-writing` skill 第 3 節（不編造、一條一件事、編號、用語一致）。要**交給客戶**的規格書
   不是這個指令，改用 `/doc 規格`。
1. 需求來源:`docs/` 有這個範圍的規格書或需求確認書就以它為準(已經寫好的不重寫,只補開發需要的
   細節);否則讀 `.claude/plans/` 最新的 `*-requirements.md`,取其 `scope:`。都沒有就請使用者先跑 `/grill`。
2. 依 scope 決定份量:
   - **demo** → 明說「demo 級不需要 spec」,建議直接 `/plan`,結束。
   - **mvp** → 產出 **PRD-lite**:目標、使用者故事（As a... I want...
     so that...）、功能清單（in/out）、驗收條件。一頁為限。
   - **full** → PRD-lite 全部,加上 **BDD 場景**（Given / When / Then,
     覆蓋主要路徑與需求文件裡的每個錯誤行為）。每個場景一個編號
     （`[ORD-S01] 庫存不足`,不重用）,計畫、測試與審查都用它對照;以及非功能需求
     （效能/安全/相容性,有明確要求才寫,不硬湊）。
3. 寫入 `.claude/plans/<YYYY-MM-DD>-<slug>-spec.md`,frontmatter:

   ```yaml
   ---
   scope: mvp          # 繼承自需求文件
   status: active
   requirements: <需求文件檔名>
   ---
   ```

4. 提醒:下一步 `/plan` 會以本規格為準;BDD 場景就是 full 級的驗收
   測試藍本（strict 專案的 /tdd 直接照場景寫測試）。

## 鐵則

- 規格內容**只能來自需求文件與使用者的回答**——不自行發明功能。
  發現需求文件有漏洞,回頭問使用者或建議補跑 /grill,不擅自補洞。
- 一份規格一頁到兩頁。超過代表 scope 判斷錯了,回頭確認。
