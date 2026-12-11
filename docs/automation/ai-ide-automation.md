# OpenViking 记忆系统 AI IDE 自动化配置

> **版本**: v3.0
> **适用阶段**: Phase 4 - AI IDE 自动化
> **变更说明**: 旧双轨工具（MemPalace / codebase-mem-mcp）与旧自托管记忆方案
> （2026-12 已移除）均已移除。自动化不再依赖 Cursor rules JSON 等工具路由配置，
> 统一改为 **Agent 规则文件**（CODEBUDDY.md 模式）+ **OpenViking 插件/MCP**
> （官方安装器一键接入），行为见根 `CODEBUDDY.md` 与
> [quick-ref/openviking-manual.md](../quick-ref/openviking-manual.md)。

---

## 1. 概述

### 1.1 目标

配置 AI IDE 自动调用 OpenViking 记忆工具，实现智能化的开发辅助体验。

### 1.2 自动化架构

```
┌──────────────────────────────────────────────────────┐
│              Agent 规则文件（自动注入）                  │
│   CODEBUDDY.md / AGENTS.md / CLAUDE.md / .qoder/rules │
├──────────────────────────────────────────────────────┤
│              触发行为                                   │
│   ① 会话开始 → 插件自动召回（hooks 注入上下文）          │
│   ② 任务相关 → search 语义检索（自动/手动）             │
│   ③ durable 事实 → remember 自动提交                  │
│   ④ 会话结束 → 原生会话归档自动提交                     │
├──────────────────────────────────────────────────────┤
│         openviking MCP（:1933/mcp）                    │
└──────────────────────────────────────────────────────┘
```

接入方式统一走官方安装器（自动装插件 + 写 `~/.openviking/ovcli.conf` 凭证）：

```bash
# macOS / Linux
curl -fsSL https://openviking.ai/install | bash

# Windows PowerShell (Beta)
irm https://openviking.ai/install.ps1 | iex
```

---

## 2. 规则设计原则

1. **上下文感知**: 根据用户问题上下文决定是否检索记忆
2. **先记忆后代码**: 先 `search` 获取团队约定，再分析代码实现
3. **渐进式**: 插件自动召回兜底，再按 `find`/`search` 精准检索（`target_uri`、`tags` 控制范围）
4. **显式降级**: 凭证缺失/服务不可达时告知用户并停止，不编造记忆

---

## 3. 意图 → 工具映射

| 用户意图（关键词） | 调用工具 | 参数示例 |
|--------------------|----------|----------|
| 搜索代码、找代码 | IDE 原生（`search_code`/LSP） | `--query "{text}" --scope "**/*"` |
| 搜索记忆、团队知识 | `search` | `query="{text}"` |
| 查文档、查规范 | `search` / `find` | `query="{text} 规范"`, `target_uri="viking://resources/projects/ai-dev-sop"` |
| 影响分析、变更分析 | git diff + `findReferences` | - |
| 性能、慢查询 / Bug、问题 | LSP 调用链 + `search` | 组合调用 |
| 记录、记住 | `remember` | `messages=[{role, content}]` |
| 加载上下文 / 项目记忆 | `search`（mode=context）/ `find` | `target_uri="viking://resources/projects/ai-dev-sop"` |
| 回看历史会话 | `session_history` | `action="search"/"read"/"overview"` |

---

## 4. 规则文件模板

各工具规则文件位置：

| 工具 | 文件 |
|------|------|
| CodeBuddy | 根 `CODEBUDDY.md`（本工程范本） |
| Codex / Qoder 等 | 根 `AGENTS.md` |
| Claude Code | `CLAUDE.md`（`@CODEBUDDY.md` 引用） |
| Cursor | `.cursor/rules/*.mdc` |
| Qoder IDE | `.qoder/rules/*.md` |

**最小可用规则模板**（新增工具时复制此骨架）：

```markdown
# Project Memory via OpenViking

本工程使用 OpenViking 作为长期记忆（MCP: openviking @ http://127.0.0.1:1933/mcp）。
凭证读 ~/.openviking/ovcli.conf（url / api_key / account），用户级保存、不入库、
不得硬编码；项目上下文由 git 仓库派生的 workspace peer 自动派生。

## 自动召回（插件 hooks 自动执行；无插件客户端首轮主动调用）
1. search(query=..., mode="context") 获取团队记忆与项目知识
2. 向用户汇报 2-3 行召回摘要

## 自动提交（durable 事实/决策/偏好）
remember(messages=[{"role": "user", "content": "<事实/决策/偏好原文>"}])
文档/规范类内容用 write 写入 viking://resources/projects/<project>/ 资源树，
标签规范：project=<id>、type=decision|lesson|doc|...、topic=<主题>。

## 会话留痕
插件自动捕获对话并在会话结束时提交归档（Markdown），
用 session_history 回看，无需手动提交。

## 降级
凭证缺失或服务不可达 → 告知用户并停止，不编造记忆。
```

---

## 5. 快捷指令（可选）

IDE 自定义指令与触发词示例（按各 IDE 的指令/快捷方式机制配置）：

| 指令 | 触发场景 | 自动调用 |
|------|----------|----------|
| `/understand` | 项目理解 | `search` + IDE 架构分析 |
| `/remember` | 知识沉淀 | `remember`（交互确认 type/topic 标签） |
| `/wake` | 加载上下文 | `search(mode="context")` / `find` 项目记忆池 |
| `/forget` | 删除记忆 | `search` → 用户确认 → `forget` |

---

## 6. 验证

| 场景 | 输入 | 预期调用 |
|------|------|----------|
| 项目理解 | "这个项目的架构是什么？" | `search` + IDE 分析 |
| 代码定位 | "UserService 在哪里？" | IDE 语义导航（LSP） |
| 历史借鉴 | "这个问题之前遇到过吗？" | `search` |
| 知识沉淀 | "帮我记住这个架构决策" | `remember`（type=decision） |
| 会话留痕 | 正常结束会话后查询 | `session_history` 可见该会话归档 |

自动化行为回归清单见 [verification/VERIFICATION-CHECKLIST.md](../verification/VERIFICATION-CHECKLIST.md)。