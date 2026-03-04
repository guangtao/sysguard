#!/bin/bash
# SysGuard 一键安装脚本

set -e

GREEN='\033[0;32m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
RESET='\033[0m'
BOLD='\033[1m'

INSTALL_DIR="/opt/sysguard"
BIN_LINK="/usr/local/bin/sysguard"

echo -e "${CYAN}"
cat << 'EOF'
  ╔══════════════════════════════════════╗
  ║     SysGuard 安装程序 v2.0          ║
  ║     Linux 系统巡检与安全监控工具     ║
  ╚══════════════════════════════════════╝
EOF
echo -e "${RESET}"

# 检查 root 权限
check_root() {
    if [ "$EUID" -ne 0 ]; then
        echo -e "${YELLOW}⚠  建议以 root 权限运行以获取完整功能${RESET}"
        echo -e "   当前以普通用户安装至 \$HOME/.local/sysguard"
        INSTALL_DIR="$HOME/.local/sysguard"
        BIN_LINK="$HOME/.local/bin/sysguard"
        mkdir -p "$HOME/.local/bin"
    fi
}

install_sysguard() {
    echo -e "${CYAN}[1/4]${RESET} 创建安装目录..."
    mkdir -p "$INSTALL_DIR"/{reports,logs}
    
    echo -e "${CYAN}[2/4]${RESET} 复制程序文件..."
    SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    cp "$SCRIPT_DIR/sysguard.sh" "$INSTALL_DIR/"
    chmod +x "$INSTALL_DIR/sysguard.sh"
    
    echo -e "${CYAN}[3/4]${RESET} 创建启动链接..."
    cat > "$BIN_LINK" << WRAPPER
#!/bin/bash
exec "${INSTALL_DIR}/sysguard.sh" "\$@"
WRAPPER
    chmod +x "$BIN_LINK"
    
    echo -e "${CYAN}[4/4]${RESET} 验证安装..."
    if [ -x "$BIN_LINK" ]; then
        echo -e "\n  ${GREEN}✓ SysGuard 安装成功！${RESET}"
        echo
        echo -e "  ${BOLD}使用方式:${RESET}"
        echo -e "  ${CYAN}sysguard${RESET}          启动交互式菜单"
        echo -e "  ${CYAN}sysguard --scan${RESET}   执行完整扫描"
        echo -e "  ${CYAN}sysguard --help${RESET}   查看帮助"
        echo
        echo -e "  ${GRAY}报告保存至: ${INSTALL_DIR}/reports/${RESET}"
        echo
        
        read -rp "  是否立即启动？[Y/n]: " launch
        if [[ ! "$launch" =~ ^[Nn]$ ]]; then
            exec "$BIN_LINK"
        fi
    else
        echo -e "  ${RED}✗ 安装失败${RESET}"
        exit 1
    fi
}

check_root
install_sysguard
