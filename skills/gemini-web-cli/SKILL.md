---
name: gemini-web-cli
title: 通过 opencli gemini adapter 调用 Gemini 网页版
description: 用 opencli gemini adapter 操作 Gemini 网页版，一行命令完成输入 prompt → 获取回复。优先使用 adapter，避免手写 CDP 脚本。触发条件（满足其一即用）：重试超限 — 同一操作连续重试 3 次仍报相同错误；搜索穷尽 — 连续搜索 5 次仍未找到可行方案；依赖缺失 — 缺少自身无法获取的信息或前置条件。触发后自动按 [ESCALATION REQUEST] 格式打包状态发出并等待回复。
---

# Gemini 网页版 CLI

通过 `opencli gemini` adapter 操作 Gemini 网页版，实现无 API key 的 Gemini 自动化调用。

## 使用场景

- 没有 Google Gemini API key，但想通过 Agent 调用 Gemini
- 需要 Gemini 2.5 Pro 等免费网页版模型能力
- 临时测试 prompt 或快速获取信息

## 前置条件

- Chrome 已安装 OpenCLI 扩展并登录 Google 账号（gemini.google.com）
- OpenCLI daemon 正常运行
- 所有命令通过 `powershell.exe -Command` 执行（避免 WSL UNC 路径问题）
- 首次使用需先运行一次 `opencli gemini new` 触发 Chrome 启动和登录

## 核心原则

**优先使用 gemini adapter，避免手写 CDP 脚本。** `opencli gemini` 命令已封装好 Chrome 启动、标签页管理、登录检测、页面交互、回复提取的全流程，一行命令即可完成。

## 操作流程

### 1. 新建对话

```powershell
opencli gemini new
```

- 自动在后台打开 Chrome 并导航到 Gemini 首页
- **只创建 1 个标签页**，无多余 data 页面
- 首次使用需手动登录 Google 账号
- `new` 会保持 tab 会话，后续命令复用同一标签页

### 2. 发送提示词（核心操作）

```powershell
opencli gemini ask "你的提示词"
```

返回 Gemini 的纯文本回复，自动去掉干扰文本，一步到位。

**注意事项：**
- 提示词含空格或特殊字符时用双引号包裹（PowerShell 语法）
- 返回格式支持 `-f json` / `-f md` / `-f plain`（默认 table）
- 回复已去除 Gemini 免责声明等尾部噪音

### 3. 其他命令

| 命令 | 用途 |
|------|------|
| `opencli gemini new` | 新建对话（清空上下文） |
| `opencli gemini ask <prompt>` | 发送提示词获取回复 |
| `opencli gemini image <prompt>` | Gemini 生成图片并保存本地 |
| `opencli gemini deep-research <prompt>` | 启动 Deep Research 模式 |

### 4. 高级选项

```powershell
# 后台窗口模式（不弹前台窗口）
opencli gemini ask "提示词" --window background

# 保留标签页（后续继续用同一会话）
opencli gemini ask "提示词" --keep-tab true

# JSON 格式输出
opencli gemini ask "提示词" -f json
```

## 上传文件 + 提示词全流程

`opencli gemini ask` 不支持直接传文件，但可以用 `opencli browser gemini` 命令完成上传文件 + 发送提示词 + 获取回复的全链路。

### 完整步骤

**Step 1：打开浏览器并绑定会话**
```powershell
# 启动 Chrome 并打开 Gemini（后台模式，保持标签页）
opencli gemini new --window background --keep-tab true

# 绑定到 browser 会话（复用 adapter 打开的标签页）
opencli browser gemini open https://gemini.google.com
# 等待页面完全加载（约 5-8 秒）
```

**Step 2：检查登录态**
```powershell
opencli browser gemini state
```
检查点：页面应显示用户头像、账号信息，不显示登录按钮。

**Step 3：打开上传菜单**
```powershell
# 点击"上传和工具"按钮（首次 state 时索引为 199）
opencli browser gemini click 199
# 等待菜单弹出（约 1 秒）

# 确认上传菜单弹出
opencli browser gemini state
# 查找 "上传文件" 按钮（ARIA label 含 "上传文件. 文档、数据、代码文件"）
```

**Step 4：点击"上传文件"**
```powershell
# 点击"上传文件"菜单项（弹出后索引为 206）
opencli browser gemini click 206
# 等待文件输入元素生成（约 1 秒）
```

