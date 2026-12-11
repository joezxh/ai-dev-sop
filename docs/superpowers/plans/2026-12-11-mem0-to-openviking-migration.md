# mem0 → OpenViking 记忆方案迁移执行方案

> 日期：2026-12-11
> 状态：**待确认**（确认后执行）
> 目标：彻底移除自托管 mem0 记忆方案（子模块 + 部署 + 脚本 + 规则 + 文档），
> 全部记忆功能由 OpenViking 方案承接，仓库内不留任何 mem0 残留引用。

---

## 1. 现状调研结论（mem0 残留全景）

### 1.1 mem0 在仓库中的五类足迹

| 类别 | 位置 | 说明 |
|---|---|---|
| ① 子模块 | `mem0/`（mem0ai/mem0，登记于 `.gitmodules`） | 上游 mem0 源码，仅作为旧方案参考 |
| ② 部署物 | `deploy/mem0/`（13 个文件：docker-compose、Dockerfile、build/deploy/start-api 脚本、remote/ 远端部署） | 自托管 mem0 服务（API:8888 / MCP:8080 / Dashboard:3001） |
| ③ 脚本 | `scripts/mem0-setup.ps1`、`mem0-setup.sh`、`mem0-transcript-poster.mjs`、`mem0-ide-session-poster.mjs`、`mem0-tool-capture-hook.mjs`、`README-mem0-poster.md`、`templates/mem0-rules.md`；`install-all.ps1`/`install-all.sh`（通篇 mem0 安装逻辑）；`codebuddy-session-export.py`（1 处引用） | 一键安装、IDE MCP 接入、会话逐字转录直投管道 |
| ④ Agent 规则 | `CLAUDE.md`（整文件 = mem0 规则块）、`CODEBUDDY.md`（整文件 = mem0 规则） | 每轮会话加载/保存记忆、逐字会话留痕规则 |
| ⑤ 文档 | 见 1.2 明细 | 手册、SOP、IDE 配置模板、README、docs-site |
| ⑥ 本地配置 | `.mem0/`（12 个文件，已 git-ignore：`mem0.config.json` 含 api_key、session id、poster 状态） | 仅存在于本机 |
| ⑦ IDE 工程文件 | `.idea/`（已入库）：`vcs.xml` 子模块映射、`ai-dev-sop.iml` 模块路径、`workspace.xml` 运行配置（mem0-server/mcp/dashboard） | 指向 mem0 路径的运行配置与映射 |

### 1.2 文档明细（按 mem0 引用密度）

**A. 以 mem0 为主题、需整体替换/重写的文档：**

| 文件 | mem0 提及次数 | 处置建议 |
|---|---|---|
| `docs/quick-ref/mem0-manual.md` | 260 | 删除，新建 `docs/quick-ref/openviking-manual.md` 承接 |
| `docs-site/guide/mem0-manual.md` | 261 | 同上（docs-site 镜像），重定向链接 |
| `docs/ide-config/ide-mcp-templates.md` | 20 | 重写为 OpenViking MCP 配置模板（6 种 IDE） |
| `CLAUDE.md` / `CODEBUDDY.md` | 26 / 57 | 整文件重写为 OpenViking 记忆规则 |
| `scripts/templates/mem0-rules.md` | 21 | 删除（随 mem0-setup 一并淘汰） |
| `scripts/README-mem0-poster.md` | 31 | 删除（转录直投管道由 OpenViking 原生会话机制替代） |
| `README.md` / `README_CN.md` / `README_JP.md` | 15 / 16 / 16 | 重写"Long-Term Memory"章节与部署说明 |
| `docs-site/guide/mem-tools.md`、`ready.md`、`index.md`、`sop.md`、`changelog.md` | 13/40/9/3/8 | mem0 段落改写为 OpenViking；`ready.md` 标题锚点"记忆体安装-mem0"同步更新 |

**B. SOP 流程文档中的 mem0 段落（就地改写，非主题文档）：**

