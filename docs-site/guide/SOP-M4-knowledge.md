# SOP-M4: 知识沉淀指南

> **版本**: v2.0
> **适用阶段**: 开发流程 M4 - 知识沉淀
> **目标读者**: 开发者
> **沉淀方式**: **OpenViking** 沉淀——Agent 自动提交（MCP `remember`/`write`）+ Web Studio 人工浏览，
> AI 归纳/蒸馏由 Agent 在会话内完成（会话记录由插件自动归档）。

---

## 1. 概述

### 1.1 目标

将开发过程中的知识结构化沉淀，写入 OpenViking 项目记忆池
`viking://resources/projects/<project>/` 供团队复用。

### 1.2 OpenViking 沉淀模式

```
┌─────────────────────────────────────────────────────────────────┐
│                   OpenViking 知识沉淀                            │
├───────────────────────────┬─────────────────────────────────────┤
│   Agent 自动提交            │     Web Studio 人工管理              │
│   (MCP remember/write)    │     (localhost:1933)                │
├───────────────────────────┼─────────────────────────────────────┤
│  ✓ 会话归档（插件自动）     │  ✓ 浏览 / 检索 / 标签过滤            │
│  ✓ 决策与事实记录          │  ✓ `ov` CLI 读写                    │
│  ✓ 最佳实践 / 经验教训      │  ✓ 按 ACL 权限过滤                   │
│  ✓ 文档类内容 write 落树    │  ✓ 记忆树目录化管理                   │
└───────────────────────────┴─────────────────────────────────────┘
```

---

## 2. 分类体系（tags.type）

### 2.1 类型说明

| type 标签 | 说明 | 内容类型 | 示例 |
|------|------|----------|------|
| `decision` | 决策 | ADR、方案取舍 | "选择 EntityGraph 而非 DTO 投影" |
| `doc` | 事实/规范 | 技术决策、架构约束、接口文档 | "我们使用 PostgreSQL 作为主数据库" |
| `lesson` | 经验/发现 | 性能问题、Bug 根因、建议 | "发现 N+1 查询问题，使用 EntityGraph 解决" |
| `minutes` | 会议纪要 | 架构评审 / 回顾结论 | Sprint 回顾关键结论 |

> 偏好与个人事实用 `remember` 直接写入记忆池（语义检索覆盖，不强制 type）；
> 会话留痕由插件自动归档，无需手动逐轮提交。

### 2.2 作用域约定

| 维度 | 取值 | 示例 |
|------|------|------|
| 个人归属 | 账号（`~/.openviking/ovcli.conf`） | 按账号 ACL 权限过滤 |
| 项目归属 | peer（git 仓库派生） | `ai-dev-sop` → `viking://resources/projects/ai-dev-sop/` |
| 关联主题 | `tags`（project / type / topic / role） | `{"project":"ai-dev-sop","type":"decision","topic":"支付"}` |

---

## 3. 知识归纳（AI 辅助）

### 3.1 适用场景

- 架构评审会议后
- 技术方案讨论后
- Bug 分析会议后
- Sprint 回顾后

### 3.2 归纳流程

```
┌─────────────────────────────────────────────────────────────┐
│                  会话归纳流程 (Agent + OpenViking)               │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  1. 对 Agent 提供会议纪要 / 会话上下文                        │
│     ↓                                                        │
│  2. 要求 Agent 归纳关键信息（事实/决策/发现/偏好/建议）        │
│     ↓                                                        │
│  3. Agent 逐条组织为自然语言陈述                              │
│     ↓                                                        │
│  4. 逐条 remember(content=..., tags={...}) 提交               │
│     （文档/纪要类内容用 write 写入目录树）                     │
│     ↓                                                        │
│  5. search 验证写入结果                                       │
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

### 3.3 归纳结果示例

```
fact:      决定使用 DDD 架构模式；用户模块采用 CQRS 读写分离
decision:  订单模块使用 Saga 模式处理分布式事务
note:      当前单体架构难以支持高并发，需要提前规划微服务拆分
preference: 团队倾向于使用注解式事务；偏好 Lombok 简化代码
note(建议): 新模块建议直接从 DDD Template 创建；跨模块调用优先事件驱动
```

---

## 4. 知识蒸馏（深度提炼）

### 4.1 适用场景

- 性能问题解决后
- 复杂 Bug 修复后
- 技术难点突破后

### 4.2 蒸馏流程

```
1. Agent 回顾解决过程（问题 → 原因 → 方案 → 验证）
   ↓
2. 提炼为 3 类知识：
   - knowledge_fragments → type=note
   - decisions           → type=decision
   - tech_debt           → type=note（正文标注"技术债务"）
   ↓
3. 逐条 remember（含上下文与建议，tags.type=lesson/decision）
   ↓
