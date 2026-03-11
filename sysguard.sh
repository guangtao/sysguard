#!/bin/bash
# ============================================================
#  SysGuard - Linux System Inspector & Security Monitor
#  Version: 2.1
#  Usage: bash sysguard.sh [--scan|--report|--monitor|--help]
#  Enhanced: Multi-OS Support + Network Traffic Analysis
# ============================================================

# ── 颜色定义 ──────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
WHITE='\033[1;37m'
GRAY='\033[0;90m'
BOLD='\033[1m'
DIM='\033[2m'
RESET='\033[0m'
BG_RED='\033[41m'
BG_GREEN='\033[42m'
BG_YELLOW='\033[43m'
BG_BLUE='\033[44m'

# ── 全局变量 ──────────────────────────────────────────────────
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPORTS_DIR="${SCRIPT_DIR}/reports"
LOGS_DIR="${SCRIPT_DIR}/logs"
TIMESTAMP=$(date '+%Y%m%d_%H%M%S')
REPORT_FILE="${REPORTS_DIR}/sysguard_${TIMESTAMP}.txt"
SECURITY_EVENTS=0
WARNINGS=0
CRITICAL=0
TERM_WIDTH=$(tput cols 2>/dev/null || echo 80)

# ── 工具函数 ──────────────────────────────────────────────────
mkdir -p "$REPORTS_DIR" "$LOGS_DIR"

print_banner() {
    clear
    echo -e "${CYAN}"
    cat << 'EOF'
  ███████╗██╗   ██╗███████╗ ██████╗ ██╗   ██╗ █████╗ ██████╗ ██████╗
  ██╔════╝╚██╗ ██╔╝██╔════╝██╔════╝ ██║   ██║██╔══██╗██╔══██╗██╔══██╗
  ███████╗ ╚████╔╝ ███████╗██║  ███╗██║   ██║███████║██████╔╝██║  ██║
  ╚════██║  ╚██╔╝  ╚════██║██║   ██║██║   ██║██╔══██║██╔══██╗██║  ██║
  ███████║   ██║   ███████║╚██████╔╝╚██████╔╝██║  ██║██║  ██║██████╔╝
  ╚══════╝   ╚═╝   ╚══════╝ ╚═════╝  ╚═════╝ ╚═╝  ╚═╝╚═╝  ╚═╝╚═════╝
EOF
    echo -e "${RESET}"
    printf "${GRAY}%*s${RESET}\n" $(( (TERM_WIDTH + 28) / 2 )) "Linux System Inspector & Security Monitor v2.1"
    printf "${GRAY}%*s${RESET}\n" $(( (TERM_WIDTH + 20) / 2 )) "Scan Time: $(date '+%Y-%m-%d %H:%M:%S')"
    echo
}

separator() {
    local char="${1:-─}"
    local color="${2:-$GRAY}"
    printf "${color}"
    printf '%*s' "$TERM_WIDTH" '' | tr ' ' "$char"
    printf "${RESET}\n"
}

section_header() {
    local title="$1"
    local icon="$2"
    echo
    separator "═" "$CYAN"
    echo -e "  ${CYAN}${icon}  ${BOLD}${WHITE}${title}${RESET}"
    separator "═" "$CYAN"
}

info_line() {
    local key="$1"
    local value="$2"
    local color="${3:-$WHITE}"
    printf "  ${GRAY}%-28s${RESET} ${color}%s${RESET}\n" "${key}:" "${value}"
}

status_badge() {
    local status="$1"
    local msg="$2"
    case "$status" in
        OK)      echo -e "  ${BG_GREEN}${WHITE} ✓ OK ${RESET} ${msg}" ;;
        WARN)    echo -e "  ${BG_YELLOW}${WHITE} ⚠ WARN ${RESET} ${YELLOW}${msg}${RESET}"; ((WARNINGS++)) ;;
        CRIT)    echo -e "  ${BG_RED}${WHITE} ✗ CRIT ${RESET} ${RED}${msg}${RESET}"; ((CRITICAL++)) ;;
        INFO)    echo -e "  ${BG_BLUE}${WHITE} ℹ INFO ${RESET} ${CYAN}${msg}${RESET}" ;;
        SEC)     echo -e "  ${MAGENTA}🔴 [SECURITY] ${RED}${msg}${RESET}"; ((SECURITY_EVENTS++)) ;;
    esac
}

log_to_file() {
    echo "$*" | sed 's/\x1b\[[0-9;]*m//g' >> "$REPORT_FILE"
}

progress_bar() {
    local current=$1 total=$2 width=${3:-40}
    local filled=$(( current * width / total ))
    local empty=$(( width - filled ))
    local pct=$(( current * 100 / total ))
    
    local color="$GREEN"
    [ $pct -gt 70 ] && color="$YELLOW"
    [ $pct -gt 90 ] && color="$RED"
    
    printf "  ["
    printf "${color}%${filled}s${RESET}" '' | tr ' ' '█'
    printf "%${empty}s" '' | tr ' ' '░'
    printf "] ${color}%3d%%${RESET}" "$pct"
}

spinner_start() {
    local msg="$1"
    local pid_file="/tmp/sysguard_spinner_$$"
    (
        local i=0
        local chars=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
        while [ -f "$pid_file" ]; do
            printf "\r  ${CYAN}${chars[$i]}${RESET} ${msg}"
            i=$(( (i+1) % 10 ))
            sleep 0.1
        done
        printf "\r  ${GREEN}✓${RESET} ${msg}%-20s\n" ""
    ) &
    echo $! > "$pid_file"
    echo "$pid_file"
}

spinner_stop() {
    local pid_file="$1"
    rm -f "$pid_file" 2>/dev/null
    sleep 0.2
}

# ══════════════════════════════════════════════════════════════
# 操作系统检测函数（增强版）
# ══════════════════════════════════════════════════════════════
detect_os_type() {
    local os_type="Unknown"
    local os_version=""
    
    if [ -f /etc/os-release ]; then
        . /etc/os-release
        case "$ID" in
            ubuntu|debian)
                os_type="Ubuntu/Debian"
                os_version="$VERSION_ID"
                ;;
            centos|rhel|rocky|almalinux)
                os_type="CentOS/RHEL"
                os_version="$VERSION_ID"
                ;;
            openeuler|euler)
                os_type="openEuler"
                os_version="$VERSION_ID"
                ;;
            kylin)
                os_type="Kylin"
                os_version="$VERSION_ID"
                ;;
            *)
                os_type="$ID"
                os_version="$VERSION_ID"
                ;;
        esac
        echo "$os_type|$os_version|$PRETTY_NAME"
    elif [ -f /etc/redhat-release ]; then
        local content=$(cat /etc/redhat-release)
        if echo "$content" | grep -qi "centos"; then
            os_type="CentOS"
        elif echo "$content" | grep -qi "red hat"; then
            os_type="RHEL"
        fi
        os_version=$(echo "$content" | grep -oP '\d+\.\d+' | head -1)
        echo "$os_type|$os_version|$content"
    else
        echo "Unknown||$(uname -s)"
    fi
}

