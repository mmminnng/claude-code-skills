# Claude Code Skills

日常开发中积累的 Claude Code 技能集合。

## 使用方式

```bash
# 克隆到本地
git clone https://github.com/mmminnng/claude-code-skills.git

# 将需要的 skill 复制到你的项目
cp -r skills/<skill-name> /path/to/your/project/.claude/skills/
```

或者将本仓库添加为 git submodule：

```bash
git submodule add https://github.com/mmminnng/claude-code-skills.git .claude/skills
```

## Skills

### software-architect

软件架构设计辅助。从需求澄清到方案输出的全流程架构设计，覆盖：

- 需求澄清与约束识别
- 架构风格选择（单体/微服务/事件驱动等）
- 组件设计与技术选型对比
- 权衡分析（性能 vs 成本、一致性 vs 可用性等）
- 非功能性需求方案（ISO 25010）
- 风险识别与演进路径
- 架构决策记录（ADR）

在项目目录中用 `/software-architect` 触发，或让 Claude 在遇到架构设计相关问题时自动使用。
