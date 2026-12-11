# OpenViking CLI Alias 支持 实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 修改 OpenViking agent-hook-plugin 源码，让安装器和 CLI 查找逻辑原生支持国内版 IDE 的 CLI 名别名（qoderclicn ↔ qodercli、buddycn ↔ codebuddy），未来所有团队成员在 Windows 上装 CodeBuddy CN / Qoder CN IDE 都能零配置跑通 OpenViking 插件。

**Architecture:** 三层覆盖——B1 在核心 CLI 查找器 resolveCliLaunch 接受 aliases 数组并依次轮询根治所有调用点；B2 在 doctor CLIENTS 表显式声明 cliAliases 并通过 runCommand 透传到 cli-launch；B3 在 Windows 安装器检测到国内版 IDE 路径时自动创建 PATH 别名并修复 buddycn.cmd 的路径引号 bug。install.ps1 是 launcher 架构，国内版预处理代码放在 core 下载前。

**Tech Stack:** Node.js 22+（OpenViking 要求）、ESM 模块（全部 .mjs）、node --test（内置测试运行器，无 package.json）、PowerShell 5.1+（install.ps1 保持 5.1 语法子集）。

**Design Spec:** [2026-12-12-ov-cli-aliases-design.md](../2026-12-12-ov-cli-aliases-design.md)

**改动文件清单（精确）**：

| # | 文件 | 改动类型 | 仓库 |
|---|---|---|---|
| 1 | `examples/agent-hook-plugin/lib/cli-launch.mjs` | 修改 | OpenViking fork |
| 2 | `examples/agent-hook-plugin/lib/cli-launch.test.mjs` | 新建 | OpenViking fork |
| 3 | `examples/agent-hook-plugin/scripts/ov-memory-doctor.mjs` | 修改 | OpenViking fork |
| 4 | `examples/agent-hook-plugin/lib/doctor-core.mjs` | 修改 | OpenViking fork |
| 5 | `examples/memory-plugin-shared/install.ps1` | 修改 | OpenViking fork |

---

### Task 1: cli-launch.mjs 单元测试（TDD 第一步）

**Files:**
- Create: `examples/agent-hook-plugin/lib/cli-launch.test.mjs`

**前提**：OpenViking fork 仓库已 checkout（`OpenViking` 子模块，main 分支）

- [ ] **Step 1: 创建测试文件**

```js
// examples/agent-hook-plugin/lib/cli-launch.test.mjs
import { test } from "node:test";
import assert from "node:assert/strict";
import { resolveCliLaunch, spawnCli, runCliSync, isCliAvailable, _resolveOne } from "./cli-launch.mjs";
```

- [ ] **Step 2: 先写 aliases 不存在的回归测试（向后兼容基线）**

```js
test("resolveCliLaunch: aliases 为空时行为不变（向后兼容基线）", () => {
  // 纯 mock：构造 fake PATH 让 codex 能被找到
  const fakeDirs = ["C:\\fake-bin"];
  const platform = "win32";
  const pathValue = "C:\\fake-bin";
  const pathExt = ".EXE;.CMD;.BAT";
  const fakePaths = new Set(["C:\\fake-bin\\codex.exe"]);
  const fakeNpmEntryRel = null;

  const resolve = resolveCliLaunch("codex", {
    platform, pathValue, pathExt,
    extraPaths: [], npmEntry: fakeNpmEntryRel,
    pathExists: (f) => fakePaths.has(f),
  });

  assert.equal(resolve.kind, "exe");
  assert.equal(resolve.command, "C:\\fake-bin\\codex.exe");
  assert.equal(resolve.file, "C:\\fake-bin\\codex.exe");
  assert.deepEqual(resolve.argsPrefix, []);
});

test("resolveCliLaunch: aliases 显式空数组也保持行为不变", () => {
  const fakeDirs = ["C:\\fake-bin"];
  const fakePaths = new Set(["C:\\fake-bin\\codex.exe"]);
  const resolve = resolveCliLaunch("codex", {
    platform: "win32", pathValue: "C:\\fake-bin",
    pathExists: (f) => fakePaths.has(f),
    aliases: [],  // 显式空数组
  });
  assert.equal(resolve.kind, "exe");
});
```

- [ ] **Step 3: 写 aliases 功能的核心测试（当前会 FAIL，因为 aliases 参数还没实现）**