# ══════════════════════════════════════════════════════════════
# 模块1: 系统基本信息（增强版）
# ══════════════════════════════════════════════════════════════
scan_system_info() {
    section_header "系统基础信息" "🖥️"
    
    local os_name kernel arch hostname uptime_str cpu_model cpu_cores mem_total mem_used mem_pct
    
    # OS 信息（增强检测）
    local os_info=$(detect_os_type)
    local os_type=$(echo "$os_info" | cut -d'|' -f1)
    local os_ver=$(echo "$os_info" | cut -d'|' -f2)
    os_name=$(echo "$os_info" | cut -d'|' -f3)
    
    # 特殊标记国产操作系统
    local os_badge=""
    case "$os_type" in
        "openEuler"|"Kylin")
            os_badge="${GREEN}[国产OS]${RESET} "
            ;;
    esac
    
    kernel=$(uname -r)
    arch=$(uname -m)
    hostname=$(hostname -f 2>/dev/null || hostname)
    
    # Uptime
    if command -v uptime &>/dev/null; then
        uptime_str=$(uptime -p 2>/dev/null || uptime | awk -F'up ' '{print $2}' | cut -d',' -f1,2)
    fi
    
    # CPU
    cpu_model=$(grep "model name" /proc/cpuinfo 2>/dev/null | head -1 | cut -d':' -f2 | xargs)
    cpu_cores=$(nproc 2>/dev/null || grep -c processor /proc/cpuinfo)
    
    # 内存
    mem_total=$(free -m | awk '/^Mem:/{print $2}')
    mem_used=$(free -m | awk '/^Mem:/{print $3}')
    mem_pct=$(( mem_used * 100 / (mem_total + 1) ))
    
    info_line "主机名" "$hostname" "$GREEN"
    info_line "操作系统" "$os_name" "$CYAN"
    info_line "内核版本" "$kernel" "$CYAN"
    info_line "系统架构" "$arch"
    info_line "运行时长" "$uptime_str" "$GREEN"
    info_line "CPU 型号" "$cpu_model"
    info_line "CPU 核心数" "${cpu_cores} 核"
    
    echo
    printf "  ${GRAY}%-28s${RESET}" "内存使用:"
    progress_bar "$mem_used" "$mem_total"
    printf "  ${GRAY}%s/%s MB${RESET}\n" "$mem_used" "$mem_total"
    
    # 磁盘使用
    echo
    echo -e "  ${GRAY}磁盘分区使用情况:${RESET}"
    df -h 2>/dev/null | awk 'NR>1 && /^\// {
        gsub(/%/,"",$5)
        pct=$5+0
        color="\033[0;32m"
        if(pct>70) color="\033[1;33m"
        if(pct>90) color="\033[0;31m"
        printf "  \033[0;90m  %-20s\033[0m %s%s%%\033[0m (%s used / %s total)\n", $6, color, $5, $3, $2
    }'
    
    # 保存到报告
    {
        echo "=== 系统基础信息 ==="
        echo "主机名: $hostname"
        echo "操作系统: $os_name"
        echo "内核版本: $kernel"
        echo "架构: $arch"
        echo "CPU: $cpu_model ($cpu_cores cores)"
        echo "内存: ${mem_used}MB / ${mem_total}MB (${mem_pct}%)"
        echo ""
    } >> "$REPORT_FILE"
    
    # 检查内存告警
    if [ "$mem_pct" -gt 90 ]; then
        status_badge "CRIT" "内存使用率 ${mem_pct}% 超过90%阈值！"
    elif [ "$mem_pct" -gt 75 ]; then
        status_badge "WARN" "内存使用率 ${mem_pct}% 偏高"
    else
        status_badge "OK" "内存使用率 ${mem_pct}% 正常"
    fi
}

# ══════════════════════════════════════════════════════════════
# 模块2: 网络信息
# ══════════════════════════════════════════════════════════════
scan_network() {
    section_header "网络状态" "🌐"
    
    # IP 地址
    echo -e "  ${GRAY}网络接口:${RESET}"
    if command -v ip &>/dev/null; then
        ip addr show 2>/dev/null | awk '
        /^[0-9]+:/ { iface=$2; sub(/:$/,"",iface) }
        /inet / && !/127.0.0.1/ {
            printf "  \033[0;90m  %-12s\033[0m \033[0;36m%s\033[0m\n", iface, $2
        }'
    fi
    
    # 路由
    local gateway
    gateway=$(ip route 2>/dev/null | awk '/default/{print $3; exit}')
    [ -n "$gateway" ] && info_line "默认网关" "$gateway" "$CYAN"
    
    # DNS
    local dns
    dns=$(grep nameserver /etc/resolv.conf 2>/dev/null | awk '{print $2}' | tr '\n' ' ')
    [ -n "$dns" ] && info_line "DNS 服务器" "$dns"
    
    # 开放端口
    echo
    echo -e "  ${GRAY}监听端口 (TOP 10):${RESET}"
    if command -v ss &>/dev/null; then
        ss -tlnp 2>/dev/null | awk 'NR>1 {
            printf "  \033[0;90m  %-10s %-22s %s\033[0m\n", $1, $4, $6
        }' | head -10
    elif command -v netstat &>/dev/null; then
        netstat -tlnp 2>/dev/null | awk 'NR>2 {
            printf "  \033[0;90m  %-8s %-22s %s\033[0m\n", $1, $4, $7
        }' | head -10
    fi
    
    # 外部连接数统计
    local conn_count=0
    if command -v ss &>/dev/null; then
        conn_count=$(ss -tn 2>/dev/null | grep -c ESTAB || echo 0)
    fi
    info_line "当前建立连接数" "$conn_count"
    
    # 检查敏感端口
    echo
    local risky_ports=("23" "21" "512" "513" "514" "1433" "3306" "5432" "6379" "27017")
    for port in "${risky_ports[@]}"; do
        if ss -tlnp 2>/dev/null | grep -q ":${port} " || netstat -tlnp 2>/dev/null | grep -q ":${port} "; then
            status_badge "SEC" "检测到高风险端口开放: ${port} (可能暴露敏感服务)"
            echo "  [SECURITY] 高风险端口开放: ${port}" >> "$REPORT_FILE"
        fi
    done
    
    [ "$conn_count" -gt 500 ] && status_badge "WARN" "活跃连接数 ${conn_count} 偏高，请检查是否存在异常连接"
}

