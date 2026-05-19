# Gemini Web CLI — 通用 Guard 函数
# 一键脚本和逐步流程均可引用: . "$PSScriptRoot\guards.ps1"

function Assert-Eval {
    param(
        [string]$JsCode
    )
    $raw = opencli browser gemini eval $JsCode
    if ($LASTEXITCODE -ne 0) {
        throw "eval 执行失败 (exit=$LASTEXITCODE): $raw"
    }
    # 取最后一行非空输出作为结果（过滤 opencli 格式噪声）
    $lines = $raw -split "`n" | Where-Object { $_ -match '\S' }
    if (-not $lines) { return "" }
    return ($lines | Select-Object -Last 1).Trim()
}

function Assert-Click {
    param(
        [string]$Name,                    # 语义选择器 --name 值
        [string]$PostCheckJs = "",        # 点击后验证的 JS（返回 "ok" 或 "missing"）
        [int]$MaxRetry = 3,
        [int]$RetryDelaySeconds = 2
    )
    for ($attempt = 1; $attempt -le $MaxRetry; $attempt++) {
        Write-Host "  Assert-Click: $Name (attempt $attempt/$MaxRetry)"
        
        # 验证按钮存在
        $btnCheck = Assert-Eval "document.querySelector('button[aria-label*=\`"$Name\`"]') ? 'ok' : 'missing'"
        if ($btnCheck -ne "ok") {
            Write-Host "  WARNING: 按钮 '$Name' 未找到，等 ${RetryDelaySeconds}s 重试..."
            Start-Sleep -Seconds $RetryDelaySeconds
            continue
        }
        
        # 执行点击
        $result = opencli browser gemini click --name $Name
        if ($LASTEXITCODE -ne 0) {
            Write-Host "  WARNING: click 失败，重试..."
            Start-Sleep -Seconds $RetryDelaySeconds
            continue
        }
        
        # 等待 UI 响应
        Start-Sleep -Seconds 1
        
        # 执行 post-check
        if ($PostCheckJs) {
            $checkResult = Assert-Eval $PostCheckJs
            if ($checkResult -ne "ok") {
                Write-Host "  WARNING: PostCheck 失败 (got: '$checkResult')，重试..."
                Start-Sleep -Seconds $RetryDelaySeconds
                continue
            }
        }
        
        Write-Host "  Assert-Click: $Name OK"
        return $true
    }
    throw "Assert-Click '$Name' 失败 ($MaxRetry 次重试用尽)"
}

function Wait-Until {
    param(
        [string]$CheckJs,                # 检查条件 JS
        [string]$Expected,               # 期望返回值
        [int]$TimeoutSeconds = 120,
        [int]$IntervalSeconds = 5
    )
    $elapsed = 0
    while ($elapsed -lt $TimeoutSeconds) {
        Start-Sleep -Seconds $IntervalSeconds
        $elapsed += $IntervalSeconds
        
        $actual = Assert-Eval $CheckJs
        if ($actual -eq $Expected) {
            Write-Host "  Wait-Until: 条件满足（耗时 ${elapsed}s）"
            return $true
        }
        
        if ($elapsed % 15 -eq 0) {
            Write-Host "  Wait-Until: 等待中... ${elapsed}s (got: '$actual', expected: '$Expected')"
        }
    }
    throw "Wait-Until 超时（${TimeoutSeconds}s），期望 '$Expected'"
}