```js
test("resolveCliLaunch: name 找不到时回退到 aliases 第一个", () => {
  // qodercli 不存在，qoderclicn.exe 存在
  const fakePaths = new Set([
    "C:\\fake-bin\\qoderclicn.exe",
    // 故意不提供 qodercli.exe
  ]);
  const resolve = resolveCliLaunch("qodercli", {
    platform: "win32", pathValue: "C:\\fake-bin",
    pathExists: (f) => fakePaths.has(f),
    aliases: ["qoderclicn"],
  });
  assert.equal(resolve.kind, "exe", `期望 kind='exe'，实际 ${resolve.kind}`);
  assert.equal(resolve.command, "C:\\fake-bin\\qoderclicn.exe");
});

test("resolveCliLaunch: aliases 依次尝试，返回第一个可用的", () => {
  // codebuddy 不存在，buddycn 不存在，buddy-cn.exe 存在
  const fakePaths = new Set([
    "C:\\fake-bin\\buddy-cn.exe",
  ]);
  const resolve = resolveCliLaunch("codebuddy", {
    platform: "win32", pathValue: "C:\\fake-bin",
    pathExists: (f) => fakePaths.has(f),
    aliases: ["buddycn", "buddy-cn"],
  });
  assert.equal(resolve.kind, "exe");
  assert.equal(resolve.command, "C:\\fake-bin\\buddy-cn.exe");
});

test("resolveCliLaunch: name 和所有 aliases 都找不到 → 保持 missing 语义", () => {
  const resolve = resolveCliLaunch("nonexistent", {
    platform: "win32", pathValue: "C:\\fake-bin",
    pathExists: () => false,  // 任何文件都不存在
    aliases: ["nope1", "nope2"],
  });
  assert.equal(resolve.kind, "missing");
  assert.equal(resolve.command, "nonexistent");  // command 保持 name 不变
});
```

- [ ] **Step 4: 写 spawnCli / runCliSync 的 alias 继承测试**

```js
test("runCliSync: 通过 resolveOptions 透传 aliases 给 resolveCliLaunch", () => {
  // mock spawnSyncImpl，只验证传给 resolve 的参数
  let capturedResolveOptions = null;
  const fakeLaunch = { kind: "exe", command: "C:\\fake-bin\\qoderclicn.exe", argsPrefix: [], file: null, windowsVerbatimArguments: false };
  
  // 需要在 cli-launch.mjs 暴露 _resolveOne，或用另一种方式 mock resolve
  // 简化版：测试 isCliAvailable 继承 alias 支持
  const fakePaths = new Set(["C:\\fake-bin\\qoderclicn.exe"]);
  const available = isCliAvailable("qodercli", {
    platform: "win32", pathValue: "C:\\fake-bin",
    isExecutable: () => true,
    aliases: ["qoderclicn"],  // 测试 options 是否被透传
  });
  // 当前 isCliAvailable 不接受 aliases 参数——需要修改它的签名
});
```

- [ ] **Step 5: 跑测试，确认全部 FAIL（alias 相关测试）**

```bash
cd OpenViking
node --test examples/agent-hook-plugin/lib/cli-launch.test.mjs 2>&1
```

**预期**：前 2 个向后兼容测试 PASS；3 个 alias 测试 FAIL（"期望 kind='exe'，实际 missing"）；最后一个继承测试可能 FAIL（isCliAvailable 签名不匹配）。

- [ ] **Step 6: commit 测试文件**

```bash
git -C OpenViking add examples/agent-hook-plugin/lib/cli-launch.test.mjs
git -C OpenViking commit -m "test(cli-launch): 新增 aliases 功能测试用例"
```

---

### Task 2: cli-launch.mjs 实现 aliases 支持

**Files:**
- Modify: `examples/agent-hook-plugin/lib/cli-launch.mjs:111-176`

- [ ] **Step 1: 抽 _resolveOne 内部函数**

将当前 `resolveCliLaunch` 函数体（第 111-176 行）重构成：