# ══════════════════════════════════════════════════════════════
# 模块3: 进程与负载
# ══════════════════════════════════════════════════════════════
scan_processes() {
    section_header "进程与系统负载" "⚙️"
    
    # 负载均衡
    local load1 load5 load15
    read load1 load5 load15 _ < /proc/loadavg
    local cpu_cores
    cpu_cores=$(nproc)
    
    info_line "系统负载 (1/5/15min)" "${load1} / ${load5} / ${load15}"
    
    local load_int=${load1%.*}
    if [ "$load_int" -gt "$((cpu_cores * 2))" ]; then
        status_badge "CRIT" "系统负载 ${load1} 极高，超过CPU核心数 ${cpu_cores} 的两倍！"
    elif [ "$load_int" -gt "$cpu_cores" ]; then
        status_badge "WARN" "系统负载 ${load1} 高于CPU核心数 ${cpu_cores}"
    else
        status_badge "OK" "系统负载 ${load1} 正常"
    fi
    
    # CPU 使用率 top 5 进程
    echo
    echo -e "  ${GRAY}CPU占用 TOP 5:${RESET}"
    ps aux --sort=-%cpu 2>/dev/null | awk 'NR>1 && NR<=6 {
        printf "  \033[0;90m  %5.1f%%  %-8s  %s\033[0m\n", $3, $1, $11
    }'
    
    # 内存占用 top 5
    echo
    echo -e "  ${GRAY}内存占用 TOP 5:${RESET}"
    ps aux --sort=-%mem 2>/dev/null | awk 'NR>1 && NR<=6 {
        printf "  \033[0;90m  %5.1f%%  %-8s  %s\033[0m\n", $4, $1, $11
    }'
    
    # 僵尸进程
    local zombie_count
    zombie_count=$(ps aux 2>/dev/null | awk '$8=="Z"' | wc -l)
    info_line "僵尸进程数" "$zombie_count"
    [ "$zombie_count" -gt 0 ] && status_badge "WARN" "发现 ${zombie_count} 个僵尸进程"
    
    {
        echo "=== 系统负载 ==="
        echo "Load Average: $load1 $load5 $load15"
        echo "CPU Cores: $cpu_cores"
        echo "Zombie Processes: $zombie_count"
        echo ""
    } >> "$REPORT_FILE"
}

# ══════════════════════════════════════════════════════════════
# 模块4: 安全检查
# ══════════════════════════════════════════════════════════════
scan_security() {
    section_header "安全状态检查" "🔒"
    
    # SSH 配置检查
    echo -e "  ${BOLD}SSH 安全配置:${RESET}"
    local sshd_config="/etc/ssh/sshd_config"
    if [ -f "$sshd_config" ]; then
        local root_login permit_empty
        root_login=$(grep -i "^PermitRootLogin" "$sshd_config" | awk '{print $2}')
        permit_empty=$(grep -i "^PermitEmptyPasswords" "$sshd_config" | awk '{print $2}')
        
        if [ -z "$root_login" ] || [ "$root_login" = "yes" ]; then
            status_badge "SEC" "SSH 允许 Root 直接登录 (PermitRootLogin=${root_login:-default})"
            echo "  [SECURITY] SSH 允许 Root 登录" >> "$REPORT_FILE"
        else
            status_badge "OK" "SSH Root 登录已禁用 (${root_login})"
        fi
        
        if [ "$permit_empty" = "yes" ]; then
            status_badge "SEC" "SSH 允许空密码登录！极高安全风险"
        else
            status_badge "OK" "SSH 空密码登录已禁用"
        fi
        
        # SSH 端口
        local ssh_port
        ssh_port=$(grep -i "^Port" "$sshd_config" | awk '{print $2}')
        if [ -z "$ssh_port" ] || [ "$ssh_port" = "22" ]; then
            status_badge "WARN" "SSH 使用默认端口 22，建议修改为非标准端口"
        else
            status_badge "OK" "SSH 使用非标准端口 ${ssh_port}"
        fi
    fi
    
    # 防火墙状态
    echo
    echo -e "  ${BOLD}防火墙状态:${RESET}"
    if command -v ufw &>/dev/null; then
        local ufw_status
        ufw_status=$(ufw status 2>/dev/null | head -1 | awk '{print $2}')
        if [ "$ufw_status" = "active" ]; then
            status_badge "OK" "UFW 防火墙已启用"
        else
            status_badge "WARN" "UFW 防火墙未启用"
        fi
    elif command -v firewall-cmd &>/dev/null; then
        if firewall-cmd --state 2>/dev/null | grep -q running; then
            status_badge "OK" "FirewallD 防火墙已启用"
        else
            status_badge "WARN" "FirewallD 防火墙未运行"
        fi
    elif command -v iptables &>/dev/null; then
        local rules_count
        rules_count=$(iptables -L 2>/dev/null | grep -c "^Chain\|^target" || echo 0)
        if [ "$rules_count" -gt 3 ]; then
            status_badge "OK" "IPTables 已配置 (${rules_count} 条规则)"
        else
            status_badge "WARN" "IPTables 规则为空，防火墙可能未配置"
        fi
    else
        status_badge "INFO" "未检测到防火墙工具 (ufw/firewalld/iptables)"
    fi
    
    # SUID 文件检查
    echo
    echo -e "  ${BOLD}SUID/SGID 文件检查:${RESET}"
    local suid_count
    suid_count=$(find /usr/bin /usr/sbin /bin /sbin -perm /4000 2>/dev/null | wc -l)
    info_line "SUID 文件数量" "$suid_count"
    if [ "$suid_count" -gt 20 ]; then
        status_badge "WARN" "SUID 文件数量 ${suid_count} 偏多，建议审查"
    fi
    
    # /etc/passwd 检查 - 空密码账户
    echo
    echo -e "  ${BOLD}用户账户安全:${RESET}"
    local empty_pwd_users
    empty_pwd_users=$(awk -F: '($2 == "" || $2 == "!!" || $2 == "!") && $1 != "root" {print $1}' /etc/shadow 2>/dev/null | tr '\n' ' ')
    if [ -n "$empty_pwd_users" ]; then
        status_badge "SEC" "发现无密码账户: ${empty_pwd_users}"
    fi
    
    # 特权用户检查 (uid=0)
    local root_users
    root_users=$(awk -F: '$3==0{print $1}' /etc/passwd 2>/dev/null | grep -v "^root$" | tr '\n' ' ')
    if [ -n "$root_users" ]; then
        status_badge "SEC" "发现非root的UID=0账户: ${root_users}"
        echo "  [SECURITY] 发现可疑UID=0账户: ${root_users}" >> "$REPORT_FILE"
    else
        status_badge "OK" "无异常 UID=0 账户"
    fi
    
    # 最近登录失败记录
    echo
    echo -e "  ${BOLD}认证失败记录 (最近10条):${RESET}"
    if [ -f /var/log/auth.log ]; then
        grep "Failed password\|authentication failure" /var/log/auth.log 2>/dev/null | tail -5 | while read -r line; do
            echo -e "  ${RED}  [!]${RESET} ${GRAY}${line:0:100}${RESET}"
            ((SECURITY_EVENTS++))
        done
    elif [ -f /var/log/secure ]; then
        grep "Failed password\|authentication failure" /var/log/secure 2>/dev/null | tail -5 | while read -r line; do
            echo -e "  ${RED}  [!]${RESET} ${GRAY}${line:0:100}${RESET}"
        done
    fi
    
    # 暴力破解检测
    local fail_count=0
    if [ -f /var/log/auth.log ]; then
        fail_count=$(grep -c "Failed password" /var/log/auth.log 2>/dev/null || echo 0)
    elif [ -f /var/log/secure ]; then
        fail_count=$(grep -c "Failed password" /var/log/secure 2>/dev/null || echo 0)
    fi
    
    if [ "$fail_count" -gt 100 ]; then
        status_badge "SEC" "检测到大量SSH认证失败 (${fail_count} 次)，可能存在暴力破解攻击！"
        echo "  [SECURITY] 大量SSH认证失败: ${fail_count}次" >> "$REPORT_FILE"
    elif [ "$fail_count" -gt 20 ]; then
        status_badge "WARN" "SSH 认证失败次数较多 (${fail_count} 次)"
    fi
    
    {
        echo "=== 安全检查 ==="
        echo "SSH Root Login: ${root_login:-default}"
        echo "SSH 认证失败次数: $fail_count"
        echo "SUID文件数: $suid_count"
        echo ""
    } >> "$REPORT_FILE"
}

