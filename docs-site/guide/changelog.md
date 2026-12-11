# 更新日志

## v2.2.0（2026-12-11）

### 记忆系统迁移至 OpenViking

- 旧记忆方案整体替换为 **OpenViking**（OpenViking 子模块 docker compose，统一端口 1933，MCP 端点 `/mcp`）
- 新增《OpenViking 使用手册》（`guide/openviking-manual.md`，仓库母本 `docs/quick-ref/openviking-manual.md`），旧配置手册页下线
- 工具映射：`add_memory`/`search_memories`/`get_memories` → `remember`/`search`/`find`/`read`/`write`/`session_history` 等
- 项目共享池 → 项目记忆池 `viking://resources/projects/<project>/` + ACL 权限
- 凭证：原仓库内凭证文件 → `~/.openviking/ovcli.conf`（不入库）+ 仓库级 `.openviking/config.json`（仅 peer id）
- IDE 接入改走官方安装器（`curl -fsSL https://openviking.ai/install | bash`；Windows：`irm https://openviking.ai/install.ps1 | iex`）
- Dashboard（:3001）→ OpenViking Web Studio（:1933）/ `ov` CLI；顶栏外链同步调整
- 会话逐字留痕/直投脚本 → OpenViking 插件原生 session 归档
- `scripts/install-all.*` 描述与实际一致：启动 OpenViking 服务（:1933）

## v2.1.0（2026-09-19）

### 双轨记忆残留清理

- 删除 console 模块：`.vitepress/theme/console/` 整套 Vue 应用（16 文件）与三语 `console/` 文档页（后端 cbmem-team 已于 v2.0.0 移除，页面为死代码）
- 顶栏三语导航新增 **记忆控制台 / 记忆 Dashboard** 外链（`http://localhost:3001`），承接原控制台入口【v2.2.0 起改为 OpenViking Web Studio（:1933）】
- 移除 console 专属依赖（`element-pinia`、`pinia`）与构建排除项；`theme/index.ts` 精简为纯 `extends`
- 清理正文全部"旧双轨已移除"描述段落（guide/reference 双镜像、SOP-M2~M5、ready、sop）
- `mem-tools.md` 移除旧工具映射表（v2.1 起为记忆工具速查）
- 收录记忆系统配置手册站点快照（侧栏入口 + 截图），权威母本为仓库 `docs/quick-ref/`【v2.2.0 起为 `guide/openviking-manual.md`】

## v2.0.0（2026-09-18）

### 记忆系统切换为自托管方案（历史）

- 移除旧双轨记忆系统（`tools/mempalace`、`tools/codebase-memory-mcp`、`tools/cbmem-team`）
- 记忆功能统一替换为自托管记忆服务（API :8888 / MCP :8080 / Dashboard :3001；v2.2.0 起迁移至 OpenViking :1933）
- SOP-M1~M5 全部更新为对应工作流；新增记忆系统配置手册（`docs/quick-ref/`）
- 控制台页面下线（管理功能由记忆服务 Dashboard 提供），导航与开发代理同步移除
- 历史设计文档（superpowers specs/plans、benchmark）标注废弃归档

## v1.1.0（2026-07-12）

### 顶栏文档聚合菜单

- 顶栏新增「文档 / Docs / ドキュメント」下拉菜单，聚合 指南 / SOP / 参考 / 控制台 四个入口
- 三语 nav 同步改造（zh-CN / en / ja）
- 新增 `en/console/index.md` 与 `ja/console/index.md` 占位页（`layout: console`），避免 en/ja 下拉 404
- 现有 markdown 文档、侧边栏、控制台 SPA（`theme/console/Layout.vue` + `theme/index.ts`）保持不变

## v1.0.0（2026-07-08）

### 首次发布

- VitePress 1.3 + Vue 3 文档站点
- 中英日三语支持（zh-CN / en / ja）
- 完整 7 阶段 SOP（§0 → §6）拆分
- 双轨记忆框架（§5）配套【v2.0 起替换为自托管记忆服务，v2.2 起为 OpenViking】
- 场景 pipeline 文档（§4 / reference/）
- GitHub Pages 部署工作流
- Giscus 评论 / Mermaid 图表
- 进度条 / 书签 / 贡献者卡片组件

### 特性

- 三语切换 / 全文搜索 / 暗色模式
- 移动端响应式 / 代码块行号
- 上次更新时间 / 贡献者卡片