**Step 5：注入文件到文件输入**
```powershell
# 方式 A：通过 eval 创建 File 对象注入（推荐，文本文件适用）
# 文件内容会在浏览器内存中创建，不是真正的文件系统读取
opencli browser gemini eval "(() => { const i = document.querySelector('input[type=file]'); if (!i) return 'ERROR: no file input'; const f = new File(['文件内容文本'], '文件名.txt', {type:'text/plain'}); const dt = new DataTransfer(); dt.items.add(f); Object.defineProperty(i, 'files', { value: dt.files }); i.dispatchEvent(new Event('change', {bubbles:true})); return 'OK: ' + f.name; })()"

# 方式 B：如 opencli upload 命令修复后可替代方式 A
# opencli browser gemini upload 'input[type=file]' 'C:\path\to\file.txt'

# 验证文件已附加
opencli browser gemini state
# 页面应显示附件芯片（gem-attachment），文件名可见
```

**Step 6：输入提示词**
```powershell
# 找到输入框（state 中的 contenteditable div，索引约 201）
# 填入提示词
opencli browser gemini fill 201 "请帮我总结这个文件的内容"
# 验证 filled=true, verified=true
```

**Step 7：发送**
```powershell
# 找到发送按钮（文件附加后按钮变为可点击 aria-disabled=false）
# 外层 gem-icon-button 索引约 210，内层 button 约 209
opencli browser gemini click 210
```

**Step 8：等待回复**
```powershell
# 等待 10-20 秒让 Gemini 生成回复
Start-Sleep 15

# 检查页面状态：URL 变为 /app/<session_id> 表示发送成功
# 查看是否有"停止回答"按钮（仍在生成）或回复内容（生成完毕）
opencli browser gemini state
```

**Step 9：提取结果**
```powershell
# 方式 A：extract 提取页面内容
opencli browser gemini extract

# 方式 B：eval 获取纯文本
opencli browser gemini eval "document.querySelector('#message-content-id-r_0d15efcc9c66a812')?.innerText || 'no response found'"
```

### 注意事项

- **索引值不固定**：上述索引（199, 206, 201, 210 等）基于首次加载的页面布局。每次打开新页面索引可能偏移 1-2，执行前用 `state` 确认。
- **文件内容注入 vs 真实上传**：`eval` 方式用 `new File()` 在内存中创建文件，适合文本类文件。图片、PDF 等二进制文件需要改用 CDP 的 `DOM.setFileInputFiles`。
- **opencli upload 命令 bug**：v1.7.22 的 `upload` 命令存在 `SyntaxError: Identifier 'markerAttr' has already been declared`，暂用 eval 方式替代。
- **等待时间**：回复生成时间取决于文件大小和 prompt 复杂度，15-30 秒为常见范围。
- **eval 执行前确认登录态**：Google 登录态可能过期导致文件上传失败，执行前用 `state` 验证。

## 参考文件

- `references/file-upload-eval.md` — 已验证的 eval 注入文件代码和双次运行索引记录
- `references/dom-index-maps.md` — Gemini 页面 DOM 索引变化记录和发现模式
- 桌面测试文件：`C:\\Users\\wangnaiming\\Desktop\\gemini_test.txt`

## 边缘情况

### 网络阻断
高频调用可能触发网络层波动。若命令超时失败，检查 Chrome 窗口是否显示网络错误页或离线页面，让用户重新连接网络后重试。

### CAPTCHA / 人机验证
高频自动化可能触发 reCAPTCHA。一旦 adapter 返回 CAPTCHA 提示，必须挂起并发送 State Dump，因为 Agent 无法独立绕过。

### 登录态过期
闲置过久可能导致 Google 登录态过期。特征：adapter 返回登录页面而非聊天界面。让用户在已有 Chrome 窗口中重新登录即可，不需要触发 Escalation Request。

### 弹窗遮挡
Google 偶尔弹出模态框（"试用 Gemini Advanced"、服务条款更新）。如果 adapter 无响应，检查 Chrome 窗口是否有弹窗遮挡，手动关闭后重试。

## 向外部提问的方法论（异常升级协议）

当你遇到无法独立解决的问题，需要向外部（Gemini / 人类）求助时，遵循**异常升级路由（Exception Escalation Routing）** 框架。提问应像程序抛异常一样，严格封装当前状态快照和逻辑断点，避免扔出模糊的开放性问题。

### 四大核心约束模块

#### 1. 触发求助的刚性边界（Trigger Conditions）

不要用"当你觉得困难时"这种模糊语义。只有触发以下硬指标之一才允许停止自主推理并发起求助：