# ══════════════════════════════════════════════════════════════
# 模块5: 系统日志快速分析
# ══════════════════════════════════════════════════════════════
scan_logs() {
    section_header "系统日志分析" "📋"
    
    # 内核错误
    echo -e "  ${BOLD}内核错误/告警 (最近5条):${RESET}"
    if command -v dmesg &>/dev/null; then
        dmesg --level=err,crit,alert,emerg 2>/dev/null | tail -5 | while read -r line; do
            echo -e "  ${RED}  [KERN]${RESET} ${GRAY}${line:0:110}${RESET}"
        done
        
        # OOM 检测
        local oom_count
        oom_count=$(dmesg 2>/dev/null | grep -c "Out of memory\|oom-kill" || echo 0)
        if [ "$oom_count" -gt 0 ]; then
            status_badge "CRIT" "检测到 OOM Killer 事件 ${oom_count} 次！系统内存严重不足"
            echo "  [CRITICAL] OOM事件: ${oom_count}次" >> "$REPORT_FILE"
        fi
    fi
    
    # Systemd 失败服务
    echo
    echo -e "  ${BOLD}失败的系统服务:${RESET}"
    if command -v systemctl &>/dev/null; then
        local failed_services
        failed_services=$(systemctl --failed --no-legend 2>/dev/null | awk '{print $2}' | head -5)
        if [ -n "$failed_services" ]; then
            echo "$failed_services" | while read -r svc; do
                status_badge "WARN" "服务失败: ${svc}"
            done
        else
            status_badge "OK" "所有系统服务运行正常"
        fi
    fi
    
    # 系统日志关键字扫描
    echo
    echo -e "  ${BOLD}关键事件扫描:${RESET}"
    local log_files=("/var/log/syslog" "/var/log/messages" "/var/log/kern.log")
    local keywords=("error" "critical" "panic" "segfault" "killed" "corruption")
    
    for logfile in "${log_files[@]}"; do
        if [ -f "$logfile" ] && [ -r "$logfile" ]; then
            for kw in "${keywords[@]}"; do
                local count
                count=$(grep -ci "$kw" "$logfile" 2>/dev/null | tail -1 || echo 0)
                if [ "$count" -gt 50 ]; then
                    status_badge "WARN" "${logfile##*/}: 发现 ${count} 条 '${kw}' 事件"
                fi
            done
            break
        fi
    done
    
    # 磁盘 IO 错误
    if dmesg 2>/dev/null | grep -qi "I/O error\|disk error\|SCSI error"; then
        status_badge "CRIT" "检测到磁盘I/O错误！数据可能存在风险"
        echo "  [CRITICAL] 磁盘I/O错误" >> "$REPORT_FILE"
    else
        status_badge "OK" "未检测到磁盘 I/O 错误"
    fi
}

# ══════════════════════════════════════════════════════════════
# 模块6: 汇总报告
# ══════════════════════════════════════════════════════════════
print_summary() {
    section_header "扫描汇总报告" "📊"
    
    echo
    printf "  %-20s" "安全事件:"
    [ "$SECURITY_EVENTS" -gt 0 ] && printf "${RED}${BOLD}%d 个${RESET}\n" "$SECURITY_EVENTS" || printf "${GREEN}无${RESET}\n"
    
    printf "  %-20s" "严重告警:"
    [ "$CRITICAL" -gt 0 ] && printf "${RED}${BOLD}%d 个${RESET}\n" "$CRITICAL" || printf "${GREEN}无${RESET}\n"
    
    printf "  %-20s" "警告:"
    [ "$WARNINGS" -gt 0 ] && printf "${YELLOW}%d 个${RESET}\n" "$WARNINGS" || printf "${GREEN}无${RESET}\n"
    
    echo
    
    local total_issues=$(( SECURITY_EVENTS + CRITICAL + WARNINGS ))
    if [ "$total_issues" -eq 0 ]; then
        echo -e "  ${BG_GREEN}${WHITE}  ✓ 系统整体状态良好，未发现明显安全问题  ${RESET}"
    elif [ "$CRITICAL" -gt 0 ] || [ "$SECURITY_EVENTS" -gt 0 ]; then
        echo -e "  ${BG_RED}${WHITE}  ✗ 发现 ${total_issues} 个问题，包含严重安全事件，需立即处理！  ${RESET}"
    else
        echo -e "  ${BG_YELLOW}${WHITE}  ⚠ 发现 ${WARNINGS} 个警告，建议排查处理  ${RESET}"
    fi
    
    echo
    info_line "报告已保存至" "$REPORT_FILE" "$CYAN"
    
    {
        echo ""
        echo "=== 扫描汇总 ==="
        echo "安全事件: $SECURITY_EVENTS"
        echo "严重告警: $CRITICAL"
        echo "警告: $WARNINGS"
        echo "扫描时间: $(date)"
    } >> "$REPORT_FILE"
    
    separator "─" "$GRAY"
}

# ══════════════════════════════════════════════════════════════
# 交互式菜单
# ══════════════════════════════════════════════════════════════
interactive_menu() {
    while true; do
        print_banner
        separator "─" "$CYAN"
        echo -e "  ${BOLD}${WHITE}请选择操作:${RESET}"
        echo
        echo -e "  ${CYAN}[1]${RESET} ${WHITE}快速全面扫描${RESET}          ${GRAY}扫描所有模块并生成报告${RESET}"
        echo -e "  ${CYAN}[2]${RESET} ${WHITE}系统基础信息${RESET}          ${GRAY}OS、内核、CPU、内存信息${RESET}"
        echo -e "  ${CYAN}[3]${RESET} ${WHITE}网络状态检查${RESET}          ${GRAY}接口、端口、连接数${RESET}"
        echo -e "  ${CYAN}[4]${RESET} ${WHITE}进程与负载${RESET}            ${GRAY}CPU/内存占用、僵尸进程${RESET}"
        echo -e "  ${CYAN}[5]${RESET} ${WHITE}安全检查${RESET}              ${GRAY}SSH配置、防火墙、账户安全${RESET}"
        echo -e "  ${CYAN}[6]${RESET} ${WHITE}日志分析${RESET}              ${GRAY}系统日志关键事件扫描${RESET}"
        echo -e "  ${CYAN}[7]${RESET} ${WHITE}查看历史报告${RESET}          ${GRAY}浏览已生成的报告文件${RESET}"
        echo -e "  ${CYAN}[8]${RESET} ${WHITE}实时日志监控${RESET}          ${GRAY}实时查看系统/安全日志${RESET}"
        echo -e "  ${CYAN}[9]${RESET} ${WHITE}网络流量分析${RESET}          ${GRAY}进程端口关联、流量统计${RESET}"
        echo -e "  ${CYAN}[10]${RESET} ${WHITE}Docker 容器检查${RESET}       ${GRAY}容器部署、资源、镜像、网络${RESET}"
        echo -e "  ${RED}[0]${RESET} ${WHITE}退出${RESET}"
        echo
        separator "─" "$CYAN"
        printf "  ${CYAN}➤${RESET} 请输入选项: "
        read -r choice
        
        case "$choice" in
            1)
                SECURITY_EVENTS=0; WARNINGS=0; CRITICAL=0
                REPORT_FILE="${REPORTS_DIR}/sysguard_${TIMESTAMP}.txt"
                echo "SysGuard 扫描报告 - $(date)" > "$REPORT_FILE"
                print_banner
                echo -e "  ${CYAN}开始全面扫描...${RESET}"
                scan_system_info
                scan_network
                scan_processes
                scan_security
                scan_logs
                scan_network_traffic
                scan_docker
                print_summary
                echo
                printf "  按 ${CYAN}Enter${RESET} 返回主菜单..."
                read -r
                ;;
            2) print_banner; scan_system_info; echo; read -rp $'  按 Enter 返回...' ;;
            3) print_banner; scan_network; echo; read -rp $'  按 Enter 返回...' ;;
            4) print_banner; scan_processes; echo; read -rp $'  按 Enter 返回...' ;;
            5) print_banner; SECURITY_EVENTS=0; scan_security; echo; read -rp $'  按 Enter 返回...' ;;
            6) print_banner; scan_logs; echo; read -rp $'  按 Enter 返回...' ;;
            7) view_reports ;;
            8) realtime_monitor ;;
            9) print_banner; scan_network_traffic; echo; read -rp $'  按 Enter 返回...' ;;
            10) print_banner; scan_docker; echo; read -rp $'  按 Enter 返回...' ;;
            0) echo -e "\n  ${GREEN}再见！${RESET}\n"; exit 0 ;;
            *) echo -e "  ${RED}无效选项，请重新输入${RESET}"; sleep 1 ;;
        esac
    done
}