- `docs/sop/SOP-M1-installation.md`（16）、`SOP-M2-understanding.md`（11）、`SOP-M3-development.md`（8）、`SOP-M4-knowledge.md`（13）、`SOP-M5-collaboration.md`（12）
- `docs/cn/develop-sop.md`（9，含 §5 长期记忆章节）、`docs/cn/benchmark/plan.md`（1）、`p0-3-adr-doublewrite/README.md`（1）
- `docs-site/sop/` 下 `develop-sop.md`、`index.md`、`normal.md`、`skill-create.md`、`benchmark/*`（7 个文件各 1 处）、`docs-site/guide/SOP-M2~M5*.md`
- `docs-site/reference/index.md`（9）、`docs-site/index.md`（4）、`docs/automation/ai-ide-automation.md`（8）、`docs/verification/VERIFICATION-CHECKLIST.md`（9）、`docs-site/.vitepress/config.mjs`（5 处导航/外链）

**C. 历史计划/规格文档（mem0 服务建设期的过程记录）：**

- `docs/superpowers/plans/` 下 9 个 mem0 主题计划（one-step-setup 139、llm-provider-i18n 95、cloud-alignment 82、dashboard-user-apikey 52、graph-memory 47、record-full-mirror 26 等）
- `docs/superpowers/specs/` 下 10 个 mem0 主题规格（多租户、graph、full-mirror、docs-site-unify 等）
- `docs/superpowers/plans|specs/` 下更早的 cbmem-team / dual-track 系列（提及 mem0 少量次数，属上一代双轨记忆历史）

> **决策点 D1**：C 类文档是历史档案。建议**保留原样归档**（它们记录的是项目演进史，
> 且位于 `superpowers/plans|specs` 档案目录，不影响运行）；若要求"零字面残留"则整体删除。
> 默认方案：保留归档，仅在本次迁移计划中说明。

**D. 子模块内部内容（不随本仓库改动）：**

- `docs/awesome-design-md/mem0-cloud-dashboard-design.md`、`mem0-cloud-dashboard-requirements-spec.md`：位于第三方子模块 awesome-design-md 内，属上游内容，**不在本仓库清理范围**（改动需提交上游 fork，收益为零）。
- `OpenViking/` 子模块内 README 提及 mem0ai 属上游原文，同样不动。

### 1.3 mem0 功能 → OpenViking 能力映射

| mem0 能力（现有规则约定） | OpenViking 承接方式 |
|---|---|
| `add_memory` / `search_memories` / `get_memories`（MCP） | MCP `mcp_openviking_remember` / `search` / `read` / `find`（本 IDE 已接入可用） |
| `project_id`（git_remote 解析）项目共享池 | `viking://resources/projects/<project>/` 目录树 + ACL 权限树（服务端 `ov.conf` 配置，团队方案见 `OpenViking/docs/trae-openviking-team-best-practices.md`） |
| `user_id` 按用户隔离 + admin 共享池 | OpenViking 账号体系 + ACL（team/bot 多账号、目录级授权，见团队方案 §权限模型） |
| 会话逐字留痕（§2.1 每轮 Q/A 全镜像入库、poster 脚本、session_id 规则） | OpenViking 原生**会话归档**机制（session commit → Markdown 可读可查、`session_history` MCP 工具），**不再需要**自建 poster/hook 脚本与逐字转录规则 |
| Dashboard（:3001）记忆浏览 | OpenViking Web Studio（`web-studio/`，可自托管）+ `ov` CLI（ls/read/find） |
| `deploy/mem0` docker compose 部署 | OpenViking 仓库自带 `docker-compose.yml` + `docs/guides/03-deployment.md`（端口 1933，api_key 认证） |
| `.mem0/mem0.config.json` 凭证文件 | `~/.openviking/ov.conf`（服务端）/ `ovcli.conf`（CLI）/ 仓库级 `.openviking/config.json`（项目上下文，插件读取）——**仓库内不再保存任何凭证** |
| `scripts/mem0-setup.*` IDE 一键接入 | OpenViking 官方安装器 + agent-integrations 文档（`docs/en/agent-integrations/02-claude-code.md`、`12-cursor.md`、`13-trae.md`、`20-codebuddy.md`、`21-qoder.md`、`04-codex.md`）；如需一键脚本，改写 `install-all.*` 为 OpenViking 版 |
| IDE MCP 配置模板（6 种 IDE，`http://127.0.0.1:8080/mcp`） | OpenViking MCP 接入模板（stdio/HTTP 按官方 agent-integrations 文档），重写 `docs/ide-config/ide-mcp-templates.md` |

