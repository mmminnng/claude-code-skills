# PowerShell eval 引号避坑指南

`opencli browser gemini eval` 在 PowerShell 中执行 JS 代码时，引号嵌套是高频踩坑点。

## 核心规则

PowerShell 解析 `opencli browser gemini eval "...JS..."` 时：
- 外层双引号内的**双引号**必须转义为 `\"` 或用单引号替代
- 含中文的 CSS 选择器（如 `[aria-label*="上传文件"]`）在 bash→pwsh 调用链中编码可能损坏

## 推荐方案

### 方案 A: PS1 脚本（最可靠）

将 JS 代码写入 `.ps1` 文件，用 `pwsh -noprofile -File` 执行，避免命令行转义：

```powershell
# save as eval_script.ps1
$js = @'
document.querySelector('[role=menuitem][aria-label*="上传文件"]')?.click()
'@
opencli browser gemini eval $js
```

```powershell
pwsh -noprofile -File eval_script.ps1
```

### 方案 B: 纯 ASCII 选择器

优先用不含中文的 CSS 选择器：

```powershell
# 可行: 纯 ASCII
opencli browser gemini eval "document.querySelectorAll('[id^=message-content-id]').length"

# 可能失败: 含中文
opencli browser gemini eval "document.querySelector('[aria-label*=\"上传\"]')"
```

### 方案 C: 语义选择器替代 eval

能用 `--name` / `click` / `fill` 的场景优先用语义选择器，避免 eval：

```powershell
# 优先
opencli browser gemini click --name "发送"

# 非必要不 eval
opencli browser gemini eval "document.querySelector('button[aria-label=发送]').click()"
```

## 已知失败模式

| 症状 | 原因 | 修复 |
|------|------|------|
| `too many arguments for 'eval'` | 内层引号被 PowerShell 拆成多个参数 | 用 PS1 脚本或纯 ASCII 选择器 |
| `SyntaxError: missing )` | 转义字符在 bash→pwsh 链中二次解析失败 | 用 PS1 脚本 |
| 中文字符乱码 | bash→pwsh 调用链编码损坏 | 文件名/选择器避免中文，必须用中文时走 PS1 脚本 |