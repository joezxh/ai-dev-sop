# OpenViking CLI Alias 支持（国内版 IDE 适配）

**日期**: 2026-12-12  
**仓库**: OpenViking（子模块 `examples/agent-hook-plugin/`）  
**设计状态**: draft → 待确认  
**实施阶段**: Phase 2（根治方案，覆盖 B1+B2+B3 全部三层）  

---

## 1. 背景与问题

OpenViking agent-hook-plugin 设计时假设所有宿主的 CLI 名字与国际版一致（`qodercli`、`codebuddy`、`trae`...），但国内版 IDE 实际使用不同的 CLI 名：

| 宿主 | 官方文档/插件硬编码 | 国内版实际 CLI | 本机路径 |
|---|---|---|---|
| Qoder | `qodercli` | `qoderclicn` | `%USERPROFILE%\.qoder-cn\bin\qoderclicn\qoderclicn.exe` |
| CodeBuddy | `codebuddy` | `buddycn` | `node resources\app\out\cli.js`（CodeBuddy CN.exe CLI 被阉割，buddycn.cmd 有路径引号 bug） |

**硬编码位置**（OpenViking 仓库源码）：

| 文件 | 位置 | 硬编码 |
|---|---|---|
| `lib/cli-launch.mjs` | `resolveCliLaunch(name, options)` 函数签名 | 只接受单个 `name`，无 alias 支持 |
| `scripts/ov-memory-doctor.mjs` | CLIENTS 表 | codebuddy `cliName: "codebuddy"`、qoder `cliName: "qodercli"` |
| `lib/doctor-core.mjs` | `runCommand(command, args)` 包装 | 直接传 command 给 runCliSync |
| 官方安装器 `install.ps1` | harness 识别逻辑 | 按国际版名查 CLI |

**影响范围**：OpenViking 插件安装器在国内版 IDE 上能组装插件文件但无法校验 CLI 存在性；hook 流程正常运行（它不调用 resolveCliLaunch）；doctor 始终报 `CLI not found` 警告。

---

## 2. 方案总览（B1+B2+B3 三层覆盖）

```
┌────────────────────────────────────────────────────────────┐
│  B1. 配置层根治（lib/cli-launch.mjs）                      │
│  resolveCliLaunch 接受 aliases[]，依次尝试每个 name         │
│  ⇒ 根治所有调用点（doctor-core、codex-launch）              │
├────────────────────────────────────────────────────────────┤
│  B2. 宿主层防御（doctor.mjs CLIENTS 表 + doctor-core.mjs）  │
│  每个宿主条目加 cliAliases[]；runCommand 透传 alias        │
│  ⇒ 防御性补充，支持每个宿主独立配置                          │
├────────────────────────────────────────────────────────────┤
│  B3. 安装器层（install.ps1）                               │
│  检测国内版 IDE 安装路径，自动创建 PATH 别名                │
│  ⇒ 用户侧零感知，卸载时清理别名                              │
└────────────────────────────────────────────────────────────┘
```

三层叠加：**B1 让所有现有调用点自动支持 alias**、**B2 让每个宿主的 alias 显式声明**、**B3 让用户侧零配置即可跑通**。

---

## 3. B1 详细设计：cli-launch.mjs alias 支持

### 3.1 resolveCliLaunch 接口变更

**当前签名**：
```js
function resolveCliLaunch(name, options = {})
```

**新签名**：
```js
function resolveCliLaunch(name, { aliases, ...rest } = {})
```

**语义**：
- `aliases: string[]`（可选）：当 `name` 查找结果为 `kind: "missing"` 时，依次尝试 aliases 数组中的每个名字，返回第一个成功的 launch
- 查找顺序：`name` → `aliases[0]` → `aliases[1]` → ... → 都找不到则返回 `{ kind: "missing", command: name, ... }`（保持向后兼容）

**变更点**（仅 resolveCliLaunch 函数体）：

```js
// 伪代码：将当前 resolveCliLaunch（第 122-176 行）的主体抽到 _resolveOne
export function resolveCliLaunch(name, { aliases = [], ...rest } = {}) {
  // 先查 name
  const primary = _resolveOne(name, rest);
  if (primary.kind !== "missing") return primary;
  // name 找不到，依次查 aliases
  for (const alias of aliases) {
    const launch = _resolveOne(alias, rest);
    if (launch.kind !== "missing") return launch;
  }
  return primary; // 最终返回 name 的 missing 结果（保持 command: name 语义）
}
```

