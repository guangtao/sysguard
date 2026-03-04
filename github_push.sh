#!/bin/bash
# ============================================================
#  SysGuard - GitHub 一键推送脚本
#  使用方法: bash github_push.sh
# ============================================================

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
GRAY='\033[0;90m'
RESET='\033[0m'

REPO_NAME="sysguard"
REPO_DESC="🛡️ Linux系统巡检与安全监控工具 | 一键扫描OS信息、安全事件、日志分析、实时监控"

echo -e "${CYAN}"
cat << 'EOF'
  ╔════════════════════════════════════════════╗
  ║    SysGuard → GitHub 一键推送脚本          ║
  ╚════════════════════════════════════════════╝
EOF
echo -e "${RESET}"

# ── 检查 git 是否安装 ──────────────────────────────────────
if ! command -v git &>/dev/null; then
    echo -e "${RED}✗ 未安装 git，请先安装：${RESET}"
    echo -e "  Ubuntu/Debian: ${CYAN}sudo apt install git -y${RESET}"
    echo -e "  CentOS/RHEL:   ${CYAN}sudo yum install git -y${RESET}"
    exit 1
fi

echo -e "${GREEN}✓ git 已安装：$(git --version)${RESET}"
echo

# ── 收集用户信息 ───────────────────────────────────────────
echo -e "${BOLD}请输入你的 GitHub 信息：${RESET}"
echo

read -rp "$(echo -e "  ${CYAN}GitHub 用户名${RESET}: ")" GH_USER
while [ -z "$GH_USER" ]; do
    echo -e "  ${RED}用户名不能为空${RESET}"
    read -rp "$(echo -e "  ${CYAN}GitHub 用户名${RESET}: ")" GH_USER
done

read -rp "$(echo -e "  ${CYAN}Git 邮箱${RESET}: ")" GH_EMAIL
while [ -z "$GH_EMAIL" ]; do
    echo -e "  ${RED}邮箱不能为空${RESET}"
    read -rp "$(echo -e "  ${CYAN}Git 邮箱${RESET}: ")" GH_EMAIL
done

read -rp "$(echo -e "  ${CYAN}Git 显示名称${RESET} (默认: ${GH_USER}): ")" GH_NAME
GH_NAME="${GH_NAME:-$GH_USER}"

echo
echo -e "${BOLD}选择认证方式：${RESET}"
echo -e "  ${CYAN}[1]${RESET} HTTPS + Token（推荐，简单）"
echo -e "  ${CYAN}[2]${RESET} SSH Key（已配置过 SSH）"
read -rp "$(echo -e "  ${CYAN}请选择 [1/2]${RESET}: ")" AUTH_MODE
AUTH_MODE="${AUTH_MODE:-1}"

REMOTE_URL=""
if [ "$AUTH_MODE" = "1" ]; then
    echo
    echo -e "  ${YELLOW}提示：GitHub 已停止使用账号密码，需要 Personal Access Token${RESET}"
    echo -e "  ${GRAY}获取地址：https://github.com/settings/tokens/new${RESET}"
    echo -e "  ${GRAY}权限勾选：✅ repo（全部）${RESET}"
    echo
    read -rsp "$(echo -e "  ${CYAN}粘贴你的 Token${RESET} (输入不显示): ")" GH_TOKEN
    echo
    while [ -z "$GH_TOKEN" ]; do
        echo -e "  ${RED}Token 不能为空${RESET}"
        read -rsp "$(echo -e "  ${CYAN}粘贴你的 Token${RESET}: ")" GH_TOKEN
        echo
    done
    REMOTE_URL="https://${GH_USER}:${GH_TOKEN}@github.com/${GH_USER}/${REPO_NAME}.git"
else
    REMOTE_URL="git@github.com:${GH_USER}/${REPO_NAME}.git"
fi

echo
echo -e "${GRAY}────────────────────────────────────────────────${RESET}"
echo -e "${BOLD}即将执行：${RESET}"
echo -e "  仓库地址：${CYAN}https://github.com/${GH_USER}/${REPO_NAME}${RESET}"
echo -e "  提交用户：${CYAN}${GH_NAME} <${GH_EMAIL}>${RESET}"
echo -e "${GRAY}────────────────────────────────────────────────${RESET}"
echo
read -rp "$(echo -e "${BOLD}确认开始推送？[Y/n]${RESET}: ")" CONFIRM
[[ "$CONFIRM" =~ ^[Nn]$ ]] && echo -e "${YELLOW}已取消${RESET}" && exit 0

echo

# ── Step 1: 在 GitHub 创建仓库 ─────────────────────────────
echo -e "${CYAN}[1/5]${RESET} 在 GitHub 创建仓库..."