---

## 2. 清理范围清单（执行项）

### 2.1 删除

| # | 对象 | 操作 |
|---|---|---|
| D1 | `mem0/` 子模块 | `git submodule deinit -f mem0` → `git rm -f mem0` → 删除 `.git/modules/mem0` → 从 `.gitmodules` 移除条目 |
| D2 | `deploy/mem0/`（整目录，13 文件） | `git rm -r` |
| D3 | `scripts/mem0-setup.ps1` / `mem0-setup.sh` / `mem0-transcript-poster.mjs` / `mem0-ide-session-poster.mjs` / `mem0-tool-capture-hook.mjs` / `README-mem0-poster.md` / `templates/mem0-rules.md` | `git rm` |
| D4 | `docs/quick-ref/mem0-manual.md`、`docs-site/guide/mem0-manual.md` | `git rm`（由新 OpenViking 手册替代） |
| D5 | 本机 `.mem0/` 目录（git-ignore，含 api_key） | 本地删除（**执行前可选导出备份**，见风险 R1） |
| D6 | 旧 IDE 配置中的 mem0 条目（`~/.codebuddy/mcp.json`、`~/.cursor/mcp.json`、`~/.qoder/mcp.json`、`~/.codex/config.toml`、`~/.claude.json` 等，仓库外） | 人工/脚本移除 `mem0` MCP 条目 |
| D7 | 本机 docker 中的 mem0 服务与卷（如仍在运行） | `docker compose -f deploy/mem0/docker-compose.yaml down -v`（删 D2 前先执行） |

> **决策点 D2（编号沿用文档内 D 前缀易混，此处指清单第 2 项决策）**：C 类历史
> plans/specs（§1.2-C）是否删除。默认**保留归档**。

### 2.2 改写 / 重写