### 3.2 _resolveOne 内部函数

把当前 resolveCliLaunch 的主体逻辑（第 122-176 行）抽到 `_resolveOne(name, rest)`，新的 resolveCliLaunch 做 name → aliases 轮询。

### 3.3 向后兼容

- 不传 `aliases` 或传空数组：行为与当前完全一致
- 导出函数签名只新增一个可选参数，不影响现有调用点
- spawnCli、runCliSync、isCliAvailable 全部自动继承 alias 支持（它们内部调 resolveCliLaunch）

**调用方无需修改**：codex-launch.mjs（国外版 Codex 无国内版差异，继续只传 `name`）。

### 3.4 NPM_ENTRIES 字典扩展

NPM_ENTRIES 当前只有 codex 一个条目。如果未来某 CLI（比如 qodercli / qoderclicn 或 codebuddy / buddycn）是 npm 全局安装的，也需要在 NPM_ENTRIES 里加条目。但当前国内版 CLI 都不是 npm 安装的（qoderclicn.exe 是 native binary，buddycn 是 Electron 包装器），所以此步可延后。

---

## 4. B2 详细设计：宿主层 alias 声明

### 4.1 ov-memory-doctor.mjs CLIENTS 表

在 codebuddy 和 qoder 条目加 `cliAliases` 字段：

```js
codebuddy: {
  cliName: "codebuddy",
  cliAliases: ["buddycn"],          // ← 新增
  launcherHint: "CodeBuddy Code",
  // ...
},
qoder: {
  cliName: "qodercli",
  cliAliases: ["qoderclicn"],       // ← 新增
  launcherHint: "Qoder CLI",
  // ...
},
```

### 4.2 doctor-core.mjs runCommand

当前 runCommand 只接受 `command` 字符串。需要让它接受 alias 数组并透传给 runCliSync：

```js
export function runCommand(command, args = [], {
  timeoutMs = 10000,
  env = process.env,
  platform = process.platform,
  run = runCliSync,
  aliases = [],                      // ← 新增
} = {}) {
  const resolveOptions = {
    platform,
    pathValue: env.PATH ?? env.Path ?? "",
    aliases,                          // ← 透传
    ...(env.PATHEXT ? { pathExt: env.PATHEXT } : {}),
  };
  return run(command, args, { timeoutMs, env }, { resolveOptions });
}
```

### 4.3 doctor-core.mjs 里 CLI 检查逻辑

当前 doctor-core.mjs 里有类似 `const result = runCommand(client.cliName, ["--version"])` 的调用。改为：

```js
const result = runCommand(client.cliName, ["--version"], {
  aliases: client.cliAliases || [],   // ← 新增
});
```

### 4.4 其他宿主（trae-cn / antigravity / kimi-code 等）

**trae-cn** 的 cliName 是 `trae`，国内版 CLI 可能也是 `trae`（未确认）——暂不加 cliAliases，等实际问题出现再加。

**antigravity / kimi-code / codex** 等国际版宿主无国内版差异——不加 cliAliases，保持默认空数组。

### 4.5 host.mjs 定义

host.mjs 是纯数据定义（events/budgets/sessionPrefix/decode），不包含 CLI 查找逻辑。**不需要修改**。所有 alias 配置统一在 doctor.mjs CLIENTS 表里声明。

---

## 5. B3 详细设计：安装器自动 PATH 别名

### 5.1 检测国内版 IDE

install.ps1 在执行前检测：

```powershell
# CodeBuddy CN 检测
if (Test-Path "C:\Program Files\CodeBuddy CN") {
    # 创建 buddycn.cmd 修复版本 + codebuddy.cmd 别名
    # 放到 IDE 安装目录的 bin/ 下
}

# Qoder CN IDE 检测
if (Test-Path "C:\Program Files\Qoder CN IDE") {
    # 找到 qoderclicn.exe 所在目录（%USERPROFILE%\.qoder-cn\bin\qoderclicn\）
    # 创建 qodercli.cmd 别名
}
```

### 5.2 别名创建

对每个国内版 CLI：

