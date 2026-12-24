# Third-party notices

本 repo 收錄或改寫的第三方內容與其授權。風格庫各上游的授權原文另見 `ui-library/_licenses/`，每個風格的來源見該目錄的 `SOURCE.json`。

## claude-GUNDAM-zh-tw

來源：https://github.com/bheadwei/claude-GUNDAM-zh-tw

移植並改寫的部分：`skills/ui-style-compliance/`、`ui-library/`（目錄與整理）、`commands/verify.md` 的測試分層與 `commands/tdd.md` 的「要寫哪些測試」（testing-standards、tdd-workflow）、`agents/ui-builder.md` 的截圖驗收與狀態碼、角色 agent（`agents/` 的 architect、build-error-resolver、code-quality-specialist、conflict-resolver、deployment-expert、documentation-specialist、e2e-validation-specialist、planner、refactor-cleaner、security-infrastructure-auditor、skill-curator、test-automation-engineer，以及 bug-investigator 的部分作法）、`skills/wbs/`、`skills/package-manager/`、`commands/task-*.md`、`commands/pm-choose.md`、`commands/time-log.md`、`output-styles/terse.md`、`output-styles/plain-language.md`、`skills/writing-extensions/`、`skills/doc-writing/`（文件分工、範本集中、編號情境的作法）、`project-hooks/pitfall-gate.sh` 的設計概念。

```
MIT License

Copyright (c) 2024 Claude Code Universal Template

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

## Attribution

This template incorporates the following components:

### VibeCoding Workflow Templates
The .claude/skills/project-docs/templates/ directory contains workflow templates
for enterprise-grade development lifecycle management.

### Claude Code Subagent System
The .claude/ directory contains a comprehensive Subagent collaboration
system designed for Claude Code integration.

### Linus Development Philosophy
The development principles and technical debt prevention strategies
are inspired by Linus Torvalds' development philosophy.

## Usage Rights

You are free to:
- Use this template for personal and commercial projects
- Modify and customize the template according to your needs
- Distribute modified versions of the template
- Create derivative works based on this template

## Attribution Requirements

When using this template, please consider:
- Keeping this LICENSE file in derivative works
- Acknowledging the template source in your project documentation
- Contributing improvements back to the template community (optional but appreciated)

## Disclaimer

This template is provided for educational and productivity purposes.
Users are responsible for:
- Ensuring compliance with their organization's development policies
- Properly configuring API keys and security settings
- Maintaining the security and integrity of their projects
- Following applicable laws and regulations in their jurisdiction
```

## pstack

來源：https://github.com/cursor/plugins/tree/main/pstack

參考其作法並改寫的部分：`commands/lint-rule.md`（correct）、`commands/go.md` 的單一入口分流（poteto-mode）、`commands/debug.md` 與 `agents/bug-investigator.md`（bug-fix、runtime-forensics、perf-issue、tdd）、`commands/review-deep.md` 的證明要求（interrogate、blast-radius）、`agents/bug-investigator.md` 的共同假設檢查（attack-the-premise）。

```
MIT License

Copyright (c) 2026 Lauren Tan

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

## unslop

來源：https://heydamir.design/unslop ，作者 Damir Sokolovsky（[@heydamir](https://x.com/heydamir)）

授權：[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)

收錄：`skills/unslop/`（文字與 `scripts/snapshot.mjs`）、`ui-library/_unslop-refs/`（範例圖）。`skills/ui-style-compliance/anti-ai.md` 的「動手前」與字重規則也取自它。

有修改：claude-GUNDAM-zh-tw 調整了五處規則，本 repo 縮短描述、移動範例圖、拿掉分享影片的部分。修改處列在 `skills/unslop/SKILL.md`「在本 repo 中的調整」。複製或再改寫時請保留作者署名。
