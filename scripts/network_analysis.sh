#!/bin/bash
# ============================================================
#  SysGuard Network Analysis Module
#  进程端口关联分析和流量统计
# ============================================================

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
GRAY='\033[0;90m'
RESET='\033[0m'

# ══════════════════════════════════════════════════════════════
# 进程端口关联分析
# ══════════════════════════════════════════════════════════════
analyze_process_ports() {
    echo -e "${CYAN}═══════════════════════════════════════════${RESET}"
    echo -e "${CYAN}  进程端口关联分析${RESET}"
    echo -e "${CYAN}═══════════════════════════════════════════${RESET}"
    echo
    
    echo -e "${GRAY}监听端口及关联进程:${RESET}"
    echo -e "${GRAY}  端口      协议    PID      进程名称                    用户${RESET}"
    echo -e "${GRAY}  ────────────────────────────────────────────────────────${RESET}"
    
    if command -v ss &>/dev/null; then
        # 使用 ss 命令（更现代）
        ss -tlnp 2>/dev/null | awk 'NR>1' | while read -r line; do
            local proto=$(echo "$line" | awk '{print $1}')
            local local_addr=$(echo "$line" | awk '{print $4}')
            local port=$(echo "$local_addr" | grep -oP ':\K[0-9]+$')
            local process=$(echo "$line" | awk '{print $6}' | grep -oP 'pid=\K[0-9]+' | head -1)
            
            if [ -n "$process" ]; then
                local proc_name=$(ps -p "$process" -o comm= 2>/dev/null)
                local proc_user=$(ps -p "$process" -o user= 2>/dev/null)
                printf "  ${GREEN}%-8s${RESET}  %-6s  %-7s  %-28s  ${CYAN}%s${RESET}\n" \
                    "$port" "$proto" "$process" "${proc_name:0:28}" "$proc_user"
            fi
        done | head -20
    elif command -v netstat &>/dev/null; then
        # 使用 netstat 命令（兼容旧系统）
        netstat -tlnp 2>/dev/null | awk 'NR>2' | while read -r line; do
            local proto=$(echo "$line" | awk '{print $1}')
            local local_addr=$(echo "$line" | awk '{print $4}')
            local port=$(echo "$local_addr" | grep -oP ':\K[0-9]+$')
            local pid_prog=$(echo "$line" | awk '{print $7}')
            local process=$(echo "$pid_prog" | cut -d'/' -f1)
            local proc_name=$(echo "$pid_prog" | cut -d'/' -f2)
            
            if [ -n "$process" ] && [ "$process" != "-" ]; then
                local proc_user=$(ps -p "$process" -o user= 2>/dev/null)
                printf "  ${GREEN}%-8s${RESET}  %-6s  %-7s  %-28s  ${CYAN}%s${RESET}\n" \
                    "$port" "$proto" "$process" "${proc_name:0:28}" "$proc_user"
            fi
        done | head -20
    fi
    
    echo
    echo -e "${GRAY}活跃连接及关联进程 (TOP 10):${RESET}"
    echo -e "${GRAY}  本地地址:端口          远程地址:端口          状态      进程${RESET}"
    echo -e "${GRAY}  ────────────────────────────────────────────────────────────${RESET}"
    
    if command -v ss &>/dev/null; then
        ss -tnp 2>/dev/null | grep ESTAB | head -10 | while read -r line; do
            local local_addr=$(echo "$line" | awk '{print $4}')
            local remote_addr=$(echo "$line" | awk '{print $5}')
            local state=$(echo "$line" | awk '{print $1}')
            local process=$(echo "$line" | awk '{print $6}' | grep -oP 'pid=\K[0-9]+' | head -1)
            local proc_name=""
            
            if [ -n "$process" ]; then
                proc_name=$(ps -p "$process" -o comm= 2>/dev/null)
            fi
            
            printf "  %-22s  %-22s  ${GREEN}%-8s${RESET}  ${CYAN}%s${RESET}\n" \
                "${local_addr:0:22}" "${remote_addr:0:22}" "$state" "${proc_name:0:20}"
        done
    fi
    
    echo
}