view_reports() {
    clear
    print_banner
    section_header "历史报告列表" "📁"
    
    local reports=("$REPORTS_DIR"/sysguard_*.txt)
    if [ ! -f "${reports[0]}" ]; then
        echo -e "  ${GRAY}暂无历史报告${RESET}"
    else
        local i=1
        for f in "${reports[@]}"; do
            printf "  ${CYAN}[%d]${RESET} %-40s ${GRAY}%s${RESET}\n" "$i" "$(basename "$f")" "$(stat -c '%y' "$f" 2>/dev/null | cut -d'.' -f1)"
            i=$((i+1))
        done
        
        echo
        printf "  输入编号查看报告 (0返回): "
        read -r num
        
        if [[ "$num" =~ ^[1-9][0-9]*$ ]] && [ "$num" -le "${#reports[@]}" ]; then
            clear
            less -R "${reports[$((num-1))]}" 2>/dev/null || cat "${reports[$((num-1))]}"
        fi
    fi
    read -rp $'  按 Enter 返回...'
}

# ══════════════════════════════════════════════════════════════
# 模块7: 网络流量与端口分析（新增）
# ══════════════════════════════════════════════════════════════
scan_network_traffic() {
    section_header "网络流量与端口分析" "📡"

    # ── 进程端口关联分析 ──
    echo -e "  ${BOLD}监听端口及关联进程:${RESET}"
    printf "  ${GRAY}  %-8s  %-6s  %-7s  %-26s  %s${RESET}\n" "端口" "协议" "PID" "进程名称" "用户"
    separator "─" "$GRAY"

    if command -v ss &>/dev/null; then
        ss -tlnp 2>/dev/null | awk 'NR>1' | while read -r line; do
            local proto=$(echo "$line" | awk '{print $1}')
            local local_addr=$(echo "$line" | awk '{print $4}')
            local port=$(echo "$local_addr" | rev | cut -d':' -f1 | rev)
            local process=$(echo "$line" | awk '{print $6}' | grep -oP 'pid=\K[0-9]+' 2>/dev/null | head -1)

            if [ -n "$process" ] && [ "$process" != "" ]; then
                local proc_name=$(ps -p "$process" -o comm= 2>/dev/null)
                local proc_user=$(ps -p "$process" -o user= 2>/dev/null)
                printf "  ${GREEN}  %-8s${RESET}  %-6s  %-7s  %-26s  ${CYAN}%s${RESET}\n" \
                    "$port" "$proto" "$process" "${proc_name:0:26}" "$proc_user"
            fi
        done | head -20
    elif command -v netstat &>/dev/null; then
        netstat -tlnp 2>/dev/null | awk 'NR>2' | while read -r line; do
            local proto=$(echo "$line" | awk '{print $1}')
            local local_addr=$(echo "$line" | awk '{print $4}')
            local port=$(echo "$local_addr" | rev | cut -d':' -f1 | rev)
            local pid_prog=$(echo "$line" | awk '{print $7}')
            local process=$(echo "$pid_prog" | cut -d'/' -f1)
            local proc_name=$(echo "$pid_prog" | cut -d'/' -f2)

            if [ -n "$process" ] && [ "$process" != "-" ]; then
                local proc_user=$(ps -p "$process" -o user= 2>/dev/null)
                printf "  ${GREEN}  %-8s${RESET}  %-6s  %-7s  %-26s  ${CYAN}%s${RESET}\n" \
                    "$port" "$proto" "$process" "${proc_name:0:26}" "$proc_user"
            fi
        done | head -20
    fi

    # ── 活跃连接 ──
    echo
    echo -e "  ${BOLD}活跃连接及关联进程 (TOP 15):${RESET}"
    printf "  ${GRAY}  %-22s  %-22s  %-8s  %s${RESET}\n" "本地地址" "远程地址" "状态" "进程"
    separator "─" "$GRAY"

    if command -v ss &>/dev/null; then
        ss -tnp 2>/dev/null | grep ESTAB | head -15 | while read -r line; do
            local local_addr=$(echo "$line" | awk '{print $4}')
            local remote_addr=$(echo "$line" | awk '{print $5}')
            local state=$(echo "$line" | awk '{print $1}')
            local process=$(echo "$line" | awk '{print $6}' | grep -oP 'pid=\K[0-9]+' 2>/dev/null | head -1)
            local proc_name=""
            [ -n "$process" ] && proc_name=$(ps -p "$process" -o comm= 2>/dev/null)

            printf "  ${GRAY}  %-22s  %-22s${RESET}  ${GREEN}%-8s${RESET}  ${CYAN}%s${RESET}\n" \
                "${local_addr:0:22}" "${remote_addr:0:22}" "$state" "${proc_name:0:20}"
        done
    fi

    # ── 网络接口流量统计 ──
    echo
    echo -e "  ${BOLD}网络接口流量统计:${RESET}"
    printf "  ${GRAY}  %-12s  %-16s  %-16s  %s${RESET}\n" "接口" "接收(RX)" "发送(TX)" "总计"
    separator "─" "$GRAY"

    if [ -f /proc/net/dev ]; then
        awk 'NR>2 {
            iface=$1; sub(/:$/,"",iface)
            rx=$2; tx=$10
            total=rx+tx

            if(rx>1073741824) rxs=sprintf("%.2f GB", rx/1073741824)
            else if(rx>1048576) rxs=sprintf("%.2f MB", rx/1048576)
            else if(rx>1024) rxs=sprintf("%.2f KB", rx/1024)
            else rxs=sprintf("%d B", rx)

            if(tx>1073741824) txs=sprintf("%.2f GB", tx/1073741824)
            else if(tx>1048576) txs=sprintf("%.2f MB", tx/1048576)
            else if(tx>1024) txs=sprintf("%.2f KB", tx/1024)
            else txs=sprintf("%d B", tx)

            if(total>1073741824) ts=sprintf("%.2f GB", total/1073741824)
            else if(total>1048576) ts=sprintf("%.2f MB", total/1048576)
            else if(total>1024) ts=sprintf("%.2f KB", total/1024)
            else ts=sprintf("%d B", total)

            printf "  \033[0;36m  %-12s\033[0m  %-16s  %-16s  \033[0;32m%s\033[0m\n", iface, rxs, txs, ts
        }' /proc/net/dev
    else
        echo -e "  ${GRAY}  /proc/net/dev 不可用${RESET}"
    fi

    # ── 端口连接数 TOP 10 ──
    echo
    echo -e "  ${BOLD}端口连接数排行 (TOP 10):${RESET}"
    printf "  ${GRAY}  %-8s  %-8s  %s${RESET}\n" "端口" "连接数" "状态分布"
    separator "─" "$GRAY"

    if command -v ss &>/dev/null; then
        ss -tan 2>/dev/null | awk '
        NR>1 && $1!="State" {
            n=split($4, a, ":")
            port=a[n]
            state=$1
            if(port ~ /^[0-9]+$/) {
                ports[port]++
                states[port","state]++
            }
        }
        END {
            for(p in ports) {
                e=states[p",ESTAB"]+0
                l=states[p",LISTEN"]+0
                t=states[p",TIME-WAIT"]+0
                printf "%s|%d|ESTAB:%d LISTEN:%d TW:%d\n", p, ports[p], e, l, t
            }
        }' | sort -t'|' -k2 -nr | head -10 | while IFS='|' read -r port count detail; do
            printf "  ${GREEN}  %-8s${RESET}  %-8s  ${GRAY}%s${RESET}\n" "$port" "$count" "$detail"
        done
    fi

    # ── TCP 连接状态统计 ──
    echo
    echo -e "  ${BOLD}TCP 连接状态统计:${RESET}"
    separator "─" "$GRAY"

    if command -v ss &>/dev/null; then
        ss -tan 2>/dev/null | awk '
        NR>1 && $1!="State" {
            s[$1]++; total++
        }
        END {
            printf "  \033[0;90m  %-16s  %-8s  %s\033[0m\n", "状态", "数量", "占比"
            for(k in s) {
                pct=sprintf("%.1f%%", s[k]*100/total)
                printf "  \033[0;36m  %-16s\033[0m  \033[0;32m%-8d\033[0m  %s\n", k, s[k], pct
            }
            printf "  \033[1;37m  %-16s  %-8d\033[0m\n", "总计", total
        }'
    elif command -v netstat &>/dev/null; then
        netstat -tan 2>/dev/null | awk '
        NR>2 {
            s[$6]++; total++
        }
        END {
            printf "  \033[0;90m  %-16s  %-8s  %s\033[0m\n", "状态", "数量", "占比"
            for(k in s) {
                pct=sprintf("%.1f%%", s[k]*100/total)
                printf "  \033[0;36m  %-16s\033[0m  \033[0;32m%-8d\033[0m  %s\n", k, s[k], pct
            }
            printf "  \033[1;37m  %-16s  %-8d\033[0m\n", "总计", total
        }'
    fi

    # ── 高流量端口识别 ──
    echo
    echo -e "  ${BOLD}⚠ 高流量端口识别:${RESET}"

    if command -v ss &>/dev/null; then
        local high_traffic=$(ss -tan 2>/dev/null | awk '
        NR>1 && $1!="State" {
            n=split($4, a, ":")
            port=a[n]
            if(port ~ /^[0-9]+$/) ports[port]++
        }
        END {
            for(p in ports) {
                if(ports[p]>50) printf "  端口 %s: %d 个连接 (高流量)\n", p, ports[p]
            }
        }')

        if [ -n "$high_traffic" ]; then
            echo -e "${YELLOW}${high_traffic}${RESET}"
        else
            status_badge "OK" "未检测到异常高流量端口"
        fi
    fi

    # ── 保存到报告 ──
    {
        echo ""
        echo "=== 网络流量与端口分析 ==="
        echo "扫描时间: $(date)"
        echo "--- 监听端口 ---"
        if command -v ss &>/dev/null; then
            ss -tlnp 2>/dev/null | head -20
        fi
        echo "--- TCP 连接状态 ---"
        if command -v ss &>/dev/null; then
            ss -tan 2>/dev/null | awk 'NR>1{s[$1]++}END{for(k in s)print k,s[k]}'
        fi
        echo ""
    } >> "$REPORT_FILE"
}

