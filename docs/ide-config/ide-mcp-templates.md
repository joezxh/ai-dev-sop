# AI IDE 配置模板（OpenViking）

> 旧自托管记忆方案已于 2026-12 移除，记忆功能统一接入 **OpenViking**
> （Docker 部署，默认 `http://127.0.0.1:1933`，MCP 端点 `/mcp`）。
> 完整使用手册见 [quick-ref/openviking-manual.md](../quick-ref/openviking-manual.md)。

---

## 1. 通用前提

```bash
# 启动 OpenViking（端口 1933）
./scripts/install-all.sh        # 或 cd OpenViking && docker compose up -d
curl http://localhost:1933/health
```

- MCP 端点：`http://127.0.0.1:1933/mcp`（Streamable HTTP）
- 凭证：`~/.openviking/ovcli.conf`（`url` / `api_key` / `account`），**勿入仓库**
- 服务端 `api_key` 认证；`dev` 模式免认证但仅限回环绑定

## 2. 推荐方式：官方安装器（插件 + hooks 自动召回/捕获）

```bash
# macOS / Linux
curl -fsSL https://openviking.ai/install | bash

# Windows PowerShell (Beta)
irm https://openviking.ai/install.ps1 | iex
```

安装器支持选择 Claude Code / CodeBuddy / Cursor / Codex / Trae 等，自动写入
`ovcli.conf` 并安装 `openviking-memory` 插件（含自动召回、会话归档、MCP 代理）。
可重复执行以升级。

## 3. 手动 MCP 配置（无插件的纯 MCP 客户端）

### 3.1 通用（Cursor / Qoder / Trae / Claude Desktop 等）

**路径**：各 IDE 的 MCP 配置文件（如 `~/.cursor/mcp.json`）

```json
{
  "mcpServers": {
    "openviking": {
      "type": "http",
      "url": "http://127.0.0.1:1933/mcp",
      "headers": {
        "Authorization": "Bearer <你的api_key>"
      }
    }
  }
}
```

### 3.2 Claude Code

```bash
claude mcp add --transport http openviking \
  http://127.0.0.1:1933/mcp \
  --header "Authorization: Bearer <你的api_key>"
# 加 --scope user 使配置全局生效
```

> 需要自动召回/自动捕获时请改用官方安装器安装插件，
> 见 `OpenViking/docs/en/agent-integrations/02-claude-code.md`。

### 3.3 Codex

使用 Codex 插件（stdio MCP 代理 + 生命周期 hooks），见
`OpenViking/docs/en/agent-integrations/04-codex.md`；或官方安装器选择 Codex。

### 3.4 OpenCode

`~/.config/opencode/opencode.json`：

```json
{
  "mcp": {
    "openviking": {
      "type": "remote",
      "url": "http://127.0.0.1:1933/mcp",
      "enabled": true,
      "oauth": false,
      "headers": { "Authorization": "Bearer <你的api_key>" }
    }
  }
}
```

## 4. 托管服务（可选）

不想自托管时可使用 Volcengine / BytePlus 托管版：在安装器中选择
**OpenViking Managed Service** 并填入控制台创建的 API Key；或手动配置其 URL。

## 5. 验证

| 检查 | 方法 |
|------|------|
| 服务可达 | `curl http://localhost:1933/health` |
| MCP 连接 | IDE 中确认 `openviking` 服务已连接、工具列表非空 |
| 记忆往返 | 告诉 Agent 一条测试偏好 → 正常结束会话 → 新会话提问验证召回 |

## 6. 故障排查

| 现象 | 解决 |
|------|------|
| 连接拒绝 | `docker compose ps` 确认 openviking 服务运行；确认端口 1933 |
| 401 | 检查 `ovcli.conf` 中 api_key；确认 Bearer 前缀与空格 |
| 工具列表空 | 重启 IDE；确认 URL 以 `/mcp` 结尾 |
| 检索为空 | 确认账号 ACL 权限与 project peer 绑定 |
| 插件不激活 | `OPENVIKING_DEBUG=1` + 查看 `~/.openviking/logs/` |

---

*文档更新: 2026-12-11（记忆方案迁移至 OpenViking）*