| # | 文件 | 改写内容 |
|---|---|---|
| M1 | `CLAUDE.md` | 整文件重写：删除 `<!-- mem0:rules -->` 块，替换为 OpenViking 记忆规则（会话开始 `search` 召回项目记忆 → 任务中 `remember` 沉淀持久事实；会话归档走 OpenViking 原生 session 机制；凭证/服务地址以 `~/.openviking/ovcli.conf` 与仓库 `.openviking/config.json` 为准，不硬编码） |
| M2 | `CODEBUDDY.md` | 同 M1（面向 CodeBuddy 的等价规则） |
| M3 | `scripts/install-all.ps1` / `install-all.sh` | 重写为 OpenViking 服务安装/启动脚本（基于 OpenViking 仓库 `docker-compose.yml`，端口 1933 健康检查）；或若决定不再提供一键脚本则删除并在文档中说明官方安装方式（**决策点 M-A**，默认：改写保留） |
| M4 | `scripts/codebuddy-session-export.py` | 移除 mem0 直投逻辑（1 处引用），若脚本仅服务于 mem0 管道则随 D3 删除（执行时确认其唯一用途） |
| M5 | `docs/ide-config/ide-mcp-templates.md` | 重写为 OpenViking MCP 模板（Cursor/Qoder/CodeBuddy/Codex/Claude/Claude Code/Trae），依据 `OpenViking/docs/en/agent-integrations/*` |
| M6 | `docs/quick-ref/openviking-manual.md`（新建） | 承接原 mem0-manual 的篇幅职能：部署、账号/ACL、项目记忆树、CLI+MCP 用法、故障排查（大量内容可直接取材 `OpenViking/docs/trae-openviking-team-best-practices.md` 与官方 docs，转化为本仓库视角） |
| M7 | `README.md` / `README_CN.md` / `README_JP.md` | "Memory Service"、"Long-Term Memory"、Deployment、IDE Integration 章节全部替换为 OpenViking（子模块 `OpenViking/`、docker compose、:1933、MCP 工具名） |
| M8 | SOP 文档（§1.2-B 全部文件，约 25 个） | 逐处将 mem0 表述替换为 OpenViking 对应概念（记忆加载/保存动作、MCP 服务名 `openviking`、目录树/ACL 替代 project_id 池、session 归档替代逐字留痕规则）；`docs/cn/develop-sop.md` §5 章节标题与内容重写 |
| M9 | docs-site：`guide/ready.md`、`mem-tools.md`、`index.md`、`sop.md`、`changelog.md`、`SOP-M2~M5`、`sop/*`、`reference/index.md`、`index.md` | 同 M8；`guide/mem0-manual` 的死链改指新手册 |
| M10 | `docs-site/.vitepress/config.mjs` | 5 处：侧边栏/导航 `mem0-manual` 链接改 `openviking-manual`，"mem0 控制台 :3001"外链改为 OpenViking Web Studio（或移除） |
| M11 | `docs/automation/ai-ide-automation.md`、`docs/verification/VERIFICATION-CHECKLIST.md`、`docs-site/sop/benchmark/*` 等零散提及 | 逐处替换 |
| M12 | `.gitignore` | 移除 `.mem0/`、`.codebuddy/mem0.config.json`、`.session_id-*` 条目；如仓库采用 `.openviking/config.json` 项目配置（不含密钥，可入库）则无需新增 ignore；若产生本地状态文件则新增 `.openviking/` 忽略项 |
| M13 | `.idea/vcs.xml`、`.idea/ai-dev-sop.iml` | 移除 mem0 子模块映射与模块路径；`workspace.xml` 中 mem0-server/mcp/dashboard 运行配置清理（或整体重置 `.idea` 由 IDE 重建——workspace.xml 属机器状态，建议直接删除该文件） |
| M14 | `docs/superpowers/diagrams/cbmem-team-v2-erd.md` 等档案内提及 | 随决策点 D2：保留则不动 |

### 2.3 新增

| # | 文件 | 说明 |
|---|---|---|
| A1 | `docs/quick-ref/openviking-manual.md`（= M6） | OpenViking 使用手册 |
| A2 | `.openviking/config.json`（可选，仓库级项目上下文） | 按团队方案：项目名/目录树约定等非密钥配置，供各客户端记忆插件读取 |

---

## 3. 替换实施步骤（执行顺序）

1. **前置备份**：导出 `.mem0/mem0.config.json` 备份到仓库外；如 mem0 容器仍在运行，
   执行 pgvector 数据导出（见风险 R1 决策）。
2. **停服务**：`docker compose -f deploy/mem0/docker-compose.yaml down`（暂不删卷）。
3. **删子模块**：按 D1 步骤移除 `mem0/`。
4. **删部署与脚本**：D2、D3。
5. **重写规则文件**：M1、M2（CLAUDE.md / CODEBUDDY.md → OpenViking 规则）。
6. **重写脚本与配置**：M3、M4、M12、M13、A2。
7. **文档迁移**：D4 → M6（新手册）→ M5 → M7 → M8 → M9 → M10 → M11。
8. **本机 IDE MCP 配置切换**：D6（各 IDE 移除 mem0 条目、添加 openviking 条目——
   本 IDE 已具备 `mcp_openviking_*` 工具，其余 IDE 按 M5 模板配置）。
9. **收尾验证**：第 4 节验证标准全部通过。
10. **提交**：单一 PR/commit（或按"删除/重写/文档"分 3 个 commit），推送远程。
11. **（可选，另行确认）**：`docker volume` 清理、GitHub 上 mem0 相关分支处理。

---

## 4. 风险点说明