# ══════════════════════════════════════════════════════════════
# 模块8: Docker 容器部署情况检查
# ══════════════════════════════════════════════════════════════
scan_docker() {
    section_header "Docker 容器部署情况" "🐳"

    # ── 检查 Docker 是否安装 ──
    if ! command -v docker &>/dev/null; then
        status_badge "INFO" "未检测到 Docker，跳过容器检查"
        echo "  [INFO] Docker 未安装" >> "$REPORT_FILE"
        return
    fi

    # ── Docker 版本与基本信息 ──
    echo -e "  ${BOLD}Docker 环境信息:${RESET}"
    local docker_version
    docker_version=$(docker version --format '{{.Server.Version}}' 2>/dev/null || echo "无法获取")
    info_line "Docker 版本" "$docker_version" "$CYAN"

    local docker_root
    docker_root=$(docker info --format '{{.DockerRootDir}}' 2>/dev/null || echo "未知")
    info_line "存储目录" "$docker_root"

    local storage_driver
    storage_driver=$(docker info --format '{{.Driver}}' 2>/dev/null || echo "未知")
    info_line "存储驱动" "$storage_driver"

    local docker_status
    docker_status=$(systemctl is-active docker 2>/dev/null || echo "未知")
    if [ "$docker_status" = "active" ]; then
        status_badge "OK" "Docker 服务运行中"
    else
        status_badge "WARN" "Docker 服务状态: ${docker_status}"
    fi

    # ── 容器统计概览 ──
    echo
    echo -e "  ${BOLD}容器统计概览:${RESET}"
    local total_containers running_containers stopped_containers paused_containers
    total_containers=$(docker ps -a --format '{{.ID}}' 2>/dev/null | wc -l)
    running_containers=$(docker ps --format '{{.ID}}' 2>/dev/null | wc -l)
    stopped_containers=$(docker ps -a --filter "status=exited" --format '{{.ID}}' 2>/dev/null | wc -l)
    paused_containers=$(docker ps -a --filter "status=paused" --format '{{.ID}}' 2>/dev/null | wc -l)

    info_line "容器总数" "$total_containers"
    info_line "运行中" "$running_containers" "$GREEN"
    info_line "已停止" "$stopped_containers" "$RED"
    info_line "已暂停" "$paused_containers" "$YELLOW"

    if [ "$stopped_containers" -gt 0 ]; then
        status_badge "WARN" "有 ${stopped_containers} 个容器处于停止状态"
    fi

    # ── 运行中的容器详情 ──
    echo
    echo -e "  ${BOLD}运行中的容器:${RESET}"
    printf "  ${GRAY}  %-14s  %-25s  %-18s  %-10s  %-20s  %s${RESET}\n" \
        "容器ID" "名称" "镜像" "状态" "端口映射" "运行时长"
    separator "─" "$GRAY"

    if [ "$running_containers" -gt 0 ]; then
        docker ps --format '{{.ID}}|{{.Names}}|{{.Image}}|{{.Status}}|{{.Ports}}' 2>/dev/null | while IFS='|' read -r cid cname cimage cstatus cports; do
            # 截断过长的字段
            printf "  ${GREEN}  %-14s${RESET}  ${WHITE}%-25s${RESET}  ${CYAN}%-18s${RESET}  ${GREEN}%-10s${RESET}  ${YELLOW}%-20s${RESET}  %s\n" \
                "${cid:0:14}" "${cname:0:25}" "${cimage:0:18}" "运行中" "${cports:0:20}" "${cstatus}"
        done
    else
        echo -e "  ${GRAY}  暂无运行中的容器${RESET}"
    fi

    # ── 已停止的容器 ──
    if [ "$stopped_containers" -gt 0 ]; then
        echo
        echo -e "  ${BOLD}已停止的容器:${RESET}"
        printf "  ${GRAY}  %-14s  %-25s  %-25s  %s${RESET}\n" "容器ID" "名称" "镜像" "退出状态"
        separator "─" "$GRAY"

        docker ps -a --filter "status=exited" --format '{{.ID}}|{{.Names}}|{{.Image}}|{{.Status}}' 2>/dev/null | head -10 | while IFS='|' read -r cid cname cimage cstatus; do
            printf "  ${RED}  %-14s${RESET}  %-25s  %-25s  ${RED}%s${RESET}\n" \
                "${cid:0:14}" "${cname:0:25}" "${cimage:0:25}" "${cstatus}"
        done

        # 检查异常退出的容器
        local abnormal_exits
        abnormal_exits=$(docker ps -a --filter "status=exited" --format '{{.Names}} {{.Status}}' 2>/dev/null | grep -v "Exited (0)" | head -5)
        if [ -n "$abnormal_exits" ]; then
            echo
            status_badge "WARN" "以下容器异常退出 (非0退出码):"
            echo "$abnormal_exits" | while read -r line; do
                echo -e "  ${RED}    ✗ ${line}${RESET}"
            done
        fi
    fi

    # ── 容器资源使用情况 ──
    if [ "$running_containers" -gt 0 ]; then
        echo
        echo -e "  ${BOLD}容器资源使用情况:${RESET}"
        printf "  ${GRAY}  %-20s  %-12s  %-22s  %-22s  %s${RESET}\n" \
            "名称" "CPU%" "内存使用" "网络 I/O" "磁盘 I/O"
        separator "─" "$GRAY"

        docker stats --no-stream --format '{{.Name}}|{{.CPUPerc}}|{{.MemUsage}}|{{.NetIO}}|{{.BlockIO}}' 2>/dev/null | while IFS='|' read -r sname scpu smem snet sblock; do
            # CPU 使用率颜色
            local cpu_val=${scpu%%%}
            local cpu_color="$GREEN"
            # 使用 awk 进行浮点数比较
            if echo "$cpu_val" | awk '{exit ($1 > 80) ? 0 : 1}' 2>/dev/null; then
                cpu_color="$RED"
            elif echo "$cpu_val" | awk '{exit ($1 > 50) ? 0 : 1}' 2>/dev/null; then
                cpu_color="$YELLOW"
            fi

            printf "  ${WHITE}  %-20s${RESET}  ${cpu_color}%-12s${RESET}  %-22s  %-22s  %s\n" \
                "${sname:0:20}" "$scpu" "${smem:0:22}" "${snet:0:22}" "${sblock}"
        done

        # 检查高资源使用容器
        echo
        docker stats --no-stream --format '{{.Name}}|{{.CPUPerc}}|{{.MemPerc}}' 2>/dev/null | while IFS='|' read -r sname scpu smem; do
            local cpu_val=${scpu%%%}
            local mem_val=${smem%%%}
            if echo "$cpu_val" | awk '{exit ($1 > 80) ? 0 : 1}' 2>/dev/null; then
                status_badge "WARN" "容器 ${sname} CPU 使用率过高: ${scpu}"
            fi
            if echo "$mem_val" | awk '{exit ($1 > 80) ? 0 : 1}' 2>/dev/null; then
                status_badge "WARN" "容器 ${sname} 内存使用率过高: ${smem}"
            fi
        done
    fi

    # ── 容器网络 ──
    echo
    echo -e "  ${BOLD}Docker 网络:${RESET}"
    printf "  ${GRAY}  %-20s  %-12s  %-18s  %s${RESET}\n" "网络名称" "驱动" "子网" "容器数"
    separator "─" "$GRAY"

    docker network ls --format '{{.Name}}|{{.Driver}}' 2>/dev/null | while IFS='|' read -r nname ndriver; do
        local subnet
        subnet=$(docker network inspect "$nname" --format '{{range .IPAM.Config}}{{.Subnet}}{{end}}' 2>/dev/null)
        local container_count
        container_count=$(docker network inspect "$nname" --format '{{len .Containers}}' 2>/dev/null || echo "0")
        printf "  ${CYAN}  %-20s${RESET}  %-12s  %-18s  %s\n" \
            "${nname:0:20}" "$ndriver" "${subnet:-N/A}" "$container_count"
    done

    # ── 端口映射汇总 ──
    echo
    echo -e "  ${BOLD}端口映射汇总:${RESET}"
    printf "  ${GRAY}  %-25s  %-15s  %s${RESET}\n" "容器名称" "宿主机端口" "容器端口"
    separator "─" "$GRAY"

    docker ps --format '{{.Names}}|{{.Ports}}' 2>/dev/null | while IFS='|' read -r pname pports; do
        if [ -n "$pports" ] && [ "$pports" != "" ]; then
            # 解析端口映射，可能有多个
            echo "$pports" | tr ',' '\n' | while read -r mapping; do
                mapping=$(echo "$mapping" | xargs)
                if echo "$mapping" | grep -q "->"; then
                    local host_part=$(echo "$mapping" | awk -F'->' '{print $1}' | xargs)
                    local container_part=$(echo "$mapping" | awk -F'->' '{print $2}' | xargs)
                    printf "  ${WHITE}  %-25s${RESET}  ${GREEN}%-15s${RESET}  ${CYAN}%s${RESET}\n" \
                        "${pname:0:25}" "$host_part" "$container_part"
                fi
            done
        fi
    done

    # ── Docker 镜像信息 ──
    echo
    echo -e "  ${BOLD}Docker 镜像 (TOP 15):${RESET}"
    printf "  ${GRAY}  %-35s  %-15s  %-12s  %s${RESET}\n" "镜像名称" "标签" "大小" "创建时间"
    separator "─" "$GRAY"

    docker images --format '{{.Repository}}|{{.Tag}}|{{.Size}}|{{.CreatedSince}}' 2>/dev/null | head -15 | while IFS='|' read -r iname itag isize icreated; do
        printf "  ${CYAN}  %-35s${RESET}  %-15s  %-12s  ${GRAY}%s${RESET}\n" \
            "${iname:0:35}" "${itag:0:15}" "$isize" "$icreated"
    done

    # 检查悬空镜像
    local dangling_count
    dangling_count=$(docker images -f "dangling=true" -q 2>/dev/null | wc -l)
    if [ "$dangling_count" -gt 0 ]; then
        status_badge "WARN" "发现 ${dangling_count} 个悬空镜像 (无标签)，建议清理: docker image prune"
    fi

    # ── Docker 磁盘使用 ──
    echo
    echo -e "  ${BOLD}Docker 磁盘使用:${RESET}"
    docker system df 2>/dev/null | while read -r line; do
        echo -e "  ${GRAY}  ${line}${RESET}"
    done

    # ── Docker Compose 项目检测 ──
    echo
    echo -e "  ${BOLD}Docker Compose 项目:${RESET}"
    if command -v docker-compose &>/dev/null || docker compose version &>/dev/null 2>&1; then
        # 尝试通过容器标签检测 compose 项目
        local compose_projects
        compose_projects=$(docker ps --format '{{.Labels}}' 2>/dev/null | grep -oP 'com\.docker\.compose\.project=\K[^,]+' | sort -u)
        if [ -n "$compose_projects" ]; then
            echo "$compose_projects" | while read -r project; do
                local proj_containers
                proj_containers=$(docker ps --filter "label=com.docker.compose.project=${project}" --format '{{.Names}}' 2>/dev/null | tr '\n' ', ' | sed 's/,$//')
                printf "  ${GREEN}  📦 %-20s${RESET}  容器: ${GRAY}%s${RESET}\n" "$project" "$proj_containers"
            done
        else
            echo -e "  ${GRAY}  未检测到 Compose 项目${RESET}"
        fi
    else
        echo -e "  ${GRAY}  Docker Compose 未安装${RESET}"
    fi

    # ── 容器健康检查 ──
    echo
    echo -e "  ${BOLD}容器健康状态:${RESET}"
    local has_health=0
    docker ps --format '{{.ID}}|{{.Names}}' 2>/dev/null | while IFS='|' read -r hid hname; do
        local health
        health=$(docker inspect --format '{{if .State.Health}}{{.State.Health.Status}}{{else}}无健康检查{{end}}' "$hid" 2>/dev/null)
        case "$health" in
            healthy)
                printf "  ${GREEN}  ✓ %-25s${RESET}  ${GREEN}健康${RESET}\n" "$hname"
                ;;
            unhealthy)
                printf "  ${RED}  ✗ %-25s${RESET}  ${RED}不健康${RESET}\n" "$hname"
                status_badge "CRIT" "容器 ${hname} 健康检查失败！"
                ;;
            starting)
                printf "  ${YELLOW}  ⏳ %-25s${RESET}  ${YELLOW}启动中${RESET}\n" "$hname"
                ;;
            *)
                printf "  ${GRAY}  - %-25s${RESET}  ${GRAY}${health}${RESET}\n" "$hname"
                ;;
        esac
    done

    # ── 容器重启策略 ──
    echo
    echo -e "  ${BOLD}容器重启策略:${RESET}"
    docker ps -a --format '{{.ID}}|{{.Names}}' 2>/dev/null | while IFS='|' read -r rid rname; do
        local restart_policy
        restart_policy=$(docker inspect --format '{{.HostConfig.RestartPolicy.Name}}' "$rid" 2>/dev/null)
        local restart_count
        restart_count=$(docker inspect --format '{{.RestartCount}}' "$rid" 2>/dev/null)
        if [ "$restart_count" -gt 5 ]; then
            printf "  ${RED}  ⚠ %-25s${RESET}  策略: %-15s  ${RED}重启次数: %s${RESET}\n" \
                "${rname:0:25}" "$restart_policy" "$restart_count"
            status_badge "WARN" "容器 ${rname} 已重启 ${restart_count} 次，可能存在问题"
        else
            printf "  ${GRAY}  %-27s${RESET}  策略: %-15s  重启次数: %s\n" \
                "${rname:0:25}" "$restart_policy" "$restart_count"
        fi
    done

    # ── 保存到报告 ──
    {
        echo ""
        echo "=== Docker 容器部署情况 ==="
        echo "Docker 版本: $docker_version"
        echo "容器总数: $total_containers (运行: $running_containers, 停止: $stopped_containers)"
        echo ""
        echo "--- 运行中的容器 ---"
        docker ps --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}' 2>/dev/null
        echo ""
        echo "--- 容器资源使用 ---"
        docker stats --no-stream --format 'table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.NetIO}}' 2>/dev/null
        echo ""
        echo "--- Docker 镜像 ---"
        docker images --format 'table {{.Repository}}\t{{.Tag}}\t{{.Size}}' 2>/dev/null
        echo ""
    } >> "$REPORT_FILE"
}

