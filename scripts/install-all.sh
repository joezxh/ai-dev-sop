#!/bin/bash
# install-all.sh - OpenViking 记忆系统一键安装脚本
#
# 旧自托管记忆方案已于 2026-12 移除，记忆功能统一由 OpenViking 提供
# （子模块 OpenViking/，Docker 部署，默认端口 1933）。
#
# 使用方法:
#   ./install-all.sh [选项]
#
# 选项:
#   --skip-openviking    跳过 OpenViking 服务安装
#   --help               显示帮助
#
# 仅负责 OpenViking 服务端安装/启动；IDE 接入（插件 + MCP + 凭证）
# 请使用 OpenViking 官方安装器，见 docs/ide-config/ide-mcp-templates.md。

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# 默认配置
SKIP_OPENVIKING=false

show_help() {
    cat << EOF
${BLUE}OpenViking 记忆系统一键安装脚本${NC}

${YELLOW}使用方法:${NC}
    $0 [选项]

${YELLOW}选项:${NC}
    --skip-openviking    跳过 OpenViking 服务安装
    --help               显示此帮助信息

${YELLOW}示例:${NC}
    $0                                # 完整安装（启动 OpenViking 服务）

EOF
}

while [[ $# -gt 0 ]]; do
    case $1 in
        --skip-openviking)  SKIP_OPENVIKING=true; shift ;;
        --help)             show_help; exit 0 ;;
        *) echo -e "${RED}未知选项: $1${NC}"; show_help; exit 1 ;;
    esac
done

print_header()  { echo ""; echo -e "${BLUE}========================================${NC}"; echo -e "${BLUE}  $1${NC}"; echo -e "${BLUE}========================================${NC}"; echo ""; }
print_success() { echo -e "${GREEN}✓ $1${NC}"; }
print_info()    { echo -e "${YELLOW}ℹ $1${NC}"; }
print_error()   { echo -e "${RED}✗ $1${NC}"; }

check_command() {
    if ! command -v $1 &> /dev/null; then
        print_error "$1 未安装"; return 1
    fi
    print_success "$1 已安装"; return 0
}

check_port() {
    local port=$1 service=$2
    if lsof -Pi :$port -sTCP:LISTEN -t >/dev/null 2>&1 || netstat -an | grep -q ":$port.*LISTEN"; then
        print_info "$service (端口 $port) 已在运行，跳过"; return 0
    fi
    return 1
}

# ========== OpenViking 服务安装 ==========
install_openviking() {
    if [ "$SKIP_OPENVIKING" = true ]; then
        print_info "跳过 OpenViking 服务安装"; return
    fi

    print_header "安装 OpenViking"

    if ! check_command docker; then
        print_error "请先安装 Docker: https://docs.docker.com/get-docker/"
        exit 1
    fi

    local ovDir="$(dirname "$0")/../OpenViking"
    if [ ! -f "$ovDir/docker-compose.yml" ]; then
        print_error "缺少 OpenViking 子模块，请先执行: git submodule update --init OpenViking"
        exit 1
    fi

    if ! check_port 1933 "OpenViking"; then
        print_info "启动 OpenViking (端口 1933)..."
        cd "$ovDir"

        docker compose up -d
        print_info "等待 OpenViking 启动..."
        sleep 10

        if curl -sf "http://localhost:1933/health" > /dev/null 2>&1; then
            print_success "OpenViking 安装成功"
        else
            print_error "OpenViking 启动失败，请检查日志"
            docker compose logs --tail 50
        fi
        cd - > /dev/null
    fi
}

# ========== 验证 ==========
verify_install() {
    print_header "验证安装"

    if [ "$SKIP_OPENVIKING" = false ]; then
        print_info "检查 OpenViking..."
        if curl -sf "http://localhost:1933/health" > /dev/null 2>&1; then
            print_success "OpenViking: http://localhost:1933 ✓"
        else
            print_error "OpenViking: http://localhost:1933 ✗"
        fi
    fi
}

main() {
    print_header "OpenViking 记忆系统一键安装"

    install_openviking
    verify_install

    print_header "安装完成"
    echo -e "${GREEN}下一步:${NC}"
    echo "  1. 接入 IDE：运行 OpenViking 官方安装器"
    echo "     macOS/Linux: curl -fsSL https://openviking.ai/install | bash"
    echo "     Windows PowerShell: irm https://openviking.ai/install.ps1 | iex"
    echo "     或按模板手动配置 MCP：docs/ide-config/ide-mcp-templates.md"
    echo "  2. 配置 ~/.openviking/ovcli.conf（url / api_key / account，勿入库）"
    echo ""
    echo -e "${BLUE}详细文档: docs/quick-ref/openviking-manual.md${NC}"
    echo ""
}

main