---
description: 協調 Agent 委派執行任務，分析任務特性並建議最適合的 Agent。
---

# Agent 委派

## 功能

分析任務需求，建議最適合的專業 Agent，經你確認後委派執行。

## 流程

1. **任務分析** -- 解析任務複雜度、所需技能、風險等級
2. **Agent 匹配** -- 讀 `.claude/agents/*.md` 的 `description`，從**實際裝了的**裡面選；都不合適就用內建的 general-purpose
3. **人類確認** -- 呈現建議，等待你的決定
4. **執行追蹤** -- Agent 執行完畢後回報結果

## 輸出格式

```
任務分析:
  任務: [任務描述]
  複雜度: [高/中/低]
  需求技能: [列表]

Agent 建議:
  最佳: [agent-name] (適合度 95%)
  替代: [agent-name] (適合度 80%)

請選擇:
  [1] 啟動建議的 Agent
  [2] 選擇替代 Agent
  [3] 指定其他 Agent
  [N] 取消
```

## 使用方式

```
/hub-delegate                           # 自動分析當前任務
/hub-delegate security                  # 指定安全稽核
/hub-delegate --task="實作登入 API"     # 指定任務描述
```

## 可用 Agent

以專案的 `.claude/agents/` 為準，不要建議沒安裝的。要加裝：`blackcat --agents <名稱>`，
可選的名稱用 `blackcat --list` 看。