# ══════════════════════════════════════════════════════════════
# 端口流量统计分析（基于 /proc/net/dev）
# ══════════════════════════════════════════════════════════════
analyze_network_traffic() {
    echo -e "${CYAN}═══════════════════════════════════════════${RESET}"
    echo -e "${CYAN}  网络流量统计分析${RESET}"
    echo -e "${CYAN}═══════════════════════════════════════════${RESET}"
    echo
    
    # 网络接口流量统计
    echo -e "${GRAY}网络接口流量统计:${RESET}"
    echo -e "${GRAY}  接口      接收(RX)              发送(TX)              总计${RESET}"
    echo -e "${GRAY}  ────────────────────────────────────────────────────────────${RESET}"
    
    if [ -f /proc/net/dev ]; then
        awk 'NR>2 {
            iface=$1; sub(/:$/,"",iface)
            rx_bytes=$2; tx_bytes=$10
            total=rx_bytes+tx_bytes
            
            # 转换为人类可读格式
            if(rx_bytes>1073741824) rx_str=sprintf("%.2f GB", rx_bytes/1073741824)
            else if(rx_bytes>1048576) rx_str=sprintf("%.2f MB", rx_bytes/1048576)
            else if(rx_bytes>1024) rx_str=sprintf("%.2f KB", rx_bytes/1024)
            else rx_str=sprintf("%d B", rx_bytes)
            
            if(tx_bytes>1073741824) tx_str=sprintf("%.2f GB", tx_bytes/1073741824)
            else if(tx_bytes>1048576) tx_str=sprintf("%.2f MB", tx_bytes/1048576)
            else if(tx_bytes>1024) tx_str=sprintf("%.2f KB", tx_bytes/1024)
            else tx_str=sprintf("%d B", tx_bytes)
            
            if(total>1073741824) total_str=sprintf("%.2f GB", total/1073741824)
            else if(total>1048576) total_str=sprintf("%.2f MB", total/1048576)
            else if(total>1024) total_str=sprintf("%.2f KB", total/1024)
            else total_str=sprintf("%d B", total)
            
            printf "  \033[0;36m%-10s\033[0m  %-18s  %-18s  \033[0;32m%s\033[0m\n", iface, rx_str, tx_str, total_str
        }' /proc/net/dev
    fi
    
    echo
    
    # 连接数统计（按端口）
    echo -e "${GRAY}端口连接数统计 (TOP 10):${RESET}"
    echo -e "${GRAY}  端口      连接数    状态分布${RESET}"
    echo -e "${GRAY}  ────────────────────────────────────────${RESET}"
    
    if command -v ss &>/dev/null; then
        ss -tan 2>/dev/null | awk '
        NR>1 && $1!="State" {
            split($4, local, ":")
            port=local[length(local)]
            state=$1
            if(port ~ /^[0-9]+$/) {
                ports[port]++
                states[port","state]++
            }
        }
        END {
            for(p in ports) {
                estab=states[p",ESTAB"]+0
                listen=states[p",LISTEN"]+0
                timewait=states[p",TIME-WAIT"]+0
                printf "%s|%d|ESTAB:%d LISTEN:%d TIME-WAIT:%d\n", p, ports[p], estab, listen, timewait
            }
        }' | sort -t'|' -k2 -nr | head -10 | while IFS='|' read -r port count states; do
            printf "  ${GREEN}%-8s${RESET}  %-8s  ${GRAY}%s${RESET}\n" "$port" "$count" "$states"
        done
    fi
    
    echo
    
    # 高流量端口识别（基于连接数）
    echo -e "${YELLOW}⚠ 高流量端口识别:${RESET}"
    if command -v ss &>/dev/null; then
        local high_traffic=$(ss -tan 2>/dev/null | awk '
        NR>1 && $1!="State" {
            split($4, local, ":")
            port=local[length(local)]
            if(port ~ /^[0-9]+$/) ports[port]++
        }
        END {
            for(p in ports) {
                if(ports[p]>50) printf "  端口 %s: %d 个连接\n", p, ports[p]
            }
        }')
        
        if [ -n "$high_traffic" ]; then
            echo "$high_traffic"
        else
            echo -e "  ${GREEN}未检测到异常高流量端口${RESET}"
        fi
    fi
    
    echo
}

# ══════════════════════════════════════════════════════════════
# TCP 连接状态统计
# ══════════════════════════════════════════════════════════════
analyze_tcp_states() {
    echo -e "${CYAN}═══════════════════════════════════════════${RESET}"
    echo -e "${CYAN}  TCP 连接状态统计${RESET}"
    echo -e "${CYAN}═══════════════════════════════════════════${RESET}"
    echo
    
    if command -v ss &>/dev/null; then
        ss -tan 2>/dev/null | awk '
        NR>1 && $1!="State" {
            states[$1]++
            total++
        }
        END {
            printf "  %-15s  %-8s  %s\n", "状态", "数量", "占比"
            printf "  %s\n", "────────────────────────────────────"
            for(s in states) {
                pct=sprintf("%.1f%%", states[s]*100/total)
                printf "  \033[0;36m%-15s\033[0m  \033[0;32m%-8d\033[0m  %s\n", s, states[s], pct
            }
            printf "  %s\n", "────────────────────────────────────"
            printf "  \033[1;37m%-15s  %-8d\033[0m\n", "总计", total
        }'
    elif command -v netstat &>/dev/null; then
        netstat -tan 2>/dev/null | awk '
        NR>2 {
            states[$6]++
            total++
        }
        END {
            printf "  %-15s  %-8s  %s\n", "状态", "数量", "占比"
            printf "  %s\n", "────────────────────────────────────"
            for(s in states) {
                pct=sprintf("%.1f%%", states[s]*100/total)
                printf "  \033[0;36m%-15s\033[0m  \033[0;32m%-8d\033[0m  %s\n", s, states[s], pct
            }
            printf "  %s\n", "────────────────────────────────────"
            printf "  \033[1;37m%-15s  %-8d\033[0m\n", "总计", total
        }'
    fi
    
    echo
}

# ══════════════════════════════════════════════════════════════
# 主函数
# ══════════════════════════════════════════════════════════════
main() {
    clear
    echo -e "${CYAN}"
    echo "  ╔════════════════════════════════════════════════╗"
    echo "  ║   SysGuard 网络流量与端口分析模块             ║"
    echo "  ╚════════════════════════════════════════════════╝"
    echo -e "${RESET}"
    echo
    
    analyze_process_ports
    analyze_network_traffic
    analyze_tcp_states
    
    echo -e "${GREEN}分析完成！${RESET}"
    echo
}

# 如果直接运行此脚本
if [ "${BASH_SOURCE[0]}" = "${0}" ]; then
    main "$@"
fi
