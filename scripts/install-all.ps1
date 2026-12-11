# install-all.ps1 - OpenViking 记忆系统一键安装脚本 (Windows)
#
# 旧自托管记忆方案已于 2026-12 移除，记忆功能统一由 OpenViking 提供
# （子模块 OpenViking/，Docker 部署，默认端口 1933）。
#
# 使用方法:
#   .\install-all.ps1 [-SkipOpenViking]
#
# 仅负责 OpenViking 服务端安装/启动；IDE 接入（插件 + MCP + 凭证）
# 请使用 OpenViking 官方安装器，见 docs/ide-config/ide-mcp-templates.md。

param(
    [switch]$SkipOpenViking
)

$ErrorActionPreference = "Stop"

function Write-Header([string]$t) {
    Write-Host ""; Write-Host "========================================" -ForegroundColor Blue
    Write-Host "  $t" -ForegroundColor Blue
    Write-Host "========================================" -ForegroundColor Blue; Write-Host ""
}
function Write-Info([string]$m)    { Write-Host "i $m" -ForegroundColor Yellow }
function Write-Ok([string]$m)      { Write-Host "`u{2713} $m" -ForegroundColor Green }
function Write-Fail([string]$m)    { Write-Host "x $m" -ForegroundColor Red }

# ========== OpenViking 服务安装 ==========
function Install-OpenViking {
    if ($SkipOpenViking) { Write-Info "跳过 OpenViking 服务安装"; return }

    Write-Header "安装 OpenViking"

    if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
        Write-Fail "请先安装 Docker: https://docs.docker.com/get-docker/"; exit 1
    }

    $ovDir = Join-Path $PSScriptRoot "..\OpenViking"
    if (-not (Test-Path (Join-Path $ovDir "docker-compose.yml"))) {
        Write-Fail "缺少 OpenViking 子模块，请先执行: git submodule update --init OpenViking"; exit 1
    }

    $listening = Get-NetTCPConnection -LocalPort 1933 -State Listen -ErrorAction SilentlyContinue
    if (-not $listening) {
        Write-Info "启动 OpenViking (端口 1933)..."
        Push-Location $ovDir
        docker compose up -d
        Write-Info "等待 OpenViking 启动..."
        Start-Sleep -Seconds 10
        try {
            Invoke-WebRequest "http://localhost:1933/health" -UseBasicParsing -TimeoutSec 15 | Out-Null
            Write-Ok "OpenViking 安装成功"
        } catch {
            Write-Fail "OpenViking 启动失败，请检查日志: docker compose logs --tail 50"
        }
        Pop-Location
    } else {
        Write-Info "OpenViking (端口 1933) 已在运行，跳过"
    }
}

# ========== 验证 ==========
function Test-Install {
    Write-Header "验证安装"
    if (-not $SkipOpenViking) {
        try {
            Invoke-WebRequest "http://localhost:1933/health" -UseBasicParsing -TimeoutSec 5 | Out-Null
            Write-Ok "OpenViking: http://localhost:1933"
        } catch { Write-Fail "OpenViking: http://localhost:1933 未响应" }
    }
}

# ========== 主流程 ==========
Write-Header "OpenViking 记忆系统一键安装"
Install-OpenViking
Test-Install

Write-Header "安装完成"
Write-Host "下一步:"
Write-Host "  1. 接入 IDE：运行 OpenViking 官方安装器"
Write-Host "     macOS/Linux: curl -fsSL https://openviking.ai/install | bash"
Write-Host "     Windows PowerShell: irm https://openviking.ai/install.ps1 | iex"
Write-Host "     或按模板手动配置 MCP：docs/ide-config/ide-mcp-templates.md"
Write-Host "  2. 配置 ~/.openviking/ovcli.conf（url / api_key / account，勿入库）"
Write-Host ""
Write-Host "详细文档: docs/quick-ref/openviking-manual.md"