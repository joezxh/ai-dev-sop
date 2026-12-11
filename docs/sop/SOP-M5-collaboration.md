# SOP-M5: 团队协作指南

> **版本**: v3.0
> **适用**: M5 - 团队协作
> **目标读者**: 团队成员、项目 Owner
> **变更说明**: 旧 Wing/Room/Room 组织模型（MemPalace）与旧自托管记忆方案的组织/项目权限
> 亦已于 2026-12 移除。团队协作统一基于 OpenViking：项目记忆池
> （`viking://resources/projects/<project>/`）、`type=`/`topic=` 标签分类、
> Web Studio / ov CLI 管理、账号体系与 ACL 权限（服务端管理）。

---

## 1. 概述

### 1.1 目标

跨项目共享知识和经验，团队成员间高效协作，知识资产的持续积累。

### 1.2 团队协作架构

```
┌─────────────────────────────────────────────────────────────────┐
│                    OpenViking 团队协作架构                        │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  成员 A (CodeBuddy) ──┐                                          │
│  成员 B (Cursor)   ───┼──► OpenViking 项目记忆池                  │
│  成员 C (Qoder)    ───┘    (viking://resources/projects/<p>/)   │
│                              │                                   │
│              type=/topic= 标签分类（decision/lesson/...）         │
│                              │                                   │
│                    ┌─────────▼──────────┐                        │
│                    │ Web Studio / ov CLI │                       │
│                    │ 管理 / 检索 / ACL    │                       │
│                    └────────────────────┘                        │
└─────────────────────────────────────────────────────────────────┘
```

---

## 2. 团队记忆组织

### 2.1 作用域模型

| 作用域 | 位置 | 用途 | 可见性 |
|--------|------|------|--------|
| 个人记忆 | `viking://user/{本人}/memories` | 个人记忆 | 仅本人（他人不可读） |
| 项目记忆池 | `viking://resources/projects/<project>/` | 团队共享 | 按 ACL 授权（read/write/manage） |
| 跨项目 | 多个项目目录 + 组（group）授权 | 组织共享 | 对应组成员 |

> 项目记忆池建议按 `team/`、`tech/`、`public/` 子目录组织，并按角色差异化授权。

### 2.2 分类体系（type / topic 标签）

| type | 用途 | 示例 |
|------|------|------|
| `type=decision` | 架构决策、ADR、技术约束 | "ADR-042: 统一使用 OSS" |
| `type=lesson` | 经验教训、最佳实践、事故复盘 | "N+1 问题与解决方案" |
| `type=doc` | 文档、规范 | "API 错误处理规范" |
| `type=minutes` | 会议纪要 | "架构评审结论" |
| 个人记忆 | 事实/偏好 | `remember` 后台抽取，无需手动标注 |

主题维度用 `topic=` 标签（如 `topic=支付`），检索靠语义搜索天然覆盖；
标签为小写 `k=v`，`search`/`find`/`ls` 可用 `--tags` 过滤。

### 2.3 建议的团队知识结构

```
项目记忆池 (viking://resources/projects/<project>/)
├── team/                     # 会议纪要 / 团队约定
├── tech/                     # ADR (type=decision) / 技术方案 / 发布 (type=release)
├── public/                   # 对外文档 (type=doc)
└── 个人记忆 (viking://user/{本人}/memories)   # 事实/偏好，仅本人可见
```

---

## 3. 权限管理

### 3.1 成员与角色（账号体系，服务端管理）

```text
1. OpenViking 采用账号体系：ROOT / ADMIN / USER 三级角色
2. 成员由管理员（ADMIN）发放个人 api_key（USER 角色）
3. 组成员（group:<project>-<role>）承载项目授权；加入/移除成员即生效
4. 项目记忆池默认 restricted 模式，未授权用户完全不可见
```

### 3.2 权限级别（ACL）

| ACL 级别 | 权限 | 说明 |
|------|------|------|
| read | 只读 | 可检索 / 读取授权目录 |
| write | 读写 | 可写入授权目录 |
| manage | 全部 | 含子目录管理、ACL 配置 |

> ADMIN 对账号内全部资源隐含 `manage`；项目记忆池按目录差异化授权
> （如 `tech/` 对 dev/eng 为 write、对 pm 为 read）。

### 3.3 凭证分发

