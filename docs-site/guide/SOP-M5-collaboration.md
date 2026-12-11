# SOP-M5: 团队协作指南

> **版本**: v2.0
> **适用阶段**: 开发流程 M5 - 团队协作
> **目标读者**: 开发者、团队负责人
> **协作方式**: 团队协作统一基于 OpenViking：项目记忆池
> （`viking://resources/projects/<project>/`）+ ACL 权限树、
> `tags` 分类、Web Studio / `ov` CLI 管理。

---

## 1. 概述

### 1.1 目标

跨项目共享知识和经验，团队成员间高效协作，知识资产的持续积累。

### 1.2 团队协作架构

```
┌─────────────────────────────────────────────────────────────────┐
│                    OpenViking 团队协作架构                          │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  成员 A (CodeBuddy) ──┐                                          │
│  成员 B (Cursor)   ───┼──► OpenViking 项目记忆池                  │
│  成员 C (Qoder)    ───┘    (viking://resources/projects/<p>/)    │
│                              │                                   │
│              tags 分类（project/type/topic/role）                 │
│                              │                                   │
│                    ┌─────────▼──────────┐                        │
│                    │ OpenViking Web Studio│                      │
│                    │ 管理/检索/会话归档   │                        │
│                    └────────────────────┘                        │
└─────────────────────────────────────────────────────────────────┘
```

---

## 2. 团队记忆组织

### 2.1 作用域模型

| 作用域 | 实现 | 用途 | 可见性 |
|--------|------|------|--------|
| 个人记忆 | 个人账号（`~/.openviking/ovcli.conf`） | 个人记忆 | 仅本人 |
| 项目记忆池 | peer（git 仓库派生，见 `.openviking/config.json`） | 项目共享 | 被 ACL 授权的成员 |
| 团队/组织 | 多个项目记忆池 + 角色目录 | 团队共享 | 按 ACL 授权 |

### 2.2 分类体系（tags.type + topic）

| type 标签 | 用途 | 示例 |
|------|------|------|
| `doc` | 技术事实、规范 | "主数据库为 PostgreSQL" |
| `decision` | ADR、方案取舍 | "ADR-042: 统一使用 OSS" |
| `minutes` | 会议纪要 | 架构评审结论 |
| `release` | 发布记录 | 版本发布说明 |
| `lesson` | 经验教训、最佳实践、事故复盘 | "N+1 问题与解决" |

主题维度通过 `tags`（`project` / `topic` / `role`）携带（如 `"topic":"支付,Redis"`），检索靠语义搜索天然覆盖。

### 2.3 建议的团队知识结构

```
项目记忆池 (viking://resources/projects/ai-dev-sop/)
├── tech/                   # 技术文档与决策（tags.type=decision/doc）
├── team/                   # 团队约定（tags.role 标注角色）
├── lessons/                # 经验教训 / 事故复盘（tags.type=lesson）
└── onboarding/             # 新人入门材料（tags.topic=onboarding）
```

---

## 3. 权限管理

### 3.1 账号与 ACL（OpenViking 权限树）

```text
1. 管理员部署服务（OpenViking docker compose，端口 1933）并创建账号
2. 角色目录（如 tech/、team/）按 ACL 授权到成员/角色
3. 账号体系、角色划分（Dev/Eng/PM/Sales）与授权命令详见子模块文档
   OpenViking/docs/trae-openviking-team-best-practices.md
```

### 3.2 权限粒度

| 粒度 | 说明 |
|------|------|
| 目录级 ACL | 未授权目录在列表/检索结果中不可见 |
| 读写分离 | 只读成员可 search/read；写入需授权 |
| 管理员 | 服务端维护；root 密钥仅管理员持有，不入仓库 |

### 3.3 凭证分发

```text
1. 管理员分发服务端 api_key
2. 每位成员写入 ~/.openviking/ovcli.conf（用户级，不入库）：url / api_key / account
3. 项目绑定：peer 由 git 仓库自动派生，或在仓库根写 .openviking/config.json
4. 仓库内不再保存任何凭证文件（旧配置方案已废弃）
```

---

## 4. 跨项目知识共享

### 4.1 多项目隔离与检索

OpenViking 按项目记忆池隔离（peer 派生自各仓库）；跨项目检索 = 分别查询各记忆池：

```bash
# 项目 A 的记忆池
find("viking://resources/projects/project-a")

# 项目 B 的记忆池
find("viking://resources/projects/project-b")
```

### 4.2 知识关联

相关主题的记忆（即使写入自不同会话/成员）由 OpenViking 的语义检索
天然关联，`search` 一次召回，L0→L1→L2 分层按需展开。

### 4.3 团队知识共享

```text
- 写入项目记忆池的内容对全部被授权成员即时共享（无需逐人转发）
- 会话归档由插件自动提交，成员通过 session_history / Web Studio 查阅
- 重要沉淀（决策/规范）建议 remember 后用 tags 标注 topic/role，便于 ls 过滤
```

---

## 5. ADR 管理

### 5.1 创建 ADR（写入项目记忆池）

```bash
remember(
  content="ADR-042: 统一使用阿里云 OSS。状态: accepted。
        背景: 需要统一文件存储方案。决策: 采用阿里云 OSS，封装 FileService 统一接口，
        使用 STS 令牌实现临时凭证。影响: 增加云服务成本，需要统一配置管理。",
  tags={"project":"ai-dev-sop", "type":"decision", "topic":"ADR,存储"}
)
```

### 5.2 查询 ADR