if [ "$AUTH_MODE" = "1" ]; then
    CREATE_RESP=$(curl -s -w "\n%{http_code}" -X POST \
        -H "Authorization: token ${GH_TOKEN}" \
        -H "Content-Type: application/json" \
        -d "{
            \"name\": \"${REPO_NAME}\",
            \"description\": \"${REPO_DESC}\",
            \"private\": false,
            \"auto_init\": false
        }" \
        "https://api.github.com/user/repos")
    
    HTTP_CODE=$(echo "$CREATE_RESP" | tail -1)
    RESP_BODY=$(echo "$CREATE_RESP" | head -n -1)
    
    if [ "$HTTP_CODE" = "201" ]; then
        echo -e "  ${GREEN}✓ 仓库创建成功${RESET}"
    elif echo "$RESP_BODY" | grep -q "already exists"; then
        echo -e "  ${YELLOW}⚠ 仓库已存在，将直接推送${RESET}"
    else
        echo -e "  ${RED}✗ 仓库创建失败 (HTTP ${HTTP_CODE})${RESET}"
        echo -e "  ${GRAY}请手动前往 https://github.com/new 创建名为 '${REPO_NAME}' 的仓库${RESET}"
        echo -e "  ${GRAY}注意：不要勾选 Initialize repository${RESET}"
        read -rp "  创建完成后按 Enter 继续..."
    fi
else
    echo -e "  ${YELLOW}SSH 模式：请确保已在 https://github.com/new 手动创建仓库 '${REPO_NAME}'${RESET}"
    read -rp "  创建完成后按 Enter 继续..."
fi

# ── Step 2: 初始化本地仓库 ─────────────────────────────────
echo -e "${CYAN}[2/5]${RESET} 初始化本地 Git 仓库..."

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

git config user.name  "$GH_NAME"
git config user.email "$GH_EMAIL"

if [ ! -d .git ]; then
    git init
    git branch -M main
    echo -e "  ${GREEN}✓ Git 仓库初始化完成${RESET}"
else
    echo -e "  ${YELLOW}⚠ 已存在 Git 仓库，跳过初始化${RESET}"
    git branch -M main 2>/dev/null || true
fi

# ── Step 3: 添加文件 ───────────────────────────────────────
echo -e "${CYAN}[3/5]${RESET} 添加项目文件..."

# 确保 reports/ 目录存在但忽略内容
mkdir -p reports logs
touch reports/.gitkeep logs/.gitkeep

git add .
ADDED=$(git diff --cached --name-only | wc -l)
echo -e "  ${GREEN}✓ 已暂存 ${ADDED} 个文件${RESET}"
git diff --cached --name-only | while read -r f; do
    echo -e "  ${GRAY}  + ${f}${RESET}"
done

# ── Step 4: 提交 ───────────────────────────────────────────
echo -e "${CYAN}[4/5]${RESET} 创建初始提交..."

git commit -m "🎉 Initial commit: SysGuard Linux系统巡检与安全监控工具 v2.0

- 🖥️  系统基础信息扫描 (OS/内核/CPU/内存/磁盘)
- 🌐 网络状态检查 (IP/端口/高风险端口检测)
- ⚙️  进程与负载分析 (TOP进程/僵尸进程)
- 🔒 安全检查 (SSH配置/防火墙/账户安全/暴力破解检测)
- 📋 系统日志分析 (内核错误/OOM/失败服务)
- 👁️  实时日志监控 (关键事件高亮)
- 📊 自动生成本地扫描报告" 2>/dev/null || \
git commit --allow-empty -m "🔄 Update: SysGuard files"

echo -e "  ${GREEN}✓ 提交完成${RESET}"

# ── Step 5: 推送到 GitHub ──────────────────────────────────
echo -e "${CYAN}[5/5]${RESET} 推送到 GitHub..."

git remote remove origin 2>/dev/null || true
git remote add origin "$REMOTE_URL"

if git push -u origin main 2>&1; then
    echo
    echo -e "${GREEN}════════════════════════════════════════════${RESET}"
    echo -e "${GREEN}  🎉 推送成功！${RESET}"
    echo -e "${GREEN}════════════════════════════════════════════${RESET}"
    echo
    echo -e "  ${BOLD}仓库地址：${RESET}"
    echo -e "  ${CYAN}https://github.com/${GH_USER}/${REPO_NAME}${RESET}"
    echo
    echo -e "  ${BOLD}其他人可以这样使用：${RESET}"
    echo -e "  ${GRAY}git clone https://github.com/${GH_USER}/${REPO_NAME}.git${RESET}"
    echo -e "  ${GRAY}cd ${REPO_NAME} && bash sysguard.sh${RESET}"
    echo
    echo -e "  ${BOLD}建议后续操作：${RESET}"
    echo -e "  ${GRAY}• 在仓库页面添加 Topics 标签：linux bash security monitoring devops${RESET}"
    echo -e "  ${GRAY}• 为仓库添加一个 Star ⭐ 让更多人发现${RESET}"
    echo -e "  ${GRAY}• 在 Issues 页面欢迎社区反馈${RESET}"
else
    echo
    echo -e "${RED}✗ 推送失败${RESET}"
    echo -e "${YELLOW}常见原因及解决方法：${RESET}"
    echo -e "  ${GRAY}1. Token 权限不足 → 重新生成并勾选 'repo' 全部权限${RESET}"
    echo -e "  ${GRAY}2. 仓库未创建 → 前往 https://github.com/new 手动创建${RESET}"
    echo -e "  ${GRAY}3. 网络问题 → 检查服务器能否访问 github.com${RESET}"
    echo
    echo -e "  手动推送命令："
    echo -e "  ${CYAN}git remote set-url origin https://github.com/${GH_USER}/${REPO_NAME}.git${RESET}"
    echo -e "  ${CYAN}git push -u origin main${RESET}"
fi
