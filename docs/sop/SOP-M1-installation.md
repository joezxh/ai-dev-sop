# SOP-M1: OpenViking 记忆系统安装配置指南

> **版本**: v3.0
> **最后更新**: 2026-12-11
> **变更说明**: 旧自托管记忆方案（2026-12 已移除），记忆系统统一迁移至 **OpenViking**
> （子模块 `OpenViking/`，Docker 部署，默认端口 1933）。
> 更早的双轨记忆系统（MemPalace / cbmem-team / codebase-memory-mcp）已于 2026-09 移除。

---

## 1. 概述

### 1.1 目标

完成 OpenViking 记忆系统的安装配置，使团队成员能够在 30 分钟内完成环境搭建。

### 1.2 系统组件

```
┌─────────────────────────────────────────────────────────────┐
│                    OpenViking 记忆系统                        │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│   AI IDE (CodeBuddy / Qoder / Cursor / Codex ...)            │
│            │  openviking-memory 插件 + MCP                    │
│            ▼                                                 │
│   ┌──────────────────────┐                                   │
│   │  OpenViking :1933    │                                   │
│   │  MCP 端点 /mcp       │                                   │
│   └──────────┬───────────┘                                   │
│              ▼                                               │
│   ┌──────────────────────┐    ┌──────────────────────┐      │
│   │ viking:// 目录树      │    │  Web Studio          │      │
│   │ 项目记忆池 + 会话归档  │    │ (自托管 Web 界面)     │      │
│   └──────────────────────┘    └──────────────────────┘      │
└─────────────────────────────────────────────────────────────┘
```

### 1.3 前置条件

- Docker & Docker Compose
- 初始化 OpenViking 子模块：`git submodule update --init OpenViking`

---

## 2. 服务端安装

### 2.1 一键安装（推荐）

```bash
# Linux/macOS
./scripts/install-all.sh

# Windows
./scripts/install-all.ps1
```

> 该脚本仅负责 OpenViking 服务端的安装/启动（:1933）；
> IDE 接入（插件 + MCP + 凭证）使用 OpenViking 官方安装器，见 §4。

### 2.2 手动部署

```bash
# 1. 进入子模块目录
cd OpenViking

# 2. 启动服务（默认端口 1933）
docker compose up -d

# 3. 验证
curl -s http://localhost:1933/health > /dev/null && echo "OpenViking OK"
```

### 2.3 关键配置项（服务端 `~/.openviking/ov.conf`）

| 配置 | 说明 | 备注 |
|------|------|------|
| 认证模式 | `api_key` | 开源单机部署默认 |
| LLM / Embedding provider | 服务端使用的模型服务 | 按部署环境配置 |
| `idle_backend` | 空闲后端策略 | 详见官方部署文档 |

详见 `OpenViking/docs/en/guides/03-deployment.md`。

### 2.4 记忆组织

| 位置 | 用途 | 说明 |
|------|------|------|
| `viking://resources/projects/<project>/` | 项目记忆池 | 同一项目成员共享，按 ACL 授权（`tech/`、`team/`、`public/` 等目录） |
| `viking://user/{id}/memories` | 个人记忆 | 按账号强隔离，其他成员不可见 |
| 会话归档 | 会话留痕 | 插件在会话结束时自动提交，Markdown 可读可查 |

---

## 3. 凭证与项目绑定

```text
1. 客户端凭证写入 ~/.openviking/ovcli.conf（用户级，不入库）：
   url / api_key / 可选 account
2. api_key 由服务端管理员分发（账号体系：Root / Admin / User 三级角色，
   服务端管理；root 密钥仅运维机持有）
3. 项目绑定由 workspace peer 机制自动派生（按 git 仓库）；
   非仓库目录想要独立记忆池，在其根放置 .openviking/config.json：
   {"version":1,"peer":{"id":"<project>"}}（仅 peer id，不含密钥，可入库）
4. 仓库内不再保存任何 api_key（旧凭证文件机制已废弃）
```

---

## 4. 客户端（IDE）接入

推荐使用 OpenViking 官方安装器（自动装插件 + 写 `ovcli.conf`，可重复执行升级）：

