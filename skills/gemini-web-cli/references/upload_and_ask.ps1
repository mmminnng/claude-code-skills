# Gemini 一键上传+提问脚本
# 用法: 修改下方 4 个变量后，执行 pwsh -noprofile -File upload_and_ask.ps1

$filePath = 'D:\personal_research_repo\report.md'   # 文件路径（必须 ASCII，无中文）
$fileName = 'report.md'                               # 显示在附件中的文件名
$mimeType = 'text/markdown'                           # MIME 类型
$prompt = '请帮我分析这份报告'                          # 提示词

# ============================================================
# 以下无需修改
# ============================================================

# 加载 guard 函数
. "$PSScriptRoot\guards.ps1"

Write-Host "=== Step 1: 启动 Gemini ==="
opencli gemini new --window background --keep-tab true
opencli browser gemini open https://gemini.google.com
opencli browser gemini eval "window.resizeTo(1280,900)"
# 等待页面 UI 渲染完毕（最多 15s）
opencli browser gemini wait selector "button[aria-label*=上传和工具]" --timeout 15000

Write-Host "=== Step 2: 打开上传菜单 ==="
Assert-Click "上传和工具" 'document.querySelector("[role=menu]") ? "ok" : "missing"'
Assert-Click "上传文件." 'document.querySelector("input[type=file]") ? "ok" : "missing"'

Write-Host "=== Step 3: 注入文件 ($filePath) ==="

# 验证 file input 已就绪（若 fail 则等 2s 重试）
$inputCheck = Assert-Eval 'document.querySelector("input[type=file]") ? "ok" : "missing"'
if ($inputCheck -ne "ok") {
    Write-Host "  WARNING: file input 未就绪，等待 2s 重试..."
    Start-Sleep -Seconds 2
    $inputCheck = Assert-Eval 'document.querySelector("input[type=file]") ? "ok" : "missing"'
    if ($inputCheck -ne "ok") {
        throw "File input 未出现，请检查 Step 2 是否成功打开上传菜单"
    }
}

if (!(Test-Path $filePath)) {
  Write-Host "ERROR: 文件不存在: $filePath"
  exit 1
}
$bytes = [System.IO.File]::ReadAllBytes($filePath)
$base64 = [System.Convert]::ToBase64String($bytes)

$jsInject = @"
(() => {
  const i = document.querySelector('input[type=file]');
  if (!i) return 'ERROR: no file input';
  const base64 = '$base64';
  const binaryStr = atob(base64);
  const bytes = new Uint8Array(binaryStr.length);
  for (let j = 0; j < binaryStr.length; j++) { bytes[j] = binaryStr.charCodeAt(j); }
  const decoded = new TextDecoder('utf-8').decode(bytes);
  const f = new File([decoded], '$fileName', { type: '$mimeType' });
  const dt = new DataTransfer();
  dt.items.add(f);
  Object.defineProperty(i, 'files', { value: dt.files });
  i.dispatchEvent(new Event('change', { bubbles: true }));
  return 'OK: ' + f.name + ' (' + decoded.length + ' chars)';
})()
"@
$result = opencli browser gemini eval $jsInject
Write-Host $result

# 等待附件上传完成（异步处理需要时间）
Write-Host "  等待附件芯片出现..."
try {
    $attachAppeared = Wait-Until "document.querySelector('gem-attachment') ? 'ok' : 'waiting'" "ok" -TimeoutSeconds 60 -IntervalSeconds 3
} catch {
    Write-Host "  WARNING: 附件芯片超时未出现，继续执行（可能已就绪）"
}

Write-Host "=== Step 4: 填入提示词并发送 ==="

# fill
$fillResult = opencli browser gemini fill --name "为 Gemini 输入提示" $prompt
if ($LASTEXITCODE -ne 0) { throw "fill 失败" }
Write-Host "  Fill: prompt filled"

# 短暂等待输入框 UI 稳定
Start-Sleep -Seconds 1

# 发送（带重试）
# PostCheck: 停止按钮出现=生成中，或消息已存在=已完成（短问题可能秒回）
Assert-Click "发送" 'document.querySelector("button[aria-label*=停止]") || document.querySelectorAll("[id^=message-content-id]").length > 0 ? "ok" : "missing"'

Write-Host "=== Step 5: 等待回复生成 ==="
try {
    Wait-Until 'document.querySelector("button[aria-label*=停止]") ? "busy" : "ready"' "ready" -TimeoutSeconds 120
} catch {
    Write-Host "  Stop button 检测超时，尝试 body text 长度判断..."
    $bodyLen = Assert-Eval "document.body.innerText.length"
    Write-Host "  Body text length: $bodyLen"
}

Write-Host "=== Step 6: 提取回复 ==="
# 使用 JSON.stringify 包裹，确保中文正确编码
$response = Assert-Eval "JSON.stringify((function(){var e=document.querySelectorAll('[id^=message-content-id]');if(!e.length)return'no response';var t=e[e.length-1];return t.innerText})())"
Write-Host $response

Write-Host "=== 清理: 关闭当前 Gemini 标签页 ==="
try {
    opencli browser gemini close 2>$null
} catch {
    Write-Host "  (清理跳过)"
}

Write-Host "=== 完成 ==="