```bash
# 语义搜索
search("文件存储 ADR")

# 全量浏览项目记忆池
find("viking://resources/projects/ai-dev-sop")
```

### 5.3 更新/废弃 ADR

```bash
# 1. 找到旧 ADR
search("ADR-023")

# 2. write 覆写更新后的内容（同一 URI 原地更新）
write("viking://resources/projects/ai-dev-sop/tech/adr-023.md",
      content="ADR-023（已废弃）: ... 新决策见 ADR-042",
      tags="project=ai-dev-sop,type=decision")
```

> 文件形态的 ADR（`docs/**/ADR-*.md`）仍以文件为源；OpenViking 中的 ADR 记忆是其
> 可检索摘要，两者通过 ADR 编号对应。

---

## 6. 团队知识贡献

### 6.1 贡献流程

```
┌─────────────────────────────────────────────────────────────┐
│                    知识贡献流程                                  │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  1. 完成开发或调试                                          │
│     ↓                                                        │
│  2. 提取有价值的知识（durable 事实/决策/经验）                 │
│     ↓                                                        │
│  3. 选择 tags.type 与 topic                                  │
│     ↓                                                        │
│  4. remember 写入项目记忆池                                   │
│     ↓                                                        │
│  5. search 验证（可选）                                       │
│     ↓                                                        │
│  6. 被授权成员通过检索/会话归档自动可见                        │
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

### 6.2 贡献类型

| 类型 | tags.type | 示例 |
|------|---------------|------|
| 技术决策 | `decision` | ADR 记录 |
| 最佳实践 | `lesson` (topic=best-practices) | 代码规范 |
| 经验教训 | `lesson` | Bug 分析 |
| 工具配置 | `doc` | IDE 配置 |
| 事故报告 | `lesson` (topic=incident) | 复盘记录 |

### 6.3 贡献示例

```bash
# 贡献架构决策
remember(
  content="ADR-042: 统一使用阿里云 OSS。状态 accepted，日期 2024-07-10。
        决策: 采用 OSS 统一文件存储；封装 FileService 统一接口；STS 临时凭证。
        影响: 需要统一配置管理；考虑多账号隔离。",
  tags={"project":"ai-dev-sop", "type":"decision", "topic":"ADR,存储"}
)

# 贡献最佳实践
remember(
  content="Spring Boot 最佳实践: 1. 构造器注入代替 @Autowired; 2. @ConfigurationProperties
        管理配置; 3. @Validated 参数校验; 4. @ControllerAdvice 统一异常;
        5. 日志用占位符而非字符串拼接。",
  tags={"project":"ai-dev-sop", "type":"lesson", "topic":"best-practices,spring"}
)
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
find("viking://resources/projects/ai-dev-sop")
# → Agent 过滤 topic=onboarding 的条目 → 生成 onboarding-guide.md
```

### 7.3 新人接收流程

```
1. 按 SOP-M1 完成 OpenViking 环境接入
   ↓
2. 首次会话插件自动召回项目记忆（OpenViking 插件 + CODEBUDDY.md 规则）
   ↓
3. 向 Agent 提问 onboarding 相关问题（search 自动召回）
   ↓
4. 完成第一个任务
   ↓
5. 开始贡献团队知识（remember/write）
```

---

## 8. 团队协作最佳实践

### 8.1 记忆维护

- **定期清理**: `find` 记忆池 / Web Studio 审查过时记忆，`write` 覆写或清理
- **标签规范**: 确保 `tags.type` 准确，便于过滤统计
- **使用监控**: Web Studio 或 `ov` CLI 查看记忆树 / 会话归档

### 8.2 知识质量

- **具体性**: 提供足够的上下文和示例
- **可操作性**: 他人看后能据此行动
- **定期更新**: 过时知识用 `search` 定位后 `write` 覆写更新

### 8.3 协作文化

- **鼓励贡献**: 认可知识贡献者（通过 tags.role 记录提交者）
- **分享文化**: 有价值的信息及时入库
- **反馈机制**: 发现错误记忆及时修正

---

## 9. 验证清单

### 9.1 团队设置验证

| 检查项 | 验证方式 |
|--------|----------|
| 成员已加入 | 账号已创建并被 ACL 授权 |
| 权限配置正确 | 只读成员写入目标目录应被拒 |
| 各成员 Key 可用 | 各自 `ov health` 正常 |

### 9.2 协作验证

| 检查项 | 验证方式 |
|--------|----------|
| 知识可搜索 | 成员 A 写入 → 成员 B `search`/`find` 可召回 |
| 记忆池完整 | `find("viking://resources/projects/...")` 返回各成员记忆 |
| 会话归档可见 | `session_history` / Web Studio 可查看会话归档 |

---

## 10. 常见问题

### 10.1 无法访问记忆池

```
解决:
1. 确认 ~/.openviking/ovcli.conf 的 url/api_key 正确
2. 确认账号对目标目录有 ACL 权限（未授权目录不可见）
3. 确认 peer 绑定（仓库根 .openviking/config.json）
```

### 10.2 知识冲突

```
解决:
1. 先 search 确认是否重复
2. 同一 URI 用 write 覆写更新而非新建
3. 定期语义查重，以 write 合并
```

### 10.3 成员离职

```
解决:
1. 撤销其 ACL 授权 / 使 api_key 失效
2. 其记忆仍在项目记忆池中（tags.role 可追溯）
3. 必要时清理其个人实体记忆
```

---

*文档更新: 2026-12-11（记忆系统迁移至 OpenViking）*
*下一步: [Phase 4: AI IDE 自动化配置](./SOP-P4-automation.md)*