4. search 验证
```

### 4.3 蒸馏结果示例

**知识碎片（type=note）**：
```
使用 @EntityGraph 注解可以解决 N+1 查询问题，配合 @QueryHints 实现加载超时控制。
来源: OrderService 优化过程
```

**决策记录（type=decision）**：
```
选择 EntityGraph 而非 DTO 投影：EntityGraph 更灵活，可动态控制加载深度，
适合复杂聚合根场景。上下文: 用户模块订单查询优化。
```

**技术债务（type=note）**：
```
[技术债务] 历史代码未使用批量操作：早期实现存在 for 循环内单条查询，影响中等。
建议重构为 MyBatis-Plus batch 操作。
```

---

## 5. 手动添加记忆

### 5.1 添加架构决策

```bash
remember(
  content="ADR-001: 选择 PostgreSQL 作为主数据库。原因: 1. 支持 JSONB 类型，适合灵活 schema;
        2. pgvector 支持向量存储; 3. 团队熟悉度高。决策日期: 2024-01-15，决策者: 技术委员会",
  tags={"project":"ai-dev-sop", "type":"decision"}
)
```

### 5.2 添加最佳实践

```bash
remember(
  content="API 错误处理规范: 1. 使用统一的 ErrorResponse 结构; 2. HTTP 状态码遵循语义
        (4xx 客户端错误 / 5xx 服务端错误); 3. 错误消息对用户友好，内部日志记录详细堆栈;
        4. 敏感信息脱敏处理",
  tags={"project":"ai-dev-sop", "type":"doc"}
)
```

### 5.3 添加经验教训

```bash
remember(
  content="支付模块优化经验: 使用 Redis 分布式锁解决并发重复支付; 幂等键设计 orderId+timestamp;
        补偿机制为定时任务扫描超时订单; 幂等性通过唯一索引保证",
  tags={"project":"ai-dev-sop", "type":"lesson"}
)
```

### 5.4 标签

OpenViking 支持标签：通过 `remember` / `write` 的 `tags` 参数携带
（如 `{"project":"ai-dev-sop","type":"doc","topic":"支付"}`），
文件命名规范见 `OpenViking 使用手册` §5.3；`ls` 支持按标签过滤。

---

## 6. 沉淀最佳实践

### 6.1 选择合适的内容

| 内容类型 | 是否沉淀 | 说明 |
|----------|----------|------|
| 架构评审结论 | ✅ type=decision/doc | 归纳决策和共识 |
| Bug 根因分析 | ✅ type=lesson | 根因 + 修复方案 |
| 性能优化经验 | ✅ type=lesson | 方案 + 数据 |
| 日常开发琐事 | ❌ | 不够 durable，不要入库 |

### 6.2 提交流程

```
1. 确认内容质量（具体、可操作、有上下文）
   ↓
2. 组织为自然语言陈述
   ↓
3. remember 提交（OpenViking 按内容去重，重复提交安全）
   ↓
4. search 验证写入结果
```

---

## 7. 知识质量标准

### 7.1 高质量知识特征

| 特征 | 说明 | 示例 |
|------|------|------|
| 具体 | 有明确的上下文 | "使用 @EntityGraph 解决 N+1" |
| 可操作 | 他人能据此行动 | "在 OrderRepository 方法上加注解" |
| 有价值 | 避免显而易见的内容 | "不要使用 SELECT *" |
| 结构化 | 有清晰的组织 | "问题→原因→解决方案" |

### 7.2 应该避免的内容

- 过于显而易见的常识
- 无法验证的猜测
- 与已有记忆重复的内容（先 `search` 查重）
- 缺乏上下文的孤立信息

### 7.3 知识更新

```bash
# 1. 找到旧记忆
search("<旧记忆关键词>")

# 2. 读取全文确认
read("viking://resources/projects/<project>/tech/<file>.md")

# 3. write 覆写更新后的内容（同一 URI 即原地更新）
write("viking://resources/projects/<project>/tech/<file>.md",
      content="更新后的内容...", tags={"project":"ai-dev-sop", "type":"decision"})
```

---

## 8. 验证清单

### 8.1 内容验证

| 检查项 | 验证方式 |
|--------|----------|
| 类型正确 | `tags.type` 与内容匹配 |
| 内容完整 | 包含必要的上下文 |
| 可操作性 | 他人看后知道如何行动 |

### 8.2 流程验证

```bash
# 查看写入结果
find("viking://resources/projects/ai-dev-sop")

# 搜索验证
search("API 错误处理")

# Web Studio 人工复核
# http://localhost:1933 → 记忆树 → 按标签过滤
```

---

## 9. 常见问题

### 9.1 归纳结果质量差

```
原因: 会话内容不够丰富
解决: 提供更完整的上下文（会议纪要/决策记录），让 Agent 分主题归纳
```

### 9.2 检索不到刚写入的记忆

```
原因: 作用域不一致（账号 / peer / 目录权限不匹配）
解决: 统一使用 ~/.openviking/ovcli.conf 凭证与 .openviking/config.json 中的 peer id
```

### 9.3 重复提交

```
解决: OpenViking 按内容去重，重复提交不会产生重复内容；
     语义重复的记忆建议定期用 search 查重后以 write 覆写合并
```

---

*文档更新: 2026-09-18*
*下一步: [SOP-M5: 团队协作](./SOP-M5-collaboration.md)*