```text
1. 每位成员由管理员发放个人 api_key（USER 角色），写入本机
   ~/.openviking/ovcli.conf（用户级，不入库）
2. 仓库内仅保留 .openviking/config.json 的 peer id（不含任何密钥）
3. 成员加入对应项目 group，由 ADMIN 用 ov acl grant 授权目录
4. 个人记忆天然隔离；团队共享通过"发布到项目记忆池"实现
```

---

## 4. 跨项目知识共享

### 4.1 多项目隔离与检索

```bash
# OpenViking 按项目目录隔离记忆；跨项目检索需分别查询并具备对应 ACL

# 项目 A
ov ls viking://resources/projects/project-a --tags "project=project-a"

# 项目 B
ov ls viking://resources/projects/project-b --tags "project=project-b"
```

### 4.2 知识关联

旧 Room 机制移除后，相关主题的记忆（即使写入自不同会话/成员）在语义空间中
天然相邻，`search` 一次召回；可用 `find` 限定 `target_uri` 缩小范围。

### 4.3 会话归档共享

```text
1. 会话归档由 openviking-memory 插件在会话结束时自动提交
2. 团队成员通过 Web Studio 或 session_history 查看授权范围内的会话归档
3. 归档按会话组织，便于回溯讨论上下文
```

---

## 5. ADR 管理

### 5.1 创建 ADR（写入项目记忆池）

```bash
# 方式一：ov CLI 写入项目目录并打标签（推荐，ADR 为正式文档）
ov write "viking://resources/projects/ai-dev-sop/tech/adr-042-oss.md" \
  --content "ADR-042: 统一使用阿里云 OSS。状态: accepted。
             背景: 需要统一文件存储方案。决策: 采用 OSS，封装 FileService 统一接口，
             使用 STS 令牌实现临时凭证。影响: 增加云服务成本，需统一配置管理。" \
  --tags "project=ai-dev-sop,type=decision,topic=存储"

# 方式二：MCP write（Agent 会话内）
write(uri="viking://resources/projects/ai-dev-sop/tech/adr-042-oss.md",
      content="ADR-042: 统一使用阿里云 OSS。…")
```

### 5.2 查询 ADR

```bash
# 语义搜索
search(query="文件存储 ADR")

# 按目录 / 标签浏览
ov ls viking://resources/projects/ai-dev-sop/tech --tags "type=decision"
```

### 5.3 更新/废弃 ADR

```bash
# 1. 定位旧 ADR
search(query="ADR-023")

# 2. 更新内容：用 write 覆盖旧文件（后写覆盖前写）
ov write "viking://resources/projects/ai-dev-sop/tech/adr-023.md" \
  --content "ADR-023（已废弃）: … 新决策见 ADR-042" --tags "project=ai-dev-sop,type=decision"

# 3. 或写入新 ADR，并在旧 ADR 正文标注"已废弃，见 ADR-042"
```

> 文件形态的 ADR（`docs/**/ADR-*.md`）仍以文件为源；OpenViking 中的 ADR 记忆是其
> 可检索副本，两者通过 ADR 编号对应。**副本不自动同步**，源文件更新后须重新发布。

---

## 6. 团队知识贡献

### 6.1 贡献流程

```
┌─────────────────────────────────────────────────────────────┐
│                    知识贡献流程                                │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  1. 完成开发 / 调试 / 评审                                    │
│     ↓                                                        │
│  2. 提取有价值的知识（durable 事实/决策/经验）                 │
│     ↓                                                        │
│  3. 选择 type= 与 topic= 标签                                 │
│     ↓                                                        │
│  4. remember（事实/经验）或 write（正式文档）写入项目记忆池     │
│     ↓                                                        │
│  5. search 验证                                               │
│     ↓                                                        │
│  6. 会话归档由插件自动提交（无需手动）                         │
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

### 6.2 贡献类型

| 贡献类型 | 标签 | 示例 |
|------|------|---------------|
| 技术决策 | `type=decision` | ADR 记录 |
| 最佳实践 | `type=lesson` (topic=best-practices) | 代码规范 |
| 经验教训 | `type=lesson` | Bug 分析 |
| 工具配置 | `type=doc` | IDE 配置 |
| 事故报告 | `type=lesson` (topic=incident) | 复盘记录 |

### 6.3 贡献示例

```bash
# 贡献架构决策（正式文档 → write）
ov write "viking://resources/projects/ai-dev-sop/tech/adr-042-oss.md" \
  --content "ADR-042: 统一使用阿里云 OSS。状态 accepted，日期 2024-07-10。…" \
  --tags "project=ai-dev-sop,type=decision,topic=存储"