| # | 风险 | 影响 | 缓解 |
|---|---|---|---|
| R1 | **mem0 存量记忆数据丢失**（pgvector/Neo4j 卷内历史记忆与逐字会话存档） | 历史记忆不可恢复 | 决策点 R1-A：a) 直接放弃（默认，若历史数据无保留价值）；b) 导出为 Markdown 归档到仓库外；c) 编写一次性脚本将 memories 迁移写入 OpenViking `remember`。需用户明确选择 |
| R2 | 其他机器/成员 IDE 仍指向 mem0 MCP | 记忆读写失败 | 迁移完成后同步更新团队各端 MCP 配置（M5 模板 + D6 清单通知到团队成员） |
| R3 | docs-site 死链（mem0-manual 页面删除后） | VitePress 构建告警/404 | M9/M10 同步改链；验证阶段跑 `vitepress build` 确认无 dead link |
| R4 | OpenViking 服务未部署即切换规则 | Agent 记忆功能中断 | 执行前确认 OpenViking 服务端已在本地/团队服务器运行（`ov health` / :1933 可达）；本 IDE MCP 已连通则风险仅限其他端 |
| R5 | `mem0` 子模块删除影响他人本地克隆 | `git submodule update` 报错 | commit message 中注明；他人执行 `git pull && git submodule sync` |
| R6 | 会话留痕规则语义变化：mem0 时代"每轮逐字全镜像入库"是用户强约束 | 行为预期不符 | OpenViking 用原生 session 归档承接；若仍需逐字级留痕，在新 CLAUDE.md/CODEBUDDY.md 规则中按 OpenViking 机制等效表述（决策点 M-B，默认：采用原生 session 归档，不再保留逐字转录长规则） |
| R7 | `.idea/workspace.xml` 等机器状态文件清理触发 IDE 异常 | 本地运行配置丢失 | 仅删除 mem0 相关条目或整个 workspace.xml（IDE 自动重建），不影响代码 |
| R8 | 历史档案（C 类）若删除，失去 mem0 建设期决策记录 | 追溯性下降 | 决策点 D2 默认保留归档 |

---

## 5. 验证标准（全部通过方可宣告完成）

1. **零残留**：`rg -i mem0 --hidden -g '!OpenViking/**' -g '!docs/awesome-design-md/**' -g '!docs/superpowers/plans/**' -g '!docs/superpowers/specs/**'` 在仓库根返回 0 结果
   （若 D2 选择删除历史档案，则去掉最后两个排除项后仍为 0）。
2. **子模块干净**：`git config --file .gitmodules --get-regexp path` 无 mem0；
   `git submodule status` 无 mem0；`.git/modules/mem0` 不存在。
3. **服务切换生效**：各 IDE 中 `openviking` MCP 工具可用；执行一次
   `remember` → `search` 往返验证记忆写入与召回。
4. **文档站可构建**：`docs-site` 执行 `pnpm build`（或等效命令）无死链错误。
5. **脚本可用**：改写后的 `install-all.ps1/.sh` 语法检查通过；新手册中的命令
   抽验 3 条以上实际可执行。
6. **规则文件生效**：新会话中 Agent 按 CLAUDE.md/CODEBUDDY.md 新规则自动执行
   OpenViking 记忆加载/保存（人工抽验一轮对话）。
7. **无凭证入库**：`git log -p` / `git status` 确认无 api_key、`.mem0/` 内容进入提交。

---

## 6. 待用户确认的决策点汇总

| 编号 | 问题 | 默认方案 |
|---|---|---|
| D2 | mem0 主题历史 plans/specs（§1.2-C，约 19 个文件）删除还是归档？ | 保留归档 |
| M-A | `install-all.*` 改写为 OpenViking 安装脚本，还是删除改为引用官方安装方式？ | 改写保留 |
| R1-A | mem0 存量数据：放弃 / 导出归档 / 脚本迁移到 OpenViking？ | 放弃 |
| M-B | 逐字会话留痕：改用 OpenViking 原生 session 归档（简化），还是保留逐字规则并适配？ | 原生 session 归档 |
| — | awesome-design-md 子模块内 2 个 mem0 dashboard 设计文档不动 | 不动（上游内容） |

**确认以上决策点后，按第 3 节步骤执行。**