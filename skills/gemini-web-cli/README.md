# Gemini 网页版 CLI

通过 `opencli gemini` adapter 调用 Gemini 网页版，无需 API key。自动化上传文件、发送提示词、等待回复。

## 文件导航

| 文件 | 用途 | 何时读取 |
|------|------|---------|
| [SKILL.md](SKILL.md) | 主 skill 文档（触发条件、Core Pattern、Common Mistakes） | 每次调用 gemini-web-cli 前 |
| [references/upload_and_ask.ps1](references/upload_and_ask.ps1) | 一键上传+提问脚本 | 上传文件时（主要方案） |
| [references/guards.ps1](references/guards.ps1) | 通用 guard 函数（Assert-Click, Assert-Eval, Wait-Until） | 调试逐步流程时 |
| [references/file-upload-eval.md](references/file-upload-eval.md) | 文件注入详细脚本（TextDecoder 版） | 一键脚本注入失败时 |
| [references/powershell-quoting.md](references/powershell-quoting.md) | PowerShell eval 引号避坑指南 | 遇到 `too many arguments` 时 |
| [references/dom-index-maps.md](references/dom-index-maps.md) | Gemini 网页 DOM 结构索引 | DOM 变化后需重新采集选择器时 |
| [../escalation-protocol/SKILL.md](../escalation-protocol/SKILL.md) | 异常升级协议（求助模板） | 3 次重试仍失败时 |

## 典型场景

### 纯文本提问（<500 字）
```powershell
opencli gemini ask "你的问题"
```

### 上传文件 + 提问（主要场景）
```powershell
# 1. 复制文件到 ASCII 路径（避免中文路径 bug）
Copy-Item '原始中文路径\报告.md' 'D:\personal_research_repo\report.md' -Force

# 2. 编辑 references/upload_and_ask.ps1 顶部 4 个变量：
#    $filePath, $fileName, $mimeType, $prompt

# 3. 一键执行
pwsh -noprofile -File references/upload_and_ask.ps1
```

### 一键脚本某步失败 → 调试
1. 看 [SKILL.md](SKILL.md) 的"逐步回退"流程
2. 引用 [references/guards.ps1](references/guards.ps1) 中的函数逐步排查
3. 仍无法解决 → 触发 [escalation-protocol](../escalation-protocol/SKILL.md)