```bash
# macOS / Linux
curl -fsSL https://openviking.ai/install | bash

# Windows PowerShell (Beta)
irm https://openviking.ai/install.ps1 | iex
```

配置模板全集见 [docs/ide-config/ide-mcp-templates.md](../ide-config/ide-mcp-templates.md)，速览：

| IDE | 接入方式 |
|-----|----------|
| CodeBuddy | 官方安装器装 `openviking-memory` 插件；`codebuddy plugin list` 含 `openviking-memory@openviking` |
| Claude Code | 官方安装器插件；或 `claude mcp add --transport http openviking http://127.0.0.1:1933/mcp` |
| Cursor | 官方安装器；或 `~/.cursor/mcp.json` HTTP MCP 配置 |
| Codex | 官方安装器（插件 + hooks）；见 `OpenViking/docs/en/agent-integrations/04-codex.md` |
| Qoder / Trae 等 | 手动 HTTP MCP 配置（端点以 `/mcp` 结尾） |

示例（Cursor 手动 MCP）：

```json
{
  "mcpServers": {
    "openviking": {
      "type": "http",
      "url": "http://127.0.0.1:1933/mcp",
      "headers": { "Authorization": "Bearer <你的api_key>" }
    }
  }
}
```

---

## 5. 验证清单

### 5.1 服务端

| 检查项 | 命令 | 期望结果 |
|--------|------|----------|
| 服务健康 | `curl -s http://localhost:1933/health` | 返回健康状态 |
| Web Studio | 浏览器打开自托管 Web Studio | 页面正常 |
| 容器状态 | `docker compose -f OpenViking/docker-compose.yml ps` | 全部运行中 |

### 5.2 IDE 端

| 检查项 | 命令/操作 | 期望结果 |
|--------|------|----------|
| MCP 连接 | IDE 重启后查看 MCP 面板 | `openviking` 显示在线（绿色） |
| 工具列表 | 调用工具列表 | 出现 `search` / `find` / `read` / `remember` / `write` 等 |
| 语义搜索 | `search("冒烟测试")` | 返回结果或空列表（非报错） |
| 写入回读 | `remember` 写入测试偏好 → 新会话提问 | 能召回刚写入的内容 |
| 会话归档 | 正常结束会话后 `session_history` | 能查看到该会话归档 |

### 5.3 项目记忆池验证

```text
带 ACL 权限的成员 A remember 写入 → 成员 B find(uri="viking://resources/projects/<project>") 可检索到；
无权限成员检索时该目录内容完全不出现（ACL 过滤）
```

---

## 6. 故障排查

| 现象 | 原因 | 解决 |
|------|------|------|
| 连接拒绝 | OpenViking 服务未启动 | `docker compose up -d`；`curl http://localhost:1933/health` 确认 |
| 401 / 403 | api_key 无效/未传 | 检查 `~/.openviking/ovcli.conf` 的 url/api_key；确认 Bearer 头格式 |
| 工具列表空 | URL 少 `/mcp` 或未重启 IDE | 使用 `http://127.0.0.1:1933/mcp`；重启 IDE |
| 检索为空 | ACL 无权限 / peer 绑定错误 | 确认账号对目标目录有权限；确认项目 peer 绑定 |
| 插件不激活 | 日志未开启 | 设 `OPENVIKING_DEBUG=1`，查看 `~/.openviking/logs/` 下对应日志 |

更多排障见 [quick-ref/openviking-manual.md §8](../quick-ref/openviking-manual.md)。

---

## 7. 历史版本说明

旧自托管记忆方案（deploy 目录 docker compose、API :8888 / MCP :8080 /
Dashboard :3001、仓库级凭证配置文件）已于 2026-12 移除。
更早的双轨记忆系统安装流程（MemPalace Docker 部署、cbmem-team 编译/systemd/MySQL 后端、
codebase-memory-mcp 二进制安装、JWT Token 分发）已随 `tools/` 目录移除。
历史文档见 git 历史（`git log -- tools/`）与 `docs/superpowers/specs/` 归档设计文档。