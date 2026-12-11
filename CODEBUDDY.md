<!-- openviking:rules:begin -->

# 通过 OpenViking 的项目记忆（CodeBuddy）

本项目使用 **OpenViking** 作为长期记忆系统（团队私有化部署，Docker，默认
`http://127.0.0.1:1933`），通过 `openviking-memory` 插件（hooks 自动召回/捕获 +
内置 `openviking` MCP）访问。下列规则让 Agent **在每轮会话中自动**加载与保存记忆。

> 连接与凭证以 `~/.openviking/ovcli.conf`（`url` / `api_key` / `account`）为准，
> **切勿在仓库内硬编码或保存任何密钥**。项目绑定由 workspace peer 机制自动完成
> （按 git 仓库派生）；非仓库目录可在其根放置 `.openviking/config.json`
> （`{"version":1,"peer":{"id":"<project>"}}`，不含密钥，可入库）。

## 1. 加载记忆（自动 + 主动检索）

- **自动召回**：插件的 `SessionStart` / `UserPromptSubmit` hooks 在会话开始与每次
  请求前自动注入相关上下文（记忆/资源/技能），无需手动操作。
- **主动检索**：任务较具体时，用 MCP 定向检索项目记忆池并给用户 2–3 行召回摘要
  （例如："已加载本工程记忆 12 条：涉及人员 A/B，关键决策 X"）：
  - `search(query=<关键词>)` —— 语义检索；
  - `find(query=..., uri="viking://resources/projects/<project>")` —— 限定项目目录树检索；
  - `read(uri=...)` —— 读取 L2 全文（先看 L0 摘要/L1 概览再读全文）。

请主动执行，不要等待用户询问。

## 2. 保存记忆（自动捕获 + 主动沉淀）

- **自动捕获**：插件捕获对话轮次，会话正常结束（TUI `SessionEnd`）或压缩
  （`PreCompact`）时自动提交归档（session 以 `cb-<session id>` 存储，Markdown
  可读可查，可用 `session_history` 回看）。**不再需要任何逐字转录脚本或每轮
  手工入库动作**——原生 session 归档即会话留痕的权威通道。
  注意：headless（`-p`）会话在每次 `Stop` 捕获但无会话结束提交。
- **主动沉淀**：当用户透露关于某人、项目或团队的**持久**事实、决策、偏好或约束时，
  用 `remember` 保存；团队共享文档/规范类内容用 `write` 写入项目资源树
  （如 `viking://resources/projects/<project>/tech/`）。规则：
  - 相关的多个事实合理合并成一条记忆，避免逐句刷屏式存储；
  - 不保存临时性任务状态；
  - 记忆带上标签（如 `project=<id>,type=decision`）便于后续按目录/标签检索。

## 3. 团队共享与权限

- 项目记忆池 = `viking://resources/projects/<project>/` 目录树，按 **ACL** 授权：
  检索结果天然只含当前账号有权限的内容，未授权项目完全不出现。
- 角色/账号/目录授权由服务端管理（见 `OpenViking/docs/trae-openviking-team-best-practices.md`），
  仓库内不保存人员凭证映射。
- 命名规范：文件小写连字符，`<类型>-<主题>[-<日期>].md`。

## 4. 同步与降级

- 会话开始时自动召回（步骤 1），持久事实出现时推送（步骤 2）；追加式存储，无冲突。
- 仅当用户明确要求时删除记忆。
- 如果 OpenViking 服务不可达或 `ovcli.conf` 缺失，请告知用户并停止——**不要臆造记忆**。

## 5. 配置面与参考

| 位置 | 声明内容 |
|---|---|
| `~/.openviking/ovcli.conf` | 服务 `url`、`api_key`、`account`（用户级，不入库） |
| `.openviking/config.json`（可选） | 仓库级项目上下文（peer id，不含密钥） |
| CodeBuddy 插件配置 | `openviking-memory@openviking` 插件与 `openviking` MCP（见 `docs/ide-config/ide-mcp-templates.md`） |

- 使用手册：`docs/quick-ref/openviking-manual.md`
- CodeBuddy 接入：`OpenViking/docs/en/agent-integrations/20-codebuddy.md`
- 团队协作方案：`OpenViking/docs/trae-openviking-team-best-practices.md`
- 故障排查：设 `OPENVIKING_DEBUG=1` 后查看 `~/.openviking/logs/` 下对应日志。

<!-- openviking:rules:end -->