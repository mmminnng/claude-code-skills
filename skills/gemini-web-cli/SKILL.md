---
name: gemini-web-cli
description: Use when needing to call Gemini via browser automation (no API key), send prompts with file attachments, or the agent hits escalation boundaries (3x retry fail, 5x search exhaustion, missing dependency) and needs to query Gemini for help
---

# Gemini 网页版 CLI

通过 `opencli gemini` adapter 调用 Gemini 网页版，无需 API key。

## When to Use

- 没有 Gemini API key，需要通过浏览器调用 Gemini
- 需要上传文件 + 提问（报告、代码、文档等）
- 触发 [escalation-protocol](file:///D:/personal_research_repo/research20260520/escalation-protocol/SKILL.md) 的升级边界，需向 Gemini 求助
- 需要 Gemini 2.5 Pro 等网页版免费模型能力

## When NOT to Use

- 有 Gemini API key → 直接用 API，更快更稳定
- 简单纯文本问答（<500 字）→ 不需要文件上传流程，用 `opencli gemini ask "问题"`
- 高频批量调用 → 网页版可能触发 CAPTCHA
- 二进制文件（图片/PDF）上传 → eval 注入只支持文本文件

## Quick Reference

| 操作 | 命令 |
|------|------|
| 新建对话 | `opencli gemini new --window background --keep-tab true` |
| 纯文本提问 | `opencli gemini ask "你的问题"` |
| 绑定浏览器 | `opencli browser gemini open https://gemini.google.com` |

| 语义选择器 | 用途 |
|-----------|------|
| `--name "上传和工具"` | 打开上传菜单 |
| `--name "上传文件."` | 点击上传文件（注意末尾点号） |
| `--name "为 Gemini 输入提示"` | 定位输入框 |
| `--name "发送"` | 点击发送按钮 |

## Core Pattern: 上传文件 + 提问

### 一键脚本（推荐，适用于 90% 场景）

复制文件到 ASCII 路径后，修改 `references/upload_and_ask.ps1` 顶部的 4 个变量直接执行：

```powershell
Copy-Item '原始中文路径\报告.md' 'D:\personal_research_repo\report.md' -Force
# 编辑 references/upload_and_ask.ps1 填好 filePath, fileName, mimeType, prompt
pwsh -noprofile -File references/upload_and_ask.ps1
```

脚本自动完成：启动→绑定→上传菜单→文件注入→填入提示词→发送→事件驱动等待→JSON 提取。单次执行约 30-60s（含等待）。

> **注意**: 每次执行前必须读取 `references/upload_and_ask.ps1` 确认当前版本，勿凭记忆复制。Gemini 网页 DOM 可能变动。

### 逐步回退（调试用）

当一键脚本某步失败时，按以下步骤逐项排查：

**1. 启动并绑定**
```powershell
opencli gemini new --window background --keep-tab true
opencli browser gemini open https://gemini.google.com
opencli browser gemini eval "window.resizeTo(1280,900)"
```

**2. 打开上传菜单**
```powershell
opencli browser gemini click --name "上传和工具"
opencli browser gemini click --name "上传文件."
```

**3. 注入文件**（脚本见 `references/file-upload-eval.md`）
```powershell
# 先验证 input[type=file] 存在
opencli browser gemini eval "document.querySelector('input[type=file]') ? 'ok' : 'missing'"
# 若返回 'missing'，重新执行 Step 2
```

**4. 填入提示词并发送**
```powershell
opencli browser gemini fill --name "为 Gemini 输入提示" "你的提示词"
opencli browser gemini click --name "发送"
```

**5. 事件驱动等待 + 提取**（JSON.stringify 防编码错乱）
```powershell
# 等待 停止 按钮消失（生成完毕）
# 最多等 120s，每 5s 检查一次
opencli browser gemini eval "document.querySelector('button[aria-label*=停止]') ? 'generating' : 'done'"

# 提取最后一条回复（JSON.stringify 保证中文不丢）
opencli browser gemini eval "JSON.stringify((function(){var e=document.querySelectorAll('[id^=message-content-id]');if(!e.length)return'no response';var t=e[e.length-1];return t.innerText})())"
```

## Common Mistakes

| 错误 | 原因 | 修复 |
|------|------|------|
| `--name "上传文件"` 匹配失败 | 完整 label 是 `"上传文件. 文档..."` | 用 `--name "上传文件."` |
| eval 报 `too many arguments` | JS 内含中文选择器，引号被 PowerShell 拆解 | 见 `references/powershell-quoting.md` |
| state 看不到 overlay 菜单 | CDK overlay 首次不渲染 | 再执行一次 `state` |
| 文件注入后附件不显示 | 中文路径在 bash→pwsh 链中损坏 | 先 `Copy-Item` 到 ASCII 路径 |
| 回复提取为空或乱码 | 固定等待不够长或终端编码问题 | 用事件驱动检测 + JSON.stringify 提取（见 Step 5） |
| fill 返回 `verified:false` 但 `filled:true` | 中文文本经 bash→pwsh 传递时编码差异，实际已填入 | 忽略 verified 字段，以 filled 为准 |
| 跳过读引用文件直接用记忆 | 旧方案含废弃 API，可能失效 | 每次执行前读取对应 references 文件 |
| 一键脚本报错退出 | 页面渲染延迟或网络波动导致某步超时 | 重新执行即可（Step 1 的 `gemini new` 会重置为干净状态，脚本末尾自动关闭标签页） |

## 边缘情况

- **网络阻断**: 超时 → 检查 Chrome 是否离线，重连后重试
- **CAPTCHA**: adapter 返回人机验证 → 触发 escalation-protocol，Agent 无法绕过
- **登录过期**: 返回登录页面 → 用户在 Chrome 中重新登录即可
- **弹窗遮挡**: 无响应 → 检查 Chrome 中是否有 "试用 Advanced" 等弹窗

## Reference Files

| 文件 | 用途 | 何时读取 |
|------|------|---------|
| `references/upload_and_ask.ps1` | 一键脚本模板 | 每次执行上传+提问前（主要方案） |
| `references/file-upload-eval.md` | 逐步注入脚本（含 TextDecoder） | 一键脚本中注入步骤失败时 |
| `references/guards.ps1` | 通用 guard 函数（Assert-Click, Assert-Eval, Wait-Until） | 逐步调试时 |
| `references/powershell-quoting.md` | eval 引号避坑详解 | 遇到 `too many arguments` 时 |
| [escalation-protocol](file:///D:/personal_research_repo/research20260520/escalation-protocol/SKILL.md) | 异常升级协议 | 3 次重试仍失败时 |