# OpenViking 记忆系统验证检查清单

> **版本**: v3.0
> **适用阶段**: Phase 5 - 验证与优化
> **目标读者**: 测试人员、新成员
> **变更说明**: 旧双轨记忆系统（MemPalace/cbmem-team/codebase-memory-mcp）已移除；
> 旧自托管记忆方案（2026-12 已移除）迁移至 **OpenViking**，本清单同步改为
> OpenViking 验证项（转录直投 hook 机制已废弃，相关检查行删除）。

---

## 1. 环境验证

### 1.1 服务可达性

| 检查项 | 验证命令 | 期望结果 |
|--------|----------|----------|
| 服务健康 | `curl -s http://localhost:1933/health` | 返回健康状态 |
| MCP 端点 | `http://127.0.0.1:1933/mcp`（IDE 中连接） | MCP 握手成功 |
| Web Studio | 浏览器打开自托管 Web Studio | 页面正常 |
| 容器状态 | `docker compose -f OpenViking/docker-compose.yml ps` | 全部运行中 |

### 1.2 MCP 连接

| 检查项 | 验证方式 | 期望结果 |
|--------|----------|----------|
| IDE MCP 面板 | 重启 IDE 查看 | `openviking` 服务在线 |
| 工具列表 | 调用工具列表 | 出现 `search` / `find` / `read` / `remember` / `write` / `session_history` 等 |
| 认证 | 携带 `api_key` 调用 | 无 401 |

---

## 2. 功能验证

### 2.1 记忆读写

| 功能 | 验证步骤 | 期望结果 |
|------|----------|----------|
| 写入记忆 | `remember(messages=[{"role":"user","content":"测试记忆"}])` | 返回后台任务 `task_id` |
| 语义搜索 | `search(query="测试记忆")` | 召回刚写入的条目 |
| 项目池浏览 | `find(query="...", target_uri="viking://resources/projects/ai-dev-sop")` | 返回项目记忆池内容 |
| 文档写入 | `write(uri="viking://resources/projects/ai-dev-sop/.../smoke.md", content="...")` | 写入成功，`read` 可回读 |
| 局部修改 | `edit(uri, old_string, new_string)` | 替换成功 |
| 删除记忆 | `forget(uri)` | 删除成功 |

### 2.2 项目共享池

| 功能 | 验证步骤 | 期望结果 |
|------|----------|----------|
| 跨成员共享 | 成员 A `remember`/`write` → 成员 B（有 ACL 权限）`search` | B 能检索到 A 写入的内容 |
| 项目绑定 | 仓库目录新会话观察记忆归档位置 | 归档到 git 仓库派生的 workspace peer |
| 个人隔离 | `viking://user/<id>/memories` 写入 → 其他成员检索 | 不可见（账号隔离） |
| ACL 过滤 | 无权限成员 `search`/`find` 目标目录 | 未授权内容不出现 |

### 2.3 会话归档

| 功能 | 验证步骤 | 期望结果 |
|------|----------|----------|
| 自动捕获 | 正常对话若干轮后结束会话 | 插件自动捕获对话轮次 |
| 归档可查 | 新会话中 `session_history(action="overview")` | 能列出刚才的会话归档 |
| 归档内容 | `session_history(action="read", ...)` | Markdown 可读，可回放对话细节 |

### 2.4 标签过滤

| 功能 | 验证步骤 | 期望结果 |
|------|----------|----------|
| 标签写入 | `ov write <uri> --content "..." --tags "project=ai-dev-sop,type=decision"` | 写入成功 |
| 标签检索 | `search(query="...", tags="type=decision")` | 仅返回带该标签的条目 |
| 目录过滤 | `ls`/`tree` 带 `tags` 参数 | 仅列出匹配条目 |

---

## 3. 集成验证

| 检查项 | 验证方式 | 期望结果 |
|--------|----------|----------|
| 自动召回 | 新会话提出依赖团队约定的问题 | 插件自动召回，Agent 按已存偏好/决策作答 |
| 自动提交 | 陈述一个持久事实/决策/偏好 | Agent 自动 `remember` 提交 |
| 会话归档 | 正常结束会话后查看 | `session_history` / Web Studio 可查该会话归档 |
| 失败降级 | 停止 OpenViking 服务后会话 | Agent 告知服务不可达且不编造记忆 |

---

## 4. 验证脚本

```bash
#!/bin/bash
# smoke-openviking.sh
set -e
curl -sf http://localhost:1933/health > /dev/null && echo "OpenViking OK"
docker compose -f OpenViking/docker-compose.yml ps
echo "Manual MCP checks: remember → search in your IDE."
```