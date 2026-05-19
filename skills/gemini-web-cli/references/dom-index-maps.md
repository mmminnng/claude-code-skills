# Gemini Upload Flow — Verified Index Maps

Gemini's DOM indexes shift on every fresh page load. The only reliable way to find elements is `state` → read the text/aria-label of each indexed element.

## Index map (Run 1 — first fresh load)

| Action | ARIA label | Index |
|--------|-----------|-------|
| 上传和工具 (upload menu trigger) | `aria-label=上传和工具` | 199 |
| 上传文件 (file picker menu item) | `aria-label=上传文件. 文档、数据、代码文件` | 206 |
| file input (hidden) | `input[type=file]` | 216 (nodeId) |
| contenteditable input box | `aria-label=为 Gemini 输入提示` | 201 |
| 发送 button | `aria-label=发送` | 210 (gem-icon-button) |
| file attachment chip | `gem-attachment` | 199 |

## Index map (Run 2 — second fresh load, same session)

| Action | Index |
|--------|-------|
| 上传和工具 | 139 |
| 上传文件 | 146 |
| contenteditable input box (before file) | 136 |
| contenteditable input box (after file) | 141 |
| file attachment chip | 139 |
| 发送 button | 154 |

## Key observations

- Indexes shrink/expand with sidebar state, conversation history count, and A/B test variants.
- File attachment chip replaces the upload button slot at ~139-144 range.
- Sending a message shifts indexes by ~50 as conversation history renders.
- After response received, send button is replaced by a "停止回答" button (~222 range).
- Response text is inside `#message-content-id-r_<sessionId>` or `#model-response-message-contentr_<sessionId>`.

## Best practice

```powershell
# 1. Always state first
opencli browser gemini state

# 2. Find elements by scanning aria-label, not by assuming hardcoded indexes
# 3. After each mutation (click, file attach, fill), re-state to get current indexes
```