```powershell
# 修复 buddycn.cmd 的路径引号 bug（它当前引用 ..\CodeBuddy CN.exe 失败）
# 改为直接调用 cli.js（与 CLI 入口一致）
Set-Content "$codebuddyBin\buddycn.cmd" @"
@echo off
setlocal
set ELECTRON_RUN_AS_NODE=1
node "%~dp0..\resources\app\out\cli.js" %*
IF %ERRORLEVEL% NEQ 0 EXIT /b %ERRORLEVEL%
endlocal
"@

# 创建 codebuddy.cmd 别名（OpenViking 安装器期望这个名）
Copy-Item "$codebuddyBin\buddycn.cmd" "$codebuddyBin\codebuddy.cmd"

# Qoder CN：创建 qodercli.cmd 别名
Set-Content "$qoderclicnDir\qodercli.cmd" @"
@echo off
call "qoderclicn.exe" %*
"@
```

### 5.3 PATH 管理

如果别名目录（`CodeBuddy\bin\` 或 `qoderclicn\`）不在 PATH，自动添加：

```powershell
$userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
if (-not $userPath.Split(';') -contains $aliasDir) {
    [Environment]::SetEnvironmentVariable('Path', "$userPath;$aliasDir", 'User')
}
```

### 5.4 卸载时清理

`--uninstall` 模式下：
- 删除 OpenViking 创建的别名 cmd 文件（`codebuddy.cmd` / `qodercli.cmd`）
- 恢复 buddycn.cmd 的原始内容（如果是我们修改过的）
- 从 PATH 移除添加的目录（如果目录是我们加的）

### 5.5 安装器改动位置

**已确认**：OpenViking 仓库包含 install.ps1 源码——位于 `examples/memory-plugin-shared/install.ps1`（远程发布版是它的打包产物）。

**改动路径**：在 fork 的 OpenViking 仓库里修改 `examples/memory-plugin-shared/install.ps1`，然后向 upstream 提 PR（或短期用 `irm https://<our-fork>/raw/main/examples/memory-plugin-shared/install.ps1 | iex` 替代官方地址）。

---

## 6. 改动文件清单（精确）

| # | 文件 | 改动量 | 改动点 |
|---|---|---|---|
| 1 | `examples/agent-hook-plugin/lib/cli-launch.mjs` | ~20 行新增 | resolveCliLaunch 抽 _resolveOne、加 aliases 轮询 |
| 2 | `examples/agent-hook-plugin/scripts/ov-memory-doctor.mjs` | ~4 行 | codebuddy/qoder CLIENTS 条目加 cliAliases |
| 3 | `examples/agent-hook-plugin/lib/doctor-core.mjs` | ~5 行 | runCommand 加 aliases 参数、CLI 检查调用透传 |
| 4 | `examples/memory-plugin-shared/install.ps1` | ~30 行 | Windows 国内版 IDE 检测 + PATH 别名创建 + 卸载清理 |

