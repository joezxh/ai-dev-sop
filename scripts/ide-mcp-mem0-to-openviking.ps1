#Requires -Version 5.1
<#
.SYNOPSIS
    将各 AI IDE 全局 MCP 配置中的 mem0 条目替换为 openviking。
.DESCRIPTION
    处理范围（文件不存在或无 mem0 条目时自动跳过）：
      - ~/.cursor/mcp.json      （mcpServers.mem0）
      - ~/.claude.json          （顶层 mcpServers.mem0 及各 projects.*.mcpServers.mem0）
      - ~/.codebuddy/mcp.json   （mcpServers.mem0）
      - ~/.qoder/mcp.json       （mcpServers.mem0）
      - ~/.codex/config.toml    （[mcp_servers.mem0] 段）
    api_key 自动读取自 ~/.openviking/ovcli.conf；修改前对每个文件做 .bak 备份。
    建议先关闭各 IDE 再运行，避免 IDE 退出时回写覆盖。
.EXAMPLE
    pwsh -File scripts/ide-mcp-mem0-to-openviking.ps1
#>
[CmdletBinding()]
param(
    [string]$OvcliConf = (Join-Path $HOME '.openviking/ovcli.conf'),
    [string]$ServerUrl = 'http://127.0.0.1:1933/mcp'
)

$ErrorActionPreference = 'Stop'

# ---------- 读取 OpenViking api_key ----------
if (-not (Test-Path $OvcliConf)) {
    Write-Error "未找到 OpenViking 凭证文件: $OvcliConf（请先运行官方安装器或手动创建）"
    exit 1
}
$confText = Get-Content $OvcliConf -Raw
$m = [regex]::Match($confText, '"?api_key"?\s*[:=]\s*"?([^"\r\n]+)"?')
if (-not $m.Success) {
    Write-Error "凭证文件中未找到 api_key: $OvcliConf"
    exit 1
}
$apiKey = $m.Groups[1].Value.Trim()

# ---------- JSON 配置文件处理 ----------
$jsonTargets = @(
    (Join-Path $HOME '.cursor/mcp.json'),
    (Join-Path $HOME '.claude.json'),
    (Join-Path $HOME '.codebuddy/mcp.json'),
    (Join-Path $HOME '.qoder/mcp.json')
)

$ovEntry = [pscustomobject]@{
    type        = 'http'
    url         = $ServerUrl
    transport   = 'streamable-http'
    headers     = [pscustomobject]@{ Authorization = "Bearer $apiKey" }
}

foreach ($file in $jsonTargets) {
    if (-not (Test-Path $file)) {
        Write-Host "[跳过] $file （文件不存在）"
        continue
    }
    $raw = Get-Content $file -Raw
    try {
        $obj = $raw | ConvertFrom-Json
    } catch {
        Write-Warning "[跳过] $file （JSON 解析失败: $($_.Exception.Message)）"
        continue
    }

    $changed = $false

    # 顶层 mcpServers
    if ($obj.PSObject.Properties['mcpServers']) {
        $servers = $obj.mcpServers
        if ($servers.PSObject.Properties['mem0']) {
            $servers.PSObject.Properties.Remove('mem0')
            $changed = $true
            Write-Host "[移除] $file -> mcpServers.mem0"
        }
        if ($servers.PSObject.Properties['openviking']) {
            $servers.PSObject.Properties.Remove('openviking')
        }
        $servers | Add-Member -NotePropertyName 'openviking' -NotePropertyValue $ovEntry
        $changed = $true
        Write-Host "[写入] $file -> mcpServers.openviking"
    }

    # ~/.claude.json 各项目级 mcpServers：仅清理 mem0，不注入（项目级配置由用户按需处理）
    if ($obj.PSObject.Properties['projects']) {
        foreach ($proj in $obj.projects.PSObject.Properties) {
            $pm = $proj.Value.PSObject.Properties['mcpServers']
            if ($pm -and $pm.Value.PSObject.Properties['mem0']) {
                $pm.Value.PSObject.Properties.Remove('mem0')
                $changed = $true
                Write-Host "[移除] $file -> projects.$($proj.Name).mcpServers.mem0"
            }
        }
    }

    if (-not $changed) {
        Write-Host "[跳过] $file （无 mem0 条目且无需写入）"
        continue
    }

    # 备份并写回（claude.json 保持单行紧凑格式，其余缩进 2 空格）
    Copy-Item $file "$file.bak" -Force
    if ($file -like '*\.claude.json') {
        $obj | ConvertTo-Json -Depth 100 -Compress | Set-Content $file -Encoding utf8NoBOM -NoNewline
    } else {
        $obj | ConvertTo-Json -Depth 100 | Set-Content $file -Encoding utf8NoBOM
    }
    # 回读校验 JSON 合法性
    try {
        Get-Content $file -Raw | ConvertFrom-Json | Out-Null
        Write-Host "[完成] $file （备份: $file.bak）"
    } catch {
        Write-Error "$file 写回后 JSON 校验失败，请从备份恢复: $file.bak"
        exit 1
    }
}

# ---------- codex config.toml 处理 ----------
$codexToml = Join-Path $HOME '.codex/config.toml'
if (Test-Path $codexToml) {
    $lines = Get-Content $codexToml
    $start = -1
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match '^\[\s*mcp_servers\.mem0\s*\]') { $start = $i; break }
    }
    if ($start -ge 0) {
        $end = $lines.Count
        for ($i = $start + 1; $i -lt $lines.Count; $i++) {
            if ($lines[$i] -match '^\s*\[') { $end = $i; break }
        }
        $newLines = @($lines[0..($start - 1)]) + @($lines[$end..($lines.Count - 1)])
        Copy-Item $codexToml "$codexToml.bak" -Force
        Set-Content $codexToml -Value $newLines -Encoding utf8NoBOM
        Write-Host "[完成] $codexToml 已移除 [mcp_servers.mem0] 段（备份: $codexToml.bak）"
    } else {
        Write-Host "[跳过] $codexToml （无 [mcp_servers.mem0] 段）"
    }
} else {
    Write-Host "[跳过] $codexToml （文件不存在）"
}

Write-Host ''
Write-Host '全部处理完成。请重启各 IDE 使配置生效。'