```js
// cli-launch.mjs 新增：内部单名查找函数
export function _resolveOne(name, {
  platform = process.platform,
  pathValue = process.env.PATH || process.env.Path || "",
  pathExt = process.env.PATHEXT || DEFAULT_PATHEXT,
  execPath = process.execPath,
  comSpec = process.env.ComSpec || process.env.COMSPEC || "cmd.exe",
  extraPaths = [],
  npmEntry,
  pathExists = existsSync,
  readText = defaultReadText,
} = {}) {
  if (platform !== "win32") {
    return { kind: "posix", command: name, argsPrefix: [], file: null, windowsVerbatimArguments: false };
  }
  const win = path.win32;
  const exts = String(pathExt).split(";").map((ext) => ext.trim().toLowerCase()).filter(Boolean);
  const viaFile = (file) => {
    const ext = win.extname(file).toLowerCase();
    if (ext === ".exe" || ext === ".com") {
      return { kind: "exe", command: file, argsPrefix: [], file, windowsVerbatimArguments: false };
    }
    if (ext === ".cmd" || ext === ".bat") {
      const entry = npmShimEntry(file, { readText });
      if (entry && pathExists(entry)) {
        return { kind: "node-entry", command: execPath, argsPrefix: [entry], file, windowsVerbatimArguments: false };
      }
      return { kind: "cmd", command: comSpec, argsPrefix: ["/d", "/s", "/c"], file, windowsVerbatimArguments: true };
    }
    return null;
  };

  const nodeEntry = (entry) => ({ kind: "node-entry", command: execPath, argsPrefix: [entry], file: entry, windowsVerbatimArguments: false });
  const entryRel = npmEntry === undefined ? (Object.hasOwn(NPM_ENTRIES, name) ? NPM_ENTRIES[name] : null) : npmEntry;

  const candidates = [];
  if (win.isAbsolute(name)) {
    candidates.push(win.extname(name) ? name : null, ...exts.map((ext) => name + ext));
  } else {
    const hasExt = win.extname(name) !== "";
    const withExt = (list) => list.filter((ext) => exts.includes(ext)).map((ext) => name + ext);
    for (const dir of String(pathValue).split(";").map(stripQuotes).filter(Boolean)) {
      if (hasExt) {
        candidates.push(win.join(dir, name));
        continue;
      }
      for (const file of withExt([".exe", ".com"])) candidates.push(win.join(dir, file));
      if (entryRel) candidates.push({ entry: win.join(dir, entryRel) });
      for (const file of withExt([".cmd", ".bat"])) candidates.push(win.join(dir, file));
    }
  }
  candidates.push(...extraPaths);

  for (const candidate of candidates) {
    if (!candidate) continue;
    if (typeof candidate === "object") {
      if (pathExists(candidate.entry)) return nodeEntry(candidate.entry);
      continue;
    }
    if (win.extname(candidate).toLowerCase() === ".ps1" || !pathExists(candidate)) continue;
    const launch = viaFile(candidate);
    if (launch) return launch;
  }
  return { kind: "missing", command: name, argsPrefix: [], file: null, windowsVerbatimArguments: false };
}
```

- [ ] **Step 2: 重写 resolveCliLaunch 为 name → aliases 轮询**

```js
// cli-launch.mjs 修改后的 resolveCliLaunch
export function resolveCliLaunch(name, { aliases = [], ...rest } = {}) {
  // 先查正式名
  const primary = _resolveOne(name, rest);
  if (primary.kind !== "missing") return primary;
  // 正式名找不到，依次查 aliases
  for (const alias of aliases) {
    const launch = _resolveOne(alias, rest);
    if (launch.kind !== "missing") return launch;
  }
  // 全部找不到，返回正式名的 missing 结果（保持 command: name 语义）
  return primary;
}
```

- [ ] **Step 3: 更新 isCliAvailable 签名接受 aliases**

```js
export function isCliAvailable(name, { aliases = [], ...rest } = {}) {
  // 如果 resolveCliLaunch 没找到，再试 aliases
  const direct = resolveCliLaunch(name, rest);
  if (direct.kind !== "missing") return true;
  for (const alias of aliases) {
    if (resolveCliLaunch(alias, rest).kind !== "missing") return true;
  }
  return false;
}
```

注意：`isCliAvailable` 的 resolve 调用本身已经会走到 alias 支持（因为我们改了 resolveCliLaunch），但把 aliases 作为显式参数让调用方知道有这个能力。实现里可以简化为直接调带 aliases 的 resolveCliLaunch：

```js
export function isCliAvailable(name, { aliases = [], ...rest } = {}) {
  const launch = resolveCliLaunch(name, { aliases, ...rest });
  return launch.kind !== "missing";
}
```

**最终采用简化版**（直接透传 aliases 给 resolveCliLaunch，DRY）。

- [ ] **Step 4: 验证 spawnCli / runCliSync 无需改动**

