# OpenViking 记忆系统使用手册

> 本手册取代旧自托管记忆方案的手册（旧方案已于 2026-12 移除）。
> 团队协作进阶方案见子模块文档 `OpenViking/docs/trae-openviking-team-best-practices.md`，
> 官方文档见 `OpenViking/docs/`（含 `docs/openviking.ai` 在线版）。

## 1. 概览

OpenViking 是面向 AI Agent 的上下文数据库，为本仓库开发流程提供长期记忆：

| 能力 | 说明 |
|---|---|
| 文件系统式记忆 | 知识/记忆/技能统一为 `viking://` URI 目录树，可按项目/子树划定检索范围 |
| 分层召回 | L0 目录摘要 → L1 概览 → L2 全文，先读摘要再决定是否读全文 |
| 语义检索 | `search`（按会话上下文规划检索）与 `find`（直接查询目录） |
| 记忆沉淀 | `remember` 保存持久事实/决策/偏好；`write` 写入文档类内容 |
| 会话归档 | 插件自动捕获对话并在会话结束时提交归档（Markdown 可读可查），取代旧方案的逐字留痕机制 |
| 团队共享 | 项目记忆池 + ACL 权限树，检索结果天然按账号权限过滤 |
| Web Studio | 自托管 Web 界面浏览记忆与会话（取代旧方案控制台） |

## 2. 部署（服务端）

前置：Docker + Docker Compose。服务端定义在子模块 `OpenViking/`（docker-compose.yml，默认端口 **1933**）。

```bash
# 一键安装本仓库封装脚本
./scripts/install-all.sh            # Linux/macOS
.\scripts\install-all.ps1           # Windows（跳过服务：--skip-openviking / -SkipOpenViking）

# 或手动
cd OpenViking && docker compose up -d
curl http://localhost:1933/health   # 健康检查
```

服务端配置 `~/.openviking/ov.conf`：认证模式 `api_key`（开源单机部署默认）、
LLM/Embedding provider、`idle_backend` 等，详见 `OpenViking/docs/en/guides/03-deployment.md`
与团队方案文档 §部署检查。

## 3. 凭证与项目绑定（客户端）

| 位置 | 内容 | 是否入库 |
|---|---|---|
| `~/.openviking/ovcli.conf` | `url`、`api_key`、可选 `account`/`user` | 否（用户级） |
| `.openviking/config.json`（仓库根，可选） | `{"version":1,"peer":{"id":"<project>"}}` 项目上下文 | 是（不含密钥） |

- 记忆默认归档到由 **git 仓库派生的 workspace peer** 下，同一项目的所有成员共享同一记忆空间。
- 非仓库目录想要独立记忆池时，在其根目录放置 `.openviking/config.json` 指定 peer id。
- **仓库内不再保存任何 api_key**（旧凭证文件机制已废弃）。

## 4. IDE / Agent 接入

推荐统一使用官方安装器（自动装插件 + 写 `ovcli.conf`，可重复执行）：

```bash
# macOS / Linux
curl -fsSL https://openviking.ai/install | bash

# Windows PowerShell (Beta)
irm https://openviking.ai/install.ps1 | iex
```

支持 Claude Code、CodeBuddy、Cursor、Codex、Trae、OpenCode 等；各端差异与手动
MCP 配置模板见 [docs/ide-config/ide-mcp-templates.md](../ide-config/ide-mcp-templates.md)。

接入后验证：

- Claude Code：`/mcp` 中 `openviking` 已连接；`/openviking-memory:ov` 查看状态。
- CodeBuddy：`codebuddy plugin list` 含 `openviking-memory@openviking`；新会话确认 MCP 已连接。
- 通用：告诉 Agent 一条测试偏好并正常结束会话，新会话中提问验证召回。

## 5. 日常使用

### 5.1 MCP 工具（Agent 自动/手动调用）

| 工具 | 用途 |
|---|---|
| `search` | 按查询语义检索记忆/资源（自动按 ACL 过滤） |
| `find` | 直接对指定 `viking://` 目录执行查询，如 `viking://resources/projects/<project>` |
| `read` | 读取 L2 全文（先 L0 摘要/L1 概览判断相关性） |
| `ls` | 列目录（支持 `--tags` 过滤） |
| `remember` | 保存持久事实/决策/偏好为记忆 |
| `write` | 写入文档/规范/纪要类内容到目录树 |
| `session_history` | 回看历史会话归档 |
| `add_resource` / `grep` / `tree` | 资源管理与精确检索 |

### 5.2 `ov` CLI

```bash
ov health                                          # 服务端健康
ov ls viking://resources/projects/<project>        # 浏览项目记忆池
ov find "<问题>" --uri viking://resources/projects/<project>/tech
ov read "viking://resources/projects/<project>/tech/<file>.md"
ov write "viking://resources/projects/<project>/tech/<file>.md" --content "…" --tags "project=<p>,type=decision"
ov export                                          # 导出/备份
```

### 5.3 记忆命名与标签规范

- 文件：小写连字符，`<类型>-<主题>[-<日期>].md`，如 `decision-cache-layer.md`。
- 标签：`project=<id>`、`type=decision|minutes|release|doc|lesson|api|deploy`、`role=<角色>`、`topic=<主题>`。

## 6. 团队共享与权限

- 项目记忆池 = `viking://resources/projects/<project>/` 目录树；角色目录（如 `tech/`、
  `team/`）按 ACL 授权，未授权内容在列表/检索结果中完全不出现。
- 账号体系、角色划分（Dev/Eng/PM/Sales）、目录授权命令详见
  `OpenViking/docs/trae-openviking-team-best-practices.md`。
- 管理员密钥（root）仅运维机持有，不入仓库、不入长期记忆。

## 7. 会话留痕（原生归档，取代旧逐字转录方案）

旧方案的"每轮对话逐字全镜像入库 + poster 脚本"已整体废弃，改为：

- 各 IDE 插件 hooks **自动捕获**对话轮次（消息/思考/工具调用）；
- 会话结束/压缩时**自动提交归档**为 Markdown 会话文件，任何端可通过
  `session_history` / `ov` / Web Studio 查阅；
- 仓库内不再保留任何转录直投脚本（旧 poster 脚本已删除）。

## 8. 故障排查

| 现象 | 解决 |
|---|---|
| 连接拒绝 | `curl http://localhost:1933/health` 确认服务运行；`docker compose ps` |
| 401 / 403 | 检查 `~/.openviking/ovcli.conf` 的 url/api_key；认证失败后 MCP 代理会重读配置 |
| 工具列表空 | 重启 IDE；确认 MCP URL 以 `/mcp` 结尾 |
| 检索为空 | 确认账号对目标目录有 ACL 权限；确认 project peer 绑定正确 |
| 插件不激活 | 设 `OPENVIKING_DEBUG=1`，查看 `~/.openviking/logs/` 下对应日志 |
| Windows 无官方安装器 | 安装器要求 macOS/Linux + Node 18+；Windows 用 WSL2，或按模板手动配置 MCP |

---

*文档更新: 2026-12-11（记忆方案迁移至 OpenViking）*