realtime_monitor() {
    clear
    print_banner
    section_header "实时日志监控" "👁️"
    echo -e "  ${GRAY}按 Ctrl+C 停止监控并返回主菜单${RESET}"
    echo
    
    local log_file=""
    local log_choices=("/var/log/syslog" "/var/log/messages" "/var/log/auth.log" "/var/log/secure" "/var/log/kern.log")
    
    echo -e "  选择要监控的日志:"
    local i=1
    for f in "${log_choices[@]}"; do
        [ -f "$f" ] && echo -e "  ${CYAN}[$i]${RESET} $f" && i=$((i+1))
    done
    echo
    printf "  输入选项: "
    read -r log_choice
    
    i=1
    for f in "${log_choices[@]}"; do
        if [ -f "$f" ] && [ "$i" = "$log_choice" ]; then
            log_file="$f"
            break
        fi
        [ -f "$f" ] && i=$((i+1))
    done
    
    if [ -z "$log_file" ]; then
        echo -e "  ${RED}无效选择或日志文件不存在${RESET}"
        sleep 2
        return
    fi
    
    echo -e "\n  ${GREEN}正在监控: ${log_file}${RESET}\n"
    separator "─" "$GRAY"
    
    # 高亮关键字实时输出
    tail -f "$log_file" 2>/dev/null | while read -r line; do
        if echo "$line" | grep -qi "error\|critical\|panic"; then
            echo -e "  ${RED}[ERR]${RESET} ${line:0:120}"
        elif echo "$line" | grep -qi "warn\|warning"; then
            echo -e "  ${YELLOW}[WRN]${RESET} ${line:0:120}"
        elif echo "$line" | grep -qi "fail\|failed"; then
            echo -e "  ${RED}[FAIL]${RESET} ${line:0:120}"
        elif echo "$line" | grep -qi "sshd\|auth\|sudo"; then
            echo -e "  ${CYAN}[AUTH]${RESET} ${line:0:120}"
        else
            echo -e "  ${GRAY}[LOG]${RESET} ${line:0:120}"
        fi
    done
}

# ══════════════════════════════════════════════════════════════
# 入口函数
# ══════════════════════════════════════════════════════════════
main() {
    case "${1:-}" in
        --scan|-s)
            print_banner
            scan_system_info
            scan_network
            scan_processes
            scan_security
            scan_logs
            scan_docker
            print_summary
            ;;
        --help|-h)
            echo "用法: $0 [选项]"
            echo "  (无参数)    启动交互式菜单"
            echo "  --scan      执行完整扫描并输出报告"
            echo "  --help      显示此帮助"
            ;;
        *)
            interactive_menu
            ;;
    esac
}

main "$@"