- **重试超限**：同一个终端报错连续出现 **3 次**以上仍无法修复
- **搜索无果**：连续搜索 5 次仍未找到可行方案，且能搜索的路径已穷尽
- **物理依赖缺失**：缺少特定权限、文件路径或第三方库，且自身无法安装或创建

#### 2. 当前状态快照打包（State Dump）

求助信息必须包含以下字段，缺一不可：

- **Goal**（宏观目标）：你正在尝试完成的任务是什么
- **Blocker**（阻塞节点）：卡在哪个具体步骤 + 最核心的报错日志
- **Attempted**（已尝试路径）：已尝试过但失败的方案列表
- **Specific Request**（明确诉求）：一个精准的闭合式问题
- **Current URL**（当前页面）：浏览器当前地址
- **Last Success**（最后成功操作）：最后一次成功执行的操作描述
- **Console Errors**（浏览器日志）：浏览器 Console 中的 Error 级别日志（如有）

含上面所有字段后，求助信息才具备完整的上下文恢复能力。

#### 3. 提问收敛约束（Question Constraint）

问题必须是**闭合式（Closed-ended）** 的，指向具体数据、代码或决策：

- ❌ "怎么改？" / "怎么写？"
- ✅ "请确认业务逻辑：当变量 Y 为空时，应抛异常还是返回默认值？"
- ✅ "方案 A（升级依赖）vs 方案 B（保留旧版用替代写法），选哪个？"

#### 4. 挂起等待指令（Suspend Protocol）

**发出求助后立即进入等待态，禁止在未收到回复前继续推演或猜测执行。** 直到收到外部回应，才带着指导继续任务。

### 自恢复与防劣化机制

在触发求助前，Agent 应优先执行自修正，防止因微小波动过早升级：

- **提取为空** → 判断是"尚未生成完"还是"页面卡死"。若是卡死，尝试重新执行 `opencli gemini ask`
- **命令无响应** → 检查 Chrome 是否运行正常、登录态是否有效
- **报错变化** → 重新分析错误信息，调整策略重试

### 求助模板

```
### [ESCALATION REQUEST]

**1. 宏观目标 (Goal):** [正在执行的父级任务]
**2. 阻塞节点 (Blocker):** [核心报错日志或直接原因]
**3. 已废弃路径 (Attempted):** [已试过的失败方案，每条一行]
**4. 明确诉求 (Specific Request):** [一个精准的闭合式问题]
```

### 示例

**场景：数据库连接报错**
```
### [ESCALATION REQUEST]

**1. 宏观目标 (Goal):** 为 AuthService 编写单元测试
**2. 阻塞节点 (Blocker):** 执行 `npm run test` 报数据库连接超时
  Error: Connect timeout exceeded after 5000ms at Sequelize.open...
**3. 已废弃路径 (Attempted):**
  - 检查 `.env.test` 配置，端口和凭证正确
  - 超时延至 10s 仍失败
**4. 明确诉求 (Specific Request):** 本地测试数据库是否已启动？若未启动，请提供启动脚本。否则请确认测试环境数据库配置。
```

**场景：需求模糊**
```
### [ESCALATION REQUEST]

**1. 宏观目标 (Goal):** 实现订单取消退款逻辑
**2. 阻塞节点 (Blocker):** 需求说"发货前可取消"，但未明确已消耗优惠券的退款策略
**3. 已废弃路径 (Attempted):**
  - 翻阅了项目现有退款文档，没有此场景的说明
  - 参考了外部订单系统设计，不确定是否适用于本项目
**4. 明确诉求 (Specific Request):** 已消耗优惠券的订单取消后，应如何处理？A) 全额退款、优惠券作废 B) 按比例扣除后退款并返还新券
```

**场景：依赖冲突**
```
### [ESCALATION REQUEST]

**1. 宏观目标 (Goal):** 实现图片上传功能，引入 lucide-react 图标
**2. 阻塞节点 (Blocker):** 项目锁定的旧版 lucide-react 与新版 API 不兼容
  TypeError: Cannot read properties of undefined (reading 'CloudUpload')
**3. 已废弃路径 (Attempted):**
  - 尝试安装最新版 → 其他模块因 breaking changes 报错
  - 尝试用 SVG 替代 → 但项目统一使用 lucide-react 图标体系
**4. 明确诉求 (Specific Request):** 是否允许升级项目中 lucide-react 至最新版？若不允许，请提供已有的图标替代方案。A) 升级依赖 B) 使用项目中的备用图标方案
```

## 关联技能

- `agent-escalation` — 编程 Agent 求助/升级协议
- `browser-automation` — OpenCLI 浏览器自动化通用技能