# 贡献最佳实践（经验 → remember）
remember(messages=[{
  "role": "user",
  "content": "Spring Boot 最佳实践: 1. 构造器注入代替 @Autowired; 2. @ConfigurationProperties
              管理配置; 3. @Validated 参数校验; 4. @ControllerAdvice 统一异常;
              5. 日志用占位符而非字符串拼接。"
}])
```

---

## 7. 新人 Onboarding

### 7.1 Onboarding 知识结构

```
项目记忆池 (topic=onboarding)
├── getting-started      # 入门指南（环境搭建/开发流程）
├── tools-setup          # 工具配置（IDE/Git/CI/CD）
└── coding-standards     # 代码规范（Java/SQL/API）
```

### 7.2 Onboarding 知识导出

```bash
# Agent 批量检索后整理为 Markdown 手册
ov ls viking://resources/projects/ai-dev-sop --tags "topic=onboarding"
# → Agent 过滤条目 → 生成 onboarding-guide.md
```

### 7.3 新人接收流程

```
1. 按 SOP-M1 完成 OpenViking 接入（~/.openviking/ovcli.conf + 插件）
   ↓
2. 首次会话由插件 hooks 自动召回项目记忆池
   ↓
3. 向 Agent 提问 onboarding 相关问题（search 自动召回）
   ↓
4. 完成第一个任务
   ↓
5. 开始贡献团队知识（remember / write）
```

---

## 8. 团队协作最佳实践

### 8.1 记忆维护

- **定期清理**: Web Studio 审查过时记忆；仅当用户明确要求时才用 `forget` 删除
- **类型规范**: 确保 `type=` 标签准确，便于过滤统计
- **贡献可溯**: 共享文档建议单一作者负责制，成员经 group 授权后贡献

### 8.2 知识质量

- **具体性**: 提供足够的上下文和示例
- **可操作性**: 他人看后能据此行动
- **定期更新**: 过时知识用 `write` 覆盖更新，或 `remember` 重新提交

### 8.3 协作文化

- **鼓励贡献**: 认可知识贡献者
- **分享文化**: 有价值的信息及时发布到项目记忆池
- **反馈机制**: 发现错误记忆及时修正（`write` 覆盖或 `remember` 更新）

---

## 9. 团队协作验证清单

### 9.1 设置验证

| 检查项 | 验证方式 |
|--------|----------|
| 凭证可用 | 各成员 `ovcli.conf` 配置后 `ov health` / `find` 非报错 |
| ACL 生效 | `ov acl get <uri>` 列出预期授权 |
| 只读保护 | read 级成员 `ov write` 应被拒绝 |
| 未授权不可见 | 未加入 group 的用户检索项目目录返回空 |

### 9.2 协作验证

| 检查项 | 验证方式 |
|--------|----------|
| 知识可搜索 | 成员 A 写入 → 成员 B `search` 可召回 |
| 项目记忆池一致 | `ov ls viking://resources/projects/<p>` 返回授权范围内记忆 |
| 会话归档可读 | `session_history` 能查看授权范围内的会话归档 |

---

## 10. 常见问题

### 10.1 无法访问项目记忆池

```
解决:
1. 确认 ~/.openviking/ovcli.conf 的 url/api_key 正确
2. 确认成员已加入对应 group 且 ADMIN 已 ov acl grant 授权
3. 确认项目 .openviking/config.json 的 peer id 绑定正确
```

### 10.2 知识冲突

```
解决:
1. 先 search 确认是否重复
2. 用 write 覆盖已有文件（后写覆盖前写），或 remember 重新提交由抽取决定更新
3. 相关事实合并为一条记忆，避免逐句灌入
```

### 10.3 成员离职

```
解决:
1. ADMIN 回收其 api_key / 移出对应 group
2. 其个人记忆仍在本人空间（他人不可读），不影响项目记忆池
3. 必要时由 ADMIN 用 ov acl 收紧相关目录权限
```

---

*文档更新: 2026-12-11*
*下一步: [Phase 4: AI IDE 自动化配置](./SOP-P4-automation.md)*