**不改动**：hosts/*/host.mjs、hooks.json、所有 flow/*.mjs、codex-launch.mjs、NPM_ENTRIES 字典。

---

## 7. 测试方案

### 7.1 cli-launch.mjs 单元测试

OpenViking 仓库应该有 cli-launch.mjs 的测试——先找出来看覆盖情况，再补 alias 测试用例：

```
test('resolveCliLaunch: name 找不到时回退到 aliases 第一个')
  → name='qodercli', aliases=['qoderclicn'], PATH 中有 qoderclicn.exe
  → 返回 kind='exe', command=qoderclicn.exe 完整路径

test('resolveCliLaunch: aliases 依次尝试，返回第一个可用的')
  → name='codebuddy', aliases=['buddycn', 'buddy-cn']
  → buddycn 不存在，buddy-cn 存在 → 返回 buddy-cn 的 launch

test('resolveCliLaunch: name 和所有 aliases 都找不到 → 保持 missing')
  → name='nonexistent', aliases=['nope1', 'nope2']
  → 返回 kind='missing', command='nonexistent'

test('resolveCliLaunch: aliases 为空数组 → 行为不变（向后兼容）')
  → name='codex', aliases=[]
  → 只查 codex，行为与改动前完全一致

test('spawnCli / runCliSync / isCliAvailable 自动继承 alias 支持')
  → 各传 aliases 参数，验证底层 resolveCliLaunch 被正确调用
```

### 7.2 doctor.mjs 集成测试

```
test('doctor CLIENTS codebuddy 条目含 cliAliases')
  → 验证 codebuddy.cliAliases === ['buddycn']

test('doctor CLIENTS qoder 条目含 cliAliases')
  → 验证 qoder.cliAliases === ['qoderclicn']

test('doctor-core runCommand 透传 aliases 给 cli-launch')
  → mock resolveCliLaunch，验证 aliases 被传入
```

### 7.3 端到端验证

在真实 Windows 机器上：

```powershell
# 1. 删除 PATH 中可能存在的 codebuddy.cmd / qodercli.cmd（测试干净环境）
# 2. 确保 qoderclicn / buddycn 只有真实二进制，没有别名
# 3. 运行 OpenViking 安装器（修改后的 install.ps1）
# 4. 验证：
#    a) codebuddy --version 成功
#    b) qodercli --version 成功
#    c) 别名 cmd 文件已创建在正确位置
#    d) PATH 已包含别名目录
# 5. 运行 qoderclicn plugin list → openviking-memory@openviking 出现
# 6. 运行 node ov-memory-doctor.mjs → 所有 ✓，无 "CLI not found" 警告
# 7. CodeBuddy CN：CLI 无 plugin 命令（被阉割），验证路径 = 重启 CodeBuddy GUI → 插件市场出现 openviking 条目，hooks.json 在 ~/.openviking/agent-integrations/codebuddy/marketplace/openviking-memory/hooks/hooks.json 下就位
```

### 7.4 回归测试

确保改动不破坏国际版宿主：

```powershell
# 模拟国际版环境（删除国内版 CLI、只装 codex/claude/cursor 等）
# 跑 doctor 对每个宿主 → 所有 CLI 检查仍正常
# trae-cn cliName='trae' → 不触发 alias 逻辑（trae 本身存在于 PATH）
```

---

## 8. 风险点与缓解

| # | 风险 | 影响 | 缓解 |
|---|---|---|---|
| R1 | aliases 参数名与未来 OpenViking 其他参数冲突 | resolveCliLaunch options 对象扩展 | 选 `aliases`（已在 B1/B2 各节统一使用，语义明确"替代正式名的备选列表"）；当前 options 参数名集合为 platform/pathValue/pathExt/execPath/comSpec/extraPaths/npmEntry/pathExists/readText，无 aliases 冲突 |
| R2 | 安装器修改后，国际版用户的 Windows 系统被误改 PATH | 用户体验 | 检测逻辑必须严格（只在 CodeBuddy CN / Qoder CN IDE 安装路径存在时才走国内版分支）；默认 `--yes` 模式不询问但输出清晰日志 |
| R3 | host.mjs 不声明 aliases 的宿主未来遇到同样问题 | 其他国内版 IDE（如 Kimi Code / DeepSeek Harness 国内版） | CLIENTS 表结构天然支持，未来加宿主时按同样模式加 cliAliases；可以在 config-schema.mjs 的 HARNESS_KEYS 里加注释 |
| R4 | buddycn.cmd 修复后，CodeBuddy 官方升级可能覆盖我们的改动 | 下次 CodeBuddy 更新后别名失效 | 安装器每次运行都重新生成别名 + 修复 buddycn.cmd，幂等操作 |

---

## 9. 实施顺序

1. **cli-launch.mjs**：抽 _resolveOne、加 aliases 轮询 → 单元测试全部通过
2. **doctor.mjs + doctor-core.mjs**：加 cliAliases、runCommand 透传 alias → 集成测试通过
3. **install.ps1**：Windows 国内版检测 + 别名创建 → 端到端验证
4. **git commit + push** → OpenViking fork 仓库
5. **向 OpenViking upstream 提 PR**（可选，取决于用户是否想贡献）

---

## 10. 与方案 A 的关系

方案 A（PATH 别名映射）是临时绕过——手动建 `codebuddy.cmd` / `qodercli.cmd` 让当前机器跑通。方案 B 是根治——修改 OpenViking 源码让安装器自动处理国内版 CLI 差异，未来所有团队成员在 Windows 上装 CodeBuddy CN / Qoder CN IDE 都能自动跑通 OpenViking 插件。

**方案 A 的改动在方案 B 完成后会被覆盖**：install.ps1 会自动重建相同位置的别名，无需手动清理。