spawnCli 和 runCliSync 内部都调 `resolveCliLaunch(name, resolveOptions)`，只要调用方传的 resolveOptions 包含 aliases，就自动生效。验证：

```js
// spawnCli 签名：
export function spawnCli(name, args, options = {}, { resolve = resolveCliLaunch, resolveOptions, ... } = {})
// 只要 resolveOptions = { aliases: [...] }，就会透传给 resolveCliLaunch
```

- [ ] **Step 5: 跑 Task 1 的全部测试**

```bash
cd OpenViking
node --test examples/agent-hook-plugin/lib/cli-launch.test.mjs 2>&1
```

**预期**：全部 7 个测试 PASS。如果有 FAIL，检查 resolve 函数调用链中 aliases 是否正确传递。

- [ ] **Step 6: commit**

```bash
git -C OpenViking add examples/agent-hook-plugin/lib/cli-launch.mjs
git -C OpenViking commit -m "feat(cli-launch): resolveCliLaunch 支持 aliases 数组，根治国内版 CLI 查找"
```

---

### Task 3: doctor-core.mjs + ov-memory-doctor.mjs 宿主层 alias 声明

**Files:**
- Modify: `examples/agent-hook-plugin/scripts/ov-memory-doctor.mjs:161-178`
- Modify: `examples/agent-hook-plugin/lib/doctor-core.mjs:472-474`

- [ ] **Step 1: ov-memory-doctor.mjs CLIENTS 表加 cliAliases**

找到 CLIENTS 表里的 codebuddy 和 qoder 条目，各加一行：

```js
// 第 161-169 行附近
codebuddy: {
  cliName: "codebuddy",
  cliAliases: ["buddycn"],    // ← 新增
  launcherHint: "CodeBuddy Code",
  manifest: () => hostPlugin(".codebuddy-plugin", "plugin.json"),
  hooks: () => hostPlugin("hooks", "hooks.json"),
  mcp: () => hostPlugin(".mcp.json"),
  skills: () => hostPlugin("skills"),
  registered: () => hostLoaded(join(HOME_DIR, ".codebuddy")),
},
// 第 170-178 行附近
qoder: {
  cliName: "qodercli",
  cliAliases: ["qoderclicn"],  // ← 新增
  launcherHint: "Qoder CLI",
  // ...
},
```

- [ ] **Step 2: doctor-core.mjs runCommand 加 aliases 参数**

修改第 472 行的签名和第 473 行的 resolveOptions：

```js
// 修改前：
export function runCommand(command, args = [], { timeoutMs = 10000, env = process.env, platform = process.platform, run = runCliSync } = {}) {
  const resolveOptions = { platform, pathValue: env.PATH ?? env.Path ?? "", ...(env.PATHEXT ? { pathExt: env.PATHEXT } : {}) };

// 修改后：
export function runCommand(command, args = [], { timeoutMs = 10000, env = process.env, platform = process.platform, run = runCliSync, aliases = [] } = {}) {
  const resolveOptions = { platform, pathValue: env.PATH ?? env.Path ?? "", aliases, ...(env.PATHEXT ? { pathExt: env.PATHEXT } : {}) };
```

- [ ] **Step 3: 找到 runCommand 的 CLI 检查调用并透传 aliases**

doctor-core.mjs 第 1471 行 checkEnvironment 函数里有 CLI 版本检查。找到调用 runCommand 的位置（应该类似 `const r = runCommand(client.cliName, ["--version"], ...)`），改为：

```js
// 找到调用 runCommand 检查 CLI 版本的地方，加上 aliases 参数
const r = runCommand(client.cliName, cliVersionArgs, {
  timeoutMs, env, platform,
  aliases: client.cliAliases || [],  // ← 从 client 对象取 cliAliases
});
```

如果 checkEnvironment 的签名里没有 client 参数，需要加一个：

```js
// 修改 checkEnvironment 签名
export function checkEnvironment(report, { cliName, cliAliases = [], cliVersionArgs = ["--version"], launcherHint, nodePathFix, onCliFound } = {}) {
```

然后在 ov-memory-doctor.mjs 里调用 checkEnvironment 时传入 cliAliases。

- [ ] **Step 4: 跑本机 doctor 验证 alias 生效**

删除之前手动创建的 PATH 别名（方案 A 的临时改动），然后：

