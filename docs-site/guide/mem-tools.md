# 记忆系统工具速查表（OpenViking）

> **版本**: v2.3
> **最后更新**: 2026-12-11
> **变更说明**: 记忆系统迁移至 OpenViking（统一端口 1933，MCP 服务名 `openviking`）；收录《OpenViking 使用手册》（见 [openviking-manual.md](./openviking-manual.md)）。

---

## 1. 连接与凭证

| 配置项 | 位置 | 内容 |
|--------|------|------|
| MCP 连接 | `~/.codebuddy/mcp.json` → `openviking` | `http://127.0.0.1:1933/mcp`（Streamable HTTP） |
| 客户端凭证 | `~/.openviking/ovcli.conf`（用户级，不入库） | `url` / `api_key` / 可选 `account` / `user` |
| 项目绑定 | 仓库根 `.openviking/config.json`（入库） | `{"version":1,"peer":{"id":"<project>"}}`，仅 peer id |
| 服务部署 | OpenViking 子模块 `docker compose` | 统一端口 1933（API / MCP / Web Studio） |
| 项目记忆池 | `viking://resources/projects/<project>/` | 由 git 仓库派生 peer，团队共享，按 ACL 过滤 |
| 管理入口 | OpenViking Web Studio（`http://localhost:1933`）或 `ov` CLI | 浏览记忆/会话归档 |

完整接入手册见 [openviking-manual.md](./openviking-manual.md)。

---

## 2. MCP 工具速查（openviking）

### 2.1 读取工具

| 工具 | 关键参数 | 说明 | 示例 |
|------|----------|------|------|
| `search` | `query` | 语义检索（按 ACL 过滤，分层召回） | `search("支付网关决策")` |
| `find` | `uri` / 查询 | 直接查询目录（如项目记忆池） | `find("viking://resources/projects/ai-dev-sop")` |
| `read` | `uri`, `abstract` | 读取 L2 全文（`abstract=true` 仅摘要） | `read("viking://resources/.../x.md")` |
| `ls` | `uri`, `tags` | 列目录（支持标签过滤） | `ls("viking://resources/projects/ai-dev-sop")` |
| `session_history` | - | 回看历史会话归档 | - |
| `grep` / `tree` | - | 精确检索 / 目录树 | - |

### 2.2 写入工具

| 工具 | 关键参数 | 说明 |
|------|----------|------|
| `remember` | `content`, `tags` | 保存持久事实/决策/偏好为记忆 |
| `write` | `uri`, `content`, `tags` | 写入文档/规范/纪要类内容 |
| `add_resource` | - | 资源目录管理辅助 |

> **⚡ 会话留痕（OpenViking 插件原生 session 归档）**：插件自动捕获对话轮次，
> 会话结束/压缩时自动提交归档（Markdown 可读可查），通过 `session_history` /
> Web Studio 查阅；仓库内不再保留转录直投脚本。详见 openviking-manual §7。

### 2.3 标签约定

```json
{
  "project": "<project-id>",
  "type": "decision | minutes | release | doc | lesson | api | deploy",
  "role": "<角色>",
  "topic": "<主题>"
}
```

> 通过 `remember` / `write` 的 `tags` 参数携带；`ls` 支持按 `--tags` 过滤。

---

## 3. 验证

```text
1. curl http://localhost:1933/health                       # OpenViking 探针
2. MCP 面板 openviking 状态绿色
3. search("冒烟测试") → 有返回
4. Web Studio（http://localhost:1933）→ 可见项目记忆池与会话归档
```

---

## 4. Codebase 工具（Codebase Memory MCP，轨道 B）

> 与 OpenViking（轨道 A，团队记忆）互补：本节工具来自 `codebase-memory-mcp`
> （纯 C 代码智能引擎，AST 图谱 + Hybrid LSP），负责代码结构检索与分析。
> 安装见 [ready.md §1.7](./ready.md)。

### 4.1 索引工具 (P0-P1)

| 工具 | 参数 | 说明 | 示例 |
|------|------|------|------|
| `index_repository` | repo_path,mode | 索引仓库 | `index_repository --repo-path ./src --mode incremental` |
| `index_status` | project_id | 索引状态 | `index_status --project-id "xxx"` |
| `list_projects` | - | 列出项目 | `list_projects` |
| `delete_project` | project_id | 删除项目 | `delete_project --project-id "xxx"` |

### 4.2 查询工具 (P0-P2)

| 工具 | 参数 | 说明 | 示例 |
|------|------|------|------|
| `search_code` | query,scope | 代码搜索 | `search_code --query "pagination" --scope "**/*.java"` |
| `search_graph` | label,name | 搜索图谱 | `search_graph --label class --name "User"` |
| `trace_path` | target,depth | 追踪路径 | `trace_path --target "UserService" --depth 5` |
| `query_graph` | cypher,params | Cypher 查询 | `query_graph --cypher "MATCH (n)"` |
| `get_code_snippet` | file,line_range | 获取片段 | `get_code_snippet --file "a.java" --line-range "1-50"` |
| `get_graph_schema` | - | 获取 Schema | `get_graph_schema` |

### 4.3 分析工具 (P0-P2)

| 工具 | 参数 | 说明 | 示例 |
|------|------|------|------|
| `get_architecture` | scope | 架构分析 | `get_architecture --scope full` |
| `detect_changes` | git_diff | 变更检测 | `detect_changes --git-diff "$(git diff)"` |
| `manage_adr` | op,adr | ADR 管理 | `manage_adr --op create --adr '{...}'` |
| `ingest_traces` | trace_bundle | 导入追踪 | `ingest_traces --bundle ./traces.json` |
