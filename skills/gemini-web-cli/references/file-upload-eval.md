# 文件上传 eval 注入完整脚本

## 前置要求

1. 文件已复制到 ASCII 路径（无中文），例如 `D:\temp\report.md`
2. Chrome 视口宽度 >= 1000px
3. `opencli browser gemini` 已绑定到 Gemini 页面
4. 已点击"上传文件"菜单项，`input[type=file]` 元素存在

## 注入脚本（PS1 文件）

保存为 `inject_file.ps1`，通过 `pwsh -noprofile -File inject_file.ps1` 执行。

```powershell
$filePath = 'D:\temp\report.md'
$fileName = 'IDEA_REPORT.md'
$mimeType = 'text/markdown'

$bytes = [System.IO.File]::ReadAllBytes($filePath)
$base64 = [System.Convert]::ToBase64String($bytes)

# 使用 TextDecoder 替代废弃的 escape(atob())
$jsCode = @"
(() => {
  const i = document.querySelector('input[type=file]');
  if (!i) return 'ERROR: no file input found';

  const base64 = '$base64';
  const binaryStr = atob(base64);
  const bytes = new Uint8Array(binaryStr.length);
  for (let j = 0; j < binaryStr.length; j++) {
    bytes[j] = binaryStr.charCodeAt(j);
  }
  const decoded = new TextDecoder('utf-8').decode(bytes);

  const f = new File([decoded], '$fileName', { type: '$mimeType' });
  const dt = new DataTransfer();
  dt.items.add(f);
  Object.defineProperty(i, 'files', { value: dt.files });
  i.dispatchEvent(new Event('change', { bubbles: true }));
  return 'OK: ' + f.name + ' (' + decoded.length + ' chars)';
})()
"@

$result = opencli browser gemini eval $jsCode
Write-Host $result
```

## 验证

执行后检查：`opencli browser gemini state` 中应出现 `<gem-attachment>` 芯片，文件名正确。

## 备选：简化版（短文件，<10KB）

文件较短时可用简化版，但 `escape()` 已废弃（MDN 标记为 deprecated），仅作紧急回退：

```powershell
$jsCode = @"
(() => {
  const i = document.querySelector('input[type=file]');
  if (!i) return 'ERROR: no file input';
  const decoded = decodeURIComponent(escape(atob('$base64')));
  const f = new File([decoded], '$fileName', {type:'$mimeType'});
  const dt = new DataTransfer();
  dt.items.add(f);
  Object.defineProperty(i, 'files', {value:dt.files});
  i.dispatchEvent(new Event('change',{bubbles:true}));
  return 'OK: ' + f.name;
})()
"@
```

## 已知限制

- 仅支持文本文件（.md / .txt / .json / .csv 等）
- 图片、PDF 等二进制文件需用 CDP `DOM.setFileInputFiles`
- 文件过大（>1MB）可能导致 base64 字符串超出 PowerShell 变量长度限制