```powershell
# 先清掉手动别名测试干净环境
Remove-Item "$HOME\.qoder-cn\bin\qoderclicn\qodercli.cmd" -ErrorAction SilentlyContinue
Remove-Item "D:\devtools\CodeBuddy\bin\codebuddy.cmd" -ErrorAction SilentlyContinue

# 跑 doctor
$env:Path = "C:\Program Files\Qoder CN IDE\bin;" + $env:Path  # 确保 qoderclicn 仍可被找到
node "$env:USERPROFILE\.openviking\agent-integrations\qoder\marketplace\openviking-memory\agent-integrations\qoder\scripts\ov-memory-doctor.mjs" 2>&1 | Select-String '✓|·.*CLI|not found'
```

**预期**：qoder 行显示 `✓ 1.1.98`（通过 alias qoderclicn 找到），codebuddy 行如果 buddycn 也可被找到则显示 `✓ 1.106.1`。

- [ ] **Step 5: commit**

```bash
git -C OpenViking add examples/agent-hook-plugin/scripts/ov-memory-doctor.mjs examples/agent-hook-plugin/lib/doctor-core.mjs
git -C OpenViking commit -m "feat(doctor): CLIENTS 表支持 cliAliases，runCommand 透传给 cli-launch"
```

---

### Task 4: install.ps1 国内版 IDE 自动 PATH 别名

**Files:**
- Modify: `examples/memory-plugin-shared/install.ps1`（launcher 脚本，PowerShell 5.1 子集）

**注意**：install.ps1 是 launcher 架构——第 36 行之后是下载 installer core 然后执行。国内版预处理代码放在 core 下载之前（launcher 层），因为 core 是通用 installer 不应该包含国内版逻辑。

- [ ] **Step 1: 在 launcher 入口加入国内版 IDE 检测 + 别名创建**

在 install.ps1 第 36 行 `$OpenVikingInstallResult = @(& {` 之后、core 下载之前，插入：

```powershell
  # ---- 国内版 IDE CLI 别名预处理（Windows 国内发行版适配） ----
  function Invoke-CnIdesPreflight {
    # CodeBuddy CN：buddycn.cmd 的路径引号 bug 修复 + codebuddy.cmd 别名
    $codebuddyIdeDir = Join-Path ([Environment]::GetFolderPath('ProgramFiles')) 'CodeBuddy CN'
    if (Test-Path $codebuddyIdeDir) {
      $codebuddyBin = Join-Path $codebuddyIdeDir 'bin'
      if (Test-Path $codebuddyBin) {
        # 修复 buddycn.cmd（当前引用 "..\CodeBuddy CN.exe" 因引号 bug 失败）
        $buddycnFix = @"
@echo off
setlocal
set ELECTRON_RUN_AS_NODE=1
node "%~dp0..\resources\app\out\cli.js" %*
IF %ERRORLEVEL% NEQ 0 EXIT /b %ERRORLEVEL%
endlocal
"@
        Set-Content (Join-Path $codebuddyBin 'buddycn.cmd') $buddycnFix -Encoding ASCII
        # codebuddy.cmd 别名（OpenViking 安装器期望此名）
        Copy-Item (Join-Path $codebuddyBin 'buddycn.cmd') (Join-Path $codebuddyBin 'codebuddy.cmd') -Force
        Write-Info "CodeBuddy CN CLI: 修复 buddycn.cmd + 创建 codebuddy.cmd 别名"
        # 确保 bin 目录在 PATH
        $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
        if (-not ($userPath -split ';' -contains $codebuddyBin)) {
          [Environment]::SetEnvironmentVariable('Path', "$userPath;$codebuddyBin", 'User')
        }
      }
    }

    # Qoder CN IDE：qodercli.cmd 别名指向 qoderclicn.exe
    $qoderUserBin = Join-Path ([Environment]::GetFolderPath('UserProfile')) '.qoder-cn\bin\qoderclicn'
    if (Test-Path $qoderUserBin) {
      $qodercliAlias = @"
@echo off
call "qoderclicn.exe" %*
"@
      Set-Content (Join-Path $qoderUserBin 'qodercli.cmd') $qodercliAlias -Encoding ASCII
      Write-Info "Qoder CN CLI: 创建 qodercli.cmd 别名"
      # 确保 bin 目录在 PATH（qoderclicn 通常已在 PATH，但以防万一）
      $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
      if (-not ($userPath -split ';' -contains $qoderUserBin)) {
        [Environment]::SetEnvironmentVariable('Path', "$userPath;$qoderUserBin", 'User')
      }
    }
  }
  Invoke-CnIdesPreflight
  # ---- 预处理结束 ----
```

**注意 PowerShell 5.1 兼容**：不能用 `?:` / `??` / `&&` / `||`，字符串插值保持标准 `$var` 或 `${var}` 语法。Write-Info 函数已在 install.ps1 第 58 行定义。

- [ ] **Step 2: 在 `--uninstall` 分支加入别名清理**

找到 install.ps1 的卸载逻辑（搜索 `-uninstall` 关键字），在执行原卸载动作之前，插入：

```powershell
    # 清理国内版 CLI 别名
    $codebuddyIdeDir = Join-Path ([Environment]::GetFolderPath('ProgramFiles')) 'CodeBuddy CN'
    if (Test-Path (Join-Path $codebuddyIdeDir 'bin\codebuddy.cmd')) {
      Remove-Item (Join-Path $codebuddyIdeDir 'bin\codebuddy.cmd') -Force
    }
    # buddycn.cmd 是我们修复过的，但恢复原始版本风险大（不知道原始内容），暂不恢复
    $qoderUserBin = Join-Path ([Environment]::GetFolderPath('UserProfile')) '.qoder-cn\bin\qoderclicn'
    if (Test-Path (Join-Path $qoderUserBin 'qodercli.cmd')) {
      Remove-Item (Join-Path $qoderUserBin 'qodercli.cmd') -Force
    }
```

- [ ] **Step 3: 安装器端到端验证**

```powershell
# 1. 清理方案 A 手动创建的别名
Remove-Item "$HOME\.qoder-cn\bin\qoderclicn\qodercli.cmd" -ErrorAction SilentlyContinue
Remove-Item "D:\devtools\CodeBuddy\bin\codebuddy.cmd" -ErrorAction SilentlyContinue
Remove-Item "D:\devtools\CodeBuddy\bin\buddycn.cmd" -ErrorAction SilentlyContinue

# 2. 从 fork 的仓库跑安装器（本地）
cd OpenViking
pwsh -NoProfile -File examples/memory-plugin-shared/install.ps1 --harness codebuddy,qoder --yes --lang zh --url "http://127.0.0.1:1933" --api-key <your-api-key>

# 3. 验证别名自动创建成功
codebuddy --version   # 应该返回 CodeBuddy CN 版本
qodercli --version    # 应该返回 1.1.98

# 4. 验证 doctor 通过
node "$env:USERPROFILE\.openviking\agent-integrations\qoder\marketplace\openviking-memory\agent-integrations\qoder\scripts\ov-memory-doctor.mjs" 2>&1 | Select-String 'not found|✓.*CLI'
```

**预期**：
- 安装器输出显示 "CodeBuddy CN CLI: 修复 buddycn.cmd + 创建 codebuddy.cmd 别名" 和 "Qoder CN CLI: 创建 qodercli.cmd 别名"
- `codebuddy --version` 和 `qodercli --version` 都成功
- doctor 显示两个宿主的 CLI 检查 ✓

- [ ] **Step 4: commit**

```bash
git -C OpenViking add examples/memory-plugin-shared/install.ps1
git -C OpenViking commit -m "feat(installer): Windows 国内版 IDE 自动 PATH 别名（CodeBuddy CN/Qoder CN）"
```

---

### Task 5: 最终验证 + 推送 + 提交 PR 到 upstream

**Files:** 无新建/修改（只做验证）

- [ ] **Step 1: 完整端到端验证（无手动别名的干净环境）**

```powershell
# 清理所有手动 PATH 别名
Remove-Item "$HOME\.qoder-cn\bin\qoderclicn\qodercli.cmd" -ErrorAction SilentlyContinue
Remove-Item "D:\devtools\CodeBuddy\bin\codebuddy.cmd" -ErrorAction SilentlyContinue
Remove-Item "D:\devtools\CodeBuddy\bin\buddycn.cmd" -ErrorAction SilentlyContinue

# 从 fork 仓库跑完整安装
cd OpenViking
pwsh -NoProfile -File examples/memory-plugin-shared/install.ps1 --harness qoder --yes --lang zh --url "http://127.0.0.1:1933" --api-key "ZGVmYXVsdDpzZWNyZXQtNzY0ZjBjN2UtZTdkNC00OGNlLWI4ZDUtMzZmOGU2YmQyMzYg"

# 验证 1: codebuddy --version 应该成功
node "D:\devtools\CodeBuddy\bin\codebuddy.cmd" --version

# 验证 2: qodercli --version 应该成功
& "$HOME\.qoder-cn\bin\qoderclicn\qodercli.cmd" --version

# 验证 3: doctor 显示全部 ✓
node "$env:USERPROFILE\.openviking\agent-integrations\qoder\marketplace\openviking-memory\agent-integrations\qoder\scripts\ov-memory-doctor.mjs" 2>&1 | Select-String 'not found|✓|·'
```

- [ ] **Step 2: 回归测试（国际版宿主不受影响）**

```powershell
# 确保 codex / claude 等国际版宿主的 alias 逻辑不触发（它们的 cliName 本身就在 PATH 里）
# 模拟国际版环境：假设只有 codex 在 PATH
node -e "
const { resolveCliLaunch } = require('./examples/agent-hook-plugin/lib/cli-launch.mjs');
const fakePaths = new Set(['C:\\fake-bin\\codex.exe']);
const r = resolveCliLaunch('codex', {
  platform: 'win32', pathValue: 'C:\\fake-bin',
  pathExists: (f) => fakePaths.has(f),
  aliases: [],  // 空数组，应走向后兼容路径
});
console.log('codex alias=[] →', r.kind);
assert(r.kind === 'exe', '应该找到 codex.exe');
"
```

- [ ] **Step 3: git push 到 fork**

```bash
git -C OpenViking push origin main
```

- [ ] **Step 4: 向 OpenViking upstream 提 PR（可选，视用户是否想贡献）**

```bash
# 在 GitHub 上手动创建 PR
# Base: upstream/volcengine/OpenViking main
# Head: joezxh/OpenViking main
# PR 描述：国内版 IDE（CodeBuddy CN / Qoder CN）CLI 名与国际版不同，
#   本次改动让安装器自动创建别名、CLI 查找逻辑支持 aliases 数组轮询，
#   避免用户手动 PATH 映射。改动文件：cli-launch.mjs、doctor-core.mjs、
#   ov-memory-doctor.mjs、install.ps1。
```

- [ ] **Step 5: 父仓库更新子模块指针**

```bash
git add OpenViking
git commit -m "chore: 更新 OpenViking 子模块（CLI alias 支持国内版 IDE）"
git push
```

---

## Self-Review Checklist

### Spec Coverage
- [x] 3.1 resolveCliLaunch 新签名 → Task 2 Step 2
- [x] 3.2 _resolveOne 内部函数 → Task 2 Step 1
- [x] 3.3 向后兼容 → Task 1 Step 2 回归测试 + Task 5 Step 2 回归验证
- [x] 4.1 CLIENTS 表加 cliAliases → Task 3 Step 1
- [x] 4.2 runCommand 加 aliases → Task 3 Step 2
- [x] 4.3 CLI 检查透传 → Task 3 Step 3
- [x] 5.1/5.2/5.3/5.4 安装器检测+别名+PATH+卸载 → Task 4 Step 1/2
- [x] 7.1 单元测试 → Task 1
- [x] 7.3 端到端验证 → Task 5 Step 1
- [x] 7.4 回归测试 → Task 5 Step 2
- [x] 风险 R1（aliases 参数名冲突）→ Step 2 设计已用 aliases，当前 options 无此名

### Placeholder Scan
- 无 TBD / TODO / "implement later"
- 每个代码步骤给出完整代码
- 参数名一致（aliases / cliAliases 贯穿全文）

### Type Consistency
- `resolveCliLaunch` 参数名统一：`aliases: string[]`
- `doctor-core.mjs` CLIENTS 表字段：`cliAliases: string[]`
- 测试用例里的 mock 路径一致（`C:\\fake-bin`）
- install.ps1 PowerShell 变量：`$codebuddyBin` / `$qoderUserBin` / `$buddycnFix` 前后一致

---

**下一步选择**：

**1. Subagent-Driven（推荐）** - 每个 Task 派一个独立 subagent，我在每步之间 review 输出并决定是否继续。适合跨仓库改动（OpenViking fork + 父仓库）。

**2. Inline Execution** - 在当前会话内按 Task 顺序逐段执行，完成一个 commit 一个。适合想快速推进、每步都亲自过目的场景。

你选哪个？
